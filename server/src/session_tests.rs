//! Tests for the authoritative session: idempotency, audit log, protocol
//! versioning and deterministic demo scenario.

use super::*;
use proptest::prelude::*;
use tns_shared::{
    BuildingKind, ClientRequest, GameIntent, IdempotencyKey, PlayerId, TroopCounts, WorldPos,
    PROTOCOL_VERSION,
};

fn request(key: &str, player: PlayerId, intent: GameIntent) -> ClientRequest {
    ClientRequest {
        protocol_version: PROTOCOL_VERSION,
        request_id: IdempotencyKey::new(key).unwrap(),
        player_id: player,
        intent,
    }
}

#[test]
fn idempotent_replay_does_not_apply_twice() {
    let mut session = GameSession::new();
    let p = PlayerId(1);
    let req = request(
        "idem_upgrade_0001",
        p,
        GameIntent::StartUpgrade {
            building: BuildingKind::Keep,
        },
    );
    let first = session.submit(req.clone());
    assert!(first.ok);
    assert!(!first.replayed);
    let snapshot1 = first.snapshot.unwrap();
    let second = session.submit(req);
    assert!(second.ok);
    assert!(second.replayed);
    assert_eq!(second.snapshot.unwrap().state_hash, snapshot1.state_hash);
    assert_eq!(session.audit_log().len(), 2);
    assert_eq!(session.audit_log()[0].outcome, "accepted");
    assert_eq!(session.audit_log()[1].outcome, "replay");
    // Only one upgrade timer exists and resources were spent once.
    let keep = session
        .sim
        .city(p)
        .unwrap()
        .building(BuildingKind::Keep)
        .unwrap();
    assert!(keep.upgrade.is_some());
}

#[test]
fn rejected_request_is_audited_and_mutation_free() {
    let mut session = GameSession::new();
    let p = PlayerId(1);
    let hash = session.sim.state_hash();
    let req = request(
        "bad_troops_0001",
        p,
        GameIntent::StartMarch {
            from: WorldPos::new(0, 0),
            to: WorldPos::new(5, 0),
            troops: TroopCounts::default(),
        },
    );
    let res = session.submit(req);
    assert!(!res.ok);
    assert_eq!(res.error.as_ref().unwrap().code, "E_INVALID_TROOPS");
    assert!(!res.error.as_ref().unwrap().fa.is_empty());
    assert!(!res.error.as_ref().unwrap().en.is_empty());
    assert_eq!(session.sim.state_hash(), hash);
    let entry = &session.audit_log()[0];
    assert_eq!(entry.outcome, "rejected");
    assert_eq!(entry.error_code.as_deref(), Some("E_INVALID_TROOPS"));
}

#[test]
fn protocol_mismatch_is_rejected_before_sim() {
    let mut session = GameSession::new();
    let mut req = request(
        "bad_version_0001",
        PlayerId(1),
        GameIntent::StartUpgrade {
            building: BuildingKind::Farm,
        },
    );
    req.protocol_version = PROTOCOL_VERSION + 1;
    let hash = session.sim.state_hash();
    let res = session.submit(req);
    assert!(!res.ok);
    assert_eq!(res.error.as_ref().unwrap().code, "E_PROTOCOL_VERSION");
    assert_eq!(session.sim.state_hash(), hash);
}

#[test]
fn demo_is_deterministic_and_shows_lifecycle() {
    let a = run_demo(40).unwrap();
    let b = run_demo(40).unwrap();
    assert_eq!(a, b);
    assert_eq!(a.tick, 40);
    assert_eq!(a.elapsed_ms, 10_000);
    assert_eq!(a.marches.len(), 2);
    let arrived = a
        .marches
        .iter()
        .filter(|m| m.state == tns_shared::MarchState::Arrived)
        .count();
    let outbound = a
        .marches
        .iter()
        .filter(|m| m.state == tns_shared::MarchState::Outbound)
        .count();
    assert_eq!(arrived, 1);
    assert_eq!(outbound, 1);
    let keep = a
        .buildings
        .iter()
        .find(|b| b.kind == BuildingKind::Keep)
        .unwrap();
    assert!(keep.upgrading);
    assert_eq!(keep.upgrade_remaining_ticks, 20);
    // Single build queue: the farm upgrade waits behind the keep.
    let farm = a
        .buildings
        .iter()
        .find(|b| b.kind == BuildingKind::Farm)
        .unwrap();
    assert!(!farm.upgrading);
    assert_eq!(farm.level, 1);
    assert_eq!(a.build_queue.len(), 1);
    assert_eq!(a.build_queue[0].building, BuildingKind::Farm);
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(64))]

    #[test]
    fn repeated_submissions_are_idempotent(repeats in 2usize..8, player_id in 1u64..100) {
        let mut session = GameSession::new();
        let p = PlayerId(player_id);
        session.sim.add_player(p);
        let req = request(
            "idem_repeat_0001",
            p,
            GameIntent::StartUpgrade { building: BuildingKind::Keep },
        );
        let first = session.submit(req.clone());
        prop_assert!(first.ok);
        let hash = first.snapshot.unwrap().state_hash;
        let audit_before = session.audit_log().len();
        for i in 1..repeats {
            let res = session.submit(req.clone());
            prop_assert!(res.ok);
            prop_assert!(res.replayed);
            prop_assert_eq!(res.snapshot.unwrap().state_hash, hash.clone());
            prop_assert_eq!(session.audit_log().len(), audit_before + i);
        }
    }

    #[test]
    fn random_invalid_march_never_corrupts_state(troops in prop::array::uniform4(0u32..500), dx in -2000i32..2000) {
        let mut session = GameSession::new();
        let p = PlayerId(1);
        let before = session.sim.state_hash();
        let req = request(
            "bad_march_prop_01",
            p,
            GameIntent::StartMarch {
                from: WorldPos::new(0, 0),
                to: WorldPos::new(dx, 0),
                troops: TroopCounts {
                    infantry: troops[0],
                    archer: troops[1],
                    cavalry: troops[2],
                    siege: troops[3],
                },
            },
        );
        let res = session.submit(req);
        if res.ok {
            prop_assert_ne!(session.sim.state_hash(), before);
            prop_assert!(dx != 0);
            prop_assert!((-512..=512).contains(&dx));
        } else {
            prop_assert_eq!(session.sim.state_hash(), before);
        }
    }
}
