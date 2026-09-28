extends Node

const Kernel := preload("res://scripts/v076/simulation/v076_deterministic_kernel.gd")
const Command := preload("res://scripts/v076/simulation/v076_authority_command_v1.gd")
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const Replay := preload("res://scripts/v076/simulation/v076_replay_runner.gd")

class Domain extends RefCounted:
	func v076_domain_contract(id: String) -> Dictionary:
		return {"schema_version": 1, "domain_id": id, "stateless_handler": true,
			"deterministic": true, "replay_safe": true, "external_side_effects_allowed": false,
			"owns_presentation": false, "derived_only_command_types": []}

	func v076_apply_command(state: Dictionary, command: Dictionary, rng: Variant) -> Dictionary:
		var payload := command["payload"] as Dictionary
		var tick := int(command["scheduled_tick"])
		var kind := str(command["command_type"])
		var derived: Array = []
		if kind == "reject":
			rng.randi_range(0, 99)
			return {"accepted": false, "reason": "bench_transaction_reject", "outcome": "REJECT", "state": state, "receipt": {}, "derived_commands": []}
		if kind == "cooldown" and tick < int(state.get("cooldown_until_tick", 0)):
			return {"accepted": true, "reason": "cooldown_active", "outcome": "FIZZLE", "state": state, "receipt": {}, "derived_commands": []}
		state["value"] = int(state.get("value", 0)) + int(payload.get("amount", 1))
		(state["ticks"] as Array).append(tick)
		if kind == "chain" and int(payload.get("remaining", 0)) > 0:
			var next := Command.build("child." + str(command["command_id"]), str(command["domain_id"]), "chain", "actor", tick + 1, 1, int(command["authority_sequence"]), {"remaining": int(payload["remaining"]) - 1})
			derived.append(next["command"])
		return {"accepted": true, "reason": "", "outcome": "COMMIT", "state": state, "receipt": {"logical_tick": tick}, "derived_commands": derived}

var _checks := 0
var _failures: Array[String] = []
var _callbacks: Array = []
var _ack_kernel: Kernel
var _ack_mode := ""

func _ready() -> void:
	call_deferred("_run")

func _expect(ok: bool, label: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(label)

func _new_kernel(timed := true) -> Kernel:
	var kernel := Kernel.new()
	kernel.configure(732601)
	kernel.register_domain("world", {"value": 0, "ticks": [], "cooldown_until_tick": 5}, Domain)
	if timed:
		_expect(bool(kernel.enable_world_time("match.bench", ["world"]).get("accepted", false)), "explicit tick0 world profile")
	return kernel

func _cmd(id: String, tick: int, kind := "add", payload: Dictionary = {}) -> Dictionary:
	return Command.build(id, "world", kind, "actor", tick, 1, 0, payload)["command"]

func _phase(kernel: Kernel) -> Dictionary:
	return kernel.world_phase_snapshot().get("phase", {}) as Dictionary

func _recipe_ok(kernel: Kernel) -> bool:
	var capture := kernel.build_replay_recipe()
	var result := Replay.new().verify(capture["recipe"], capture["recipe_sha256"], {"world": Domain})
	return str(result.get("status", "")) == "PASS"

func _run() -> void:
	_test_profile()
	_test_frozen_lineage_and_replay()
	_test_large_elapsed_and_manual()
	_test_rollback()
	_test_consumer_failure_and_blocked_elapsed()
	_test_final_callback_snapshot()
	_test_production_ack()
	print("V076_KERNEL_WORLD_TIME_TEST|status=%s|passed=%d|total=%d|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_failures)])
	get_tree().quit(0 if _failures.is_empty() else 1)

func _test_profile() -> void:
	var kernel := _new_kernel(false)
	_expect(int(kernel.capture_snapshot()["snapshot"]["schema_version"]) == 2, "legacy schema2 remains default")
	_expect(not (kernel.capture_snapshot()["snapshot"] as Dictionary).has("world_time"), "legacy payload has no timing extension")
	_expect(not bool(kernel.enable_world_time("match.bench", []).get("accepted", true)), "incomplete domain set rejected")
	_expect(not bool(kernel.enable_world_time("match.bench", [StringName("world")]).get("accepted", true)), "StringName domain cannot enter closed authority state")
	_expect(bool(kernel.enable_world_time("match.bench", ["world"]).get("accepted", false)), "complete domain set admitted")
	_expect(not bool(kernel.register_domain("later", {}, Domain).get("accepted", true)), "no domain can escape locked time profile")
	_expect(not bool(kernel.enable_world_time("match.bench", ["world"]).get("accepted", true)), "profile cannot reset")
	_expect(not bool(kernel.enter_world_phase("wrong", "b1", "maintenance").get("accepted", true)), "foreign match phase rejected")
	_expect(not bool(kernel.enter_world_phase("match.bench", "b1", "unknown").get("accepted", true)), "unknown phase rejected")
	kernel.free()
	kernel = _new_kernel(false)
	kernel.submit_command(_cmd("legacy", 2))
	_expect(not bool(kernel.enable_world_time("match.bench", ["world"]).get("accepted", true)), "accepted schema2 commands prevent implicit migration")
	kernel.advance_ticks(1)
	_expect(not bool(kernel.enable_world_time("match.bench", ["world"]).get("accepted", true)), "nonzero tick prevents migration")
	kernel.free()

func _test_frozen_lineage_and_replay() -> void:
	var kernel := _new_kernel()
	var original := _cmd("movement", 1, "chain", {"remaining": 5})
	kernel.submit_command(original)
	kernel.submit_command(_cmd("long_eta", 200, "add", {"amount": 20}))
	kernel.advance_ticks(1)
	var entered := kernel.enter_world_phase("match.bench", "b1", "maintenance")
	var boundary := str(entered["phase"]["boundary_id"])
	_expect(int(_phase(kernel)["deadline_tick"]) == 161, "deadline derives160 globalticks from entry")
	var before := kernel.capture_snapshot()
	var root_bytes := Codec.fingerprint(kernel.root_commands())
	var pending_bytes := Codec.fingerprint(before["snapshot"]["pending_commands"])
	var domain_bytes := Codec.fingerprint(kernel.domain_state("world"))
	kernel.advance_ticks(159)
	_expect(kernel.current_tick() == 160 and kernel.command_tick("world") == 1, "159 maintenance ticks freeze world")
	_expect(not bool(_phase(kernel)["expired"]), "159 has not expired")
	_expect(Codec.fingerprint(kernel.domain_state("world")) == domain_bytes, "movement and cooldown state unchanged")
	_expect(Codec.fingerprint(kernel.capture_snapshot()["snapshot"]["pending_commands"]) == pending_bytes, "all pending command bytes unchanged including far future ETA")
	_expect(bool(kernel.enter_world_phase("match.bench", "b1", "maintenance").get("duplicate", false)), "duplicate begin is idempotent")
	_expect(int(_phase(kernel)["deadline_tick"]) == 161, "duplicate begin cannot reset deadline")
	_expect(not bool(kernel.close_world_phase(boundary, "system_expiry").get("accepted", true)), "premature system expiry rejected")
	# This newly admitted action must still observe the old world cooldown.
	kernel.submit_command(_cmd("frozen_new_root", kernel.command_tick("world") + 1, "cooldown"))
	kernel.advance_ticks(1)
	_expect(kernel.current_tick() == 161 and kernel.command_tick("world") == 1, "deadline tick itself remains frozen")
	_expect(bool(_phase(kernel)["expired"]), "160 expires exactly")
	var stopped := kernel.advance_ticks(20)
	_expect(bool(stopped.get("accepted", false)) and int(stopped.get("advanced_tick_count", -1)) == 0, "expiry blocks later world ticks until consumed")
	_expect(not bool(kernel.close_world_phase(boundary, "manual_complete").get("accepted", true)), "expiry wins same-tick manual race")
	var paused_snapshot := kernel.capture_snapshot()
	var restored := _new_kernel()
	_expect(bool(restored.restore_snapshot(paused_snapshot["snapshot"], paused_snapshot["snapshot_sha256"]).get("accepted", false)), "mid-expiry snapshot restores by actual admission history")
	_expect(restored.state_fingerprint() == kernel.state_fingerprint(), "restored global/world state matches")
	restored.free()
	_expect(bool(kernel.close_world_phase(boundary, "system_expiry").get("accepted", false)), "valid system expiry closes current boundary")
	_expect(bool(kernel.close_world_phase(boundary, "system_expiry").get("duplicate", false)), "duplicate close has no second effect")
	_expect(not bool(kernel.enter_world_phase("match.bench", "b1", "maintenance").get("accepted", true)), "completed batch phase cannot be reopened")
	kernel.advance_ticks(1)
	_expect(kernel.current_tick() == 162 and kernel.command_tick("world") == 2, "world resumes one step without catch-up")
	_expect(int(kernel.domain_state("world")["value"]) == 2, "one movement step and cooldown fizzle after resume")
	var found_fizzle := false
	for entry in kernel.execution_log():
		if str(entry["command"]["command_id"]) == "frozen_new_root":
			found_fizzle = str(entry["outcome"]) == "FIZZLE" and int(entry["tick"]) == 162 and int(entry["command"]["scheduled_tick"]) == 2
	_expect(found_fizzle, "global arrival does not bypass logical cooldown")
	kernel.submit_command(_cmd("late_admission", 4))
	var inputs_before := (kernel.capture_snapshot()["snapshot"]["world_time"]["input_history"] as Array).size()
	kernel.submit_command(_cmd("late_admission", 4))
	_expect((kernel.capture_snapshot()["snapshot"]["world_time"]["input_history"] as Array).size() == inputs_before, "duplicate root does not create new admission")
	kernel.advance_ticks(4)
	_expect(_recipe_ok(kernel), "real late admissions and derived lineage replay exactly")
	var original_copy: Dictionary = {}
	for root_command in kernel.root_commands():
		if root_command["command_id"] == "movement":
			original_copy = root_command
	_expect(original_copy == original, "original accepted root envelope not rewritten")
	_expect(not root_bytes.is_empty(), "pre-freeze root identity retained")
	var captured := kernel.build_replay_recipe()
	var altered := (captured["recipe"] as Dictionary).duplicate(true)
	(altered["world_time"]["input_history"] as Array).remove_at(0)
	_expect(str(Replay.new().verify(altered, Codec.fingerprint(altered), {"world": Domain})["status"]) == "FAIL", "missing admission rejected")
	altered = (captured["recipe"] as Dictionary).duplicate(true)
	altered["world_time"]["world_tick"] = int(altered["world_time"]["world_tick"]) + 1
	altered["world_time"]["frozen_tick_total"] = int(altered["world_time"]["frozen_tick_total"]) - 1
	_expect(str(Replay.new().verify(altered, Codec.fingerprint(altered), {"world": Domain})["status"]) == "FAIL", "forged final timing state rejected even if total preserved")
	kernel.advance_ticks(193)
	_expect(kernel.command_tick("world") == 199 and int(kernel.domain_state("world")["value"]) == 7, "far future ETA not accelerated by prior freeze")
	kernel.advance_ticks(1)
	_expect(kernel.command_tick("world") == 200 and int(kernel.domain_state("world")["value"]) == 27, "far future ETA executes once at original world tick")
	_expect(_recipe_ok(kernel), "long ETA completion replays")
	kernel.free()

func _test_large_elapsed_and_manual() -> void:
	var kernel := _new_kernel()
	_callbacks = []
	kernel.tick_committed.connect(func(tick: int):
		_callbacks.append(tick)
		if tick == 1:
			kernel.enter_world_phase("match.bench", "large", "maintenance")
		if tick == 161:
			_expect(int(_phase(kernel).get("deadline_tick", -1)) == 161 and bool(_phase(kernel).get("expired", false)), "callback sees exact committed expiry")
			_expect(not bool(kernel.advance_ticks(1).get("accepted", true)), "recursive tick advance rejected")
			_expect(not bool(kernel.restore_snapshot({}, "bad").get("accepted", true)), "restore during committed callback rejected")
			kernel.close_world_phase(str(_phase(kernel)["boundary_id"]), "system_expiry")
	)
	var big := kernel.advance_elapsed_us(165 * Kernel.TICK_DURATION_US)
	_expect(bool(big.get("accepted", false)) and int(big.get("advanced_tick_count", -1)) == 165, "large frame consumes every tick after synchronous close")
	_expect(_callbacks.size() == 165 and kernel.command_tick("world") == 5, "one committed callback per tick,160 frozen")
	_expect(int(kernel.debug_snapshot()["elapsed_remainder_us"]) == 0, "large elapsed remainder consumed once")
	_expect(_recipe_ok(kernel), "callback boundary inputs replay in recorded order")
	kernel.free()
	kernel = _new_kernel()
	var phase := kernel.enter_world_phase("match.bench", "manual", "maintenance")["phase"] as Dictionary
	kernel.advance_elapsed_us(0)
	_expect(kernel.current_tick() == 0, "0x input preserves deadline")
	kernel.advance_ticks(50)
	_expect(bool(kernel.close_world_phase(str(phase["boundary_id"]), "manual_complete").get("accepted", false)), "manual early completion accepted")
	kernel.advance_ticks(1)
	_expect(kernel.current_tick() == 51 and kernel.command_tick("world") == 1, "manual end resumes next tick only")
	_expect(_recipe_ok(kernel), "manual completion replays")
	kernel.free()


func _test_consumer_failure_and_blocked_elapsed() -> void:
	var kernel := _new_kernel()
	var before := kernel.capture_snapshot()
	_expect(not bool(kernel.halt_failed_tick_consumer("outside").get("accepted", true)), "halt requires live committed callback")
	var seen: Array = []
	kernel.tick_committed.connect(func(tick: int):
		seen.append(tick)
		if tick == 2:
			kernel.halt_failed_tick_consumer("injected_consumer_failure")
	)
	var result := kernel.advance_elapsed_us(5 * 50000 + 1234)
	_expect(not bool(result.get("accepted", true)) and int(result.get("committed_tick_count", -1)) == 2, "failed consumer stops large frame after committed tick2")
	_expect(seen == [1, 2] and kernel.current_tick() == 2 and kernel.command_tick("world") == 2, "no later callback or world advancement after failure")
	_expect(int(kernel.debug_snapshot()["elapsed_remainder_us"]) == 151234, "failed consumer preserves exact unconsumed elapsed")
	for amount in [0, 50000]:
		_expect(not bool(kernel.advance_elapsed_us(amount).get("accepted", true)), "halted elapsed rejected before accounting")
	_expect(not bool(kernel.advance_ticks(1).get("accepted", true)) and int(kernel.debug_snapshot()["elapsed_remainder_us"]) == 151234, "halted direct ticks cannot resume")
	_expect(not bool(kernel.capture_snapshot().get("accepted", true)), "halted capture cannot attest complete state")
	_expect(not bool(kernel.build_replay_recipe().get("accepted", true)), "halted recipe cannot attest complete state")
	_expect(not bool(kernel.restore_snapshot(before["snapshot"], before["snapshot_sha256"]).get("accepted", true)), "halted session cannot reset via restore")
	_expect(not bool(kernel.submit_command(_cmd("after_halt", 3)).get("accepted", true)), "halted root rejected")
	_expect(not bool(kernel.enter_world_phase("match.bench", "halted", "maintenance").get("accepted", true)), "halted begin rejected")
	_expect(not bool(kernel.close_world_phase("halted", "system_expiry").get("accepted", true)), "halted close rejected")
	_expect(not bool(kernel.world_phase_snapshot().get("valid", true)), "halted world phase invalid")
	_expect(not bool(kernel.pending_command_observation("world").get("valid", true)), "empty halted queue cannot attest drain")
	_expect(not bool(kernel.presentation_authority_guard_snapshot().get("valid", true)), "halted presentation authority invalid")
	_expect(str(kernel.debug_snapshot().get("tick_consumer_failure", "")) == "injected_consumer_failure", "diagnostic preserves first consumer failure")
	kernel.free()
	kernel = _new_kernel()
	var phase := kernel.enter_world_phase("match.bench", "blocked", "maintenance")["phase"] as Dictionary
	kernel.advance_elapsed_us(162 * 50000 + 1234)
	_expect(kernel.current_tick() == 160 and kernel.command_tick("world") == 0 and int(kernel.debug_snapshot()["elapsed_remainder_us"]) == 101234, "blocked expiry retains two ticks and fractional elapsed")
	kernel.advance_elapsed_us(0)
	_expect(kernel.current_tick() == 160 and int(kernel.debug_snapshot()["elapsed_remainder_us"]) == 101234, "repeated blocked poll does not double account")
	kernel.close_world_phase(str(phase["boundary_id"]), "system_expiry")
	kernel.advance_elapsed_us(0)
	_expect(kernel.current_tick() == 162 and kernel.command_tick("world") == 2 and int(kernel.debug_snapshot()["elapsed_remainder_us"]) == 1234, "close consumes carried ticks exactly once")
	kernel.advance_elapsed_us(0)
	_expect(kernel.current_tick() == 162, "zero poll after carry cannot duplicate ticks")
	kernel.advance_elapsed_us(48766)
	_expect(kernel.current_tick() == 163 and int(kernel.debug_snapshot()["elapsed_remainder_us"]) == 0 and _recipe_ok(kernel), "fractional remainder completes one tick with replay parity")
	kernel.free()

func _test_final_callback_snapshot() -> void:
	var kernel := _new_kernel()
	var captured: Array = []
	kernel.enter_world_phase("match.bench", "final", "maintenance")
	kernel.tick_committed.connect(func(tick: int):
		if tick == 160:
			kernel.close_world_phase(str(_phase(kernel)["boundary_id"]), "system_expiry")
			kernel.submit_command(_cmd("after_expiry", 1))
			captured.append(kernel.capture_snapshot())
	)
	kernel.advance_ticks(160)
	_expect(captured.size() == 1 and bool(captured[0].get("accepted", false)), "final callback captures closed phase and new root")
	var restored := _new_kernel()
	_expect(bool(restored.restore_snapshot(captured[0]["snapshot"], captured[0]["snapshot_sha256"]).get("accepted", false)), "final callback inputs restore without lookahead")
	kernel.advance_ticks(1)
	restored.advance_ticks(1)
	_expect(kernel.state_fingerprint() == restored.state_fingerprint() and _recipe_ok(kernel), "next tick after final callback replay matches")
	kernel.free()
	restored.free()

func _ack_callback(tick: int) -> void:
	var callback := Callable(self, "_ack_callback")
	if _ack_mode == "omit":
		return
	if _ack_mode == "normal":
		_expect(not bool(_ack_kernel.capture_snapshot().get("accepted", true)) and not bool(_ack_kernel.build_replay_recipe().get("accepted", true)), "unconfirmed consumer cannot export")
		_expect(not bool(_ack_kernel.acknowledge_committed_tick(callback, tick + 1).get("accepted", true)), "wrong tick ack rejected")
	_expect(bool(_ack_kernel.acknowledge_committed_tick(callback, tick).get("accepted", false)), "matching committed tick ack accepted")
	if _ack_mode == "normal":
		_expect(not bool(_ack_kernel.acknowledge_committed_tick(callback, tick).get("accepted", true)), "duplicate ack rejected")
		_expect(not bool(_ack_kernel.capture_snapshot().get("accepted", true)) and not bool(_ack_kernel.build_replay_recipe().get("accepted", true)), "ack cannot export before callback returns")
	if _ack_mode == "halt_after_ack":
		_ack_kernel.halt_failed_tick_consumer("after_ack_failure")
		_ack_kernel.halt_failed_tick_consumer("second_failure")
	if _ack_mode == "disconnect":
		_ack_kernel.tick_committed.disconnect(callback)

func _test_production_ack() -> void:
	var callback := Callable(self, "_ack_callback")
	for mode in ["normal", "omit", "halt_after_ack", "disconnect"]:
		_ack_kernel = _new_kernel()
		_ack_mode = mode
		_ack_kernel.tick_committed.connect(callback)
		_expect(bool(_ack_kernel.require_tick_consumer_ack(callback).get("accepted", false)), "unique synchronous consumer binds")
		_expect(not bool(_ack_kernel.require_tick_consumer_ack(callback).get("accepted", true)), "consumer binding cannot be reset")
		_expect(not bool(_ack_kernel.acknowledge_committed_tick(callback, 0).get("accepted", true)), "ack outside callback rejected")
		var result := _ack_kernel.advance_ticks(2)
		if mode == "normal":
			_expect(bool(result.get("accepted", false)) and _ack_kernel.current_tick() == 2, "confirmed consumer advances")
			_expect(bool(_ack_kernel.capture_snapshot().get("accepted", false)) and _recipe_ok(_ack_kernel), "postcallback export and isolated replay pass")
		else:
			_expect(not bool(result.get("accepted", true)) and _ack_kernel.current_tick() == 1, "missing ack or failed binding stops before tick2")
			_expect(not bool(_ack_kernel.pending_command_observation("world").get("valid", true)), "ack failure cannot attest empty queue")
			if mode == "halt_after_ack":
				_expect(str(_ack_kernel.debug_snapshot()["tick_consumer_failure"]) == "after_ack_failure", "first failure wins over ack and later failure")
		_ack_kernel.free()
	_ack_kernel = _new_kernel()
	_ack_kernel.tick_committed.connect(callback, CONNECT_DEFERRED)
	_expect(not bool(_ack_kernel.require_tick_consumer_ack(callback).get("accepted", true)), "deferred consumer cannot bind")
	_ack_kernel.free()

func _test_rollback() -> void:
	var kernel := _new_kernel()
	var phase := kernel.enter_world_phase("match.bench", "rollback", "resolving")["phase"] as Dictionary
	kernel.advance_ticks(5)
	kernel.close_world_phase(str(phase["boundary_id"]), "resolved")
	kernel.submit_command(_cmd("rejecting", 1, "reject"))
	var before := kernel.state_fingerprint()
	var result := kernel.advance_ticks(1)
	_expect(not bool(result.get("accepted", true)), "reducer rejection reaches caller")
	_expect(kernel.current_tick() == 5 and kernel.command_tick("world") == 0, "failed tick rolls back both times")
	_expect(kernel.state_fingerprint() == before, "failed tick rolls back domain RNG, timing and lineage")
	kernel.free()
