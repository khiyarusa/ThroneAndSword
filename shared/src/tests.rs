use crate::{
    validate_locale_parity, IdempotencyKey, IntentEnvelope, Locale, LocalizationCatalog,
    ResourceStock, TnsError, PROTOCOL_VERSION,
};
use proptest::prelude::*;

#[test]
fn locale_parses_and_reports_direction() {
    assert_eq!(Locale::parse("fa"), Some(Locale::Fa));
    assert_eq!(Locale::parse("FA-ir"), Some(Locale::Fa));
    assert_eq!(Locale::parse("en_US"), Some(Locale::En));
    assert_eq!(Locale::parse("de"), None);
    assert!(Locale::Fa.is_rtl());
    assert!(!Locale::En.is_rtl());
    assert_eq!(Locale::Fa.other(), Locale::En);
}

#[test]
fn fa_and_en_catalogs_are_complete_and_parity_holds() {
    let fa = LocalizationCatalog::bundled(Locale::Fa).expect("fa catalog");
    let en = LocalizationCatalog::bundled(Locale::En).expect("en catalog");
    validate_locale_parity(&fa, &en).expect("locale parity");
    assert!(fa.strings.len() >= 20, "shell needs real copy");
    assert_eq!(fa.get("game.title").unwrap(), "تخت و شمشیر");
    assert_eq!(en.get("game.title").unwrap(), "Throne and Sword");
}

#[test]
fn errors_have_fa_and_en_messages_and_stable_codes() {
    let err = TnsError::ProtocolVersionMismatch {
        client: 0,
        server: PROTOCOL_VERSION,
    };
    assert_eq!(err.code(), "E_PROTOCOL_VERSION");
    let fa = err.user_message(Locale::Fa);
    let en = err.user_message(Locale::En);
    assert!(!fa.is_empty() && !en.is_empty());
    assert_ne!(fa, en);
    assert!(fa.chars().any(|c| ('\u{0600}'..='\u{06FF}').contains(&c)));
}

#[test]
fn resource_stock_rejects_bad_moves() {
    let mut stock = ResourceStock::new(10, 100);
    stock.apply(5, "food").unwrap();
    assert_eq!(stock.amount(), 15);
    assert!(matches!(
        stock.apply(-16, "food"),
        Err(TnsError::InsufficientResource { .. })
    ));
    assert_eq!(stock.amount(), 15);
    assert!(matches!(
        stock.apply(86, "food"),
        Err(TnsError::ResourceCapExceeded { .. })
    ));
    assert_eq!(stock.amount(), 15);
    assert_eq!(ResourceStock::new(500, 100).amount(), 100);
}

#[test]
fn intent_envelope_checks_protocol_version() {
    let key = IdempotencyKey::new("req_12345678").unwrap();
    let mut env = IntentEnvelope {
        protocol_version: PROTOCOL_VERSION,
        request_id: key,
        kind: "shell.ping".into(),
        payload: serde_json::json!({}),
        sent_at_ms: 0,
    };
    env.validate().unwrap();
    env.protocol_version = PROTOCOL_VERSION + 1;
    assert_eq!(
        env.validate(),
        Err(TnsError::ProtocolVersionMismatch {
            client: PROTOCOL_VERSION + 1,
            server: PROTOCOL_VERSION,
        })
    );
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(256))]

    #[test]
    fn resource_stock_never_negative_or_above_cap(start in 0u64..10_000, cap in 0u64..10_000, delta in -20_000i64..20_000) {
        let mut stock = ResourceStock::new(start, cap);
        let before = stock.amount();
        let result = stock.apply(delta, "gold");
        prop_assert!(stock.amount() <= stock.cap());
        match result {
            Ok(()) => {
                let expected = i128::from(before) + i128::from(delta);
                prop_assert_eq!(i128::from(stock.amount()), expected);
            }
            Err(_) => prop_assert_eq!(stock.amount(), before),
        }
    }

    #[test]
    fn idempotency_key_roundtrip(raw in "[A-Za-z0-9_-]{8,64}") {
        let key = IdempotencyKey::new(raw.clone()).unwrap();
        prop_assert_eq!(key.as_str(), raw.as_str());
        let json = serde_json::to_string(&key).unwrap();
        let back: IdempotencyKey = serde_json::from_str(&json).unwrap();
        prop_assert_eq!(back, key);
    }

    #[test]
    fn invalid_idempotency_keys_are_rejected(raw in ".{0,80}") {
        let valid_len = (8..=64).contains(&raw.len());
        let valid_chars = raw.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-');
        let should_accept = valid_len && valid_chars;
        prop_assert_eq!(IdempotencyKey::new(raw).is_ok(), should_accept);
    }
}
