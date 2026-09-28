extends SceneTree
# Deterministic production-wiring test, NOT a natural window or Human Green.
const Composition := preload("res://scenes/runtime/V075RuntimeComposition.tscn")
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
var checks := 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func _run() -> void:
	var flow := Composition.instantiate()
	root.add_child(flow)
	await process_frame
	flow.process_mode = Node.PROCESS_MODE_DISABLED
	var faults: Array = []
	flow.runtime_fault_presented.connect(func(receipt: Dictionary): faults.append(receipt))
	var started := flow.call("_start_new_game", {"player_count": 4, "seed": 900626424, "map_seed": 900626424, "region_count": 16, "geography_complexity": "STANDARD", "land_ocean_profile": "BALANCED"}) as Dictionary
	_check(bool(started.get("accepted", false)), "real composition starts normal nonautomated new game")
	if not bool(started.get("accepted", false)):
		print("V076_MAINTENANCE_START_FAILURE|" + JSON.stringify(started))
		_finish(flow)
		return
	var kernel := flow.get_node("V076DeterministicKernel")
	var runtime := flow.get_node("V075RuntimeOwner")
	_check(bool(runtime.get("_v076_world_time_enabled")), "production opts into single Kernel timing")
	_check(not bool(runtime.get("_automate_local_human")) and not bool(runtime.get("_accelerated")), "no local automation or runtime acceleration")
	_check(int((kernel.call("debug_snapshot") as Dictionary)["schema_version"]) == 3, "production explicit schema3")
	_check(int(runtime.get("_submission_deadline_msec")) - int(runtime.get("_clock_msec")) == 30000, "initial window owns full30seconds")
	var phase_mismatches: Array = []
	runtime.state_changed.connect(func(view: Dictionary):
		if str(view.get("phase", "")) == "maintenance":
			var clock_phase := (kernel.call("world_phase_snapshot") as Dictionary).get("phase", {}) as Dictionary
			if str(clock_phase.get("kind", "")) != "maintenance":
				phase_mismatches.append(clock_phase)
	)
	var stale_time := int(runtime.get("_clock_msec"))
	runtime.call("_process", 9.0)
	_check(int(runtime.get("_clock_msec")) == stale_time, "legacy frame callback cannot double advance bound production")
	var step := kernel.call("advance_elapsed_us", 600 * 50000) as Dictionary
	_check(bool(step.get("accepted", false)) and int(step.get("advanced_tick_count", -1)) == 600, "large exact30second input reaches one boundary")
	_check(int(runtime.get("_clock_msec")) == 30000, "Runtime milliseconds derived from committed Kernel ticks")
	var budget := 200
	while str(runtime.call("phase")) == "resolving" and budget > 0:
		kernel.call("advance_ticks", 1)
		budget -= 1
	_check(str(runtime.call("phase")) == "maintenance", "resolved batch enters actual maintenance")
	_check(phase_mismatches.is_empty(), "no half-transition maintenance publication")
	if str(runtime.call("phase")) != "maintenance":
		print("V076_MAINTENANCE_UNEXPECTED_PHASE|" + JSON.stringify(runtime.call("debug_snapshot")))
		_finish(flow)
		return
	var observation := kernel.call("world_phase_snapshot") as Dictionary
	var phase := observation.get("phase", {}) as Dictionary
	var entered := int(phase.get("entered_tick", -1))
	_check(str(phase.get("kind", "")) == "maintenance" and int(phase.get("deadline_tick", -1)) == entered + 160, "real maintenance owns160tick deadline")
	var world_tick := int(observation.get("world_tick", -1))
	var snapshot := kernel.call("capture_snapshot") as Dictionary
	var domain_sha := Codec.fingerprint(snapshot["snapshot"]["domain_states"])
	var pending_sha := Codec.fingerprint(snapshot["snapshot"]["pending_commands"])
	var asset_sha := Codec.fingerprint(runtime.get("_asset_state"))
	kernel.call("advance_ticks", 159)
	_check(str(runtime.call("phase")) == "maintenance", "human maintenance not ended at159")
	_check(int((kernel.call("world_phase_snapshot") as Dictionary)["world_tick"]) == world_tick, "real world tick frozen throughout maintenance")
	var paused := kernel.call("capture_snapshot") as Dictionary
	_check(Codec.fingerprint(paused["snapshot"]["domain_states"]) == domain_sha, "both real world domains unchanged")
	_check(Codec.fingerprint(paused["snapshot"]["pending_commands"]) == pending_sha, "real pending military/monster commands retain bytes")
	_check(Codec.fingerprint(runtime.get("_asset_state")) == asset_sha, "maintenance does not add asset refresh")
	kernel.call("advance_ticks", 1)
	_check(str(runtime.call("phase")) == "submission", "system expiry automatically opens next real window")
	_check(int(runtime.get("_batch_number")) == 2, "one expiry advances exactly one batch")
	_check(int(runtime.get("_submission_deadline_msec")) - int(runtime.get("_clock_msec")) == 30000, "next window retains full30seconds after large prior frame")
	_check(((kernel.call("world_phase_snapshot") as Dictionary).get("phase", {}) as Dictionary).is_empty(), "maintenance freeze released before next window or terminal")
	var completed_tick := int(kernel.call("current_tick"))
	runtime.call("_process", 6.0)
	_check(int(kernel.call("current_tick")) == completed_tick and int(runtime.get("_clock_msec")) == completed_tick * 50, "extra frame cannot double consume maintenance duration")
	var ordinary_after := runtime.call("_dbg_projection", str(runtime.call("local_player_id"))) as Dictionary
	_check((ordinary_after.get("facts", {}) as Dictionary).get("hand_count", -1) == 5, "system expiry retains completed refill")
	_check(faults.is_empty() and int((runtime.call("debug_snapshot") as Dictionary).get("runtime_error_count", -1)) == 0, "composition no runtime faults")
	runtime.call("set_playtest_pace_multiplier", 0)
	_check(not bool((runtime.call("run_accelerated_until_settled", 1) as Dictionary).get("accepted", true)) and int(kernel.call("current_tick")) == completed_tick, "diagnostic helper cannot bypass pause")
	runtime.call("set_playtest_pace_multiplier", 1)
	runtime.call("run_accelerated_until_settled", 0)
	_check(not bool(runtime.get("_automate_local_human")) and not bool(runtime.get("_accelerated")), "diagnostic helper restores automation flags even at step limit")
	var terminal_ticks: Array = []
	runtime.final_settlement_committed.connect(func(_receipt: Dictionary): terminal_ticks.append(int(kernel.call("current_tick"))))
	flow.call("_process", 0.012345)
	_check(int(kernel.call("current_tick")) == completed_tick and int(kernel.call("next_tick_elapsed_input_us")) == 37655, "frame driver leaves fractional time only in Kernel")
	flow.call("_process", 1000.0)
	_check(str(runtime.call("phase")) == "settled" and terminal_ticks.size() == 1, "large real frame reaches one normal terminal settlement")
	_check(not terminal_ticks.is_empty() and int(kernel.call("current_tick")) == int(terminal_ticks[0]), "same large frame cannot advance beyond final committed tick")
	_check(int((kernel.call("debug_snapshot") as Dictionary).get("elapsed_remainder_us", -1)) == 0, "unsubmitted terminal frame tail never becomes simulation debt")
	_check(bool((kernel.call("capture_snapshot") as Dictionary).get("accepted", false)) and bool((kernel.call("build_replay_recipe") as Dictionary).get("accepted", false)), "normal terminal is exportable and not a failure halt")
	var terminal_kernel := kernel.call("debug_snapshot") as Dictionary
	var terminal_runtime := runtime.call("debug_snapshot") as Dictionary
	for duration in [0.01, 0.05, 10.0, 1000.0]:
		flow.call("_process", duration)
		runtime.call("_process", duration)
	_check(kernel.call("debug_snapshot") == terminal_kernel and runtime.call("debug_snapshot") == terminal_runtime, "repeated post-terminal frames preserve all authority state")
	_check(int(terminal_runtime.get("final_settlement_count", -1)) == 1 and int(terminal_runtime.get("duplicate_settlement_count", -1)) == 0 and faults.is_empty(), "terminal remains exactly once with no runtime fault")
	print("V076_MAINTENANCE_OBSERVATION|" + JSON.stringify({"entry_tick": entered, "completed_tick": completed_tick, "world_tick_before": world_tick, "faults": faults, "natural_window": false, "human_green": false}))
	_finish(flow)

func _finish(flow: Node) -> void:
	flow.queue_free()
	print("V076_MAINTENANCE_KERNEL_COMPOSITION_TEST|status=%s|passed=%d|total=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks-failures.size(), checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
