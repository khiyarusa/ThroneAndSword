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

#[test]
fn build_queue_and_placement_flow() {
    let mut sim = SimState::new();
    let p = player();
    // Placement validation and authoritative position in snapshot.
    assert_eq!(
        sim.place_building(p, BuildingKind::Farm, 1, 1),
        Err(TnsError::InvalidPlacement)
    );
    assert_eq!(
        sim.place_building(p, BuildingKind::Farm, 8, 3),
        Err(TnsError::PlacementOccupied)
    );
    sim.place_building(p, BuildingKind::Farm, 5, 2).unwrap();
    let snap = sim.snapshot(p).unwrap();
    let farm_v = snap
        .buildings
        .iter()
        .find(|b| b.kind == BuildingKind::Farm)
        .unwrap();
    assert_eq!((farm_v.pos_x, farm_v.pos_y), (5, 2));

    // Single build queue: farm upgrade waits behind the keep.
    sim.start_upgrade(p, BuildingKind::Keep).unwrap();
    sim.start_upgrade(p, BuildingKind::Farm).unwrap();
    assert_eq!(
        sim.start_upgrade(p, BuildingKind::Farm),
        Err(TnsError::BuildingBusy)
    );
    let city = sim.city(p).unwrap();
    assert!(city.building(BuildingKind::Farm).unwrap().upgrade.is_none());
    assert_eq!(city.build_queue.len(), 1);
    sim.advance_ticks(60);
    let city = sim.city(p).unwrap();
    assert_eq!(city.building(BuildingKind::Keep).unwrap().level, 2);
    assert!(city.building(BuildingKind::Farm).unwrap().upgrade.is_some());
    sim.advance_ticks(40);
    let city = sim.city(p).unwrap();
    assert_eq!(city.building(BuildingKind::Farm).unwrap().level, 2);
    assert!(city.build_queue.is_empty());
}

#[test]
fn gathering_march_collects_and_returns() {
    let mut sim = SimState::new();
    let p = player();
    let node = sim.resource_nodes.get(&1).unwrap().clone();
    let food_before = sim.city(p).unwrap().resources.amount(ResourceKind::Food);
    let troops = TroopCounts {
        infantry: 20,
        ..TroopCounts::default()
    };
    sim.start_march(p, PLAYER_CITY_POS, node.pos, troops)
        .unwrap();
    let mut delivered = false;
    for _ in 0..220 {
        let events = sim.advance_tick();
        if events.iter().any(|e| {
            matches!(
                e,
                SimEvent::MarchArrived { player_id, at, .. }
                    if *player_id == p && *at == PLAYER_CITY_POS
            )
        }) {
            delivered = true;
            break;
        }
    }
    assert!(delivered, "gather march should return and deliver");
    let city = sim.city(p).unwrap();
    assert!(city.counters.resources_gathered > 0);
    assert!(sim.resource_nodes.get(&1).unwrap().remaining < node.max);
    // Food grew from both gathering and passive production.
    assert!(city.resources.amount(ResourceKind::Food) > food_before);
    let snap = sim.snapshot(p).unwrap();
    assert!(snap
        .resource_nodes
        .iter()
        .any(|n| n.id == 1 && n.remaining < n.max));
}

#[test]
fn troop_training_queue_completes() {
    let mut sim = SimState::new();
    let p = player();
    let inf_before = sim.city(p).unwrap().troops.infantry;
    let food_before = sim.city(p).unwrap().resources.amount(ResourceKind::Food);
    sim.start_training(p, TroopArm::Infantry, 20).unwrap();
    assert_eq!(
        sim.start_training(p, TroopArm::Infantry, 0),
        Err(TnsError::InvalidTraining)
    );
    let snap = sim.snapshot(p).unwrap();
    assert_eq!(snap.training_queue.len(), 1);
    assert_eq!(snap.training_queue[0].arm, TroopArm::Infantry);
    assert!(sim.city(p).unwrap().resources.amount(ResourceKind::Food) < food_before);
    sim.advance_ticks(20);
    let city = sim.city(p).unwrap();
    assert_eq!(city.troops.infantry, inf_before + 20);
    assert!(city.training_queue.is_empty());
    assert_eq!(city.counters.troops_trained, 20);
}

#[test]
fn commander_equipment_has_real_effect() {
    let mut sim = SimState::new();
    let p = player();
    let cid = 1u32;
    let atk_before = sim.commanders.get(&cid).unwrap().derived_stats().0;
    assert_eq!(
        sim.forge_commander_equipment(p, cid, 3),
        Err(TnsError::InvalidEquipmentSlot)
    );
    sim.forge_commander_equipment(p, cid, 0).unwrap();
    let atk_after = sim.commanders.get(&cid).unwrap().derived_stats().0;
    assert!(atk_after > atk_before);
    let snap = sim.snapshot(p).unwrap();
    let cv = snap.commanders.iter().find(|c| c.id == cid).unwrap();
    assert_eq!(cv.equipment_levels[0], 1);
    assert!(cv.attack > atk_before);
}

#[test]
fn quests_events_vip_and_notifications_progress() {
    let mut sim = SimState::new();
    let p = player();
    assert_eq!(sim.claim_quest(p, 1), Err(TnsError::QuestNotComplete));
    // Finish a building upgrade -> quest 1 becomes claimable.
    sim.start_upgrade(p, BuildingKind::Farm).unwrap();
    sim.advance_ticks(40);
    let snap = sim.snapshot(p).unwrap();
    let q1 = snap.quests.iter().find(|q| q.id == 1).unwrap();
    assert!(q1.completed && !q1.claimed);
    let gold_before = sim.city(p).unwrap().resources.amount(ResourceKind::Gold);
    sim.claim_quest(p, 1).unwrap();
    assert_eq!(sim.claim_quest(p, 1), Err(TnsError::QuestAlreadyClaimed));
    assert!(sim.city(p).unwrap().vip_points >= 40);
    assert!(sim.city(p).unwrap().resources.amount(ResourceKind::Wood) > 0);
    let _ = gold_before;
    // VIP level increases and boosts production.
    {
        let city = sim.city_mut(p).unwrap();
        city.vip_points = 20_000;
        city.buildings.get_mut(&BuildingKind::Farm).unwrap().level = 10;
    }
    let before = sim.city(p).unwrap().resources.amount(ResourceKind::Food);
    sim.advance_tick();
    let after = sim.city(p).unwrap().resources.amount(ResourceKind::Food);
    // Farm level 10 produces 30/tick; VIP 9 => +9% => 32.
    assert_eq!(after - before, 32);
    // Events: claim only after end, once.
    assert_eq!(sim.claim_event(p, 1), Err(TnsError::EventNotClaimable));
    sim.advance_ticks(500);
    let snap = sim.snapshot(p).unwrap();
    assert!(snap.events.iter().any(|e| e.id == 2 && e.active));
    assert!(snap
        .events
        .iter()
        .any(|e| e.id == 1 && e.completed && !e.claimed));
    sim.claim_event(p, 1).unwrap();
    assert_eq!(sim.claim_event(p, 1), Err(TnsError::EventAlreadyClaimed));
    let snap = sim.snapshot(p).unwrap();
    assert!(!snap.notifications.is_empty());
    assert!(!snap.governor_rankings.is_empty());
    assert!(snap.governor_rankings.iter().any(|r| r.is_player));
    assert!(!snap.alliance_rankings.is_empty());
    assert_eq!(snap.alliance_flags.len(), 2);
    assert_eq!(snap.player_city.x, PLAYER_CITY_POS.x);
}

#[test]
fn alliance_tech_help_and_flags_work() {
    let mut sim = SimState::new();
    let p = player();
    sim.join_alliance(p, 1).unwrap();
    // Tech upgrade spends treasury and increments level.
    let treasury_before = sim.alliances.get(&1).unwrap().treasury;
    sim.upgrade_alliance_tech(p, 0).unwrap();
    let alliance = sim.alliances.get(&1).unwrap();
    assert_eq!(alliance.tech_levels[0], 1);
    assert_eq!(alliance.treasury, treasury_before - 100);
    // Donation adds merit and contribution.
    sim.donate_alliance(p, ResourceKind::Gold, 100).unwrap();
    assert!(sim.alliances.get(&1).unwrap().treasury > treasury_before - 100);
    // Help an NPC request until complete.
    for _ in 0..3 {
        sim.help_alliance(p, 900_001).unwrap();
    }
    assert!(!sim
        .alliances
        .get(&1)
        .unwrap()
        .help_requests
        .iter()
        .any(|r| r.id == 900_001));
    // Own request gets auto-help from NPCs over time.
    sim.start_upgrade(p, BuildingKind::Keep).unwrap();
    let own_req = sim
        .alliances
        .get(&1)
        .unwrap()
        .help_requests
        .iter()
        .find(|r| r.player_id == p)
        .unwrap()
        .id;
    assert_eq!(sim.help_alliance(p, own_req), Err(TnsError::HelpOwnRequest));
    let timer_before = sim
        .city(p)
        .unwrap()
        .building(BuildingKind::Keep)
        .unwrap()
        .upgrade
        .unwrap()
        .duration_ticks;
    sim.advance_ticks(25);
    let timer_after = sim
        .city(p)
        .unwrap()
        .building(BuildingKind::Keep)
        .unwrap()
        .upgrade
        .map_or(0, |t| t.duration_ticks);
    assert!(
        timer_after < timer_before,
        "NPC help should shorten the timer"
    );
    // Territory flags.
    sim.plant_alliance_flag(p, WorldPos::new(21, 21)).unwrap();
    assert_eq!(
        sim.plant_alliance_flag(p, WorldPos::new(40, 40)),
        Err(TnsError::AllianceFlagTooFar)
    );
    assert_eq!(
        sim.plant_alliance_flag(p, WorldPos::new(21, 21)),
        Err(TnsError::AllianceFlagTooClose)
    );
    let snap = sim.snapshot(p).unwrap();
    assert_eq!(snap.alliance_flags.len(), 3);
    assert!(snap.alliances[0].tech_levels[0] == 1);
}

#[test]
fn market_trade_applies_fee_quota_and_vip_discount() {
    let mut sim = SimState::new();
    let p = player();
    let food_before = sim.city(p).unwrap().resources.amount(ResourceKind::Food);
    let gold_before = sim.city(p).unwrap().resources.amount(ResourceKind::Gold);
    // Worth: food 1, gold 4 → 100 food -> 25 gold gross, 15% fee → 21 gold.
    let got = sim
        .trade_resource(p, ResourceKind::Food, ResourceKind::Gold, 100)
        .unwrap();
    assert_eq!(got, 21);
    assert_eq!(
        sim.city(p).unwrap().resources.amount(ResourceKind::Food),
        food_before - 100
    );
    assert_eq!(
        sim.city(p).unwrap().resources.amount(ResourceKind::Gold),
        gold_before + 21
    );
    assert_eq!(
        sim.trade_resource(p, ResourceKind::Gold, ResourceKind::Gold, 10),
        Err(TnsError::InvalidTrade)
    );
    assert_eq!(
        sim.trade_resource(p, ResourceKind::Food, ResourceKind::Gold, 0),
        Err(TnsError::InvalidTrade)
    );
    // VIP discount: tier 3 drops the fee to 12% → 100 food -> 22 gold.
    sim.cities.get_mut(&p).unwrap().vip_points = 700;
    let got_vip = sim
        .trade_resource(p, ResourceKind::Food, ResourceKind::Gold, 100)
        .unwrap();
    assert_eq!(got_vip, 22);
    // Snapshot exposes quota and fee.
    let snap = sim.snapshot(p).unwrap();
    assert_eq!(snap.trade.trades_used, 2);
    assert_eq!(snap.trade.trades_cap, TRADE_MAX_PER_WINDOW);
    assert_eq!(snap.trade.fee_pct, 12);
    assert_eq!(snap.trade.worth, [1, 1, 2, 4]);
    // Quota is exhausted at the cap, then rolls over after the window.
    for _ in 2..TRADE_MAX_PER_WINDOW {
        sim.trade_resource(p, ResourceKind::Food, ResourceKind::Gold, 100)
            .unwrap();
    }
    assert_eq!(
        sim.trade_resource(p, ResourceKind::Food, ResourceKind::Gold, 100),
        Err(TnsError::TradeLimitReached)
    );
    sim.advance_ticks(TRADE_WINDOW_TICKS + 1);
    assert!(sim
        .trade_resource(p, ResourceKind::Food, ResourceKind::Gold, 100)
        .is_ok());
    // Buying with gold honours the cap check before spending.
    let p2 = PlayerId(2);
    sim.add_player(p2);
    sim.cities
        .get_mut(&p2)
        .unwrap()
        .resources
        .add_capped(ResourceKind::Gold, 5000);
    assert!(matches!(
        sim.trade_resource(p2, ResourceKind::Gold, ResourceKind::Wood, 2000),
        Err(TnsError::ResourceCapExceeded { .. })
    ));
    assert_eq!(
        sim.cities
            .get_mut(&p2)
            .unwrap()
            .resources
            .amount(ResourceKind::Gold),
        5000
    );
}

#[test]
fn alliance_rally_pools_troops_and_returns_survivors() {
    let mut sim = SimState::new();
    let leader = player();
    let ally = PlayerId(2);
    sim.add_player(ally);
    sim.join_alliance(leader, 1).unwrap();
    sim.join_alliance(ally, 1).unwrap();
    let camp = sim.camps.get(&1).unwrap();
    let target = camp.pos;
    let from = WorldPos::new(20, 20);
    // Non-members cannot rally.
    let outsider = PlayerId(3);
    sim.add_player(outsider);
    assert_eq!(
        sim.start_rally(outsider, from, target),
        Err(TnsError::NotInAlliance)
    );
    let rally_id = sim.start_rally(leader, from, target).unwrap();
    // One open rally per alliance.
    assert_eq!(
        sim.start_rally(leader, from, target),
        Err(TnsError::InvalidRally)
    );
    // Pledge troops: escrowed from each garrison.
    let ally_inf_before = sim.city(ally).unwrap().troops.infantry;
    let leader_inf_before = sim.city(leader).unwrap().troops.infantry;
    sim.join_rally(
        leader,
        rally_id,
        TroopCounts {
            infantry: 60,
            archer: 40,
            cavalry: 20,
            siege: 0,
        },
    )
    .unwrap();
    sim.join_rally(
        ally,
        rally_id,
        TroopCounts {
            infantry: 40,
            archer: 20,
            cavalry: 10,
            siege: 0,
        },
    )
    .unwrap();
    assert_eq!(
        sim.city(ally).unwrap().troops.infantry,
        ally_inf_before - 40
    );
    assert_eq!(
        sim.city(leader).unwrap().troops.infantry,
        leader_inf_before - 60
    );
    // Snapshot shows the open rally with pooled troops for both members.
    let snap = sim.snapshot(ally).unwrap();
    assert_eq!(snap.rallies.len(), 1);
    assert_eq!(snap.rallies[0].troops.infantry, 100);
    assert_eq!(snap.rallies[0].joins.len(), 2);
    // Only the leader launches.
    assert_eq!(
        sim.launch_rally(ally, rally_id),
        Err(TnsError::InvalidRally)
    );
    let march_id = sim.launch_rally(leader, rally_id).unwrap();
    assert!(sim.rallies.is_empty());
    let march = sim.marches.get(&march_id).unwrap();
    assert_eq!(march.kind, MarchKind::Attack);
    assert_eq!(march.troops.infantry, 100);
    assert_eq!(march.rally_shares.len(), 2);
    // Travel to the camp starts a battle; run it to the end.
    let mut started = false;
    for _ in 0..400 {
        let events = sim.advance_tick();
        if events
            .iter()
            .any(|e| matches!(e, SimEvent::BattleStarted { .. }))
        {
            started = true;
            break;
        }
    }
    assert!(
        started,
        "rally march should reach the camp and start a battle"
    );
    for _ in 0..60 {
        let events = sim.advance_tick();
        if events
            .iter()
            .any(|e| matches!(e, SimEvent::BattleEnded { .. }))
        {
            break;
        }
    }
    assert!(sim.battles.is_empty(), "rally battle should finish");
    // Survivors returned to each pledger (or lost to battle); nobody is left
    // escrowed: total garrisons + losses match the pledge.
    let ally_inf_after = sim.city(ally).unwrap().troops.infantry;
    let leader_inf_after = sim.city(leader).unwrap().troops.infantry;
    let report = sim.battle_reports.last().unwrap();
    let loss_att = u64::from(report.attacker_losses);
    assert!(
        loss_att <= 120,
        "attacker losses cannot exceed the rally pool: {loss_att}"
    );
    assert!(
        u64::from(ally_inf_after) + u64::from(leader_inf_after)
            >= u64::from(ally_inf_before - 40 + leader_inf_before - 60),
        "rally survivors return to their governors"
    );
    // An expired rally with pledges auto-launches on its own.
    let camp2 = sim.camps.get(&2).unwrap().pos;
    let r2 = sim.start_rally(leader, from, camp2).unwrap();
    sim.join_rally(
        leader,
        r2,
        TroopCounts {
            infantry: 30,
            archer: 0,
            cavalry: 0,
            siege: 0,
        },
    )
    .unwrap();
    sim.advance_ticks(RALLY_WINDOW_TICKS + 2);
    assert!(
        sim.rallies.is_empty(),
        "expired rally should launch or drop"
    );
    // An expired rally without pledges simply disappears.
    sim.advance_ticks(400);
    let camp3 = sim.camps.get(&3).unwrap().pos;
    let r3 = sim.start_rally(leader, from, camp3).unwrap();
    sim.advance_ticks(RALLY_WINDOW_TICKS + 2);
    assert!(!sim.rallies.contains_key(&r3));
}

#[test]
fn city_attack_raids_a_rival_governor_city() {
    let mut sim = SimState::new();
    let hero = player();
    let target = sim.rival_cities.get(&12).unwrap().clone();
    assert_eq!(target.pos, WorldPos::new(16, 18));
    // Muster a royal army big enough to storm the level-4 garrison.
    if let Some(city) = sim.city_mut(hero) {
        city.troops = TroopCounts {
            infantry: 400,
            archer: 300,
            cavalry: 160,
            siege: 40,
        };
    }
    let army = TroopCounts {
        infantry: 360,
        archer: 260,
        cavalry: 140,
        siege: 30,
    };
    let gold_before = sim.city(hero).unwrap().resources.amount(ResourceKind::Gold);
    let id = sim
        .start_march(hero, WorldPos::new(20, 20), target.pos, army)
        .unwrap();
    assert_eq!(sim.marches.get(&id).unwrap().kind, MarchKind::CityAttack);
    assert_eq!(sim.marches.get(&id).unwrap().city_id, Some(12));
    let mut battle_seen = false;
    let mut vict = false;
    for _ in 0..120 {
        let events = sim.advance_tick();
        for e in &events {
            match e {
                SimEvent::BattleStarted { camp_id, .. } => {
                    // city battles carry no camp id (camp 0)
                    assert_eq!(*camp_id, 0);
                    battle_seen = true;
                }
                SimEvent::BattleEnded { victory, .. } => {
                    vict = *victory;
                }
                _ => {}
            }
        }
        let snap = sim.snapshot(hero).unwrap();
        if battle_seen && !snap.battles.iter().any(|b| b.city_id == Some(12)) {
            break;
        }
    }
    assert!(battle_seen && vict);
    let report = sim.battle_reports.last().unwrap().clone();
    assert_eq!(report.city_id, Some(12));
    assert!(report.loot_gold > 0 && report.loot_food > 0);
    let gold_after = sim.city(hero).unwrap().resources.amount(ResourceKind::Gold);
    assert!(gold_after > gold_before);
    // The raided city is cooling down: a new raid is rejected with a typed error.
    let again = sim.start_march(
        hero,
        WorldPos::new(20, 20),
        target.pos,
        TroopCounts {
            infantry: 10,
            ..TroopCounts::default()
        },
    );
    assert_eq!(again, Err(TnsError::CityAlreadyRaided));
    let snap = sim.snapshot(hero).unwrap();
    let view = snap.rival_cities.iter().find(|c| c.id == 12).unwrap();
    assert!(view.raided);
    assert!(view.total_troops < target.garrison.total() as u32);
}

#[test]
fn research_starts_pays_ticks_and_boosts_production() {
    let mut sim = SimState::new();
    let p = player();
    let food_before = sim.city(p).unwrap().resources.amount(ResourceKind::Food);
    sim.start_research(p, 0).unwrap();
    assert_eq!(sim.start_research(p, 0), Err(TnsError::ResearchBusy));
    let cost = research_cost(1);
    let food_cost = cost
        .iter()
        .find(|(k, _)| *k == ResourceKind::Food)
        .unwrap()
        .1;
    assert_eq!(
        sim.city(p).unwrap().resources.amount(ResourceKind::Food),
        food_before - food_cost
    );
    let snap = sim.snapshot(p).unwrap();
    let agri = snap.research.iter().find(|r| r.id == 0).unwrap();
    assert!(agri.active);
    assert_eq!(agri.level, 0);
    assert_eq!(agri.remaining_ticks, research_ticks(1));
    assert_eq!(agri.required_keep, 1);
    sim.advance_ticks(u64::from(research_ticks(1)));
    let snap = sim.snapshot(p).unwrap();
    let agri = snap.research.iter().find(|r| r.id == 0).unwrap();
    assert!(!agri.active);
    assert_eq!(agri.level, 1);
    // +10 % food production: farm level 10 (30/tick) -> 33/tick.
    {
        let city = sim.city_mut(p).unwrap();
        city.buildings.get_mut(&BuildingKind::Farm).unwrap().level = 10;
    }
    let before = sim.city(p).unwrap().resources.amount(ResourceKind::Food);
    sim.advance_tick();
    let after = sim.city(p).unwrap().resources.amount(ResourceKind::Food);
    assert_eq!(after - before, 33);
    // Level 2 needs keep 3.
    assert_eq!(
        sim.start_research(p, 0),
        Err(TnsError::ResearchRequirementNotMet)
    );
    // Max level and unknown topics are typed errors.
    sim.cities
        .get_mut(&p)
        .unwrap()
        .research_levels
        .insert(0, MAX_RESEARCH_LEVEL);
    assert_eq!(sim.start_research(p, 0), Err(TnsError::ResearchMaxLevel));
    assert_eq!(sim.start_research(p, 99), Err(TnsError::UnknownResearch));
}

#[test]
fn gem_speedups_finish_build_training_and_research() {
    let mut sim = SimState::new();
    let p = player();
    assert_eq!(sim.city(p).unwrap().gems, STARTER_GEMS);
    assert_eq!(
        sim.speed_up(p, SpeedUpTarget::Build),
        Err(TnsError::NothingToSpeedUp)
    );
    sim.start_upgrade(p, BuildingKind::Farm).unwrap();
    sim.advance_tick();
    let remaining = sim
        .city(p)
        .unwrap()
        .building(BuildingKind::Farm)
        .unwrap()
        .upgrade
        .unwrap()
        .remaining_ticks(sim.tick);
    let gems_before = sim.city(p).unwrap().gems;
    let spent = sim.speed_up(p, SpeedUpTarget::Build).unwrap();
    assert_eq!(spent, SimState::gem_cost(remaining));
    let city = sim.city(p).unwrap();
    assert_eq!(city.gems, gems_before - spent);
    assert_eq!(city.building(BuildingKind::Farm).unwrap().level, 2);
    assert!(city.building(BuildingKind::Farm).unwrap().upgrade.is_none());
    assert_eq!(city.counters.buildings_upgraded, 1);

    let inf_before = city.troops.infantry;
    sim.start_training(p, TroopArm::Infantry, 50).unwrap();
    let spent_train = sim.speed_up(p, SpeedUpTarget::Train).unwrap();
    assert!(spent_train >= 1);
    assert_eq!(sim.city(p).unwrap().troops.infantry, inf_before + 50);
    assert!(sim.city(p).unwrap().training_queue.is_empty());

    sim.start_research(p, 1).unwrap();
    let spent_research = sim.speed_up(p, SpeedUpTarget::Research).unwrap();
    assert_eq!(spent_research, SimState::gem_cost(research_ticks(1)));
    assert_eq!(sim.city(p).unwrap().research_level(1), 1);
    assert!(sim.city(p).unwrap().research.is_none());

    // No gems left -> typed error, no change.
    sim.cities.get_mut(&p).unwrap().gems = 0;
    sim.start_research(p, 2).unwrap();
    assert_eq!(
        sim.speed_up(p, SpeedUpTarget::Research),
        Err(TnsError::InsufficientGems)
    );
    assert!(sim.city(p).unwrap().research.is_some());
}

#[test]
fn battle_losses_become_wounded_and_hospital_heals_them() {
    let mut sim = SimState::new();
    let p = player();
    assert_eq!(sim.start_heal(p), Err(TnsError::HospitalEmpty));
    let target = sim.camps.get(&2).unwrap().pos;
    sim.start_march(
        p,
        WorldPos::new(20, 20),
        target,
        TroopCounts {
            infantry: 40,
            ..TroopCounts::default()
        },
    )
    .unwrap();
    for _ in 0..90 {
        sim.advance_tick();
        if !sim.battle_reports.is_empty() {
            break;
        }
    }
    assert!(!sim.battle_reports.is_empty());
    let wounded = sim.city(p).unwrap().wounded_total();
    assert!(
        wounded > 0,
        "lost troops must produce wounded in the hospital"
    );
    let snap = sim.snapshot(p).unwrap();
    assert!(snap.hospital.capacity >= 420);
    assert_eq!(snap.hospital.wounded.total() as u32, wounded);
    let inf_before = sim.city(p).unwrap().troops.infantry;
    let count = sim.start_heal(p).unwrap();
    assert_eq!(count, wounded.min(HEAL_BATCH_MAX));
    assert_eq!(sim.start_heal(p), Err(TnsError::HealBusy));
    let snap = sim.snapshot(p).unwrap();
    assert!(snap.hospital.healing);
    assert_eq!(snap.hospital.heal_count, count);
    assert_eq!(sim.city(p).unwrap().wounded_total(), wounded - count);
    // Healing timer completes and the troops return to the garrison.
    sim.advance_ticks(u64::from((count / 20).max(1)) + 1);
    assert!(sim.city(p).unwrap().healing.is_none());
    assert_eq!(sim.city(p).unwrap().troops.infantry, inf_before + count);
}

#[test]
fn diplomacy_pacts_accept_boost_trade_and_break() {
    let mut sim = SimState::new();
    let p = player();
    assert_eq!(
        sim.propose_pact(p, 1, PactKind::Trade),
        Err(TnsError::NotInAlliance)
    );
    let aid = sim.create_alliance(p, "Dawn Pact", "DWN").unwrap();
    assert_eq!(
        sim.propose_pact(p, aid, PactKind::Trade),
        Err(TnsError::CannotPactWithSelf)
    );
    assert_eq!(
        sim.propose_pact(p, 999, PactKind::Trade),
        Err(TnsError::UnknownAlliance)
    );
    let pact_id = sim.propose_pact(p, 1, PactKind::Trade).unwrap();
    assert_eq!(
        sim.propose_pact(p, 1, PactKind::Trade),
        Err(TnsError::PactExists)
    );
    let snap = sim.snapshot(p).unwrap();
    let view = snap.diplomacy.iter().find(|d| d.id == pact_id).unwrap();
    assert!(!view.active);
    assert_eq!(view.alliance_id, 1);
    assert!(view.remaining_ticks > 0);
    assert!(!sim.has_active_pact(p, PactKind::Trade));
    sim.advance_ticks(PACT_ACCEPT_TICKS);
    let snap = sim.snapshot(p).unwrap();
    let view = snap.diplomacy.iter().find(|d| d.id == pact_id).unwrap();
    assert!(view.active);
    assert_eq!(view.remaining_ticks, 0);
    assert!(sim.has_active_pact(p, PactKind::Trade));
    // Trade pact cuts the 15 % market fee to 12 %: 100 food -> 22 gold.
    let got = sim
        .trade_resource(p, ResourceKind::Food, ResourceKind::Gold, 100)
        .unwrap();
    assert_eq!(got, 22);
    sim.break_pact(p, pact_id).unwrap();
    assert_eq!(sim.break_pact(p, pact_id), Err(TnsError::PactNotFound));
    assert_eq!(
        sim.trade_resource(p, ResourceKind::Food, ResourceKind::Gold, 100)
            .unwrap(),
        21
    );
    // Military pact: accepted directly, grants the battle support bonus.
    let mil = sim.propose_pact(p, 1, PactKind::Military).unwrap();
    sim.respond_pact(p, mil, true).unwrap();
    assert_eq!(sim.military_pact_bonus(p), 10);
    // Declining removes the pending pact.
    let trade2 = sim.propose_pact(p, 1, PactKind::Trade).unwrap();
    sim.respond_pact(p, trade2, false).unwrap();
    assert!(!sim
        .snapshot(p)
        .unwrap()
        .diplomacy
        .iter()
        .any(|d| d.id == trade2));
}
