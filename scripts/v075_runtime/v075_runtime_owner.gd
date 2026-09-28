extends "res://scripts/v074_runtime/v074_runtime_owner.gd"
class_name V075RuntimeOwner

signal combat_presentation_receipt_ready(receipt: Dictionary)
signal deck_lifecycle_presentation_receipt_ready(receipt: Dictionary)
signal track_presentation_receipt_ready(receipt: Dictionary)

const CardDefinitionsV075 := preload(
	"res://scripts/v075/cards/v075_card_definition_registry.gd"
)
const ALPHA01_CONTENT_MANIFEST := preload(
	"res://resources/content/alpha01/alpha01_content_manifest.tres"
)
const PublicActionBatchCore := preload(
	"res://scripts/v075/runtime/v075_public_action_batch_core.gd"
)
const CombatCatalog := preload(
	"res://scripts/v075/combat/v075_combat_catalog.gd"
)
const CapabilityCatalog := preload(
	"res://scripts/v075/combat/v075_combat_capability_catalog.gd"
)
const MonsterAutonomyCore := preload(
	"res://scripts/v075/monster/v075_monster_autonomy_core.gd"
)
const MonsterSourceCore := preload(
	"res://scripts/v075/monster/v075_monster_source_core.gd"
)
const CombatProjectionAdapter := preload(
	"res://scripts/v075/player/v075_combat_projection_adapter.gd"
)
const CombatAIAdapter := preload(
	"res://scripts/v075/ai/v075_combat_ai_adapter.gd"
)
const V074AIMapAdapter := preload(
	"res://scripts/v074/ai/v074_dynamic_map_ai_observation_adapter.gd"
)
const CombatCandidate := preload(
	"res://scripts/v075/ai/v075_ai_combat_action_candidate_v1.gd"
)
const FacilityDamageBridge := preload(
	"res://scripts/v075/combat/v075_facility_combat_damage_bridge.gd"
)
const FacilityDamageIntent := preload(
	"res://scripts/v075/combat/facility_combat_damage_intent_v1.gd"
)
const CombatTelemetryBridge := preload(
	"res://scripts/v075/telemetry/v075_combat_telemetry_bridge.gd"
)
const CombatPresentationConsumer := preload(
	"res://scripts/v075/presentation/v075_combat_presentation_consumer.gd"
)
const PresentationReceiptIdentity := preload(
	"res://scripts/v075/presentation/v075_presentation_receipt_identity_v2.gd"
)
const V076StateCodec := preload(
	"res://scripts/v076/simulation/v076_authority_state_codec.gd"
)
const V076CombatDamageCore := preload(
	"res://scripts/v075/combat/v075_combat_damage_core.gd"
)
const MilitaryMissionCore := preload(
	"res://scripts/v075/military/v075_military_mission_core.gd"
)

const V075_RULESET_ID := "v0.7.5"
const V075_SAMPLE_MODE_ID := "NEW_V075_GAME"
const V075_CONSTITUTION_ID := "space_syndicate.v075.complete"
const V075_CARD_CAPACITY := 10
const V075_CUTOVER_DOMAIN_COUNT := 29
const V075_TRACK_ACQUISITION_POLICY_ID := (
	"v075.economy_dominant_combat_opportunity_v1"
)
const V075_COMBAT_ACQUISITION_PERIOD := 4
const V075_COMBAT_ACQUISITION_MAX_PER_PERIOD := 1
const V075_INITIAL_FACILITY_ACQUISITIONS_BEFORE_COMBAT := 0
const V075_FACILITY_ACQUISITIONS_BETWEEN_COMBAT := 3
const V075_AUTO_ACTION_LIMIT := 5
const FACILITY_EFFECT_WITNESS_SCHEMA := "V075FacilityEffectCommitWitnessV1"
const FACILITY_EFFECT_WITNESS_FIELDS := [
	"schema",
	"input_fingerprint",
	"outcome_class",
	"receipt_fingerprint",
]
const FACILITY_EFFECT_OUTCOMES := ["committed", "fizzled"]
const FACILITY_EFFECT_PROCESSED_FIELDS := ["fingerprint", "receipt"]
const V076_PRIVATE_SKILL_BUNDLE_CONTRACT := (
	"V076AuthorizedPrivateMonsterSkillBundleV1"
)
const V076_PRIVATE_SKILL_BUNDLE_FIELDS := [
	"schema_version",
	"contract_id",
	"actor_id",
	"source_instance_id",
	"source_generation",
	"skill_definition_id",
	"parameters",
	"target_request_fingerprint",
	"authorization_fingerprint",
]

const V075_MONSTER_UPGRADE_COHORT_MODULUS := 3
const V075_MONSTER_UPGRADE_COHORT_BUCKET := 0
const V075_TRACK_REFILL_MODE_ID := "shared_scroll_vacancy"
const V075_TRACK_SLOW_SUSHI_MOTION := true
const V075_TRACK_IMMEDIATE_REFILL_ON_ACQUISITION := false
const PLAYTEST_PACE_MULTIPLIERS := [0, 1, 2, 4]
const V076_AI_OBSERVATION_ALLOWED_FIELDS := [
	"ruleset_id",
	"actor_id",
	"phase",
	"batch_number",
	"canonical_observation",
	"legal_actions",
	"public_roster",
	"public_history",
	"self_is_local_human",
	"combat_private_facts",
	"combat_public_facts",
	"combat_candidates",
	"monster_mode_capabilities",
	"military_mission_capabilities",
	"combat_hidden_info_violation_count",
]
const V076_AI_OBSERVATION_EXTRA_FORBIDDEN_FIELDS := [
	"opponent_hand",
	"opponent_hands",
	"other_hand",
	"other_player_hand",
	"private_plan",
	"private_plans",
	"private_queue",
	"private_queues",
	"hidden_order",
]
const CARD_ACTION_LIFECYCLE_ID := (
	"v075.combat.queue_resolve_personal_discard"
)
const COMBAT_OWNER_METHODS := [
	"initialize",
	"cleanup_failed_initialization",
	"begin_initialization_transaction",
	"begin_batch",
	"set_phase",
	"prebind_monster_card_action",
	"resolve_monster_card_action",
	"build_military_lock",
	"resolve_military_action",
	"begin_public_receipt",
	"complete_public_receipt",
	"request_private_skill",
	"resolve_private_skill_safe_boundary",
	"plan_autonomy",
	"resolve_autonomy",
	"public_monsters",
	"owner_private_skill_zone",
	"projection_authority_for_viewer",
	"capture_checkpoint",
	"rollback_checkpoint",
	"debug_snapshot",
]
const COMBAT_TELEMETRY_METHODS := [
	"consume_public_receipt",
	"consume_public_cue",
	"recent_events",
	"reset_for_new_match",
	"debug_snapshot",
]
const PUBLIC_COMBAT_FIELDS := [
	"public_effect_id",
	"source_public_name",
	"source_instance_id",
	"source_generation",
	"source_rank",
	"monster_family_id",
	"monster_card_mode",
	"old_rank",
	"new_rank",
	"refresh_percent",
	"hp_before",
	"hp_after",
	"armor_before",
	"armor_after",
	"preferred_industry_color",
	"movement_profile",
	"movement_id",
	"trample_region_receipt_id",
	"start_region_id",
	"destination_region_id",
	"region_id",
	"target_region_id",
	"target_facility_id",
	"target_monster_source_instance_id",
	"target_kind",
	"ordered_region_path",
	"distance_milli_arc",
	"route_sha256",
	"total_distance_mu",
	"eta_ticks",
	"region_damage_budget",
	"allocated_damage",
	"unallocated_damage",
	"damage_amount",
	"damage_before",
	"damage_after",
	"max_hp",
	"destroyed",
	"facility_type",
	"military_tier",
	"task_kind",
	"outcome",
	"status",
	"reason_code",
	"public_summary",
	"public_presentation_key",
	"effect_summary_key",
	"armor_absorbed",
	"status_changes",
	"facility_damage_receipt_ids",
	"facility_damage_state",
]

var _combat_owner: Node
var _combat_projection_adapter: RefCounted = CombatProjectionAdapter.new()
var _combat_ai_adapter: RefCounted = CombatAIAdapter.new()
var _combat_initialized := false
var _combat_autonomy_completed_batch_id := ""
var _combat_public_receipt_count := 0
var _combat_facility_damage_receipt_count := 0
var _combat_facility_damage_fizzle_count := 0
var _combat_private_skill_request_count := 0
var _private_skill_submission_entry_count := 0
var _combat_monster_purchase_count := 0
var _combat_military_purchase_count := 0
var _combat_first_monster_purchase_batch := -1
var _combat_first_military_purchase_batch := -1
var _combat_ai_private_skill_count := 0
var _combat_ai_military_region_count := 0
var _combat_ai_military_monster_count := 0
var _combat_ai_invalid_target_count := 0
var _processed_facility_damage_intents: Dictionary = {}
var _facility_effect_commit_witness: Dictionary = {}
var _facility_effect_attempt_count := 0
var _facility_effect_replay_count := 0
var _facility_effect_duplicate_commit_count := 0
var _facility_effect_identity_collision_count := 0
var _facility_effect_orphan_replay_count := 0
var _facility_damage_bridge_state: Dictionary = {}
var _combat_telemetry_bridge: Object = CombatTelemetryBridge.new()
var _combat_presentation_consumer: Node
var _combat_public_history: Array = []
var _combat_request_sequence := 0
var _presentation_identity_rejection_count := 0
var _v075_acquisition_opportunities: Dictionary = {}
var _v075_acquisition_facility_count: Dictionary = {}
var _v075_acquisition_monster_count: Dictionary = {}
var _v075_acquisition_military_count: Dictionary = {}
var _v075_acquisition_deferred_count: Dictionary = {}
var _v075_acquisition_last_domain: Dictionary = {}
var _v075_acquisition_facility_since_combat: Dictionary = {}
var _v075_acquisition_last_combat_opportunity: Dictionary = {}
var _v075_acquisition_hook_count := 0
var _v075_acquisition_rejection_count := 0
var _v075_acquisition_no_mutation_violation_count := 0
var _v075_submission_rollback_count := 0
var _v075_public_card_identity_rejection_count := 0
var _v075_submission_legal_actions_cache: Dictionary = {}
var _v075_submission_card_cache: Dictionary = {}
var _v075_track_projection_cache: Dictionary = {}
var _v075_public_facility_slots_cache: Array = []
var _v075_snapshot_generation := 0
var _v075_player_snapshot_cache_by_viewer: Dictionary = {}
var _v075_debug_snapshot_cache: Dictionary = {}
## Presentation-safe, batch-local AI action receipts.  These rows are derived
## from the existing queue/lock authority; they never own a card, queue, or
## gameplay state.  Only a seat label and a public outcome cross the boundary.
var _v075_ai_public_action_by_actor: Dictionary = {}
var _v075_ai_observation_count_by_actor: Dictionary = {}
## Session-level, debug-only proof that every production AI choice reused the
## typed canonical observation boundary. This witness never enters a player
## snapshot, Action Feed, or the public action arrangement.
var _v075_ai_observation_witness_by_actor: Dictionary = {}
var _v075_ai_observation_witness_sequence := 0
var _v075_ai_public_action_sequence := 0
var _v076_projection_flush_scheduled := false
var _v076_last_track_advance_msec := -1
var _v076_last_track_advance_sequence := -1
var _v076_track_presentation_receipt_count := 0
var _v076_last_track_presentation_receipt_id := ""
var _v076_production_asset_reservations: Dictionary = {}
## Session-level, debug-only quantity witness emitted by the existing asset
## Owner path. It observes reserve/settle/consequence receipts and owns no asset.
var _v076_last_asset_consequence_witness: Dictionary = {}
var _v076_production_military_submission_by_uid: Dictionary = {}
var _v076_military_consequence_fingerprint_by_id: Dictionary = {}
var _v076_asset_consequence_projection_count := 0
var _v076_asset_consequence_projection_failure_count := 0
var _v076_asset_consequence_duplicate_suppression_count := 0
var _v076_military_consequence_presentation_count := 0
var _v076_military_consequence_duplicate_count := 0
var _v076_military_consequence_collision_count := 0
var _v076_monster_production_adapter: Node
var _v076_monster_production_receipt_fingerprint_by_id: Dictionary = {}
var _v076_monster_production_commit_count := 0
var _v076_monster_production_duplicate_count := 0
var _v076_monster_production_collision_count := 0
var _v076_deck_lifecycle_receipt_count := 0
var _v076_deck_lifecycle_receipt_ids: Dictionary = {}
var _v076_deck_lifecycle_duplicate_count := 0
var _v076_deck_lifecycle_collision_count := 0
var _v076_deck_lifecycle_lineage_failure_count := 0
var _new_game_transaction_stage := "idle"
var _new_game_transaction: Dictionary = {}
var _new_game_publication_count := 0
var _new_game_abort_count := 0
var _new_game_cleanup_failure_count := 0
var _new_game_initialization_attempt_sequence := 0
var _new_game_publication_stage_authority: Callable = Callable()
var _new_game_publication_stage_authority_required := false
var _playtest_pace_multiplier := 1


func set_playtest_pace_multiplier(multiplier: int) -> Dictionary:
	if multiplier not in PLAYTEST_PACE_MULTIPLIERS:
		return {
			"accepted": false,
			"reason_code": "playtest_pace_multiplier_invalid",
		}
	_playtest_pace_multiplier = multiplier
	_invalidate_v075_snapshot_caches()
	return {
		"accepted": true,
		"reason_code": "playtest_pace_multiplier_applied",
		"multiplier": _playtest_pace_multiplier,
	}


func playtest_pace_multiplier() -> int:
	return _playtest_pace_multiplier


func human_decision_snapshot() -> Dictionary:
	var match_started := not _match_id.is_empty()
	var decision_required := false
	var reason_code := "no_human_decision"
	if match_started and _phase == "submission":
		decision_required = not bool(
			_locked_by_player.get(_local_player_id, false)
		)
		if decision_required:
			reason_code = "local_submission_decision_required"
	elif match_started and _phase == "maintenance":
		decision_required = not bool(
			_maintenance_done.get(_local_player_id, false)
		)
		if decision_required:
			reason_code = "local_maintenance_decision_required"
	return {
		"schema": "V076HumanDecisionPacingSnapshotV1",
		"match_started": match_started,
		"phase": _phase,
		"decision_required": decision_required,
		"reason_code": reason_code,
		"terminal": _phase in ["settled", "failed"],
		"reads_local_decision_state_only": true,
		"writes_authority": false,
	}


## Hash-only, read-only witness for presentation mutation checks.  Every
## gameplay-owned collection is fingerprinted inside its owner so hidden cards
## and private ledgers never become a UI Projection.
func presentation_authority_guard_snapshot() -> Dictionary:
	var dbg_authority_by_player: Dictionary = {}
	var dbg_sources_valid := true
	for player_id in _player_ids:
		var dbg_core: Variant = _dbg_by_player.get(player_id)
		if dbg_core == null or not dbg_core.has_method("core_authority_snapshot"):
			dbg_sources_valid = false
			continue
		var dbg_snapshot := dbg_core.call("core_authority_snapshot") as Dictionary
		if dbg_snapshot.is_empty():
			dbg_sources_valid = false
			continue
		dbg_authority_by_player[player_id] = (
			PresentationReceiptIdentity.canonical_sha256(dbg_snapshot)
		)

	var track_authority: Dictionary = {}
	var track_source_valid := _track_core == null and _match_id.is_empty()
	if _track_core != null and _track_core.has_method("core_authority_snapshot"):
		track_authority = _track_core.call("core_authority_snapshot") as Dictionary
		track_source_valid = not track_authority.is_empty()

	var authority_state := {
		"match_id": _match_id,
		"seed": _seed,
		"phase": _phase,
		"batch_number": _batch_number,
		"submission_identity_sequence": _submission_identity_sequence,
		"clock_msec": _clock_msec,
		"opened_at_msec": _opened_at_msec,
		"submission_deadline_msec": _submission_deadline_msec,
		"player_ids": _player_ids.duplicate(),
		"local_player_id": _local_player_id,
		"hidden_order": _hidden_order.duplicate(),
		"dbg_authority_by_player": dbg_authority_by_player,
		"cash_by_player": _cash_by_player.duplicate(true),
		"track_authority_sha256": (
			PresentationReceiptIdentity.canonical_sha256(track_authority)
		),
		"asset_state": _asset_state.duplicate(true),
		"asset_balances": _asset_balances.duplicate(true),
		"facility_state": _facility_state.duplicate(true),
		"facility_slots": _facility_slots.duplicate(true),
		"solar_state": _solar_state.duplicate(true),
		"region_sunlit": _region_sunlit.duplicate(true),
		"queued_by_player": _queued_by_player.duplicate(true),
		"locked_by_player": _locked_by_player.duplicate(true),
		"maintenance_done": _maintenance_done.duplicate(true),
		"public_history": _public_history.duplicate(true),
		"public_progress_points": _public_progress_points,
		"final_settlement": _final_settlement.duplicate(true),
		"combat_public_history": _combat_public_history.duplicate(true),
		"processed_facility_damage_intents": (
			_processed_facility_damage_intents.duplicate(true)
		),
		"facility_effect_commit_witness": (
			_facility_effect_commit_witness.duplicate(true)
		),
		"facility_damage_bridge_state": (
			_facility_damage_bridge_state.duplicate(true)
		),
		"v076_production_asset_reservations": (
			_v076_production_asset_reservations.duplicate(true)
		),
		"v076_production_military_submission_by_uid": (
			_v076_production_military_submission_by_uid.duplicate(true)
		),
		"v076_military_consequence_fingerprint_by_id": (
			_v076_military_consequence_fingerprint_by_id.duplicate(true)
		),
		"v076_monster_production_receipt_fingerprint_by_id": (
			_v076_monster_production_receipt_fingerprint_by_id.duplicate(true)
		),
		"v076_deck_lifecycle_receipt_ids": (
			_v076_deck_lifecycle_receipt_ids.duplicate(true)
		),
		"new_game_transaction_stage": _new_game_transaction_stage,
		"new_game_transaction": _new_game_transaction.duplicate(true),
		"new_game_publication_count": _new_game_publication_count,
		"new_game_abort_count": _new_game_abort_count,
		"new_game_cleanup_failure_count": _new_game_cleanup_failure_count,
		"new_game_initialization_attempt_sequence": (
			_new_game_initialization_attempt_sequence
		),
		"playtest_pace_multiplier": _playtest_pace_multiplier,
	}
	var state_sha256 := PresentationReceiptIdentity.canonical_sha256(
		authority_state
	)
	return {
		"schema": "V076RuntimePresentationAuthorityGuardV1",
		"component_id": "V075RuntimeOwner",
		"valid": (
			state_sha256.length() == 64
			and dbg_sources_valid
			and track_source_valid
		),
		"match_id": _match_id,
		"phase": _phase,
		"batch_number": _batch_number,
		"player_authority_count": dbg_authority_by_player.size(),
		"track_authority_present": track_source_valid,
		"state_sha256": state_sha256,
		"card_zone_state_sha256": (
			PresentationReceiptIdentity.canonical_sha256(
				dbg_authority_by_player
			)
		),
		"track_state_sha256": (
			PresentationReceiptIdentity.canonical_sha256(track_authority)
		),
		"facility_state_sha256": (
			PresentationReceiptIdentity.canonical_sha256({
				"state": _facility_state,
				"slots": _facility_slots,
				"damage": _facility_damage_bridge_state,
			})
		),
		"settlement_state_sha256": (
			PresentationReceiptIdentity.canonical_sha256(
				_final_settlement
			)
		),
		"contains_private_values": false,
		"writes_authority": false,
	}


# Existing Runtime consumes Kernel time; these fields are bindings/cursors,
# not another elapsed accumulator or a second world authority.
var _v076_time_kernel: Node = null
var _v076_world_time_enabled := false
var _v076_last_committed_tick := 0


func enable_v076_world_time(kernel: Node) -> Dictionary:
	if _v076_world_time_enabled or not is_instance_valid(kernel) or kernel.get_script() != preload("res://scripts/v076/simulation/v076_deterministic_kernel.gd") or _match_id.is_empty() or _phase != "submission":
		return _reject_action("v076_world_time_binding_invalid")
	var capture := kernel.call("capture_snapshot") as Dictionary
	if not bool(capture.get("accepted", false)):
		return _reject_action("v076_world_time_initial_capture_failed")
	var domains: Array = ((capture.get("snapshot", {}) as Dictionary).get("domain_states", {}) as Dictionary).keys()
	domains.sort()
	var enabled := kernel.call("enable_world_time", _match_id, domains) as Dictionary
	if not bool(enabled.get("accepted", false)):
		return _reject_action("v076_world_time_profile_rejected")
	for actor_id in _player_ids:
		var dbg := _dbg_by_player.get(actor_id) as RefCounted
		if dbg == null or not bool((dbg.call("bind_maintenance_clock_v1", kernel, _match_id) as Dictionary).get("bound", false)):
			return _reject_action("v076_dbg_maintenance_clock_binding_failed")
	_v076_time_kernel = kernel
	_v076_world_time_enabled = true
	_v076_last_committed_tick = 0
	return {"accepted": true, "reason_code": "v076_world_time_bound"}


func run_accelerated_until_settled(max_steps: int = 2000) -> Dictionary:
	if not _v076_world_time_enabled:
		return super.run_accelerated_until_settled(max_steps)
	# Existing diagnostic helper only. Natural/player flow never calls this.
	# A settled result is already committed; the terminal overlay may pause
	# presentation without making this read-only, zero-step re-entry invalid.
	if not _match_id.is_empty() and _phase == "settled":
		return {"accepted": true, "reason_code": "sample_match_completed",
			"steps": 0, "phase": _phase, "final_settlement": _final_settlement.duplicate(true),
			"debug": debug_snapshot(), "advance_failure": {}}
	if _match_id.is_empty() or _playtest_pace_multiplier == 0:
		return _reject_action("v076_accelerated_run_not_available")
	var prior_accelerated := _accelerated
	var prior_automate := _automate_local_human
	var prior_coalesced := _projection_emit_coalesced
	_accelerated = true
	_automate_local_human = true
	_projection_emit_coalesced = true
	var steps := 0
	var advance_failure: Dictionary = {}
	while _phase not in ["settled", "failed"] and steps < max_steps and advance_failure.is_empty():
		for _tick in range(150):
			if _phase in ["settled", "failed"]:
				break
			var advanced := _v076_time_kernel.call("advance_ticks", 1) as Dictionary
			if not bool(advanced.get("accepted", false)) or int(advanced.get("advanced_tick_count", 0)) != 1:
				advance_failure = advanced
				break
		steps += 1
	_accelerated = prior_accelerated
	_automate_local_human = prior_automate
	_projection_emit_coalesced = prior_coalesced
	if _projection_emit_pending and not _projection_emit_coalesced:
		_projection_emit_pending = false
		_emit_local_state()
	return {"accepted": _phase == "settled" and advance_failure.is_empty(),
		"reason_code": "sample_match_completed" if _phase == "settled" and advance_failure.is_empty() else "sample_match_step_limit_reached" if advance_failure.is_empty() else "v076_accelerated_kernel_advance_failed",
		"steps": steps, "phase": _phase, "final_settlement": _final_settlement.duplicate(true),
		"debug": debug_snapshot(), "advance_failure": advance_failure}


func consume_v076_committed_tick(tick: int) -> Dictionary:
	if not _v076_world_time_enabled or not is_instance_valid(_v076_time_kernel) or tick != _v076_last_committed_tick + 1 or tick != int(_v076_time_kernel.call("current_tick")):
		return _reject_action("v076_runtime_tick_not_current")
	var clock := _v076_time_kernel.call("world_phase_snapshot") as Dictionary
	if not bool(clock.get("valid", false)) or str(clock.get("match_id", "")) != _match_id:
		return _reject_action("v076_runtime_clock_binding_lost")
	_v076_last_committed_tick = tick
	_clock_msec = tick * 50
	match _phase:
		"submission":
			_process_submission()
		"resolving":
			resolve_next_action()
		"maintenance":
			_process_maintenance()
		"terminal_draining":
			_process_terminal_drain()
	return {"accepted": _phase != "failed", "reason_code": "v076_runtime_tick_consumed", "current_tick": tick, "phase": _phase}


func _v076_clock_phase() -> Dictionary:
	if not is_instance_valid(_v076_time_kernel):
		return {}
	return (_v076_time_kernel.call("world_phase_snapshot") as Dictionary).get("phase", {}) as Dictionary


func _v076_enter_phase(kind: String) -> bool:
	var result := _v076_time_kernel.call("enter_world_phase", _match_id, _batch_id(), kind) as Dictionary
	if not bool(result.get("accepted", false)):
		_fail("v076_world_phase_enter_failed", result)
		return false
	return true


func _v076_close_phase(reason: String) -> bool:
	var phase := _v076_clock_phase()
	if str(phase.get("batch_id", "")) != _batch_id():
		_fail("v076_world_phase_batch_mismatch", {})
		return false
	var result := _v076_time_kernel.call("close_world_phase", str(phase.get("boundary_id", "")), reason) as Dictionary
	if not bool(result.get("accepted", false)):
		_fail("v076_world_phase_close_failed", result)
		return false
	return true


func _begin_resolution() -> void:
	if _v076_world_time_enabled and not _v076_enter_phase("resolving"):
		return
	super._begin_resolution()


func _finish_macro_boundary() -> void:
	if _v076_world_time_enabled:
		var reason := "system_expiry" if bool(_v076_clock_phase().get("expired", false)) else "manual_complete"
		if not _v076_close_phase(reason):
			return
	super._finish_macro_boundary()


func _v076_expire_maintenance() -> void:
	var phase := _v076_clock_phase()
	if _phase != "maintenance" or not bool(phase.get("expired", false)) or str(phase.get("batch_id", "")) != _batch_id():
		_fail("v076_maintenance_expiry_not_current", {})
		return
	# No automatic player action, merge, draw, or RNG is created on expiry.
	for actor_id in _player_ids:
		if bool(_maintenance_done.get(actor_id, false)):
			continue
		var dbg := _dbg_by_player.get(actor_id) as RefCounted
		var intent := dbg.call("create_authority_intent", "intent.maintenance.expiry.%s.%d" % [actor_id, _batch_number], DBG_CORE.ACTION_END_MAINTENANCE, {"boundary_id": str(phase["boundary_id"])}) as Dictionary
		var receipt := dbg.call("apply_intent", intent) as Dictionary
		if not bool(receipt.get("success", false)):
			_fail("v076_maintenance_system_end_failed", receipt)
			return
		_maintenance_done[actor_id] = true
	if _all_maintenance_done():
		_finish_macro_boundary()


func _process(delta: float) -> void:
	# Explicitly bound v3 production advances only from the Kernel callback.
	if _v076_world_time_enabled:
		return
	if _phase in ["idle", "settled", "failed"]:
		return
	if _playtest_pace_multiplier == 0:
		return
	var scaled_delta := (
		delta
		* float(_playtest_pace_multiplier)
		* (30.0 if _accelerated else 1.0)
	)
	_clock_msec += maxi(1, int(round(scaled_delta * 1000.0)))
	match _phase:
		"submission":
			_process_submission()
		"resolving":
			resolve_next_action()
		"maintenance":
			_process_maintenance()
		"terminal_draining":
			_process_terminal_drain()


func bind_combat_owner(owner: Node) -> Dictionary:
	if not is_instance_valid(owner):
		return _reject_action("combat_runtime_owner_missing")
	for method_name in COMBAT_OWNER_METHODS:
		if not owner.has_method(method_name):
			return _reject_action(
				"combat_runtime_owner_method_missing:%s" % method_name
			)
	_combat_owner = owner
	_connect_combat_observers()
	return {
		"accepted": true,
		"reason_code": "v075_combat_runtime_owner_bound",
		"combat_runtime_owner_count": 1,
		"combat_state_writer_count": 1,
	}


func bind_combat_telemetry_service(service: Object) -> Dictionary:
	if not is_instance_valid(service):
		return _reject_action("combat_telemetry_service_missing")
	if is_instance_valid(_combat_presentation_consumer):
		return _reject_action("combat_observers_already_connected")
	for method_name in COMBAT_TELEMETRY_METHODS:
		if not service.has_method(method_name):
			return _reject_action(
				"combat_telemetry_method_missing:%s" % method_name
			)
	_combat_telemetry_bridge = service
	return {
		"accepted": true,
		"reason_code": "v075_combat_telemetry_service_bound",
		"combat_telemetry_gameplay_owner_count": 0,
		"combat_telemetry_rng_owner_count": 0,
		"combat_telemetry_world_mutation_count": 0,
	}


func bind_v076_monster_production_adapter(adapter: Node) -> Dictionary:
	if not is_instance_valid(adapter):
		return _reject_action("v076_monster_production_adapter_missing")
	if is_instance_valid(_v076_monster_production_adapter):
		return _reject_action("v076_monster_production_adapter_already_bound")
	for method_name in [
		"prepare_monster_autonomy_cutover",
		"submit_prepared_monster_autonomy",
		"production_face_for_region",
	]:
		if not adapter.has_method(method_name):
			return _reject_action(
				"v076_monster_production_adapter_method_missing:%s" % method_name
			)
	_v076_monster_production_adapter = adapter
	return {
		"accepted": true,
		"reason_code": "v076_monster_production_adapter_bound",
		"monster_production_adapter_count": 1,
	}


func _new_game_publication_stage_authorized(required_stage: String) -> bool:
	if not _new_game_publication_stage_authority_required:
		return true
	if not _new_game_publication_stage_authority.is_valid():
		return false
	var authorization: Variant = (
		_new_game_publication_stage_authority.call(required_stage)
	)
	return typeof(authorization) == TYPE_BOOL and bool(authorization)


func _clear_new_game_publication_stage_authority() -> void:
	_new_game_publication_stage_authority = Callable()
	_new_game_publication_stage_authority_required = false

func start_new_game(
	player_count: int = 4,
	seed_value: int = DEFAULT_MATCH_SEED,
	accelerated: bool = false,
	automate_local_human: bool = false,
	map_request: Dictionary = {}
) -> Dictionary:
	var prepared := prepare_new_game(
		player_count,
		seed_value,
		accelerated,
		automate_local_human,
		map_request,
		true
	)
	if not bool(prepared.get("accepted", false)):
		return prepared
	var transaction_id := str(prepared.get("transaction_id", ""))
	var activated := activate_prepared_new_game(transaction_id)
	if not bool(activated.get("accepted", false)):
		return abort_prepared_new_game(transaction_id, activated)
	var sealed := seal_prepared_new_game_publication(transaction_id)
	if not bool(sealed.get("accepted", false)):
		return abort_prepared_new_game(transaction_id, sealed)
	var finalized := finalize_prepared_new_game_publication(
		transaction_id
	)
	if not bool(finalized.get("accepted", false)):
		return abort_prepared_new_game(transaction_id, finalized)
	emit_finalized_new_game_signals(transaction_id)
	complete_finalized_new_game_publication(transaction_id)
	return finalized


func validate_new_game_initialization_idle() -> Dictionary:
	if _new_game_transaction_stage != "idle":
		return _reject("new_game_transaction_in_progress")
	if not _new_game_runtime_idle_for_initialization():
		return _reject("new_game_requires_idle_runtime")
	if not is_instance_valid(_combat_owner):
		return _reject("combat_runtime_owner_not_bound")
	return {
		"accepted": true,
		"reason_code": "v075_new_game_initialization_idle",
	}


func _new_game_runtime_idle_for_initialization() -> bool:
	if (
		_phase != "idle"
		or not _player_ids.is_empty()
		or not _match_id.is_empty()
		or _track_core != null
		or not _map_genesis_receipt.is_empty()
		or _combat_initialized
	):
		return false
	if (
		is_instance_valid(_combat_owner)
		and _combat_owner.has_method("debug_snapshot")
	):
		var combat_debug := (
			_combat_owner.call("debug_snapshot") as Dictionary
		)
		var residuals := (
			combat_debug.get(
				"failed_initialization_residuals",
				{}
			) as Dictionary
		)
		if (
			bool(combat_debug.get("initialized", false))
			or str(combat_debug.get("phase", "idle")) != "idle"
			or bool(combat_debug.get(
				"initialization_transaction_active",
				false
			))
			or (
				not residuals.is_empty()
				and int(residuals.get(
					"remaining_state_entry_count",
					-1
				)) != 0
			)
		):
			return false
	return true


func _initialization_signal_connection_signatures(
	source: Object,
	signal_name: StringName
) -> Array:
	var signatures: Array = []
	if not is_instance_valid(source) or not source.has_signal(signal_name):
		return signatures
	for connection_variant in source.get_signal_connection_list(signal_name):
		var connection := connection_variant as Dictionary
		var target_callable: Callable = connection.get(
			"callable",
			Callable()
		)
		signatures.append({
			"signal": str(signal_name),
			"target_instance_id": (
				target_callable.get_object_id()
				if target_callable.is_valid()
				else 0
			),
			"method": (
				str(target_callable.get_method())
				if target_callable.is_valid()
				else ""
			),
			"flags": int(connection.get("flags", 0)),
		})
	signatures.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return JSON.stringify(left) < JSON.stringify(right)
	)
	return signatures


func _initialization_composition_delta_count(
	before: Dictionary,
	after: Dictionary,
	field_names: Array
) -> int:
	var delta_count := 0
	for field_name_variant in field_names:
		var field_name := str(field_name_variant)
		if before.get(field_name) != after.get(field_name):
			delta_count += 1
	return delta_count


func _add_cleanup_residual_delta(
	result: Dictionary,
	field_name: String,
	delta_count: int
) -> void:
	if (
		delta_count <= 0
		or not result.has(field_name)
		or typeof(result.get(field_name)) != TYPE_INT
	):
		return
	result[field_name] = int(result.get(field_name)) + delta_count


func _capture_initialization_composition_state() -> Dictionary:
	var telemetry_debug: Dictionary = {}
	if (
		is_instance_valid(_combat_telemetry_bridge)
		and _combat_telemetry_bridge.has_method("debug_snapshot")
	):
		telemetry_debug = (
			_combat_telemetry_bridge.call("debug_snapshot") as Dictionary
		).duplicate(true)
	var presentation_debug: Dictionary = {}
	if (
		is_instance_valid(_combat_presentation_consumer)
		and _combat_presentation_consumer.has_method("debug_snapshot")
	):
		presentation_debug = (
			_combat_presentation_consumer.call("debug_snapshot") as Dictionary
		).duplicate(true)
	var combat_owner_parent := (
		_combat_owner.get_parent()
		if is_instance_valid(_combat_owner)
		else null
	)
	var presentation_parent := (
		_combat_presentation_consumer.get_parent()
		if is_instance_valid(_combat_presentation_consumer)
		else null
	)
	return {
		"combat_owner_instance_id": (
			_combat_owner.get_instance_id()
			if is_instance_valid(_combat_owner)
			else 0
		),
		"combat_owner_parent_instance_id": (
			combat_owner_parent.get_instance_id()
			if is_instance_valid(combat_owner_parent)
			else 0
		),
		"combat_projection_adapter_instance_id": (
			_combat_projection_adapter.get_instance_id()
			if is_instance_valid(_combat_projection_adapter)
			else 0
		),
		"combat_ai_adapter_instance_id": (
			_combat_ai_adapter.get_instance_id()
			if is_instance_valid(_combat_ai_adapter)
			else 0
		),
		"combat_telemetry_instance_id": (
			_combat_telemetry_bridge.get_instance_id()
			if is_instance_valid(_combat_telemetry_bridge)
			else 0
		),
		"combat_presentation_instance_id": (
			_combat_presentation_consumer.get_instance_id()
			if is_instance_valid(_combat_presentation_consumer)
			else 0
		),
		"combat_presentation_parent_instance_id": (
			presentation_parent.get_instance_id()
			if is_instance_valid(presentation_parent)
			else 0
		),
		"match_started_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"match_started"
			)
		),
		"state_changed_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"state_changed"
			)
		),
		"runtime_fault_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"runtime_fault"
			)
		),
		"final_settlement_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"final_settlement_committed"
			)
		),
		"resolution_presented_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"resolution_presented"
			)
		),
		"playtest_observation_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"playtest_observation_ready"
			)
		),
		"presentation_cue_connections": (
			_initialization_signal_connection_signatures(
				_combat_presentation_consumer,
				&"presentation_cue_ready"
			)
		),
		"presentation_receipt_connections": (
			_initialization_signal_connection_signatures(
				self,
				&"combat_presentation_receipt_ready"
			)
		),
		"telemetry_debug": telemetry_debug,
		"presentation_debug": presentation_debug,
	}


func _reset_new_game_observers() -> void:
	if (
		is_instance_valid(_combat_telemetry_bridge)
		and _combat_telemetry_bridge.has_method("reset_for_new_match")
	):
		_combat_telemetry_bridge.call("reset_for_new_match")
	if (
		is_instance_valid(_combat_presentation_consumer)
		and _combat_presentation_consumer.has_method("reset_for_new_match")
	):
		_combat_presentation_consumer.call("reset_for_new_match")


func prepare_new_game(
	player_count: int = 4,
	seed_value: int = DEFAULT_MATCH_SEED,
	accelerated: bool = false,
	automate_local_human: bool = false,
	map_request: Dictionary = {},
	publish_fault_on_failure: bool = false,
	publication_stage_authority: Callable = Callable()
) -> Dictionary:
	var preflight := validate_new_game_initialization_idle()
	if not bool(preflight.get("accepted", false)):
		return preflight
	_new_game_publication_stage_authority = publication_stage_authority
	_new_game_publication_stage_authority_required = (
		publication_stage_authority.is_valid()
	)
	var signals_were_blocked := is_blocking_signals()
	var previous_match_sequence := _match_sequence
	var composition_checkpoint := (
		_capture_initialization_composition_state()
	)
	_new_game_initialization_attempt_sequence += 1
	var transaction_id := "runtime.new_game.%s.%06d" % [
		str(absi(seed_value)),
		previous_match_sequence + 1,
	]
	var initialization_ownership_token := JSON.stringify({
		"runtime_instance_id": get_instance_id(),
		"attempt_sequence": _new_game_initialization_attempt_sequence,
		"transaction_id": transaction_id,
	}).sha256_text().to_lower()
	_new_game_transaction_stage = "prepare"
	_new_game_transaction = {
		"schema": "V075RuntimeNewGameTransactionV1",
		"transaction_id": transaction_id,
		"initialization_ownership_token": initialization_ownership_token,
		"previous_match_sequence": previous_match_sequence,
		"signals_were_blocked": signals_were_blocked,
		"publish_fault_on_failure": publish_fault_on_failure,
		"composition_checkpoint": composition_checkpoint.duplicate(true),
	}
	set_block_signals(true)
	var begin_transaction_variant: Variant = _combat_owner.call(
		"begin_initialization_transaction",
		{
			"schema": "V075CombatInitializationTransactionContextV1",
			"ownership_token": initialization_ownership_token,
		}
	)
	var begin_transaction: Dictionary = {}
	if begin_transaction_variant is Dictionary:
		begin_transaction = (
			begin_transaction_variant as Dictionary
		).duplicate(true)
	if (
		begin_transaction.get("schema")
			!= "V075CombatInitializationTransactionReceiptV1"
		or typeof(begin_transaction.get("accepted")) != TYPE_BOOL
		or not bool(begin_transaction.get("accepted"))
	):
		return _abort_v075_new_game(
			"combat_initialization_transaction_begin_failed",
			begin_transaction,
			previous_match_sequence,
			signals_were_blocked,
			publish_fault_on_failure
		)
	var started := super.start_new_game(
		player_count,
		seed_value,
		accelerated,
		automate_local_human,
		map_request
	)
	if not bool(started.get("accepted", false)):
		var failure_detail: Dictionary = {}
		if started.get("detail", {}) is Dictionary:
			failure_detail = (
				started.get("detail", {}) as Dictionary
			).duplicate(true)
		return _abort_v075_new_game(
			_strict_public_failure_reason_code(started, "v075_new_game_failed"),
			failure_detail,
			previous_match_sequence,
			signals_were_blocked,
			publish_fault_on_failure
		)
	_new_game_transaction_stage = "owner_initialize"
	var initialized := _combat_owner.call(
		"initialize",
		_player_ids,
		_map_genesis_receipt,
		{}
	) as Dictionary
	if not bool(initialized.get("accepted", false)):
		return _abort_v075_new_game(
			"combat_runtime_initialization_failed",
			initialized,
			previous_match_sequence,
			signals_were_blocked,
			publish_fault_on_failure
		)
	_combat_initialized = true
	var batch_started := _begin_combat_batch()
	if not bool(batch_started.get("accepted", false)):
		return _abort_v075_new_game(
			"combat_batch_initialization_failed",
			batch_started,
			previous_match_sequence,
			signals_were_blocked,
			publish_fault_on_failure
		)
	var snapshot := player_snapshot(_local_player_id)
	if snapshot.is_empty():
		return _abort_v075_new_game(
			"v075_initial_player_projection_failed",
			{},
			previous_match_sequence,
			signals_were_blocked,
			publish_fault_on_failure
		)
	var result := started.duplicate(true)
	result["reason_code"] = "v075_new_game_prepared"
	result["ruleset_id"] = V075_RULESET_ID
	result["constitution_id"] = V075_CONSTITUTION_ID
	result["combat_runtime_owner_count"] = 1
	result["combat_state_writer_count"] = 1
	result["combat_cutover_domain_count"] = V075_CUTOVER_DOMAIN_COUNT
	result["transaction_id"] = transaction_id
	result["transaction_stage"] = "owner_initialized"
	_new_game_transaction["started"] = result.duplicate(true)
	_new_game_transaction["snapshot"] = snapshot.duplicate(true)
	_new_game_transaction_stage = "owner_initialized"
	return result


func activate_prepared_new_game(transaction_id: String) -> Dictionary:
	if (
		_new_game_transaction_stage != "owner_initialized"
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get("transaction_id", ""))
	):
		return _reject("prepared_new_game_transaction_invalid")
	var snapshot := player_snapshot(_local_player_id)
	var combat_debug := _combat_owner.call("debug_snapshot") as Dictionary
	if (
		not _combat_initialized
		or snapshot.is_empty()
		or str(snapshot.get("ruleset_id", "")) != V075_RULESET_ID
		or _map_genesis_receipt.is_empty()
		or _player_ids.size() < 3
		or not bool(combat_debug.get("initialized", false))
		or str(combat_debug.get("phase", "")) == "idle"
	):
		return _reject("prepared_new_game_activation_validation_failed")
	var state_fingerprint := JSON.stringify(snapshot).sha256_text().to_lower()
	if state_fingerprint.is_empty():
		return _reject("prepared_new_game_fingerprint_failed")
	_new_game_transaction["snapshot"] = snapshot.duplicate(true)
	_new_game_transaction["final_state_fingerprint"] = state_fingerprint
	_new_game_transaction_stage = "owner_activated"
	return {
		"accepted": true,
		"reason_code": "v075_new_game_owner_activated",
		"transaction_id": transaction_id,
		"transaction_stage": _new_game_transaction_stage,
		"final_state_fingerprint": state_fingerprint,
	}


func seal_prepared_new_game_publication(transaction_id: String) -> Dictionary:
	if (
		_new_game_transaction_stage != "owner_activated"
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get("transaction_id", ""))
	):
		return _reject("prepared_new_game_publication_not_ready")
	_new_game_transaction_stage = "publication_sealed"
	return {
		"accepted": true,
		"reason_code": "v075_new_game_publication_sealed",
		"transaction_id": transaction_id,
		"pending_initialization_rollback": true,
	}


func finalize_prepared_new_game_publication(
	transaction_id: String
) -> Dictionary:
	if (
		_new_game_transaction_stage != "publication_sealed"
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get("transaction_id", ""))
	):
		return _reject("prepared_new_game_publication_not_sealed")
	var result := (
		_new_game_transaction.get("started", {}) as Dictionary
	).duplicate(true)
	result["reason_code"] = "v075_new_game_started"
	result["transaction_stage"] = "complete"
	result["pending_initialization_rollback"] = false
	result["runtime_signal_publication_count"] = 1
	_new_game_transaction["finalized_receipt"] = result.duplicate(true)
	_new_game_transaction_stage = "publication_finalized"
	return result


func emit_finalized_new_game_signals(transaction_id: String) -> void:
	if (
		_new_game_transaction_stage != "publication_finalized"
		or not _new_game_publication_stage_authorized(
			"publish_runtime_signals"
		)
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get(
			"transaction_id",
			""
		))
		or (
			_new_game_transaction.get(
				"finalized_receipt",
				{}
			) as Dictionary
		).is_empty()
	):
		return
	var snapshot := (
		_new_game_transaction.get("snapshot", {}) as Dictionary
	).duplicate(true)
	if snapshot.is_empty():
		return
	var signals_were_blocked := bool(
		_new_game_transaction.get("signals_were_blocked", false)
	)
	_new_game_transaction_stage = "publishing"
	_reset_new_game_observers()
	set_block_signals(signals_were_blocked)
	_new_game_publication_count += 1
	if not signals_were_blocked:
		match_started.emit(snapshot.duplicate(true))
		state_changed.emit(snapshot.duplicate(true))
	_new_game_transaction_stage = "published_waiting_completion"
	_invalidate_v075_debug_snapshot_cache()


func complete_finalized_new_game_publication(
	transaction_id: String
) -> void:
	if (
		_new_game_transaction_stage != "published_waiting_completion"
		or not _new_game_publication_stage_authorized(
			"complete_runtime_publication"
		)
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get(
			"transaction_id",
			""
		))
	):
		return
	_new_game_transaction = {}
	_new_game_transaction_stage = "idle"
	_invalidate_v075_debug_snapshot_cache()
	_clear_new_game_publication_stage_authority()


func publish_prepared_new_game(transaction_id: String) -> Dictionary:
	var finalized := finalize_prepared_new_game_publication(
		transaction_id
	)
	if not bool(finalized.get("accepted", false)):
		return finalized
	emit_finalized_new_game_signals(transaction_id)
	complete_finalized_new_game_publication(transaction_id)
	return finalized


func _strict_public_failure_reason_code(
	source: Dictionary,
	fallback: String
) -> String:
	var value: Variant = source.get("reason_code")
	if (
		typeof(value) == TYPE_STRING
		and not str(value).is_empty()
	):
		return str(value)
	return fallback

func abort_prepared_new_game(
	transaction_id: String,
	primary_failure: Dictionary
) -> Dictionary:
	if (
		_new_game_transaction_stage in [
			"idle",
			"publishing",
			"published_waiting_completion",
		]
		or transaction_id.is_empty()
		or transaction_id != str(_new_game_transaction.get("transaction_id", ""))
	):
		return _reject("prepared_new_game_abort_transaction_invalid")
	return _abort_v075_new_game(
		_strict_public_failure_reason_code(
			primary_failure,
			"v075_prepared_new_game_aborted"
		),
		primary_failure,
		int(_new_game_transaction.get(
			"previous_match_sequence",
			_match_sequence
		)),
		bool(_new_game_transaction.get("signals_were_blocked", false)),
		bool(_new_game_transaction.get("publish_fault_on_failure", false))
	)


func _abort_v075_new_game(
	reason_code: String,
	detail: Dictionary,
	previous_match_sequence: int,
	signals_were_blocked: bool,
	publish_fault: bool
) -> Dictionary:
	var failed_stage := _new_game_transaction_stage
	var transaction_id := str(_new_game_transaction.get(
		"transaction_id",
		""
	))
	var primary_failure := {
		"accepted": false,
		"reason_code": reason_code,
		"failed_stage": failed_stage,
		"detail": _sanitize_initialization_failure_detail(detail),
	}
	var cleanup_result: Dictionary = {}
	var cleanup_invoked := false
	if (
		is_instance_valid(_combat_owner)
		and _combat_owner.has_method("cleanup_failed_initialization")
	):
		cleanup_invoked = true
		var cleanup_variant: Variant = _combat_owner.call(
			"cleanup_failed_initialization",
			{
				"schema": "V075FailedInitializationCleanupContextV1",
				"ownership_token": str(_new_game_transaction.get(
					"initialization_ownership_token",
					""
				)),
				"failed_stage": failed_stage,
				"primary_reason_code": reason_code,
			}
		)
		if cleanup_variant is Dictionary:
			cleanup_result = (
				cleanup_variant as Dictionary
			).duplicate(true)
	else:
		cleanup_result = {
			"accepted": false,
			"reason_code": "cleanup_failed_initialization_contract_missing",
			"failed_cleanup_stage": "contract",
			"remaining_binding_count": -1,
			"remaining_subscription_count": -1,
		}
	var combat_cleanup_verification := (
		_verify_combat_cleanup_residuals()
	)
	var actual_combat_residuals := (
		combat_cleanup_verification.get("residuals", {}) as Dictionary
	)
	var cleanup_contract_valid := (
		_failed_initialization_cleanup_result_contract_valid(
			cleanup_result
		)
	)
	if not cleanup_contract_valid:
		cleanup_result = _failed_initialization_cleanup_contract_failure(
			actual_combat_residuals,
			cleanup_invoked,
			cleanup_result
		)
	if not bool(combat_cleanup_verification.get("verified", false)):
		cleanup_result = cleanup_result.duplicate(true)
		var cleanup_reported_success := (
			typeof(cleanup_result.get("accepted")) == TYPE_BOOL
			and bool(cleanup_result.get("accepted"))
		)
		cleanup_result["accepted"] = false
		if (
			not cleanup_contract_valid
			or cleanup_reported_success
			or not cleanup_result.has("failed_cleanup_stage")
			or typeof(cleanup_result.get("failed_cleanup_stage"))
				!= TYPE_STRING
			or str(cleanup_result.get("failed_cleanup_stage")).is_empty()
		):
			cleanup_result["failed_cleanup_stage"] = (
				"combat_residual_verification"
			)
		for residual_field in [
			"remaining_binding_count",
			"remaining_subscription_count",
			"remaining_private_skill_count",
			"remaining_instant_sequence_count",
			"remaining_military_mission_count",
			"remaining_receipt_count",
			"remaining_ai_binding_count",
			"remaining_player_projection_binding_count",
			"remaining_telemetry_binding_count",
			"remaining_state_entry_count",
		]:
			if (
				actual_combat_residuals.has(residual_field)
				and typeof(actual_combat_residuals.get(residual_field))
					== TYPE_INT
			):
				var reported_count := 0
				if (
					cleanup_result.has(residual_field)
					and typeof(cleanup_result.get(residual_field))
						== TYPE_INT
				):
					reported_count = maxi(
						0,
						int(cleanup_result.get(residual_field))
					)
				cleanup_result[residual_field] = maxi(
					reported_count,
					maxi(
						0,
						int(actual_combat_residuals.get(
							residual_field
						))
					)
				)
	var composition_checkpoint := (
		_new_game_transaction.get(
			"composition_checkpoint",
			{}
		) as Dictionary
	).duplicate(true)
	_reset_runtime()
	var composition_after := _capture_initialization_composition_state()
	var object_binding_delta_count := (
		_initialization_composition_delta_count(
			composition_checkpoint,
			composition_after,
			[
				"combat_owner_instance_id",
				"combat_owner_parent_instance_id",
			]
		)
	)
	var ai_binding_delta_count := (
		_initialization_composition_delta_count(
			composition_checkpoint,
			composition_after,
			["combat_ai_adapter_instance_id"]
		)
	)
	var player_projection_delta_count := (
		_initialization_composition_delta_count(
			composition_checkpoint,
			composition_after,
			[
				"combat_projection_adapter_instance_id",
				"combat_presentation_instance_id",
				"combat_presentation_parent_instance_id",
				"presentation_debug",
			]
		)
	)
	var telemetry_delta_count := (
		_initialization_composition_delta_count(
			composition_checkpoint,
			composition_after,
			[
				"combat_telemetry_instance_id",
				"telemetry_debug",
			]
		)
	)
	var subscription_delta_count := (
		_initialization_composition_delta_count(
			composition_checkpoint,
			composition_after,
			[
				"match_started_connections",
				"state_changed_connections",
				"runtime_fault_connections",
				"final_settlement_connections",
				"resolution_presented_connections",
				"playtest_observation_connections",
				"presentation_cue_connections",
				"presentation_receipt_connections",
			]
		)
	)
	var external_state_mutation_count := (
		object_binding_delta_count
		+ ai_binding_delta_count
		+ player_projection_delta_count
		+ telemetry_delta_count
		+ subscription_delta_count
	)
	var composition_binding_parity := (
		not composition_checkpoint.is_empty()
		and external_state_mutation_count == 0
	)
	cleanup_result = cleanup_result.duplicate(true)
	cleanup_result["composition_object_binding_delta_count"] = (
		object_binding_delta_count
	)
	cleanup_result["composition_ai_binding_delta_count"] = (
		ai_binding_delta_count
	)
	cleanup_result["composition_player_projection_delta_count"] = (
		player_projection_delta_count
	)
	cleanup_result["composition_telemetry_delta_count"] = (
		telemetry_delta_count
	)
	cleanup_result["composition_subscription_delta_count"] = (
		subscription_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"remaining_binding_count",
		object_binding_delta_count
			+ ai_binding_delta_count
			+ player_projection_delta_count
			+ telemetry_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"remaining_subscription_count",
		subscription_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"remaining_ai_binding_count",
		ai_binding_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"remaining_player_projection_binding_count",
		player_projection_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"remaining_telemetry_binding_count",
		telemetry_delta_count
	)
	_add_cleanup_residual_delta(
		cleanup_result,
		"external_state_mutation_count",
		external_state_mutation_count
	)
	if not composition_binding_parity:
		var combat_cleanup_was_accepted := (
			typeof(cleanup_result.get("accepted")) == TYPE_BOOL
			and bool(cleanup_result.get("accepted"))
		)
		cleanup_result["accepted"] = false
		if (
			combat_cleanup_was_accepted
			or not cleanup_result.has("failed_cleanup_stage")
			or str(cleanup_result.get("failed_cleanup_stage")).is_empty()
		):
			cleanup_result["failed_cleanup_stage"] = (
				"composition_binding_parity"
			)
		cleanup_result["cleanup_owned_state_only"] = false
	cleanup_result["composition_binding_parity"] = (
		composition_binding_parity
	)
	var cleanup_accepted := _failed_initialization_cleanup_accepted(
		cleanup_result
	)
	_match_sequence = previous_match_sequence
	_new_game_transaction = {}
	_new_game_transaction_stage = "idle"
	_clear_new_game_publication_stage_authority()
	_new_game_abort_count += 1
	_runtime_error_count += 1
	var receipt: Dictionary
	var sanitized_cleanup_result := (
		_sanitize_initialization_failure_detail(cleanup_result)
	)
	if cleanup_accepted:
		receipt = {
			"schema": "V075InitializationFailureV1",
			"accepted": false,
			"reason_code": reason_code,
			"detail": _sanitize_initialization_failure_detail(detail),
			"failed_stage": failed_stage,
			"cleanup": sanitized_cleanup_result.duplicate(true),
		}
	else:
		_new_game_cleanup_failure_count += 1
		receipt = {
			"schema": "V075InitializationFailureV1",
			"accepted": false,
			"reason_code": "initialization_failed_and_cleanup_failed",
			"failed_stage": failed_stage,
			"primary_initialization_failure": primary_failure.duplicate(true),
			"cleanup_failure": sanitized_cleanup_result.duplicate(true),
		}
		for cleanup_field in [
			"failed_cleanup_stage",
			"cleanup_invocation_count",
			"already_clean",
			"external_state_mutation_count",
			"cleanup_owned_state_only",
			"composition_binding_parity",
			"composition_object_binding_delta_count",
			"composition_ai_binding_delta_count",
			"composition_player_projection_delta_count",
			"composition_telemetry_delta_count",
			"composition_subscription_delta_count",
			"remaining_binding_count",
			"remaining_subscription_count",
			"remaining_private_skill_count",
			"remaining_instant_sequence_count",
			"remaining_military_mission_count",
			"remaining_receipt_count",
			"remaining_ai_binding_count",
			"remaining_player_projection_binding_count",
			"remaining_telemetry_binding_count",
			"remaining_state_entry_count",
		]:
			if sanitized_cleanup_result.has(cleanup_field):
				receipt[cleanup_field] = sanitized_cleanup_result.get(
					cleanup_field
				)
	set_block_signals(signals_were_blocked)
	if publish_fault and not signals_were_blocked:
		runtime_fault.emit(receipt.duplicate(true))
	return receipt


func _verify_combat_cleanup_residuals() -> Dictionary:
	var verification := {
		"verified": false,
		"residuals": {},
	}
	if (
		not is_instance_valid(_combat_owner)
		or not _combat_owner.has_method("debug_snapshot")
	):
		return verification
	var debug_variant: Variant = _combat_owner.call("debug_snapshot")
	if not (debug_variant is Dictionary):
		return verification
	var combat_debug := debug_variant as Dictionary
	var residual_variant: Variant = combat_debug.get(
		"failed_initialization_residuals"
	)
	if not (residual_variant is Dictionary):
		return verification
	var residuals := residual_variant as Dictionary
	verification["residuals"] = residuals.duplicate(true)
	if (
		not combat_debug.has("initialized")
		or typeof(combat_debug.get("initialized")) != TYPE_BOOL
		or bool(combat_debug.get("initialized"))
		or not combat_debug.has("phase")
		or typeof(combat_debug.get("phase")) != TYPE_STRING
		or str(combat_debug.get("phase")) != "idle"
	):
		return verification
	for residual_field in [
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]:
		if (
			not residuals.has(residual_field)
			or typeof(residuals.get(residual_field)) != TYPE_INT
			or int(residuals.get(residual_field)) != 0
		):
			return verification
	verification["verified"] = true
	return verification


func _failed_initialization_cleanup_result_contract_valid(
	result: Dictionary
) -> bool:
	var string_fields := [
		"schema",
		"reason_code",
		"failed_cleanup_stage",
	]
	var boolean_fields := [
		"accepted",
		"already_clean",
		"cleanup_owned_state_only",
	]
	var integer_fields := [
		"cleanup_invocation_count",
		"external_state_mutation_count",
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]
	for field_name in string_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_STRING
		):
			return false
	for field_name in boolean_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_BOOL
		):
			return false
	for field_name in integer_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_INT
			or int(result.get(field_name)) < 0
		):
			return false
	if (
		result.get("schema")
			!= "V075FailedInitializationCleanupResultV1"
		or int(result.get("cleanup_invocation_count")) < 1
	):
		return false
	if bool(result.get("accepted")):
		if (
			result.get("reason_code")
				!= "combat_failed_initialization_cleaned"
			or not str(result.get("failed_cleanup_stage")).is_empty()
			or not bool(result.get("cleanup_owned_state_only"))
			or int(result.get("external_state_mutation_count")) != 0
		):
			return false
		for count_field in integer_fields:
			if (
				count_field != "cleanup_invocation_count"
				and int(result.get(count_field)) != 0
			):
				return false
	else:
		if (
			str(result.get("reason_code")).is_empty()
			or str(result.get("failed_cleanup_stage")).is_empty()
		):
			return false
	return true


func _failed_initialization_cleanup_contract_failure(
	actual_residuals: Dictionary,
	cleanup_invoked: bool,
	raw_result: Dictionary
) -> Dictionary:
	var invocation_count := 1 if cleanup_invoked else 0
	if (
		raw_result.has("cleanup_invocation_count")
		and typeof(raw_result.get("cleanup_invocation_count")) == TYPE_INT
	):
		invocation_count = maxi(
			invocation_count,
			maxi(0, int(raw_result.get("cleanup_invocation_count")))
		)
	var result := {
		"schema": "V075FailedInitializationCleanupResultV1",
		"accepted": false,
		"reason_code": "cleanup_failed_initialization_result_invalid",
		"failed_cleanup_stage": "cleanup_result_contract",
		"cleanup_invocation_count": invocation_count,
		"already_clean": false,
		"external_state_mutation_count": 0,
		"cleanup_owned_state_only": false,
	}
	for residual_field in [
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]:
		result[residual_field] = (
			int(actual_residuals.get(residual_field))
			if (
				actual_residuals.has(residual_field)
				and typeof(actual_residuals.get(residual_field)) == TYPE_INT
			)
			else -1
		)
	return result

func _failed_initialization_cleanup_accepted(result: Dictionary) -> bool:
	var string_fields := [
		"schema",
		"reason_code",
		"failed_cleanup_stage",
	]
	var boolean_fields := [
		"accepted",
		"already_clean",
		"cleanup_owned_state_only",
		"composition_binding_parity",
	]
	var integer_fields := [
		"cleanup_invocation_count",
		"external_state_mutation_count",
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]
	for field_name in string_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_STRING
		):
			return false
	for field_name in boolean_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_BOOL
		):
			return false
	for field_name in integer_fields:
		if (
			not result.has(field_name)
			or typeof(result.get(field_name)) != TYPE_INT
		):
			return false
	if (
		result.get("schema")
			!= "V075FailedInitializationCleanupResultV1"
		or not bool(result.get("accepted"))
		or result.get("reason_code")
			!= "combat_failed_initialization_cleaned"
		or not str(result.get("failed_cleanup_stage")).is_empty()
		or int(result.get("cleanup_invocation_count")) < 1
		or not bool(result.get("cleanup_owned_state_only"))
		or not bool(result.get("composition_binding_parity"))
	):
		return false
	for count_field in integer_fields:
		if (
			count_field != "cleanup_invocation_count"
			and int(result.get(count_field)) != 0
		):
			return false
	return true


func _initialization_failure_field_has_safe_type(
	field_name: String,
	value: Variant
) -> bool:
	if field_name in [
		"schema",
		"reason_code",
		"ruleset_id",
		"failed_stage",
		"failed_cleanup_stage",
	]:
		return typeof(value) == TYPE_STRING
	if field_name in [
		"accepted",
		"already_clean",
		"cleanup_owned_state_only",
		"composition_binding_parity",
	]:
		return typeof(value) == TYPE_BOOL
	if field_name in [
		"cleanup_invocation_count",
		"external_state_mutation_count",
		"composition_object_binding_delta_count",
		"composition_ai_binding_delta_count",
		"composition_player_projection_delta_count",
		"composition_telemetry_delta_count",
		"composition_subscription_delta_count",
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]:
		return typeof(value) == TYPE_INT
	return false


func _sanitize_initialization_failure_detail(source: Dictionary) -> Dictionary:
	var sanitized: Dictionary = {}
	for field_name in [
		"schema",
		"accepted",
		"reason_code",
		"ruleset_id",
		"failed_stage",
		"failed_cleanup_stage",
		"already_clean",
		"cleanup_invocation_count",
		"external_state_mutation_count",
		"cleanup_owned_state_only",
		"composition_binding_parity",
		"composition_object_binding_delta_count",
		"composition_ai_binding_delta_count",
		"composition_player_projection_delta_count",
		"composition_telemetry_delta_count",
		"composition_subscription_delta_count",
		"remaining_binding_count",
		"remaining_subscription_count",
		"remaining_private_skill_count",
		"remaining_instant_sequence_count",
		"remaining_military_mission_count",
		"remaining_receipt_count",
		"remaining_ai_binding_count",
		"remaining_player_projection_binding_count",
		"remaining_telemetry_binding_count",
		"remaining_state_entry_count",
	]:
		if (
			source.has(field_name)
			and _initialization_failure_field_has_safe_type(
				field_name,
				source.get(field_name)
			)
		):
			sanitized[field_name] = source.get(field_name)
	return sanitized


func lock_player_submission(actor_id: String) -> Dictionary:
	if not _combat_initialized or not is_instance_valid(_combat_owner):
		return _reject_action("combat_runtime_unavailable")
	var runtime_checkpoint := _v075_capture_submission_checkpoint(actor_id)
	if runtime_checkpoint.is_empty():
		return _reject_action("submission_checkpoint_unavailable")
	var checkpoint := _combat_owner.call(
		"capture_checkpoint",
		"checkpoint.submission.%s.%s" % [_batch_id(), actor_id]
	) as Dictionary
	if checkpoint.is_empty():
		return _reject_action("combat_submission_checkpoint_unavailable")
	var result := super.lock_player_submission(actor_id)
	if not bool(result.get("accepted", false)):
		var runtime_rollback := _v075_restore_submission_checkpoint(
			runtime_checkpoint
		)
		var combat_rollback := _combat_owner.call(
			"rollback_checkpoint",
			checkpoint
		) as Dictionary
		if (
			not bool(runtime_rollback.get("accepted", false))
			or not _rollback_result_accepted(combat_rollback)
		):
			return _fail("submission_rollback_failed", {
				"runtime_rollback": runtime_rollback,
				"combat_rollback": combat_rollback,
			})
		_v075_submission_rollback_count += 1
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	return result


func _v075_capture_submission_checkpoint(actor_id: String) -> Dictionary:
	var dbg_checkpoint := _v075_capture_dbg_checkpoint(actor_id)
	if dbg_checkpoint.is_empty():
		return {}
	return {
		"accepted": true,
		"phase": _phase,
		"runtime_error_count": _runtime_error_count,
		"dbg_checkpoints": [dbg_checkpoint],
	}


func _v075_restore_submission_checkpoint(checkpoint: Dictionary) -> Dictionary:
	var rollback_ok := true
	var rollback_results: Array = []
	var rows := checkpoint.get("dbg_checkpoints", []) as Array
	for row_index in range(rows.size() - 1, -1, -1):
		var row_variant: Variant = rows[row_index]
		var row := row_variant as Dictionary
		var owner := row.get("owner") as Object
		var method_name := str(row.get("rollback_method", ""))
		if (
			owner != null
			and is_instance_valid(owner)
			and not method_name.is_empty()
			and owner.has_method(method_name)
		):
			var result := owner.call(
				method_name,
				row.get("checkpoint", {}) as Dictionary
			) as Dictionary
			rollback_results.append(result.duplicate(true))
			if not _rollback_result_accepted(result):
				rollback_ok = false
		else:
			rollback_ok = false
	_phase = str(checkpoint.get("phase", _phase))
	_runtime_error_count = int(
		checkpoint.get("runtime_error_count", _runtime_error_count)
	)
	return {
		"accepted": rollback_ok,
		"reason_code": "submission_checkpoint_restored"
			if rollback_ok
			else "submission_checkpoint_restore_failed",
		"rollback_results": rollback_results,
	}


func _v075_capture_dbg_checkpoint(owner_id: String) -> Dictionary:
	var owner_variant: Variant = _dbg_by_player.get(owner_id)
	var owner := owner_variant as Object
	if owner == null or not is_instance_valid(owner):
		return {}
	var checkpoint: Variant = {}
	var rollback_method := ""
	if owner.has_method("capture_checkpoint_v1") and owner.has_method(
		"rollback_v1"
	):
		checkpoint = owner.call("capture_checkpoint_v1")
		rollback_method = "rollback_v1"
	elif owner.has_method("capture_checkpoint") and owner.has_method(
		"rollback"
	):
		checkpoint = owner.call("capture_checkpoint")
		rollback_method = "rollback"
	if not checkpoint is Dictionary or (checkpoint as Dictionary).is_empty():
		return {}
	return {
		"owner_id": owner_id,
		"owner": owner,
		"checkpoint": (checkpoint as Dictionary).duplicate(true),
		"rollback_method": rollback_method,
	}


func _rollback_result_accepted(result: Dictionary) -> bool:
	return bool(result.get("accepted", result.get("rolled_back", false)))


func acquire_track_item(
	actor_id: String,
	source_instance_id: String
) -> Dictionary:
	var domain := ""
	var source_item: Dictionary = {}
	var private_before := _v076_owner_private_card_zone_snapshot(actor_id)
	if _track_core != null:
		var projection := _v075_track_projection(actor_id)
		var private_facts := (
			projection.get("viewer_private_facts", {}) as Dictionary
		)
		for item_variant in private_facts.get("own_segment_items", []) as Array:
			var item := item_variant as Dictionary
			if str(item.get("instance_id", "")) != source_instance_id:
				continue
			source_item = item.duplicate(true)
			var definition := CardDefinitionsV075.definition(
				str(item.get("card_definition_id", ""))
			)
			domain = CardDefinitionsV075.card_domain(
				str(definition.get("card_type", ""))
			)
			break
	var receipt := super.acquire_track_item(actor_id, source_instance_id)
	_clear_v075_track_projection_cache()
	if bool(receipt.get("accepted", false)):
		var private_after := _v076_owner_private_card_zone_snapshot(actor_id)
		_v076_publish_track_acquisition_presentation(
			actor_id,
			source_instance_id,
			source_item,
			receipt,
			private_before,
			private_after
		)
		_clear_v075_submission_caches()
		if domain == "monster":
			_combat_monster_purchase_count += 1
			if _combat_first_monster_purchase_batch < 0:
				_combat_first_monster_purchase_batch = _batch_number
		elif domain == "military":
			_combat_military_purchase_count += 1
			if _combat_first_military_purchase_batch < 0:
				_combat_first_military_purchase_batch = _batch_number
		if domain in ["monster", "military"]:
			receipt["combat_card_domain"] = domain
			receipt["event_kind"] = "%s_card_purchased" % domain
	return receipt


func _v076_publish_track_acquisition_presentation(
	actor_id: String,
	source_instance_id: String,
	source_item: Dictionary,
	application_receipt: Dictionary,
	private_before: Dictionary,
	private_after: Dictionary
) -> void:
	if actor_id != _local_player_id or source_item.is_empty() or _track_core == null:
		return
	var request_id := "request.track.%s.%d.%s" % [
		actor_id,
		_batch_number,
		source_instance_id.sha256_text().left(12),
	]
	var track_receipt := _track_core.call(
		"authoritative_receipt_v1",
		request_id
	) as Dictionary
	var target_zone := _v076_normalized_card_zone(str(
		application_receipt.get("destination_zone", "")
	))
	var target_collection := (
		"commodity_inventory"
		if target_zone == "commodity_inventory"
		else target_zone
	)
	var new_cards := _v076_new_cards_in_zone(
		private_before,
		private_after,
		target_collection
	)
	if track_receipt.is_empty() or new_cards.size() != 1:
		_v076_deck_lifecycle_lineage_failure_count += 1
		return
	var card_projection := _v076_card_lifecycle_projection(
		new_cards[0] as Dictionary
	)
	if card_projection.is_empty():
		_v076_deck_lifecycle_lineage_failure_count += 1
		return
	_v076_emit_deck_lifecycle_receipt(
		_v076_build_deck_lifecycle_receipt(
		"CARD_ACQUIRE",
		track_receipt,
		{
			"source_zone": "track",
			"target_zone": target_zone,
			"source_track_instance_id": source_instance_id,
			"card_instance_id": str(card_projection.get("instance_id", "")),
			"card_definition_id": str(card_projection.get(
				"definition_id",
				card_projection.get("card_definition_id", "")
			)),
			"card_projection": card_projection,
			"before_zone_counts": _v076_card_zone_counts(private_before),
			"after_zone_counts": _v076_card_zone_counts(private_after),
			"refill_count": 0,
			"reshuffle_count": 0,
		}
		)
	)


func _v076_owner_private_card_zone_snapshot(actor_id: String) -> Dictionary:
	var dbg := _dbg_by_player.get(actor_id) as RefCounted
	if dbg == null or not dbg.has_method("player_projection"):
		return {}
	var projection := dbg.call("player_projection", actor_id) as Dictionary
	var facts := projection.get("facts", {}) as Dictionary
	if facts.is_empty():
		return {}
	return {
		"revision": int(projection.get("revision", -1)),
		"hand": (facts.get("hand", []) as Array).duplicate(true),
		"hand_count": int(facts.get("hand_count", 0)),
		"draw_pile_count": int(facts.get("draw_pile_count", 0)),
		"discard": (facts.get("discard", []) as Array).duplicate(true),
		"discard_count": int(facts.get("discard_count", 0)),
		"commodity_inventory": (
			facts.get("commodity_inventory", []) as Array
		).duplicate(true),
		"commodity_inventory_count": int(facts.get(
			"commodity_inventory_count",
			0
		)),
	}


func _v076_new_cards_in_zone(
	before: Dictionary,
	after: Dictionary,
	zone_name: String
) -> Array:
	var prior_ids: Dictionary = {}
	for card_variant in before.get(zone_name, []) as Array:
		if card_variant is Dictionary:
			prior_ids[str((card_variant as Dictionary).get("instance_id", ""))] = true
	var result: Array = []
	for card_variant in after.get(zone_name, []) as Array:
		if not (card_variant is Dictionary):
			continue
		var card := card_variant as Dictionary
		var instance_id := str(card.get("instance_id", ""))
		if not instance_id.is_empty() and not prior_ids.has(instance_id):
			result.append(card.duplicate(true))
	return result


func _v076_card_lifecycle_projection(card: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for field_name in [
		"instance_id",
		"definition_id",
		"card_definition_id",
		"card_kind",
		"card_type",
		"primary_color",
		"level",
		"origin_class",
		"authority_zone",
		"projection_role",
		"name",
		"title",
		"short_effect",
		"effect",
		"illustration_key",
		"card_frame_key",
	]:
		if card.has(field_name):
			result[field_name] = card.get(field_name)
	if not result.has("definition_id") and result.has("card_definition_id"):
		result["definition_id"] = str(result.get("card_definition_id", ""))
	return result


func _v076_card_projection_by_instance(
	snapshot: Dictionary,
	instance_id: String
) -> Dictionary:
	if instance_id.is_empty():
		return {}
	for zone_name in ["hand", "discard", "commodity_inventory"]:
		for card_variant in snapshot.get(zone_name, []) as Array:
			if (
				card_variant is Dictionary
				and str((card_variant as Dictionary).get("instance_id", ""))
				== instance_id
			):
				return _v076_card_lifecycle_projection(
					card_variant as Dictionary
				)
	return {}


func _v076_card_zone_counts(snapshot: Dictionary) -> Dictionary:
	return {
		"hand_count": int(snapshot.get("hand_count", 0)),
		"draw_pile_count": int(snapshot.get("draw_pile_count", 0)),
		"discard_count": int(snapshot.get("discard_count", 0)),
		"commodity_inventory_count": int(snapshot.get(
			"commodity_inventory_count",
			0
		)),
	}


func _v076_normalized_card_zone(zone_name: String) -> String:
	var value := zone_name.to_lower()
	return {
		"personal_discard": "discard",
		"discard_pile": "discard",
		"player_deck": "draw_pile",
		"deck": "draw_pile",
	}.get(value, value) as String


func _auto_acquire_track_item(actor_id: String) -> Dictionary:
	var facts := _v075_track_acquisition_facts(actor_id)
	if facts.is_empty():
		return _v075_acquisition_noop(
			actor_id,
			"v075_track_acquisition_context_unavailable"
		)
	var baseline := _combat_ai_adapter.call(
		"choose_track_acquisition",
		facts,
		{"phase": _phase}
	) as Dictionary
	_v075_acquisition_hook_count += 1
	var baseline_reason := str(baseline.get("reason_code", ""))
	if not bool(baseline.get("accepted", false)):
		if baseline_reason == "no_legal_track_acquisition":
			return _v075_acquisition_noop(
				actor_id,
				"no_claimable_track_item"
			)
		_v075_acquisition_rejection_count += 1
		return _reject_action(
			"v075_track_acquisition_policy_rejected:%s" % baseline_reason
		)
	var baseline_action := (
		baseline.get("action", {}) as Dictionary
	).duplicate(true)
	if baseline_action.is_empty():
		return _v075_acquisition_noop(
			actor_id,
			"v075_track_acquisition_action_missing"
		)
	var audit := (
		baseline.get("acquisition_audit", {}) as Dictionary
	).duplicate(true)
	var opportunity := int(
		_v075_acquisition_opportunities.get(actor_id, 0)
	) + 1
	_v075_acquisition_opportunities[actor_id] = opportunity
	var warehouse_action := _v075_choose_warehouse_action(
		actor_id,
		facts
	)
	if (
		str(baseline_action.get("card_domain", "")) == "facility"
		and not warehouse_action.is_empty()
		and not _v075_player_has_warehouse(actor_id)
	):
		baseline_action = warehouse_action
	var facility_available := int(
		audit.get("facility_candidate_count", 0)
	) > 0
	var combat_available := int(
		audit.get("monster_candidate_count", 0)
	) > 0 or int(
		audit.get("military_candidate_count", 0)
	) > 0
	var selected := baseline_action
	var selection_reason := "facility_economy_dominant"
	if combat_available and _v075_combat_slot_open(
		actor_id,
		facility_available,
		facts
	):
		var combat_action := _v075_choose_combat_track_action(
			actor_id,
			facts
		)
		if not combat_action.is_empty():
			selected = combat_action
			selection_reason = "bounded_combat_opportunity"
		elif not facility_available:
			_v075_acquisition_deferred_count[actor_id] = int(
				_v075_acquisition_deferred_count.get(actor_id, 0)
			) + 1
			return _v075_acquisition_noop(
				actor_id,
				"v075_combat_candidate_probe_empty"
			)
	elif not facility_available and combat_available:
		_v075_acquisition_deferred_count[actor_id] = int(
			_v075_acquisition_deferred_count.get(actor_id, 0)
		) + 1
		return _v075_acquisition_noop(
			actor_id,
			"v075_combat_acquisition_rate_limited"
		)
	var source_instance_id := str(
		selected.get("source_instance_id", selected.get(
			"card_instance_id",
			""
		))
	)
	if source_instance_id.is_empty():
		_v075_acquisition_rejection_count += 1
		return _reject_action("v075_track_acquisition_source_missing")
	var before := _v075_track_supply_probe()
	if before.is_empty():
		_v075_acquisition_rejection_count += 1
		return _reject_action("v075_track_supply_probe_unavailable")
	var receipt := acquire_track_item(actor_id, source_instance_id)
	var after := _v075_track_supply_probe()
	if after.is_empty():
		_v075_acquisition_no_mutation_violation_count += 1
		return _fail("v075_track_supply_probe_lost_after_acquisition", {})
	var delta := _v075_track_supply_delta(before, after)
	if not _v075_track_delta_is_safe(delta):
		_v075_acquisition_no_mutation_violation_count += 1
		return _fail("v075_track_acquisition_supply_mutation", delta)
	receipt["v075_acquisition_policy_id"] = (
		V075_TRACK_ACQUISITION_POLICY_ID
	)
	receipt["v075_acquisition_opportunity"] = opportunity
	receipt["v075_acquisition_selection_reason"] = selection_reason
	receipt["v075_acquisition_domain"] = str(
		selected.get("card_domain", "")
	)
	receipt["v075_track_delta"] = delta.duplicate(true)
	receipt["track_refill_mode_id"] = V075_TRACK_REFILL_MODE_ID
	receipt["track_slow_sushi_motion"] = V075_TRACK_SLOW_SUSHI_MOTION
	receipt["immediate_refill_on_acquisition"] = (
		V075_TRACK_IMMEDIATE_REFILL_ON_ACQUISITION
	)
	if bool(receipt.get("accepted", false)):
		var domain := str(selected.get("card_domain", ""))
		_v075_acquisition_last_domain[actor_id] = domain
		if domain == "facility":
			_v075_acquisition_facility_count[actor_id] = int(
				_v075_acquisition_facility_count.get(actor_id, 0)
			) + 1
			_v075_acquisition_facility_since_combat[actor_id] = int(
				_v075_acquisition_facility_since_combat.get(actor_id, 0)
			) + 1
		elif domain == "monster":
			_v075_acquisition_monster_count[actor_id] = int(
				_v075_acquisition_monster_count.get(actor_id, 0)
			) + 1
			_v075_acquisition_facility_since_combat[actor_id] = 0
			_v075_acquisition_last_combat_opportunity[actor_id] = (
				opportunity
			)
		elif domain == "military":
			_v075_acquisition_military_count[actor_id] = int(
				_v075_acquisition_military_count.get(actor_id, 0)
			) + 1
			_v075_acquisition_facility_since_combat[actor_id] = 0
			_v075_acquisition_last_combat_opportunity[actor_id] = (
				opportunity
			)
	else:
		_v075_acquisition_rejection_count += 1
	return receipt


func _v075_track_acquisition_facts(actor_id: String) -> Dictionary:
	if (
		_track_core == null
		or _asset_state.is_empty()
		or not _player_ids.has(actor_id)
	):
		return {}
	var projection := _v075_track_projection(actor_id)
	var private_facts := (
		projection.get("viewer_private_facts", {}) as Dictionary
	)
	var own_items := private_facts.get("own_segment_items", []) as Array
	var asset_observation := ASSET_BATCH_CORE.asset_ai_observation(
		_asset_state,
		actor_id
	) as Dictionary
	var available := (
		asset_observation.get("own_available_assets", {}) as Dictionary
	)
	if own_items.is_empty() or not _v075_complete_asset_projection(available):
		return {}
	return {
		"viewer_player_id": actor_id,
		"own_segment_items": own_items.duplicate(true),
		"available_unreserved_assets": available.duplicate(true),
	}


func _v075_complete_asset_projection(available: Dictionary) -> bool:
	for color_id in COLORS:
		if not available.has(color_id):
			return false
		var value: Variant = available.get(color_id)
		if typeof(value) != TYPE_INT or int(value) < 0:
			return false
	return true


func _v075_combat_slot_open(
	actor_id: String,
	facility_available: bool,
	facts: Dictionary = {}
) -> bool:
	if (
		not facts.is_empty()
		and _v075_pending_monster_merge_candidate(actor_id, facts)
	):
		return true
	var opportunity := int(
		_v075_acquisition_opportunities.get(actor_id, 0)
	)
	var last_combat_opportunity := int(
		_v075_acquisition_last_combat_opportunity.get(actor_id, -1)
	)
	if (
		last_combat_opportunity >= 0
		and opportunity - last_combat_opportunity
			< V075_COMBAT_ACQUISITION_PERIOD
	):
		return false
	if not facility_available:
		return true
	var facility_count := int(
		_v075_acquisition_facility_count.get(actor_id, 0)
	)
	var combat_count := (
		int(_v075_acquisition_monster_count.get(actor_id, 0))
		+ int(_v075_acquisition_military_count.get(actor_id, 0))
	)
	if combat_count == 0:
		return facility_count >= (
			V075_INITIAL_FACILITY_ACQUISITIONS_BEFORE_COMBAT
		)
	return int(
		_v075_acquisition_facility_since_combat.get(actor_id, 0)
	) >= V075_FACILITY_ACQUISITIONS_BETWEEN_COMBAT


func _v075_pending_monster_merge_candidate(
	actor_id: String,
	facts: Dictionary
) -> bool:
	if not _v075_actor_prefers_monster_upgrade(actor_id):
		return false
	var active_families: Array[String] = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) == "active"
			and int(source.get("rank", 0)) == 1
		):
			var family_id := str(source.get("monster_family_id", ""))
			if not family_id.is_empty() and family_id not in active_families:
				active_families.append(family_id)
	if active_families.is_empty():
		return false
	var known_merge_families := _v075_known_monster_merge_families(
		actor_id,
		active_families
	)
	if known_merge_families.is_empty():
		return false
	for item_variant in facts.get("own_segment_items", []) as Array:
		var item := item_variant as Dictionary
		if (
			not bool(item.get("claimable", false))
			or str(item.get("card_kind", "")) != "normal_card"
		):
			continue
		var definition := CardDefinitionsV075.definition(str(item.get(
			"card_definition_id",
			""
		)))
		if (
			CardDefinitionsV075.card_domain(str(definition.get("card_type", "")))
			== "monster"
			and active_families.has(
				CardDefinitionsV075.monster_family_id_from_card_type(
					str(definition.get("card_type", ""))
				)
			)
			and known_merge_families.has(str(definition.get(
				"merge_family_id",
				""
			)))
		):
			return true
	return false


func _v075_choose_combat_track_action(
	actor_id: String,
	facts: Dictionary
) -> Dictionary:
	var options: Dictionary = {}
	var monster_merge_progress_action: Dictionary = {}
	for domain in ["monster", "military"]:
		var filtered := _v075_filter_track_facts_by_domain(
			facts,
			domain
		)
		if filtered.is_empty():
			continue
		var result := _combat_ai_adapter.call(
			"choose_track_acquisition",
			filtered,
			{"phase": _phase}
		) as Dictionary
		if not bool(result.get("accepted", false)):
			continue
		var action := result.get("action", {}) as Dictionary
		if action.is_empty():
			continue
		if domain == "monster" and _v075_actor_prefers_monster_upgrade(
			actor_id
		):
			var matching_family_action := _v075_choose_matching_monster_action(
				actor_id,
				filtered
			)
			if not matching_family_action.is_empty():
				action = matching_family_action
				if _v075_monster_action_advances_known_merge(actor_id, action):
					monster_merge_progress_action = action.duplicate(true)
		options[domain] = action.duplicate(true)
	if options.is_empty():
		return {}
	# A visible exact merge-family duplicate is the only natural path from the
	# L1-only supply track to a higher-rank monster card. It is owner-private,
	# deterministic information from the player's own hand/discard, so prefer
	# it before alternating between otherwise equivalent combat domains.
	if not monster_merge_progress_action.is_empty():
		return monster_merge_progress_action
	if (
		_v075_actor_prefers_monster_upgrade(actor_id)
		and _v075_has_active_monster(actor_id)
	):
		# Do not dilute an active rank-one family with unrelated replacement
		# cards. A same-family duplicate was handled above; otherwise use a
		# military opportunity or let the caller retain facility dominance.
		if options.has("military"):
			return (options.get("military", {}) as Dictionary).duplicate(true)
		return {}
	if options.size() == 1:
		return (options.values()[0] as Dictionary).duplicate(true)
	var monster_count := int(
		_v075_acquisition_monster_count.get(actor_id, 0)
	)
	var military_count := int(
		_v075_acquisition_military_count.get(actor_id, 0)
	)
	var last_domain := str(
		_v075_acquisition_last_domain.get(actor_id, "")
	)
	var preferred_domain := ""
	if monster_count < military_count:
		preferred_domain = "monster"
	elif military_count < monster_count:
		preferred_domain = "military"
	elif last_domain == "monster":
		preferred_domain = "military"
	elif last_domain == "military":
		preferred_domain = "monster"
	if not preferred_domain.is_empty() and options.has(preferred_domain):
		return (options.get(preferred_domain, {}) as Dictionary).duplicate(
			true
		)
	var best: Dictionary = {}
	for action_variant in options.values():
		var action := action_variant as Dictionary
		if best.is_empty() or _v075_action_precedes(action, best):
			best = action.duplicate(true)
	return best


func _v075_has_active_monster(actor_id: String) -> bool:
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
		):
			return true
	return false


func _v075_filter_track_facts_by_domain(
	facts: Dictionary,
	domain: String
) -> Dictionary:
	var filtered := facts.duplicate(true)
	var items: Array = []
	for item_variant in facts.get("own_segment_items", []) as Array:
		var item := item_variant as Dictionary
		var definition := CardDefinitionsV075.definition(
			str(item.get("card_definition_id", ""))
		)
		var item_domain := CardDefinitionsV075.card_domain(
			str(definition.get("card_type", ""))
		)
		if item_domain == domain:
			items.append(item.duplicate(true))
	if items.is_empty():
		return {}
	filtered["own_segment_items"] = items
	return filtered


func _v075_choose_matching_monster_action(
	actor_id: String,
	facts: Dictionary
) -> Dictionary:
	var active_families: Array[String] = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
		):
			var family_id := str(source.get("monster_family_id", ""))
			if not family_id.is_empty() and family_id not in active_families:
				active_families.append(family_id)
	active_families.sort()
	# While an active rank-one source exists, acquisition is an upgrade
	# commitment: only that source family may be selected. An unrelated family
	# would force a Replace transition before a merge and can strand the two
	# equal-rank cards in different DBG zones. Once no rank-one source remains,
	# normal deployment/replacement choice may consider the owner's other
	# families again.
	var active_rank_one_families: Array[String] = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
			and int(source.get("rank", 0)) == 1
		):
			var family_id := str(source.get("monster_family_id", ""))
			if not family_id.is_empty() and family_id not in active_rank_one_families:
				active_rank_one_families.append(family_id)
	active_rank_one_families.sort()
	var candidate_families := active_families.duplicate()
	if not active_rank_one_families.is_empty():
		candidate_families = active_rank_one_families.duplicate()
	else:
		var personal_families: Array[String] = []
		var dbg_facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
		for zone_name in ["hand", "discard"]:
			for card_variant in dbg_facts.get(zone_name, []) as Array:
				var card := card_variant as Dictionary
				var card_type := str(card.get("card_type", ""))
				if CardDefinitionsV075.card_domain(card_type) != "monster":
					continue
				var family_id := (
					CardDefinitionsV075.monster_family_id_from_card_type(card_type)
				)
				if (
					not family_id.is_empty()
					and family_id not in candidate_families
					and family_id not in personal_families
				):
					personal_families.append(family_id)
		personal_families.sort()
		candidate_families.append_array(personal_families)
	var known_merge_families := _v075_known_monster_merge_families(
		actor_id,
		candidate_families
	)
	for family_id in candidate_families:
		var exact_merge_items: Array = []
		var items: Array = []
		for item_variant in facts.get("own_segment_items", []) as Array:
			var item := item_variant as Dictionary
			if (
				not bool(item.get("claimable", false))
				or str(item.get("card_kind", "")) != "normal_card"
			):
				continue
			var definition := CardDefinitionsV075.definition(
				str(item.get("card_definition_id", ""))
			)
			var card_type := str(definition.get("card_type", ""))
			if (
				CardDefinitionsV075.card_domain(card_type) == "monster"
				and CardDefinitionsV075.monster_family_id_from_card_type(
					card_type
				) == family_id
			):
				items.append(item.duplicate(true))
				if known_merge_families.has(str(definition.get(
					"merge_family_id",
					""
				))):
					exact_merge_items.append(item.duplicate(true))
		if items.is_empty():
			continue
		var filtered := facts.duplicate(true)
		if not exact_merge_items.is_empty():
			filtered["own_segment_items"] = exact_merge_items
		else:
			filtered["own_segment_items"] = items
		var chosen := _combat_ai_adapter.call(
			"choose_track_acquisition",
			filtered,
			{"phase": _phase}
		) as Dictionary
		if bool(chosen.get("accepted", false)):
			return (chosen.get("action", {}) as Dictionary).duplicate(true)
	return {}


func _v075_known_monster_merge_families(
	actor_id: String,
	active_families: Array[String]
) -> Dictionary:
	var result := {}
	# The active rank-one source was created from a normal DBG card that remains
	# in the owner's deck lineage even while its hidden draw-pile position is not
	# projected. The public source proves family membership without exposing or
	# inspecting draw order.
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		var family_id := str(source.get("monster_family_id", ""))
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
			and int(source.get("rank", 0)) == 1
			and family_id in active_families
		):
			result["unit.monster.%s" % family_id] = true
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	for zone_name in ["hand", "discard"]:
		for card_variant in facts.get(zone_name, []) as Array:
			var card := card_variant as Dictionary
			var card_type := str(card.get("card_type", ""))
			if CardDefinitionsV075.card_domain(card_type) != "monster":
				continue
			var family_id := (
				CardDefinitionsV075.monster_family_id_from_card_type(card_type)
			)
			if family_id not in active_families:
				continue
			var merge_family_id := str(card.get("merge_family_id", ""))
			if not merge_family_id.is_empty():
				result[merge_family_id] = true
	return result


func _v075_monster_action_advances_known_merge(
	actor_id: String,
	action: Dictionary
) -> bool:
	var definition := CardDefinitionsV075.definition(
		str(action.get("card_definition_id", ""))
	)
	if CardDefinitionsV075.card_domain(str(definition.get(
		"card_type",
		""
	))) != "monster":
		return false
	var family_id := CardDefinitionsV075.monster_family_id_from_card_type(
		str(definition.get("card_type", ""))
	)
	return _v075_known_monster_merge_families(
		actor_id,
		[family_id]
	).has(str(definition.get("merge_family_id", "")))


func _v075_choose_warehouse_action(
	actor_id: String,
	facts: Dictionary
) -> Dictionary:
	var filtered := facts.duplicate(true)
	var items: Array = []
	for item_variant in facts.get("own_segment_items", []) as Array:
		var item := item_variant as Dictionary
		var definition := CardDefinitionsV075.definition(
			str(item.get("card_definition_id", ""))
		)
		if str(definition.get("card_type", "")) == "warehouse":
			items.append(item.duplicate(true))
	if items.is_empty():
		return {}
	filtered["own_segment_items"] = items
	var chosen := _combat_ai_adapter.call(
		"choose_track_acquisition",
		filtered,
		{"phase": _phase, "actor_id": actor_id}
	) as Dictionary
	if not bool(chosen.get("accepted", false)):
		return {}
	return (chosen.get("action", {}) as Dictionary).duplicate(true)


func _v075_player_has_warehouse(actor_id: String) -> bool:
	for facility_variant in _public_occupied_facilities():
		var facility := facility_variant as Dictionary
		if (
			_facility_owner_id(facility) == actor_id
			and str(facility.get("facility_type", "")) == "warehouse"
		):
			return true
	return false


func _v075_action_precedes(
	left: Dictionary,
	right: Dictionary
) -> bool:
	var left_slot := int(left.get("local_slot_index", 0))
	var right_slot := int(right.get("local_slot_index", 0))
	if left_slot != right_slot:
		return left_slot < right_slot
	var left_score := int(left.get("score", 0))
	var right_score := int(right.get("score", 0))
	if left_score != right_score:
		return left_score > right_score
	return str(left.get("stable_action_key", "")) < str(
		right.get("stable_action_key", "")
	)


func _v075_acquisition_noop(
	actor_id: String,
	reason_code: String
) -> Dictionary:
	return {
		"accepted": true,
		"reason_code": reason_code,
		"actor_id": actor_id,
		"v075_acquisition_policy_id": (
			V075_TRACK_ACQUISITION_POLICY_ID
		),
		"track_refill_mode_id": V075_TRACK_REFILL_MODE_ID,
		"track_slow_sushi_motion": V075_TRACK_SLOW_SUSHI_MOTION,
		"immediate_refill_on_acquisition": (
			V075_TRACK_IMMEDIATE_REFILL_ON_ACQUISITION
		),
		"replacement_count": 0,
		"supply_cursor_delta_on_acquisition": 0,
		"supply_instance_sequence_delta_on_acquisition": 0,
		"supply_rng_draw_delta_on_acquisition": 0,
	}


func _v075_track_supply_probe() -> Dictionary:
	if _track_core == null:
		return {}
	if not _track_core.has_method("debug_snapshot_v074"):
		return {}
	var debug := _track_core.call("debug_snapshot_v074") as Dictionary
	if (
		str(debug.get("schema", "")) != "V074SharedSushiTrackDebugV1"
		or str(debug.get("refill_mode_id", ""))
			!= V075_TRACK_REFILL_MODE_ID
	):
		return {}
	for field_name in [
		"track_revision",
		"item_count",
		"vacancy_count",
		"next_instance_sequence",
		"supply_cursor_total",
		"supply_rng_draw_total",
		"immediate_authoritative_refill_count",
	]:
		if (
			not debug.has(field_name)
			or typeof(debug.get(field_name)) != TYPE_INT
			or int(debug.get(field_name, -1)) < 0
		):
			return {}
	return {
		"track_revision": int(debug.get("track_revision", 0)),
		"item_count": int(debug.get("item_count", 0)),
		"vacancy_count": int(debug.get("vacancy_count", 0)),
		"next_instance_sequence": int(
			debug.get("next_instance_sequence", 0)
		),
		"supply_cursor_total": int(debug.get("supply_cursor_total", 0)),
		"supply_rng_draw_total": int(
			debug.get("supply_rng_draw_total", 0)
		),
		"immediate_authoritative_refill_count": int(
			debug.get("immediate_authoritative_refill_count", 0)
		),
	}


func _v075_track_supply_delta(
	before: Dictionary,
	after: Dictionary
) -> Dictionary:
	return {
		"track_revision_delta": int(after.get("track_revision", 0))
			- int(before.get("track_revision", 0)),
		"track_item_count_delta": int(after.get("item_count", 0))
			- int(before.get("item_count", 0)),
		"vacancy_delta": int(after.get("vacancy_count", 0))
			- int(before.get("vacancy_count", 0)),
		"supply_cursor_delta_on_acquisition": int(
			after.get("supply_cursor_total", 0)
		) - int(before.get("supply_cursor_total", 0)),
		"supply_instance_sequence_delta_on_acquisition": int(
			after.get("next_instance_sequence", 0)
		) - int(before.get("next_instance_sequence", 0)),
		"supply_rng_draw_delta_on_acquisition": int(
			after.get("supply_rng_draw_total", 0)
		) - int(before.get("supply_rng_draw_total", 0)),
		"immediate_authoritative_refill_delta": int(
			after.get("immediate_authoritative_refill_count", 0)
		) - int(before.get("immediate_authoritative_refill_count", 0)),
		"replacement_count": 0,
	}


func _v075_track_delta_is_safe(delta: Dictionary) -> bool:
	return (
		int(delta.get("track_item_count_delta", 0)) in [0, -1]
		and int(delta.get("vacancy_delta", 0)) in [0, 1]
		and int(delta.get("supply_cursor_delta_on_acquisition", 0)) == 0
		and int(delta.get(
			"supply_instance_sequence_delta_on_acquisition",
			0
		)) == 0
		and int(delta.get("supply_rng_draw_delta_on_acquisition", 0)) == 0
		and int(delta.get("immediate_authoritative_refill_delta", 0)) == 0
	)


func legal_card_actions(actor_id: String) -> Array:
	if _phase == "submission" and _v075_submission_legal_actions_cache.has(
		actor_id
	):
		return _append_queued_action_options(actor_id, (
			_v075_submission_legal_actions_cache.get(actor_id, []) as Array
		).duplicate(true))
	var result := super.legal_card_actions(actor_id)
	if (
		not _combat_initialized
		or not _player_ids.has(actor_id)
		or _phase != "submission"
	):
		return result
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	for card_variant in facts.get("hand", []) as Array:
		var card := card_variant as Dictionary
		var domain := CardDefinitionsV075.card_domain(
			str(card.get("card_type", ""))
		)
		var raw_combat_options: Array = []
		if domain == "monster":
			raw_combat_options = _monster_card_options(actor_id, card)
		elif domain == "military":
			raw_combat_options = _military_card_options(actor_id, card)
		for raw_variant in raw_combat_options:
			var raw_option := raw_variant as Dictionary
			var typed_candidate: Dictionary = {}
			if domain == "monster":
				typed_candidate = CombatCandidate.monster_candidate(raw_option, 0)
			elif domain == "military":
				typed_candidate = CombatCandidate.military_candidate(raw_option, 0)
			if not typed_candidate.is_empty():
				result.append(typed_candidate)
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return str(left.get("option_id", "")) < str(
			right.get("option_id", "")
		)
	)
	if _phase == "submission":
		_v075_submission_legal_actions_cache[actor_id] = result.duplicate(true)
	return result


func _auto_legal_actions(actor_id: String) -> Array:
	# The parent AI DTO is presentation-shaped and scans this projection again.
	# One authoritative V075 legal query is enough for both facility and combat
	# choices; keep the actor-local fields intact and never expose rival data.
	var all_options := legal_card_actions(actor_id)
	var result: Array = []
	var known: Dictionary = {}
	for option_variant in all_options:
		if not (option_variant is Dictionary):
			continue
		var option := option_variant as Dictionary
		var domain := str(option.get("action_domain", "facility"))
		if domain == "monster":
			var candidate: Dictionary = option.duplicate(true)
			if not bool(CombatCandidate.validation_report(candidate).get(
				"valid",
				false
			)):
				candidate = CombatCandidate.monster_candidate(option, 0)
			if candidate.is_empty():
				continue
			candidate["stable_action_key"] = str(
				candidate.get("candidate_fingerprint", "")
			)
			option = candidate
		elif domain == "military":
			var candidate: Dictionary = option.duplicate(true)
			if not bool(CombatCandidate.validation_report(candidate).get(
				"valid",
				false
			)):
				candidate = CombatCandidate.military_candidate(option, 0)
			if candidate.is_empty():
				continue
			candidate["stable_action_key"] = str(
				candidate.get("candidate_fingerprint", "")
			)
			option = candidate
		else:
			result.append(option.duplicate(true))
			continue
		var identity := _combat_option_identity(option)
		if not known.has(identity):
			result.append(option.duplicate(true))
			known[identity] = true
	return result


func _combat_option_identity(option: Dictionary) -> String:
	return "%s|%s|%s|%s" % [
		str(option.get("action_domain", "")),
		str(option.get("card_instance_id", "")),
		str(option.get("target_slot_id", "")),
		str(option.get("monster_card_mode", option.get("task_kind", ""))),
	]


func _card_in_hand(actor_id: String, card_instance_id: String) -> Dictionary:
	if _phase == "submission":
		var actor_cache := _v075_submission_card_cache.get(
			actor_id,
			{}
		) as Dictionary
		if actor_cache.has(card_instance_id):
			return (
				actor_cache.get(card_instance_id, {}) as Dictionary
			).duplicate(true)
	var result := super._card_in_hand(actor_id, card_instance_id)
	if _phase == "submission":
		var actor_cache := _v075_submission_card_cache.get(
			actor_id,
			{}
		) as Dictionary
		actor_cache[card_instance_id] = result.duplicate(true)
		_v075_submission_card_cache[actor_id] = actor_cache
	return result


func queue_card_action(
	actor_id: String,
	card_instance_id: String,
	target_slot_id: String,
	target_binding: Dictionary = {}
) -> Dictionary:
	var card := _card_in_hand(actor_id, card_instance_id)
	var domain := CardDefinitionsV075.card_domain(
		str(card.get("card_type", ""))
	)
	if domain not in ["monster", "military"]:
		var facility_receipt := super.queue_card_action(
			actor_id,
			card_instance_id,
			target_slot_id,
			target_binding
		)
		if bool(facility_receipt.get("accepted", false)):
			_clear_v075_submission_caches()
		return facility_receipt
	if _phase != "submission":
		return _reject_action("submission_window_not_open")
	if not _player_ids.has(actor_id) or bool(
		_locked_by_player.get(actor_id, false)
	):
		return _reject_action("actor_not_available")
	var queue := _queued_by_player.get(actor_id, []) as Array
	if queue.size() >= MAX_ACTIONS_PER_PLAYER:
		return _reject_action("local_queue_full")
	for row_variant in queue:
		if str((row_variant as Dictionary).get(
			"card_instance_id",
			""
		)) == card_instance_id:
			return _reject_action("card_already_queued")
	var selected := _combat_option_by_identity(
		actor_id,
		card_instance_id,
		target_slot_id,
		target_binding
	)
	if selected.is_empty():
		return _reject_action("combat_target_binding_invalid_or_stale")
	var card_action_validation := _validate_card_action_binding(
		actor_id,
		selected.get("card_action_binding", {}) as Dictionary
	)
	if not bool(card_action_validation.get("accepted", false)):
		return _reject_action(str(card_action_validation.get(
			"reason_code",
			"combat_card_action_binding_invalid_or_stale"
		)))
	var card_action_binding := (
		card_action_validation.get("binding", {}) as Dictionary
	).duplicate(true)
	if (
		str(card_action_binding.get("card_instance_id", ""))
			!= card_instance_id
		or str(card_action_binding.get("card_definition_id", ""))
			!= str(card.get("definition_id", ""))
	):
		return _reject_action("combat_card_action_binding_identity_mismatch")
	var action_id := _next_submission_action_id(actor_id)
	var reservation_binding := {
		"actor_id": actor_id,
		"action_id": action_id,
		"card_instance_id": card_instance_id,
		"card_definition_id": str(card.get("definition_id", "")),
	}
	var reservation := _reserve_card_submission(actor_id, reservation_binding)
	if not bool(reservation.get("accepted", false)):
		return _reject_action(str(reservation.get(
			"reason_code",
			"combat_card_submission_reservation_failed"
		)))
	card_action_binding = _authoritative_card_action_binding(
		actor_id,
		card_instance_id
	)
	if (
		card_action_binding.is_empty()
		or str(card_action_binding.get("authoritative_zone", ""))
			!= "committed_escrow"
	):
		_release_card_submission(actor_id, reservation_binding)
		return _reject_action("combat_card_escrow_binding_unavailable")
	var binding := {
		"actor_id": actor_id,
		"action_id": action_id,
		"card_instance_id": card_instance_id,
		"card_definition_id": str(card.get("definition_id", "")),
		"target_slot_id": target_slot_id,
		"target_region_id": str(selected.get("target_region_id", "")),
		"target_source_instance_id": str(
			selected.get("target_source_instance_id", "")
		),
		"target_monster_source_instance_id": str(
			selected.get("target_monster_source_instance_id", "")
		),
		"monster_card_mode": str(selected.get("monster_card_mode", "")),
		"task_kind": str(selected.get("task_kind", "")),
		"action_domain": domain,
		"target_bound": true,
		"card_action_binding": card_action_binding,
		"authority_zone": "committed_escrow",
		"card_reservation_request_id": str(
			reservation.get("request_id", "")
		),
	}
	for lineage_field in [
		"option_id",
		"candidate_id",
		"variant_type",
		"candidate_fingerprint",
		"target_binding",
		"prebound_monster_action",
		"military_target_envelope",
		"expected_world_revision",
		"expected_region_revision",
		"expected_hp_revision",
		"target_source_generation",
		"card_generation",
	]:
		if not selected.has(lineage_field):
			continue
		var lineage_value: Variant = selected.get(lineage_field)
		if lineage_value is Dictionary:
			binding[lineage_field] = (
				lineage_value as Dictionary
			).duplicate(true)
		elif lineage_value is Array:
			binding[lineage_field] = (
				lineage_value as Array
			).duplicate(true)
		else:
			binding[lineage_field] = lineage_value
	queue.append(binding)
	_queued_by_player[actor_id] = queue
	_clear_v075_submission_caches()
	var receipt := {
		"accepted": true,
		"reason_code": "v075_combat_card_action_prebound",
		"actor_id": actor_id,
		"action_domain": domain,
		"binding": binding.duplicate(true),
		"queue_size": queue.size(),
	}
	action_queued.emit(receipt)
	_emit_local_state()
	return receipt


func queue_monster_card_action(
	actor_id: String,
	card_instance_id: String,
	monster_card_mode: String,
	target_region_id: String = "",
	target_source_instance_id: String = "",
	prebound_candidate: Dictionary = {}
) -> Dictionary:
	if (
		prebound_candidate.is_empty()
		or not bool(CombatCandidate.validation_report(
			prebound_candidate
		).get("valid", false))
		or str(prebound_candidate.get("action_domain", "")) != "monster"
		or str(prebound_candidate.get("card_instance_id", "")) != card_instance_id
		or str(prebound_candidate.get("monster_card_mode", "")) != monster_card_mode
		or str(prebound_candidate.get("target_region_id", "")) != target_region_id
		or str(prebound_candidate.get("target_source_instance_id", ""))
			!= target_source_instance_id
		or str(prebound_candidate.get("candidate_fingerprint", "")).is_empty()
	):
		return _reject_action("monster_prebound_candidate_missing_or_mismatched")
	return queue_card_action(
		actor_id,
		card_instance_id,
		str(prebound_candidate.get("target_slot_id", "")),
		prebound_candidate
	)


func reorder_queued_action(
	actor_id: String,
	from_index: int,
	to_index: int
) -> Dictionary:
	var receipt := super.reorder_queued_action(
		actor_id,
		from_index,
		to_index
	)
	if bool(receipt.get("accepted", false)):
		_clear_v075_submission_caches()
	return receipt


func remove_queued_action(actor_id: String, action_id: String) -> Dictionary:
	var receipt := super.remove_queued_action(actor_id, action_id)
	if bool(receipt.get("accepted", false)):
		_clear_v075_submission_caches()
	return receipt


func queue_military_card_action(
	actor_id: String,
	card_instance_id: String,
	task_kind: String,
	target_region_id: String = "",
	target_monster_source_instance_id: String = "",
	prebound_candidate: Dictionary = {}
) -> Dictionary:
	if (
		card_instance_id.is_empty()
		or prebound_candidate.is_empty()
		or not bool(CombatCandidate.validation_report(
			prebound_candidate
		).get("valid", false))
		or not CapabilityCatalog.is_military_mission_kind(task_kind)
		or str(prebound_candidate.get("action_domain", "")) != "military"
		or str(prebound_candidate.get("card_instance_id", "")) != card_instance_id
		or str(prebound_candidate.get("task_kind", "")) != task_kind
		or str(prebound_candidate.get("target_region_id", "")) != target_region_id
		or str(prebound_candidate.get(
			"target_monster_source_instance_id",
			""
		)) != target_monster_source_instance_id
		or str(prebound_candidate.get("candidate_fingerprint", "")).is_empty()
		or prebound_candidate.get("target_binding")
			!= prebound_candidate.get("military_target_envelope")
	):
		return _reject_action("military_prebound_candidate_missing_or_mismatched")
	return queue_card_action(
		actor_id,
		card_instance_id,
		str(prebound_candidate.get("target_slot_id", "")),
		prebound_candidate
	)


func queue_selected_military_mission(
	actor_id: String,
	task_kind: String,
	parameters: Dictionary = {}
) -> Dictionary:
	var card_instance_id := str(parameters.get("card_instance_id", ""))
	if card_instance_id.is_empty():
		return _reject_action("military_card_option_identity_missing")
	if str(parameters.get("option_id", "")).is_empty():
		return _reject_action("military_option_id_missing")
	if str(parameters.get("target_slot_id", "")).is_empty():
		return _reject_action("military_target_slot_missing")
	if str(parameters.get("owner_player_id", "")) != actor_id:
		return _reject_action("military_option_owner_identity_mismatch")
	var card_action_binding := parameters.get(
		"card_action_binding",
		{}
	) as Dictionary
	if (
		card_action_binding.is_empty()
		or str(parameters.get("candidate_fingerprint", "")).is_empty()
		or not bool(CombatCandidate.validation_report(parameters).get(
			"valid",
			false
		))
		or parameters.get("target_binding")
			!= parameters.get("military_target_envelope")
	):
		return _reject_action("military_card_action_binding_missing")
	var target_region_id := str(parameters.get("target_region_id", ""))
	var target_monster_id := str(parameters.get(
		"target_monster_source_instance_id",
		""
	))
	if (
		(task_kind == "assault_region" and (
			target_region_id.is_empty()
			or not target_monster_id.is_empty()
			or parameters.has("target_source_generation")
		))
		or (task_kind == "assault_monster" and (
			target_monster_id.is_empty()
			or not target_region_id.is_empty()
			or not _positive_int_field(
				parameters,
				"target_source_generation"
			)
		))
		or not CapabilityCatalog.is_military_mission_kind(task_kind)
	):
		return _reject_action("military_target_identity_missing_or_mixed")
	return queue_card_action(
		actor_id,
		card_instance_id,
		str(parameters.get("target_slot_id", "")),
		parameters
	)


## V0.7.6 production composition bridge.  The V075 runtime remains the
## authority for hand membership, card identity, assets and combat state; the
## V076 input Owner only receives this sealed consumer envelope.
func authorize_v076_production_military_bundle(
	actor_id: String,
	parameters: Dictionary
) -> Dictionary:
	if not _combat_initialized or _phase != "submission":
		return _reject_action("v076_production_military_submission_window_closed")
	if not _player_ids.has(actor_id):
		return _reject_action("v076_production_military_actor_invalid")
	var closed_parameters := _v076_closed_military_parameters(parameters)
	if closed_parameters.is_empty():
		return _reject_action("v076_production_military_parameters_not_closed")
	var option := _v076_current_military_option(actor_id, closed_parameters)
	if option.is_empty():
		return _reject_action("v076_production_military_option_stale")
	var card_instance_id := str(option.get("card_instance_id", ""))
	var card := _card_in_hand(actor_id, card_instance_id)
	if card.is_empty():
		return _reject_action("v076_production_military_card_not_in_hand")
	var binding := _validate_card_action_binding(
		actor_id,
		option.get("card_action_binding", {}) as Dictionary
	)
	if not bool(binding.get("accepted", false)):
		return _reject_action(str(binding.get(
			"reason_code",
			"v076_production_military_card_binding_invalid"
		)))
	var actor_index := _player_ids.find(actor_id)
	var envelope := (option.get("military_target_envelope", {}) as Dictionary).duplicate(true)
	if envelope.is_empty():
		return _reject_action("v076_production_military_target_envelope_missing")
	var instance_state := {
		"source_kind": "own_hand",
		"visibility_scope_id": "actor_private",
		"viewer_ref": {
			"actor_ref_id": actor_id,
			"actor_index": actor_index,
		},
		"instance_id": card_instance_id,
		# The Crosswalk consumes the canonical V06 semantic military identity;
		# the existing V075 card definition remains separately bound in the
		# request as catalog_card_id for exact gameplay-definition lookup.
		"card_id": _v076_military_source_card_id(card),
		"queued": false,
		"locked": false,
		"cooldown_remaining_microseconds": 0,
		"card_action_binding": (binding.get("binding", {}) as Dictionary).duplicate(true),
	}
	var authorized_envelope := {
		"envelope": envelope.duplicate(true),
		"envelope_fingerprint": V076StateCodec.fingerprint(envelope),
		"target_region_id": str(option.get("target_region_id", "")),
		"target_monster_source_instance_id": str(option.get(
			"target_monster_source_instance_id", ""
		)),
	}
	var bundle := {
		"schema_version": 1,
		"contract_id": "V076AuthorizedProductionMilitaryBundleV1",
		"actor_id": actor_id,
		"instance_decision_state": instance_state,
		"authorized_envelope_ref": authorized_envelope,
		"parameters": closed_parameters,
		"option": option.duplicate(true),
		"authorization_fingerprint": "",
	}
	bundle["authorization_fingerprint"] = V076StateCodec.fingerprint(
		_v076_without_field(bundle, "authorization_fingerprint")
	)
	if str(bundle.get("authorization_fingerprint", "")).is_empty():
		return _reject_action("v076_production_military_bundle_not_closed")
	return {
		"accepted": true,
		"reason_code": "v076_production_military_bundle_authorized",
		"bundle": bundle,
	}


func validate_v076_production_military_bundle(bundle: Dictionary) -> Dictionary:
	if bundle.is_empty() or str(bundle.get("contract_id", "")) \
		!= "V076AuthorizedProductionMilitaryBundleV1":
		return _reject_action("v076_production_military_bundle_contract_invalid")
	var expected := V076StateCodec.fingerprint(
		_v076_without_field(bundle, "authorization_fingerprint")
	)
	if expected != str(bundle.get("authorization_fingerprint", "")):
		return _reject_action("v076_production_military_bundle_fingerprint_invalid")
	var actor_id := str(bundle.get("actor_id", ""))
	var parameters := bundle.get("parameters", {}) as Dictionary
	var fresh := authorize_v076_production_military_bundle(actor_id, parameters)
	if not bool(fresh.get("accepted", false)):
		return _reject_action(str(fresh.get(
			"reason_code", "v076_production_military_bundle_stale"
		)))
	var fresh_bundle := fresh.get("bundle", {}) as Dictionary
	if fresh_bundle != bundle:
		return _reject_action("v076_production_military_bundle_stale")
	return {
		"accepted": true,
		"reason_code": "v076_production_military_bundle_current",
		"bundle_fingerprint": str(bundle.get("authorization_fingerprint", "")),
		"instance_decision_state": (
			bundle.get("instance_decision_state", {}) as Dictionary
		).duplicate(true),
		"authorized_envelope_ref": (
			bundle.get("authorized_envelope_ref", {}) as Dictionary
		).duplicate(true),
	}


func build_v076_production_military_request(
	actor_id: String,
	submission_id: String,
	parameters: Dictionary,
	bundle: Dictionary
) -> Dictionary:
	var validation := validate_v076_production_military_bundle(bundle)
	if not bool(validation.get("accepted", false)):
		return {"accepted": false, "reason": str(validation.get("reason_code", "bundle_invalid"))}
	var option := bundle.get("option", {}) as Dictionary
	var card := _card_in_hand(actor_id, str(option.get("card_instance_id", "")))
	if card.is_empty():
		return {"accepted": false, "reason": "v076_production_military_card_missing"}
	var task_kind := str(option.get("task_kind", ""))
	var mission_kind := "ASSAULT_REGION" if task_kind == "assault_region" else (
		"ASSAULT_MONSTER" if task_kind == "assault_monster" else ""
	)
	if mission_kind.is_empty():
		return {"accepted": false, "reason": "v076_production_military_mission_invalid"}
	var target_region_id := str(option.get("target_region_id", ""))
	var target_monster_id := str(option.get(
		"target_monster_source_instance_id", ""
	))
	var physical_target_region_id := target_region_id
	if physical_target_region_id.is_empty():
		physical_target_region_id = _v076_production_region_for_monster(
			target_monster_id
		)
	var target_face_id := _v076_production_face_for_target(
		physical_target_region_id
	)
	var source_face_id := _v076_production_source_face_for_actor(actor_id)
	if source_face_id < 0 or target_face_id < 0:
		return {
			"accepted": false,
			"reason": "v076_production_military_physical_face_binding_missing",
		}
	var cost := _zero_colors()
	var color := str(card.get("primary_color", ""))
	var amount := int(card.get("primary_asset_cost", 0))
	if color not in COLORS or amount <= 0:
		return {"accepted": false, "reason": "v076_production_military_asset_cost_invalid"}
	cost[color] = amount
	var reservation_id := "reservation.private.direct.action.%s" % submission_id
	var reservation_request := {
		"schema_version": 1,
		"contract_id": "V076PrivateDirectActionAssetReservationRequestV1",
		"reservation_id": reservation_id,
		"request_id": "request.%s" % submission_id,
		"owner_player_id": actor_id,
		"source_instance_id": str(option.get("card_instance_id", "")),
		"source_generation": maxi(1, int(option.get("card_generation", 1))),
		"asset_snapshot_revision": int(_asset_state.get("revision", 0)),
		"asset_cost_by_color": cost,
		"purpose": "private_direct_action",
		"request_fingerprint": str(bundle.get(
			"authorization_fingerprint", ""
		)),
		"reservation_request_fingerprint": "",
	}
	reservation_request["reservation_request_fingerprint"] = V076StateCodec.fingerprint(
		_v076_without_field(
			reservation_request,
			"reservation_request_fingerprint"
		)
	)
	var request := {
		"schema_version": 1,
		"submission_id": submission_id,
		"actor_id": actor_id,
		"mission_kind": mission_kind,
		"military_unit_uid": v076_military_unit_uid_for_card(
			str(option.get("card_instance_id", ""))
		),
		"catalog_card_id": str(option.get("card_definition_id", "")),
		"card_instance_id": str(option.get("card_instance_id", "")),
		"action_slot_id": str(option.get("target_slot_id", "")),
		"asset_reservation_plan": reservation_request,
		"source_face_id": source_face_id,
		"target_face_id": target_face_id,
		"target_region_id": target_region_id,
		"target_monster_source_instance_id": target_monster_id,
		"target_region_revision": int(option.get(
			"expected_region_revision", _facility_authority_revision()
		)),
		"public_targets": _v076_production_public_targets(),
		"source_effect_id": "effect.%s" % submission_id,
		"producer_sequence": int(parameters.get("producer_sequence", 0)),
	}
	return {"accepted": true, "reason": "", "request": request}


func v076_production_face_binding(value: String) -> int:
	return _v076_production_face_for_target(value)


func v076_production_public_targets() -> Array:
	return _v076_production_public_targets()


func _v076_current_military_option(
	actor_id: String,
	parameters: Dictionary
) -> Dictionary:
	var card_instance_id := str(parameters.get("card_instance_id", ""))
	var target_slot_id := str(parameters.get("target_slot_id", ""))
	if card_instance_id.is_empty() or target_slot_id.is_empty():
		return {}
	var option := _combat_option_by_identity(
		actor_id,
		card_instance_id,
		target_slot_id,
		parameters
	)
	if not option.is_empty():
		return option
	# Another seat may advance the Combat Owner's global revision during the
	# simultaneous submission window. Revalidate the published fingerprint
	# against the otherwise-current canonical candidate so unrelated combat
	# activity cannot strand a still-authorized private military target.
	for option_variant in legal_card_actions(actor_id):
		if not (option_variant is Dictionary):
			continue
		var current := option_variant as Dictionary
		if (
			str(current.get("action_domain", "")) != "military"
			or str(current.get("card_instance_id", "")) != card_instance_id
			or str(current.get("target_slot_id", "")) != target_slot_id
		):
			continue
		if not bool(CombatCandidate.validation_report(current).get(
			"valid",
			false
		)):
			current = CombatCandidate.military_candidate(current, 0)
		if _v076_military_published_candidate_is_current(
			actor_id,
			parameters,
			current
		):
			return current.duplicate(true)
	return {}


func _v076_military_published_candidate_is_current(
	actor_id: String,
	published: Dictionary,
	current: Dictionary
) -> bool:
	if (
		current.is_empty()
		or not bool(CombatCandidate.validation_report(current).get(
			"valid",
			false
		))
		or str(published.get("owner_player_id", "")) != actor_id
		or str(current.get("owner_player_id", "")) != actor_id
		or published.get("target_binding")
			!= published.get("military_target_envelope")
		or current.get("target_binding")
			!= current.get("military_target_envelope")
	):
		return false
	for field_name in [
		"option_id",
		"owner_player_id",
		"card_instance_id",
		"card_action_binding",
		"target_slot_id",
		"task_kind",
		"target_region_id",
		"target_monster_source_instance_id",
		"military_target_envelope",
		"target_binding",
	]:
		if published.get(field_name) != current.get(field_name):
			return false
	var published_world_revision := int(published.get(
		"expected_world_revision",
		0
	))
	var current_world_revision := int(current.get(
		"expected_world_revision",
		0
	))
	if (
		published_world_revision <= 0
		or current_world_revision < published_world_revision
	):
		return false
	var published_fingerprint := str(published.get(
		"candidate_fingerprint",
		""
	))
	if published_fingerprint == str(current.get("candidate_fingerprint", "")):
		return true
	var historical_source := current.duplicate(true)
	historical_source["expected_world_revision"] = published_world_revision
	var historical := CombatCandidate.military_candidate(
		historical_source,
		int(current.get("score", 0))
	)
	return (
		not historical.is_empty()
		and published_fingerprint == str(historical.get(
			"candidate_fingerprint",
			""
		))
	)


func _v076_closed_military_parameters(parameters: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for field_name in [
		"option_id",
		"candidate_fingerprint",
		"owner_player_id",
		"card_instance_id",
		"card_action_binding",
		"target_slot_id",
		"task_kind",
		"target_region_id",
		"target_monster_source_instance_id",
		"military_target_envelope",
		"target_binding",
		"target_source_generation",
		"expected_world_revision",
		"producer_sequence",
	]:
		if parameters.has(field_name):
			result[field_name] = parameters.get(field_name)
	var validation := V076StateCodec.validate(result)
	return result if bool(validation.get("valid", false)) else {}


func _v076_production_public_targets() -> Array:
	var result: Array = []
	for row_variant in _public_occupied_facilities():
		var row := (row_variant as Dictionary).duplicate(true)
		row["facility_generation"] = int(row.get(
			"facility_generation", row.get("generation", 1)
		))
		row["owner_player_id"] = str(row.get(
			"owner_player_id", row.get("owner_id", "")
		))
		row["status"] = str(row.get("status", "active"))
		result.append(row)
	for row_variant in _v075_public_monsters():
		var row := (row_variant as Dictionary).duplicate(true)
		row["runtime_monster_uid"] = _v076_monster_uid_for_source(
			str(row.get("source_instance_id", ""))
		)
		row["source_revision"] = int(row.get("source_revision", 0))
		result.append(row)
	return result


func _v076_production_face_for_target(value: String) -> int:
	if is_instance_valid(_v076_monster_production_adapter):
		return int(_v076_monster_production_adapter.call(
			"production_face_for_region",
			value
		))
	var region_ids := _runtime_region_ids()
	var region_index := region_ids.find(value)
	if region_index < 0:
		return -1
	# Consumer-only binding into the V076 320-face topology. Multiplication by
	# 53 is a full permutation modulo 320, so every production region receives
	# one distinct canonical physical anchor without owning topology or paths.
	return posmod(region_index * 53 + 17, 320)


func _v076_production_source_face_for_actor(actor_id: String) -> int:
	var source_region_id := _v076_production_source_region_for_actor(actor_id)
	return _v076_production_face_for_target(source_region_id)


func _v076_production_source_region_for_actor(actor_id: String) -> String:
	var owned_region_ids: Array[String] = []
	for row_variant in _public_occupied_facilities():
		var row := row_variant as Dictionary
		if str(row.get("owner_player_id", row.get("owner_id", ""))) \
				== actor_id:
			owned_region_ids.append(str(row.get("region_id", "")))
	owned_region_ids.sort()
	if not owned_region_ids.is_empty():
		return owned_region_ids[0]
	var region_ids := _runtime_region_ids()
	var actor_index := _player_ids.find(actor_id)
	if actor_index < 0 or region_ids.is_empty():
		return ""
	# Before the actor owns a facility, its stable seat-index deployment anchor
	# supplies a physical origin. It is a location binding only, never a second
	# military-unit or map-topology state.
	return str(region_ids[actor_index % region_ids.size()])


func _v076_production_region_for_monster(source_id: String) -> String:
	for row_variant in _v075_public_monsters():
		var row := row_variant as Dictionary
		if str(row.get("source_instance_id", "")) == source_id:
			return str(row.get("region_id", ""))
	return ""


func v076_monster_production_consumer_context(source_id: String) -> Dictionary:
	if not _combat_initialized or not is_instance_valid(_combat_owner):
		return {
			"accepted": false,
			"reason_code": "v076_monster_production_combat_not_ready",
		}
	for source_variant in _combat_owner.call("_source_snapshots") as Array:
		var source := source_variant as Dictionary
		if str(source.get("source_instance_id", "")) == source_id:
			return {
				"accepted": true,
				"reason_code": "v076_monster_production_context_ready",
				"source": source.duplicate(true),
				"facilities": _public_occupied_facilities(),
			}
	return {
		"accepted": false,
		"reason_code": "v076_monster_production_source_missing",
	}


func v076_monster_production_receipt_status(movement_id: String) -> Dictionary:
	return {
		"consumed": _v076_monster_production_receipt_fingerprint_by_id.has(
			movement_id
		),
		"result_fingerprint": str(
			_v076_monster_production_receipt_fingerprint_by_id.get(
				movement_id,
				""
			)
		),
	}


func consume_v076_monster_production_result(result: Dictionary) -> Dictionary:
	if (
		str(result.get("contract_id", ""))
			!= "V076MonsterProductionConsumerResultV1"
		or str(result.get("movement_id", "")).is_empty()
		or str(result.get("source_instance_id", "")).is_empty()
		or typeof(result.get("source_generation")) != TYPE_INT
		or int(result.get("source_generation", 0)) <= 0
		or not (result.get("movement_payload") is Dictionary)
		or not (result.get("trample_payloads") is Array)
		or not (result.get("facility_damage_intents") is Array)
		or str(result.get("result_fingerprint", "")).is_empty()
	):
		return _reject_action("v076_monster_production_result_shape_invalid")
	var expected_fingerprint := V076StateCodec.fingerprint(
		_v076_without_field(result, "result_fingerprint")
	)
	if expected_fingerprint != str(result.get("result_fingerprint", "")):
		return _reject_action("v076_monster_production_result_fingerprint_invalid")
	var movement_id := str(result.get("movement_id", ""))
	if _v076_monster_production_receipt_fingerprint_by_id.has(movement_id):
		if str(_v076_monster_production_receipt_fingerprint_by_id[movement_id]) \
				!= expected_fingerprint:
			_v076_monster_production_collision_count += 1
			return _reject_action("v076_monster_production_result_collision")
		_v076_monster_production_duplicate_count += 1
		return {
			"accepted": true,
			"reason_code": "v076_monster_production_result_exact_once_replay",
			"duplicate": true,
			"movement_id": movement_id,
		}
	var movement_payload := result.get("movement_payload", {}) as Dictionary
	if (
		str(movement_payload.get("movement_id", "")) != movement_id
		or str(movement_payload.get("source_instance_id", ""))
			!= str(result.get("source_instance_id", ""))
		or int(movement_payload.get("source_generation", 0))
			!= int(result.get("source_generation", 0))
	):
		return _reject_action("v076_monster_production_result_cross_binding_invalid")
	var context := v076_monster_production_consumer_context(
		str(result.get("source_instance_id", ""))
	)
	if not bool(context.get("accepted", false)):
		return context
	var source := context.get("source", {}) as Dictionary
	if int(source.get("source_generation", 0)) != int(result.get(
		"source_generation", -1
	)):
		return _reject_action("v076_monster_production_source_generation_stale")
	var combat_checkpoint := _combat_owner.call(
		"capture_checkpoint",
		"checkpoint.v076.monster.%s" % movement_id
	) as Dictionary
	if combat_checkpoint.is_empty():
		return _reject_action("v076_monster_production_checkpoint_unavailable")
	var runtime_checkpoint := _capture_combat_transaction_state()
	var facility_before := _facility_state.duplicate(true)
	var operation := MonsterSourceCore.build_movement_transition_operation(
		"operation.%s" % movement_id,
		str(result.get("source_instance_id", "")),
		int(result.get("source_generation", 0)),
		str(movement_payload.get("destination_region_id", ""))
	)
	if operation.is_empty():
		return _reject_action("v076_monster_production_transition_invalid")
	var moved := _combat_owner.call(
		"_commit_monster_transition_operation",
		operation,
		"monster_transition"
	) as Dictionary
	if not bool(moved.get("accepted", false)):
		return _rollback_v076_monster_production_failure(
			moved, combat_checkpoint, runtime_checkpoint, facility_before
		)
	var synchronized := _combat_owner.call("_synchronize_skill_sources") as Dictionary
	if not bool(synchronized.get("accepted", false)):
		return _rollback_v076_monster_production_failure(
			synchronized, combat_checkpoint, runtime_checkpoint, facility_before
		)
	var applied := _apply_facility_damage_intents(
		facility_before,
		result.get("facility_damage_intents", []) as Array
	)
	if not bool(applied.get("accepted", false)):
		return _rollback_v076_monster_production_failure(
			applied, combat_checkpoint, runtime_checkpoint, facility_before
		)
	_facility_state = (
		applied.get("public_batch_state", facility_before) as Dictionary
	).duplicate(true)
	_sync_facility_slots()
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	_v076_monster_production_receipt_fingerprint_by_id[movement_id] = (
		expected_fingerprint
	)
	_v076_monster_production_commit_count += 1
	_combat_owner.call(
		"_record_receipt",
		"monster_moved",
		moved.get("receipt", {}) as Dictionary,
		str(operation.get("operation_id", ""))
	)
	var authority_sequence := int(result.get("kernel_authority_sequence", -1))
	_publish_combat_event(
		"monster_moved",
		movement_payload,
		movement_id,
		movement_id,
		str(movement_payload.get("movement_receipt_fingerprint", "")),
		authority_sequence
	)
	for trample_variant in result.get("trample_payloads", []) as Array:
		var trample := trample_variant as Dictionary
		var trample_id := str(trample.get("trample_region_receipt_id", ""))
		_publish_combat_event(
			"monster_trample_resolved",
			trample,
			trample_id,
			trample_id,
			PresentationReceiptIdentity.source_fingerprint(trample_id, trample),
			authority_sequence
		)
	_emit_facility_damage_events(
		applied.get("newly_committed_receipts", []) as Array
	)
	return {
		"accepted": true,
		"reason_code": "v076_monster_production_result_consumed",
		"duplicate": false,
		"movement_id": movement_id,
		"movement_presentation_count": 1,
		"trample_presentation_count": (
			result.get("trample_payloads", []) as Array
		).size(),
		"facility_damage_receipt_count": (
			applied.get("newly_committed_receipts", []) as Array
		).size(),
	}


func _rollback_v076_monster_production_failure(
	failure: Dictionary,
	combat_checkpoint: Dictionary,
	runtime_checkpoint: Dictionary,
	facility_before: Dictionary
) -> Dictionary:
	var rollback := _rollback_combat_authority_transaction(
		combat_checkpoint,
		runtime_checkpoint
	)
	_facility_state = facility_before.duplicate(true)
	_sync_facility_slots()
	return {
		"accepted": false,
		"reason_code": str(failure.get(
			"reason_code",
			"v076_monster_production_consumer_failed"
		)),
		"rollback_accepted": bool(rollback.get("accepted", false)),
	}


func v076_military_unit_uid_for_card(card_instance_id: String) -> int:
	return absi(card_instance_id.hash()) + 1


func _v076_military_source_card_id(card: Dictionary) -> String:
	var card_type := str(card.get("card_type", ""))
	var rank := int(card.get("level", 0))
	if CardDefinitionsV075.card_domain(card_type) != "military" \
			or rank < 1 or rank > 4:
		return ""
	return "unit.military.%s.rank_%d" % [
		CardDefinitionsV075.military_definition_id_from_card_type(card_type),
		rank,
	]


func _v076_monster_uid_for_source(source_id: String) -> int:
	return absi(source_id.hash()) + 1


func _v076_asset_quantities_for_actor(
	state: Dictionary,
	actor_id: String
) -> Dictionary:
	var players := state.get("players", {}) as Dictionary
	var player := players.get(actor_id, {}) as Dictionary
	var assets := player.get("assets", {}) as Dictionary
	var result := {}
	for color_id in COLORS:
		result[color_id] = int(assets.get(color_id, 0))
	return result


func _v076_bind_asset_consequence_witness(
	envelope: Dictionary,
	projection_count_before: int
) -> void:
	var witness := _v076_last_asset_consequence_witness.duplicate(true)
	if witness.is_empty():
		return
	var mission_receipt := envelope.get("mission_receipt", {}) as Dictionary
	var source_fingerprint := str(mission_receipt.get(
		"receipt_fingerprint", ""
	))
	if source_fingerprint.is_empty() or source_fingerprint != str(witness.get(
		"mission_receipt_fingerprint", ""
	)):
		return
	witness["consequence_id"] = str(envelope.get("consequence_id", ""))
	witness["consequence_fingerprint"] = str(envelope.get(
		"consequence_fingerprint", ""
	))
	witness["task_kind"] = str(mission_receipt.get("task_kind", ""))
	witness["target_region_id"] = str(mission_receipt.get(
		"public_target_region_id",
		mission_receipt.get("target_region_id", "")
	))
	witness["allocated_damage_total"] = int(mission_receipt.get(
		"allocated_damage_total", 0
	))
	witness["facility_damage_intent_count"] = int((
		mission_receipt.get("facility_damage_intents", []) as Array
	).size())
	witness["monster_damage_intent_count"] = int((
		mission_receipt.get("monster_damage_intents", []) as Array
	).size())
	witness["projection_count_before"] = projection_count_before
	witness["projection_count_after"] = _v076_asset_consequence_projection_count
	witness["projection_failure_count"] = (
		_v076_asset_consequence_projection_failure_count
	)
	witness["presentation_count"] = _v076_military_consequence_presentation_count
	witness["consequence_bound"] = true
	witness["witness_fingerprint"] = (
		PresentationReceiptIdentity.canonical_sha256(
			_v076_without_field(witness, "witness_fingerprint")
		)
	)
	_v076_last_asset_consequence_witness = witness
	_invalidate_v075_debug_snapshot_cache()


func v076_commit_production_asset_reservation(plan: Dictionary) -> Dictionary:
	var reservation_id := str(plan.get("reservation_id", ""))
	if reservation_id.is_empty() or _v076_production_asset_reservations.has(reservation_id):
		if _v076_production_asset_reservations.has(reservation_id):
			return (_v076_production_asset_reservations[reservation_id] as Dictionary).duplicate(true)
		return {"accepted": false, "reason": "v076_production_reservation_id_invalid"}
	var request := plan.duplicate(true)
	var prepared := ASSET_BATCH_CORE.prepare_private_direct_action_asset_reservation(
		_asset_state,
		request
	)
	if not bool(prepared.get("accepted", false)):
		return {"accepted": false, "reason": str(prepared.get("reason_code", "v076_production_asset_reservation_rejected"))}
	_asset_state = (prepared.get("state", _asset_state) as Dictionary).duplicate(true)
	_sync_asset_balances()
	var receipt := {
		"accepted": true,
		"authorized": true,
		"committed": true,
		"transaction_id": reservation_id,
		"revision": int(_asset_state.get("revision", 0)),
		"reservation_receipt": (prepared.get("reservation_receipt", {}) as Dictionary).duplicate(true),
		"outcome": "reserved",
	}
	_v076_production_asset_reservations[reservation_id] = receipt.duplicate(true)
	return receipt


func v076_release_production_asset_reservation(
	reservation_id: String,
	reason: String
) -> Dictionary:
	return _v076_settle_production_asset_reservation(
		reservation_id,
		"release",
		{"reason": reason}
	)


func v076_consume_production_asset_reservation(
	reservation_id: String,
	settlement: Dictionary
) -> Dictionary:
	return _v076_settle_production_asset_reservation(
		reservation_id,
		"commit",
		settlement
	)


func _v076_settle_production_asset_reservation(
	reservation_id: String,
	action: String,
	settlement: Dictionary
) -> Dictionary:
	var prior := _v076_production_asset_reservations.get(reservation_id, {}) as Dictionary
	if prior.is_empty():
		return {"accepted": false, "reason": "v076_production_reservation_missing"}
	if str(prior.get("outcome", "")) in ["consumed", "released"]:
		_v076_asset_consequence_duplicate_suppression_count += 1
		return prior.duplicate(true)
	var reservation_receipt := prior.get("reservation_receipt", {}) as Dictionary
	# V07AssetBatchCore seals the original reservation cost under the
	# reservation receipt contract's reserved_asset_cost_by_color field.
	# Keep the production bridge consuming that canonical receipt instead of
	# reconstructing or owning a second asset-cost representation.
	var cost := (reservation_receipt.get("reserved_asset_cost_by_color", {}) as Dictionary).duplicate(true)
	if cost.is_empty():
		cost = _zero_colors()
	var intent := {
		"schema_version": 1,
		"contract_id": "V076PrivateDirectActionAssetSettlementIntentV1",
		"settlement_intent_id": "settlement.%s.%s" % [
			action,
			reservation_id,
		],
		"action": action,
		"reservation_id": reservation_id,
		"request_id": str(reservation_receipt.get("request_id", "")),
		"owner_player_id": str(reservation_receipt.get("owner_player_id", "")),
		"source_instance_id": str(reservation_receipt.get(
			"source_instance_id", ""
		)),
		"asset_cost_by_color": cost,
		"full_reservation_release": action == "release",
		"effect_receipt_id": "effect.receipt.%s" % V076StateCodec.fingerprint(
			settlement
		).substr(0, 24),
		"settlement_fingerprint": "",
	}
	intent["settlement_fingerprint"] = V076StateCodec.fingerprint(
		_v076_without_field(intent, "settlement_fingerprint")
	)
	var owner_player_id := str(reservation_receipt.get(
		"owner_player_id", ""
	))
	var asset_revision_before := int(_asset_state.get("revision", 0))
	var asset_quantities_before := _v076_asset_quantities_for_actor(
		_asset_state,
		owner_player_id
	)
	var settled := (
		ASSET_BATCH_CORE.commit_private_direct_action_asset_reservation(_asset_state, intent)
		if action == "commit"
		else ASSET_BATCH_CORE.release_private_direct_action_asset_reservation(_asset_state, intent)
	)
	if not bool(settled.get("accepted", false)):
		return {"accepted": false, "reason": str(settled.get("reason_code", "v076_production_asset_settlement_rejected"))}
	_asset_state = (settled.get("state", _asset_state) as Dictionary).duplicate(true)
	_sync_asset_balances()
	prior["outcome"] = "consumed" if action == "commit" else "released"
	var settlement_receipt := settled.get("receipt", {}) as Dictionary
	prior["settlement_receipt"] = settlement_receipt.duplicate(true)
	prior["revision"] = int(_asset_state.get("revision", 0))
	_v076_production_asset_reservations[reservation_id] = prior.duplicate(true)
	var asset_quantities_after := _v076_asset_quantities_for_actor(
		_asset_state,
		owner_player_id
	)
	var asset_delta_by_color := {}
	for color_id in COLORS:
		asset_delta_by_color[color_id] = int(asset_quantities_after.get(
			color_id, 0
		)) - int(asset_quantities_before.get(color_id, 0))
	_v076_last_asset_consequence_witness = {
		"schema": "V076AssetConsequenceAuthorityWitnessV1",
		"reservation_id": reservation_id,
		"owner_player_id": owner_player_id,
		"action": action,
		"outcome": str(prior.get("outcome", "")),
		"asset_revision_before": asset_revision_before,
		"asset_revision_after": int(_asset_state.get("revision", 0)),
		"asset_quantities_before": asset_quantities_before,
		"asset_quantities_after": asset_quantities_after,
		"asset_delta_by_color": asset_delta_by_color,
		"reserved_asset_cost_by_color": cost.duplicate(true),
		"reservation_receipt_id": str(reservation_receipt.get(
			"receipt_id", ""
		)),
		"reservation_receipt_fingerprint": str(reservation_receipt.get(
			"receipt_fingerprint", ""
		)),
		"settlement_receipt_id": str(settlement_receipt.get(
			"receipt_id", ""
		)),
		"settlement_receipt_fingerprint": str(settlement_receipt.get(
			"receipt_fingerprint", ""
		)),
		"mission_receipt_fingerprint": str(settlement.get(
			"mission_receipt_fingerprint", ""
		)),
		"asset_debit_count": int(settled.get("asset_debit_count", 0)),
		"consequence_bound": false,
		"witness_fingerprint": "",
	}
	_v076_last_asset_consequence_witness["witness_fingerprint"] = (
		PresentationReceiptIdentity.canonical_sha256(_v076_without_field(
			_v076_last_asset_consequence_witness,
			"witness_fingerprint"
		))
	)
	_invalidate_v075_debug_snapshot_cache()
	return prior.duplicate(true)


func _publish_v076_asset_consequence_projection() -> void:
	_invalidate_v075_snapshot_caches()
	var snapshot := player_snapshot(_local_player_id)
	if snapshot.is_empty():
		_v076_asset_consequence_projection_failure_count += 1
		return
	_v076_asset_consequence_projection_count += 1
	state_changed.emit(snapshot.duplicate(true))


func consume_v076_military_consequence(envelope: Dictionary) -> Dictionary:
	var consequence_id := str(envelope.get("consequence_id", ""))
	var supplied_fingerprint := str(envelope.get("consequence_fingerprint", ""))
	var expected_fingerprint := V076StateCodec.fingerprint(
		_v076_without_field(envelope, "consequence_fingerprint")
	)
	var mission_receipt := envelope.get("mission_receipt", {}) as Dictionary
	if (
		str(envelope.get("contract_id", ""))
			!= "V076MilitaryProductionConsequenceEnvelopeV1"
		or consequence_id.is_empty()
		or int(envelope.get("source_authority_sequence", 0)) < 1
		or int(envelope.get("execution_tick", -1)) < 0
		or str(envelope.get("route_sha256", "")).length() != 64
		or int(envelope.get("total_distance_mu", -1)) < 0
		or int(envelope.get("eta_ticks", -1)) < 0
		or supplied_fingerprint.is_empty()
		or supplied_fingerprint != expected_fingerprint
		or not bool(MilitaryMissionCore.receipt_validation_report(
			mission_receipt
		).get("valid", false))
	):
		return _reject_action("v076_military_consequence_envelope_invalid")
	if _v076_military_consequence_fingerprint_by_id.has(consequence_id):
		if str(_v076_military_consequence_fingerprint_by_id[consequence_id]) \
				!= supplied_fingerprint:
			_v076_military_consequence_collision_count += 1
			return _reject_action("v076_military_consequence_collision")
		_v076_military_consequence_duplicate_count += 1
		return {
			"accepted": true,
			"reason_code": "v076_military_consequence_duplicate",
			"duplicate": true,
			"consequence_id": consequence_id,
		}
	var task_kind := str(mission_receipt.get("task_kind", ""))
	var event_kind := (
		"military_region_assault"
		if task_kind == MilitaryMissionCore.TASK_ASSAULT_REGION
		else "military_monster_assault"
	)
	var target_region_id := str(mission_receipt.get(
		"public_target_region_id",
		mission_receipt.get("target_region_id", "")
	))
	var public_payload := {
		"start_region_id": _v076_production_source_region_for_actor(str(
			mission_receipt.get("owner_player_id", "")
		)),
		"target_region_id": target_region_id,
		"target_monster_source_instance_id": str(mission_receipt.get(
			"target_monster_source_instance_id", ""
		)),
		"target_kind": "region" if event_kind == "military_region_assault" else "monster",
		"task_kind": task_kind,
		"outcome": str(mission_receipt.get("outcome", "")),
		"reason_code": str(mission_receipt.get("reason_code", "")),
		"damage_amount": int(mission_receipt.get("allocated_damage_total", 0)),
		"allocated_damage": int(mission_receipt.get("allocated_damage_total", 0)),
		"route_sha256": str(envelope.get("route_sha256", "")),
		"total_distance_mu": int(envelope.get("total_distance_mu", 0)),
		"eta_ticks": int(envelope.get("eta_ticks", 0)),
		"status": "withdrawn",
	}
	var source_receipt_id := str(mission_receipt.get("combat_receipt_id", ""))
	var source_fingerprint := str(mission_receipt.get("receipt_fingerprint", ""))
	var source_sequence := int(envelope.get("source_authority_sequence", 0))
	_publish_combat_event(
		event_kind,
		public_payload,
		source_receipt_id,
		source_receipt_id,
		source_fingerprint,
		source_sequence,
		0
	)
	_publish_combat_event(
		"military_withdrawn",
		public_payload,
		"withdrawal.%s" % source_receipt_id,
		source_receipt_id,
		source_fingerprint,
		source_sequence,
		1
	)
	_v076_military_consequence_fingerprint_by_id[consequence_id] = (
		supplied_fingerprint
	)
	_v076_military_consequence_presentation_count += 1
	var projection_count_before := _v076_asset_consequence_projection_count
	_publish_v076_asset_consequence_projection()
	_v076_bind_asset_consequence_witness(envelope, projection_count_before)
	return {
		"accepted": true,
		"reason_code": "v076_military_consequence_presented",
		"duplicate": false,
		"consequence_id": consequence_id,
	}


func v076_military_roster_snapshot(_include_hidden: bool = true) -> Array:
	var rows: Array = []
	for actor_id in _player_ids:
		var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
		for card_variant in facts.get("hand", []) as Array:
			var card := card_variant as Dictionary
			if CardDefinitionsV075.card_domain(str(card.get("card_type", ""))) != "military":
				continue
			rows.append({
				"uid": v076_military_unit_uid_for_card(str(card.get("instance_id", ""))),
				"owner": _player_ids.find(actor_id),
				"actor_id": actor_id,
				"card_instance_id": str(card.get("instance_id", "")),
				"status": (
					"dispatched"
					if _v076_production_military_submission_by_uid.has(
						v076_military_unit_uid_for_card(str(card.get("instance_id", "")))
					)
					else "available"
				),
			})
	rows.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return int(left.get("uid", 0)) < int(right.get("uid", 0))
	)
	return rows


func v076_military_unit_index_by_uid(unit_uid: int) -> int:
	var rows := v076_military_roster_snapshot(true)
	for index in range(rows.size()):
		if int((rows[index] as Dictionary).get("uid", 0)) == unit_uid:
			return index
	return -1


func v076_claim_military_submission(
	unit_uid: int,
	submission_id: String,
	card_instance_id: String,
	request_fingerprint: String
) -> Dictionary:
	if unit_uid <= 0 \
			or submission_id.is_empty() \
			or card_instance_id.is_empty() \
			or request_fingerprint.length() != 64 \
			or v076_military_unit_uid_for_card(card_instance_id) != unit_uid \
			or v076_military_unit_index_by_uid(unit_uid) < 0:
		return {"accepted": false, "reason": "v076_production_military_claim_invalid"}
	var claim := {
		"unit_uid": unit_uid,
		"submission_id": submission_id,
		"card_instance_id": card_instance_id,
		"request_fingerprint": request_fingerprint,
	}
	if _v076_production_military_submission_by_uid.has(unit_uid):
		var prior := (
			_v076_production_military_submission_by_uid.get(unit_uid, {})
			as Dictionary
		)
		if prior != claim:
			return {
				"accepted": false,
				"reason": "v076_production_military_card_already_dispatched",
			}
		var replay := prior.duplicate(true)
		replay["accepted"] = true
		replay["duplicate"] = true
		return replay
	_v076_production_military_submission_by_uid[unit_uid] = claim.duplicate(true)
	var receipt := claim.duplicate(true)
	receipt["accepted"] = true
	receipt["duplicate"] = false
	return receipt


func v076_release_military_submission_claim(
	unit_uid: int,
	submission_id: String,
	_reason: String
) -> Dictionary:
	var prior := (
		_v076_production_military_submission_by_uid.get(unit_uid, {})
		as Dictionary
	)
	if prior.is_empty():
		return {"accepted": true, "duplicate": true, "released": true}
	if str(prior.get("submission_id", "")) != submission_id:
		return {
			"accepted": false,
			"reason": "v076_production_military_claim_collision",
		}
	_v076_production_military_submission_by_uid.erase(unit_uid)
	return {"accepted": true, "duplicate": false, "released": true}


func v076_remove_military_unit(unit_index: int, _reason: String) -> bool:
	var rows := v076_military_roster_snapshot(true)
	if unit_index < 0 or unit_index >= rows.size():
		return false
	var row := rows[unit_index] as Dictionary
	var dbg := _dbg_by_player.get(str(row.get("actor_id", ""))) as RefCounted
	if not is_instance_valid(dbg):
		return false
	var intent := dbg.call(
		"create_intent",
		"intent.v076.military.withdraw.%s" % str(row.get("card_instance_id", "")),
		str(row.get("actor_id", "")),
		DBG_CORE.ACTION_PLAY_CARD,
		{"instance_id": str(row.get("card_instance_id", ""))}
	) as Dictionary
	var receipt := dbg.call("apply_intent", intent) as Dictionary
	var removed := bool(receipt.get("success", false))
	if removed:
		_v076_production_military_submission_by_uid.erase(int(row.get("uid", 0)))
		_clear_v075_submission_caches()
	return removed


func v076_dispatch_military_monster_damage(command: Dictionary) -> Dictionary:
	var target_uid := int(command.get("target_monster_uid", 0))
	var target_source_id := ""
	for row_variant in _v075_public_monsters():
		var row := row_variant as Dictionary
		if _v076_monster_uid_for_source(str(row.get("source_instance_id", ""))) == target_uid:
			target_source_id = str(row.get("source_instance_id", ""))
			break
	if target_source_id.is_empty() or not is_instance_valid(_combat_owner):
		return {"handled": false, "reason": "v076_production_monster_target_missing"}
	var source := _public_monster_by_id(target_source_id)
	var intent := V076CombatDamageCore.build_monster_damage_intent(
		"effect.%s" % str(command.get("source_entity_id", "")),
		target_source_id,
		int(source.get("source_generation", 0)),
		int(source.get("damage_revision", 0)),
		int(command.get("damage", 0)),
		str(source.get("region_id", "region.00")),
		str(command.get("source_entity_id", "v076.production.military"))
	)
	var result := _combat_owner.call("apply_monster_damage_intent", intent) as Dictionary
	return {
		"handled": bool(result.get("accepted", false)),
		"reason": str(result.get("reason_code", "")),
		"sink_receipt": {
			"accepted": bool(result.get("accepted", false)),
			"reason_code": str(result.get("reason_code", "")),
			"receipt": (result.get("receipt", {}) as Dictionary).duplicate(true),
		},
	}


static func _v076_without_field(value: Dictionary, field: String) -> Dictionary:
	var result := value.duplicate(true)
	result.erase(field)
	return result


func authorize_v076_private_monster_skill_bundle(
	actor_id: String,
	parameters: Dictionary
) -> Dictionary:
	var validation := _validate_private_monster_skill_parameters(
		actor_id,
		parameters
	)
	if not bool(validation.get("accepted", false)):
		return {
			"accepted": false,
			"reason_code": str(validation.get(
				"reason_code", "private_skill_authorization_rejected"
			)),
		}
	var source := validation.get("source", {}) as Dictionary
	var target_request := validation.get("target_request", {}) as Dictionary
	var bundle := {
		"schema_version": 1,
		"contract_id": V076_PRIVATE_SKILL_BUNDLE_CONTRACT,
		"actor_id": actor_id,
		"source_instance_id": str(source.get("source_instance_id", "")),
		"source_generation": int(source.get("source_generation", 0)),
		"skill_definition_id": str(parameters.get("skill_definition_id", "")),
		"parameters": parameters.duplicate(true),
		"target_request_fingerprint": _v076_private_skill_fingerprint(
			target_request
		),
		"authorization_fingerprint": "",
	}
	bundle["authorization_fingerprint"] = _v076_private_skill_fingerprint(
		_v076_private_skill_without_fingerprint(bundle)
	)
	return {
		"accepted": true,
		"reason_code": "v076_private_skill_bundle_authorized",
		"bundle": bundle,
		"authorization_fingerprint": str(bundle.get(
			"authorization_fingerprint", ""
		)),
	}


func validate_v076_private_monster_skill_bundle(bundle: Dictionary) -> Dictionary:
	if not _v076_private_skill_has_exact_fields(
		bundle,
		V076_PRIVATE_SKILL_BUNDLE_FIELDS
	) or int(bundle.get("schema_version", 0)) != 1 \
			or str(bundle.get("contract_id", "")) \
				!= V076_PRIVATE_SKILL_BUNDLE_CONTRACT:
		return {
			"accepted": false,
			"reason_code": "v076_private_skill_bundle_shape_invalid",
		}
	var expected_fingerprint := _v076_private_skill_fingerprint(
		_v076_private_skill_without_fingerprint(bundle)
	)
	if expected_fingerprint.is_empty() \
			or expected_fingerprint != str(bundle.get(
				"authorization_fingerprint", ""
			)):
		return {
			"accepted": false,
			"reason_code": "v076_private_skill_bundle_fingerprint_invalid",
		}
	var actor_id := str(bundle.get("actor_id", ""))
	var parameters := bundle.get("parameters", {}) as Dictionary
	var validation := _validate_private_monster_skill_parameters(
		actor_id,
		parameters
	)
	if not bool(validation.get("accepted", false)):
		return validation
	var source := validation.get("source", {}) as Dictionary
	var target_request := validation.get("target_request", {}) as Dictionary
	if str(source.get("source_instance_id", "")) \
			!= str(bundle.get("source_instance_id", "")) \
			or int(source.get("source_generation", 0)) \
				!= int(bundle.get("source_generation", -1)) \
			or str(parameters.get("skill_definition_id", "")) \
				!= str(bundle.get("skill_definition_id", "")) \
			or _v076_private_skill_fingerprint(target_request) \
				!= str(bundle.get("target_request_fingerprint", "")):
		return {
			"accepted": false,
			"reason_code": "v076_private_skill_bundle_stale",
		}
	return {
		"accepted": true,
		"reason_code": "v076_private_skill_bundle_current",
		"bundle": bundle.duplicate(true),
	}


func consume_v076_private_monster_skill_submission(
	submission_id: String,
	bundle: Dictionary
) -> Dictionary:
	if submission_id.is_empty() \
			or submission_id != submission_id.strip_edges() \
			or submission_id.length() > 160:
		return _reject_action("v076_private_skill_submission_id_invalid")
	var validation := validate_v076_private_monster_skill_bundle(bundle)
	if not bool(validation.get("accepted", false)):
		return _reject_action(str(validation.get(
			"reason_code", "v076_private_skill_bundle_revalidation_failed"
		)))
	return _request_private_monster_skill_with_request_id(
		str(bundle.get("actor_id", "")),
		bundle.get("parameters", {}) as Dictionary,
		"request.skill.v076.%s" % submission_id.sha256_text().substr(0, 32)
	)


func request_private_monster_skill(
	actor_id: String,
	parameters: Dictionary
) -> Dictionary:
	return _request_private_monster_skill_with_request_id(
		actor_id,
		parameters,
		""
	)


func _request_private_monster_skill_with_request_id(
	actor_id: String,
	parameters: Dictionary,
	stable_request_id: String
) -> Dictionary:
	_private_skill_submission_entry_count += 1
	# Parameter validation may reject without any state publication. The entry
	# audit is nevertheless authoritative and must be visible immediately.
	_invalidate_v075_debug_snapshot_cache()
	var validation := _validate_private_monster_skill_parameters(
		actor_id,
		parameters
	)
	if not bool(validation.get("accepted", false)):
		return _reject_action(str(validation.get(
			"reason_code", "private_skill_request_invalid"
		)))
	var source := validation.get("source", {}) as Dictionary
	var target_request := validation.get("target_request", {}) as Dictionary
	var source_id := str(source.get("source_instance_id", ""))
	var skill_id := str(parameters.get("skill_definition_id", ""))
	_combat_request_sequence += 1
	var request := {
		"request_id": stable_request_id if not stable_request_id.is_empty() else (
			"request.skill.%s.%06d" % [
				_batch_id(),
				_combat_request_sequence,
			]
		),
		"owner_player_id": actor_id,
		"source_instance_id": source_id,
		"source_generation": int(source.get("source_generation", 0)),
		"skill_definition_id": skill_id,
		"target_request": target_request,
	}
	var before_facility_state := _facility_state.duplicate(true)
	var transaction_checkpoint := _capture_combat_transaction_state()
	var checkpoint := _combat_owner.call(
		"capture_checkpoint",
		"checkpoint.private.%s.%06d" % [
			_batch_id(),
			_combat_request_sequence,
		]
	) as Dictionary
	var result := _combat_owner.call(
		"request_private_skill",
		request,
		_asset_state,
		_public_occupied_facilities()
	) as Dictionary
	_combat_private_skill_request_count += 1
	if not bool(result.get("accepted", false)):
		var rollback := _rollback_combat_transaction(
			checkpoint,
			transaction_checkpoint
		)
		_facility_state = before_facility_state
		if not bool(rollback.get("accepted", false)):
			return _reject_action("private_skill_transaction_rollback_failed")
		_record_private_skill_request_telemetry(
			str(request.get("request_id", "")),
			int(source.get("rank", 0)),
			false
		)
		return _private_skill_failure_application_receipt(result)
	var next_public_state := _facility_state.duplicate(true)
	var damage_result := _apply_facility_damage_intents(
		next_public_state,
		result.get("facility_damage_intents", []) as Array
	)
	if not bool(damage_result.get("accepted", false)):
		var rollback := _rollback_combat_transaction(
			checkpoint,
			transaction_checkpoint
		)
		_facility_state = before_facility_state
		if not bool(rollback.get("accepted", false)):
			return _reject_action("private_skill_transaction_rollback_failed")
		_record_private_skill_request_telemetry(
			str(request.get("request_id", "")),
			int(source.get("rank", 0)),
			false
		)
		return _reject_action("private_skill_facility_damage_commit_failed")
	_facility_state = (
		damage_result.get("public_batch_state", next_public_state) as Dictionary
	).duplicate(true)
	_asset_state = (
		result.get("asset_state", _asset_state) as Dictionary
	).duplicate(true)
	_sync_asset_balances()
	_sync_facility_slots()
	# A private skill can consume assets or damage a public target before the
	# next AI/legal-action query. Never reuse a submission snapshot across that
	# authority boundary.
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	_record_private_skill_request_telemetry(
		str(request.get("request_id", "")),
		int(source.get("rank", 0)),
		true
	)
	_publish_private_skill_public_results(
		result.get("public_results", []) as Array,
		result.get("resolution_receipts", []) as Array
	)
	_emit_facility_damage_events(
		damage_result.get("newly_committed_receipts", []) as Array
	)
	_emit_local_state()
	return _private_skill_success_application_receipt(
		actor_id,
		source_id,
		int(source.get("source_generation", 0)),
		skill_id
	)


func _validate_private_monster_skill_parameters(
	actor_id: String,
	parameters: Dictionary
) -> Dictionary:
	if not _combat_initialized or not _player_ids.has(actor_id):
		return {
			"accepted": false,
			"reason_code": "private_skill_actor_or_runtime_invalid",
		}
	var source_id := str(parameters.get("source_instance_id", ""))
	var skill_id := str(parameters.get("skill_definition_id", ""))
	var source := _public_monster_by_id(source_id)
	if source.is_empty() or str(source.get("owner_player_id", "")) != actor_id:
		return {
			"accepted": false,
			"reason_code": "private_skill_source_not_owned",
		}
	if not _positive_int_field(parameters, "source_generation"):
		return {
			"accepted": false,
			"reason_code": "private_skill_source_generation_missing",
		}
	if not _positive_int_field(source, "source_generation") \
			or parameters.get("source_generation") \
				!= source.get("source_generation"):
		return {
			"accepted": false,
			"reason_code": "private_skill_source_generation_stale",
		}
	var skill := _owner_skill_by_id(actor_id, source_id, skill_id)
	if skill.is_empty():
		return {
			"accepted": false,
			"reason_code": "private_skill_definition_not_available",
		}
	var target_request := _private_skill_target_request(
		actor_id,
		source,
		skill,
		parameters
	)
	if target_request.is_empty():
		return {
			"accepted": false,
			"reason_code": "private_skill_has_no_legal_target",
		}
	return {
		"accepted": true,
		"reason_code": "private_skill_parameters_current",
		"source": source.duplicate(true),
		"skill": skill.duplicate(true),
		"target_request": target_request.duplicate(true),
	}


static func _v076_private_skill_without_fingerprint(
	bundle: Dictionary
) -> Dictionary:
	var result := bundle.duplicate(true)
	result.erase("authorization_fingerprint")
	return result


static func _v076_private_skill_fingerprint(value: Dictionary) -> String:
	return JSON.stringify(value).sha256_text()


static func _v076_private_skill_has_exact_fields(
	value: Dictionary,
	expected_fields: Array
) -> bool:
	if value.size() != expected_fields.size():
		return false
	for field_variant in expected_fields:
		if not value.has(str(field_variant)):
			return false
	return true


func _private_skill_success_application_receipt(
	actor_id: String,
	source_id: String,
	source_generation: int,
	skill_id: String
) -> Dictionary:
	return {
		"schema": "V075MonsterPrivateSkillOwnerReceiptV1",
		"accepted": true,
		"reason_code": "private_skill_request_accepted",
		"event_kind": "monster_private_skill_requested",
		"combat_channel": "private_instant_serial",
		"receipt_scope": "owner_private",
		"request_status": "accepted",
		"owner_player_id": actor_id,
		"source_instance_id": source_id,
		"source_generation": source_generation,
		"skill_definition_id": skill_id,
	}


func _private_skill_failure_application_receipt(
	result: Dictionary
) -> Dictionary:
	return {
		"schema": "V075MonsterPrivateSkillOwnerReceiptV1",
		"accepted": false,
		"reason_code": str(result.get(
			"reason_code",
			"private_skill_request_rejected"
		)),
		"event_kind": "monster_private_skill_request_rejected",
		"combat_channel": "private_instant_serial",
		"receipt_scope": "owner_private",
		"request_status": "rejected",
	}


func _record_private_skill_request_telemetry(
	request_id: String,
	source_rank: int,
	accepted: bool
) -> void:
	if request_id.is_empty() or not is_instance_valid(_combat_telemetry_bridge):
		return
	# This receipt is consumed only by telemetry. Its opaque ID is used for
	# exact-once binding and is not copied into the stored event payload.
	_combat_telemetry_bridge.call(
		"consume_public_receipt",
		{
			"combat_receipt_id": "combat.skill.request.audit.%s" % (
				request_id.sha256_text().substr(0, 24)
			),
			"event_kind": "monster_private_skill_requested",
			"ruleset_id": V075_RULESET_ID,
			"batch_id": _batch_id(),
			"source_rank": maxi(1, source_rank),
			"request_result": "accepted" if accepted else "rejected",
			"public_reason_code": (
				"request_accepted" if accepted else "request_rejected"
			),
		},
		_batch_id()
	)
	# Telemetry owns its own mutable exact-once journal. It is nested inside the
	# runtime debug observer, so its accepted write is also a cache boundary.
	_invalidate_v075_debug_snapshot_cache()


func resolve_next_action() -> Dictionary:
	if _phase != "resolving":
		return _reject_action("resolution_not_active")
	_clear_v075_submission_caches()
	var alignment_reason := _resolution_alignment_reason()
	if not alignment_reason.is_empty():
		_dual_authority_count += 1
		return _fail(alignment_reason, {
			"asset_cursor": int(_asset_state.get("resolution_cursor", -1)),
			"public_cursor": int(_facility_state.get("resolution_cursor", -1)),
		})
	var source_authority_sequence := int(
		_facility_state.get("resolution_cursor", -1)
	)
	var pending_public_action := _pending_facility_action(_facility_state)
	var public_outcome := PublicActionBatchCore.resolve_next_authority_owned(
		_facility_state
	)
	if not bool(public_outcome.get("accepted", false)):
		return _fail("public_action_resolution_failed", public_outcome)
	var next_public_state := (
		public_outcome.get("state", {}) as Dictionary
	).duplicate(false)
	var action_receipt := (
		public_outcome.get("receipt", {}) as Dictionary
	).duplicate(true)
	var action_id := str(action_receipt.get("action_id", ""))
	var actor_id := str(action_receipt.get("actor_id", ""))
	var action_domain := str(action_receipt.get("action_domain", "facility"))
	var source_card_id := _source_card_id_for_action(actor_id, action_id)
	var resolution_checkpoint := _capture_resolution_checkpoint(
		actor_id,
		action_domain,
		action_id,
		source_card_id
	)
	if resolution_checkpoint.is_empty():
		return _fail("resolution_checkpoint_unavailable", {
			"action_id": action_id,
			"action_domain": action_domain,
		})
	var resolved := true
	var combat_result: Dictionary = {}
	var combat_damage_receipts: Array = []
	if action_domain in ["monster", "military"]:
		combat_result = _resolve_combat_public_action(
			action_receipt,
			next_public_state,
			resolution_checkpoint,
			source_authority_sequence
		)
		if not bool(combat_result.get("accepted", false)):
			if bool(combat_result.get("transaction_rolled_back", false)):
				return _fail("combat_public_action_failed", combat_result)
			return _fail_after_resolution_rollback(
				"combat_public_action_failed",
				combat_result,
				resolution_checkpoint
			)
		next_public_state = (
			combat_result.get("public_batch_state", next_public_state) as Dictionary
		).duplicate(true)
		resolved = bool(combat_result.get("resolved", false))
		combat_damage_receipts = (
			combat_result.get(
				"facility_damage_newly_committed_receipts",
				[]
			) as Array
		).duplicate(true)
	elif str(action_receipt.get("outcome_id", "")) == "facility_action_fizzled":
		resolved = false
	var candidate_asset_state := _asset_state.duplicate(true)
	if action_domain in ["monster", "military"]:
		candidate_asset_state = (
			combat_result.get("asset_state", candidate_asset_state) as Dictionary
		).duplicate(true)
	var asset_outcome: Dictionary
	if resolved:
		asset_outcome = ASSET_BATCH_CORE.settle_next_action(
			candidate_asset_state,
			action_id,
			"success"
		)
	else:
		asset_outcome = ASSET_BATCH_CORE.settle_invalid_target(
			candidate_asset_state,
			action_id,
			str(combat_result.get(
				"reason_code",
				action_receipt.get("reason_code", "target_invalid")
			))
		)
	if not bool(asset_outcome.get("accepted", false)):
		return _fail_after_resolution_rollback(
			"asset_resolution_failed",
			asset_outcome,
			resolution_checkpoint
		)
	# Build and privacy-audit the public receipt before committing any global
	# facility/asset/progress state. A red publication boundary must leave the
	# authority snapshot and all exact-once ledgers at the checkpoint.
	var public_receipt := _public_action_receipt(
		action_receipt,
		combat_result,
		resolved
	)
	if action_domain == "facility":
		_attach_public_facility_resolution_fields(public_receipt, pending_public_action)
	var public_receipt_leak_count := _private_card_identity_leak_count(
		public_receipt
	)
	if public_receipt_leak_count > 0:
		_register_private_card_identity_rejection(
			public_receipt_leak_count
		)
		return _fail_after_resolution_rollback(
			"public_receipt_private_card_identity_leak",
			{
				"accepted": false,
				"reason_code": "public_receipt_private_card_identity_leak",
				"private_card_identity_leak_count": public_receipt_leak_count,
			},
			resolution_checkpoint
		)
	var deck_discard_receipt: Dictionary = {}
	if not source_card_id.is_empty():
		var dbg := _dbg_by_player.get(actor_id) as RefCounted
		var owner_private_before := (
			_v076_owner_private_card_zone_snapshot(actor_id)
			if actor_id == _local_player_id
			else {}
		)
		var owner_card_projection := _v076_card_lifecycle_projection(
			_card_for_queued_action(actor_id, source_card_id)
		) if actor_id == _local_player_id else {}
		if owner_card_projection.is_empty() and actor_id == _local_player_id:
			owner_card_projection = _v076_card_projection_by_instance(
				owner_private_before,
				source_card_id
		)
		var play_intent := dbg.call(
			"create_intent",
			"intent.play.%s" % action_id,
			actor_id,
			DBG_CORE.ACTION_PLAY_CARD,
			{"instance_id": source_card_id}
		) as Dictionary
		var play_receipt := dbg.call("apply_intent", play_intent) as Dictionary
		if not bool(play_receipt.get("success", false)):
			return _fail_after_resolution_rollback(
				"dbg_card_resolution_failed",
				play_receipt,
				resolution_checkpoint
			)
		if actor_id == _local_player_id:
			var owner_private_after := (
				_v076_owner_private_card_zone_snapshot(actor_id)
			)
			deck_discard_receipt = _v076_build_deck_lifecycle_receipt(
				"CARD_DISCARD",
				play_receipt,
				{
					"card_projection": owner_card_projection.duplicate(true),
					"card_instance_id": source_card_id,
					"card_definition_id": str(owner_card_projection.get(
						"definition_id",
						owner_card_projection.get("card_definition_id", "")
					)),
					"source_zone": str(owner_card_projection.get(
						"authority_zone",
						"pending_public_submission"
					)),
					"target_zone": "discard",
					"source_public_receipt_id": str(public_receipt.get(
						"combat_receipt_id",
						public_receipt.get("receipt_id", "")
					)),
					"public_resolution_receipt_id": str(public_receipt.get(
						"combat_receipt_id",
						public_receipt.get("receipt_id", "")
					)),
					"destination_zone": "discard",
					"before_zone_counts": _v076_card_zone_counts(
						owner_private_before
					),
					"after_zone_counts": _v076_card_zone_counts(
						owner_private_after
					),
				}
			)
	_facility_state = next_public_state
	_asset_state = (
		asset_outcome.get("state", {}) as Dictionary
	).duplicate(true)
	_sync_facility_slots()
	_sync_asset_balances()
	if action_domain == "facility" and str(
		action_receipt.get("outcome_id", "")
	) == "facility_action_resolved":
		_public_progress_points += 1
	_public_history.append(public_receipt.duplicate(true))
	for event_variant in combat_result.get("staged_events", []) as Array:
		var staged_event := event_variant as Dictionary
		_publish_combat_event(
			str(staged_event.get("event_kind", "")),
			staged_event.get("payload", {}) as Dictionary,
			str(staged_event.get("receipt_id", "")),
			str(staged_event.get("source_receipt_id", "")),
			str(staged_event.get("source_receipt_fingerprint", "")),
			int(staged_event.get("source_authority_sequence", -1)),
			int(staged_event.get("presentation_ordinal", 0))
		)
	resolution_presented.emit(public_receipt.duplicate(true))
	if not deck_discard_receipt.is_empty():
		# Public focus is published first.  The owner-private discard receipt is
		# then queued against that stable public identity, so presentation can fly
		# the focused card to the local discard without exposing rival instances.
		_v076_emit_deck_lifecycle_receipt(deck_discard_receipt)
	_emit_facility_damage_events(combat_damage_receipts)
	if str(_facility_state.get("status", "")) == "resolved":
		_complete_batch_resolution()
	else:
		_emit_local_state()
	return public_receipt


func _capture_resolution_checkpoint(
	actor_id: String,
	action_domain: String,
	action_id: String,
	source_card_id: String
) -> Dictionary:
	var checkpoint := {
		# Facility-domain resolution can still fail after touching DBG/assets or
		# privacy gates. Preserve the outer facility exact-once ledgers for every
		# domain so rollback can never erase an earlier combat effect witness.
		"runtime_combat": _capture_combat_transaction_state(),
		"combat_checkpoint": {},
		"dbg_checkpoint": {},
	}
	if action_domain in ["monster", "military"]:
		if (
			not is_instance_valid(_combat_owner)
			or not _combat_owner.has_method("capture_checkpoint")
			or not _combat_owner.has_method("rollback_checkpoint")
		):
			return {}
		var combat_checkpoint := _combat_owner.call(
			"capture_checkpoint",
			"checkpoint.resolution.%s.%s" % [_batch_id(), action_id]
		) as Dictionary
		if combat_checkpoint.is_empty():
			return {}
		checkpoint["combat_checkpoint"] = combat_checkpoint.duplicate(true)
	if not source_card_id.is_empty():
		var dbg_checkpoint := _v075_capture_dbg_checkpoint(actor_id)
		if dbg_checkpoint.is_empty():
			return {}
		checkpoint["dbg_checkpoint"] = dbg_checkpoint
	return checkpoint


func _rollback_resolution_checkpoint(checkpoint: Dictionary) -> Dictionary:
	var rollback_ok := true
	var rollback_results: Array = []
	var dbg_row := checkpoint.get("dbg_checkpoint", {}) as Dictionary
	if not dbg_row.is_empty():
		var owner := dbg_row.get("owner") as Object
		var method_name := str(dbg_row.get("rollback_method", ""))
		if (
			owner == null
			or not is_instance_valid(owner)
			or method_name.is_empty()
			or not owner.has_method(method_name)
		):
			rollback_ok = false
		else:
			var dbg_result := owner.call(
				method_name,
				dbg_row.get("checkpoint", {}) as Dictionary
			) as Dictionary
			rollback_results.append(dbg_result.duplicate(true))
			rollback_ok = rollback_ok and _rollback_result_accepted(dbg_result)
	var combat_checkpoint := checkpoint.get("combat_checkpoint", {}) as Dictionary
	if not combat_checkpoint.is_empty():
		if not is_instance_valid(_combat_owner):
			rollback_ok = false
		else:
			var combat_result := _combat_owner.call(
				"rollback_checkpoint",
				combat_checkpoint
			) as Dictionary
			rollback_results.append(combat_result.duplicate(true))
			rollback_ok = rollback_ok and _rollback_result_accepted(
				combat_result
			)
	var runtime_combat := checkpoint.get("runtime_combat", {}) as Dictionary
	if runtime_combat.is_empty():
		rollback_ok = false
	else:
		_restore_combat_transaction_state(runtime_combat)
	return {
		"accepted": rollback_ok,
		"reason_code": "resolution_checkpoint_restored"
			if rollback_ok
			else "resolution_checkpoint_restore_failed",
		"rollback_results": rollback_results,
	}


func _fail_after_resolution_rollback(
	reason_code: String,
	detail: Dictionary,
	checkpoint: Dictionary
) -> Dictionary:
	var rollback := _rollback_resolution_checkpoint(checkpoint)
	if not bool(rollback.get("accepted", false)):
		return _fail("resolution_rollback_failed", {
			"failure_reason_code": reason_code,
			"failure": detail.duplicate(true),
			"rollback": rollback,
		})
	return _fail(reason_code, detail)


func _canonical_player_projection(viewer_id: String) -> Dictionary:
	var track_projection := _track_core.call(
		"player_projection_v1",
		viewer_id
	) as Dictionary
	var dbg_projection := _dbg_projection(viewer_id)
	var asset_projection := ASSET_BATCH_CORE.asset_player_projection(
		_asset_state,
		viewer_id
	)
	var batch_projection := ASSET_BATCH_CORE.batch_player_projection(
		_asset_state,
		viewer_id
	)
	var facility_projection := _facility_player_projection(
		_facility_state,
		viewer_id
	)
	for source in [
		track_projection,
		dbg_projection,
		asset_projection,
		batch_projection,
		facility_projection,
	]:
		if (source as Dictionary).is_empty():
			_adapter_failure_count += 1
			return {}
	_canonical_player_projection_count += 1
	return {
		"ruleset_id": V075_RULESET_ID,
		"viewer_id": viewer_id,
		"unified_track": track_projection,
		"personal_dbg": dbg_projection,
		"six_color_assets": asset_projection,
		"card_batch": batch_projection,
		"facility_contention": facility_projection,
	}

func player_snapshot(viewer_id: String) -> Dictionary:
	var live_combat_public_history_sha256 := ""
	if _combat_initialized:
		var live_combat_history_leak_count := _private_card_identity_leak_count({
			"combat_public_history": _combat_public_history,
		})
		if live_combat_history_leak_count > 0:
			_register_private_card_identity_rejection(
				live_combat_history_leak_count
			)
			return {}
		live_combat_public_history_sha256 = (
			PresentationReceiptIdentity.canonical_sha256(
				_combat_public_history
			)
		)
	var cached_snapshot := _v075_player_snapshot_cache_by_viewer.get(viewer_id, {}) as Dictionary
	if (
		int(cached_snapshot.get("generation", -1)) == _v075_snapshot_generation
		and bool(cached_snapshot.get("combat_initialized", false)) == (
			_combat_initialized
		)
		and str(cached_snapshot.get(
			"combat_public_history_sha256",
			""
		)) == live_combat_public_history_sha256
	):
		var cached := cached_snapshot.get("snapshot", {}) as Dictionary
		if not cached.is_empty():
			_refresh_v075_player_snapshot_fields(cached)
			return cached
	var snapshot := super.player_snapshot(viewer_id)
	if snapshot.is_empty():
		return {}
	snapshot["ruleset_id"] = V075_RULESET_ID
	snapshot["sample_mode_id"] = V075_SAMPLE_MODE_ID
	snapshot["save_notice"] = "V0.7.5 sample save/resume disabled"
	snapshot["special_actions"] = []
	# Project the authored window duration from the single RuntimeOwner.  UI
	# consumers may render this value, but must not invent or mutate a second
	# gameplay duration.
	snapshot["submission_seconds_total"] = (
		float(SUBMISSION_WINDOW_MSEC) / 1000.0
	)
	# The DBG projection remains authoritative for lifecycle history.  This
	# viewer-safe list tells the production hand renderer which accepted queue
	# bindings are now reserved in PENDING_PUBLIC_SUBMISSION, so the same card
	# cannot be painted as both a hand card and a public card.
	snapshot["pending_public_card_instance_ids"] = (
		_v075_pending_public_card_ids(viewer_id)
	)
	snapshot["v076_public_action_arrangement"] = (
		_v075_public_action_arrangement_projection(viewer_id)
	)
	if _combat_initialized:
		var private_facts := _combat_player_private_facts(
			viewer_id,
			snapshot.get("legal_actions", []) as Array
		)
		var authority := _combat_owner.call(
			"projection_authority_for_viewer",
			viewer_id,
			private_facts
		) as Dictionary
		var projection := _combat_projection_adapter.call(
			"project_for_viewer",
			authority,
			viewer_id
		) as Dictionary
		snapshot["v075_combat_projection"] = projection
		snapshot["combat_player_projection"] = projection.duplicate(true)
		var combat_public_history := _combat_public_history.duplicate(true)
		var history_leak_count := _private_card_identity_leak_count({
			"public_history": snapshot.get("public_history", []),
			"combat_public_history": combat_public_history,
		})
		if history_leak_count > 0:
			_register_private_card_identity_rejection(history_leak_count)
			return {}
		snapshot["combat_public_history"] = combat_public_history
	_v075_player_snapshot_cache_by_viewer[viewer_id] = {
		"generation": _v075_snapshot_generation,
		"combat_initialized": _combat_initialized,
		"combat_public_history_sha256": live_combat_public_history_sha256,
		"snapshot": snapshot,
	}
	_refresh_v075_player_snapshot_fields(snapshot)
	return snapshot


func _ai_legal_actions(actor_id: String) -> Array:
	var result: Array = []
	for option_variant in legal_card_actions(actor_id):
		var option := option_variant as Dictionary
		if str(option.get("action_domain", "facility")) in [
			"monster",
			"military",
		]:
			continue
		result.append({
			"card_instance_id": str(option.get("card_instance_id", "")),
			"card_definition_id": str(option.get(
				"card_definition_id",
				""
			)),
			"facility_type": str(option.get("facility_type", "")),
			"industry_id": str(option.get("industry_id", "")),
			"action_mode": str(option.get("facility_action_mode", "")),
			"target_slot_id": str(option.get("target_slot_id", "")),
			"region_id": str(option.get("target_region_id", "")),
		})
	return result


func _ai_own_cards(actor_id: String) -> Array:
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	var result: Array = []
	for card_variant in facts.get("hand", []) as Array:
		var card := card_variant as Dictionary
		if CardDefinitionsV075.card_domain(str(card.get(
			"card_type",
			""
		))) != "facility":
			continue
		result.append({
			"card_instance_id": str(card.get("instance_id", "")),
			"card_definition_id": str(card.get("definition_id", "")),
			"facility_type": str(card.get("card_type", "")),
			"industry_id": str(card.get("primary_color", "")),
			"rank": int(card.get("level", 1)),
		})
	return result


func ai_observation(actor_id: String) -> Dictionary:
	var observation := super.ai_observation(actor_id)
	if observation.is_empty() or not _combat_initialized:
		return observation
	var private_facts := _combat_ai_private_facts(actor_id)
	var public_facts := _combat_ai_public_facts()
	var candidates := _combat_ai_adapter.call(
		"enumerate_candidates",
		private_facts,
		public_facts
	) as Dictionary
	observation["ruleset_id"] = V075_RULESET_ID
	observation["combat_private_facts"] = private_facts
	observation["combat_public_facts"] = public_facts
	observation["combat_candidates"] = (
		candidates.get("candidates", []) as Array
	).duplicate(true)
	observation["monster_mode_capabilities"] = (
		candidates.get("monster_mode_capabilities", []) as Array
	).duplicate()
	observation["military_mission_capabilities"] = (
		candidates.get("military_mission_capabilities", []) as Array
	).duplicate()
	observation["combat_hidden_info_violation_count"] = int(
		candidates.get("hidden_info_violation_count", 0)
	)
	return observation


func debug_snapshot() -> Dictionary:
	var cached_snapshot := _v075_debug_snapshot_cache.get("snapshot", {}) as Dictionary
	if int(_v075_debug_snapshot_cache.get("generation", -1)) == _v075_snapshot_generation \
		and not cached_snapshot.is_empty():
		_refresh_v075_debug_snapshot_fields(cached_snapshot)
		return cached_snapshot
	var result := super.debug_snapshot()
	var combat_debug := (
		_combat_owner.call("debug_snapshot") as Dictionary
		if _combat_initialized and is_instance_valid(_combat_owner)
		else {}
	)
	var facility_integrity := _facility_effect_integrity_report(
		_processed_facility_damage_intents,
		_facility_effect_commit_witness,
		_facility_damage_bridge_state
	)
	var facility_effect_lifetime_violation_count := (
		_facility_effect_duplicate_commit_count
		+ _facility_effect_identity_collision_count
		+ _facility_effect_orphan_replay_count
	)
	var facility_effect_static_violation_count := int(
		facility_integrity.get("violation_count", 0)
	)
	var facility_effect_violation_count := (
		facility_effect_lifetime_violation_count
		+ facility_effect_static_violation_count
	)
	if not combat_debug.is_empty():
		combat_debug["combat_duplicate_effect_count"] = int(
			combat_debug.get("combat_duplicate_effect_count", 0)
		) + facility_effect_violation_count
		var effect_integrity := (
			combat_debug.get("combat_effect_integrity", {}) as Dictionary
		).duplicate(true)
		effect_integrity["outer_facility_attempt_count"] = (
			_facility_effect_attempt_count
		)
		effect_integrity["outer_facility_commit_witness_count"] = (
			_facility_effect_commit_witness.size()
		)
		effect_integrity["outer_facility_processed_count"] = int(
			facility_integrity.get("processed_count", 0)
		)
		effect_integrity["outer_facility_committed_witness_count"] = int(
			facility_integrity.get("committed_witness_count", 0)
		)
		effect_integrity["outer_facility_fizzled_witness_count"] = int(
			facility_integrity.get("fizzled_witness_count", 0)
		)
		effect_integrity["outer_facility_bridge_commit_count"] = int(
			facility_integrity.get("bridge_commit_count", 0)
		)
		effect_integrity["outer_facility_replay_count"] = (
			_facility_effect_replay_count
		)
		effect_integrity["outer_facility_duplicate_commit_count"] = (
			_facility_effect_duplicate_commit_count
		)
		effect_integrity["outer_facility_identity_collision_count"] = (
			_facility_effect_identity_collision_count
		)
		effect_integrity["outer_facility_orphan_replay_count"] = (
			_facility_effect_orphan_replay_count
		)
		effect_integrity["outer_facility_invalid_bridge_state_count"] = int(
			facility_integrity.get("invalid_bridge_state_count", 0)
		)
		effect_integrity["outer_facility_invalid_processed_entry_count"] = int(
			facility_integrity.get("invalid_processed_entry_count", 0)
		)
		effect_integrity["outer_facility_invalid_witness_count"] = int(
			facility_integrity.get("invalid_witness_count", 0)
		)
		effect_integrity["outer_facility_ledger_divergence_count"] = int(
			facility_integrity.get("ledger_divergence_count", 0)
		)
		effect_integrity["outer_facility_static_violation_count"] = (
			facility_effect_static_violation_count
		)
		effect_integrity["outer_facility_lifetime_violation_count"] = (
			facility_effect_lifetime_violation_count
		)
		effect_integrity["outer_facility_integrity_reason_code"] = str(
			facility_integrity.get("reason_code", "")
		)
		effect_integrity["outer_facility_violation_count"] = (
			facility_effect_violation_count
		)
		effect_integrity["violation_count"] = int(
			effect_integrity.get("violation_count", 0)
		) + facility_effect_violation_count
		effect_integrity["green"] = int(
			effect_integrity.get("violation_count", 0)
		) == 0
		combat_debug["combat_effect_integrity"] = effect_integrity
	result["ruleset_id"] = V075_RULESET_ID
	result["constitution_id"] = V075_CONSTITUTION_ID
	result["current_production_runtime_ruleset"] = V075_RULESET_ID
	result["playtest_pace_multiplier"] = _playtest_pace_multiplier
	# Read-only liveness witnesses for the production submission clock. These
	# values are owned by this RuntimeOwner; presentation consumers must never
	# mutate them or use them to close/resolve a window.
	result["authoritative_clock_msec"] = _clock_msec
	result["submission_opened_at_msec"] = _opened_at_msec
	result["submission_deadline_msec"] = _submission_deadline_msec
	result["submission_window_id"] = _submission_window_id()
	result["submission_started_clock_msec"] = _opened_at_msec
	result["submission_deadline_clock_msec"] = _submission_deadline_msec
	result["batch_id"] = _batch_id() if not _match_id.is_empty() else ""
	result["submission_seconds_total"] = float(SUBMISSION_WINDOW_MSEC) / 1000.0
	result["submission_seconds_remaining"] = submission_seconds_remaining()
	result["playtest_pace_control_mode_count"] = PLAYTEST_PACE_MULTIPLIERS.size()
	result["playtest_human_decision"] = human_decision_snapshot()
	result["combat"] = combat_debug
	result["facility_effect_integrity"] = facility_integrity
	result["combat_runtime_owner_count"] = int(
		combat_debug.get("combat_runtime_owner_count", 0)
	)
	result["combat_state_writer_count"] = int(
		combat_debug.get("combat_state_writer_count", 0)
	)
	result["combat_dual_authority_count"] = int(
		combat_debug.get("combat_dual_authority_count", 0)
	)
	result["v076_monster_production_adapter_bound"] = is_instance_valid(
		_v076_monster_production_adapter
	)
	result["v076_monster_production_commit_count"] = (
		_v076_monster_production_commit_count
	)
	result["v076_monster_production_duplicate_count"] = (
		_v076_monster_production_duplicate_count
	)
	result["v076_monster_production_collision_count"] = (
		_v076_monster_production_collision_count
	)
	result["v076_deck_lifecycle_receipt_count"] = (
		_v076_deck_lifecycle_receipt_count
	)
	result["v076_deck_lifecycle_receipt_identity_count"] = (
		_v076_deck_lifecycle_receipt_ids.size()
	)
	result["v076_deck_lifecycle_duplicate_count"] = (
		_v076_deck_lifecycle_duplicate_count
	)
	result["v076_deck_lifecycle_collision_count"] = (
		_v076_deck_lifecycle_collision_count
	)
	result["v076_deck_lifecycle_lineage_failure_count"] = (
		_v076_deck_lifecycle_lineage_failure_count
	)
	result["v076_track_presentation_receipt_count"] = (
		_v076_track_presentation_receipt_count
	)
	result["v076_last_track_presentation_receipt_id"] = (
		_v076_last_track_presentation_receipt_id
	)
	result["v075_production_monster_movement_writer_count"] = (
		0 if is_instance_valid(_v076_monster_production_adapter) else 1
	)
	result["v076_production_monster_movement_owner_count"] = (
		1 if is_instance_valid(_v076_monster_production_adapter) else 0
	)
	result["v076_production_monster_asset_quantity_count"] = 0
	result["v076_asset_consequence_projection_count"] = (
		_v076_asset_consequence_projection_count
	)
	result["v076_asset_consequence_projection_failure_count"] = (
		_v076_asset_consequence_projection_failure_count
	)
	result["v076_asset_consequence_duplicate_suppression_count"] = (
		_v076_asset_consequence_duplicate_suppression_count
	)
	result["v076_military_consequence_presentation_count"] = (
		_v076_military_consequence_presentation_count
	)
	result["v076_military_consequence_duplicate_count"] = (
		_v076_military_consequence_duplicate_count
	)
	result["v076_military_consequence_collision_count"] = (
		_v076_military_consequence_collision_count
	)
	result["v076_asset_quantity_owner_count"] = 1
	result["v076_asset_presentation_owner_count"] = 0
	result["combat_public_receipt_count"] = _combat_public_receipt_count
	result["presentation_source_sequence_authority"] = (
		"UPSTREAM_AUTHORITY_RECEIPT_OR_COMBAT_REVISION"
	)
	result["presentation_identity_rejection_count"] = (
		_presentation_identity_rejection_count
	)
	result["presentation_receipt_identity_schema"] = (
		PresentationReceiptIdentity.SCHEMA
	)
	result["presentation_identity_scope_model"] = (
		"MODEL_A_GLOBAL_UNIQUE_RECEIPT_ID_INCLUDES_AUDIENCE_SCOPE"
	)
	result["facility_combat_damage_receipt_count"] = (
		_combat_facility_damage_receipt_count
	)
	result["facility_combat_damage_fizzle_count"] = (
		_combat_facility_damage_fizzle_count
	)
	result["private_skill_submission_entry_count"] = (
		_private_skill_submission_entry_count
	)
	var telemetry_debug := _combat_telemetry_bridge.call(
		"debug_snapshot"
	) as Dictionary
	result["combat_telemetry"] = telemetry_debug
	result["combat_telemetry_gameplay_owner_count"] = int(
		telemetry_debug.get("gameplay_owner_count", -1)
	)
	result["combat_telemetry_rng_owner_count"] = int(
		telemetry_debug.get("rng_owner_count", -1)
	)
	result["combat_telemetry_world_mutation_count"] = int(
		telemetry_debug.get("world_mutation_count", -1)
	)
	result["combat_telemetry_hidden_field_count"] = int(
		telemetry_debug.get("stored_hidden_field_count", -1)
	)
	result["combat_presentation"] = (
		_combat_presentation_consumer.call("debug_snapshot") as Dictionary
		if is_instance_valid(_combat_presentation_consumer)
		else {}
	)
	result["facility_damage_bridge_receipt_count"] = int(
		(_facility_damage_bridge_state.get(
			"receipt_journal",
			{}
		) as Dictionary).size()
	)
	result["facility_damage_bridge_direct_write_count"] = int(
		_facility_damage_bridge_state.get(
			"combat_direct_facility_write_count",
			0
		)
	)
	result["monster_card_purchase_count"] = _combat_monster_purchase_count
	result["military_card_purchase_count"] = _combat_military_purchase_count
	result["first_monster_card_purchase_batch"] = (
		_combat_first_monster_purchase_batch
	)
	result["first_military_card_purchase_batch"] = (
		_combat_first_military_purchase_batch
	)
	result["ai_monster_private_skill_count"] = _combat_ai_private_skill_count
	result["ai_military_region_assault_count"] = _combat_ai_military_region_count
	result["ai_military_monster_assault_count"] = _combat_ai_military_monster_count
	result["ai_combat_invalid_target_count"] = _combat_ai_invalid_target_count
	result["ai_action_slot_limit"] = V075_AUTO_ACTION_LIMIT
	result["ai_public_action_receipt_count"] = _v075_ai_public_action_sequence
	result["ai_public_action_receipts"] = _v075_ai_public_action_by_actor.values().duplicate(true)
	result["ai_observation_count_by_actor"] = _v075_ai_observation_count_by_actor.duplicate(true)
	result["ai_observation_witness_sequence"] = (
		_v075_ai_observation_witness_sequence
	)
	result["ai_observation_witness_by_actor"] = (
		_v075_ai_observation_witness_by_actor.duplicate(true)
	)
	result["v076_last_asset_consequence_witness"] = (
		_v076_last_asset_consequence_witness.duplicate(true)
	)
	result["ai_explicit_pass_count"] = _v075_ai_public_action_by_actor.values().filter(
		func(value: Variant) -> bool:
			return value is Dictionary and str((value as Dictionary).get("status", "")) == "PASS"
	).size()
	result["special_support_placeholder_count"] = 0
	result["military_guard_task_count"] = 0
	result["military_bound_action_count"] = 0
	result["old_monster_controller_production_reachable_count"] = 0
	result["old_military_controller_production_reachable_count"] = 0
	result["cutover_domain_count"] = V075_CUTOVER_DOMAIN_COUNT
	result["connected_domain_count"] = (
		V075_CUTOVER_DOMAIN_COUNT if _combat_initialized else 0
	)
	var acquisition_policy := v075_track_acquisition_policy_snapshot()
	result["track_acquisition_policy"] = acquisition_policy
	result["track_acquisition_policy_id"] = (
		V075_TRACK_ACQUISITION_POLICY_ID
	)
	result["track_acquisition_hook_count"] = int(
		acquisition_policy.get("hook_count", 0)
	)
	result["track_acquisition_no_mutation_violation_count"] = int(
		acquisition_policy.get("no_mutation_violation_count", 0)
	)
	result["submission_transaction_rollback_count"] = (
		_v075_submission_rollback_count
	)
	result["public_card_identity_rejection_count"] = (
		_v075_public_card_identity_rejection_count
	)
	result["new_game_transaction_stage"] = _new_game_transaction_stage
	result["new_game_transaction_in_progress"] = (
		_new_game_transaction_stage != "idle"
	)
	result["pending_initialization_rollback"] = (
		_new_game_transaction_stage in [
			"prepare",
			"owner_initialize",
			"owner_initialized",
			"owner_activated",
			"publication_sealed",
			"publication_finalized",
		]
	)
	result["new_game_publication_count"] = _new_game_publication_count
	result["new_game_abort_count"] = _new_game_abort_count
	result["new_game_cleanup_failure_count"] = (
		_new_game_cleanup_failure_count
	)
	_v075_debug_snapshot_cache = {
		"generation": _v075_snapshot_generation,
		"snapshot": result,
	}
	_refresh_v075_debug_snapshot_fields(result)
	return result


func _invalidate_v075_snapshot_caches() -> void:
	_v075_snapshot_generation += 1
	_v075_player_snapshot_cache_by_viewer = {}
	_invalidate_v075_debug_snapshot_cache()


func _invalidate_v075_debug_snapshot_cache() -> void:
	_v075_debug_snapshot_cache = {}


func _reject_action(reason_code: String) -> Dictionary:
	# Rejections update inherited audit counters without publishing a player
	# projection. Keep the cached debug observer fail-closed at that boundary.
	_invalidate_v075_debug_snapshot_cache()
	return super._reject_action(reason_code)


func _fail(reason_code: String, detail: Dictionary) -> Dictionary:
	# The fault signal is observed through both local and debug snapshots.
	# Invalidate both before emission so a cached active phase cannot hide failed.
	_invalidate_v075_snapshot_caches()
	return super._fail(reason_code, detail)


func _refresh_v075_player_snapshot_fields(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	snapshot["submission_seconds_total"] = float(SUBMISSION_WINDOW_MSEC) / 1000.0
	snapshot["submission_window_id"] = _submission_window_id()
	snapshot["submission_started_clock_msec"] = _opened_at_msec
	snapshot["submission_deadline_clock_msec"] = _submission_deadline_msec
	snapshot["batch_id"] = _batch_id() if not _match_id.is_empty() else ""
	if snapshot.has("submission_seconds_remaining"):
		snapshot["submission_seconds_remaining"] = submission_seconds_remaining()


func _refresh_v075_debug_snapshot_fields(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	snapshot["authoritative_clock_msec"] = _clock_msec
	snapshot["submission_opened_at_msec"] = _opened_at_msec
	snapshot["submission_deadline_msec"] = _submission_deadline_msec
	snapshot["submission_window_id"] = _submission_window_id()
	snapshot["submission_started_clock_msec"] = _opened_at_msec
	snapshot["submission_deadline_clock_msec"] = _submission_deadline_msec
	snapshot["batch_id"] = _batch_id() if not _match_id.is_empty() else ""
	snapshot["submission_seconds_total"] = float(SUBMISSION_WINDOW_MSEC) / 1000.0
	snapshot["submission_seconds_remaining"] = submission_seconds_remaining()
	snapshot["playtest_pace_multiplier"] = _playtest_pace_multiplier
	# Fail-closed submission rollback is state-neutral and does not publish a
	# new player projection, but its audit counter must never remain cached.
	snapshot["submission_transaction_rollback_count"] = (
		_v075_submission_rollback_count
	)
	snapshot["ai_observation_witness_sequence"] = (
		_v075_ai_observation_witness_sequence
	)
	snapshot["ai_observation_witness_by_actor"] = (
		_v075_ai_observation_witness_by_actor.duplicate(true)
	)
	snapshot["v076_last_asset_consequence_witness"] = (
		_v076_last_asset_consequence_witness.duplicate(true)
	)
	snapshot["facility_combat_damage_receipt_count"] = (
		_combat_facility_damage_receipt_count
	)
	snapshot["facility_combat_damage_fizzle_count"] = (
		_combat_facility_damage_fizzle_count
	)
	snapshot["facility_damage_bridge_receipt_count"] = int(
		(_facility_damage_bridge_state.get(
			"receipt_journal",
			{}
		) as Dictionary).size()
	)
	snapshot["facility_damage_bridge_direct_write_count"] = int(
		_facility_damage_bridge_state.get(
			"combat_direct_facility_write_count",
			0
		)
	)
	var human_decision := snapshot.get("playtest_human_decision", {}) as Dictionary
	if not human_decision.is_empty():
		human_decision["match_started"] = not _match_id.is_empty()
		human_decision["phase"] = _phase
		human_decision["decision_required"] = (
			not bool(_locked_by_player.get(_local_player_id, false))
			if not _match_id.is_empty() and _phase == "submission"
			else (
				not bool(_maintenance_done.get(_local_player_id, false))
				if not _match_id.is_empty() and _phase == "maintenance"
				else false
			)
		)
		human_decision["terminal"] = _phase in ["settled", "failed"]
		snapshot["playtest_human_decision"] = human_decision


func _submission_window_id() -> String:
	if _match_id.is_empty() or _batch_number <= 0:
		return ""
	return "window.%s.%04d.%d" % [_match_id, _batch_number, _opened_at_msec]


func _emit_local_state() -> void:
	_invalidate_v075_snapshot_caches()
	super._emit_local_state()


func v075_track_acquisition_policy_snapshot() -> Dictionary:
	var registry_contract := CardDefinitionsV075.registry_contract()
	return {
		"schema": "V075TrackAcquisitionPolicyDebugV1",
		"ruleset_id": V075_RULESET_ID,
		"policy_id": V075_TRACK_ACQUISITION_POLICY_ID,
		"typed_ai_hook": (
			"V075CombatAIAdapter.choose_track_acquisition"
		),
		"owner_private_input_fields": [
			"own_segment_items",
			"available_unreserved_assets",
		],
		"local_visible_capacity": V075_CARD_CAPACITY,
		"facility_economy_dominant": true,
		"combat_acquisition_period": V075_COMBAT_ACQUISITION_PERIOD,
		"combat_acquisition_max_per_period": (
			V075_COMBAT_ACQUISITION_MAX_PER_PERIOD
		),
		"initial_facility_acquisitions_before_combat": (
			V075_INITIAL_FACILITY_ACQUISITIONS_BEFORE_COMBAT
		),
		"facility_acquisitions_between_combat": (
			V075_FACILITY_ACQUISITIONS_BETWEEN_COMBAT
		),
		"normal_subtype_weights_basis_points": (
			registry_contract.get(
				"normal_subtype_weights_basis_points",
				{}
			) as Dictionary
		).duplicate(true),
		"outer_normal_card_ratio_basis_points": int(
			registry_contract.get(
				"outer_normal_card_ratio_basis_points",
				0
			)
		),
		"outer_commodity_card_ratio_basis_points": int(
			registry_contract.get(
				"outer_commodity_card_ratio_basis_points",
				0
			)
		),
		"track_refill_mode_id": V075_TRACK_REFILL_MODE_ID,
		"track_slow_sushi_motion": V075_TRACK_SLOW_SUSHI_MOTION,
		"track_immediate_refill_on_acquisition": (
			V075_TRACK_IMMEDIATE_REFILL_ON_ACQUISITION
		),
		"hook_count": _v075_acquisition_hook_count,
		"opportunity_count": _v075_counter_total(
			_v075_acquisition_opportunities
		),
		"facility_acquisition_count": _v075_counter_total(
			_v075_acquisition_facility_count
		),
		"monster_acquisition_count": _v075_counter_total(
			_v075_acquisition_monster_count
		),
		"military_acquisition_count": _v075_counter_total(
			_v075_acquisition_military_count
		),
		"combat_acquisition_count": (
			_v075_counter_total(_v075_acquisition_monster_count)
			+ _v075_counter_total(_v075_acquisition_military_count)
		),
		"deferred_combat_opportunity_count": _v075_counter_total(
			_v075_acquisition_deferred_count
		),
		"rejection_count": _v075_acquisition_rejection_count,
		"no_mutation_violation_count": (
			_v075_acquisition_no_mutation_violation_count
		),
		"track_direct_write_count": 0,
		"card_injection_count": 0,
		"asset_injection_count": 0,
		"target_injection_count": 0,
		"immediate_authoritative_refill_count": 0,
		"supply_cursor_delta_on_acquisition": 0,
		"supply_instance_sequence_delta_on_acquisition": 0,
		"supply_rng_draw_delta_on_acquisition": 0,
	}


func _v075_counter_total(counter: Dictionary) -> int:
	var total := 0
	for value_variant in counter.values():
		total += int(value_variant)
	return total


func _reset_runtime() -> void:
	_v076_world_time_enabled = false
	_v076_time_kernel = null
	_v076_last_committed_tick = 0
	var reset_new_game_observers := (
		_new_game_transaction_stage == "idle"
	)
	super._reset_runtime()
	_combat_initialized = false
	_combat_autonomy_completed_batch_id = ""
	_combat_public_receipt_count = 0
	_combat_facility_damage_receipt_count = 0
	_combat_facility_damage_fizzle_count = 0
	_combat_private_skill_request_count = 0
	_private_skill_submission_entry_count = 0
	_combat_monster_purchase_count = 0
	_combat_military_purchase_count = 0
	_combat_first_monster_purchase_batch = -1
	_combat_first_military_purchase_batch = -1
	_combat_ai_private_skill_count = 0
	_combat_ai_military_region_count = 0
	_combat_ai_military_monster_count = 0
	_combat_ai_invalid_target_count = 0
	_processed_facility_damage_intents = {}
	_facility_effect_commit_witness = {}
	_facility_effect_attempt_count = 0
	_facility_effect_replay_count = 0
	_facility_effect_duplicate_commit_count = 0
	_facility_effect_identity_collision_count = 0
	_facility_effect_orphan_replay_count = 0
	_facility_damage_bridge_state = {}
	if reset_new_game_observers:
		_reset_new_game_observers()
	_combat_public_history = []
	_combat_request_sequence = 0
	_presentation_identity_rejection_count = 0
	_v075_acquisition_opportunities = {}
	_v075_acquisition_facility_count = {}
	_v075_acquisition_monster_count = {}
	_v075_acquisition_military_count = {}
	_v075_acquisition_deferred_count = {}
	_v075_acquisition_last_domain = {}
	_v075_acquisition_facility_since_combat = {}
	_v075_acquisition_last_combat_opportunity = {}
	_v075_acquisition_hook_count = 0
	_v075_acquisition_rejection_count = 0
	_v075_acquisition_no_mutation_violation_count = 0
	_v075_submission_rollback_count = 0
	_v075_public_card_identity_rejection_count = 0
	_v075_public_facility_slots_cache = []
	_v075_ai_public_action_by_actor = {}
	_v075_ai_observation_count_by_actor = {}
	_v075_ai_observation_witness_by_actor = {}
	_v075_ai_observation_witness_sequence = 0
	_v075_ai_public_action_sequence = 0
	# A deferred projection flush belongs to the current runtime generation;
	# clear its scheduling guard whenever a new game/reset starts so a timer
	# from the previous generation cannot suppress the first new handoff.
	_v076_projection_flush_scheduled = false
	_v076_last_track_advance_msec = -1
	_v076_last_track_advance_sequence = -1
	_v076_track_presentation_receipt_count = 0
	_v076_last_track_presentation_receipt_id = ""
	_v076_production_asset_reservations = {}
	_v076_last_asset_consequence_witness = {}
	_v076_production_military_submission_by_uid = {}
	_v076_military_consequence_fingerprint_by_id = {}
	_v076_asset_consequence_projection_count = 0
	_v076_asset_consequence_projection_failure_count = 0
	_v076_asset_consequence_duplicate_suppression_count = 0
	_v076_military_consequence_presentation_count = 0
	_v076_military_consequence_duplicate_count = 0
	_v076_military_consequence_collision_count = 0
	_v076_monster_production_receipt_fingerprint_by_id = {}
	_v076_monster_production_commit_count = 0
	_v076_monster_production_duplicate_count = 0
	_v076_monster_production_collision_count = 0
	_v076_deck_lifecycle_receipt_count = 0
	_v076_deck_lifecycle_receipt_ids = {}
	_v076_deck_lifecycle_duplicate_count = 0
	_v076_deck_lifecycle_collision_count = 0
	_v076_deck_lifecycle_lineage_failure_count = 0
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()


func _begin_batch() -> void:
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	_v075_ai_public_action_by_actor = {}
	_v075_ai_observation_count_by_actor = {}
	# Session-level observation witnesses deliberately survive batch rollover.
	_v075_ai_public_action_sequence = 0
	super._begin_batch()
	if _combat_initialized and _phase != "failed":
		var result := _begin_combat_batch()
		if not bool(result.get("accepted", false)):
			_fail("combat_batch_start_failed", result)
			return
		_emit_local_state()


func _clear_v075_submission_caches() -> void:
	_v075_submission_legal_actions_cache = {}
	_v075_submission_card_cache = {}


func _v075_track_projection(actor_id: String) -> Dictionary:
	if _phase == "submission" and _v075_track_projection_cache.has(actor_id):
		return (
			_v075_track_projection_cache.get(actor_id, {}) as Dictionary
		).duplicate(true)
	if _track_core == null:
		return {}
	var projection := _track_core.call(
		"player_projection_v1",
		actor_id
	) as Dictionary
	if _phase == "submission" and not projection.is_empty():
		_v075_track_projection_cache[actor_id] = projection.duplicate(true)
	return projection


func _clear_v075_track_projection_cache() -> void:
	_v075_track_projection_cache = {}


func set_track_stance(
	actor_id: String,
	increase_color: String,
	decrease_color: String
) -> Dictionary:
	var result := super.set_track_stance(
		actor_id,
		increase_color,
		decrease_color
	)
	if bool(result.get("accepted", false)):
		_clear_v075_track_projection_cache()
	return result


func _complete_batch_resolution() -> void:
	var local_before := (
		_dbg_projection(_local_player_id).get("facts", {}) as Dictionary
	).duplicate(true)
	if _combat_initialized and _combat_autonomy_completed_batch_id != _batch_id():
		var completed := _resolve_combat_maintenance()
		if not bool(completed.get("accepted", false)):
			_fail("combat_maintenance_failed", completed)
			return
		_combat_autonomy_completed_batch_id = _batch_id()
	var was_coalesced := _projection_emit_coalesced
	if _v076_world_time_enabled:
		_projection_emit_coalesced = true
	super._complete_batch_resolution()
	if _v076_world_time_enabled and _phase == "maintenance":
		if not _v076_close_phase("resolved") or not _v076_enter_phase("maintenance"):
			_projection_emit_coalesced = was_coalesced
			return
	_projection_emit_coalesced = was_coalesced
	if _projection_emit_pending and not _projection_emit_coalesced:
		_projection_emit_pending = false
		_emit_local_state()
	if _phase == "failed":
		return
	var local_after := (
		_dbg_projection(_local_player_id).get("facts", {}) as Dictionary
	).duplicate(true)
	var dbg := _dbg_by_player.get(_local_player_id) as RefCounted
	if dbg == null or not dbg.has_method("core_authority_snapshot"):
		return
	var authority := dbg.call("core_authority_snapshot") as Dictionary
	var state := authority.get("state", {}) as Dictionary
	var request_id := "intent.dbg.complete.%s.%d" % [
		_local_player_id,
		_batch_number,
	]
	var source_receipt := (
		(state.get("receipt_journal", {}) as Dictionary).get(
			request_id,
			{}
		) as Dictionary
	).duplicate(true)
	if not bool(source_receipt.get("success", false)):
		return
	if int(source_receipt.get("reshuffle_count", 0)) > 0:
		_v076_emit_deck_lifecycle_receipt(
			_v076_build_deck_lifecycle_receipt(
				"DECK_SHUFFLE",
				source_receipt,
				{
					"source_zone": "discard",
					"target_zone": "draw_pile",
					"discard_count_before": int(local_before.get(
						"discard_count", 0
					)),
					"draw_pile_count_before": int(local_before.get(
						"draw_pile_count", 0
					)),
					"before_zone_counts": _v076_card_zone_counts(local_before),
					"after_zone_counts": _v076_card_zone_counts(local_after),
				}
			)
		)
	var refill_count := int(source_receipt.get("refill_count", 0))
	if refill_count > 0:
		var before_ids: Dictionary = {}
		for card_variant in local_before.get("hand", []) as Array:
			if card_variant is Dictionary:
				before_ids[str((card_variant as Dictionary).get(
					"instance_id", ""
				))] = true
		var drawn_cards: Array[Dictionary] = []
		for card_variant in local_after.get("hand", []) as Array:
			if not (card_variant is Dictionary):
				continue
			var card := card_variant as Dictionary
			var instance_id := str(card.get("instance_id", ""))
			if not instance_id.is_empty() and not before_ids.has(instance_id):
				drawn_cards.append(_v076_card_lifecycle_projection(card))
		_v076_emit_deck_lifecycle_receipt(
			_v076_build_deck_lifecycle_receipt(
				"CARD_DRAW",
				source_receipt,
				{
					"source_zone": "draw_pile",
					"target_zone": "hand",
					"drawn_card_projections": drawn_cards,
					"drawn_card_count": refill_count,
					"projection_card_count": drawn_cards.size(),
					"before_zone_counts": _v076_card_zone_counts(local_before),
					"after_zone_counts": _v076_card_zone_counts(local_after),
				}
			)
		)


func _v076_build_deck_lifecycle_receipt(
	event_kind: String,
	source_receipt: Dictionary,
	additional: Dictionary = {}
) -> Dictionary:
	var source_receipt_id := str(source_receipt.get(
		"receipt_id",
		source_receipt.get("request_id", "")
	)).strip_edges()
	var source_fingerprint := str(source_receipt.get(
		"receipt_fingerprint",
		""
	)).strip_edges()
	var source_authority_sequence := int(source_receipt.get(
		"result_revision",
		source_receipt.get("revision_after", -1)
	))
	var receipt_kind := {
		"CARD_ACQUIRE": "card_intake_receipt",
		"DECK_SHUFFLE": "deck_shuffle_receipt",
		"CARD_DRAW": "card_draw_receipt",
		"CARD_DISCARD": "card_discard_receipt",
	}.get(event_kind, "") as String
	if (
		source_receipt_id.is_empty()
		or not PresentationReceiptIdentity.valid_sha256(source_fingerprint)
		or source_authority_sequence < 0
		or receipt_kind.is_empty()
	):
		_v076_deck_lifecycle_lineage_failure_count += 1
		return {}
	var presentation_ordinal := 1 if event_kind == "CARD_DRAW" else 0
	var presentation_identity := PresentationReceiptIdentity.canonical_sha256({
		"domain": "v076.owner_private.card_lifecycle.presentation.v1",
		"source_receipt_id": source_receipt_id,
		"source_authority_sequence": source_authority_sequence,
		"event_kind": event_kind,
		"presentation_ordinal": presentation_ordinal,
		"owner_player_id": _local_player_id,
		"match_id": _match_id,
	})
	var presentation_receipt_id := (
		"presentation.card_lifecycle.%s" % presentation_identity
	)
	var receipt := {
		"schema": "V076OwnerPrivateCardLifecyclePresentationReceiptV1",
		"schema_version": 1,
		"accepted": true,
		"receipt_scope": "owner_private",
		"privacy_class": "CURRENT_PLAYER",
		"current_player_authorized": true,
		"event_kind": event_kind,
		"cue_id": event_kind,
		"receipt_kind": receipt_kind,
		"presentation_receipt_id": presentation_receipt_id,
		"receipt_id": presentation_receipt_id,
		"owner_player_id": _local_player_id,
		"ruleset_id": V075_RULESET_ID,
		"batch_id": _batch_id(),
		"source_receipt_id": source_receipt_id,
		"source_receipt_fingerprint": source_fingerprint,
		"source_authority_sequence": source_authority_sequence,
		"presentation_ordinal": presentation_ordinal,
		"source_authority_receipt_id": str(source_receipt.get(
			"request_id", source_receipt_id
		)),
		"source_authority_receipt_fingerprint": source_fingerprint,
		"source_revision_before": int(source_receipt.get(
			"revision_before", -1
		)),
		"source_revision_after": int(source_receipt.get(
			"revision_after", -1
		)),
		"draw_pile_count": int(source_receipt.get("draw_pile_count", 0)),
		"discard_count": int(source_receipt.get("discard_count", 0)),
		"hand_count": int(source_receipt.get("hand_count", 0)),
		"reshuffle_count": int(source_receipt.get("reshuffle_count", 0)),
		"refill_count": int(source_receipt.get("refill_count", 0)),
		"authority_sequence_delta": 0,
		"presentation_rng_draw_delta": 0,
		"presentation_deck_order_mutation_count": 0,
		"presentation_card_zone_mutation_count": 0,
	}
	for key_variant in additional.keys():
		receipt[key_variant] = additional.get(key_variant)
	receipt["receipt_fingerprint"] = (
		PresentationReceiptIdentity.canonical_sha256(receipt)
	)
	return receipt


func _v076_emit_deck_lifecycle_receipt(receipt: Dictionary) -> void:
	var receipt_id := str(receipt.get("receipt_id", ""))
	var fingerprint := str(receipt.get("receipt_fingerprint", ""))
	if (
		receipt_id.is_empty()
		or not PresentationReceiptIdentity.valid_sha256(fingerprint)
		or str(receipt.get("owner_player_id", "")) != _local_player_id
		or str(receipt.get("receipt_scope", "")) != "owner_private"
	):
		_v076_deck_lifecycle_lineage_failure_count += 1
		return
	if _v076_deck_lifecycle_receipt_ids.has(receipt_id):
		if str(_v076_deck_lifecycle_receipt_ids.get(receipt_id, "")) == fingerprint:
			_v076_deck_lifecycle_duplicate_count += 1
			return
		_v076_deck_lifecycle_collision_count += 1
		push_error("V076 deck lifecycle receipt identity collision")
		return
	_v076_deck_lifecycle_receipt_ids[receipt_id] = fingerprint
	_v076_deck_lifecycle_receipt_count += 1
	deck_lifecycle_presentation_receipt_ready.emit(receipt.duplicate(true))


func _commit_victory() -> void:
	if _combat_initialized:
		var pending := _combat_owner.call(
			"set_phase",
			"victory_pending"
		) as Dictionary
		if not bool(pending.get("accepted", false)):
			_fail("combat_victory_pending_rejected", pending)
			return
	super._commit_victory()
	if _combat_initialized and _phase == "settled":
		var settled := _combat_owner.call(
			"set_phase",
			"final_settlement"
		) as Dictionary
		if not bool(settled.get("accepted", false)):
			_fail("combat_final_settlement_rejected", settled)


func _apply_geometric_solar(
	sun_direction: Vector3,
	refresh_facilities: bool
) -> void:
	if (
		refresh_facilities
		and bool(PublicActionBatchCore.validation_report(
			_facility_state
		).get("valid", false))
	):
		var batch_state := _facility_state.duplicate(true)
		_facility_state = PublicActionBatchCore.facility_substate(batch_state)
		super._apply_geometric_solar(sun_direction, refresh_facilities)
		if _phase == "failed":
			return
		var replaced := PublicActionBatchCore.replace_facility_substate(
			batch_state,
			_facility_state
		)
		if replaced.is_empty():
			_fail("warehouse_solar_public_batch_replace_failed", {})
			return
		_facility_state = replaced
		_sync_facility_slots()
		return
	super._apply_geometric_solar(sun_direction, refresh_facilities)


func _facility_resolve_next(state: Dictionary) -> Dictionary:
	var pending_action := _pending_facility_action(state)
	var outcome := PublicActionBatchCore.resolve_next(state)
	if (
		str(pending_action.get("action_domain", "facility")) == "facility"
		and str(pending_action.get("facility_type", "")) == "warehouse"
		and bool(outcome.get("accepted", false))
	):
		var receipt := outcome.get("receipt", {}) as Dictionary
		_warehouse_card_play_count += 1
		if str(receipt.get("outcome_id", "")) == "facility_action_fizzled":
			_warehouse_contention_fizzle_count += 1
		else:
			var mode := str(receipt.get("facility_action_mode", ""))
			if _warehouse_action_mode_counts.has(mode):
				_warehouse_action_mode_counts[mode] = int(
					_warehouse_action_mode_counts.get(mode, 0)
				) + 1
	return outcome


func _facility_player_projection(
	state: Dictionary,
	viewer_id: String
) -> Dictionary:
	return PublicActionBatchCore.player_projection(state, viewer_id)


func _facility_ai_observation(
	state: Dictionary,
	viewer_id: String
) -> Dictionary:
	return PublicActionBatchCore.ai_observation(state, viewer_id)


func _facility_validation_report(state: Dictionary) -> Dictionary:
	return PublicActionBatchCore.validation_report(state)


# Viewer-scoped, presentation-only projection for the public action table.
# During submission the authoritative local queues are still private.  We
# therefore publish only anonymous pending entries, with the current viewer's
# own card face/target summary attached to their own rows.  Once the batch is
# locked, the frozen anonymous queue and its resolution cursor come from the
# existing PublicActionBatchCore owner.  No actor id, seat, private instance id,
# hidden order, or target binding crosses this boundary.
func _v075_pending_public_card_ids(viewer_id: String) -> Array[String]:
	var result: Array[String] = []
	for binding_variant in _queued_by_player.get(viewer_id, []) as Array:
		if not (binding_variant is Dictionary):
			continue
		var card_id := str((binding_variant as Dictionary).get(
			"card_instance_id",
			""
		))
		if not card_id.is_empty() and not result.has(card_id):
			result.append(card_id)
	return result


func _v075_public_action_arrangement_projection(viewer_id: String) -> Dictionary:
	var entries: Array = []
	if _phase == "submission":
		# Match PublicActionBatchCore's authority queue: round-robin local
		# action index, then the existing fixed player order. This keeps the
		# pending presentation identical to the order that will be locked.
		for local_action_index in range(V075_AUTO_ACTION_LIMIT):
			for actor_id in _player_ids:
				var queue_variant: Variant = _queued_by_player.get(actor_id, [])
				if not (queue_variant is Array):
					continue
				var queue := queue_variant as Array
				if local_action_index >= queue.size():
					continue
				var binding_variant: Variant = queue[local_action_index]
				if not (binding_variant is Dictionary):
					continue
				var binding := binding_variant as Dictionary
				var action_id := str(binding.get("action_id", ""))
				if action_id.is_empty():
					continue
				var local_owner := actor_id == viewer_id
				var domain := str(binding.get("action_domain", "facility"))
				# Monster, military and other Private Direct Action submissions
				# never enter this public card table.
				if domain != "facility":
					continue
				var seat_index := _player_ids.find(actor_id)
				var row := _v075_arrangement_entry_base(
					"pending.%s" % action_id.sha256_text().left(16),
					"pending",
					domain,
					-1
				)
				row["owner_hint"] = "你" if local_owner else "匿名"
				row["seat_label"] = "你" if local_owner else "AI玩家 %d" % maxi(1, seat_index)
				row["card_face_mode"] = "face" if local_owner else "back"
				row["projection_role"] = "public_pending_card"
				row["authority_zone"] = "pending_public_submission"
				row["public_batch_entry"] = true
				row["public_card_face_projection"] = true
				row["source_receipt"] = "queue.%s" % action_id.sha256_text().left(16)
				row["presentation_correlation_id"] = (
					"public.card.%s" % action_id.sha256_text().left(20)
				)
				row["source_anchor"] = "local_hand" if local_owner else "ai_seat_%02d" % maxi(1, seat_index)
				row["label"] = (
					_v075_arrangement_card_label(
						str(binding.get("card_definition_id", "")),
						domain
					)
					if local_owner
					else "匿名行动"
				)
				row["viewer_owned"] = local_owner
				if local_owner:
					row["card_instance_id"] = str(binding.get("card_instance_id", ""))
					row["card_definition_id"] = str(
						binding.get("card_definition_id", "")
					)
					row["detail"] = _v075_arrangement_target_detail(binding)
				entries.append(row)
		# Keep the authority's player/queue order. Presentation hashes are
		# correlation identities only and must never reorder the public batch.
	else:
		var public_state := _facility_state
		var public_projection := PublicActionBatchCore.public_projection(
			public_state
		)
		var public_queue := public_projection.get(
			"anonymous_global_queue",
			[]
		) as Array
		var authority_queue := public_state.get("authority_queue", []) as Array
		var cursor := int(public_state.get("resolution_cursor", 0))
		for index in range(public_queue.size()):
			var public_entry := public_queue[index] as Dictionary
			var authority_entry := (
				authority_queue[index] as Dictionary
				if index < authority_queue.size()
				else {}
			)
			var action := authority_entry.get("action", {}) as Dictionary
			var actor_id := str(authority_entry.get("actor_id", ""))
			var local_owner := actor_id == viewer_id
			var domain := str(public_entry.get(
				"action_domain",
				authority_entry.get("action_domain", "facility")
			))
			if domain != "facility":
				continue
			var status := str(public_entry.get("resolution_status", "pending"))
			var lane := "history" if status == "resolved" else "queue"
			if status != "resolved" and index == cursor:
				lane = "active"
			elif status != "resolved" and index > cursor:
				lane = "next"
			var row := _v075_arrangement_entry_base(
				str(public_entry.get("anonymous_action_id", "")),
				lane,
				domain,
				index
			)
			row["owner_hint"] = "你" if local_owner else "匿名"
			row["seat_label"] = "你" if local_owner else "AI玩家 %d" % maxi(1, _player_ids.find(actor_id))
			row["card_face_mode"] = "face" if local_owner else "back"
			row["projection_role"] = "public_batch_card"
			row["authority_zone"] = "public_batch"
			row["public_batch_entry"] = true
			row["public_card_face_projection"] = true
			row["source_receipt"] = str(public_entry.get(
				"anonymous_action_id",
				"public.%06d" % index
			))
			row["presentation_correlation_id"] = (
				"public.card.%s" % str(
					authority_entry.get("action_id", "")
				).sha256_text().left(20)
			)
			row["source_anchor"] = "local_hand" if local_owner else "ai_seat_%02d" % maxi(1, _player_ids.find(actor_id))
			row["label"] = (
				_v075_arrangement_card_label(
					str(action.get("source_card_definition_id", "")),
					domain
				)
				if local_owner
				else _v075_arrangement_domain_label(domain)
			)
			row["viewer_owned"] = local_owner
			row["resolution_status"] = status
			if local_owner:
				row["card_instance_id"] = str(action.get("source_card_instance_id", ""))
				row["card_definition_id"] = str(
					action.get("source_card_definition_id", "")
				)
				row["detail"] = _v075_arrangement_target_detail(action)
			entries.append(row)
	# Public-safe AI receipts make a silent private/empty branch observable.  A
	# queued facility card is already represented above; PASS remains a feed row
	# and never pretends to be a card instance.
	for ai_row_variant in _v075_ai_public_action_by_actor.values():
		if not (ai_row_variant is Dictionary):
			continue
		var ai_row := ai_row_variant as Dictionary
		var ai_entry_id := "ai:%s" % str(ai_row.get("receipt_id", ""))
		var already_present := false
		for existing_variant in entries:
			if existing_variant is Dictionary and str((existing_variant as Dictionary).get("source_anchor", "")) == str(ai_row.get("source_anchor", "")):
				already_present = true
				break
		if already_present:
			continue
		# The authority marks a facility action as public_card before the frozen
		# batch projection is visible.  Preserve that public fact as a legal card
		# back if the queue snapshot is between edges; this is a presentation
		# consumer of the existing receipt, never a second queue or card owner.
		if bool(ai_row.get("public_card", false)):
			entries.append({
				"id": ai_entry_id,
				"resolution_id": -1,
				"lane": "queue",
				"kind": "public_card",
				"state": "QUEUED",
				"active": true,
				"action_domain": "facility",
				"label": "一张匿名公开牌",
				"owner_hint": str(ai_row.get("actor_label", "匿名玩家")),
				"seat_label": str(ai_row.get("actor_label", "匿名玩家")),
				"card_face_mode": "back",
				"projection_role": "public_card_receipt",
				"authority_zone": "public_batch",
				"public_batch_entry": true,
				"public_card_face_projection": true,
				"source_receipt": str(ai_row.get("receipt_id", "")),
				"presentation_correlation_id": "public.card.%s" % str(
					ai_row.get("receipt_id", "")
				).sha256_text().left(20),
				"source_anchor": str(ai_row.get("source_anchor", "")),
				"detail": "匿名牌已进入公开排列 · 等待公开结算",
				"summary": "公开牌背",
				"tooltip": "%s：公开牌已进入排列。" % str(
					ai_row.get("actor_label", "匿名玩家")
				),
				"badges": ["PUBLIC", "QUEUED"],
				"accent": "#55d6bc",
			})
			continue
		# Private Direct Action and PASS remain visible only through Action Feed;
		# do not fabricate a card-table row for either branch.
		if str(ai_row.get("status", "")) != "PASS":
			continue
		continue
	var private_direct_action_entry_count := (
		_v075_private_direct_action_entry_count(entries)
	)
	return {
		"schema": "V076PublicActionArrangementProjectionV1",
		"ruleset_id": V075_RULESET_ID,
		"viewer_id": viewer_id,
		"batch_id": _batch_id() if not _match_id.is_empty() else "",
		"phase": _phase,
		"revision": _facility_authority_revision(),
		"entries": entries,
		"privacy_scope": "viewer_scoped_public_plus_own_submission",
		"hidden_order_disclosed": false,
		"actor_id_disclosed": false,
		"private_queue_disclosed": false,
		"private_direct_action_entry_count": private_direct_action_entry_count,
		"public_card_face_mode": "viewer_face_ai_card_back",
		"pending_public_card_instance_ids": _v075_pending_public_card_ids(viewer_id),
		"ai_public_action_receipts": _v075_ai_public_action_by_actor.values().duplicate(true),
		"ai_observation_count": _v075_ai_observation_count_by_actor.values().duplicate(true),
		"track_phase": _phase,
		"handoff_sequence": int((_track_core.call("player_projection_v1", viewer_id).get("public_facts", {}) as Dictionary).get("scroll_sequence", 0)) if _track_core != null else 0,
	}


func _v075_private_direct_action_entry_count(entries: Array) -> int:
	var count := 0
	for entry_variant in entries:
		if not (entry_variant is Dictionary):
			continue
		var entry := entry_variant as Dictionary
		# A public PASS receipt may retain the failed action domain for a
		# diagnostic reason, but it is not a private card entry.  Count only an
		# actual projected private-action row so this field cannot be a hardcoded
		# zero if a future projection path leaks one.
		if (
			str(entry.get("projection_role", "")) == "public_pass_receipt"
			or str(entry.get("state", "")).to_upper() == "PASS"
			or str(entry.get("kind", "")).to_lower() == "pass"
		):
			continue
		var domain := str(entry.get("action_domain", ""))
		var private_projection := (
			str(entry.get("projection_role", "")).begins_with("private_")
			or str(entry.get("authority_zone", "")).begins_with("pending_private")
			or bool(entry.get("private_direct_action", false))
		)
		if domain in ["monster", "military", "direct_attack", "private_direct_action"] or private_projection:
			count += 1
	return count


func _v075_arrangement_entry_base(
	entry_id: String,
	lane: String,
	domain: String,
	resolution_id: int
) -> Dictionary:
	var status := "等待提交"
	if lane == "active":
		status = "正在结算"
	elif lane == "history":
		status = "已结算"
	elif lane == "next":
		status = "即将结算"
	return {
		"id": entry_id,
		"anonymous_action_id": entry_id,
		"resolution_id": resolution_id,
		"lane": lane,
		"kind": lane,
		"state": status,
		"active": lane == "active",
		"action_domain": domain,
		"label": _v075_arrangement_domain_label(domain),
		"owner_hint": "匿名",
		"detail": status,
		"accent": _v075_arrangement_domain_accent(domain),
		"badges": [domain.to_upper(), status],
		"tooltip": "公开排列 · %s" % status,
	}


func _v075_arrangement_domain_label(domain: String) -> String:
	return {
		"facility": "设施行动",
		"monster": "怪兽行动",
		"military": "军队行动",
	}.get(domain, "公开行动") as String


func _v075_arrangement_card_label(
	definition_id: String,
	domain: String
) -> String:
	var definition := CardDefinitionsV075.definition(definition_id)
	if definition.is_empty():
		return _v075_arrangement_domain_label(domain)
	var card_type := str(definition.get("card_type", ""))
	var color := str(definition.get("primary_color", ""))
	var rank := int(definition.get("level", 1))
	return "%s · %s · L%d" % [card_type, color, rank]


func _v075_arrangement_target_detail(binding: Dictionary) -> String:
	var region := str(binding.get("target_region_id", ""))
	if not region.is_empty():
		return "目标：%s" % region
	var monster := str(binding.get(
		"target_monster_source_instance_id",
		binding.get("target_source_instance_id", "")
	))
	return "目标：已预绑定怪兽" if not monster.is_empty() else "已预绑定目标"


func _v075_arrangement_domain_accent(domain: String) -> String:
	return {
		"facility": "#55d6bc",
		"monster": "#e48c78",
		"military": "#7bb8ff",
	}.get(domain, "#74d9c6") as String


func _facility_lock_batch(
	batch_id: String,
	player_ids: Array,
	hidden_order: Array,
	player_local_queues: Dictionary,
	facility_slots: Array
) -> Dictionary:
	return PublicActionBatchCore.lock_batch(
		batch_id,
		player_ids,
		hidden_order,
		player_local_queues,
		facility_slots
	)


func _sync_facility_slots() -> void:
	var source_state := _facility_state.get(
		"facility_substate",
		_facility_state
	) as Dictionary
	var slots := source_state.get("facility_slots", {}) as Dictionary
	var ids: Array[String] = []
	for id_variant in slots.keys():
		ids.append(str(id_variant))
	ids.sort()
	_facility_slots = []
	_v075_public_facility_slots_cache = []
	for slot_id in ids:
		var slot := slots.get(slot_id, {}) as Dictionary
		_facility_slots.append(slot)
		_v075_public_facility_slots_cache.append(
			_v075_public_facility_row(slot)
		)


func _sync_asset_balances() -> void:
	var players := _asset_state.get("players", {}) as Dictionary
	for actor_id in _player_ids:
		var player := players.get(actor_id, {}) as Dictionary
		var assets_value: Variant = player.get("assets", {})
		if assets_value is Dictionary and _v075_complete_asset_projection(
			assets_value as Dictionary
		):
			_asset_balances[actor_id] = (
				assets_value as Dictionary
			).duplicate(true)


func _public_facility_slots() -> Array:
	if _facility_state.is_empty():
		return []
	return _v075_public_facility_slots_cache.duplicate(true)


func _v075_public_facility_row(slot: Dictionary) -> Dictionary:
	return {
		"slot_id": slot.get("slot_id"),
		"region_id": slot.get("region_id"),
		"region_revision": slot.get("region_revision"),
		"facility_type": slot.get("facility_type"),
		"industry_id": slot.get("industry_id"),
		"slot_generation": slot.get("slot_generation"),
		"occupancy": slot.get("occupancy"),
		"facility_id": slot.get("facility_id"),
		"facility_generation": slot.get("facility_generation"),
		"owner_id": slot.get("owner_id"),
		"owner_player_id": slot.get("owner_id"),
		"rank": slot.get("rank"),
		"damage_revision": slot.get("damage_revision"),
		"damage_points": slot.get("damage_points"),
		"capacity": slot.get("capacity"),
		"base_ingress_throughput": slot.get("base_ingress_throughput"),
		"base_egress_throughput": slot.get("base_egress_throughput"),
		"ingress_throughput": slot.get("ingress_throughput"),
		"egress_throughput": slot.get("egress_throughput"),
		"solar_efficiency_state": slot.get("solar_efficiency_state"),
		"commercial_art_key": slot.get("commercial_art_key"),
		"warehouse_stock_runtime_phase": slot.get(
			"warehouse_stock_runtime_phase"
		),
	}


func _facility_authority_revision() -> int:
	var source_state := _facility_state.get(
		"facility_substate",
		_facility_state
	) as Dictionary
	var revision: Variant = source_state.get("revision", 0)
	return int(revision) if typeof(revision) == TYPE_INT and int(revision) >= 0 else 0


func _public_occupied_facilities() -> Array:
	return _occupied_public_facility_rows(_public_facility_slots())


func _occupied_public_facility_rows(rows: Array) -> Array:
	var result: Array = []
	for row_variant in rows:
		var row := row_variant as Dictionary
		if not _facility_is_publicly_occupied(row):
			continue
		result.append(row.duplicate(true))
	return result


func _facility_is_publicly_occupied(facility: Dictionary) -> bool:
	var generation: Variant = facility.get("facility_generation")
	return (
		str(facility.get("occupancy", "occupied")) == "occupied"
		and not str(facility.get("facility_id", "")).is_empty()
		and not _facility_owner_id(facility).is_empty()
		and generation is int
		and int(generation) > 0
		and str(facility.get("facility_type", "")) in [
			"factory",
			"market",
			"warehouse",
		]
	)


func _build_bound_actions(
	actor_id: String,
	binding: Dictionary,
	local_index: int
) -> Dictionary:
	var domain := str(binding.get("action_domain", "facility"))
	if domain not in ["monster", "military"]:
		return super._build_bound_actions(actor_id, binding, local_index)
	var card_action_validation := _validate_card_action_binding(
		actor_id,
		binding.get("card_action_binding", {}) as Dictionary
	)
	if not bool(card_action_validation.get("accepted", false)):
		return {}
	var authoritative_card_binding := (
		card_action_validation.get("binding", {}) as Dictionary
	).duplicate(true)
	if str(authoritative_card_binding.get(
		"card_instance_id",
		""
	)) != str(binding.get("card_instance_id", "")):
		return {}
	var card := _card_for_queued_action(
		actor_id,
		str(binding.get("card_instance_id", ""))
	)
	if card.is_empty():
		return {}
	if str(authoritative_card_binding.get(
		"card_definition_id",
		""
	)) != str(card.get("definition_id", "")):
		return {}
	var action_id := str(binding.get("action_id", ""))
	var primary_color := str(card.get("primary_color", ""))
	if primary_color not in COLORS:
		return {}
	var cost := _zero_colors()
	cost["any"] = 0
	cost[primary_color] = int(card.get("primary_asset_cost", 0))
	var target_ids: Array[String] = []
	for field_name in [
		"target_region_id",
		"target_source_instance_id",
		"target_monster_source_instance_id",
	]:
		var target_id := str(binding.get(field_name, ""))
		if not target_id.is_empty() and target_id not in target_ids:
			target_ids.append(target_id)
	if target_ids.is_empty():
		return {}
	var asset_binding := ASSET_BATCH_CORE.build_target_binding(
		"binding.%s" % action_id,
		target_ids,
		maxi(1, _batch_number)
	)
	var asset_action := ASSET_BATCH_CORE.build_prebound_action(
		action_id,
		"normal_card",
		str(card.get("instance_id", "")),
		local_index,
		str(card.get("definition_id", "")),
		asset_binding,
		"%s.%s" % [
			domain,
			str(binding.get(
				"monster_card_mode" if domain == "monster" else "task_kind",
				""
			)).to_lower(),
		],
		cost,
		_zero_colors()
	)
	if asset_action.is_empty():
		return {}
	var combat_binding: Dictionary
	if domain == "monster":
		var prebound_action: Dictionary
		if _combat_owner.has_method("validate_monster_prebound_action"):
			prebound_action = (
				binding.get("prebound_monster_action", {}) as Dictionary
			).duplicate(true)
			var validation := _combat_owner.call(
				"validate_monster_prebound_action",
				prebound_action
			) as Dictionary
			if not bool(validation.get("valid", false)):
				return {}
			if (
				str(prebound_action.get("card_instance_id", ""))
					!= str(card.get("instance_id", ""))
				or str(prebound_action.get("card_definition_id", ""))
					!= str(card.get("definition_id", ""))
				or str(prebound_action.get("owner_player_id", "")) != actor_id
				or str(prebound_action.get("monster_card_mode", ""))
					!= str(binding.get("monster_card_mode", ""))
				or str(prebound_action.get("deployment_region_id", ""))
					!= str(binding.get("target_region_id", ""))
				or str(prebound_action.get("target_source_instance_id", ""))
					!= str(binding.get("target_source_instance_id", ""))
				or int(prebound_action.get("target_source_generation", 0))
					!= int(binding.get("target_source_generation", 0))
				or int(prebound_action.get("expected_hp_revision", -2))
					!= int(binding.get("expected_hp_revision", -1))
				or int(prebound_action.get("expected_region_revision", -2))
					!= int(binding.get("expected_region_revision", -1))
			):
				return {}
			var mode := str(binding.get("monster_card_mode", ""))
			if mode in [
				CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
				CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
			] and int(binding.get("expected_region_revision", -1)) != (
				_facility_authority_revision()
			):
				return {}
		else:
			var legacy_prebound := _combat_owner.call(
				"prebind_monster_card_action",
				{
					"request_id": "request.%s" % action_id,
					"card_instance_id": str(card.get("instance_id", "")),
					"card_definition_id": str(card.get("definition_id", "")),
					"owner_player_id": actor_id,
					"monster_card_mode": str(binding.get("monster_card_mode", "")),
					"target_region_id": str(binding.get("target_region_id", "")),
					"target_source_instance_id": str(
						binding.get("target_source_instance_id", "")
					),
				}
			) as Dictionary
			if not bool(legacy_prebound.get("accepted", false)):
				return {}
			prebound_action = (
				legacy_prebound.get("action", {}) as Dictionary
			).duplicate(true)
			if prebound_action.is_empty():
				return {}
		combat_binding = {
			"prebound_action": prebound_action,
			"candidate_fingerprint": str(
				binding.get("candidate_fingerprint", "")
			),
		}
	else:
		var mission_id := "mission.%s" % action_id
		var formal_binding := {
			"request_id": "request.%s" % mission_id,
			"mission_id": mission_id,
			"owner_player_id": actor_id,
			"card_instance_id": str(card.get("instance_id", "")),
			"card_definition_id": str(card.get("definition_id", "")),
			"action_slot_id": action_id,
			"asset_reservation_id": "reservation.%s" % action_id,
			"committed_escrow_revision": maxi(1, _batch_number),
			"target_region_revision": _facility_authority_revision(),
			"task_kind": str(binding.get("task_kind", "")),
			"target_region_id": str(binding.get("target_region_id", "")),
			"target_monster_source_instance_id": str(
				binding.get("target_monster_source_instance_id", "")
			),
		}
		var current_envelope: Dictionary = {}
		var lock: Dictionary
		if (
			_combat_owner.has_method("preview_military_lock")
			and _combat_owner.has_method("commit_military_lock")
		):
			var preview := _combat_owner.call(
				"preview_military_lock",
				formal_binding,
				_public_occupied_facilities()
			) as Dictionary
			if not bool(preview.get("accepted", false)):
				return {}
			var expected_envelope := (
				binding.get("military_target_envelope", {}) as Dictionary
			).duplicate(true)
			current_envelope = (
				preview.get("target_envelope", {}) as Dictionary
			).duplicate(true)
			if expected_envelope.is_empty() or current_envelope != expected_envelope:
				return {}
			lock = _combat_owner.call(
				"commit_military_lock",
				preview.get("locked_mission", {}) as Dictionary
			) as Dictionary
		else:
			lock = _combat_owner.call(
				"build_military_lock",
				formal_binding,
				_public_occupied_facilities()
			) as Dictionary
		if not bool(lock.get("accepted", false)):
			return {}
		combat_binding = {
			"mission_id": mission_id,
			"locked_mission": (
				lock.get("locked_mission", {}) as Dictionary
			).duplicate(true),
			"candidate_fingerprint": str(
				binding.get("candidate_fingerprint", "")
			),
		}
		if not current_envelope.is_empty():
			combat_binding["military_target_envelope"] = current_envelope
	var public_action := {
		"action_id": action_id,
		"actor_id": actor_id,
		"local_action_index": local_index,
		"action_domain": domain,
		"source_card_instance_id": str(card.get("instance_id", "")),
		"source_card_definition_id": str(card.get("definition_id", "")),
		"card_action_binding": authoritative_card_binding,
		"combat_binding": combat_binding,
	}
	return {
		"asset_action": asset_action,
		"facility_action": public_action,
	}


func _track_start_config() -> Dictionary:
	return {
		"balance_profile_id": TRACK_CORE.BALANCE_PROFILE_ID,
		"balance_profile_fingerprint": TRACK_CORE.BALANCE_PROFILE_FINGERPRINT,
		"normal_card_ratio_basis_points": 6000,
		"commodity_card_ratio_basis_points": 4000,
		"local_visible_slot_count": V075_CARD_CAPACITY,
		"match_instance_id": _match_id,
		"card_definition_registry_id": CardDefinitionsV075.REGISTRY_ID,
		# Selection comes from the existing Alpha01 content manifest, whose
		# `card_catalog` is the current CardRuntimeCatalogV06Resource.  The track
		# owns deterministic order only; it does not create card definitions.
		"commodity_definition_ids": _alpha01_commodity_track_definition_ids(),
	}


func _alpha01_commodity_track_definition_ids() -> Array:
	var runtime_selection := ALPHA01_CONTENT_MANIFEST.runtime_selection_snapshot()
	var acquisition := runtime_selection.get("acquisition", {}) as Dictionary
	return (
		acquisition.get("commodity_track_rank_1_ids", []) as Array
	).duplicate(true)









func _runtime_ruleset_id() -> String:
	return V075_RULESET_ID


func _runtime_sample_mode_id() -> String:
	return V075_SAMPLE_MODE_ID


func _runtime_match_id(seed_value: int, sequence: int) -> String:
	return "match.v075.sample.%d.%d" % [absi(seed_value), sequence]


func _runtime_new_game_reason() -> String:
	return "v075_new_game_started"


func _runtime_new_game_failure_reason() -> String:
	return "v075_new_game_initialization_failed"


func _runtime_new_game_metadata() -> Dictionary:
	var result := super._runtime_new_game_metadata()
	result["combat_balance_profile_id"] = (
		CardDefinitionsV075.BALANCE_PROFILE_ID
	)
	result["combat_balance_profile_fingerprint"] = (
		CardDefinitionsV075.BALANCE_PROFILE_FINGERPRINT
	)
	return result


func _runtime_legal_target_authority_id() -> String:
	return "v075.production.dynamic_map_combat_legal_target_authority"


func _runtime_track_authorization_authority_id() -> String:
	return "v075.player_segment_authority"


func _runtime_victory_condition_id() -> String:
	return "v075.public_facility_network_threshold"


func _special_actions_for_viewer(_viewer_id: String) -> Array:
	return []


func _begin_combat_batch() -> Dictionary:
	_combat_autonomy_completed_batch_id = ""
	return _combat_owner.call(
		"begin_batch",
		_batch_id(),
		maxi(0, _batch_number - 1),
		_asset_state,
		_public_occupied_facilities()
	) as Dictionary


func _monster_card_options(actor_id: String, card: Dictionary) -> Array:
	var result: Array = []
	var definition_id := str(card.get("definition_id", ""))
	var card_action_binding := _authoritative_card_action_binding(
		actor_id,
		str(card.get("instance_id", ""))
	)
	if card_action_binding.is_empty():
		return result
	var binding_key := str(card_action_binding.get(
		"binding_fingerprint",
		""
	)).substr(0, 12)
	var regions := _runtime_region_ids()
	regions.sort()
	var own_sources: Array = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if str(source.get("owner_player_id", "")) == actor_id and str(
			source.get("status", "")
		) not in ["destroyed", "withdrawn"]:
			own_sources.append(source)
	own_sources.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return str(left.get("source_instance_id", "")) < str(
			right.get("source_instance_id", "")
		)
	)
	var expected_region_revision := _facility_authority_revision()
	for mode in CapabilityCatalog.monster_card_modes():
		var candidates: Array = []
		if mode == CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW:
			for region_id in regions:
				candidates.append({
					"target_region_id": region_id,
					"target_source_instance_id": "",
				})
		elif mode == CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING:
			for source_variant in own_sources:
				var source := source_variant as Dictionary
				for region_id in regions:
					candidates.append({
						"target_region_id": region_id,
						"target_source_instance_id": str(
							source.get("source_instance_id", "")
						),
					})
		else:
			for source_variant in own_sources:
				var source := source_variant as Dictionary
				candidates.append({
					"target_region_id": str(source.get("region_id", "")),
					"target_source_instance_id": str(
						source.get("source_instance_id", "")
					),
				})
		for candidate_variant in candidates:
			var candidate := candidate_variant as Dictionary
			var target_key := "%s|%s|%s" % [
				mode,
				str(candidate.get("target_source_instance_id", "")),
				str(candidate.get("target_region_id", "")),
			]
			var request := {
				"request_id": "candidate.%s.%s.%s.%s" % [
					_batch_id().sha256_text().substr(0, 10),
					str(card.get("instance_id", "")).sha256_text().substr(0, 10),
					mode.to_lower(),
					target_key.sha256_text().substr(0, 12),
				],
				"card_instance_id": str(card.get("instance_id", "")),
				"card_definition_id": definition_id,
				"owner_player_id": actor_id,
				"monster_card_mode": mode,
				"target_region_id": str(candidate.get("target_region_id", "")),
				"target_source_instance_id": str(
					candidate.get("target_source_instance_id", "")
				),
				"expected_region_revision": (
					expected_region_revision
					if mode in [
						CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
						CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
					]
					else -1
				),
			}
			var prebound := _combat_owner.call(
				"preview_monster_card_action",
				request
			) as Dictionary
			if not bool(prebound.get("accepted", false)):
				continue
			var action := (
				prebound.get("action", {}) as Dictionary
			).duplicate(true)
			if action.is_empty():
				continue
			var target_identity := "%s|%d|%s|%s" % [
				str(action.get("target_source_instance_id", "")),
				int(action.get("target_source_generation", 0)),
				str(action.get("deployment_region_id", "")),
				str(action.get("action_fingerprint", "")),
			]
			var target_slot_id := "combat.monster.%s.%s" % [
				mode.to_lower(),
				target_identity.sha256_text().substr(0, 12),
			]
			var option := {
				"option_id": "option.%s.%s.%s" % [
					str(card.get("instance_id", "")).sha256_text().substr(0, 10),
					binding_key,
					target_slot_id.sha256_text().substr(0, 10),
				],
				"actor_id": actor_id,
				"card_instance_id": str(card.get("instance_id", "")),
				"card_definition_id": definition_id,
				"card_generation": int(card_action_binding.get("zone_revision", 0)),
				"card_rank": int(card.get("level", 0)),
				"primary_color": str(card.get("primary_color", "")),
				"asset_cost": int(card.get("primary_asset_cost", 0)),
				"action_domain": "monster",
				"monster_card_mode": mode,
				"target_slot_id": target_slot_id,
				"target_region_id": str(action.get("deployment_region_id", "")),
				"target_source_instance_id": str(action.get("target_source_instance_id", "")),
				"target_source_generation": int(action.get("target_source_generation", 0)),
				"expected_hp_revision": int(action.get("expected_hp_revision", -1)),
				"expected_world_revision": int(action.get("bound_state_revision", 0)),
				"prebound_monster_action": action,
				"mode_prebound": true,
				"card_action_binding": card_action_binding.duplicate(true),
			}
			if mode in [
				CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
				CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
			]:
				option["expected_region_revision"] = int(action.get(
					"expected_region_revision",
					-1
				))
			result.append(option)
	return result


func _military_card_options(actor_id: String, card: Dictionary) -> Array:
	var result: Array = []
	var card_action_binding := _authoritative_card_action_binding(
		actor_id,
		str(card.get("instance_id", ""))
	)
	if card_action_binding.is_empty():
		return result
	var regions := {}
	for facility_variant in _public_occupied_facilities():
		var facility := facility_variant as Dictionary
		if _facility_owner_id(facility) == actor_id or str(
			facility.get("status", "active")
		) == "destroyed":
			continue
		regions[str(facility.get("region_id", ""))] = true
	var region_ids: Array[String] = []
	for region_id_variant in regions.keys():
		if not str(region_id_variant).is_empty():
			region_ids.append(str(region_id_variant))
	region_ids.sort()
	for region_id in region_ids:
		var region_option := _military_option(
			actor_id,
			card,
			card_action_binding,
			"assault_region",
			region_id,
			""
		)
		if not region_option.is_empty():
			result.append(region_option)
	var monster_ids: Array[String] = []
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) != actor_id
			and str(source.get("status", "")) not in ["destroyed", "withdrawn"]
		):
			monster_ids.append(str(source.get("source_instance_id", "")))
	monster_ids.sort()
	for source_id in monster_ids:
		var monster_option := _military_option(
			actor_id,
			card,
			card_action_binding,
			"assault_monster",
			"",
			source_id
		)
		if not monster_option.is_empty():
			result.append(monster_option)
	return result


func _authoritative_card_action_binding(
	actor_id: String,
	card_instance_id: String
) -> Dictionary:
	if (
		not _dbg_by_player.has(actor_id)
		or actor_id.is_empty()
		or card_instance_id.is_empty()
	):
		return {}
	var dbg := _dbg_by_player.get(actor_id) as RefCounted
	if (
		not is_instance_valid(dbg)
		or not dbg.has_method("authoritative_card_action_binding_v1")
	):
		return {}
	return dbg.call(
		"authoritative_card_action_binding_v1",
		actor_id,
		card_instance_id,
		CARD_ACTION_LIFECYCLE_ID
	) as Dictionary


func _validate_card_action_binding(
	actor_id: String,
	candidate_binding: Dictionary
) -> Dictionary:
	if not _dbg_by_player.has(actor_id):
		return {
			"accepted": false,
			"reason_code": "card_binding_authority_missing",
		}
	var dbg := _dbg_by_player.get(actor_id) as RefCounted
	if (
		not is_instance_valid(dbg)
		or not dbg.has_method("validate_card_action_binding_v1")
	):
		return {
			"accepted": false,
			"reason_code": "card_binding_authority_method_missing",
		}
	return dbg.call(
		"validate_card_action_binding_v1",
		actor_id,
		candidate_binding,
		CARD_ACTION_LIFECYCLE_ID
	) as Dictionary


func _positive_int_field(source: Dictionary, field_name: String) -> bool:
	return (
		source.has(field_name)
		and typeof(source.get(field_name)) == TYPE_INT
		and int(source.get(field_name)) > 0
	)


func _military_option(
	actor_id: String,
	card: Dictionary,
	card_action_binding: Dictionary,
	task_kind: String,
	target_region_id: String,
	target_monster_id: String
) -> Dictionary:
	if (
		card_action_binding.is_empty()
		or str(card.get("instance_id", "")).is_empty()
		or str(card.get("definition_id", "")).is_empty()
		or (task_kind == "assault_region" and (
			target_region_id.is_empty()
			or not target_monster_id.is_empty()
		))
		or (task_kind == "assault_monster" and (
			target_monster_id.is_empty()
			or not target_region_id.is_empty()
		))
		or not CapabilityCatalog.is_military_mission_kind(task_kind)
	):
		return {}
	var target_id := target_region_id if task_kind == "assault_region" else target_monster_id
	var target_slot_id := "combat.military.%s.%s" % [
		task_kind,
		target_id.sha256_text().substr(0, 12),
	]
	var option_id := "option.%s.%s.%s" % [
			str(card.get("instance_id", "")).sha256_text().substr(0, 10),
			str(card_action_binding.get(
				"binding_fingerprint",
				""
			)).substr(0, 12),
			target_slot_id.sha256_text().substr(0, 10),
		]
	var preview_id := "%s.%s.%s" % [
		_batch_id().sha256_text().substr(0, 10),
		option_id.sha256_text().substr(0, 12),
		task_kind,
	]
	var expected_region_revision := _facility_authority_revision()
	var preview := _combat_owner.call(
		"preview_military_lock",
		{
			"request_id": "request.preview.%s" % preview_id,
			"mission_id": "mission.preview.%s" % preview_id,
			"owner_player_id": actor_id,
			"card_instance_id": str(card.get("instance_id", "")),
			"card_definition_id": str(card.get("definition_id", "")),
			"action_slot_id": "action.preview.%s" % preview_id,
			"asset_reservation_id": "reservation.preview.%s" % preview_id,
			"committed_escrow_revision": maxi(
				1,
				int(card_action_binding.get("zone_revision", 0))
			),
			"target_region_revision": expected_region_revision,
			"task_kind": task_kind,
			"target_region_id": target_region_id,
			"target_monster_source_instance_id": target_monster_id,
		},
		_public_occupied_facilities()
	) as Dictionary
	if not bool(preview.get("accepted", false)):
		return {}
	var envelope := (
		preview.get("target_envelope", {}) as Dictionary
	).duplicate(true)
	if envelope.is_empty():
		return {}
	var combat_debug := _combat_owner.call("debug_snapshot") as Dictionary
	var option := {
		"option_id": option_id,
		"actor_id": actor_id,
		"owner_player_id": actor_id,
		"card_instance_id": str(card.get("instance_id", "")),
		"card_definition_id": str(card.get("definition_id", "")),
		"card_generation": int(card_action_binding.get("zone_revision", 0)),
		"card_action_binding": card_action_binding.duplicate(true),
		"primary_color": str(card.get("primary_color", "")),
		"asset_cost": int(card.get("primary_asset_cost", 0)),
		"action_domain": "military",
		"task_kind": task_kind,
		"target_slot_id": target_slot_id,
		"target_region_id": target_region_id,
		"target_monster_source_instance_id": target_monster_id,
		"expected_world_revision": int(combat_debug.get("revision", 0)),
		"military_target_envelope": envelope,
		"mode_prebound": true,
	}
	if task_kind == "assault_monster":
		option["target_source_generation"] = int(
			envelope.get("target_source_generation", 0)
		)
	else:
		option["expected_region_revision"] = int(
			envelope.get("expected_region_revision", -1)
		)
	return option


func _combat_option_by_identity(
	actor_id: String,
	card_instance_id: String,
	target_slot_id: String,
	target_binding: Dictionary
) -> Dictionary:
	for option_variant in legal_card_actions(actor_id):
		var option := option_variant as Dictionary
		if (
			str(option.get("card_instance_id", "")) == card_instance_id
			and str(option.get("target_slot_id", "")) == target_slot_id
		):
			if (
				target_binding.is_empty()
				or not target_binding.has("candidate_fingerprint")
				or str(target_binding.get("candidate_fingerprint", "")).is_empty()
			):
				return {}
			var canonical: Dictionary = {}
			var domain := str(option.get("action_domain", ""))
			if bool(CombatCandidate.validation_report(option).get(
				"valid",
				false
			)):
				canonical = option.duplicate(true)
			elif domain == "monster":
				canonical = CombatCandidate.monster_candidate(option, 0)
			elif domain == "military":
				canonical = CombatCandidate.military_candidate(option, 0)
			if (
				canonical.is_empty()
				or canonical.get("candidate_fingerprint")
					!= target_binding.get("candidate_fingerprint")
				or canonical.get("target_binding")
					!= target_binding.get("target_binding")
				or target_binding.get("card_action_binding", {})
					!= canonical.get("card_action_binding", {})
			):
				return {}
			return canonical
	return {}


func _resolve_combat_public_action(
	action_receipt: Dictionary,
	next_public_state: Dictionary,
	existing_checkpoint: Dictionary = {},
	source_authority_sequence: int = -1
) -> Dictionary:
	var action_domain := str(action_receipt.get("action_domain", ""))
	var action_binding := (
		action_receipt.get("action_binding", {}) as Dictionary
	)
	var actor_id := str(action_receipt.get("actor_id", ""))
	var card_action_validation := _validate_card_action_binding(
		actor_id,
		action_binding.get("card_action_binding", {}) as Dictionary
	)
	if not bool(card_action_validation.get("accepted", false)):
		return {
			"accepted": false,
			"reason_code": str(card_action_validation.get(
				"reason_code",
				"card_action_binding_invalid_before_resolution"
			)),
		}
	var authoritative_card_binding := (
		card_action_validation.get("binding", {}) as Dictionary
	)
	if (
		str(authoritative_card_binding.get("card_instance_id", ""))
			!= str(action_binding.get("source_card_instance_id", ""))
		or str(authoritative_card_binding.get("card_definition_id", ""))
			!= str(action_binding.get("source_card_definition_id", ""))
	):
		return {
			"accepted": false,
			"reason_code": "card_action_binding_identity_mismatch_before_resolution",
		}
	var combat_binding := (
		action_binding.get("combat_binding", {}) as Dictionary
	)
	var atomic_receipt_id := str(action_receipt.get("receipt_id", ""))
	var transaction_checkpoint := _combat_public_action_checkpoint(
		existing_checkpoint,
		atomic_receipt_id
	)
	if transaction_checkpoint.is_empty():
		return {
			"accepted": false,
			"reason_code": "combat_public_action_checkpoint_unavailable",
		}
	var begun := _combat_owner.call(
		"begin_public_receipt",
		atomic_receipt_id
	) as Dictionary
	if not bool(begun.get("accepted", false)):
		return _rollback_failed_combat_public_action(
			begun,
			transaction_checkpoint
		)
	var resolved_action: Dictionary
	var event_kind := ""
	var main_payload: Dictionary = {}
	var action_resolved := false
	if action_domain == "monster":
		resolved_action = _combat_owner.call(
			"resolve_monster_card_action",
			combat_binding.get("prebound_action", {}) as Dictionary
		) as Dictionary
		if not bool(resolved_action.get("accepted", false)):
			return _rollback_failed_combat_public_action(
				resolved_action,
				transaction_checkpoint
			)
		main_payload = (
			resolved_action.get("receipt", {}) as Dictionary
		).duplicate(true)
		action_resolved = str(main_payload.get("outcome_id", "")) == (
			"monster_card_resolved"
		)
		event_kind = {
			"DEPLOY_NEW": "monster_deployed",
			"REFRESH_EXISTING": "monster_refreshed",
			"UPGRADE_EXISTING": "monster_upgraded",
			"REPLACE_EXISTING": "monster_replaced",
		}.get(
			str(main_payload.get("monster_card_mode", "")),
			"monster_deployed"
		)
	else:
		resolved_action = _combat_owner.call(
			"resolve_military_action",
			str(combat_binding.get("mission_id", "")),
			_public_facilities_from_batch_state(next_public_state)
		) as Dictionary
		if not bool(resolved_action.get("accepted", false)):
			return _rollback_failed_combat_public_action(
				resolved_action,
				transaction_checkpoint
			)
		main_payload = (
			resolved_action.get("receipt", {}) as Dictionary
		).duplicate(true)
		action_resolved = str(main_payload.get("outcome", "")) == "resolved"
		var task_kind := str(main_payload.get("task_kind", ""))
		event_kind = "military_region_assault" if task_kind == (
			"assault_region"
		) else "military_monster_assault"
	var damage_result := _apply_facility_damage_intents(
		next_public_state,
		resolved_action.get("facility_damage_intents", []) as Array
	)
	if not bool(damage_result.get("accepted", false)):
		return _rollback_failed_combat_public_action(
			damage_result,
			transaction_checkpoint
		)
	next_public_state = (
		damage_result.get("public_batch_state", next_public_state) as Dictionary
	).duplicate(true)
	var safe_boundary := _combat_owner.call(
		"complete_public_receipt",
		atomic_receipt_id,
		_asset_state,
		_public_facilities_from_batch_state(next_public_state)
	) as Dictionary
	if not bool(safe_boundary.get("accepted", false)):
		return _rollback_failed_combat_public_action(
			safe_boundary,
			transaction_checkpoint
		)
	var boundary_damage := _apply_facility_damage_intents(
		next_public_state,
		safe_boundary.get("facility_damage_intents", []) as Array
	)
	if not bool(boundary_damage.get("accepted", false)):
		return _rollback_failed_combat_public_action(
			boundary_damage,
			transaction_checkpoint
		)
	next_public_state = (
		boundary_damage.get("public_batch_state", next_public_state) as Dictionary
	).duplicate(true)
	var public_payload_rejections_before := (
		_v075_public_card_identity_rejection_count
	)
	var public_main_payload := _public_combat_payload(main_payload)
	if _v075_public_card_identity_rejection_count != (
		public_payload_rejections_before
	):
		return _rollback_failed_combat_public_action(
			{
				"accepted": false,
				"reason_code": "public_combat_payload_private_card_identity_leak",
			},
			transaction_checkpoint
		)
	var staged_events: Array = [{
		"event_kind": event_kind,
		"payload": public_main_payload.duplicate(true),
		"receipt_id": atomic_receipt_id,
		"source_receipt_id": atomic_receipt_id,
		"source_receipt_fingerprint": str(
			action_receipt.get("receipt_fingerprint", "")
		),
		"source_authority_sequence": source_authority_sequence,
		"presentation_ordinal": 0,
	}]
	if action_domain == "military":
		staged_events.append({
			"event_kind": "military_withdrawn",
			"payload": public_main_payload.duplicate(true),
			"receipt_id": "withdrawal.%s" % atomic_receipt_id,
			"source_receipt_id": atomic_receipt_id,
			"source_receipt_fingerprint": str(
				action_receipt.get("receipt_fingerprint", "")
			),
			"source_authority_sequence": source_authority_sequence,
			"presentation_ordinal": 1,
		})
	var boundary_public_results := (
		safe_boundary.get("public_results", []) as Array
	)
	var boundary_source_receipts := (
		safe_boundary.get("resolution_receipts", []) as Array
	)
	for public_index in range(boundary_public_results.size()):
		var public_result := boundary_public_results[public_index] as Dictionary
		var source_receipt := (
			boundary_source_receipts[public_index] as Dictionary
			if public_index < boundary_source_receipts.size()
			else {}
		)
		public_payload_rejections_before = (
			_v075_public_card_identity_rejection_count
		)
		var public_result_payload := _public_combat_payload(public_result)
		if _v075_public_card_identity_rejection_count != (
			public_payload_rejections_before
		):
			return _rollback_failed_combat_public_action(
				{
					"accepted": false,
					"reason_code": (
						"public_combat_payload_private_card_identity_leak"
					),
				},
				transaction_checkpoint
			)
		staged_events.append({
			"event_kind": "monster_private_skill_resolved",
			"payload": public_result_payload,
			"receipt_id": str(public_result.get(
				"public_result_id",
				""
			)),
			"source_receipt_id": str(source_receipt.get("receipt_id", "")),
			"source_receipt_fingerprint": str(
				source_receipt.get("receipt_fingerprint", "")
			),
			"source_authority_sequence": int(
				source_receipt.get("state_revision", -1)
			),
			"presentation_ordinal": 0,
		})
	var receipts := damage_result.get("receipts", []) as Array
	receipts.append_array(
		boundary_damage.get("receipts", []) as Array
	)
	var newly_committed_receipts := (
		damage_result.get("newly_committed_receipts", []) as Array
	).duplicate(true)
	newly_committed_receipts.append_array(
		boundary_damage.get("newly_committed_receipts", []) as Array
	)
	return {
		"accepted": true,
		"reason_code": str(main_payload.get("reason_code", "")),
		"resolved": action_resolved,
		"event_kind": event_kind,
		"staged_events": staged_events,
		"combat_receipt": public_main_payload,
		"public_batch_state": next_public_state,
		"asset_state": (
			safe_boundary.get("asset_state", _asset_state) as Dictionary
		).duplicate(true),
		"facility_damage_receipts": receipts,
		"facility_damage_newly_committed_receipts": (
			newly_committed_receipts
		),
	}


func _combat_public_action_checkpoint(
	existing_checkpoint: Dictionary,
	atomic_receipt_id: String
) -> Dictionary:
	var existing_combat := existing_checkpoint.get(
		"combat_checkpoint",
		{}
	) as Dictionary
	var existing_runtime := existing_checkpoint.get(
		"runtime_combat",
		{}
	) as Dictionary
	if not existing_combat.is_empty() and not existing_runtime.is_empty():
		return {
			"combat_checkpoint": existing_combat,
			"runtime_combat": existing_runtime,
		}
	if (
		not is_instance_valid(_combat_owner)
		or not _combat_owner.has_method("capture_checkpoint")
		or not _combat_owner.has_method("rollback_checkpoint")
	):
		return {}
	var combat_checkpoint := _combat_owner.call(
		"capture_checkpoint",
		"checkpoint.%s" % atomic_receipt_id
	) as Dictionary
	if combat_checkpoint.is_empty():
		return {}
	return {
		"combat_checkpoint": combat_checkpoint,
		"runtime_combat": _capture_combat_transaction_state(),
	}


func _rollback_failed_combat_public_action(
	failure: Dictionary,
	transaction_checkpoint: Dictionary
) -> Dictionary:
	var rollback := _rollback_combat_transaction(
		transaction_checkpoint.get("combat_checkpoint", {}) as Dictionary,
		transaction_checkpoint.get("runtime_combat", {}) as Dictionary
	)
	var result := failure.duplicate(true)
	result["transaction_rolled_back"] = bool(rollback.get("accepted", false))
	if not bool(rollback.get("accepted", false)):
		result["reason_code"] = "combat_transaction_rollback_failed"
		result["rollback_failure"] = rollback
	return result


func _resolve_combat_maintenance() -> Dictionary:
	if (
		not is_instance_valid(_combat_owner)
		or not _combat_owner.has_method("capture_checkpoint")
		or not _combat_owner.has_method("rollback_checkpoint")
	):
		return {
			"accepted": false,
			"reason_code": "combat_maintenance_checkpoint_unavailable",
		}
	var checkpoint := _combat_owner.call(
		"capture_checkpoint",
		"checkpoint.maintenance.%s" % _batch_id()
	) as Dictionary
	if checkpoint.is_empty():
		return {
			"accepted": false,
			"reason_code": "combat_maintenance_checkpoint_unavailable",
		}
	var transaction_checkpoint := _capture_combat_transaction_state()
	var phased := _combat_owner.call(
		"set_phase",
		"maintenance_before_autonomy"
	) as Dictionary
	if not bool(phased.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			phased,
			checkpoint,
			transaction_checkpoint
		)
	var next_public_state := _facility_state.duplicate(true)
	var next_asset_state := _asset_state.duplicate(true)
	var safe_boundary := _combat_owner.call(
		"resolve_private_skill_safe_boundary",
		next_asset_state,
		_public_facilities_from_batch_state(next_public_state)
	) as Dictionary
	if not bool(safe_boundary.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			safe_boundary,
			checkpoint,
			transaction_checkpoint
		)
	next_asset_state = (
		safe_boundary.get("asset_state", next_asset_state) as Dictionary
	).duplicate(true)
	var skill_damage := _apply_facility_damage_intents(
		next_public_state,
		safe_boundary.get("facility_damage_intents", []) as Array
	)
	if not bool(skill_damage.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			skill_damage,
			checkpoint,
			transaction_checkpoint
		)
	next_public_state = (
		skill_damage.get("public_batch_state", next_public_state) as Dictionary
	).duplicate(true)
	var facilities := _public_facilities_from_batch_state(next_public_state)
	var planned := _combat_owner.call("plan_autonomy", facilities) as Dictionary
	if not bool(planned.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			planned,
			checkpoint,
			transaction_checkpoint
		)
	var v076_monster_prepared: Dictionary = {}
	if is_instance_valid(_v076_monster_production_adapter):
		v076_monster_prepared = _v076_monster_production_adapter.call(
			"prepare_monster_autonomy_cutover",
			planned.get("plan", {}) as Dictionary
		) as Dictionary
		if not bool(v076_monster_prepared.get("accepted", false)):
			return _fail_after_maintenance_rollback(
				v076_monster_prepared,
				checkpoint,
				transaction_checkpoint
			)
		# The old V075 movement/trample receipt is removed from the only
		# production settlement plan before resolve_autonomy can reach its
		# historical writer. Target detection and basic attacks remain V075.
		_combat_owner.set(
			"_last_autonomy_plan",
			(v076_monster_prepared.get(
				"settlement_plan", {}
			) as Dictionary).duplicate(true)
		)
	var autonomy := _combat_owner.call("resolve_autonomy", facilities) as Dictionary
	if not bool(autonomy.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			autonomy,
			checkpoint,
			transaction_checkpoint
		)
	var autonomy_damage := _apply_facility_damage_intents(
		next_public_state,
		autonomy.get("facility_damage_intents", []) as Array
	)
	if not bool(autonomy_damage.get("accepted", false)):
		return _fail_after_maintenance_rollback(
			autonomy_damage,
			checkpoint,
			transaction_checkpoint
		)
	next_public_state = (
		autonomy_damage.get("public_batch_state", next_public_state) as Dictionary
	).duplicate(true)
	var v076_monster_submission := {
		"accepted": true,
		"reason": "",
		"submitted_count": 0,
	}
	if is_instance_valid(_v076_monster_production_adapter):
		v076_monster_submission = _v076_monster_production_adapter.call(
			"submit_prepared_monster_autonomy",
			v076_monster_prepared
		) as Dictionary
		if not bool(v076_monster_submission.get("accepted", false)):
			return _fail_after_maintenance_rollback(
				v076_monster_submission,
				checkpoint,
				transaction_checkpoint
			)
	_facility_state = next_public_state
	_asset_state = next_asset_state
	_sync_facility_slots()
	_sync_asset_balances()
	_publish_private_skill_public_results(
		safe_boundary.get("public_results", []) as Array,
		safe_boundary.get("resolution_receipts", []) as Array
	)
	var autonomy_authority_sequence := int(
		(_combat_owner.call("debug_snapshot") as Dictionary).get("revision", -1)
	)
	for movement_variant in autonomy.get("movement_receipts", []) as Array:
		var movement := movement_variant as Dictionary
		_publish_combat_event(
			"monster_moved",
			movement,
			str(movement.get("movement_id", "")),
			str(movement.get("movement_id", "")),
			str(movement.get("movement_receipt_fingerprint", "")),
			autonomy_authority_sequence
		)
	for trample_variant in autonomy.get(
		"trample_region_receipts",
		[]
	) as Array:
		var trample := trample_variant as Dictionary
		_publish_combat_event(
			"monster_trample_resolved",
			trample,
			str(trample.get("trample_region_receipt_id", "")),
			str(trample.get("trample_region_receipt_id", "")),
			PresentationReceiptIdentity.source_fingerprint(
				str(trample.get("trample_region_receipt_id", "")),
				trample
			),
			autonomy_authority_sequence
		)
	for attack_variant in autonomy.get("basic_attack_receipts", []) as Array:
		var attack := attack_variant as Dictionary
		_publish_combat_event(
			"monster_basic_attack",
			attack,
			str(attack.get("combat_receipt_id", "")),
			str(attack.get("combat_receipt_id", "")),
			PresentationReceiptIdentity.source_fingerprint(
				str(attack.get("combat_receipt_id", "")),
				attack
			),
			autonomy_authority_sequence
		)
	var facility_receipts := (
		skill_damage.get("newly_committed_receipts", []) as Array
	).duplicate(true)
	facility_receipts.append_array(
		autonomy_damage.get("newly_committed_receipts", []) as Array
	)
	_emit_facility_damage_events(facility_receipts)
	return {
		"accepted": true,
		"reason_code": "v075_combat_maintenance_resolved",
		"autonomy": autonomy,
		"v076_monster_cutover_active": is_instance_valid(
			_v076_monster_production_adapter
		),
		"v076_monster_root_submission_count": int(
			v076_monster_submission.get("submitted_count", 0)
		),
	}


func _fail_after_maintenance_rollback(
	failure: Dictionary,
	checkpoint: Dictionary,
	transaction_checkpoint: Dictionary
) -> Dictionary:
	var rollback := _rollback_combat_authority_transaction(
		checkpoint,
		transaction_checkpoint
	)
	if not bool(rollback.get("accepted", false)):
		return {
			"accepted": false,
			"reason_code": "combat_maintenance_rollback_failed",
			"failure": failure.duplicate(true),
			"rollback": rollback,
		}
	return failure


func _rollback_combat_authority_transaction(
	checkpoint: Dictionary,
	transaction_checkpoint: Dictionary
) -> Dictionary:
	if not is_instance_valid(_combat_owner):
		return {
			"accepted": false,
			"reason_code": "combat_owner_missing_during_rollback",
		}
	var result := _combat_owner.call(
		"rollback_checkpoint",
		checkpoint
	) as Dictionary
	_restore_combat_transaction_state(transaction_checkpoint)
	return {
		"accepted": _rollback_result_accepted(result),
		"reason_code": "combat_transaction_restored"
			if _rollback_result_accepted(result)
			else "combat_transaction_restore_failed",
		"combat_rollback": result.duplicate(true),
	}


func _apply_facility_damage_intents(
	public_batch_state: Dictionary,
	intents: Array
) -> Dictionary:
	# This boundary owns facility-effect ledgers, replay counters, and damage
	# receipts.  They can change without a player-state publication, so a prior
	# debug observer snapshot must not survive the attempt.
	_invalidate_v075_debug_snapshot_cache()
	var existing_integrity := _facility_effect_integrity_report(
		_processed_facility_damage_intents,
		_facility_effect_commit_witness,
		_facility_damage_bridge_state
	)
	if not bool(existing_integrity.get("green", false)):
		var existing_reason := str(existing_integrity.get(
			"reason_code",
			"facility_damage_effect_integrity_invalid"
		))
		_register_facility_effect_integrity_violation(existing_reason)
		return {
			"accepted": false,
			"reason_code": existing_reason,
			"effect_integrity": existing_integrity,
		}
	if intents.is_empty():
		return {
			"accepted": true,
			"reason_code": "facility_damage_intents_empty",
			"public_batch_state": public_batch_state.duplicate(false),
			"receipts": [],
			"newly_committed_receipts": [],
		}
	var facility_state := PublicActionBatchCore.facility_substate(
		public_batch_state
	)
	if facility_state.is_empty():
		return {
			"accepted": false,
			"reason_code": "facility_damage_substate_missing",
		}
	var processed_next := _processed_facility_damage_intents.duplicate(true)
	var witness_next := _facility_effect_commit_witness.duplicate(true)
	var bridge_state_next := _facility_damage_bridge_state.duplicate(true)
	var safe_bridge_state := _build_facility_damage_bridge_state(
		facility_state
	)
	if safe_bridge_state.is_empty():
		return {
			"accepted": false,
			"reason_code": "facility_damage_bridge_safe_boundary_failed",
		}
	if bridge_state_next.is_empty():
		bridge_state_next = safe_bridge_state
	elif (
		bridge_state_next.get("facility_slots", [])
		!= safe_bridge_state.get("facility_slots", [])
	):
		# The bridge owns its internal resolved-batch identity. Rebase only when
		# the authoritative slots changed outside the bridge; rebuilding the same
		# slots would otherwise mutate internal metadata on an exact replay.
		bridge_state_next = FacilityDamageBridge.rebase_state(
			bridge_state_next,
			safe_bridge_state.get("facility_state", {}) as Dictionary
		)
		if bridge_state_next.is_empty():
			return {
				"accepted": false,
				"reason_code": "facility_damage_bridge_rebase_failed",
			}
	var receipts: Array = []
	var newly_committed_receipts: Array = []
	var committed_receipt_count := 0
	var fizzle_receipt_count := 0
	for intent_variant in intents:
		var intent := intent_variant as Dictionary
		_facility_effect_attempt_count += 1
		var intent_report: Dictionary = FacilityDamageIntent.validation_report(
			intent
		)
		if not bool(intent_report.get("valid", false)):
			return {
				"accepted": false,
				"reason_code": "facility_damage_intent_invalid",
				"detail": intent_report,
			}
		var receipt_key := "%s|%s" % [
			str(intent.get("combat_receipt_id", "")),
			str(intent.get("target_facility_id", "")),
		]
		var fingerprint := str(intent.get("intent_fingerprint", ""))
		var prior_witness := witness_next.get(receipt_key, {}) as Dictionary
		var bridge_journal := (
			bridge_state_next.get("receipt_journal", {}) as Dictionary
		)
		var bridge_has_commit := bridge_journal.has(fingerprint)
		if processed_next.has(receipt_key):
			var prior := processed_next.get(receipt_key, {}) as Dictionary
			var replay_integrity := _facility_effect_entry_report(
				receipt_key,
				prior,
				prior_witness,
				bridge_journal
			)
			if not bool(replay_integrity.get("green", false)):
				var replay_reason := str(replay_integrity.get(
					"reason_code",
					"facility_damage_effect_integrity_invalid"
				))
				_register_facility_effect_integrity_violation(replay_reason)
				return {
					"accepted": false,
					"reason_code": replay_reason,
					"effect_integrity": replay_integrity,
				}
			if str(replay_integrity.get("input_fingerprint", "")) != fingerprint:
				_facility_effect_identity_collision_count += 1
				return {
					"accepted": false,
					"reason_code": "facility_damage_receipt_collision",
				}
			_facility_effect_replay_count += 1
			receipts.append(
				(prior.get("receipt", {}) as Dictionary).duplicate(true)
			)
			continue
		if not prior_witness.is_empty():
			_facility_effect_duplicate_commit_count += 1
			return {
				"accepted": false,
				"reason_code": "facility_damage_native_ledger_divergence",
			}
		if bridge_has_commit:
			_facility_effect_orphan_replay_count += 1
			return {
				"accepted": false,
				"reason_code": "facility_damage_outer_witness_missing_for_bridge_replay",
			}
		var applied := FacilityDamageBridge.apply_intent(
			bridge_state_next,
			intent
		)
		if not bool(applied.get("accepted", false)):
			var fizzle_reason := str(applied.get("reason_code", ""))
			var fizzle_receipt := (
				applied.get("receipt", {}) as Dictionary
			).duplicate(true)
			if (
				fizzle_reason not in [
					"facility_combat_damage_target_missing",
					"facility_combat_damage_target_not_occupied",
					"facility_combat_damage_generation_stale",
				]
				or not bool(
					FacilityDamageBridge.receipt_validation_report(
						fizzle_receipt
					).get("valid", false)
				)
			):
				return applied
			# A previously valid target can disappear earlier in the same atomic
			# combat boundary. Commit one zero-damage Fizzle Receipt and never
			# retarget; replay returns this receipt without a second effect.
			processed_next[receipt_key] = {
				"fingerprint": fingerprint,
				"receipt": fizzle_receipt.duplicate(true),
			}
			witness_next[receipt_key] = {
				"schema": FACILITY_EFFECT_WITNESS_SCHEMA,
				"input_fingerprint": fingerprint,
				"outcome_class": "fizzled",
				"receipt_fingerprint": str(fizzle_receipt.get(
					"receipt_fingerprint",
					""
				)),
			}
			receipts.append(fizzle_receipt.duplicate(true))
			newly_committed_receipts.append(fizzle_receipt.duplicate(true))
			fizzle_receipt_count += 1
			continue
		if bool(applied.get("duplicate", false)):
			_facility_effect_orphan_replay_count += 1
			return {
				"accepted": false,
				"reason_code": "facility_damage_unclassified_bridge_replay",
			}
		bridge_state_next = (
			applied.get("state", {}) as Dictionary
		).duplicate(true)
		var bridged_slots := applied.get(
			"facility_slots",
			[]
		) as Array
		var bridged_batch := PublicActionBatchCore.replace_facility_slots(
			public_batch_state,
			bridged_slots
		)
		if bridged_batch.is_empty():
			return {
				"accepted": false,
				"reason_code": "facility_damage_public_batch_slot_replace_failed",
			}
		public_batch_state = bridged_batch
		facility_state = PublicActionBatchCore.facility_substate(
			public_batch_state
		)
		var receipt := (
			applied.get("receipt", {}) as Dictionary
		).duplicate(true)
		processed_next[receipt_key] = {
			"fingerprint": fingerprint,
			"receipt": receipt.duplicate(true),
		}
		witness_next[receipt_key] = {
			"schema": FACILITY_EFFECT_WITNESS_SCHEMA,
			"input_fingerprint": fingerprint,
			"outcome_class": "committed",
			"receipt_fingerprint": str(receipt.get(
				"receipt_fingerprint",
				""
			)),
		}
		receipts.append(receipt.duplicate(true))
		newly_committed_receipts.append(receipt.duplicate(true))
		committed_receipt_count += 1
	var replaced := public_batch_state
	if replaced.is_empty():
		return {
			"accepted": false,
			"reason_code": "facility_damage_public_batch_replace_failed",
		}
	var next_integrity := _facility_effect_integrity_report(
		processed_next,
		witness_next,
		bridge_state_next
	)
	if not bool(next_integrity.get("green", false)):
		var next_reason := str(next_integrity.get(
			"reason_code",
			"facility_damage_effect_postcondition_invalid"
		))
		_register_facility_effect_integrity_violation(next_reason)
		return {
			"accepted": false,
			"reason_code": next_reason,
			"effect_integrity": next_integrity,
		}
	_processed_facility_damage_intents = processed_next
	_facility_effect_commit_witness = witness_next
	_facility_damage_bridge_state = bridge_state_next
	_combat_facility_damage_receipt_count += committed_receipt_count
	_combat_facility_damage_fizzle_count += fizzle_receipt_count
	return {
		"accepted": true,
		"reason_code": "facility_damage_intents_committed",
		"public_batch_state": replaced,
		"receipts": receipts,
		"newly_committed_receipts": newly_committed_receipts,
	}


func consume_v076_military_facility_damage_intents(intents: Array) -> Dictionary:
	# V076 is a consumer of the existing V075 facility-damage authority.  Keep
	# all HP/revision mutation, fizzle classification, and exact-once journals
	# inside this unique runtime Owner instead of duplicating them in Stage 4.
	for intent_variant in intents:
		if not (intent_variant is Dictionary):
			return {
				"accepted": false,
				"reason_code": "v076_military_facility_damage_intent_not_dictionary",
			}
		var intent := intent_variant as Dictionary
		if str(intent.get("damage_kind", "")) != "military_region_assault":
			return {
				"accepted": false,
				"reason_code": "v076_military_facility_damage_kind_invalid",
			}
	var applied := _apply_facility_damage_intents(
		_facility_state.duplicate(true),
		intents
	)
	if not bool(applied.get("accepted", false)):
		return {
			"accepted": false,
			"reason_code": str(applied.get(
				"reason_code",
				"v076_military_facility_damage_commit_rejected"
			)),
			"detail": applied.duplicate(true),
		}
	_facility_state = (
		applied.get("public_batch_state", _facility_state) as Dictionary
	).duplicate(true)
	_sync_facility_slots()
	_clear_v075_submission_caches()
	_clear_v075_track_projection_cache()
	var newly_committed := (
		applied.get("newly_committed_receipts", []) as Array
	).duplicate(true)
	_emit_facility_damage_events(newly_committed)
	var receipts := (applied.get("receipts", []) as Array).duplicate(true)
	return {
		"accepted": true,
		"reason_code": "v076_military_facility_damage_intents_consumed",
		"duplicate": not receipts.is_empty() and newly_committed.is_empty(),
		"receipt_count": receipts.size(),
		"newly_committed_receipt_count": newly_committed.size(),
		"receipts": receipts,
		"newly_committed_receipts": newly_committed,
	}


func _facility_effect_integrity_report(
	processed: Dictionary,
	witnesses: Dictionary,
	bridge_state: Dictionary
) -> Dictionary:
	var invalid_bridge_state_count := 0
	var invalid_processed_entry_count := 0
	var invalid_witness_count := 0
	var ledger_divergence_count := 0
	var committed_witness_count := 0
	var fizzled_witness_count := 0
	var first_reason := ""
	var bridge_journal: Dictionary = {}
	if not bridge_state.is_empty():
		var bridge_report := FacilityDamageBridge.validation_report(bridge_state)
		if not bool(bridge_report.get("valid", false)):
			invalid_bridge_state_count += 1
			first_reason = "facility_damage_bridge_state_integrity_invalid"
		else:
			bridge_journal = (
				bridge_state.get("receipt_journal", {}) as Dictionary
			)
	elif not processed.is_empty() or not witnesses.is_empty():
		ledger_divergence_count += 1
		first_reason = "facility_damage_bridge_ledger_divergence"

	var seen_fingerprints := {}
	var committed_fingerprints := {}
	for key_variant in processed.keys():
		var receipt_key := str(key_variant)
		var entry := _facility_effect_entry_report(
			receipt_key,
			processed.get(key_variant),
			witnesses.get(receipt_key),
			bridge_journal
		)
		if not bool(entry.get("green", false)):
			var category := str(entry.get("category", "ledger"))
			if category == "processed":
				invalid_processed_entry_count += 1
			elif category == "witness":
				invalid_witness_count += 1
			else:
				ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = str(entry.get(
					"reason_code",
					"facility_damage_effect_integrity_invalid"
				))
			continue
		var fingerprint := str(entry.get("input_fingerprint", ""))
		if seen_fingerprints.has(fingerprint):
			ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = "facility_damage_duplicate_fingerprint_binding"
			continue
		seen_fingerprints[fingerprint] = true
		var outcome_class := str(entry.get("outcome_class", ""))
		if outcome_class == "committed":
			committed_witness_count += 1
			committed_fingerprints[fingerprint] = true
		else:
			fizzled_witness_count += 1

	for key_variant in witnesses.keys():
		if not processed.has(str(key_variant)):
			ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = "facility_damage_native_ledger_divergence"

	for fingerprint_variant in bridge_journal.keys():
		if not committed_fingerprints.has(str(fingerprint_variant)):
			ledger_divergence_count += 1
			if first_reason.is_empty():
				first_reason = "facility_damage_bridge_ledger_divergence"

	var violation_count := (
		invalid_bridge_state_count
		+ invalid_processed_entry_count
		+ invalid_witness_count
		+ ledger_divergence_count
	)
	return {
		"schema": "V075FacilityEffectIntegrityReportV1",
		"green": violation_count == 0,
		"reason_code": (
			"facility_damage_effect_integrity_green"
			if violation_count == 0
			else first_reason
		),
		"processed_count": processed.size(),
		"witness_count": witnesses.size(),
		"committed_witness_count": committed_witness_count,
		"fizzled_witness_count": fizzled_witness_count,
		"bridge_commit_count": bridge_journal.size(),
		"invalid_bridge_state_count": invalid_bridge_state_count,
		"invalid_processed_entry_count": invalid_processed_entry_count,
		"invalid_witness_count": invalid_witness_count,
		"ledger_divergence_count": ledger_divergence_count,
		"violation_count": violation_count,
	}


func _facility_effect_entry_report(
	receipt_key: String,
	processed_variant: Variant,
	witness_variant: Variant,
	bridge_journal: Dictionary
) -> Dictionary:
	if not (processed_variant is Dictionary):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_entry_invalid"
		)
	var processed := processed_variant as Dictionary
	if not _facility_dictionary_has_exact_fields(
		processed,
		FACILITY_EFFECT_PROCESSED_FIELDS
	):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_entry_shape_invalid"
		)
	var fingerprint_variant: Variant = processed.get("fingerprint")
	if not _facility_fingerprint_valid(fingerprint_variant):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_fingerprint_invalid"
		)
	var fingerprint := str(fingerprint_variant)
	var receipt_variant: Variant = processed.get("receipt")
	if not (receipt_variant is Dictionary):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_invalid"
		)
	var receipt := receipt_variant as Dictionary
	if not bool(
		FacilityDamageBridge.receipt_validation_report(receipt).get(
			"valid",
			false
		)
	):
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_invalid"
		)
	if str(receipt.get("intent_fingerprint", "")) != fingerprint:
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_fingerprint_divergence"
		)
	var expected_key := "%s|%s" % [
		str(receipt.get("combat_receipt_id", "")),
		str(receipt.get("target_facility_id", "")),
	]
	if receipt_key.is_empty() or receipt_key != expected_key:
		return _facility_effect_entry_failure(
			"processed",
			"facility_damage_processed_receipt_key_divergence"
		)

	if not (witness_variant is Dictionary):
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_missing_for_native_replay"
		)
	var witness := witness_variant as Dictionary
	if not _facility_dictionary_has_exact_fields(
		witness,
		FACILITY_EFFECT_WITNESS_FIELDS
	):
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_shape_invalid"
		)
	if str(witness.get("schema", "")) != FACILITY_EFFECT_WITNESS_SCHEMA:
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_schema_invalid"
		)
	if str(witness.get("input_fingerprint", "")) != fingerprint:
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_replay_witness_collision"
		)
	var outcome_class := str(witness.get("outcome_class", ""))
	if outcome_class not in FACILITY_EFFECT_OUTCOMES:
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_outcome_invalid"
		)
	var receipt_fingerprint_variant: Variant = witness.get(
		"receipt_fingerprint"
	)
	if not _facility_fingerprint_valid(receipt_fingerprint_variant):
		return _facility_effect_entry_failure(
			"witness",
			"facility_damage_witness_receipt_fingerprint_invalid"
		)
	var receipt_fingerprint := str(receipt_fingerprint_variant)
	if str(receipt.get("receipt_fingerprint", "")) != receipt_fingerprint:
		return _facility_effect_entry_failure(
			"ledger",
			"facility_damage_processed_witness_receipt_divergence"
		)

	var bridge_has_commit := bridge_journal.has(fingerprint)
	if outcome_class == "committed":
		if not bool(receipt.get("accepted", false)) or not bridge_has_commit:
			return _facility_effect_entry_failure(
				"ledger",
				"facility_damage_bridge_ledger_divergence"
			)
		var bridge_receipt_variant: Variant = bridge_journal.get(fingerprint)
		if not (bridge_receipt_variant is Dictionary):
			return _facility_effect_entry_failure(
				"ledger",
				"facility_damage_bridge_receipt_invalid"
			)
		var bridge_receipt := bridge_receipt_variant as Dictionary
		if (
			not bool(FacilityDamageBridge.receipt_validation_report(
				bridge_receipt
			).get("valid", false))
			or bridge_receipt != receipt
		):
			return _facility_effect_entry_failure(
				"ledger",
				"facility_damage_bridge_receipt_collision"
			)
	elif bool(receipt.get("accepted", true)) or bridge_has_commit:
		return _facility_effect_entry_failure(
			"ledger",
			"facility_damage_bridge_ledger_divergence"
		)

	return {
		"green": true,
		"reason_code": "facility_damage_effect_entry_green",
		"category": "",
		"input_fingerprint": fingerprint,
		"outcome_class": outcome_class,
	}


func _facility_effect_entry_failure(
	category: String,
	reason_code: String
) -> Dictionary:
	return {
		"green": false,
		"reason_code": reason_code,
		"category": category,
		"input_fingerprint": "",
		"outcome_class": "",
	}


func _facility_dictionary_has_exact_fields(
	value: Dictionary,
	fields: Array
) -> bool:
	if value.size() != fields.size():
		return false
	for field_variant in fields:
		if not value.has(str(field_variant)):
			return false
	return true


func _facility_fingerprint_valid(value: Variant) -> bool:
	if not (value is String):
		return false
	var fingerprint := str(value)
	return (
		fingerprint.length() == 64
		and fingerprint == fingerprint.to_lower()
		and fingerprint.is_valid_hex_number(false)
	)


func _register_facility_effect_integrity_violation(
	reason_code: String
) -> void:
	if reason_code in [
		"facility_damage_native_ledger_divergence",
		"facility_damage_duplicate_fingerprint_binding",
	]:
		_facility_effect_duplicate_commit_count += 1
	elif "collision" in reason_code or "fingerprint" in reason_code:
		_facility_effect_identity_collision_count += 1
	else:
		_facility_effect_orphan_replay_count += 1


func _build_facility_damage_bridge_state(
	facility_state: Dictionary
) -> Dictionary:
	var players := (
		facility_state.get("player_ids", []) as Array
	).duplicate()
	var hidden_order := (
		facility_state.get(
			"frozen_hidden_lead_order_at_batch_lock",
			[]
		) as Array
	).duplicate()
	if players.is_empty() or hidden_order.is_empty():
		return {}
	var empty_queues := {}
	for player_id_variant in players:
		empty_queues[str(player_id_variant)] = []
	var bridge_token := str(
		facility_state.get("batch_id", "")
	).sha256_text().left(24)
	var safe_state := FacilityCore.lock_batch(
		"batch.v075.combat.bridge.%s" % bridge_token,
		players,
		hidden_order,
		empty_queues,
		_facility_slots_from_state(facility_state),
		bool(facility_state.get(
			"production_runtime_connected",
			false
		))
	)
	if safe_state.is_empty() or str(
		safe_state.get("status", "")
	) != "resolved":
		return {}
	return FacilityDamageBridge.create_state(safe_state)


func _facility_slots_from_state(facility_state: Dictionary) -> Array:
	var slots := facility_state.get("facility_slots", {}) as Dictionary
	var slot_ids: Array[String] = []
	for slot_id_variant in slots.keys():
		slot_ids.append(str(slot_id_variant))
	slot_ids.sort()
	var result: Array = []
	for slot_id in slot_ids:
		result.append(
			(slots.get(slot_id, {}) as Dictionary).duplicate(true)
		)
	return result

func _public_facilities_from_batch_state(state: Dictionary) -> Array:
	var facility_state := state.get("facility_substate", {}) as Dictionary
	if facility_state.is_empty():
		return []
	var slots := facility_state.get("facility_slots", {}) as Dictionary
	var slot_ids: Array[String] = []
	for slot_id_variant in slots.keys():
		slot_ids.append(str(slot_id_variant))
	slot_ids.sort()
	var rows: Array = []
	for slot_id in slot_ids:
		var row := _v075_public_facility_row(
			slots.get(slot_id, {}) as Dictionary
		)
		if _facility_is_publicly_occupied(row):
			rows.append(row)
	return rows


func _public_action_receipt(
	action_receipt: Dictionary,
	combat_result: Dictionary,
	resolved: bool
) -> Dictionary:
	var domain := str(action_receipt.get("action_domain", "facility"))
	var outcome_id := str(action_receipt.get("outcome_id", ""))
	var reason_code := str(action_receipt.get("reason_code", ""))
	if domain in ["monster", "military"]:
		outcome_id = (
			"%s_action_resolved" % domain
			if resolved
			else "%s_action_fizzled" % domain
		)
		reason_code = str(combat_result.get("reason_code", reason_code))
	return {
		"accepted": true,
		"combat_receipt_id": str(action_receipt.get("receipt_id", "")),
		"anonymous_action_id": str(action_receipt.get(
			"anonymous_action_id",
			""
		)),
		"action_domain": domain,
		"event_kind": str(combat_result.get("event_kind", "")),
		"outcome_id": outcome_id,
		"reason_code": reason_code,
		"facility_created": bool(action_receipt.get("facility_created", false)),
		"facility_upgraded": bool(action_receipt.get("facility_upgraded", false)),
		"facility_repaired": bool(action_receipt.get("facility_repaired", false)),
		"asset_reservation_released": not resolved,
		"normal_card_destination": "discard",
		"action_slot_refunded": false,
		"combat_public_result": (
			combat_result.get("combat_receipt", {}) as Dictionary
		).duplicate(true),
	}


func _attach_public_facility_resolution_fields(
	receipt: Dictionary,
	action: Dictionary
) -> void:
	# These are public aftermath facts, not private card/actor bindings.  Keep
	# the source instance and owner out of the projection while giving the
	# resolution theater enough information to name the facility, target region,
	# action mode, and visible effect.
	var binding := action.get("card_action_binding", {}) as Dictionary
	var nested_action := action.get("facility_action", {}) as Dictionary
	for field_name in [
		"facility_type",
		"industry_id",
		"facility_action_mode",
		"target_region_id",
		"target_slot_id",
	]:
		var value := str(action.get(field_name, ""))
		if value.is_empty():
			value = str(binding.get(field_name, ""))
		if value.is_empty():
			value = str(nested_action.get(field_name, ""))
		if value.is_empty() and field_name == "target_region_id":
			value = str(action.get("region_id", binding.get(
				"region_id",
				nested_action.get("region_id", "")
			)))
		if value.is_empty() and field_name == "target_slot_id":
			value = str(action.get("slot_id", binding.get(
				"slot_id",
				nested_action.get("slot_id", "")
			)))
		if not value.is_empty():
			receipt[field_name] = value
	var mode := str(receipt.get("facility_action_mode", ""))
	receipt["public_effect_label"] = {
		"BUILD_NEW": "设施建成",
		"UPGRADE_OWN": "设施升级",
		"REPAIR_OWN": "设施修复",
	}.get(mode, "设施效果已展示")


func _publish_combat_event(
	event_kind: String,
	payload: Dictionary,
	observer_correlation_id: String,
	source_receipt_id: String,
	source_receipt_fingerprint: String,
	source_authority_sequence: int,
	presentation_ordinal: int = 0
) -> void:
	# Public, presentation, and telemetry observers advance synchronously below
	# without necessarily emitting a player snapshot.  Clear any prior debug
	# aggregate before validation and again after all observers have consumed it.
	_invalidate_v075_debug_snapshot_cache()
	if (
		event_kind.is_empty()
		or observer_correlation_id.is_empty()
		or source_receipt_id.is_empty()
		or not PresentationReceiptIdentity.valid_sha256(
			source_receipt_fingerprint
		)
		or source_authority_sequence < 0
		or presentation_ordinal < 0
	):
		_presentation_identity_rejection_count += 1
		return
	var rejection_count_before := _v075_public_card_identity_rejection_count
	var receipt := _public_combat_payload(payload)
	if _v075_public_card_identity_rejection_count != rejection_count_before:
		return
	if _private_card_identity_leak_count(receipt) > 0:
		# `_public_combat_payload` normally rejects before this point. Keep the
		# emission boundary fail-closed if the sanitizer contract ever regresses.
		_register_private_card_identity_rejection(
			_private_card_identity_leak_count(receipt)
		)
		return
	receipt["combat_receipt_id"] = observer_correlation_id
	receipt["event_kind"] = event_kind
	receipt["ruleset_id"] = V075_RULESET_ID
	receipt["batch_id"] = _batch_id()
	var presentation_receipt := PresentationReceiptIdentity.build_public(
		source_receipt_id,
		source_receipt_fingerprint,
		source_authority_sequence,
		event_kind,
		presentation_ordinal,
		V075_RULESET_ID,
		_match_id,
		receipt,
		observer_correlation_id
	)
	var presentation_validation := PresentationReceiptIdentity.validate(
		presentation_receipt
	)
	if not bool(presentation_validation.get("valid", false)):
		_presentation_identity_rejection_count += 1
		return
	_combat_public_receipt_count += 1
	_combat_public_history.append(receipt.duplicate(true))
	resolution_presented.emit(receipt.duplicate(true))
	combat_presentation_receipt_ready.emit(
		presentation_receipt.duplicate(true)
	)
	_invalidate_v075_debug_snapshot_cache()


func _publish_private_skill_public_results(
	public_results: Array,
	source_receipts: Array
) -> void:
	for source_index in range(public_results.size()):
		var public_result := public_results[source_index] as Dictionary
		var source_receipt := (
			source_receipts[source_index] as Dictionary
			if source_index < source_receipts.size()
			else {}
		)
		_publish_combat_event(
			"monster_private_skill_resolved",
			public_result,
			str(public_result.get("public_result_id", "")),
			str(source_receipt.get("receipt_id", "")),
			str(source_receipt.get("receipt_fingerprint", "")),
			int(source_receipt.get("state_revision", -1))
		)


func consume_combat_presentation_cue(cue: Dictionary) -> Dictionary:
	return _combat_telemetry_bridge.call(
		"consume_public_cue",
		cue,
		_batch_id()
	) as Dictionary


func combat_presentation_consumer() -> Node:
	return _combat_presentation_consumer


func _connect_combat_observers() -> void:
	if not is_instance_valid(_combat_presentation_consumer):
		_combat_presentation_consumer = CombatPresentationConsumer.new()
		_combat_presentation_consumer.name = "V075CombatPresentationConsumer"
		add_child(_combat_presentation_consumer)
	var telemetry_receipt := Callable(
		_combat_telemetry_bridge,
		"consume_public_receipt"
	)
	if not resolution_presented.is_connected(telemetry_receipt):
		resolution_presented.connect(telemetry_receipt)
	var presentation_receipt := Callable(
		_combat_presentation_consumer,
		"consume_receipt"
	)
	if not combat_presentation_receipt_ready.is_connected(
		presentation_receipt
	):
		combat_presentation_receipt_ready.connect(presentation_receipt)
	var telemetry_cue := Callable(
		_combat_telemetry_bridge,
		"consume_public_cue"
	)
	if not _combat_presentation_consumer.is_connected(
		"presentation_cue_ready",
		telemetry_cue
	):
		_combat_presentation_consumer.connect(
			"presentation_cue_ready",
			telemetry_cue
		)


func _emit_facility_damage_events(receipts: Array) -> void:
	for receipt_variant in receipts:
		var receipt := receipt_variant as Dictionary
		var payload := receipt.duplicate(true)
		payload["facility_type"] = str(
			receipt.get(
				"facility_type",
				receipt.get("target_facility_type", "")
			)
		)
		payload["damage_amount"] = int(receipt.get("applied_damage", 0))
		payload["damage_before"] = int(
			receipt.get("damage_points_before", 0)
		)
		payload["damage_after"] = int(
			receipt.get("damage_points_after", 0)
		)
		payload["facility_damage_state"] = "damaged"
		if not bool(receipt.get("accepted", false)):
			payload["facility_damage_state"] = "fizzled"
			_publish_combat_event(
				"facility_combat_damage_fizzled",
				payload,
				"facility.fizzle.%s.%s" % [
					str(receipt.get("combat_receipt_id", "")),
					str(receipt.get("target_facility_id", "")),
				],
				str(receipt.get("receipt_id", "")),
				str(receipt.get("receipt_fingerprint", "")),
				int(receipt.get("bridge_revision_after", -1))
			)
			continue
		if bool(receipt.get("facility_destroyed", false)):
			payload["facility_damage_state"] = "destroyed"
			payload["destroyed"] = true
		_publish_combat_event(
			"facility_combat_damaged",
			payload,
			"facility.%s.%s" % [
				str(receipt.get("combat_receipt_id", "")),
				str(receipt.get("target_facility_id", "")),
			],
			str(receipt.get("receipt_id", "")),
			str(receipt.get("receipt_fingerprint", "")),
			int(receipt.get("bridge_revision_after", -1))
		)


func _capture_combat_transaction_state() -> Dictionary:
	return {
		"facility_damage_bridge_state": (
			_facility_damage_bridge_state.duplicate(true)
		),
		"processed_facility_damage_intents": (
			_processed_facility_damage_intents.duplicate(true)
		),
		"facility_effect_commit_witness": (
			_facility_effect_commit_witness.duplicate(true)
		),
		"combat_facility_damage_receipt_count": (
			_combat_facility_damage_receipt_count
		),
		"combat_facility_damage_fizzle_count": (
			_combat_facility_damage_fizzle_count
		),
		"combat_public_receipt_count": _combat_public_receipt_count,
		"combat_public_history": _combat_public_history.duplicate(true),
		"presentation_identity_rejection_count": (
			_presentation_identity_rejection_count
		),
		"v076_monster_production_receipt_fingerprint_by_id": (
			_v076_monster_production_receipt_fingerprint_by_id.duplicate(true)
		),
		"v076_monster_production_commit_count": (
			_v076_monster_production_commit_count
		),
		"v076_monster_production_duplicate_count": (
			_v076_monster_production_duplicate_count
		),
		"v076_monster_production_collision_count": (
			_v076_monster_production_collision_count
		),
	}


func _restore_combat_transaction_state(checkpoint: Dictionary) -> void:
	_facility_damage_bridge_state = (
		checkpoint.get("facility_damage_bridge_state", {}) as Dictionary
	).duplicate(true)
	_processed_facility_damage_intents = (
		checkpoint.get(
			"processed_facility_damage_intents",
			{}
		) as Dictionary
	).duplicate(true)
	_facility_effect_commit_witness = (
		checkpoint.get("facility_effect_commit_witness", {}) as Dictionary
	).duplicate(true)
	_combat_facility_damage_receipt_count = int(
		checkpoint.get("combat_facility_damage_receipt_count", 0)
	)
	_combat_facility_damage_fizzle_count = int(
		checkpoint.get("combat_facility_damage_fizzle_count", 0)
	)
	_combat_public_receipt_count = int(
		checkpoint.get("combat_public_receipt_count", 0)
	)
	_combat_public_history = (
		checkpoint.get("combat_public_history", []) as Array
	).duplicate(true)
	_presentation_identity_rejection_count = int(
		checkpoint.get("presentation_identity_rejection_count", 0)
	)
	_v076_monster_production_receipt_fingerprint_by_id = (
		checkpoint.get(
			"v076_monster_production_receipt_fingerprint_by_id",
			{}
		) as Dictionary
	).duplicate(true)
	_v076_monster_production_commit_count = int(checkpoint.get(
		"v076_monster_production_commit_count",
		0
	))
	_v076_monster_production_duplicate_count = int(checkpoint.get(
		"v076_monster_production_duplicate_count",
		0
	))
	_v076_monster_production_collision_count = int(checkpoint.get(
		"v076_monster_production_collision_count",
		0
	))
	# Transaction checkpoints are also used by exact-once/fail-closed probes.
	# Restoring authority must invalidate any aggregate built from the displaced
	# ledgers, counters, public history, presentation, or telemetry state.
	_invalidate_v075_debug_snapshot_cache()


func _rollback_combat_transaction(
	combat_checkpoint: Dictionary,
	runtime_checkpoint: Dictionary
) -> Dictionary:
	var combat_result := {}
	if (
		is_instance_valid(_combat_owner)
		and _combat_owner.has_method("rollback_checkpoint")
		and not combat_checkpoint.is_empty()
	):
		combat_result = _combat_owner.call(
			"rollback_checkpoint",
			combat_checkpoint
		) as Dictionary
	_restore_combat_transaction_state(runtime_checkpoint)
	var accepted := _rollback_result_accepted(combat_result)
	return {
		"accepted": accepted,
		"reason_code": (
			"combat_transaction_rolled_back"
			if accepted
			else "combat_owner_rollback_failed"
		),
		"combat_result": combat_result.duplicate(true),
	}


func _public_combat_payload(source: Dictionary) -> Dictionary:
	var result := {}
	var public_target := source.get("public_target", {}) as Dictionary
	var public_result := source.get("public_result", {}) as Dictionary
	for field_name in PUBLIC_COMBAT_FIELDS:
		if source.has(field_name):
			result[field_name] = _pure_copy(source.get(field_name))
		elif public_target.has(field_name):
			result[field_name] = _pure_copy(public_target.get(field_name))
		elif public_result.has(field_name):
			result[field_name] = _pure_copy(public_result.get(field_name))
	var leak_count := _private_card_identity_leak_count(result)
	if leak_count > 0:
		_register_private_card_identity_rejection(leak_count)
		return {}
	return result


func _private_card_identity_leak_count(value: Variant) -> int:
	if (
		not is_instance_valid(_combat_projection_adapter)
		or not _combat_projection_adapter.has_method(
			"private_card_identity_leak_count"
		)
	):
		return 1
	return int(_combat_projection_adapter.call(
		"private_card_identity_leak_count",
		value
	))


func _register_private_card_identity_rejection(count: int) -> void:
	var positive_count := maxi(1, count)
	# Privacy rejection is deliberately fail-closed and returns no projection,
	# but its two audit counters must never remain hidden behind an old cache.
	_invalidate_v075_debug_snapshot_cache()
	_v075_public_card_identity_rejection_count += positive_count
	_hidden_info_violation_count += positive_count


func _combat_player_private_facts(
	viewer_id: String,
	published_legal_actions: Array
) -> Dictionary:
	var military_selected := false
	for card_variant in (_dbg_projection(viewer_id).get(
		"facts",
		{}
	) as Dictionary).get("hand", []) as Array:
		if CardDefinitionsV075.card_domain(
			str((card_variant as Dictionary).get("card_type", ""))
		) == "military":
			military_selected = true
			break
	var has_region := false
	var has_monster := false
	var military_options: Array[Dictionary] = []
	for option_variant in published_legal_actions:
		var option := option_variant as Dictionary
		if str(option.get("action_domain", "")) != "military":
			continue
		var private_option := _military_private_option(option, viewer_id)
		if private_option.is_empty():
			continue
		military_options.append(private_option)
		if str(option.get("task_kind", "")) == "assault_region":
			has_region = true
		elif str(option.get("task_kind", "")) == "assault_monster":
			has_monster = true
	return {
		"military_card_selected": military_selected,
		"can_assault_region": has_region,
		"can_assault_monster": has_monster,
		"military_options": military_options,
	}


func _combat_ai_private_facts(actor_id: String) -> Dictionary:
	var monster_options_by_card: Dictionary = {}
	var military_options_by_card: Dictionary = {}
	var military_options: Array[Dictionary] = []
	for option_variant in legal_card_actions(actor_id):
		var option := option_variant as Dictionary
		var card_id := str(option.get("card_instance_id", ""))
		var domain := str(option.get("action_domain", ""))
		if domain == "monster":
			var default_row := {
				"card_instance_id": card_id,
				"card_definition_id": str(option.get("card_definition_id", "")),
				"card_rank": int(option.get("card_rank", 0)),
				"options": [],
			}
			var row := monster_options_by_card.get(
				card_id,
				default_row
			) as Dictionary
			var option_rows := row.get("options", []) as Array
			option_rows.append(option.duplicate(true))
			row["options"] = option_rows
			monster_options_by_card[card_id] = row
		elif domain == "military":
			var private_option := _military_private_option(option, actor_id)
			if private_option.is_empty():
				continue
			military_options.append(private_option)
			var default_row := {
				"card_instance_id": card_id,
				"card_definition_id": str(option.get("card_definition_id", "")),
				"options": [],
			}
			var row := military_options_by_card.get(
				card_id,
				default_row
			) as Dictionary
			var option_rows := row.get("options", []) as Array
			option_rows.append(private_option.duplicate(true))
			row["options"] = option_rows
			military_options_by_card[card_id] = row
	var owned: Array = []
	var zone := _v075_owner_skill_zone(
		actor_id,
		_public_occupied_facilities()
	)
	for source_variant in zone:
		var source := (source_variant as Dictionary).duplicate(true)
		var skills: Array = []
		var source_skills: Variant = source.get("skills", [])
		if source_skills is Array:
			for skill_variant in source_skills as Array:
				var skill := (skill_variant as Dictionary).duplicate(true)
				var contract := skill.get("target_contract", {}) as Dictionary
				skill["target_contract"] = _ai_target_contract(
					str(contract.get("target_kind", ""))
				)
				skills.append(skill)
		source["private_skills"] = skills
		source.erase("skills")
		owned.append(source)
	var asset_view := ASSET_BATCH_CORE.monster_skill_available_asset_view(
		_asset_state,
		actor_id
	)
	return {
		"viewer_player_id": actor_id,
		"monster_mode_capabilities": CapabilityCatalog.monster_card_modes(),
		"military_mission_capabilities": CapabilityCatalog.military_mission_kinds(),
		"monster_card_options": monster_options_by_card.values(),
		"military_card_options": military_options_by_card.values(),
		"military_options": military_options,
		"owned_monsters": owned,
		"available_unreserved_assets": (
			asset_view.get("own_available_assets", {}) as Dictionary
		).duplicate(true),
	}


func _combat_ai_public_facts() -> Dictionary:
	return {
		"phase": str(_combat_owner.call("debug_snapshot").get(
			"phase",
			"batch_active"
		)),
		"facilities": _public_occupied_facilities(),
		"monsters": _v075_public_monsters(),
		"regions": _runtime_region_ids(),
	}


func _military_private_option(
	option: Dictionary,
	owner_player_id: String
) -> Dictionary:
	var canonical: Dictionary = {}
	if bool(CombatCandidate.validation_report(option).get("valid", false)):
		canonical = option.duplicate(true)
	else:
		canonical = CombatCandidate.military_candidate(option, 0)
	if canonical.is_empty():
		return {}
	option = canonical
	var task_kind := str(option.get("task_kind", ""))
	var target_monster_id := str(option.get(
		"target_monster_source_instance_id",
		""
	))
	var target_generation := int(option.get("target_source_generation", 0))
	var primary_color := str(option.get("primary_color", ""))
	var primary_cost := int(option.get("primary_asset_cost", -1))
	if primary_cost < 0:
		return {}
	var asset_cost_by_color := (
		option.get("asset_cost", {}) as Dictionary
	).duplicate(true)
	var projected := {
		"option_id": str(option.get("option_id", "")),
		"candidate_id": str(option.get("candidate_id", "")),
		"candidate_fingerprint": str(option.get("candidate_fingerprint", "")),
		"owner_player_id": owner_player_id,
		"card_instance_id": str(option.get("card_instance_id", "")),
		"card_definition_id": str(option.get("card_definition_id", "")),
		"card_generation": int(option.get("card_generation", 0)),
		"card_action_binding": (
			option.get("card_action_binding", {}) as Dictionary
		).duplicate(true),
		"target_slot_id": str(option.get("target_slot_id", "")),
		"task_kind": task_kind,
		"target_region_id": str(option.get("target_region_id", "")),
		"target_monster_source_instance_id": target_monster_id,
		"asset_cost_by_color": asset_cost_by_color,
		"primary_color": primary_color,
		"asset_cost": primary_cost,
		"primary_asset_cost": primary_cost,
		"expected_world_revision": int(option.get("expected_world_revision", 0)),
		"military_target_envelope": (
			option.get("military_target_envelope", {}) as Dictionary
		).duplicate(true),
		"target_binding": (
			option.get("target_binding", {}) as Dictionary
		).duplicate(true),
		"enabled": true,
		"disabled_reason": "none",
		"action_domain": "military",
	}
	if task_kind == "assault_monster":
		projected["target_source_generation"] = target_generation
	else:
		projected["expected_region_revision"] = int(
			option.get("expected_region_revision", -1)
		)
	return projected


func _v075_ai_seat_label(actor_id: String) -> String:
	var seat_index := _player_ids.find(actor_id)
	return "AI玩家 %d" % maxi(1, seat_index)


func _v075_observation_forbidden_field_count(
	value: Variant,
	forbidden_fields: Array
) -> int:
	var count := 0
	if value is Dictionary:
		for key_variant in (value as Dictionary).keys():
			var key := str(key_variant)
			if forbidden_fields.has(key):
				count += 1
			count += _v075_observation_forbidden_field_count(
				(value as Dictionary).get(key_variant),
				forbidden_fields
			)
	elif value is Array:
		for item in value as Array:
			count += _v075_observation_forbidden_field_count(
				item,
				forbidden_fields
			)
	return count


func _v075_observation_unexpected_field_count(observation: Dictionary) -> int:
	var count := 0
	for key_variant in observation.keys():
		if not V076_AI_OBSERVATION_ALLOWED_FIELDS.has(str(key_variant)):
			count += 1
	return count


func _v075_record_ai_observation_witness(
	actor_id: String,
	observation: Dictionary
) -> Dictionary:
	if actor_id == _local_player_id or actor_id.is_empty():
		return {}
	var canonical := observation.get("canonical_observation", {}) as Dictionary
	var validation := V074AIMapAdapter.validation_report(canonical)
	if not bool(validation.get("valid", false)):
		return {}
	_v075_ai_observation_witness_sequence += 1
	var sequence := _v075_ai_observation_witness_sequence
	var row := {
		"schema": "V076AIObservationAuthorityWitnessV1",
		"witness_id": "ai.observation.%s.%04d" % [_match_id, sequence],
		"sequence": sequence,
		"batch_id": _batch_id(),
		"actor_id": actor_id,
		"viewer_id": str(canonical.get("viewer_id", "")),
		"observation_id": str(canonical.get("observation_id", "")),
		"adapter_id": str(canonical.get("adapter_id", "")),
		"visibility_scope_id": str(canonical.get("visibility_scope_id", "")),
		"authorization_revision": int(canonical.get(
			"authorization_revision", -1
		)),
		"source_revision": int(canonical.get("source_revision", -1)),
		"component_source_revisions": (
			canonical.get("source_revisions", {}) as Dictionary
		).duplicate(true),
		"source_fingerprint_by_domain": (
			canonical.get(
				"source_projection_fingerprints", {}
			) as Dictionary
		).duplicate(true),
		"allowed_field_manifest": (
			V076_AI_OBSERVATION_ALLOWED_FIELDS.duplicate()
		),
		"canonical_allowed_field_manifest": (
			V074AIMapAdapter.OBSERVATION_FIELDS.duplicate()
		),
		"canonical_observation_fingerprint": str(canonical.get(
			"observation_fingerprint", ""
		)),
		"outer_observation_sha256": (
			PresentationReceiptIdentity.canonical_sha256(observation)
		),
		"canonical_validation_reason": str(validation.get(
			"reason_code", "valid"
		)),
		"unexpected_top_level_field_count": (
			_v075_observation_unexpected_field_count(observation)
		),
		"forbidden_source_field_count": (
			_v075_observation_forbidden_field_count(
				canonical,
				V074AIMapAdapter.FORBIDDEN_INFORMATION_KEYS
			)
		),
		"private_leak_field_count": (
			_v075_observation_forbidden_field_count(
				observation,
				V076_AI_OBSERVATION_EXTRA_FORBIDDEN_FIELDS
			)
		),
		"combat_hidden_info_violation_count": int(observation.get(
			"combat_hidden_info_violation_count", 0
		)),
		"public_action_receipt_ids": [],
		"latest_public_action_receipt_id": "",
		"witness_fingerprint": "",
	}
	row["witness_fingerprint"] = V076StateCodec.fingerprint(
		_v076_without_field(row, "witness_fingerprint")
	)
	_v075_ai_observation_witness_by_actor[actor_id] = row.duplicate(true)
	_invalidate_v075_debug_snapshot_cache()
	return row


func _v075_bind_ai_public_action_witness(
	actor_id: String,
	public_action_receipt: Dictionary
) -> void:
	var witness := _v075_ai_observation_witness_by_actor.get(
		actor_id, {}
	) as Dictionary
	if witness.is_empty() or public_action_receipt.is_empty():
		return
	var receipt_id := str(public_action_receipt.get("receipt_id", ""))
	if receipt_id.is_empty():
		return
	var receipt_ids := witness.get("public_action_receipt_ids", []) as Array
	if not receipt_ids.has(receipt_id):
		receipt_ids.append(receipt_id)
	witness["public_action_receipt_ids"] = receipt_ids
	witness["latest_public_action_receipt_id"] = receipt_id
	witness["witness_fingerprint"] = (
		PresentationReceiptIdentity.canonical_sha256(
			_v076_without_field(witness, "witness_fingerprint")
		)
	)
	_v075_ai_observation_witness_by_actor[actor_id] = witness.duplicate(true)
	_invalidate_v075_debug_snapshot_cache()


func _v075_record_ai_public_action(
	actor_id: String,
	action_kind: String,
	reason_code: String = "",
	action_domain: String = "facility",
	card_queued: bool = false
) -> Dictionary:
	if actor_id == _local_player_id or actor_id.is_empty():
		return {}
	_v075_ai_public_action_sequence += 1
	var sequence := _v075_ai_public_action_sequence
	var row := {
		"schema": "V076AIPublicActionReceiptV1",
		"batch_id": _batch_id(),
		"receipt_id": "ai.public.%s.%02d" % [_batch_id(), sequence],
		"sequence": sequence,
		"actor_label": _v075_ai_seat_label(actor_id),
		"source_anchor": "ai_seat_%02d" % maxi(1, _player_ids.find(actor_id)),
		"action_kind": action_kind,
		"action_domain": action_domain,
		"status": "QUEUED" if card_queued else "PASS",
		"reason_code": reason_code,
		"public_card": card_queued and action_domain == "facility",
		"card_face_mode": "back" if card_queued and action_domain == "facility" else "none",
		"public_label": "一张匿名牌" if card_queued and action_domain == "facility" else "明确跳过",
		"target_public": "按公开结算顺序" if card_queued else "当前没有合法公开牌",
		"direct_action_public_effect": action_domain in ["monster", "military"],
	}
	_v075_ai_public_action_by_actor[actor_id] = row.duplicate(true)
	_v075_bind_ai_public_action_witness(actor_id, row)
	return row


func _v075_observed_option_matches(
	option: Dictionary,
	observed_actions: Array
) -> bool:
	var option_card_id := str(option.get("card_instance_id", ""))
	var option_slot_id := str(option.get("target_slot_id", ""))
	var option_region_id := str(option.get(
		"target_region_id",
		option.get("region_id", "")
	))
	for observed_variant in observed_actions:
		if not (observed_variant is Dictionary):
			continue
		var observed := observed_variant as Dictionary
		if str(observed.get("card_instance_id", "")) != option_card_id:
			continue
		var observed_slot_id := str(observed.get("target_slot_id", ""))
		var observed_region_id := str(observed.get(
			"target_region_id",
			observed.get("region_id", "")
		))
		if not observed_slot_id.is_empty() and observed_slot_id == option_slot_id:
			return true
		if not observed_region_id.is_empty() and observed_region_id == option_region_id:
			return true
	return false


func _auto_queue_and_lock(actor_id: String) -> Dictionary:
	if bool(_locked_by_player.get(actor_id, false)):
		return {
			"accepted": true,
			"reason_code": "submission_already_locked",
			"actor_id": actor_id,
		}
	if actor_id == _local_player_id and not _automate_local_human:
		if _clock_msec >= _submission_deadline_msec:
			_clock_msec = maxi(
				_opened_at_msec,
				_submission_deadline_msec - 1
			)
		return lock_player_submission(actor_id)
	_auto_request_private_skill(actor_id)
	var queue := _queued_by_player.get(actor_id, []) as Array
	if queue.is_empty():
		var acquisition := _auto_acquire_track_item(actor_id)
		if not bool(acquisition.get("accepted", false)):
			_v075_record_ai_public_action(
				actor_id,
				"PASS_NO_ACQUISITION",
				str(acquisition.get("reason_code", "acquisition_rejected"))
			)
			return acquisition
		# The Observation DTO is the AI's private read boundary.  The existing
		# legal-action query remains the typed target authority, but facility
		# candidates are accepted only when they are present in that observation.
		var observation := ai_observation(actor_id)
		if observation.is_empty():
			_v075_record_ai_public_action(
				actor_id,
				"PASS_OBSERVATION_FAILED",
				"canonical_ai_observation_failed"
			)
			return {
				"accepted": false,
				"reason_code": "canonical_ai_observation_failed",
				"actor_id": actor_id,
			}
		_v075_ai_observation_count_by_actor[actor_id] = int(
			_v075_ai_observation_count_by_actor.get(actor_id, 0)
		) + 1
		_v075_record_ai_observation_witness(actor_id, observation)
		var observed_actions := observation.get("legal_actions", []) as Array
		var queried := _auto_legal_actions(actor_id)
		var legal: Array = []
		for option_variant in queried:
			if not (option_variant is Dictionary):
				continue
			var option := option_variant as Dictionary
			var domain := str(option.get("action_domain", "facility"))
			if domain in ["monster", "military"]:
				legal.append(option.duplicate(true))
			elif _v075_observed_option_matches(option, observed_actions):
				legal.append(option.duplicate(true))
		for _action_index in range(V075_AUTO_ACTION_LIMIT):
			queue = _queued_by_player.get(actor_id, []) as Array
			var available := _auto_available_actions(actor_id, queue, legal)
			if available.is_empty():
				break
			var preferred := _preferred_v075_ai_action(available, actor_id)
			# A selector may decline every currently available binding. Lock the
			# legal empty submission instead of creating an invalid card target.
			if preferred.is_empty():
				break
			var action_domain := str(preferred.get("action_domain", "facility"))
			var combat_binding := (
				preferred
				if action_domain in ["monster", "military"]
				else {}
			)
			var queue_receipt := queue_card_action(
				actor_id,
				str(preferred.get("card_instance_id", "")),
				str(preferred.get("target_slot_id", "")),
				combat_binding
			)
			if not bool(queue_receipt.get("accepted", false)):
				_combat_ai_invalid_target_count += 1
				_v075_record_ai_public_action(
					actor_id,
					"PASS_COMMIT_REJECTED",
					str(queue_receipt.get("reason_code", "commit_rejected")),
					action_domain
				)
				return queue_receipt
			_v075_record_ai_public_action(
				actor_id,
				"PUBLIC_CARD_QUEUED" if action_domain == "facility" else "PRIVATE_DIRECT_ACTION_QUEUED",
				str(queue_receipt.get("reason_code", "queued")),
				action_domain,
				true
			)
			if str(preferred.get("action_domain", "")) == "military":
				if str(preferred.get("task_kind", "")) == "assault_region":
					_combat_ai_military_region_count += 1
				else:
					_combat_ai_military_monster_count += 1
	var locked := lock_player_submission(actor_id)
	if bool(locked.get("accepted", false)) and (
		_queued_by_player.get(actor_id, []) as Array
	).is_empty():
		_v075_record_ai_public_action(
			actor_id,
			"PASS_NO_LEGAL_CARD",
			"no_legal_public_card"
		)
		_emit_local_state()
	return locked


func _auto_available_actions(
	actor_id: String,
	queue: Array,
	legal: Array
) -> Array:
	var inherited := super._auto_available_actions(actor_id, queue, legal)
	var reserve := _v075_combat_asset_reserve_by_color(
		actor_id,
		queue,
		legal
	)
	var result: Array = []
	for option_variant in inherited:
		var option := option_variant as Dictionary
		if str(option.get("action_domain", "facility")) in [
			"monster",
			"military",
		] or _v075_action_preserves_combat_asset_reserve(
			actor_id,
			option,
			queue,
			reserve
		):
			result.append(option.duplicate(true))
	return result


func _v075_combat_asset_reserve_by_color(
	actor_id: String,
	queue: Array,
	legal: Array
) -> Dictionary:
	var reserve := {}
	for color_id in COLORS:
		reserve[color_id] = 0
	var players := _asset_state.get("players", {}) as Dictionary
	var available := (
		players.get(actor_id, {}) as Dictionary
	).get("assets", {}) as Dictionary
	var queued_card_ids := {}
	for binding_variant in queue:
		queued_card_ids[str((binding_variant as Dictionary).get(
			"card_instance_id",
			""
		))] = true
	# Keep one affordable combat opportunity alive per player/batch. Reserving
	# one card per color can starve the facility economy and is not the intended
	# first-sample policy.
	var selected_card_id := ""
	var selected_color := ""
	var selected_cost := 0
	var selected_domain := ""
	var seen_card_ids: Dictionary = {}
	for option_variant in legal:
		var option := option_variant as Dictionary
		var domain := str(option.get("action_domain", ""))
		if domain not in ["monster", "military"]:
			continue
		if (
			domain == "monster"
			and _v075_should_hold_monster_refresh(actor_id, option)
		):
			continue
		var card_id := str(option.get("card_instance_id", ""))
		if (
			card_id.is_empty()
			or queued_card_ids.has(card_id)
			or seen_card_ids.has(card_id)
		):
			continue
		seen_card_ids[card_id] = true
		var card := _card_in_hand(actor_id, card_id)
		if card.is_empty():
			continue
		var color_id := str(card.get("primary_color", ""))
		var cost := maxi(0, int(card.get("primary_asset_cost", 0)))
		if (
			color_id not in COLORS
			or cost == 0
			or cost > int(available.get(color_id, 0))
		):
			continue
		var better := selected_card_id.is_empty()
		if not better and cost < selected_cost:
			better = true
		if not better and cost == selected_cost:
			if domain == "monster" and selected_domain != "monster":
				better = true
			elif domain == selected_domain and card_id < selected_card_id:
				better = true
		if better:
			selected_card_id = card_id
			selected_color = color_id
			selected_cost = cost
			selected_domain = domain
	if not selected_card_id.is_empty():
		reserve[selected_color] = selected_cost
	return reserve


func _v075_action_preserves_combat_asset_reserve(
	actor_id: String,
	option: Dictionary,
	queue: Array,
	reserve: Dictionary
) -> bool:
	var players := _asset_state.get("players", {}) as Dictionary
	var player := players.get(actor_id, {}) as Dictionary
	var available := player.get("assets", {}) as Dictionary
	var committed := {}
	for color_id in COLORS:
		committed[color_id] = 0
	for binding_variant in queue:
		var binding := binding_variant as Dictionary
		var queued_card := _card_in_hand(
			actor_id,
			str(binding.get("card_instance_id", ""))
		)
		var queued_color := str(queued_card.get("primary_color", ""))
		if queued_color in COLORS:
			committed[queued_color] = int(committed.get(
				queued_color,
				0
			)) + int(queued_card.get("primary_asset_cost", 0))
	var candidate := _card_in_hand(
		actor_id,
		str(option.get("card_instance_id", ""))
	)
	var candidate_color := str(candidate.get("primary_color", ""))
	if candidate_color not in COLORS:
		return false
	committed[candidate_color] = int(committed.get(
		candidate_color,
		0
	)) + int(candidate.get("primary_asset_cost", 0))
	for color_id in COLORS:
		if (
			int(committed.get(color_id, 0))
			+ int(reserve.get(color_id, 0))
			> int(available.get(color_id, 0))
		):
			return false
	return true


func _auto_request_private_skill(actor_id: String) -> void:
	if not _combat_initialized:
		return
	# Private skills have a separate decision surface. Card transitions and
	# military missions must not hide a ready skill from the AI's instant lane.
	var chosen := _combat_ai_adapter.call(
		"choose_private_skill",
		_combat_ai_private_facts(actor_id),
		_combat_ai_public_facts()
	) as Dictionary
	if not bool(chosen.get("accepted", false)):
		return
	var action := chosen.get("action", {}) as Dictionary
	if str(action.get("action_kind", "")) != "monster_private_skill":
		return
	var source := _public_monster_by_id(str(action.get(
		"source_instance_id",
		""
	)))
	var source_generation := int(source.get("source_generation", 0))
	if (
		source.is_empty()
		or str(source.get("owner_player_id", "")) != actor_id
		or source_generation < 1
	):
		_combat_ai_invalid_target_count += 1
		return
	var request_parameters := action.duplicate(true)
	request_parameters["source_generation"] = source_generation
	var result := request_private_monster_skill(actor_id, request_parameters)
	if bool(result.get("accepted", false)):
		_combat_ai_private_skill_count += 1
	else:
		_combat_ai_invalid_target_count += 1


func _auto_maintenance(actor_id: String) -> void:
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	var pairs := facts.get("eligible_merge_pairs", []) as Array
	var advancing_monster_pair: Array = []
	var monster_pair: Array = []
	var warehouse_pair: Array = []
	var active_rank_by_family := {}
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
		):
			active_rank_by_family[str(source.get(
				"monster_family_id",
				""
			))] = int(source.get("rank", 0))
	for pair_variant in pairs:
		var pair := pair_variant as Array
		if pair.size() != 2:
			continue
		var left := _dbg_card_by_id(facts, str(pair[0]))
		var right := _dbg_card_by_id(facts, str(pair[1]))
		var left_domain := CardDefinitionsV075.card_domain(
			str(left.get("card_type", ""))
		)
		var right_domain := CardDefinitionsV075.card_domain(
			str(right.get("card_type", ""))
		)
		if left_domain == "monster" and right_domain == "monster":
			if monster_pair.is_empty():
				monster_pair = pair.duplicate()
			var family_id := CardDefinitionsV075.monster_family_id_from_card_type(
				str(left.get("card_type", ""))
			)
			if (
				active_rank_by_family.has(family_id)
				and int(left.get("level", 0)) + 1
				> int(active_rank_by_family.get(family_id, 0))
			):
				advancing_monster_pair = pair.duplicate()
				break
		elif (
			warehouse_pair.is_empty()
			and str(left.get("card_type", "")) == "warehouse"
			and str(right.get("card_type", "")) == "warehouse"
		):
			warehouse_pair = pair.duplicate()
	var selected_pair := advancing_monster_pair
	if selected_pair.is_empty():
		selected_pair = monster_pair
	if selected_pair.is_empty():
		selected_pair = warehouse_pair
	if selected_pair.is_empty() and not pairs.is_empty():
		selected_pair = (pairs[0] as Array).duplicate()
	if selected_pair.size() == 2:
		var merged := merge_normal_pair(
			actor_id,
			str(selected_pair[0]),
			str(selected_pair[1])
		)
		if not bool(merged.get("success", merged.get("accepted", false))):
			_fail("v075_auto_maintenance_merge_failed", merged)
			return
	finish_maintenance(actor_id)


func _process_submission() -> void:
	# The inherited submission loop performs several authoritative AI
	# acquisitions/queues/locks in one logical batch.  Coalesce only the
	# presentation signal while that batch runs; card ownership, Tick order,
	# receipt ledgers and RNG remain handled by the inherited authority.
	var was_coalesced := _projection_emit_coalesced
	_projection_emit_coalesced = true
	super._process_submission()
	_projection_emit_coalesced = was_coalesced
	if _projection_emit_pending and not _projection_emit_coalesced:
		if not _v076_projection_flush_scheduled:
			_v076_projection_flush_scheduled = true
			get_tree().create_timer(0.05).timeout.connect(
				_flush_v076_coalesced_projection
			)


func _process_maintenance() -> void:
	if _v076_world_time_enabled and bool(_v076_clock_phase().get("expired", false)):
		_v076_expire_maintenance()
		return
	# A maintenance boundary can cause each AI merge and completion receipt to
	# publish the same local projection.  Those repeated presentation rebuilds
	# used to make the authoritative handoff appear to take several seconds.
	# Reuse the inherited coalescing switch for this one authority-owned batch;
	# the final snapshot is still emitted after every AI maintenance decision has
	# committed, so no Tick/RNG/card/track state is skipped or reordered.
	var was_coalesced := _projection_emit_coalesced
	_projection_emit_coalesced = true
	super._process_maintenance()
	_projection_emit_coalesced = was_coalesced
	if _projection_emit_pending and not _projection_emit_coalesced:
		# Let the authority return the new batch/track phase first.  The existing
		# full viewer projection is scheduled on the next timer edge, keeping the
		# handoff responsive while retaining the same final state and receipt.
		if not _v076_projection_flush_scheduled:
			_v076_projection_flush_scheduled = true
			get_tree().create_timer(0.05).timeout.connect(
				_flush_v076_coalesced_projection
			)


func _flush_v076_coalesced_projection() -> void:
	_v076_projection_flush_scheduled = false
	if _projection_emit_coalesced or not _projection_emit_pending:
		return
	_projection_emit_pending = false
	_emit_local_state()


func _on_authoritative_track_advanced(receipt: Dictionary) -> void:
	_v076_last_track_advance_msec = Time.get_ticks_msec()
	_v076_last_track_advance_sequence = int(
		(_track_core.call("authoritative_scroll_sequence_v1")
		if _track_core != null and _track_core.has_method(
			"authoritative_scroll_sequence_v1"
		) else -1)
	)
	# Forward the immutable authority receipt on a presentation-only signal.  No
	# derived ETA, RNG value, or second track mutation is introduced here; the
	# Screen will map this exact lineage to the single Animation Director.
	_v076_track_presentation_receipt_count += 1
	_v076_last_track_presentation_receipt_id = str(receipt.get(
		"receipt_id",
		receipt.get("request_id", "")
	))
	# The authority receipt remains unchanged.  Its presentation-only duplicate
	# carries the committed Core sequence so a consumer never guesses identity
	# from a projection cache which may refresh on the following frame.
	var presentation_receipt := receipt.duplicate(true)
	var presentation_public_facts := (
		presentation_receipt.get("public_facts", {}) as Dictionary
	).duplicate(true)
	presentation_public_facts["authoritative_scroll_sequence"] = (
		_v076_last_track_advance_sequence
	)
	presentation_receipt["public_facts"] = presentation_public_facts
	track_presentation_receipt_ready.emit(presentation_receipt)


func v076_track_advance_timing_snapshot() -> Dictionary:
	return {
		"sequence": _v076_last_track_advance_sequence,
		"committed_msec": _v076_last_track_advance_msec,
		"authority_owned": true,
		"presentation_receipt_count": _v076_track_presentation_receipt_count,
		"last_presentation_receipt_id": (
			_v076_last_track_presentation_receipt_id
		),
	}


func _preferred_v075_ai_action(
	legal: Array,
	actor_id: String = ""
) -> Dictionary:
	if legal.is_empty():
		return {}
	var stable_actor_id := actor_id
	if stable_actor_id.is_empty() and not legal.is_empty():
		stable_actor_id = str(
			(legal[0] as Dictionary).get("actor_id", "")
		)
	var military_modes := CapabilityCatalog.military_mission_kinds()
	military_modes.reverse()
	var stable_number := int(
		stable_actor_id.sha256_text().substr(0, 8).hex_to_int()
	)
	if (stable_number + _batch_number) % 2 == 0:
		military_modes = CapabilityCatalog.military_mission_kinds()
	var held_refresh_option_ids: Dictionary = {}
	var held_refresh_merge_family_ids: Dictionary = {}
	var held_replace_option_ids: Dictionary = {}
	for option_variant in legal:
		var option := option_variant as Dictionary
		if _v075_should_hold_monster_refresh(actor_id, option):
			held_refresh_option_ids[str(option.get("option_id", ""))] = true
			var definition := CardDefinitionsV075.definition(
				str(option.get("card_definition_id", ""))
			)
			var merge_family_id := str(definition.get(
				"merge_family_id",
				""
			))
			if not merge_family_id.is_empty():
				held_refresh_merge_family_ids[merge_family_id] = true
		if _v075_should_hold_replace_for_active_pair(actor_id, option):
			held_replace_option_ids[str(option.get("option_id", ""))] = true
	var domain_modes: Array[Dictionary] = [
		{
			"domain": "monster",
			"mode": CapabilityCatalog.MONSTER_MODE_UPGRADE_EXISTING,
		},
		{
			"domain": "monster",
			"mode": CapabilityCatalog.MONSTER_MODE_REFRESH_EXISTING,
		},
		{
			"domain": "monster",
			"mode": CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW,
		},
		{
			"domain": "monster",
			"mode": CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING,
		},
	]
	for military_mode in military_modes:
		domain_modes.append({
			"domain": "military",
			"mode": military_mode,
		})
	for domain_mode in domain_modes:
		var domain := str(domain_mode.get("domain", ""))
		var selected_mode := str(domain_mode.get("mode", ""))
		var matching: Array = []
		for option_variant in legal:
			var option := option_variant as Dictionary
			if str(option.get("action_domain", "")) != domain:
				continue
			var mode := str(option.get(
				"monster_card_mode" if domain == "monster" else "task_kind",
				""
			))
			if mode == selected_mode:
				if (
					domain == "monster"
					and selected_mode == CapabilityCatalog.MONSTER_MODE_REFRESH_EXISTING
					and held_refresh_option_ids.has(str(option.get(
						"option_id",
						""
					)))
				):
					continue
				if (
					domain == "monster"
					and selected_mode == CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING
					and held_replace_option_ids.has(str(option.get(
						"option_id",
						""
					)))
				):
					continue
				matching.append(option.duplicate(true))
		if not matching.is_empty():
			if domain == "monster" and selected_mode == CapabilityCatalog.MONSTER_MODE_DEPLOY_NEW:
				return _preferred_monster_deployment_option(matching)
			if domain == "monster" and selected_mode == CapabilityCatalog.MONSTER_MODE_REPLACE_EXISTING:
				return _preferred_monster_replacement_option(
					matching,
					actor_id
				)
			return (matching[0] as Dictionary).duplicate(true)
	if held_refresh_option_ids.is_empty() and held_replace_option_ids.is_empty():
		return _preferred_v074_ai_action(legal)
	var fallback_legal: Array = []
	for option_variant in legal:
		var option := option_variant as Dictionary
		var option_id := str(option.get("option_id", ""))
		if (
			not held_refresh_option_ids.has(option_id)
			and not held_replace_option_ids.has(option_id)
		):
			fallback_legal.append(option.duplicate(true))
	if not fallback_legal.is_empty():
		return _preferred_v074_ai_action(fallback_legal)
	# Keep one visible card from the active rank-one family in hand while its
	# duplicate travels through the normal discard/reshuffle/draw lifecycle.
	# This uses only the owner's current hand and the public active source; it
	# never inspects or reorders the hidden draw pile.
	if not held_refresh_merge_family_ids.is_empty():
		return {}
	return {}


func _v075_should_hold_monster_refresh(
	actor_id: String,
	option: Dictionary
) -> bool:
	if (
		str(option.get("action_domain", "")) != "monster"
		or str(option.get("monster_card_mode", "")) != "REFRESH_EXISTING"
	):
		return false
	var card_definition := CardDefinitionsV075.definition(
		str(option.get("card_definition_id", ""))
	)
	if int(card_definition.get("level", 0)) != 1:
		return false
	if not _v075_actor_prefers_monster_upgrade(actor_id):
		return false
	var source_id := str(option.get("target_source_instance_id", ""))
	var source := _public_monster_by_id(source_id)
	if (
		source.is_empty()
		or str(source.get("owner_player_id", "")) != actor_id
		or str(source.get("status", "")) != "active"
		or int(source.get("rank", 0)) != 1
	):
		return false
	var family_id := CardDefinitionsV075.monster_family_id_from_card_type(
		str(card_definition.get("card_type", ""))
	)
	if family_id != str(source.get("monster_family_id", "")):
		return false
	return true


func _v075_should_hold_replace_for_active_pair(
	actor_id: String,
	option: Dictionary
) -> bool:
	if (
		str(option.get("action_domain", "")) != "monster"
		or str(option.get("monster_card_mode", "")) != "REPLACE_EXISTING"
		or not _v075_actor_prefers_monster_upgrade(actor_id)
	):
		return false
	var active_family_id := ""
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
			and int(source.get("rank", 0)) == 1
		):
			active_family_id = str(source.get("monster_family_id", ""))
			break
	if active_family_id.is_empty():
		return false
	var active_merge_family_id := "unit.monster.%s" % active_family_id
	var active_family_card_count := 0
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	for zone_name in ["hand", "discard"]:
		for card_variant in facts.get(zone_name, []) as Array:
			if str((card_variant as Dictionary).get(
				"merge_family_id",
				""
			)) == active_merge_family_id:
				active_family_card_count += 1
	return active_family_card_count >= 2


func _v075_actor_prefers_monster_upgrade(actor_id: String) -> bool:
	if actor_id.is_empty():
		return false
	# Stable cohorts let production AI exercise refresh/replace as well as the
	# longer duplicate-merge-upgrade plan without consulting hidden deck order.
	var stable_number := int(
		actor_id.sha256_text().substr(0, 8).hex_to_int()
	)
	if (
		stable_number % V075_MONSTER_UPGRADE_COHORT_MODULUS
		!= V075_MONSTER_UPGRADE_COHORT_BUCKET
	):
		return false
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if (
			str(source.get("owner_player_id", "")) == actor_id
			and str(source.get("status", "")) in ["active", "downed"]
			and int(source.get("rank", 0)) == 1
		):
			return true
	return false


func _preferred_monster_replacement_option(
	options: Array,
	actor_id: String
) -> Dictionary:
	var family_counts := {}
	var facts := _dbg_projection(actor_id).get("facts", {}) as Dictionary
	for zone_name in ["hand", "discard"]:
		for card_variant in facts.get(zone_name, []) as Array:
			var card := card_variant as Dictionary
			var card_type := str(card.get("card_type", ""))
			if CardDefinitionsV075.card_domain(card_type) != "monster":
				continue
			var family_id := (
				CardDefinitionsV075.monster_family_id_from_card_type(card_type)
			)
			family_counts[family_id] = int(family_counts.get(
				family_id,
				0
			)) + 1
	var best: Dictionary = {}
	var best_count := -1
	var best_key := ""
	for option_variant in options:
		var option := option_variant as Dictionary
		var definition := CardDefinitionsV075.definition(
			str(option.get("card_definition_id", ""))
		)
		var family_id := CardDefinitionsV075.monster_family_id_from_card_type(
			str(definition.get("card_type", ""))
		)
		var count := int(family_counts.get(family_id, 0))
		var stable_key := str(option.get("option_id", ""))
		if (
			best.is_empty()
			or count > best_count
			or (count == best_count and stable_key < best_key)
		):
			best = option.duplicate(true)
			best_count = count
			best_key = stable_key
	return best


func _preferred_monster_deployment_option(options: Array) -> Dictionary:
	var topology := MonsterAutonomyCore.topology_snapshot_from_map_receipt(
		_map_genesis_receipt
	)
	if not bool(topology.get("accepted", false)):
		return (options[0] as Dictionary).duplicate(true)
	var facilities := _public_occupied_facilities()
	var best := {}
	var best_score := -2147483648
	var best_key := ""
	for option_variant in options:
		var option := option_variant as Dictionary
		var score := _monster_deployment_route_score(
			option,
			topology,
			facilities
		)
		var stable_key := "%s|%s|%s" % [
			str(option.get("card_instance_id", "")),
			str(option.get("target_region_id", "")),
			str(option.get("option_id", "")),
		]
		if (
			best.is_empty()
			or score > best_score
			or (score == best_score and stable_key < best_key)
		):
			best = option.duplicate(true)
			best_score = score
			best_key = stable_key
	return best


func _monster_deployment_route_score(
	option: Dictionary,
	topology: Dictionary,
	public_facilities: Array
) -> int:
	var card_definition := CardDefinitionsV075.definition(
		str(option.get("card_definition_id", ""))
	)
	var family_id := CardDefinitionsV075.monster_family_id_from_card_type(
		str(card_definition.get("card_type", ""))
	)
	var source_definition := CombatCatalog.monster_source_definition(family_id)
	if source_definition.is_empty():
		return 0
	var preferred_color := str(
		source_definition.get("preferred_industry_color", "")
	)
	var actor_id := str(option.get("actor_id", ""))
	var start_region_id := str(option.get("target_region_id", ""))
	var nearest_path: Array = []
	for facility_variant in public_facilities:
		var facility := facility_variant as Dictionary
		if (
			_facility_owner_id(facility) == actor_id
			or str(facility.get("industry_id", "")) != preferred_color
			or str(facility.get("status", "active")) == "destroyed"
		):
			continue
		var path := MonsterAutonomyCore.shortest_path(
			topology,
			start_region_id,
			str(facility.get("region_id", ""))
		)
		if path.is_empty():
			continue
		if nearest_path.is_empty() or path.size() < nearest_path.size():
			nearest_path = path
	if nearest_path.is_empty():
		return 0
	var hops := nearest_path.size() - 1
	var base_range := int(
		source_definition.get("base_detection_range_hops", 0)
	)
	var score := 0
	if hops >= 2 and hops <= base_range:
		score = 100000 + hops * 1000
	elif hops == 1:
		score = 80000
	elif hops > base_range:
		score = 50000 - hops * 100
	else:
		score = 10000
	if str(source_definition.get("movement_profile", "")) == "ground_trample":
		score += 10000
	if nearest_path.size() > 1:
		var first_edge_distance := MonsterAutonomyCore.path_distance_milli_arc(
			topology,
			[nearest_path[0], nearest_path[1]]
		)
		var rank := clampi(int(card_definition.get("level", 1)), 1, 4)
		var budgets := source_definition.get(
			"movement_budget_milli_arc_by_rank",
			[]
		) as Array
		if budgets.size() >= rank and first_edge_distance > 0:
			score += (
				5000
				if first_edge_distance <= int(budgets[rank - 1])
				else -5000
			)
	return score


func _private_skill_target_request(
	actor_id: String,
	source: Dictionary,
	skill: Dictionary,
	parameters: Dictionary
) -> Dictionary:
	var contract := skill.get("target_contract", {}) as Dictionary
	if contract.is_empty() and skill.get("target_contract", "") is String:
		contract = {
			"target_kind": {
				"self": "self_source",
				"enemy_facility": "enemy_public_facility",
				"enemy_monster": "enemy_public_monster",
				"region": "enemy_facilities_in_public_region",
			}.get(str(skill.get("target_contract", "")), "")
		}
	var target_kind := str(contract.get("target_kind", ""))
	var binding_variant: Variant = parameters.get("target_binding", null)
	if not (binding_variant is Dictionary):
		return {}
	var binding := binding_variant as Dictionary
	var binding_kind := str(binding.get("target_kind", ""))
	var binding_id := str(binding.get("target_id", ""))
	if binding.is_empty() or binding_id.is_empty():
		return {}
	if target_kind == "self_source":
		var self_generation := int(binding.get(
			"target_source_generation",
			0
		))
		if (
			binding_kind != "monster"
			or binding_id != str(source.get("source_instance_id", ""))
			or not _positive_int_field(binding, "target_source_generation")
			or not _positive_int_field(source, "source_generation")
			or binding.get("target_source_generation")
				!= source.get("source_generation")
			or binding.has("target_facility_id")
			or binding.has("target_facility_generation")
			or binding.has("target_region_id")
			or (
				binding.has("target_monster_source_instance_id")
				and str(binding.get(
					"target_monster_source_instance_id",
					""
				)) != binding_id
			)
		):
			return {}
		return {
			"target_kind": "self_source",
			"target_id": binding_id,
			"target_source_generation": self_generation,
		}
	if target_kind == "enemy_public_facility":
		var facility_generation := int(binding.get(
			"target_facility_generation",
			0
		))
		if (
			binding_kind != "facility"
			or str(binding.get("target_facility_id", "")) != binding_id
			or not _positive_int_field(
				binding,
				"target_facility_generation"
			)
			or binding.has("target_region_id")
			or binding.has("target_monster_source_instance_id")
			or binding.has("target_source_generation")
		):
			return {}
		var facility := _public_facility_by_id(binding_id)
		if (
			facility.is_empty()
			or not _positive_int_field(facility, "facility_generation")
			or facility.get("facility_generation")
				!= binding.get("target_facility_generation")
			or _facility_owner_id(facility) == actor_id
			or str(facility.get("status", "active")) == "destroyed"
		):
			return {}
		return {
			"target_kind": target_kind,
			"target_id": binding_id,
			"target_facility_id": binding_id,
			"target_facility_generation": facility_generation,
		}
	if target_kind in [
		"enemy_facilities_in_public_region",
		"enemy_facilities_in_current_region",
	]:
		if (
			binding_kind != "region"
			or str(binding.get("target_region_id", "")) != binding_id
			or binding.has("target_facility_id")
			or binding.has("target_facility_generation")
			or binding.has("target_monster_source_instance_id")
			or binding.has("target_source_generation")
			or (
				target_kind == "enemy_facilities_in_current_region"
				and binding_id != str(source.get("region_id", ""))
			)
			or not _enemy_facility_region_current(actor_id, binding_id)
		):
			return {}
		return {
			"target_kind": target_kind,
			"target_id": binding_id,
			"target_region_id": binding_id,
		}
	if target_kind == "enemy_public_monster":
		var monster_generation := int(binding.get(
			"target_source_generation",
			0
		))
		if (
			binding_kind != "monster"
			or not _positive_int_field(binding, "target_source_generation")
			or binding.has("target_facility_id")
			or binding.has("target_facility_generation")
			or binding.has("target_region_id")
			or (
				binding.has("target_monster_source_instance_id")
				and str(binding.get(
					"target_monster_source_instance_id",
					""
				)) != binding_id
			)
		):
			return {}
		var monster := _public_monster_by_id(binding_id)
		if (
			monster.is_empty()
			or str(monster.get("owner_player_id", "")) == actor_id
			or str(monster.get("status", "")) != "active"
			or not _positive_int_field(monster, "source_generation")
			or monster.get("source_generation")
				!= binding.get("target_source_generation")
		):
			return {}
		return {
			"target_kind": target_kind,
			"target_id": binding_id,
			"target_source_generation": monster_generation,
		}
	return {}


func _v075_public_monsters() -> Array:
	if (
		not is_instance_valid(_combat_owner)
		or not _combat_owner.has_method("public_monsters")
	):
		return []
	var value: Variant = _combat_owner.call("public_monsters")
	if value is Array:
		return (value as Array).duplicate(true)
	return []


func _v075_owner_skill_zone(
	owner_id: String,
	public_facilities: Array = []
) -> Array:
	if (
		not is_instance_valid(_combat_owner)
		or not _combat_owner.has_method("owner_private_skill_zone")
	):
		return []
	var value: Variant
	if (
		not public_facilities.is_empty()
		and _combat_owner.has_method(
			"owner_private_skill_zone_for_public_facts"
		)
	):
		value = _combat_owner.call(
			"owner_private_skill_zone_for_public_facts",
			owner_id,
			public_facilities
		)
	else:
		value = _combat_owner.call("owner_private_skill_zone", owner_id)
	if value is Array:
		return (value as Array).duplicate(true)
	return []


func _owner_skill_by_id(
	owner_id: String,
	source_id: String,
	skill_id: String
) -> Dictionary:
	for source_variant in _v075_owner_skill_zone(owner_id):
		var source := source_variant as Dictionary
		if str(source.get("source_instance_id", "")) != source_id:
			continue
		for skill_variant in source.get("skills", []) as Array:
			var skill := skill_variant as Dictionary
			if str(skill.get("skill_definition_id", "")) == skill_id:
				return skill.duplicate(true)
	return {}


func _public_monster_by_id(source_id: String) -> Dictionary:
	for source_variant in _v075_public_monsters():
		var source := source_variant as Dictionary
		if str(source.get("source_instance_id", "")) == source_id:
			return source.duplicate(true)
	return {}


func _public_facility_by_id(facility_id: String) -> Dictionary:
	for facility_variant in _public_occupied_facilities():
		var facility := facility_variant as Dictionary
		if str(facility.get("facility_id", "")) == facility_id:
			return facility.duplicate(true)
	return {}


func _enemy_facility_region_current(
	actor_id: String,
	region_id: String
) -> bool:
	if region_id.is_empty():
		return false
	for facility_variant in _public_occupied_facilities():
		var facility := facility_variant as Dictionary
		if (
			_facility_owner_id(facility) != actor_id
			and str(facility.get("status", "active")) != "destroyed"
			and str(facility.get("region_id", "")) == region_id
		):
			return true
	return false


func _facility_owner_id(facility: Dictionary) -> String:
	return str(facility.get(
		"owner_player_id",
		facility.get("owner_id", facility.get("owner_public_id", ""))
	))


func _ai_target_contract(target_kind: String) -> String:
	return {
		"self_source": "self",
		"enemy_public_facility": "enemy_facility",
		"enemy_public_monster": "enemy_monster",
		"enemy_facilities_in_public_region": "region",
		"enemy_facilities_in_current_region": "region",
	}.get(target_kind, "none")


func _pure_copy(value: Variant) -> Variant:
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	if value is Array:
		return (value as Array).duplicate(true)
	return value
