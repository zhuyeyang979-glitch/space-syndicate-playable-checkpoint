extends SceneTree
# Shape and mutation negatives for the existing read-only Adapter observer.
const Adapter := preload("res://scripts/v076/direct_action/v076_v075_production_adapter_v1.gd")
const Flow := preload("res://scripts/v075_runtime/v075_application_flow.gd")
class KernelFixture extends Node:
	func debug_snapshot() -> Dictionary:
		return {"domain_count": 2, "current_tick": 7}
	func pending_command_observation(domain: String) -> Dictionary:
		return {"valid": true, "domain_id": domain, "current_tick": 7, "pending_command_count": 0}
class DirectFixture extends Node:
	func debug_snapshot() -> Dictionary:
		return {"configured": true, "domain_id": "future.private_direct_action_input"}
	func terminal_drain_snapshot() -> Dictionary:
		return {"valid": true, "unresolved_action_ids": []}
class RuntimeFixture extends Node:
	func phase() -> String:
		return "submission"
class MonsterPortFixture extends Node:
	var row := {"valid": true, "drained": true, "domain_id": "monster.l1.move", "current_tick": 7, "pending_command_count": 0, "moving_count": 0, "unconsumed_terminal_receipt_count": 0}
	func monster_terminal_drain_snapshot() -> Dictionary:
		return row.duplicate(true)
class PendingFixture extends RefCounted:
	var snapshot := {"valid": true, "domain_id": "monster.l1.move", "pending_command_count": 0, "current_tick": 7}
	func pending_command_observation(_domain: String) -> Dictionary:
		return snapshot.duplicate(true)
class ReceiptFixture extends RefCounted:
	var snapshot := {"consumed": true, "result_fingerprint": "a".repeat(64)}
	func v076_monster_production_receipt_status(_id: String) -> Dictionary:
		return snapshot.duplicate(true)
class ObservedAdapter extends Adapter:
	var fixture_state := {"monsters": {}, "move_receipts": []}
	func _bound() -> bool:
		return true
	func _monster_state() -> Dictionary:
		return fixture_state.duplicate(true)
	func configure_fixture(k: Variant, r: Variant) -> void:
		_kernel = k
		_runtime_owner = r
		_monster_production_configured = true
var checks := 0
var failures: Array[String] = []
func _init() -> void:
	call_deferred("_run")
func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
func _run() -> void:
	var k := PendingFixture.new()
	var r := ReceiptFixture.new()
	var a := ObservedAdapter.new()
	a.configure_fixture(k, r)
	_check(bool(a.monster_terminal_drain_snapshot().get("drained", false)), "empty canonical fixture is drained")
	var receipt := {"monster_id": "m", "kind": "MOVE_STEP", "status": "ARRIVED", "production_cutover": true, "production_movement_id": "movement.actual"}
	a.fixture_state = {"monsters": {"m": {"status": "ARRIVED", "production_cutover": true}}, "move_receipts": [receipt]}
	var before := [a.fixture_state.duplicate(true), k.snapshot.duplicate(true), r.snapshot.duplicate(true), a.debug_snapshot()]
	var success := a.monster_terminal_drain_snapshot()
	_check(bool(success.get("valid", false)) and bool(success.get("drained", false)), "consumed real-shaped terminal receipt is drained")
	_check(success == a.monster_terminal_drain_snapshot() and before == [a.fixture_state, k.snapshot, r.snapshot, a.debug_snapshot()], "repeat reads preserve counters and state")
	success["pending_command_count"] = 999
	_check(int(a.monster_terminal_drain_snapshot().get("pending_command_count", -1)) == 0, "returned fields cannot mutate observer")
	for key in ["kind", "status", "production_cutover", "production_movement_id", "monster_id"]:
		var bad := receipt.duplicate(true)
		bad.erase(key)
		a.fixture_state["move_receipts"] = [bad]
		_check(not bool(a.monster_terminal_drain_snapshot().get("valid", true)), "missing terminal " + key + " rejects")
	for change in [["kind", "UNKNOWN"], ["status", "BROKEN"], ["production_cutover", 0], ["production_cutover", false], ["production_movement_id", 17]]:
		var bad := receipt.duplicate(true)
		bad[change[0]] = change[1]
		a.fixture_state["move_receipts"] = [bad]
		_check(not bool(a.monster_terminal_drain_snapshot().get("valid", true)), "invalid terminal " + str(change[0]) + " rejects")
	a.fixture_state["move_receipts"] = [receipt]
	a.fixture_state["monsters"]["m"]["status"] = "BROKEN"
	_check(not bool(a.monster_terminal_drain_snapshot().get("valid", true)), "unknown movement state rejects")
	a.fixture_state["monsters"]["m"]["status"] = "MOVING"
	_check(not bool(a.monster_terminal_drain_snapshot().get("drained", true)), "active physical movement blocks drain")
	a.fixture_state["monsters"]["m"]["status"] = "ARRIVED"
	for fingerprint in ["z".repeat(64), "A".repeat(64), ""]:
		r.snapshot["result_fingerprint"] = fingerprint
		_check(not bool(a.monster_terminal_drain_snapshot().get("valid", true)), "invalid consumed fingerprint rejects")
	r.snapshot = {"consumed": false, "result_fingerprint": ""}
	_check(not bool(a.monster_terminal_drain_snapshot().get("drained", true)), "unconsumed terminal receipt blocks drain")
	r.snapshot = {"consumed": true, "result_fingerprint": "a".repeat(64)}
	k.snapshot["pending_command_count"] = 1
	_check(not bool(a.monster_terminal_drain_snapshot().get("drained", true)), "pending future world command blocks drain")
	k.snapshot["pending_command_count"] = 0
	for change in [["valid", 1], ["current_tick", "7"], ["pending_command_count", false]]:
		var prior := k.snapshot.duplicate(true)
		k.snapshot[change[0]] = change[1]
		_check(not bool(a.monster_terminal_drain_snapshot().get("valid", true)), "invalid pending observation " + str(change[0]) + " rejects")
		k.snapshot = prior
	a.fixture_state["move_receipts"] = [{"kind": "MOVE_ACCEPTED"}]
	_check(bool(a.monster_terminal_drain_snapshot().get("valid", false)), "accepted movement receipt needs no terminal-only fields")
	a.free()
	_check(checks == 25, "all Adapter observer cases execute")
	_test_flow_shape()
	_check(checks == 42, "all Adapter and Flow cases execute")
	print("V076_MONSTER_TERMINAL_DRAIN_OBSERVATION_TEST|status=%s|passed=%d|total=%d|failures=%s" % ["PASS" if failures.is_empty() else "FAIL", checks-failures.size(), checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)

func _test_flow_shape() -> void:
	var flow := Flow.new()
	var k := KernelFixture.new()
	var d := DirectFixture.new()
	var r := RuntimeFixture.new()
	var m := MonsterPortFixture.new()
	flow.set("_v076_kernel", k)
	flow.set("_v076_private_direct_action_owner", d)
	flow.set("_v076_production_adapter", m)
	flow.set("_runtime_owner", r)
	flow.set("_v076_production_ready", true)
	var original := m.row.duplicate(true)
	_check(bool(flow.terminal_drain_snapshot().get("drained", false)), "Flow accepts matching empty domain contract")
	for key in ["pending_command_count", "moving_count", "unconsumed_terminal_receipt_count"]:
		m.row = original.duplicate(true)
		m.row[key] = 1
		_check(not bool(flow.terminal_drain_snapshot().get("valid", true)), "Flow rejects false drained claim with " + key)
		m.row["drained"] = false
		var pending := flow.terminal_drain_snapshot()
		_check(bool(pending.get("valid", false)) and not bool(pending.get("drained", true)), "Flow accepts honest pending " + key)
	for change in [["domain_id", "wrong"], ["current_tick", 8], ["current_tick", "7"], ["pending_command_count", -1], ["moving_count", false], ["valid", 1], ["drained", 1], ["pending_command_count", {}]]:
		m.row = original.duplicate(true)
		m.row[change[0]] = change[1]
		_check(not bool(flow.terminal_drain_snapshot().get("valid", true)), "Flow rejects malformed " + str(change[0]))
	m.row = original.duplicate(true)
	m.row.erase("unconsumed_terminal_receipt_count")
	_check(not bool(flow.terminal_drain_snapshot().get("valid", true)), "Flow rejects missing completion count")
	flow.free()
	k.free()
	d.free()
	r.free()
	m.free()
