//! Persistence layer: SQLite for local/dev and PostgreSQL for production.
//! Credentials and session tokens are stored only as hashes.

use crate::session::AuditEntry;
use std::time::{SystemTime, UNIX_EPOCH};
use tns_shared::{IdempotencyKey, PlayerId};

/// Durable user record.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UserRecord {
    pub player_id: PlayerId,
    pub username: String,
    pub password_hash: String,
}

/// Persistence errors with stable kinds.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum StoreError {
    #[error("username already taken")]
    UsernameTaken,
    #[error("storage backend error: {0}")]
    Backend(String),
}

impl From<tns_shared::TnsError> for StoreError {
    fn from(err: tns_shared::TnsError) -> Self {
        Self::Backend(err.to_string())
    }
}

/// Storage contract shared by SQLite and PostgreSQL backends.
pub trait Store: Send {
    fn init(&mut self) -> Result<(), StoreError>;
    fn create_user(&mut self, username: &str, password_hash: &str) -> Result<PlayerId, StoreError>;
    fn find_user(&mut self, username: &str) -> Result<Option<UserRecord>, StoreError>;
    fn create_session(&mut self, token_hash: &str, player_id: PlayerId) -> Result<(), StoreError>;
    fn find_session(&mut self, token_hash: &str) -> Result<Option<PlayerId>, StoreError>;
    fn get_world(&mut self) -> Result<Option<String>, StoreError>;
    fn put_world(
        &mut self,
        state_json: &str,
        state_hash: &str,
        tick: u64,
    ) -> Result<(), StoreError>;
    fn get_request(&mut self, request_id: &str) -> Result<Option<String>, StoreError>;
    fn load_requests(&mut self) -> Result<Vec<(String, String)>, StoreError>;
    fn put_request(
        &mut self,
        request_id: &str,
        player_id: PlayerId,
        response_json: &str,
    ) -> Result<(), StoreError>;
    fn append_audit(&mut self, entry: &AuditEntry) -> Result<(), StoreError>;
    fn load_audit(&mut self) -> Result<Vec<AuditEntry>, StoreError>;
}

fn now_ms() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_or(0, |d| i64::try_from(d.as_millis()).unwrap_or(i64::MAX))
}

const SQLITE_SCHEMA: &str = "
CREATE TABLE IF NOT EXISTS users (
    player_id INTEGER PRIMARY KEY AUTOINCREMENT,
    username TEXT NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    created_at_ms INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS sessions (
    token_hash TEXT PRIMARY KEY,
    player_id INTEGER NOT NULL,
    created_at_ms INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS world_state (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    tick INTEGER NOT NULL,
    state_hash TEXT NOT NULL,
    state_json TEXT NOT NULL,
    updated_at_ms INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS requests (
    request_id TEXT PRIMARY KEY,
    player_id INTEGER NOT NULL,
    response_json TEXT NOT NULL,
    created_at_ms INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS audit_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    tick INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    request_id TEXT NOT NULL,
    intent_kind TEXT NOT NULL,
    outcome TEXT NOT NULL,
    error_code TEXT,
    created_at_ms INTEGER NOT NULL
);
";

/// SQLite backend for local development and tests.
pub struct SqliteStore {
    conn: rusqlite::Connection,
}

impl SqliteStore {
    pub fn open(path: &str) -> Result<Self, StoreError> {
        let conn = rusqlite::Connection::open(path).map_err(backend)?;
        let mut store = Self { conn };
        store.init()?;
        Ok(store)
    }

    pub fn open_in_memory() -> Result<Self, StoreError> {
        let conn = rusqlite::Connection::open_in_memory().map_err(backend)?;
        let mut store = Self { conn };
        store.init()?;
        Ok(store)
    }
}

fn backend(err: impl std::fmt::Display) -> StoreError {
    StoreError::Backend(err.to_string())
}

impl Store for SqliteStore {
    fn init(&mut self) -> Result<(), StoreError> {
        self.conn.execute_batch(SQLITE_SCHEMA).map_err(backend)
    }

    fn create_user(&mut self, username: &str, password_hash: &str) -> Result<PlayerId, StoreError> {
        let result = self.conn.execute(
            "INSERT INTO users (username, password_hash, created_at_ms) VALUES (?1, ?2, ?3)",
            rusqlite::params![username, password_hash, now_ms()],
        );
        match result {
            Ok(_) => Ok(PlayerId(self.conn.last_insert_rowid() as u64)),
            Err(rusqlite::Error::SqliteFailure(e, _))
                if e.code == rusqlite::ErrorCode::ConstraintViolation =>
            {
                Err(StoreError::UsernameTaken)
            }
            Err(err) => Err(backend(err)),
        }
    }

    fn find_user(&mut self, username: &str) -> Result<Option<UserRecord>, StoreError> {
        let mut stmt = self
            .conn
            .prepare("SELECT player_id, username, password_hash FROM users WHERE username = ?1")
            .map_err(backend)?;
        let mut rows = stmt.query(rusqlite::params![username]).map_err(backend)?;
        if let Some(row) = rows.next().map_err(backend)? {
            let id: i64 = row.get(0).map_err(backend)?;
            Ok(Some(UserRecord {
                player_id: PlayerId(id.max(0) as u64),
                username: row.get(1).map_err(backend)?,
                password_hash: row.get(2).map_err(backend)?,
            }))
        } else {
            Ok(None)
        }
    }

    fn create_session(&mut self, token_hash: &str, player_id: PlayerId) -> Result<(), StoreError> {
        self.conn
            .execute(
                "INSERT INTO sessions (token_hash, player_id, created_at_ms) VALUES (?1, ?2, ?3)",
                rusqlite::params![token_hash, player_id.0 as i64, now_ms()],
            )
            .map_err(backend)?;
        Ok(())
    }

    fn find_session(&mut self, token_hash: &str) -> Result<Option<PlayerId>, StoreError> {
        let mut stmt = self
            .conn
            .prepare("SELECT player_id FROM sessions WHERE token_hash = ?1")
            .map_err(backend)?;
        let mut rows = stmt.query(rusqlite::params![token_hash]).map_err(backend)?;
        if let Some(row) = rows.next().map_err(backend)? {
            let id: i64 = row.get(0).map_err(backend)?;
            Ok(Some(PlayerId(id.max(0) as u64)))
        } else {
            Ok(None)
        }
    }

    fn get_world(&mut self) -> Result<Option<String>, StoreError> {
        let mut stmt = self
            .conn
            .prepare("SELECT state_json FROM world_state WHERE id = 1")
            .map_err(backend)?;
        let mut rows = stmt.query([]).map_err(backend)?;
        if let Some(row) = rows.next().map_err(backend)? {
            Ok(Some(row.get(0).map_err(backend)?))
        } else {
            Ok(None)
        }
    }

    fn put_world(
        &mut self,
        state_json: &str,
        state_hash: &str,
        tick: u64,
    ) -> Result<(), StoreError> {
        self.conn
            .execute(
                "INSERT INTO world_state (id, tick, state_hash, state_json, updated_at_ms)
                 VALUES (1, ?1, ?2, ?3, ?4)
                 ON CONFLICT(id) DO UPDATE SET
                   tick = excluded.tick,
                   state_hash = excluded.state_hash,
                   state_json = excluded.state_json,
                   updated_at_ms = excluded.updated_at_ms",
                rusqlite::params![tick as i64, state_hash, state_json, now_ms()],
            )
            .map_err(backend)?;
        Ok(())
    }

    fn get_request(&mut self, request_id: &str) -> Result<Option<String>, StoreError> {
        let mut stmt = self
            .conn
            .prepare("SELECT response_json FROM requests WHERE request_id = ?1")
            .map_err(backend)?;
        let mut rows = stmt.query(rusqlite::params![request_id]).map_err(backend)?;
        if let Some(row) = rows.next().map_err(backend)? {
            Ok(Some(row.get(0).map_err(backend)?))
        } else {
            Ok(None)
        }
    }

    fn load_requests(&mut self) -> Result<Vec<(String, String)>, StoreError> {
        let mut stmt = self
            .conn
            .prepare("SELECT request_id, response_json FROM requests ORDER BY created_at_ms ASC")
            .map_err(backend)?;
        let mut rows = stmt.query([]).map_err(backend)?;
        let mut entries = Vec::new();
        while let Some(row) = rows.next().map_err(backend)? {
            entries.push((row.get(0).map_err(backend)?, row.get(1).map_err(backend)?));
        }
        Ok(entries)
    }

    fn put_request(
        &mut self,
        request_id: &str,
        player_id: PlayerId,
        response_json: &str,
    ) -> Result<(), StoreError> {
        self.conn
            .execute(
                "INSERT OR IGNORE INTO requests (request_id, player_id, response_json, created_at_ms)
                 VALUES (?1, ?2, ?3, ?4)",
                rusqlite::params![request_id, player_id.0 as i64, response_json, now_ms()],
            )
            .map_err(backend)?;
        Ok(())
    }

    fn append_audit(&mut self, entry: &AuditEntry) -> Result<(), StoreError> {
        self.conn
            .execute(
                "INSERT INTO audit_log (tick, player_id, request_id, intent_kind, outcome, error_code, created_at_ms)
                 VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7)",
                rusqlite::params![
                    entry.tick as i64,
                    entry.player_id.0 as i64,
                    entry.request_id.as_str(),
                    entry.intent_kind,
                    entry.outcome,
                    entry.error_code,
                    now_ms()
                ],
            )
            .map_err(backend)?;
        Ok(())
    }

    fn load_audit(&mut self) -> Result<Vec<AuditEntry>, StoreError> {
        let mut stmt = self
            .conn
            .prepare(
                "SELECT tick, player_id, request_id, intent_kind, outcome, error_code
                 FROM audit_log ORDER BY id ASC",
            )
            .map_err(backend)?;
        let mut rows = stmt.query([]).map_err(backend)?;
        let mut entries = Vec::new();
        while let Some(row) = rows.next().map_err(backend)? {
            let tick: i64 = row.get(0).map_err(backend)?;
            let player_id: i64 = row.get(1).map_err(backend)?;
            let request_id_str: String = row.get(2).map_err(backend)?;
            let error_code: Option<String> = row.get(5).map_err(backend)?;
            entries.push(AuditEntry {
                tick: tick.max(0) as u64,
                player_id: PlayerId(player_id.max(0) as u64),
                request_id: IdempotencyKey::new(request_id_str)?,
                intent_kind: row.get(3).map_err(backend)?,
                outcome: row.get(4).map_err(backend)?,
                error_code,
            });
        }
        Ok(entries)
    }
}

#[cfg(feature = "postgres")]
const POSTGRES_SCHEMA: &str = "
CREATE TABLE IF NOT EXISTS users (
    player_id BIGSERIAL PRIMARY KEY,
    username TEXT NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    created_at_ms BIGINT NOT NULL
);
CREATE TABLE IF NOT EXISTS sessions (
    token_hash TEXT PRIMARY KEY,
    player_id BIGINT NOT NULL,
    created_at_ms BIGINT NOT NULL
);
CREATE TABLE IF NOT EXISTS world_state (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    tick BIGINT NOT NULL,
    state_hash TEXT NOT NULL,
    state_json TEXT NOT NULL,
    updated_at_ms BIGINT NOT NULL
);
CREATE TABLE IF NOT EXISTS requests (
    request_id TEXT PRIMARY KEY,
    player_id BIGINT NOT NULL,
    response_json TEXT NOT NULL,
    created_at_ms BIGINT NOT NULL
);
CREATE TABLE IF NOT EXISTS audit_log (
    id BIGSERIAL PRIMARY KEY,
    tick BIGINT NOT NULL,
    player_id BIGINT NOT NULL,
    request_id TEXT NOT NULL,
    intent_kind TEXT NOT NULL,
    outcome TEXT NOT NULL,
    error_code TEXT,
    created_at_ms BIGINT NOT NULL
);
";

/// PostgreSQL backend for production deployments (`--features postgres`).
#[cfg(feature = "postgres")]
pub struct PostgresStore {
    client: postgres::Client,
}

#[cfg(feature = "postgres")]
impl PostgresStore {
    pub fn connect(url: &str) -> Result<Self, StoreError> {
        let client = postgres::Client::connect(url, postgres::NoTls).map_err(backend)?;
        let mut store = Self { client };
        store.init()?;
        Ok(store)
    }
}

#[cfg(feature = "postgres")]
fn pg_backend(err: impl std::fmt::Display) -> StoreError {
    StoreError::Backend(err.to_string())
}

#[cfg(feature = "postgres")]
impl Store for PostgresStore {
    fn init(&mut self) -> Result<(), StoreError> {
        self.client
            .batch_execute(POSTGRES_SCHEMA)
            .map_err(pg_backend)
    }

    fn create_user(&mut self, username: &str, password_hash: &str) -> Result<PlayerId, StoreError> {
        let result = self.client.query_one(
            "INSERT INTO users (username, password_hash, created_at_ms) VALUES ($1, $2, $3) RETURNING player_id",
            &[&username, &password_hash, &now_ms()],
        );
        match result {
            Ok(row) => {
                let id: i64 = row.get(0);
                Ok(PlayerId(id.max(0) as u64))
            }
            Err(err) => {
                if err
                    .as_db_error()
                    .is_some_and(|db| db.code().code() == "23505")
                {
                    Err(StoreError::UsernameTaken)
                } else {
                    Err(pg_backend(err))
                }
            }
        }
    }

    fn find_user(&mut self, username: &str) -> Result<Option<UserRecord>, StoreError> {
        let rows = self
            .client
            .query(
                "SELECT player_id, username, password_hash FROM users WHERE username = $1",
                &[&username],
            )
            .map_err(pg_backend)?;
        Ok(rows.first().map(|row| UserRecord {
            player_id: PlayerId(row.get::<_, i64>(0).max(0) as u64),
            username: row.get(1),
            password_hash: row.get(2),
        }))
    }

    fn create_session(&mut self, token_hash: &str, player_id: PlayerId) -> Result<(), StoreError> {
        self.client
            .execute(
                "INSERT INTO sessions (token_hash, player_id, created_at_ms) VALUES ($1, $2, $3)",
                &[&token_hash, &(player_id.0 as i64), &now_ms()],
            )
            .map_err(pg_backend)?;
        Ok(())
    }

    fn find_session(&mut self, token_hash: &str) -> Result<Option<PlayerId>, StoreError> {
        let rows = self
            .client
            .query(
                "SELECT player_id FROM sessions WHERE token_hash = $1",
                &[&token_hash],
            )
            .map_err(pg_backend)?;
        Ok(rows
            .first()
            .map(|row| PlayerId(row.get::<_, i64>(0).max(0) as u64)))
    }

    fn get_world(&mut self) -> Result<Option<String>, StoreError> {
        let rows = self
            .client
            .query("SELECT state_json FROM world_state WHERE id = 1", &[])
            .map_err(pg_backend)?;
        Ok(rows.first().map(|row| row.get(0)))
    }

    fn put_world(
        &mut self,
        state_json: &str,
        state_hash: &str,
        tick: u64,
    ) -> Result<(), StoreError> {
        self.client
            .execute(
                "INSERT INTO world_state (id, tick, state_hash, state_json, updated_at_ms)
                 VALUES (1, $1, $2, $3, $4)
                 ON CONFLICT (id) DO UPDATE SET
                   tick = EXCLUDED.tick,
                   state_hash = EXCLUDED.state_hash,
                   state_json = EXCLUDED.state_json,
                   updated_at_ms = EXCLUDED.updated_at_ms",
                &[&(tick as i64), &state_hash, &state_json, &now_ms()],
            )
            .map_err(pg_backend)?;
        Ok(())
    }

    fn get_request(&mut self, request_id: &str) -> Result<Option<String>, StoreError> {
        let rows = self
            .client
            .query(
                "SELECT response_json FROM requests WHERE request_id = $1",
                &[&request_id],
            )
            .map_err(pg_backend)?;
        Ok(rows.first().map(|row| row.get(0)))
    }

    fn load_requests(&mut self) -> Result<Vec<(String, String)>, StoreError> {
        let rows = self
            .client
            .query(
                "SELECT request_id, response_json FROM requests ORDER BY created_at_ms ASC",
                &[],
            )
            .map_err(pg_backend)?;
        Ok(rows.iter().map(|row| (row.get(0), row.get(1))).collect())
    }

    fn put_request(
        &mut self,
        request_id: &str,
        player_id: PlayerId,
        response_json: &str,
    ) -> Result<(), StoreError> {
        self.client
            .execute(
                "INSERT INTO requests (request_id, player_id, response_json, created_at_ms)
                 VALUES ($1, $2, $3, $4) ON CONFLICT (request_id) DO NOTHING",
                &[
                    &request_id,
                    &(player_id.0 as i64),
                    &response_json,
                    &now_ms(),
                ],
            )
            .map_err(pg_backend)?;
        Ok(())
    }

    fn append_audit(&mut self, entry: &AuditEntry) -> Result<(), StoreError> {
        self.client
            .execute(
                "INSERT INTO audit_log (tick, player_id, request_id, intent_kind, outcome, error_code, created_at_ms)
                 VALUES ($1, $2, $3, $4, $5, $6, $7)",
                &[
                    &(entry.tick as i64),
                    &(entry.player_id.0 as i64),
                    &entry.request_id.as_str(),
                    &entry.intent_kind,
                    &entry.outcome,
                    &entry.error_code,
                    &now_ms(),
                ],
            )
            .map_err(pg_backend)?;
        Ok(())
    }

    fn load_audit(&mut self) -> Result<Vec<AuditEntry>, StoreError> {
        let rows = self
            .client
            .query(
                "SELECT tick, player_id, request_id, intent_kind, outcome, error_code
                 FROM audit_log ORDER BY id ASC",
                &[],
            )
            .map_err(pg_backend)?;
        let mut entries = Vec::new();
        for row in rows {
            let tick: i64 = row.get(0);
            let player_id: i64 = row.get(1);
            let request_id_str: String = row.get(2);
            let error_code: Option<String> = row.get(5);
            entries.push(AuditEntry {
                tick: tick.max(0) as u64,
                player_id: PlayerId(player_id.max(0) as u64),
                request_id: IdempotencyKey::new(request_id_str)?,
                intent_kind: row.get(3),
                outcome: row.get(4),
                error_code,
            });
        }
        Ok(entries)
    }
}

/// Open the SQLite backend by path (creates schema if missing).
pub fn open_sqlite(path: &str) -> Result<Box<dyn Store>, StoreError> {
    Ok(Box::new(SqliteStore::open(path)?))
}

#[cfg(feature = "postgres")]
/// Open the PostgreSQL backend from a `postgres://` URL.
pub fn open_postgres(url: &str) -> Result<Box<dyn Store>, StoreError> {
    Ok(Box::new(PostgresStore::connect(url)?))
}

/// Choose backend from a database spec: `postgres://...` (feature-gated) or a
/// SQLite file path.
pub fn open_store(spec: &str) -> Result<Box<dyn Store>, StoreError> {
    if spec.starts_with("postgres://") || spec.starts_with("postgresql://") {
        #[cfg(feature = "postgres")]
        {
            open_postgres(spec)
        }
        #[cfg(not(feature = "postgres"))]
        {
            Err(StoreError::Backend(
                "server built without the `postgres` feature".to_owned(),
            ))
        }
    } else {
        open_sqlite(spec)
    }
}
