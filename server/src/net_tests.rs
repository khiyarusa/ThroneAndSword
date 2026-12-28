//! Network, persistence, auth, rate-limit and audit tests for stage 02.

use super::*;
use proptest::prelude::*;
use std::io::{BufRead, BufReader, Write};
use std::net::TcpStream;
use tns_shared::{
    BuildingKind, GameIntent, IdempotencyKey, PlayerId, ServerResponse, SimSnapshot,
    PROTOCOL_VERSION,
};

fn line_client(addr: std::net::SocketAddr) -> (BufReader<TcpStream>, TcpStream) {
    let stream = TcpStream::connect(addr).expect("connect");
    stream
        .set_read_timeout(Some(std::time::Duration::from_secs(5)))
        .unwrap();
    let reader = BufReader::new(stream.try_clone().unwrap());
    (reader, stream)
}

fn send_line(writer: &mut TcpStream, value: &serde_json::Value) -> serde_json::Value {
    let mut text = serde_json::to_string(value).unwrap();
    text.push('\n');
    writer.write_all(text.as_bytes()).unwrap();
    writer.flush().unwrap();
    let mut reader = BufReader::new(writer.try_clone().unwrap());
    let mut line = String::new();
    reader.read_line(&mut line).unwrap();
    serde_json::from_str(&line).unwrap()
}

#[test]
fn token_bucket_never_goes_negative_and_refills() {
    let mut bucket = TokenBucket::new(3.0, 2.0, 0);
    assert!(bucket.try_consume(0));
    assert!(bucket.try_consume(0));
    assert!(bucket.try_consume(0));
    assert!(!bucket.try_consume(0));
    assert!(bucket.tokens() >= 0.0);
    assert!(!bucket.try_consume(400));
    assert!(bucket.try_consume(500));
    assert!(bucket.try_consume(1000));
}

#[test]
fn sqlite_store_roundtrip_and_unique_username() {
    let dir = tempfile::tempdir().unwrap();
    let path = dir.path().join("tns.sqlite");
    let path_str = path.to_str().unwrap();
    let mut store = SqliteStore::open(path_str).unwrap();
    let player = store.create_user("cyrus_01", "hash1").unwrap();
    assert_eq!(
        store.create_user("cyrus_01", "hash2"),
        Err(StoreError::UsernameTaken)
    );
    let user = store.find_user("cyrus_01").unwrap().unwrap();
    assert_eq!(user.player_id, player);
    store.create_session("tok_hash", player).unwrap();
    assert_eq!(store.find_session("tok_hash").unwrap(), Some(player));
    store.put_world("{\"tick\":1}", "abcd", 1).unwrap();
    assert_eq!(store.get_world().unwrap().as_deref(), Some("{\"tick\":1}"));
    store
        .put_request("req_12345678", player, "{\"ok\":true}")
        .unwrap();
    assert_eq!(
        store.get_request("req_12345678").unwrap().as_deref(),
        Some("{\"ok\":true}")
    );
    assert_eq!(store.load_requests().unwrap().len(), 1);
    let entry = AuditEntry {
        tick: 2,
        player_id: player,
        request_id: IdempotencyKey::new("req_12345678").unwrap(),
        intent_kind: "ping".into(),
        outcome: "accepted".into(),
        error_code: None,
    };
    store.append_audit(&entry).unwrap();
    assert_eq!(store.load_audit().unwrap(), vec![entry]);
}

#[test]
fn server_register_login_and_intent_flow_over_tcp() {
    let store = SqliteStore::open_in_memory().unwrap();
    let mut server = start_server(Box::new(store), "127.0.0.1:0", ServerConfig::default()).unwrap();
    let (mut reader, mut writer) = line_client(server.addr);
    let request = serde_json::json!({
        "type": "register",
        "username": "farhad_01",
        "password": "sword-of-royal"
    });
    let mut text = serde_json::to_string(&request).unwrap();
    text.push('\n');
    writer.write_all(text.as_bytes()).unwrap();
    writer.flush().unwrap();
    let mut line = String::new();
    reader.read_line(&mut line).unwrap();
    let auth: serde_json::Value = serde_json::from_str(&line).unwrap();
    assert_eq!(auth["type"], "auth_ok");
    let token = auth["token"].as_str().unwrap().to_owned();
    let player_id = auth["player_id"].as_u64().unwrap();
    assert!(token.len() == 64);

    // Duplicate registration rejected with fa/en error payload.
    let dup = send_line(
        &mut writer,
        &serde_json::json!({"type":"register","username":"farhad_01","password":"another-pass"}),
    );
    assert_eq!(dup["type"], "auth_error");
    assert_eq!(dup["error"]["code"], "E_USERNAME_TAKEN");
    assert!(dup["error"]["fa"].as_str().unwrap().contains("نام کاربری"));

    // Wrong password login rejected.
    let bad = send_line(
        &mut writer,
        &serde_json::json!({"type":"login","username":"farhad_01","password":"wrong-pass-1"}),
    );
    assert_eq!(bad["type"], "auth_error");
    assert_eq!(bad["error"]["code"], "E_INVALID_CREDENTIALS");

    // Login works and returns a fresh token.
    let login = send_line(
        &mut writer,
        &serde_json::json!({"type":"login","username":"farhad_01","password":"sword-of-royal"}),
    );
    assert_eq!(login["type"], "auth_ok");
    assert_eq!(login["player_id"].as_u64().unwrap(), player_id);

    // Ping intent returns authoritative snapshot.
    let intent = serde_json::json!({
        "type": "intent",
        "token": token,
        "protocol_version": PROTOCOL_VERSION,
        "request_id": "tcp_ping_0001",
        "intent": {"type": "ping"}
    });
    let reply = send_line(&mut writer, &intent);
    assert_eq!(reply["type"], "response");
    assert_eq!(reply["response"]["ok"], true);
    let snapshot: SimSnapshot =
        serde_json::from_value(reply["response"]["snapshot"].clone()).unwrap();
    assert_eq!(snapshot.player_id, PlayerId(player_id));

    // Replay of same request_id returns replayed=true without mutation.
    let replay = send_line(&mut writer, &intent);
    assert_eq!(replay["response"]["replayed"], true);

    // Bad token is rejected.
    let unauthorized = send_line(
        &mut writer,
        &serde_json::json!({
            "type":"intent","token":"00","protocol_version":1,
            "request_id":"tcp_ping_0002","intent":{"type":"ping"}
        }),
    );
    assert_eq!(unauthorized["type"], "auth_error");
    assert_eq!(unauthorized["error"]["code"], "E_UNAUTHORIZED");

    server.stop();
}

#[test]
fn tcp_start_upgrade_persists_and_restart_is_idempotent() {
    let dir = tempfile::tempdir().unwrap();
    let db_path = dir.path().join("tns-restart.sqlite");
    let db_str = db_path.to_str().unwrap().to_owned();

    let (token, player_id, before_hash, response1) = {
        let store = SqliteStore::open(&db_str).unwrap();
        let mut server =
            start_server(Box::new(store), "127.0.0.1:0", ServerConfig::default()).unwrap();
        let (_reader, mut writer) = line_client(server.addr);
        let auth = send_line(
            &mut writer,
            &serde_json::json!({
                "type":"register","username":"rustam_01","password":"royal-pass-1"
            }),
        );
        let token = auth["token"].as_str().unwrap().to_owned();
        let player_id = auth["player_id"].as_u64().unwrap();
        let reply = send_line(
            &mut writer,
            &serde_json::json!({
                "type":"intent","token": token,"protocol_version": PROTOCOL_VERSION,
                "request_id":"persist_keep_0001",
                "intent":{"type":"start_upgrade","building":"keep"}
            }),
        );
        assert_eq!(reply["response"]["ok"], true);
        let snapshot: SimSnapshot =
            serde_json::from_value(reply["response"]["snapshot"].clone()).unwrap();
        let before_hash = snapshot.state_hash.clone();
        let stored: ServerResponse = serde_json::from_value(reply["response"].clone()).unwrap();
        server.stop();
        (token, player_id, before_hash, stored)
    };

    // Restart from the same SQLite file: state, session and idempotency survive.
    let store = SqliteStore::open(&db_str).unwrap();
    let mut server = start_server(Box::new(store), "127.0.0.1:0", ServerConfig::default()).unwrap();
    let (_reader, mut writer) = line_client(server.addr);
    let replay = send_line(
        &mut writer,
        &serde_json::json!({
            "type":"intent","token": token,"protocol_version": PROTOCOL_VERSION,
            "request_id":"persist_keep_0001",
            "intent":{"type":"start_upgrade","building":"keep"}
        }),
    );
    assert_eq!(replay["response"]["ok"], true);
    assert_eq!(replay["response"]["replayed"], true);
    let replay_snap: SimSnapshot =
        serde_json::from_value(replay["response"]["snapshot"].clone()).unwrap();
    assert_eq!(replay_snap.player_id, PlayerId(player_id));
    assert_eq!(replay_snap.state_hash, before_hash);
    assert!(!response1.replayed);
    server.stop();
}

#[test]
fn tcp_sync_returns_authoritative_snapshot_and_validates_auth() {
    let store = SqliteStore::open_in_memory().unwrap();
    let mut server = start_server(Box::new(store), "127.0.0.1:0", ServerConfig::default()).unwrap();
    let (_reader, mut writer) = line_client(server.addr);
    let auth = send_line(
        &mut writer,
        &serde_json::json!({"type":"register","username":"sync_user","password":"royal-pass-1"}),
    );
    let token = auth["token"].as_str().unwrap().to_owned();
    let player_id = auth["player_id"].as_u64().unwrap();
    let before: SimSnapshot = {
        let reply = send_line(
            &mut writer,
            &serde_json::json!({"type":"sync","token":token,"protocol_version":PROTOCOL_VERSION}),
        );
        assert_eq!(reply["type"], "sync_ok");
        serde_json::from_value(reply["snapshot"].clone()).unwrap()
    };
    assert_eq!(before.player_id, PlayerId(player_id));
    let farm = before
        .buildings
        .iter()
        .find(|b| b.kind == BuildingKind::Farm)
        .unwrap();
    assert!(!farm.upgrading);
    assert!(farm.upgrade_cost.iter().any(|c| c.amount > 0));

    // Unauthorized sync is rejected with a typed fa/en error.
    let unauthorized = send_line(
        &mut writer,
        &serde_json::json!({"type":"sync","token":"nope","protocol_version":PROTOCOL_VERSION}),
    );
    assert_eq!(unauthorized["type"], "auth_error");
    assert_eq!(unauthorized["error"]["code"], "E_UNAUTHORIZED");

    // Wrong protocol version is rejected with a typed error payload.
    let bad_version = send_line(
        &mut writer,
        &serde_json::json!({"type":"sync","token":token,"protocol_version":99}),
    );
    assert_eq!(bad_version["type"], "error");
    assert_eq!(bad_version["error"]["code"], "E_PROTOCOL_VERSION");
    server.stop();
}

#[test]
fn tcp_alliance_and_chat_flow_is_authoritative() {
    let store = SqliteStore::open_in_memory().unwrap();
    let mut server = start_server(Box::new(store), "127.0.0.1:0", ServerConfig::default()).unwrap();
    let (_reader, mut writer) = line_client(server.addr);
    let auth = send_line(
        &mut writer,
        &serde_json::json!({"type":"register","username":"chat_lord","password":"royal-pass-1"}),
    );
    let token = auth["token"].as_str().unwrap().to_owned();
    let send_intent =
        |writer: &mut TcpStream, req_id: &str, intent: serde_json::Value| -> serde_json::Value {
            send_line(
                writer,
                &serde_json::json!({
                    "type":"intent","token":token,"protocol_version":PROTOCOL_VERSION,
                    "request_id": req_id, "intent": intent
                }),
            )
        };
    let chat = send_intent(
        &mut writer,
        "chat_msg_0001",
        serde_json::json!({"type":"send_chat","channel":"kingdom","text":"Hail from TCP"}),
    );
    assert_eq!(chat["response"]["ok"], true);
    let snap: SimSnapshot = serde_json::from_value(chat["response"]["snapshot"].clone()).unwrap();
    assert!(snap
        .chats
        .iter()
        .any(|m| m.text == "Hail from TCP" && m.sender_name == "chat_lord"));
    let join = send_intent(
        &mut writer,
        "join_ally_0001",
        serde_json::json!({"type":"join_alliance","alliance_id":1}),
    );
    assert_eq!(join["response"]["ok"], true);
    let snap2: SimSnapshot = serde_json::from_value(join["response"]["snapshot"].clone()).unwrap();
    assert_eq!(snap2.my_alliance_id, Some(1));
    assert!(snap2.alliances[0]
        .members
        .iter()
        .any(|m| m.name == "chat_lord"));
    let ally_chat = send_intent(
        &mut writer,
        "chat_ally_0001",
        serde_json::json!({"type":"send_chat","channel":"alliance","text":"Shield up"}),
    );
    assert_eq!(ally_chat["response"]["ok"], true);
    let bad = send_intent(
        &mut writer,
        "chat_bad_0001",
        serde_json::json!({"type":"send_chat","channel":"kingdom","text":""}),
    );
    assert_eq!(bad["response"]["error"]["code"], "E_INVALID_CHAT_MESSAGE");
    let leave = send_intent(
        &mut writer,
        "leave_ally_0001",
        serde_json::json!({"type":"leave_alliance"}),
    );
    assert_eq!(leave["response"]["ok"], true);
    let after_leave = send_intent(
        &mut writer,
        "chat_ally_0002",
        serde_json::json!({"type":"send_chat","channel":"alliance","text":"No longer"}),
    );
    assert_eq!(
        after_leave["response"]["error"]["code"],
        "E_NOT_IN_ALLIANCE"
    );
    server.stop();
}

#[test]
fn rate_limit_rejects_bursts_with_typed_error_and_audit() {
    let store = SqliteStore::open_in_memory().unwrap();
    let config = ServerConfig {
        tick_ms: 60_000,
        rate_capacity: 3.0,
        rate_refill_per_sec: 0.01,
        sync_rate_capacity: 20.0,
        sync_rate_refill_per_sec: 10.0,
    };
    let mut core = ServerCore::new(Box::new(store), config).unwrap();
    let auth = core.handle_message(ClientMessage::Register {
        username: "rate_user".into(),
        password: "royal-pass-1".into(),
    });
    let token = match auth {
        ServerMessage::AuthOk { token, .. } => token,
        other => panic!("unexpected auth reply: {other:?}"),
    };
    let mut rejected = 0;
    for i in 0..6 {
        let msg = ClientMessage::Intent {
            token: token.clone(),
            protocol_version: PROTOCOL_VERSION,
            request_id: IdempotencyKey::new(format!("rate_ping_{i:04}")).unwrap(),
            intent: GameIntent::Ping,
        };
        if let ServerMessage::Response { response } = core.handle_message(msg) {
            if !response.ok {
                assert_eq!(response.error.unwrap().code, "E_RATE_LIMITED");
                rejected += 1;
            }
        }
    }
    assert_eq!(rejected, 3);
    let audit = core.session.audit_log();
    assert!(audit
        .iter()
        .any(|e| e.error_code.as_deref() == Some("E_RATE_LIMITED")));
}

#[test]
fn start_upgrade_applies_for_authenticated_player_only() {
    let mut core = ServerCore::new(
        Box::new(SqliteStore::open_in_memory().unwrap()),
        ServerConfig::default(),
    )
    .unwrap();
    let auth = core.handle_message(ClientMessage::Register {
        username: "takhti_01".into(),
        password: "royal-pass-2".into(),
    });
    let (token, player_id) = match auth {
        ServerMessage::AuthOk { token, player_id } => (token, player_id),
        other => panic!("unexpected auth reply: {other:?}"),
    };
    let before = core.snapshot(player_id).unwrap();
    let msg = ClientMessage::Intent {
        token,
        protocol_version: PROTOCOL_VERSION,
        request_id: IdempotencyKey::new("upgrade_keep_0001").unwrap(),
        intent: GameIntent::StartUpgrade {
            building: BuildingKind::Keep,
        },
    };
    match core.handle_message(msg) {
        ServerMessage::Response { response } => {
            assert!(response.ok);
            let snap = response.snapshot.unwrap();
            assert_ne!(snap.state_hash, before.state_hash);
            let keep = snap
                .buildings
                .iter()
                .find(|b| b.kind == BuildingKind::Keep)
                .unwrap();
            assert!(keep.upgrading);
        }
        other => panic!("unexpected reply: {other:?}"),
    }
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(64))]

    #[test]
    fn token_bucket_never_exceeds_capacity_or_goes_negative(
        capacity in 1u32..=30,
        refill in 0u32..=30,
        steps in prop::collection::vec((0u64..2000, any::<bool>()), 0..40),
    ) {
        let mut bucket = TokenBucket::new(f64::from(capacity), f64::from(refill), 0);
        let mut now = 0u64;
        for (delta, consume) in steps {
            now = now.saturating_add(delta);
            let before = bucket.tokens();
            if consume {
                let ok = bucket.try_consume(now);
                prop_assert!(bucket.tokens() >= 0.0);
                prop_assert!(bucket.tokens() <= f64::from(capacity) + 1e-9);
                if !ok {
                    prop_assert!(before < 1.0 + 1e-9);
                }
            } else {
                bucket.refill(now);
                prop_assert!(bucket.tokens() <= f64::from(capacity) + 1e-9);
                prop_assert!(bucket.tokens() >= before - 1e-9);
            }
        }
    }
}

#[test]
fn sync_polling_does_not_starve_intent_rate_budget() {
    let store = SqliteStore::open_in_memory().unwrap();
    let config = ServerConfig {
        tick_ms: 60_000,
        rate_capacity: 2.0,
        rate_refill_per_sec: 0.01,
        sync_rate_capacity: 100.0,
        sync_rate_refill_per_sec: 50.0,
    };
    let mut core = ServerCore::new(Box::new(store), config).unwrap();
    let auth = core.handle_message(ClientMessage::Register {
        username: "sync_poll_user".into(),
        password: "royal-pass-3".into(),
    });
    let token = match auth {
        ServerMessage::AuthOk { token, .. } => token,
        other => panic!("unexpected auth reply: {other:?}"),
    };
    for _ in 0..40 {
        let sync = core.handle_message(ClientMessage::Sync {
            token: token.clone(),
            protocol_version: PROTOCOL_VERSION,
        });
        assert!(
            matches!(sync, ServerMessage::SyncOk { .. }),
            "sync poll rejected: {sync:?}"
        );
    }
    for i in 0..2 {
        let msg = ClientMessage::Intent {
            token: token.clone(),
            protocol_version: PROTOCOL_VERSION,
            request_id: IdempotencyKey::new(format!("sync_poll_ping_{i:04}")).unwrap(),
            intent: GameIntent::Ping,
        };
        match core.handle_message(msg) {
            ServerMessage::Response { response } => {
                assert!(response.ok, "intent rejected: {response:?}")
            }
            other => panic!("unexpected reply: {other:?}"),
        }
    }
}
