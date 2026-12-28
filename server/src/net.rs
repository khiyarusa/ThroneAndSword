//! Authoritative TCP server: JSON-lines protocol, session auth, rate limiting,
//! idempotency persistence, audit logging and fixed-rate simulation ticks.

use crate::session::{AuditEntry, GameSession};
use crate::store::{Store, StoreError};
use argon2::password_hash::{PasswordHash, PasswordVerifier, SaltString};
use argon2::{Argon2, PasswordHasher};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::collections::{BTreeMap, HashMap};
use std::io::{BufRead, BufReader, Write};
use std::net::{SocketAddr, TcpListener, TcpStream};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex};
use std::thread::{self, JoinHandle};
use std::time::{Duration, Instant};
use tns_shared::{
    ClientRequest, ErrorPayload, GameIntent, IdempotencyKey, PlayerId, ServerResponse, SimState,
    TnsError, PROTOCOL_VERSION,
};

/// Deterministic token bucket used for per-session rate limiting.
#[derive(Debug, Clone)]
pub struct TokenBucket {
    capacity: f64,
    refill_per_ms: f64,
    tokens: f64,
    last_refill_ms: u64,
}

impl TokenBucket {
    #[must_use]
    pub fn new(capacity: f64, refill_per_sec: f64, now_ms: u64) -> Self {
        Self {
            capacity,
            refill_per_ms: refill_per_sec / 1000.0,
            tokens: capacity,
            last_refill_ms: now_ms,
        }
    }

    pub fn refill(&mut self, now_ms: u64) {
        if now_ms > self.last_refill_ms {
            let elapsed = now_ms - self.last_refill_ms;
            self.tokens = (self.tokens + elapsed as f64 * self.refill_per_ms).min(self.capacity);
            self.last_refill_ms = now_ms;
        }
    }

    #[must_use]
    pub fn tokens(&self) -> f64 {
        self.tokens
    }

    /// Consume one token if available at `now_ms`.
    pub fn try_consume(&mut self, now_ms: u64) -> bool {
        self.refill(now_ms);
        if self.tokens >= 1.0 {
            self.tokens -= 1.0;
            true
        } else {
            false
        }
    }
}

/// Server runtime tuning.
#[derive(Debug, Clone, Copy)]
pub struct ServerConfig {
    pub tick_ms: u64,
    pub rate_capacity: f64,
    pub rate_refill_per_sec: f64,
    /// Read-only snapshot polls use a separate, more permissive bucket so
    /// status sync traffic can never starve a player's gameplay intents.
    pub sync_rate_capacity: f64,
    pub sync_rate_refill_per_sec: f64,
}

impl Default for ServerConfig {
    fn default() -> Self {
        Self {
            tick_ms: 250,
            rate_capacity: 20.0,
            rate_refill_per_sec: 8.0,
            sync_rate_capacity: 60.0,
            sync_rate_refill_per_sec: 25.0,
        }
    }
}

/// Wire message from a client. Every gameplay message carries a versioned
/// request and idempotency key; the server owns all state.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum ClientMessage {
    Register {
        username: String,
        password: String,
    },
    Login {
        username: String,
        password: String,
    },
    Intent {
        token: String,
        protocol_version: u16,
        request_id: IdempotencyKey,
        intent: GameIntent,
    },
    Sync {
        token: String,
        protocol_version: u16,
    },
    Ping,
}

/// Wire message from the server.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum ServerMessage {
    AuthOk { token: String, player_id: PlayerId },
    AuthError { error: ErrorPayload },
    Response { response: ServerResponse },
    SyncOk { snapshot: tns_shared::SimSnapshot },
    Pong,
    Error { error: ErrorPayload },
}

fn validate_username(username: &str) -> Result<(), TnsError> {
    let ok_len = (3..=24).contains(&username.len());
    let ok_chars = username
        .bytes()
        .all(|b| b.is_ascii_alphanumeric() || b == b'_');
    if ok_len && ok_chars {
        Ok(())
    } else {
        Err(TnsError::InvalidInput("username"))
    }
}

fn validate_password(password: &str) -> Result<(), TnsError> {
    if (8..=128).contains(&password.len()) {
        Ok(())
    } else {
        Err(TnsError::InvalidInput("password"))
    }
}

fn hash_password(password: &str) -> Result<String, TnsError> {
    let mut salt_bytes = [0u8; 16];
    getrandom::getrandom(&mut salt_bytes)
        .map_err(|_| TnsError::Storage("random source unavailable".to_owned()))?;
    let salt = SaltString::encode_b64(&salt_bytes)
        .map_err(|_| TnsError::Storage("salt encoding failed".to_owned()))?;
    Argon2::default()
        .hash_password(password.as_bytes(), &salt)
        .map(|hash| hash.to_string())
        .map_err(|_| TnsError::Storage("password hash failed".to_owned()))
}

fn verify_password(password: &str, stored_hash: &str) -> bool {
    PasswordHash::new(stored_hash)
        .map(|parsed| {
            Argon2::default()
                .verify_password(password.as_bytes(), &parsed)
                .is_ok()
        })
        .unwrap_or(false)
}

fn generate_token() -> Result<(String, String), TnsError> {
    let mut bytes = [0u8; 32];
    getrandom::getrandom(&mut bytes)
        .map_err(|_| TnsError::Storage("random source unavailable".to_owned()))?;
    let token = hex_encode(&bytes);
    let token_hash = hash_token(&token);
    Ok((token, token_hash))
}

fn hash_token(token: &str) -> String {
    let digest = Sha256::digest(token.as_bytes());
    hex_encode(&digest)
}

fn hex_encode(bytes: &[u8]) -> String {
    let mut out = String::with_capacity(bytes.len() * 2);
    for byte in bytes {
        use std::fmt::Write as _;
        let _ = write!(out, "{byte:02x}");
    }
    out
}

/// In-memory authoritative server state backed by a durable store.
pub struct ServerCore {
    pub session: GameSession,
    store: Box<dyn Store>,
    buckets: HashMap<String, TokenBucket>,
    sync_buckets: HashMap<String, TokenBucket>,
    config: ServerConfig,
    started: Instant,
    persisted_audit: usize,
}

impl ServerCore {
    pub fn new(mut store: Box<dyn Store>, config: ServerConfig) -> Result<Self, StoreError> {
        store.init()?;
        let sim = match store.get_world()? {
            Some(json) => {
                serde_json::from_str::<SimState>(&json).unwrap_or_else(|_| SimState::new())
            }
            None => SimState::new(),
        };
        let mut session = GameSession::with_sim(sim);
        let mut processed = BTreeMap::new();
        for (request_id, response_json) in store.load_requests()? {
            if let (Ok(key), Ok(response)) = (
                IdempotencyKey::new(request_id),
                serde_json::from_str::<ServerResponse>(&response_json),
            ) {
                processed.insert(key, response);
            }
        }
        session.restore_processed(processed);
        let audit = store.load_audit()?;
        let persisted_audit = audit.len();
        session.restore_audit(audit);
        let mut core = Self {
            session,
            store,
            buckets: HashMap::new(),
            sync_buckets: HashMap::new(),
            config,
            started: Instant::now(),
            persisted_audit,
        };
        if core.store.get_world()?.is_none() {
            core.persist_world()?;
        }
        Ok(core)
    }

    fn now_ms(&self) -> u64 {
        u64::try_from(self.started.elapsed().as_millis()).unwrap_or(u64::MAX)
    }

    fn persist_world(&mut self) -> Result<(), StoreError> {
        let json = serde_json::to_string(&self.session.sim)
            .map_err(|e| StoreError::Backend(e.to_string()))?;
        let hash = format!("{:016x}", self.session.sim.state_hash());
        let tick = self.session.sim.tick;
        self.store.put_world(&json, &hash, tick)
    }

    fn persist_new_audit(&mut self) -> Result<(), StoreError> {
        let entries: Vec<AuditEntry> = self.session.audit_log()[self.persisted_audit..].to_vec();
        for entry in &entries {
            self.store.append_audit(entry)?;
        }
        self.persisted_audit = self.session.audit_log().len();
        Ok(())
    }

    fn auth_error(err: &TnsError) -> ServerMessage {
        ServerMessage::AuthError {
            error: ErrorPayload::from(err),
        }
    }

    fn issue_session(&mut self, player_id: PlayerId) -> Result<ServerMessage, StoreError> {
        let (token, token_hash) = generate_token()?;
        self.store.create_session(&token_hash, player_id)?;
        Ok(ServerMessage::AuthOk { token, player_id })
    }

    /// Handle one decoded client message.
    pub fn handle_message(&mut self, message: ClientMessage) -> ServerMessage {
        match message {
            ClientMessage::Ping => ServerMessage::Pong,
            ClientMessage::Register { username, password } => {
                if let Err(err) =
                    validate_username(&username).and_then(|()| validate_password(&password))
                {
                    return Self::auth_error(&err);
                }
                let password_hash = match hash_password(&password) {
                    Ok(hash) => hash,
                    Err(err) => return Self::auth_error(&err),
                };
                let player_id = match self.store.create_user(&username, &password_hash) {
                    Ok(id) => id,
                    Err(StoreError::UsernameTaken) => {
                        return Self::auth_error(&TnsError::UsernameTaken)
                    }
                    Err(err) => return Self::auth_error(&TnsError::Storage(err.to_string())),
                };
                self.session.sim.add_player(player_id);
                self.session.sim.set_player_name(player_id, &username);
                if let Err(err) = self.persist_world() {
                    return Self::auth_error(&TnsError::Storage(err.to_string()));
                }
                match self.issue_session(player_id) {
                    Ok(msg) => msg,
                    Err(err) => Self::auth_error(&TnsError::Storage(err.to_string())),
                }
            }
            ClientMessage::Login { username, password } => {
                if let Err(err) =
                    validate_username(&username).and_then(|()| validate_password(&password))
                {
                    return Self::auth_error(&err);
                }
                let user = match self.store.find_user(&username) {
                    Ok(Some(user)) => user,
                    Ok(None) => return Self::auth_error(&TnsError::InvalidCredentials),
                    Err(err) => return Self::auth_error(&TnsError::Storage(err.to_string())),
                };
                if !verify_password(&password, &user.password_hash) {
                    return Self::auth_error(&TnsError::InvalidCredentials);
                }
                if !self.session.sim.cities.contains_key(&user.player_id) {
                    self.session.sim.add_player(user.player_id);
                    let _ = self.persist_world();
                }
                self.session.sim.set_player_name(user.player_id, &username);
                let _ = self.persist_world();
                match self.issue_session(user.player_id) {
                    Ok(msg) => msg,
                    Err(err) => Self::auth_error(&TnsError::Storage(err.to_string())),
                }
            }
            ClientMessage::Sync {
                token,
                protocol_version,
            } => {
                if !protocol_supported(protocol_version) {
                    return ServerMessage::Error {
                        error: ErrorPayload::from(&TnsError::ProtocolVersionMismatch {
                            client: protocol_version,
                            server: PROTOCOL_VERSION,
                        }),
                    };
                }
                let token_hash = hash_token(&token);
                let player_id = match self.store.find_session(&token_hash) {
                    Ok(Some(id)) => id,
                    Ok(None) => return Self::auth_error(&TnsError::Unauthorized),
                    Err(err) => return Self::auth_error(&TnsError::Storage(err.to_string())),
                };
                let now = self.now_ms();
                let bucket = self.sync_buckets.entry(token_hash).or_insert_with(|| {
                    TokenBucket::new(
                        self.config.sync_rate_capacity,
                        self.config.sync_rate_refill_per_sec,
                        now,
                    )
                });
                if !bucket.try_consume(now) {
                    return ServerMessage::Error {
                        error: ErrorPayload::from(&TnsError::RateLimited),
                    };
                }
                if !self.session.sim.cities.contains_key(&player_id) {
                    self.session.sim.add_player(player_id);
                    let _ = self.persist_world();
                }
                match self.session.snapshot(player_id) {
                    Ok(snapshot) => ServerMessage::SyncOk { snapshot },
                    Err(err) => ServerMessage::Error {
                        error: ErrorPayload::from(&err),
                    },
                }
            }
            ClientMessage::Intent {
                token,
                protocol_version,
                request_id,
                intent,
            } => {
                let token_hash = hash_token(&token);
                let player_id = match self.store.find_session(&token_hash) {
                    Ok(Some(id)) => id,
                    Ok(None) => return Self::auth_error(&TnsError::Unauthorized),
                    Err(err) => return Self::auth_error(&TnsError::Storage(err.to_string())),
                };
                let now = self.now_ms();
                let bucket = self.buckets.entry(token_hash).or_insert_with(|| {
                    TokenBucket::new(
                        self.config.rate_capacity,
                        self.config.rate_refill_per_sec,
                        now,
                    )
                });
                if !bucket.try_consume(now) {
                    let response = self.session.reject_external(
                        player_id,
                        request_id,
                        intent.kind_name(),
                        &TnsError::RateLimited,
                    );
                    let _ = self.persist_new_audit();
                    return ServerMessage::Response { response };
                }
                let request = ClientRequest {
                    protocol_version,
                    request_id,
                    player_id,
                    intent,
                };
                let request_id_key = request.request_id.clone();
                let response = self.session.submit(request);
                let _ = self.persist_world();
                if let Ok(json) = serde_json::to_string(&response) {
                    let _ = self
                        .store
                        .put_request(request_id_key.as_str(), player_id, &json);
                }
                let _ = self.persist_new_audit();
                ServerMessage::Response { response }
            }
        }
    }

    /// Advance one fixed simulation tick and persist the world.
    pub fn advance_tick(&mut self) {
        self.session.advance_tick();
        let _ = self.persist_world();
    }

    pub fn snapshot(&self, player: PlayerId) -> Result<tns_shared::SimSnapshot, TnsError> {
        self.session.snapshot(player)
    }
}

/// Decode one JSON line and produce one JSON line response.
pub fn process_line(core: &Arc<Mutex<ServerCore>>, line: &str) -> String {
    let message = match serde_json::from_str::<ClientMessage>(line) {
        Ok(msg) => msg,
        Err(_) => {
            let payload = ErrorPayload::from(&TnsError::InvalidInput("message"));
            return serde_json::to_string(&ServerMessage::Error { error: payload })
                .unwrap_or_else(|_| "{\"type\":\"error\"}".to_owned());
        }
    };
    let reply = match core.lock() {
        Ok(mut guard) => guard.handle_message(message),
        Err(poisoned) => poisoned.into_inner().handle_message(message),
    };
    serde_json::to_string(&reply).unwrap_or_else(|_| "{\"type\":\"pong\"}".to_owned())
}

/// Handle for a running authoritative server.
pub struct RunningServer {
    pub addr: SocketAddr,
    stop: Arc<AtomicBool>,
    accept_thread: Option<JoinHandle<()>>,
    tick_thread: Option<JoinHandle<()>>,
}

impl RunningServer {
    /// Stop accepting connections and ticking, then join server threads.
    pub fn stop(&mut self) {
        self.stop.store(true, Ordering::SeqCst);
        if let Some(handle) = self.accept_thread.take() {
            let _ = handle.join();
        }
        if let Some(handle) = self.tick_thread.take() {
            let _ = handle.join();
        }
    }
}

impl Drop for RunningServer {
    fn drop(&mut self) {
        self.stop();
    }
}

/// Start the authoritative TCP server on `bind_addr` (e.g. `127.0.0.1:7777`).
pub fn start_server(
    store: Box<dyn Store>,
    bind_addr: &str,
    config: ServerConfig,
) -> Result<RunningServer, TnsError> {
    let core = Arc::new(Mutex::new(
        ServerCore::new(store, config).map_err(|e| TnsError::Storage(e.to_string()))?,
    ));
    let listener =
        TcpListener::bind(bind_addr).map_err(|e| TnsError::Storage(format!("bind failed: {e}")))?;
    let addr = listener
        .local_addr()
        .map_err(|e| TnsError::Storage(e.to_string()))?;
    listener
        .set_nonblocking(true)
        .map_err(|e| TnsError::Storage(e.to_string()))?;
    let stop = Arc::new(AtomicBool::new(false));

    let tick_core = Arc::clone(&core);
    let tick_stop = Arc::clone(&stop);
    let tick_ms = config.tick_ms.max(1);
    let tick_thread = thread::spawn(move || {
        let step = Duration::from_millis(tick_ms);
        while !tick_stop.load(Ordering::SeqCst) {
            thread::sleep(step);
            if tick_stop.load(Ordering::SeqCst) {
                break;
            }
            let mut guard = match tick_core.lock() {
                Ok(guard) => guard,
                Err(poisoned) => poisoned.into_inner(),
            };
            guard.advance_tick();
        }
    });

    let accept_core = Arc::clone(&core);
    let accept_stop = Arc::clone(&stop);
    let accept_thread = thread::spawn(move || {
        while !accept_stop.load(Ordering::SeqCst) {
            match listener.accept() {
                Ok((stream, _peer)) => {
                    let core = Arc::clone(&accept_core);
                    let stop = Arc::clone(&accept_stop);
                    thread::spawn(move || handle_connection(stream, core, stop));
                }
                Err(err) if err.kind() == std::io::ErrorKind::WouldBlock => {
                    thread::sleep(Duration::from_millis(10));
                }
                Err(_) => break,
            }
        }
    });

    Ok(RunningServer {
        addr,
        stop,
        accept_thread: Some(accept_thread),
        tick_thread: Some(tick_thread),
    })
}

fn handle_connection(stream: TcpStream, core: Arc<Mutex<ServerCore>>, stop: Arc<AtomicBool>) {
    let _ = stream.set_nodelay(true);
    let _ = stream.set_read_timeout(Some(Duration::from_millis(150)));
    let mut writer = match stream.try_clone() {
        Ok(clone) => clone,
        Err(_) => return,
    };
    let mut reader = BufReader::new(stream);
    let mut line = String::new();
    while !stop.load(Ordering::SeqCst) {
        line.clear();
        match reader.read_line(&mut line) {
            Ok(0) => break,
            Ok(_) => {
                let trimmed = line.trim();
                if trimmed.is_empty() {
                    continue;
                }
                let reply = process_line(&core, trimmed);
                if writer.write_all(reply.as_bytes()).is_err()
                    || writer.write_all(b"\n").is_err()
                    || writer.flush().is_err()
                {
                    break;
                }
            }
            Err(err)
                if err.kind() == std::io::ErrorKind::WouldBlock
                    || err.kind() == std::io::ErrorKind::TimedOut =>
            {
                continue;
            }
            Err(_) => break,
        }
    }
}

/// Convenience: validate a client-provided protocol version against the server.
#[must_use]
pub fn protocol_supported(version: u16) -> bool {
    version == PROTOCOL_VERSION
}
