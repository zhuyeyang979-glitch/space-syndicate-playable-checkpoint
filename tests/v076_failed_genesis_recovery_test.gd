extends SceneTree
# Isolated production-wiring fault injection. Never a formal or human attempt.
const Composition := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const Command := preload("res://scripts/v076/simulation/v076_authority_command_v1.gd")
const PARAMS := {"player_count": 4, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}
const LEAVES := ["V076DeterministicKernel", "V076MilitaryPhysicalEtaOwnerV1", "V076V075ProductionAdapterV1", "V076PrivateDirectActionInputOwnerV1"]
class Retention extends RefCounted:
	static func capture(flow: Node) -> Dictionary:
		var proof := {}
		for name in ["V075RuntimeOwner", "V075CombatRuntimeOwner", "V076PrivateDirectActionInputOwnerV1"]:
			proof[name] = flow.get_node(name).call("presentation_authority_guard_snapshot")
		proof["adapter"] = flow.get_node("V076V075ProductionAdapterV1").call("debug_snapshot")
		proof["ruleset"] = flow.get_node("V075RulesetRuntimeOwner").call("debug_snapshot")
		proof["kernel"] = flow.get_node("V076DeterministicKernel").call("state_fingerprint")
		return proof.duplicate(true)
class FailSealOnce extends V075RuntimeOwner:
	var once := true
	var add_work := false
	var phase_mode := ""
	var preserved_authority: Dictionary = {}
	func seal_prepared_new_game_publication(transaction_id: String) -> Dictionary:
		if once:
			once = false
			if add_work:
				var kernel := get_parent().get_node("V076DeterministicKernel")
				var captured := kernel.call("capture_snapshot") as Dictionary
				var domains := (captured["snapshot"]["domain_states"] as Dictionary).keys()
				var command := Command.build("retained.root", str(domains[0]), "unexecuted.negative", "test", 1, 1, 0, {})
				kernel.call("submit_command", command["command"])
			if not phase_mode.is_empty():
				var kernel := get_parent().get_node("V076DeterministicKernel")
				var timing := kernel.call("world_phase_snapshot") as Dictionary
				var entered := kernel.call("enter_world_phase", str(timing["match_id"]), "batch.accepted.phase", "maintenance") as Dictionary
				if phase_mode == "phase_closed":
					kernel.call("close_world_phase", str(entered["phase"]["boundary_id"]), "manual_complete")
			preserved_authority = Retention.capture(get_parent())
			return {"accepted": false, "reason_code": "injected_seal_once"}
		return super.seal_prepared_new_game_publication(transaction_id)
class FailFinalizeOnce extends V075RulesetRuntimeOwner:
	var once := true
	var finalize_first := false
	var preserved_authority: Dictionary = {}
	func finalize_committed_new_game(transaction_id: String) -> Dictionary:
		if once:
			once = false
			if finalize_first:
				super.finalize_committed_new_game(transaction_id)
			preserved_authority = Retention.capture(get_parent())
			return {"accepted": false, "reason_code": "injected_finalize_once"}
		return super.finalize_committed_new_game(transaction_id)
var checks := 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func _fixture(node_name: String, replacement: Node) -> Node:
	var flow := Composition.instantiate()
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var old := flow.get_node(node_name)
	var index := old.get_index()
	flow.remove_child(old)
	old.free()
	replacement.name = node_name
	flow.add_child(replacement)
	flow.move_child(replacement, index)
	replacement.owner = flow
	replacement.unique_name_in_owner = true
	root.add_child(flow)
	return flow
func _test_recover(mode: String) -> void:
	var flow: Node
	if mode == "seal":
		flow = _fixture("V075RuntimeOwner", FailSealOnce.new())
	else:
		flow = _fixture("V075RulesetRuntimeOwner", FailFinalizeOnce.new())
	var old_refs: Array[WeakRef] = []
	for name in LEAVES:
		old_refs.append(weakref(flow.get_node(name)))
	var failed := flow.call("_start_new_game", PARAMS) as Dictionary
	_check(not bool(failed.get("accepted", true)) and str(failed.get("reason_code", "")) == "injected_%s_once" % mode, mode + " original failure preserved")
	var runtime := flow.get_node("V075RuntimeOwner")
	var debug := flow.call("debug_snapshot") as Dictionary
	_check(int(debug.get("new_game_publication_count", -1)) == 0 and str(debug.get("last_published_session_id", "x")) == "" and int(debug.get("session_sequence", -1)) == 0, mode + " no publication or consumed session")
	_check(bool((runtime.call("validate_new_game_initialization_idle") as Dictionary).get("accepted", false)), mode + " runtime truly idle")
	_check(str(debug.get("failed_genesis_hold_reason", "missing")) == "" and int((debug.get("failed_genesis_recovery", {}) as Dictionary).get("replacement_count", 0)) == 4, mode + " verified zero-work recovery")
	for i in range(LEAVES.size()):
		_check(old_refs[i].get_ref() == null and flow.get_node_or_null(LEAVES[i]) != null, mode + " same authored leaf replaces only failed instance")
	var kernel := flow.get_node("V076DeterministicKernel")
	flow.call("_process", 1.0)
	_check(int(kernel.call("current_tick")) == 0 and kernel.get_signal_connection_list("tick_committed").is_empty(), mode + " idle cannot advance or retain callback")
	var started := flow.call("_start_new_game", PARAMS) as Dictionary
	_check(bool(started.get("accepted", false)), mode + " explicit retry succeeds")
	if not bool(started.get("accepted", false)):
		print("FAILED_GENESIS_RETRY_DETAIL|" + JSON.stringify(started))
	else:
		debug = flow.call("debug_snapshot") as Dictionary
		_check(int(debug.get("new_game_publication_count", -1)) == 1 and int(debug.get("session_sequence", -1)) == 1, mode + " successful retry publishes once")
		_check(kernel.get_signal_connection_list("tick_committed").size() == 1, mode + " exactly one fresh production tick consumer")
		_check(bool((kernel.call("advance_ticks", 1) as Dictionary).get("accepted", false)) and int(runtime.get("_clock_msec")) == 50, mode + " new tick follows bound Kernel")
		_check(not bool((flow.call("_recover_v076_failed_genesis") as Dictionary).get("accepted", true)), mode + " published run cannot be recycled")
	flow.free()
func _test_hold(mode: String) -> void:
	var flow: Node
	if mode in ["accepted_work", "phase_open", "phase_closed"]:
		var replacement := FailSealOnce.new()
		replacement.add_work = mode == "accepted_work"
		replacement.phase_mode = mode if mode != "accepted_work" else ""
		flow = _fixture("V075RuntimeOwner", replacement)
	else:
		var replacement := FailFinalizeOnce.new()
		replacement.finalize_first = true
		flow = _fixture("V075RulesetRuntimeOwner", replacement)
	var old_kernel: WeakRef = weakref(flow.get_node("V076DeterministicKernel"))
	var failed := flow.call("_start_new_game", PARAMS) as Dictionary
	_check(not bool(failed.get("accepted", true)) and str(failed.get("reason_code", "")) == "v075_new_game_transaction_rollback_failed", mode + " unsafe cleanup fails closed")
	_check(old_kernel.get_ref() == flow.get_node("V076DeterministicKernel"), mode + " existing accepted or half-finalized state retained")
	var failure_owner := flow.get_node("V075RuntimeOwner" if mode in ["accepted_work", "phase_open", "phase_closed"] else "V075RulesetRuntimeOwner")
	_check((failure_owner.get("preserved_authority") as Dictionary).size() == 6 and (failure_owner.get("preserved_authority") as Dictionary) == Retention.capture(flow), mode + " Runtime DBG assets Combat Ruleset Kernel input adapter all retained")
	var held_authority := Retention.capture(flow)
	var intent := flow.call("issue_intent", "submission.lock", {}) as Dictionary
	var action := flow.call("submit_intent", intent) as Dictionary
	_check(not bool(action.get("accepted", true)) and Retention.capture(flow) == held_authority, mode + " quarantined business intent cannot mutate preserved authority")
	var retry := flow.call("_start_new_game", PARAMS) as Dictionary
	_check(not bool(retry.get("accepted", true)) and str(retry.get("reason_code", "")) == "v076_failed_genesis_requires_review", mode + " unsafe retry blocked")
	flow.call("_process", 1.0)
	_check(int((old_kernel.get_ref() as Node).call("current_tick")) == 0, mode + " quarantined flow cannot tick")
	if mode == "accepted_work":
		_check(int(((old_kernel.get_ref() as Node).call("debug_snapshot") as Dictionary)["accepted_command_count"]) == 1, "accepted root preserved, not recycled")
	flow.free()
func _run() -> void:
	_test_recover("seal")
	_test_recover("finalize")
	_test_hold("accepted_work")
	_test_hold("half_finalized")
	_test_hold("phase_open")
	_test_hold("phase_closed")
	_check(checks == 53, "all expected scenario assertions executed without an early script return")
	print("V076_FAILED_GENESIS_RECOVERY_TEST|status=%s|passed=%d|total=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks - failures.size(), checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
