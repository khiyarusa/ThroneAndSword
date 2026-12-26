//! Authoritative game session: validates versioned requests, enforces
//! idempotency, applies intents to the shared simulation and records an audit
//! trail. Networking and persistence arrive in stage 02.

use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use tns_shared::{
    ClientRequest, ErrorPayload, GameIntent, IdempotencyKey, PlayerId, ServerResponse, SimEvent,
    SimSnapshot, SimState, TnsError, WorldPos, PROTOCOL_VERSION,
};

/// One immutable audit entry for every accepted, rejected or replayed request.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct AuditEntry {
    pub tick: u64,
    pub player_id: PlayerId,
    pub request_id: IdempotencyKey,
    pub intent_kind: String,
    pub outcome: String,
    pub error_code: Option<String>,
}

/// Server-side authoritative session over the shared deterministic sim.
#[derive(Debug, Clone)]
pub struct GameSession {
    pub sim: SimState,
    processed: BTreeMap<IdempotencyKey, ServerResponse>,
    audit: Vec<AuditEntry>,
}

impl Default for GameSession {
    fn default() -> Self {
        Self::new()
    }
}

impl GameSession {
    #[must_use]
    pub fn new() -> Self {
        Self {
            sim: SimState::new(),
            processed: BTreeMap::new(),
            audit: Vec::new(),
        }
    }

    #[must_use]
    pub fn with_sim(sim: SimState) -> Self {
        Self {
            sim,
            processed: BTreeMap::new(),
            audit: Vec::new(),
        }
    }

    #[must_use]
    pub fn audit_log(&self) -> &[AuditEntry] {
        &self.audit
    }

    /// Snapshot of the processed request cache (for persistence).
    #[must_use]
    pub fn processed(&self) -> &BTreeMap<IdempotencyKey, ServerResponse> {
        &self.processed
    }

    /// Restore cached idempotent responses loaded from durable storage.
    pub fn restore_processed(&mut self, entries: BTreeMap<IdempotencyKey, ServerResponse>) {
        self.processed = entries;
    }

    /// Restore persisted audit entries.
    pub fn restore_audit(&mut self, entries: Vec<AuditEntry>) {
        self.audit = entries;
    }

    /// Reject a request that could not reach the simulation (e.g. rate limit)
    /// without consuming its idempotency key. Always records an audit entry.
    pub fn reject_external(
        &mut self,
        player_id: PlayerId,
        request_id: IdempotencyKey,
        intent_kind: &str,
        err: &TnsError,
    ) -> ServerResponse {
        self.audit.push(AuditEntry {
            tick: self.sim.tick,
            player_id,
            request_id: request_id.clone(),
            intent_kind: intent_kind.to_owned(),
            outcome: "rejected".to_owned(),
            error_code: Some(err.code().to_owned()),
        });
        ServerResponse {
            protocol_version: PROTOCOL_VERSION,
            request_id,
            ok: false,
            replayed: false,
            error: Some(ErrorPayload::from(err)),
            snapshot: None,
        }
    }

    /// Submit a versioned request. Idempotent by `request_id`: repeats return
    /// the original response marked `replayed` without re-applying the intent.
    pub fn submit(&mut self, request: ClientRequest) -> ServerResponse {
        let intent_kind = request.intent.kind_name().to_owned();

        if let Some(previous) = self.processed.get(&request.request_id) {
            self.audit.push(AuditEntry {
                tick: self.sim.tick,
                player_id: request.player_id,
                request_id: request.request_id.clone(),
                intent_kind,
                outcome: "replay".to_owned(),
                error_code: previous.error.as_ref().map(|e| e.code.clone()),
            });
            let mut replay = previous.clone();
            replay.replayed = true;
            return replay;
        }

        let response = match request.validate() {
            Err(err) => self.reject(&request, &err),
            Ok(()) => match self.sim.apply_intent(request.player_id, &request.intent) {
                Ok(_events) => match self.sim.snapshot(request.player_id) {
                    Ok(snapshot) => {
                        self.audit.push(AuditEntry {
                            tick: self.sim.tick,
                            player_id: request.player_id,
                            request_id: request.request_id.clone(),
                            intent_kind,
                            outcome: "accepted".to_owned(),
                            error_code: None,
                        });
                        ServerResponse {
                            protocol_version: PROTOCOL_VERSION,
                            request_id: request.request_id.clone(),
                            ok: true,
                            replayed: false,
                            error: None,
                            snapshot: Some(snapshot),
                        }
                    }
                    Err(err) => self.reject(&request, &err),
                },
                Err(err) => self.reject(&request, &err),
            },
        };

        self.processed
            .insert(request.request_id.clone(), response.clone());
        response
    }

    fn reject(&mut self, request: &ClientRequest, err: &TnsError) -> ServerResponse {
        self.audit.push(AuditEntry {
            tick: self.sim.tick,
            player_id: request.player_id,
            request_id: request.request_id.clone(),
            intent_kind: request.intent.kind_name().to_owned(),
            outcome: "rejected".to_owned(),
            error_code: Some(err.code().to_owned()),
        });
        ServerResponse {
            protocol_version: PROTOCOL_VERSION,
            request_id: request.request_id.clone(),
            ok: false,
            replayed: false,
            error: Some(ErrorPayload::from(err)),
            snapshot: None,
        }
    }

    /// Advance the authoritative simulation one fixed tick.
    pub fn advance_tick(&mut self) -> Vec<SimEvent> {
        self.sim.advance_tick()
    }

    /// Advance several ticks.
    pub fn advance_ticks(&mut self, ticks: u64) -> Vec<SimEvent> {
        self.sim.advance_ticks(ticks)
    }

    /// Snapshot for a player.
    pub fn snapshot(&self, player: PlayerId) -> Result<SimSnapshot, TnsError> {
        self.sim.snapshot(player)
    }
}

/// Deterministic stage-01 demo scenario: two upgrades, two marches, ticks 40.
/// The output is rendered by the real client in the Kingdom Chronicle panel.
pub fn run_demo(ticks: u64) -> Result<SimSnapshot, TnsError> {
    let mut session = GameSession::new();
    let player = PlayerId(1);
    let requests = vec![
        ClientRequest {
            protocol_version: PROTOCOL_VERSION,
            request_id: IdempotencyKey::new("demo_keep_0001")?,
            player_id: player,
            intent: GameIntent::StartUpgrade {
                building: tns_shared::BuildingKind::Keep,
            },
        },
        ClientRequest {
            protocol_version: PROTOCOL_VERSION,
            request_id: IdempotencyKey::new("demo_farm_0001")?,
            player_id: player,
            intent: GameIntent::StartUpgrade {
                building: tns_shared::BuildingKind::Farm,
            },
        },
        ClientRequest {
            protocol_version: PROTOCOL_VERSION,
            request_id: IdempotencyKey::new("demo_ping_0001")?,
            player_id: player,
            intent: GameIntent::Ping,
        },
        ClientRequest {
            protocol_version: PROTOCOL_VERSION,
            request_id: IdempotencyKey::new("demo_march_0001")?,
            player_id: player,
            intent: GameIntent::StartMarch {
                from: WorldPos::new(10, 12),
                to: WorldPos::new(22, 12),
                troops: tns_shared::TroopCounts {
                    infantry: 30,
                    archer: 10,
                    cavalry: 5,
                    siege: 0,
                },
            },
        },
        ClientRequest {
            protocol_version: PROTOCOL_VERSION,
            request_id: IdempotencyKey::new("demo_march_0002")?,
            player_id: player,
            intent: GameIntent::StartMarch {
                from: WorldPos::new(10, 12),
                to: WorldPos::new(40, 12),
                troops: tns_shared::TroopCounts {
                    infantry: 20,
                    archer: 15,
                    cavalry: 10,
                    siege: 0,
                },
            },
        },
    ];
    for request in requests {
        let response = session.submit(request);
        if !response.ok {
            return Err(TnsError::InvalidTroops);
        }
    }
    session.advance_ticks(ticks);
    session.snapshot(player)
}

/// Deterministic stage-03 kingdom map snapshot for the Godot map renderer.
pub fn run_map_demo() -> tns_shared::MapSnapshot {
    tns_shared::WorldMap::default_kingdom().snapshot()
}
