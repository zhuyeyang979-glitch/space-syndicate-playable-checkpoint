extends SceneTree
const Core := preload("res://scripts/v07_semantic/v07_dbg_deck_core.gd")
const Kernel := preload("res://scripts/v076/simulation/v076_deterministic_kernel.gd")
const Bench := preload("res://scripts/bench/v076_kernel_world_time_bench.gd")
const Codec := preload("res://scripts/v076/simulation/v076_authority_state_codec.gd")
const OWNER := "player.alpha"
const MATCH := "match.expiry"
var checks := 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func _clock() -> Kernel:
	var kernel := Kernel.new()
	kernel.configure(732601)
	kernel.register_domain("world", {"value": 0, "ticks": [], "cooldown_until_tick": 5}, Bench.Domain)
	kernel.enable_world_time(MATCH, ["world"])
	return kernel
func _state(core: RefCounted) -> Dictionary:
	return core.core_authority_snapshot()["state"]
func _end(core: RefCounted, request: String, boundary: String) -> Dictionary:
	return core.create_authority_intent(request, Core.ACTION_END_MAINTENANCE, {"boundary_id": boundary})
func _bring_pair(core: RefCounted, kernel: Kernel, semantic_id: String) -> Array:
	for cycle in range(1, 25):
		var before := _state(core)
		for card in before["hand"]:
			if str(card["semantic_id"]) != semantic_id:
				var played: Dictionary = core.apply_intent(core.create_intent("play.%d.%s" % [cycle, card["instance_id"]], OWNER, Core.ACTION_PLAY_CARD, {"instance_id": card["instance_id"]}))
				if not bool(played.get("success", false)):
					return []
		var completed: Dictionary = core.apply_intent(core.create_authority_intent("complete.%d" % cycle, Core.ACTION_COMPLETE_BATCH))
		if not bool(completed.get("success", false)):
			return []
		var batch := int(_state(core)["batch_index"])
		var entered := kernel.enter_world_phase(MATCH, "batch.%s.%04d" % [MATCH, batch], "maintenance")
		var matches: Array = []
		for card in _state(core)["hand"]:
			if str(card["semantic_id"]) == semantic_id:
				matches.append(card["instance_id"])
		if matches.size() >= 2:
			return [matches[0], matches[1]]
		var ended: Dictionary = core.apply_intent(core.create_intent("end.%d" % cycle, OWNER, Core.ACTION_END_MAINTENANCE))
		if not bool(ended.get("success", false)):
			return []
		kernel.close_world_phase(str(entered["phase"]["boundary_id"]), "manual_complete")
	return []
func _run() -> void:
	var core := Core.new()
	core.initialize(OWNER, 900626424)
	var kernel := _clock()
	var fake := Node.new()
	_check(not bool(core.bind_maintenance_clock_v1(fake, MATCH).get("bound", true)), "fake timer authority rejected")
	fake.free()
	_check(not bool(core.bind_maintenance_clock_v1(kernel, "wrong").get("bound", true)), "foreign match clock rejected")
	_check(bool(core.bind_maintenance_clock_v1(kernel, MATCH).get("bound", false)), "real clock binds initial deck")
	var spec := Core.standard_card_spec("life", "factory", 1)
	for i in range(2):
		var purchased := core.apply_intent(core.create_authority_intent("purchase.%d" % i, Core.ACTION_ACCEPT_PURCHASE, {"purchase_receipt_id": "track.purchase.%d" % i, "card_spec": spec}))
		_check(bool(purchased.get("success", false)), "existing authorized purchase fixture supplies merge family")
	var pair := _bring_pair(core, kernel, str(spec["semantic_id"]))
	_check(pair.size() == 2, "real draws and maintenance cycles reach purchased pair without state injection")
	if pair.size() != 2:
		kernel.free()
		_finish()
		return
	var phase := kernel.world_phase_snapshot()["phase"] as Dictionary
	var boundary := str(phase["boundary_id"])
	var before := core.core_authority_snapshot()
	_check(not bool(core.apply_intent(_end(core, "early", boundary)).get("success", true)), "premature authority expiry rejected")
	_check(core.core_authority_snapshot() == before, "rejected expiry preserves all deck state and RNG")
	kernel.advance_ticks(159)
	var merged := core.apply_intent(core.create_intent("merge.before", OWNER, Core.ACTION_MERGE_CARDS, {"left_instance_id": pair[0], "right_instance_id": pair[1]}))
	_check(bool(merged.get("success", false)), "explicit legal merge accepted before deadline")
	var retained := _state(core).duplicate(true)
	kernel.advance_ticks(1)
	before = core.core_authority_snapshot()
	for action in [Core.ACTION_MERGE_CARDS, Core.ACTION_MERGE_COMMODITIES]:
		var denied := core.apply_intent(core.create_intent("after." + action, OWNER, action, {"left_instance_id": pair[0], "right_instance_id": pair[1]}))
		_check(not bool(denied.get("success", true)) and str(denied.get("reason_code", "")) == "maintenance_deadline_elapsed", "deadline rejects merge before pair mutation")
	_check(not bool(core.apply_intent(core.create_intent("manual.late", OWNER, Core.ACTION_END_MAINTENANCE)).get("success", true)), "deadline wins manual completion race")
	_check(not bool(core.apply_intent(_end(core, "wrong.boundary", boundary + ".wrong")).get("success", true)), "foreign boundary rejected")
	_check(core.core_authority_snapshot() == before, "all deadline negatives preserve state and RNG")
	var end_intent := _end(core, "expiry", boundary)
	var receipt := core.apply_intent(end_intent)
	_check(bool(receipt.get("success", false)), "live authority expiry accepted")
	var after := _state(core)
	for key in ["hand", "draw_pile", "discard", "merge_history", "starter_rng", "reshuffle_rng", "commodity_inventory"]:
		_check(Codec.fingerprint(after[key]) == Codec.fingerprint(retained[key]), "expiry preserves committed merge and " + key)
	var once := core.core_authority_snapshot()
	_check(core.apply_intent(end_intent) == receipt and core.core_authority_snapshot() == once, "duplicate expiry returns same receipt without second effect")
	kernel.close_world_phase(boundary, "system_expiry")
	kernel.free()
	var unbound := Core.new()
	unbound.initialize(OWNER, 0)
	unbound.apply_intent(unbound.create_authority_intent("complete", Core.ACTION_COMPLETE_BATCH))
	_check(not bool(unbound.apply_intent(_end(unbound, "forged", boundary)).get("success", true)), "unbound legacy deck cannot accept forged authority timeout")
	kernel = _clock()
	var other := Core.new()
	other.initialize(OWNER, 0)
	other.bind_maintenance_clock_v1(kernel, MATCH)
	other.apply_intent(other.create_authority_intent("complete", Core.ACTION_COMPLETE_BATCH))
	phase = kernel.enter_world_phase(MATCH, "batch.%s.0002" % MATCH, "maintenance")["phase"]
	kernel.advance_ticks(160)
	_check(not bool(other.apply_intent(_end(other, "wrong.batch", str(phase["boundary_id"]))).get("success", true)), "expired clock for a different batch cannot end this deck")
	kernel.free()
	_finish()
func _finish() -> void:
	print("V076_DBG_MAINTENANCE_EXPIRY_TEST|status=%s|passed=%d|total=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks-failures.size(), checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
