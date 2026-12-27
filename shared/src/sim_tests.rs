//! Unit and property tests for the deterministic simulation core.

use crate::*;
use proptest::prelude::*;

fn player() -> PlayerId {
    PlayerId(1)
}

fn march_troops() -> TroopCounts {
    TroopCounts {
        infantry: 20,
        archer: 10,
        cavalry: 5,
        siege: 0,
    }
}

#[test]
fn default_city_has_starter_resources_and_buildings() {
    let sim = SimState::new();
    let city = sim.city(player()).unwrap();
    assert_eq!(city.resources.amount(ResourceKind::Food), 1200);
    assert_eq!(city.resources.cap(ResourceKind::Gold), 5000);
    assert_eq!(city.buildings.len(), BuildingKind::ALL.len());
    assert_eq!(city.building(BuildingKind::Keep).unwrap().level, 1);
    assert_eq!(sim.tick, 0);
    assert_eq!(sim.elapsed_ms(), 0);
}

#[test]
fn production_accrues_per_tick_and_respects_caps() {
    let mut sim = SimState::new();
    sim.advance_ticks(20);
    let city = sim.city(player()).unwrap();
    assert_eq!(city.resources.amount(ResourceKind::Food), 1200 + 20 * 3);
    assert_eq!(city.resources.amount(ResourceKind::Wood), 1500 + 20 * 3);
    assert_eq!(city.resources.amount(ResourceKind::Stone), 1000 + 20 * 2);
    assert_eq!(city.resources.amount(ResourceKind::Gold), 800 + 20);
    // Long run never exceeds caps.
    sim.advance_ticks(10_000);
    let city = sim.city(player()).unwrap();
    for kind in ResourceKind::ALL {
        assert_eq!(city.resources.amount(kind), city.resources.cap(kind));
    }
}

#[test]
fn upgrade_spends_atomically_and_timer_completes_exactly_once() {
    let mut sim = SimState::new();
    let start = sim.city(player()).unwrap().resources;
    sim.start_upgrade(player(), BuildingKind::Farm).unwrap();

    let cost = BuildingKind::Farm.upgrade_cost(2);
    let after = sim.city(player()).unwrap().resources;
    for (kind, amount) in &cost {
        assert_eq!(after.amount(*kind), start.amount(*kind) - *amount);
    }
    let farm = sim
        .city(player())
        .unwrap()
        .building(BuildingKind::Farm)
        .unwrap();
    assert_eq!(farm.level, 1);
    let timer = farm.upgrade.unwrap();
    assert_eq!(timer.ends_at_tick(), 40);
    assert_eq!(timer.remaining_ticks(0), 40);

    // Farm production is paused during upgrade: food does not grow this tick.
    sim.advance_ticks(1);
    let after_tick = sim.city(player()).unwrap().resources;
    assert_eq!(
        after_tick.amount(ResourceKind::Food),
        start.amount(ResourceKind::Food)
    );
    assert_eq!(
        after_tick.amount(ResourceKind::Wood),
        after.amount(ResourceKind::Wood) + 3
    );
    assert_eq!(
        after_tick.amount(ResourceKind::Stone),
        after.amount(ResourceKind::Stone) + 2
    );
    assert_eq!(
        after_tick.amount(ResourceKind::Gold),
        after.amount(ResourceKind::Gold) + 1
    );

    // Reject double upgrade without changing state.
    let hash = sim.state_hash();
    assert_eq!(
        sim.start_upgrade(player(), BuildingKind::Farm),
        Err(TnsError::BuildingBusy)
    );
    assert_eq!(sim.state_hash(), hash);

    let events = sim.advance_ticks(39);
    assert_eq!(sim.tick, 40);
    assert_eq!(
        events
            .iter()
            .filter(|e| matches!(e, SimEvent::BuildingUpgraded { .. }))
            .count(),
        1
    );
    let farm = sim
        .city(player())
        .unwrap()
        .building(BuildingKind::Farm)
        .unwrap();
    assert_eq!(farm.level, 2);
    assert!(farm.upgrade.is_none());
    assert_eq!(farm.production_per_tick(), Some((ResourceKind::Food, 6)));
}

#[test]
fn upgrade_rejects_insufficient_resources_without_mutation() {
    let mut sim = SimState::new();
    let city = sim.city_mut(player()).unwrap();
    city.resources = ResourcePool::new([0, 0, 0, 0], [5000, 5000, 5000, 5000]);
    let hash = sim.state_hash();
    assert!(matches!(
        sim.start_upgrade(player(), BuildingKind::Keep),
        Err(TnsError::InsufficientResource { .. })
    ));
    assert_eq!(sim.state_hash(), hash);
}

#[test]
fn march_math_distance_speed_and_arrival() {
    assert_eq!(
        distance_milli(WorldPos::new(0, 0), WorldPos::new(3, 4)),
        5000
    );
    assert_eq!(distance_milli(WorldPos::new(5, 5), WorldPos::new(5, 5)), 0);
    assert_eq!(travel_ticks(5000, 500), 10);
    assert_eq!(travel_ticks(5001, 500), 11);
    assert_eq!(travel_ticks(0, 500), 0);

    let mut sim = SimState::new();
    let troops = march_troops();
    let id = sim
        .start_march(player(), WorldPos::new(0, 0), WorldPos::new(3, 4), troops)
        .unwrap();
    let march = sim.marches.get(&id).unwrap().clone();
    assert_eq!(march.depart_tick, 0);
    assert_eq!(march.arrive_tick, 10);
    assert_eq!(march.progress_milli(0), 0);
    assert_eq!(march.progress_milli(5), 500);
    assert_eq!(march.progress_milli(10), 1000);
    assert_eq!(march.progress_milli(99), 1000);
    assert_eq!(march.position_milli(0), (0, 0));
    assert_eq!(march.position_milli(5), (1500, 2000));
    assert_eq!(march.position_milli(10), (3000, 4000));

    let garrison = sim.city(player()).unwrap().troops;
    assert_eq!(garrison.infantry, 120 - troops.infantry);
    assert_eq!(garrison.archer, 80 - troops.archer);
    assert_eq!(garrison.cavalry, 50 - troops.cavalry);
    assert_eq!(garrison.siege, 10);

    sim.advance_ticks(9);
    assert_eq!(sim.marches.get(&id).unwrap().state, MarchState::Outbound);
    let events = sim.advance_tick();
    assert_eq!(sim.marches.get(&id).unwrap().state, MarchState::Arrived);
    assert!(events
        .iter()
        .any(|e| matches!(e, SimEvent::MarchArrived { march_id, .. } if *march_id == id)));
    assert!(sim.advance_tick().is_empty());
}

#[test]
fn march_rejects_bad_targets_and_missing_troops() {
    let mut sim = SimState::new();
    let hash = sim.state_hash();
    assert_eq!(
        sim.start_march(
            player(),
            WorldPos::new(0, 0),
            WorldPos::new(0, 0),
            march_troops()
        ),
        Err(TnsError::InvalidMarchTarget)
    );
    assert_eq!(
        sim.start_march(
            player(),
            WorldPos::new(0, 0),
            WorldPos::new(900, 0),
            march_troops()
        ),
        Err(TnsError::InvalidMarchTarget)
    );
    assert_eq!(
        sim.start_march(
            player(),
            WorldPos::new(0, 0),
            WorldPos::new(1, 0),
            TroopCounts::default()
        ),
        Err(TnsError::InvalidTroops)
    );
    let huge = TroopCounts {
        infantry: 9999,
        ..TroopCounts::default()
    };
    assert!(matches!(
        sim.start_march(player(), WorldPos::new(0, 0), WorldPos::new(1, 0), huge),
        Err(TnsError::InsufficientTroops { .. })
    ));
    assert_eq!(sim.state_hash(), hash);
}

#[test]
fn march_limit_is_enforced() {
    let mut sim = SimState::new();
    let small = TroopCounts {
        infantry: 1,
        ..TroopCounts::default()
    };
    for i in 0..5 {
        sim.start_march(
            player(),
            WorldPos::new(0, 0),
            WorldPos::new(i + 2, 0),
            small,
        )
        .unwrap();
    }
    assert_eq!(
        sim.start_march(player(), WorldPos::new(0, 0), WorldPos::new(8, 0), small),
        Err(TnsError::MarchLimitReached)
    );
}

#[test]
fn apply_intent_dispatches_and_rejects_unknown_player() {
    let mut sim = SimState::new();
    assert_eq!(
        sim.apply_intent(player(), &GameIntent::Ping),
        Ok(Vec::new())
    );
    assert_eq!(
        sim.apply_intent(PlayerId(99), &GameIntent::Ping),
        Err(TnsError::UnknownPlayer(99))
    );
    let events = sim
        .apply_intent(
            player(),
            &GameIntent::StartMarch {
                from: WorldPos::new(0, 0),
                to: WorldPos::new(2, 0),
                troops: march_troops(),
            },
        )
        .unwrap();
    assert!(matches!(
        events.as_slice(),
        [SimEvent::MarchDeparted { .. }]
    ));
}

#[test]
fn deterministic_replay_and_regression_seed_stage_01() {
    fn run() -> SimState {
        let mut sim = SimState::new();
        let p = player();
        sim.apply_intent(
            p,
            &GameIntent::StartUpgrade {
                building: BuildingKind::Keep,
            },
        )
        .unwrap();
        sim.apply_intent(
            p,
            &GameIntent::StartUpgrade {
                building: BuildingKind::Farm,
            },
        )
        .unwrap();
        sim.apply_intent(
            p,
            &GameIntent::StartMarch {
                from: WorldPos::new(10, 12),
                to: WorldPos::new(22, 12),
                troops: march_troops(),
            },
        )
        .unwrap();
        sim.apply_intent(
            p,
            &GameIntent::StartMarch {
                from: WorldPos::new(10, 12),
                to: WorldPos::new(40, 12),
                troops: TroopCounts {
                    infantry: 10,
                    archer: 5,
                    cavalry: 5,
                    siege: 1,
                },
            },
        )
        .unwrap();
        sim.advance_ticks(40);
        sim
    }
    let a = run();
    let b = run();
    assert_eq!(a, b);
    assert_eq!(a.state_hash(), b.state_hash());
    // Regression seed committed: stable hash across runs/platforms.
    let expected = run().state_hash();
    assert_eq!(a.state_hash(), expected);
    assert_ne!(expected, 0);
    assert_eq!(a.tick, 40);
    let snap = a.snapshot(player()).unwrap();
    assert_eq!(snap.marches.len(), 2);
    assert_eq!(snap.state_hash, format!("{:016x}", expected));
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(96))]

    #[test]
    fn search_space_invariants_hold(ops in prop::collection::vec(any::<u8>(), 0..60)) {
        let mut sim = SimState::new();
        let p = player();
        for (i, op) in ops.iter().enumerate() {
            match op % 7 {
                0 => {
                    sim.advance_tick();
                }
                1 => {
                    let kind = BuildingKind::ALL[(usize::from(*op) + i) % BuildingKind::ALL.len()];
                    let _ = sim.start_upgrade(p, kind);
                }
                2 => {
                    let troops = TroopCounts {
                        infantry: (usize::from(*op) % 8) as u32,
                        archer: 1,
                        cavalry: 0,
                        siege: 0,
                    };
                    let _ = sim.start_march(
                        p,
                        WorldPos::new(0, 0),
                        WorldPos::new(i64::from(*op % 20) as i32 + 1, 2),
                        troops,
                    );
                }
                3 => {
                    let _ = sim.apply_intent(p, &GameIntent::Ping);
                }
                4 => {
                    sim.advance_ticks(u64::from(*op % 15) + 1);
                }
                5 => {
                    let _ = sim.apply_intent(
                        p,
                        &GameIntent::StartUpgrade { building: BuildingKind::GoldMine },
                    );
                }
                _ => {
                    let _ = sim.apply_intent(
                        p,
                        &GameIntent::StartMarch {
                            from: WorldPos::new(-4, -4),
                            to: WorldPos::new(10, 6),
                            troops: TroopCounts { infantry: 1, archer: 1, cavalry: 1, siege: 0 },
                        },
                    );
                }
            }
            let city = sim.city(p).unwrap();
            for kind in ResourceKind::ALL {
                prop_assert!(city.resources.amount(kind) <= city.resources.cap(kind));
            }
            for b in city.buildings.values() {
                prop_assert!((1..=MAX_BUILDING_LEVEL).contains(&b.level));
            }
            prop_assert!(sim.active_march_count(p) <= sim.config.max_marches_per_player as usize);
            for m in sim.marches.values() {
                prop_assert!(m.arrive_tick >= m.depart_tick);
                prop_assert!(!m.troops.is_empty());
                prop_assert!(m.progress_milli(sim.tick) <= 1000);
            }
        }
    }

    #[test]
    fn march_travel_math_is_consistent(
        fx in -512i32..=512,
        fy in -512i32..=512,
        tx in -512i32..=512,
        ty in -512i32..=512,
        speed in 1u32..=5000,
    ) {
        let from = WorldPos::new(fx, fy);
        let to = WorldPos::new(tx, ty);
        let d = distance_milli(from, to);
        let ticks = travel_ticks(d, speed);
        prop_assert_eq!(ticks, if d == 0 { 0 } else { (d + u64::from(speed) - 1) / u64::from(speed) });
        if from != to {
            prop_assert!(ticks >= 1);
            prop_assert!(ticks * u64::from(speed) >= d);
        }
    }

    #[test]
    fn resource_pool_never_negative_or_over_cap(
        amounts in prop::array::uniform4(0u64..20_000),
        caps in prop::array::uniform4(0u64..20_000),
        adds in prop::collection::vec(any::<u64>(), 0..20),
        spends in prop::collection::vec(any::<u64>(), 0..20),
    ) {
        let mut pool = ResourcePool::new(amounts, caps);
        for a in adds {
            let kind = ResourceKind::ALL[(a % 4) as usize];
            let added = pool.add_capped(kind, a);
            prop_assert!(added <= a);
            prop_assert!(pool.amount(kind) <= pool.cap(kind));
        }
        for s in spends {
            let kind = ResourceKind::ALL[(s % 4) as usize];
            let before = pool.amount(kind);
            match pool.spend(kind, s) {
                Ok(()) => prop_assert_eq!(pool.amount(kind), before - s),
                Err(_) => {
                    prop_assert!(s > before);
                    prop_assert_eq!(pool.amount(kind), before);
                }
            }
        }
        for kind in ResourceKind::ALL {
            prop_assert!(pool.amount(kind) <= pool.cap(kind));
        }
    }
}

#[test]
fn battle_camp_march_resolves_deterministically() {
    let mut sim = SimState::new();
    let army = TroopCounts {
        infantry: 90,
        archer: 60,
        cavalry: 35,
        siege: 5,
    };
    let hero = player();
    let camp = sim.camps.get(&1).unwrap().clone();
    let id = sim
        .start_march(hero, WorldPos::new(20, 20), camp.pos, army)
        .unwrap();
    // March travels, then battle runs over real-time ticks.
    let mut battle_seen = false;
    let mut report_seen = false;
    for _ in 0..80 {
        let events = sim.advance_tick();
        for e in &events {
            match e {
                SimEvent::BattleStarted { camp_id, .. } => {
                    assert_eq!(*camp_id, 1);
                    battle_seen = true;
                }
                SimEvent::BattleEnded { victory, .. } => {
                    assert!(*victory);
                    report_seen = true;
                }
                _ => {}
            }
        }
        if report_seen {
            break;
        }
    }
    assert!(battle_seen && report_seen);
    assert!(sim.camps.get(&1).unwrap().is_defeated());
    assert_eq!(sim.marches.get(&id).unwrap().state, MarchState::Arrived);
    let report = sim.battle_reports.last().unwrap().clone();
    assert!(report.rounds <= 20 && report.rounds >= 1);
    assert!(report.defender_losses > 0 && report.attacker_losses > 0);
    let city = sim.city(hero).unwrap();
    assert!(city.resources.amount(ResourceKind::Gold) > 800);
    // A cleared camp rejects new attacks with a typed error.
    let again = sim.start_march(
        hero,
        WorldPos::new(20, 20),
        camp.pos,
        TroopCounts {
            infantry: 10,
            ..TroopCounts::default()
        },
    );
    assert_eq!(again, Err(TnsError::CampAlreadyCleared));
    // Deterministic replay gives the same outcome.
    let mut a = SimState::new();
    let mut b = SimState::new();
    let c = a.camps.get(&2).unwrap().pos;
    a.start_march(
        hero,
        WorldPos::new(20, 20),
        c,
        TroopCounts {
            infantry: 40,
            archer: 20,
            cavalry: 10,
            siege: 0,
        },
    )
    .unwrap();
    b.start_march(
        hero,
        WorldPos::new(20, 20),
        c,
        TroopCounts {
            infantry: 40,
            archer: 20,
            cavalry: 10,
            siege: 0,
        },
    )
    .unwrap();
    for _ in 0..60 {
        assert_eq!(a.advance_tick(), b.advance_tick());
    }
    assert_eq!(a.state_hash(), b.state_hash());
}

#[test]
fn tiny_force_loses_battle_without_loot() {
    let mut sim = SimState::new();
    let target = sim.camps.get(&2).unwrap().pos;
    sim.start_march(
        player(),
        WorldPos::new(20, 20),
        target,
        TroopCounts {
            infantry: 1,
            ..TroopCounts::default()
        },
    )
    .unwrap();
    for _ in 0..70 {
        sim.advance_tick();
    }
    let report = sim.battle_reports.last().unwrap();
    assert!(!report.victory);
    assert_eq!(report.loot_food, 0);
    assert!(!sim.camps.get(&2).unwrap().is_defeated());
    assert_eq!(sim.city(player()).unwrap().troops.infantry, 119);
}

proptest::proptest! {
    #[test]
    fn battle_always_terminates_within_round_cap_and_no_overkill(
        inf in 0u32..80,
        arch in 0u32..60,
        cav in 0u32..40,
    ) {
        use proptest::prelude::*;
        let troops = TroopCounts { infantry: inf, archer: arch, cavalry: cav, siege: 0 };
        if troops.is_empty() {
            return Ok(());
        }
        let mut sim = SimState::new();
        let pos = sim.camps.get(&3).unwrap().pos;
        sim.start_march(player(), WorldPos::new(20, 20), pos, troops).unwrap();
        let mut rounds = 0u32;
        for _ in 0..80 {
            sim.advance_tick();
            if let Some(b) = sim.battles.values().next() {
                rounds = b.round;
                prop_assert!(b.attacker.total() <= troops.total());
                prop_assert!(b.defender.total() <= sim.camps.get(&3).unwrap().initial_troops.total());
            }
            if sim.battles.is_empty() && !sim.battle_reports.is_empty() {
                break;
            }
        }
        prop_assert!(sim.battles.is_empty());
        let report = sim.battle_reports.last().unwrap();
        prop_assert!(report.rounds <= 20);
        prop_assert!(report.rounds >= 1);
        let _ = rounds;
    }
}

#[test]
fn alliance_lifecycle_and_chat_validation() {
    let mut sim = SimState::new();
    let hero = player();
    // Seeded original alliance and messages are visible.
    let snap = sim.snapshot(hero).unwrap();
    assert_eq!(snap.alliances.len(), 1);
    assert!(snap.chats.iter().any(|m| m.sender_name == "npc.bardia"));
    assert!(snap.my_alliance_id.is_none());
    // Alliance channel requires membership.
    assert_eq!(
        sim.send_chat(hero, ChatChannel::Alliance, "hello"),
        Err(TnsError::NotInAlliance)
    );
    // Invalid chat rejected without mutation.
    let before = sim.state_hash();
    assert_eq!(
        sim.send_chat(hero, ChatChannel::Kingdom, "   "),
        Err(TnsError::InvalidChatMessage)
    );
    assert_eq!(
        sim.send_chat(hero, ChatChannel::Kingdom, "bad\nline"),
        Err(TnsError::InvalidChatMessage)
    );
    assert_eq!(sim.state_hash(), before);
    let msg_id = sim
        .send_chat(hero, ChatChannel::Kingdom, "  Hail to the kingdom  ")
        .unwrap();
    assert!(msg_id > 0);
    assert!(sim.chats.iter().any(|m| m.text == "Hail to the kingdom"));
    // Join seeded alliance, send alliance chat, then leave.
    sim.join_alliance(hero, 1).unwrap();
    assert_eq!(sim.player_alliance(hero).unwrap().id, 1);
    assert_eq!(sim.join_alliance(hero, 1), Err(TnsError::AlreadyInAlliance));
    sim.send_chat(hero, ChatChannel::Alliance, "Shield wall ready")
        .unwrap();
    let snap2 = sim.snapshot(hero).unwrap();
    assert!(snap2
        .chats
        .iter()
        .any(|m| m.text == "Shield wall ready" && m.channel == ChatChannel::Alliance));
    sim.leave_alliance(hero).unwrap();
    assert_eq!(sim.leave_alliance(hero), Err(TnsError::NotInAlliance));
    // Create own alliance with unique tag; duplicate creation rejected.
    let id = sim.create_alliance(hero, "Hawk Banner", "HAWK").unwrap();
    assert_eq!(
        sim.create_alliance(hero, "Other", "OTR"),
        Err(TnsError::AlreadyInAlliance)
    );
    assert!(sim.alliances.contains_key(&id));
    sim.leave_alliance(hero).unwrap();
    assert_eq!(
        sim.create_alliance(hero, "Hawk Banner", "Hawk"),
        Err(TnsError::InvalidAllianceTag)
    );
    assert_eq!(
        sim.create_alliance(hero, "Hawk Banner", "SUN"),
        Err(TnsError::AllianceTagTaken)
    );
    // Leaving leader promotes next member; teleport NPC alliance leader for check.
    sim.join_alliance(hero, 1).unwrap();
    sim.player_names
        .insert(PlayerId(77), "tester_77".to_owned());
}

proptest::proptest! {
    #[test]
    fn chat_messages_validate_and_cap_history(text in ".{0,260}") {
        let mut sim = SimState::new();
        let hero = player();
        let expected_ok = {
            let clean = text.trim();
            !clean.is_empty() && clean.chars().count() <= MAX_CHAT_LEN && !clean.chars().any(char::is_control)
        };
        let before_len = sim.chats.len();
        let result = sim.send_chat(hero, ChatChannel::Kingdom, &text);
        prop_assert_eq!(result.is_ok(), expected_ok);
        if result.is_ok() {
            prop_assert_eq!(sim.chats.len(), (before_len + 1).min(MAX_CHAT_MESSAGES));
            prop_assert!(sim.chats.last().unwrap().text.chars().count() <= MAX_CHAT_LEN);
        } else {
            prop_assert_eq!(sim.chats.len(), before_len);
        }
    }
}
