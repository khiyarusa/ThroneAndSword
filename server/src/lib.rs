//! Throne and Sword authoritative server (stages 00-02).
//!
//! Stage 01 added the authoritative session wrapper (idempotency, audit log,
//! shared deterministic simulation). Stage 02 adds the real TCP server:
//! auth/session tokens, SQLite dev / PostgreSQL prod persistence, rate
//! limiting and JSON-lines protocol.

pub mod net;
pub mod session;
pub mod store;

pub use net::{
    process_line, protocol_supported, start_server, ClientMessage, RunningServer, ServerConfig,
    ServerCore, ServerMessage, TokenBucket,
};
pub use session::{run_demo, run_map_demo, AuditEntry, GameSession};
pub use store::{open_sqlite, open_store, SqliteStore, Store, StoreError, UserRecord};

use serde::{Deserialize, Serialize};
use tns_shared::{IntentEnvelope, Locale, LocalizationCatalog, TnsError, PROTOCOL_VERSION};

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct HealthReport {
    pub status: &'static str,
    pub game: &'static str,
    pub protocol_version: u16,
    pub locales: Vec<&'static str>,
}

/// Build the server health report. Pure and deterministic for tests.
#[must_use]
pub fn health_report() -> HealthReport {
    HealthReport {
        status: "ok",
        game: "Throne and Sword",
        protocol_version: PROTOCOL_VERSION,
        locales: vec![Locale::Fa.code(), Locale::En.code()],
    }
}

/// Authoritative entry point for an incoming intent envelope.
pub fn accept_intent(envelope: &IntentEnvelope) -> Result<&'static str, TnsError> {
    envelope.validate()?;
    Ok("accepted")
}

/// Ensure bundled localization catalogs load on the server side too.
pub fn locale_catalog(locale: Locale) -> Result<LocalizationCatalog, TnsError> {
    LocalizationCatalog::bundled(locale)
}

#[cfg(test)]
mod net_tests;
#[cfg(test)]
mod session_tests;

#[cfg(test)]
mod tests {
    use super::*;
    use proptest::prelude::*;
    use tns_shared::IdempotencyKey;

    #[test]
    fn health_reports_protocol_and_locales() {
        let report = health_report();
        assert_eq!(report.status, "ok");
        assert_eq!(report.protocol_version, PROTOCOL_VERSION);
        assert_eq!(report.locales, vec!["fa", "en"]);
        let json = serde_json::to_string(&report).unwrap();
        assert!(json.contains("Throne and Sword"));
    }

    #[test]
    fn accepts_valid_intent_and_rejects_bad_version() {
        let mut env = IntentEnvelope {
            protocol_version: PROTOCOL_VERSION,
            request_id: IdempotencyKey::new("req_abcdefgh").unwrap(),
            kind: "shell.ping".into(),
            payload: serde_json::json!({"nonce": 1}),
            sent_at_ms: 42,
        };
        assert_eq!(accept_intent(&env).unwrap(), "accepted");
        env.protocol_version = 99;
        assert!(matches!(
            accept_intent(&env),
            Err(TnsError::ProtocolVersionMismatch { .. })
        ));
    }

    #[test]
    fn server_loads_both_locales() {
        assert_eq!(
            locale_catalog(Locale::Fa)
                .unwrap()
                .get("game.title")
                .unwrap(),
            "تخت و شمشیر"
        );
        assert_eq!(
            locale_catalog(Locale::En)
                .unwrap()
                .get("game.title")
                .unwrap(),
            "Throne and Sword"
        );
    }

    proptest! {
        #[test]
        fn any_other_protocol_version_is_rejected(version in 0u16..=u16::MAX) {
            let env = IntentEnvelope {
                protocol_version: version,
                request_id: IdempotencyKey::new("req_12345678").unwrap(),
                kind: "shell.ping".into(),
                payload: serde_json::Value::Null,
                sent_at_ms: 0,
            };
            let result = accept_intent(&env);
            if version == PROTOCOL_VERSION {
                prop_assert!(result.is_ok());
            } else {
                prop_assert!(result.is_err());
                prop_assert_eq!(result.unwrap_err().code(), "E_PROTOCOL_VERSION");
            }
        }
    }
}
