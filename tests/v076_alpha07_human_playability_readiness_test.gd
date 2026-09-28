extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"
const FIXED_SEED := 900626424
const VIEWPORTS := [
	Vector2i(1366, 768),
	Vector2i(1600, 960),
	Vector2i(1920, 1080),
]

var _checks := 0
var _failures: Array[String] = []
var _receipts: Array[Dictionary] = []
var _real_pointer_trace: Array[Dictionary] = []
var _direct_method_call_false_green_count := 0
var _pointer_activation_screen: Control
var _natural_public_mini_observation_completed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	if OS.get_environment("V076_READINESS_FUNCTIONAL_ONLY") != "1":
		for viewport_size in VIEWPORTS:
			var context := await _start_from_real_ui(viewport_size)
			await _assert_viewport(context, viewport_size)
			await _dismiss_coach_before_play(context)
			await _assert_public_mini_rail(context)
			if viewport_size == Vector2i(1600, 960):
				await _assert_natural_public_mini_layout(context)
			await _cleanup(context)
	var functional_context := await _start_from_real_ui(Vector2i(1600, 960))
	if not functional_context.is_empty():
		await _assert_coach_pacing_gate(functional_context)
		await _dismiss_coach_before_play(functional_context)
		await _assert_real_pointer_contract(functional_context)
		await _assert_pause_freezes_submission_timer(functional_context)
		await _assert_real_card_and_action_path(functional_context)
		await _assert_pacing_controls(functional_context)
		await _assert_coach_step3(functional_context)
		_assert_public_feedback_display(functional_context)
		_measure_existing_acceptance_observers(functional_context)
		await _cleanup(functional_context)
	var normal_context := await _start_from_real_ui(Vector2i(1600, 960))
	if not normal_context.is_empty():
		await _dismiss_coach_before_play(normal_context)
		await _assert_normal_one_click(normal_context)
		await _cleanup(normal_context)
	if OS.get_environment("V076_READINESS_FUNCTIONAL_ONLY") != "1":
		_expect(_checks >= 60, "readiness gate executes at least sixty checks")
		_expect(_natural_public_mini_observation_completed, "full readiness completes natural observation and all final assertions")
	_expect(_direct_method_call_false_green_count == 0, "human readiness uses no direct _gui_input method proof")
	print((
		"V076_ALPHA07_HUMAN_PLAYABILITY_READINESS|status=%s|passed=%d|total=%d|"
		+ "production_main_scene_used=true|fixture_state_injection_count=0|"
		+ "human_green_claimed=false|direct_method_call_false_green_count=%d|real_pointer_trace=%s|details=%s"
	) % [
			"PASS" if _failures.is_empty() else "FAIL",
			_checks - _failures.size(),
			_checks,
			_direct_method_call_false_green_count,
			JSON.stringify(_real_pointer_trace),
			JSON.stringify(_failures),
		]
	)
	quit(0 if _failures.is_empty() else 1)




func _normal_instance_ids(cards: Array) -> Array[String]:
	var ids: Array[String] = []
	for card in cards:
		ids.append(str((card as Dictionary).get("instance_id", "")))
	return ids


func _assert_normal_one_click(context: Dictionary) -> void:
	var screen := context.get("screen") as Control
	var flow := context.get("flow") as Node
	var runtime := flow.get("_runtime_owner") as Node
	_pointer_activation_screen = screen
	var intents: Array[Dictionary] = []
	var private_receipts: Array[Dictionary] = []
	screen.application_intent_requested.connect(func(intent: Dictionary) -> void:
		intents.append(intent.duplicate(true))
	)
	flow.deck_lifecycle_presentation_receipt_ready.connect(func(receipt: Dictionary) -> void:
		private_receipts.append(receipt.duplicate(true))
	)
	var track := screen.find_child("TrackRail", true, false) as Control
	var normal: Control
	var payload: Dictionary = {}
	for child in track.get_children():
		if not child.has_method("payload"):
			continue
		var item := child.call("payload") as Dictionary
		if str(item.get("card_kind", "")) == "normal_card" and bool(item.get("claimable", false)):
			normal = child as Control
			payload = item.duplicate(true)
			break
	_expect(normal != null, "normal one-click proof has a naturally legal own-segment offer")
	if normal == null:
		return
	var source_id := str(payload.get("instance_id", ""))
	var definition_id := str(payload.get("card_definition_id", ""))
	_expect(not source_id.is_empty() and not definition_id.is_empty(), "normal offer has exact source and definition identity")
	_expect(not normal.tooltip_text.contains("确认") and normal.tooltip_text.contains("满手"), "normal offer advertises one click and full-hand discard without extra confirmation")
	var before := flow.call("local_snapshot") as Dictionary
	var before_facts := (before.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var hand_before := _normal_instance_ids(before_facts.get("hand", []) as Array)
	var discard_before := _normal_instance_ids(before_facts.get("discard", []) as Array)
	var commodity_before := _normal_instance_ids(before_facts.get("commodity_inventory", []) as Array)
	_expect(hand_before.size() == 5, "ordinary single-click starts with a full five-card hand")
	await _click_card(normal)
	for _frame in range(12):
		await process_frame
	var matching_intents: Array[Dictionary] = []
	for intent in intents:
		if str(intent.get("intent_kind", "")) == "track.acquire" and str((intent.get("parameters", {}) as Dictionary).get("source_instance_id", "")) == source_id:
			matching_intents.append(intent)
	_expect(matching_intents.size() == 1, "one real normal-card click emits exactly one matching acquire intent")
	var intent_id := str(matching_intents[0].get("intent_id", "")) if matching_intents.size() == 1 else ""
	var matching_app: Array[Dictionary] = []
	for receipt in _receipts:
		if str(receipt.get("intent_id", "")) == intent_id and not intent_id.is_empty():
			matching_app.append(receipt)
	_expect(matching_app.size() == 1, "normal acquire has exactly one application receipt for the actual intent ID")
	if matching_app.size() == 1:
		_expect(bool(matching_app[0].get("accepted", false)) and str(matching_app[0].get("card_kind", "")) == "normal_card", "normal application receipt accepts the exact ordinary acquisition")
		_expect(str(matching_app[0].get("destination_zone", "")) in ["discard", "personal_discard"], "normal application receipt chooses authoritative discard")
	if matching_intents.size() == 1:
		_expect((matching_intents[0].get("parameters", {}) as Dictionary).keys() == ["source_instance_id"], "UI submits only source identity and no invented actor/cash/asset authority")
	var matching_private: Array[Dictionary] = []
	for receipt in private_receipts:
		if str(receipt.get("event_kind", "")) == "CARD_ACQUIRE" and str(receipt.get("source_track_instance_id", "")) == source_id:
			matching_private.append(receipt)
	_expect(matching_private.size() == 1, "normal acquire has exactly one owner-private intake receipt for its source")
	var after := flow.call("local_snapshot") as Dictionary
	var after_facts := (after.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var discard_after := _normal_instance_ids(after_facts.get("discard", []) as Array)
	_expect(_normal_instance_ids(after_facts.get("hand", []) as Array) == hand_before, "normal buy leaves all five original hand instances unchanged")
	_expect(_normal_instance_ids(after_facts.get("commodity_inventory", []) as Array) == commodity_before, "normal buy does not enter commodity inventory")
	_expect(discard_after.size() == discard_before.size() + 1, "normal buy adds exactly one discard instance")
	if matching_private.size() == 1:
		var intake := matching_private[0]
		var card_id := str(intake.get("card_instance_id", ""))
		_expect(not card_id.is_empty() and card_id != source_id, "normal intake creates a distinct personal card identity")
		_expect(discard_after.count(card_id) == 1 and not discard_before.has(card_id), "the exact intake card occurs once in discard, not a coincidental count increment")
		_expect(str(intake.get("card_definition_id", "")) == definition_id, "personal card definition equals the selected offer")
		_expect(str(intake.get("owner_player_id", "")) == str(runtime.call("local_player_id")) and bool(intake.get("current_player_authorized", false)), "private intake belongs to the current authorized player")
		_expect(str(intake.get("target_zone", "")) == "discard", "private intake and public application agree on discard")
		var source_receipt := (runtime.get("_track_core") as RefCounted).call("authoritative_receipt_v1", str(intake.get("source_authority_receipt_id", ""))) as Dictionary
		_expect(not source_receipt.is_empty() and str(source_receipt.get("receipt_fingerprint", "")) == str(intake.get("source_receipt_fingerprint", "")), "private intake fingerprint binds the retained actual track authority receipt")
	var original_intent_count := intents.size()
	# UI-input negatives, not player/gameplay state injection or positive pointer proof.
	screen.call("_on_track_card_activated", payload)
	screen.call("_on_track_card_activated", {"instance_id": "foreign.absent", "claimable": true, "card_kind": "commodity_card"})
	screen.call("_on_track_card_activated", {"instance_id": "", "claimable": true, "card_kind": "normal_card"})
	_expect(intents.size() == original_intent_count, "stale/foreign/empty cached payloads cannot submit another acquisition")
	var guard := load("res://scripts/ui/v075/v075_sample_game_screen.gd").new() as Control
	guard.set("_action_submission_pending", true)
	guard.set("_selected_card_id", "pending.hand.identity")
	guard.set("_selected_track_item", {"instance_id": "pending.original"})
	guard.call("_on_track_card_activated", payload)
	_expect(bool(guard.get("_action_submission_pending")) and str(guard.get("_selected_card_id")) == "pending.hand.identity", "pending input guard runs before selection reset")
	_expect(str((guard.get("_selected_track_item") as Dictionary).get("instance_id", "")) == "pending.original" and int(guard.get("_track_card_activation_count")) == 0, "pending duplicate does not replace receipt context or dispatch")
	guard.free()
	# Isolated presentation rejection: no Runtime/Track state is injected.
	var authority_before := flow.call("presentation_authority_guard_snapshot") as Dictionary
	var pending_contexts := (screen.get("_pending_deck_acquisition_contexts") as Dictionary).duplicate(true)
	pending_contexts["ui.rejected.source"] = {"source_global_rect": Rect2(1, 1, 10, 10)}
	screen.set("_pending_deck_acquisition_contexts", pending_contexts)
	var cancelled_before := int(screen.get("_deck_acquisition_pending_cancel_count"))
	screen.call("_apply_human_flow_receipt", {"intent_kind": "track.acquire", "accepted": false, "reason_code": "track_prepare_failed"}, {"mode": "purchase", "track_item": {"instance_id": "ui.rejected.source", "card_kind": "normal_card"}, "started_msec": Time.get_ticks_msec()})
	_expect(not (screen.get("_pending_deck_acquisition_contexts") as Dictionary).has("ui.rejected.source"), "rejected acquisition retires only its pending UI correlation context")
	_expect(int(screen.get("_deck_acquisition_pending_cancel_count")) == cancelled_before + 1, "rejected context is cancelled exactly once")
	_expect(flow.call("presentation_authority_guard_snapshot") == authority_before, "presentation rejection cleanup changes no game authority")
	print("V076_NORMAL_ONE_CLICK|source=%s|intent=%s|application=%s|private=%s|hand_before=%s|discard_after=%s|extra_confirm_clicks=0|ui_only_guard_fixture=2" % [source_id, intent_id, JSON.stringify(matching_app), JSON.stringify(matching_private), JSON.stringify(hand_before), JSON.stringify(discard_after)])


func _assert_public_feedback_display(context: Dictionary) -> void:
	var screen := context.get("screen") as Control
	var flow := context.get("flow") as Node
	var surface := screen.find_child("CentralPublicActionArrangement", true, false) as Control
	_expect(surface != null, "public feedback reuses the production arrangement")
	if surface == null:
		return
	var before := surface.call("arrangement_debug_snapshot") as Dictionary
	var snapshot_before := flow.call("local_snapshot") as Dictionary
	# Pure derived-display inputs only: never enqueue a synthetic receipt, call
	# an authority operation, or inject fixtures into production state.
	var cases := [
		["facility_action_resolved", "facility_action_resolved", "RESOLVED", "效果已生效"],
		["monster_action_resolved", "monster_card_mode_resolved", "RESOLVED", "效果已生效"],
		["military_action_resolved", "military_region_assault_resolved", "RESOLVED", "效果已生效"],
		["military_action_resolved", "military_monster_assault_resolved", "RESOLVED", "效果已生效"],
		["facility_action_fizzled", "facility_target_invalid_slot_occupied", "FIZZLED", "目标已被先前行动占用"],
		["facility_action_fizzled", "facility_target_invalid_generation_changed", "FIZZLED", "目标已变化"],
		["facility_action_fizzled", "facility_target_invalid_owner_changed", "FIZZLED", "目标归属已变化"],
		["facility_action_fizzled", "facility_target_invalid_rank_changed", "FIZZLED", "目标等级已变化"],
		["facility_action_fizzled", "facility_target_invalid_damage_changed", "FIZZLED", "目标状态已变化"],
		["monster_action_fizzled", "private_reason_sentinel", "FIZZLED", "目标已不满足条件"],
		["military_action_fizzled", "private_reason_sentinel", "FIZZLED", "目标已不满足条件"],
		["facility_action_resolved", "", "RESOLVED", "效果已生效"],
		["unified_track_acquisition", "commodity_claimed", "ACQUIRED", "商品已进入库存"],
		["unified_track_acquisition", "normal_card_purchased_to_discard", "ACQUIRED", "卡牌已进入弃牌堆"],
		["victory_qualification_latched", "complete_major_round_before_final_settlement", "QUALIFIED", "已达成资格，等待本轮结束"],
		["final_settlement", "final_settlement_committed_exact_once", "SETTLED", "终局结果已确认"],
	]
	for item in cases:
		var receipt := {"receipt_id": "display.test", "receipt_fingerprint": "unchanged.fingerprint", "accepted": true, "outcome_id": item[0], "reason_code": item[1], "target_region_id": "region.002", "region_id": "region.001", "private_hand": "private_hand_sentinel", "actor_id": "private_actor_sentinel"}
		var original := JSON.stringify(receipt)
		var entry := screen.call("_public_history_entry", receipt) as Dictionary
		_expect(str(entry.get("status_label", "")) == item[2], "%s/%s exact typed display state" % [item[0], item[1]])
		_expect(str(entry.get("result_label", "")) == item[3], "%s/%s safe result text" % [item[0], item[1]])
		_expect(str(entry.get("target_label", "")) == str(screen.call("_region_label", "region.002")), "public target_region_id wins over region_id")
		var detail := str(surface.call("_resolution_public_detail", receipt))
		_expect(detail.begins_with(str(item[3])), "resolution detail shares the exact public outcome display")
		var rich := str(screen.call("_public_action_line", entry))
		var plain := str(screen.call("_plain_public_action_line", entry))
		_expect(not (rich + plain + detail + JSON.stringify(entry)).contains("private_"), "display drops private sentinels and unknown raw reason")
		_expect(not rich.contains(str(item[2])) and not plain.contains(str(item[2])), "visible status is localized without changing machine state")
		_expect(JSON.stringify(receipt) == original and entry.get("public_receipt_identity") == "public:display.test", "display preserves source bytes identity and fingerprint")
	var invalid := [
		{}, {"outcome_id": "unknown_fizzled", "reason_code": "[url=private_sentinel]"},
		{"outcome_id": "combat_action_ready", "reason_code": "combat_action_ready_for_authority"},
		{"outcome_id": "facility_action_resolved", "accepted": false},
		{"outcome_id": "facility_action_resolved", "accepted": "true"},
		{"outcome_id": "facility_action_resolved", "accepted": 1},
		{"outcome_id": "facility_action_resolved", "reason_code": []},
		{"outcome_id": "facility_action_resolved", "reason_code": null},
		{"outcome_id": ["facility_action_resolved"]},
		{"outcome_id": "facility_action_resolved", "fizzled": true},
		{"outcome_id": "facility_action_fizzled", "fizzled": false},
		{"outcome_id": "facility_action_resolved", "reason_code": "facility_target_invalid_slot_occupied"},
		{"outcome_id": "facility_action_fizzled", "reason_code": "facility_action_resolved"},
		{"outcome_id": "facility_action_resolved", "reason_code": "monster_card_mode_resolved"},
		{"outcome_id": "unified_track_acquisition", "reason_code": "unknown_success"},
		{"outcome_id": "final_settlement", "reason_code": "complete_major_round_before_final_settlement"},
	]
	for receipt in invalid:
		var entry := screen.call("_public_history_entry", receipt) as Dictionary
		_expect(entry.get("status_label") == "UNCONFIRMED" and entry.get("result_label") == "结果待确认", "unknown rejected malformed or contradictory outcome never implies success")
		_expect(not JSON.stringify(entry).contains("private_sentinel"), "unknown reason is not public text")
	var fallback := screen.call("_public_history_entry", {"outcome_id": "facility_action_resolved", "region_id": "region.001", "target_region_id": ""}) as Dictionary
	_expect(fallback.get("target_label") == screen.call("_region_label", "region.001"), "empty public target falls back to existing region")
	for state in ["QUEUED", "FOCUSED", "RESOLVING", "EFFECT_PRESENTED", "RESOLVED", "FIZZLED", "PASS", "UNCONFIRMED"]:
		var entry := {"state": state, "card_face_mode": "back", "label": "匿名牌", "detail": "公开效果"}
		var original := JSON.stringify(entry)
		var face := surface.call("_face_data_for_entry", entry) as Dictionary
		var localized := V075PublicActionArrangement.public_state_text(state)
		_expect(face.get("play_state") == localized and face.get("action_state") == localized, "card state uses display-only localization")
		_expect(str(face.get("tooltip", "")).contains(localized) and not str(face.get("tooltip", "")).contains(state), "card hover does not leak machine stage")
		_expect(JSON.stringify(entry) == original, "card display leaves machine entry unchanged")
	for public_label in ["等待提交", "等待结算", "即将结算", "正在结算", "已结算"]:
		_expect(V075PublicActionArrangement.public_state_text(public_label) == public_label, "existing public projection labels retain their meaning")
	_expect(V075PublicActionArrangement.public_state_text("RESOLVED") == "已结算", "animation completion never promises effect success")
	_expect(V075PublicActionArrangement.public_state_text("private_stage_sentinel") == "公开状态", "unknown stage safe fallback")
	for event_kind in ["military_region_assault", "military_monster_assault"]:
		for outcome in ["resolved", "fizzled", "unknown"]:
			var payload := {"event_kind": event_kind, "outcome": outcome, "region_id": "region.002", "private_hand": "private_combat_sentinel"}
			var original := JSON.stringify(payload)
			var projected := screen.call("_combat_public_display_payload", payload) as Dictionary
			var wrapped := screen.call("_combat_public_display_payload", {"public_payload": payload, "outcome": "resolved", "private_actor": "private_combat_sentinel"}) as Dictionary
			_expect(projected == wrapped and projected.get("outcome") == outcome and not JSON.stringify(projected).contains("private_combat_sentinel"), "public combat enum survives whitelist without private fields")
			var history := screen.call("_combat_history_entry", payload) as Dictionary
			var expected := "RESOLVED" if outcome == "resolved" else "FIZZLED" if outcome == "fizzled" else "UNCONFIRMED"
			_expect(history.get("status_label") == expected, "physical public mission outcome decides display status")
			var summary := str(history.get("subject_label", ""))
			_expect(outcome == "resolved" or summary in ["行动未生效", "公开结果待确认"], "failed or unknown physical mission summary does not claim an effect")
			var full_line := str(screen.call("_plain_public_action_line", history))
			_expect(outcome == "resolved" or (not full_line.contains("受到一次攻击") and not full_line.contains("伤害预算已分配")), "whole public mission message is consistent with its failed or unknown result")
			_expect(outcome == "resolved" or history.get("result_label") in ["行动未生效", "结果待确认"], "physical mission failure is not success")
			_expect(JSON.stringify(payload) == original, "combat display leaves raw public receipt unchanged")
	_expect(screen.call("_public_result_label", "military_region_assault", {"outcome": "resolved", "fizzled": true}) == "结果待确认", "contradictory public combat flags fail neutral")
	for event_kind in ["military_region_assault", "military_monster_assault"]:
		for malformed in [{"public_payload": []}, {"public_payload": null}, {"public_payload": "private_combat_sentinel"}, {"fizzled": "false"}, {"fizzled": 0}, {"fizzled": null}]:
			var row: Dictionary = malformed.duplicate(true)
			row["event_kind"] = event_kind
			var original := JSON.stringify(row)
			var history := screen.call("_combat_history_entry", row) as Dictionary
			_expect(history.get("status_label") == "UNCONFIRMED" and history.get("result_label") == "结果待确认" and history.get("subject_label") == "公开结果待确认", "malformed public wrapper or flag remains neutral throughout the feedback line")
			_expect(JSON.stringify(row) == original and not JSON.stringify(history).contains("private_combat_sentinel"), "malformed public shape neither mutates input nor leaks raw values")
	var ai_pass := screen.call("_ai_public_action_feed_entry", {"status": "PASS", "receipt_id": "public.ai.pass"}) as Dictionary
	_expect(ai_pass.get("status_label") == "PASS" and ai_pass.get("cost_label") == "无消耗", "AI PASS machine status and zero cost preserved")
	var after := surface.call("arrangement_debug_snapshot") as Dictionary
	_expect(before == after, "pure feedback checks do not alter live animation queue counters or stages")
	_expect(snapshot_before == flow.call("local_snapshot"), "pure feedback checks do not advance or mutate the production game")


func _assert_coach_pacing_gate(context: Dictionary) -> void:
	var screen := context.get("screen") as Control
	var flow := context.get("flow") as Node
	var coach := screen.get_node("V073PlaytestCoachMarks") as Node
	var before := flow.call("local_snapshot") as Dictionary
	var initial_screen_debug := screen.call("debug_snapshot") as Dictionary
	var initial_human := initial_screen_debug.get("human_playability", {}) as Dictionary
	_expect(bool((coach.call("debug_snapshot") as Dictionary).get("active", false)), "new game opens the coach activity gate")
	_expect(int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 0, "coach activity immediately pauses the shared effective pace")
	_expect(int(initial_human.get("coach_pacing_saved_multiplier", -1)) == 1, "coach gate saves the production default 1x once")
	var runtime := flow.get("_runtime_owner") as Node
	if runtime != null:
		runtime.call("_process", 31.0)
	var after_long_delta := flow.call("local_snapshot") as Dictionary
	_expect(
		is_equal_approx(
			float(before.get("submission_seconds_remaining", -1.0)),
			float(after_long_delta.get("submission_seconds_remaining", -2.0))
		),
		"coach gate keeps the authoritative submission timer unchanged across a 31-second delta"
	)
	var next := coach.find_child("CoachNext", true, false) as Button
	if next != null:
		next.pressed.emit()
		await process_frame
		next.pressed.emit()
		await process_frame
	var after_steps := flow.call("local_snapshot") as Dictionary
	_expect(
		is_equal_approx(
			float(before.get("submission_seconds_remaining", -1.0)),
			float(after_steps.get("submission_seconds_remaining", -2.0))
		),
		"coach step changes preserve the frozen authoritative submission timer"
	)
	await create_timer(0.12).timeout
	var after_wall_delay := flow.call("local_snapshot") as Dictionary
	_expect(
		is_equal_approx(
			float(before.get("submission_seconds_remaining", -1.0)),
			float(after_wall_delay.get("submission_seconds_remaining", -2.0))
		),
		"coach gate keeps submission time frozen during a real wall-clock delay"
	)


func _dismiss_coach_before_play(context: Dictionary) -> void:
	var screen := context.get("screen") as Control
	var flow := context.get("flow") as Node
	var coach := screen.get_node("V073PlaytestCoachMarks") as Node
	var skip := coach.find_child("CoachSkipAll", true, false) as Button
	_expect(skip != null, "coach exposes a production Skip control")
	if skip != null:
		skip.pressed.emit()
		await process_frame
		await process_frame
	_expect(not bool((coach.call("debug_snapshot") as Dictionary).get("active", true)), "Skip closes the coach activity gate")
	_expect(int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 1, "Skip restores the saved production pace exactly once")
	var human := (screen.call("debug_snapshot") as Dictionary).get("human_playability", {}) as Dictionary
	_expect(int(human.get("coach_pacing_gate_apply_count", 0)) == 1, "coach opening applies one pause request")
	_expect(int(human.get("coach_pacing_gate_restore_count", 0)) == 1, "coach Skip applies one restore request")


func _start_from_real_ui(viewport_size: Vector2i) -> Dictionary:
	root.size = viewport_size
	var packed := load(MAIN_SCENE) as PackedScene
	_expect(packed != null, "%s real main.tscn loads" % viewport_size)
	if packed == null:
		return {}
	var application := packed.instantiate()
	root.add_child(application)
	for _frame in range(4):
		await process_frame
	var screen := application.get_node_or_null("V075GameScreen") as Control
	var flow := application.get_node_or_null("V075RuntimeComposition") as Node
	_expect(screen != null, "%s production V075 screen exists" % viewport_size)
	_expect(flow != null, "%s production Application Flow exists" % viewport_size)
	if screen == null or flow == null:
		return {"application": application}
	var player_option := screen.find_child("PlayerCountOption", true, false) as OptionButton
	var start_button := screen.find_child("StartConfiguredButton", true, false) as Button
	var seed_input := screen.find_child("SeedInput", true, false) as LineEdit
	_expect(player_option != null, "%s real player-count control exists" % viewport_size)
	_expect(start_button != null, "%s real start control exists" % viewport_size)
	_expect(seed_input != null, "%s real seed control exists" % viewport_size)
	if player_option != null:
		for index in range(player_option.item_count):
			if int(player_option.get_item_metadata(index)) == 4:
				player_option.select(index)
				break
	if seed_input != null:
		seed_input.text = str(FIXED_SEED)
	_receipts = []
	flow.receipt_ready.connect(func(receipt: Dictionary) -> void:
		_receipts.append(receipt.duplicate(true))
	)
	var public_surface := screen.find_child("CentralPublicActionArrangement", true, false) as Control
	var public_mini_observed := {}
	var public_mini_observer := _capture_main_ai_mini.bind(public_surface, public_mini_observed)
	process_frame.connect(public_mini_observer)
	if start_button != null:
		start_button.pressed.emit()
	for _frame in range(12):
		await process_frame
	var snapshot := flow.call("local_snapshot") as Dictionary
	_expect(bool(snapshot.get("match_started", false)), "%s normal UI start opens the match" % viewport_size)
	_expect((snapshot.get("roster", []) as Array).size() == 4, "%s starts one human plus three AI" % viewport_size)
	_expect(str(snapshot.get("ruleset_id", "")) == "v0.7.5", "%s remains on production V075 ruleset" % viewport_size)
	return {
		"application": application,
		"screen": screen,
		"flow": flow,
		"viewport_size": viewport_size,
		"public_mini_observed": public_mini_observed,
		"public_mini_observer": public_mini_observer,
	}


func _assert_viewport(context: Dictionary, viewport_size: Vector2i) -> void:
	var screen := context.get("screen") as Control
	if screen == null:
		return
	for _frame in range(4):
		await process_frame
	var root_scroll := screen.get_node("RootMargin") as ScrollContainer
	var track_rail := screen.find_child("TrackRail", true, false) as HBoxContainer
	var planet := screen.find_child("PlanetStageViewport", true, false) as Control
	var asset_rail := screen.find_child("AssetRail", true, false) as Control
	var hand_rail := screen.find_child("HandRail", true, false) as Control
	var action_panel := screen.find_child("CurrentActionPanel", true, false) as Control
	var feed_panel := screen.find_child("PublicActionFeedPanel", true, false) as Control
	_expect(root_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "%s root vertical scrolling is disabled" % viewport_size)
	_expect(root_scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "%s root horizontal scrolling is disabled" % viewport_size)
	_expect(not root_scroll.follow_focus, "%s root does not scroll to focused controls" % viewport_size)
	_expect(screen.find_children("*", "VSplitContainer", true, false).is_empty(), "%s has no draggable vertical splitter" % viewport_size)
	_expect(track_rail != null and track_rail.get_child_count() == 10, "%s exposes ten physical sushi-track slots" % viewport_size)
	for surface in [planet, asset_rail, hand_rail, action_panel, feed_panel]:
		_expect(surface != null, "%s required primary surface exists" % viewport_size)
		if surface != null:
			_expect(surface.is_visible_in_tree(), "%s primary surface is visible" % viewport_size)
	var debug := screen.call("debug_snapshot") as Dictionary
	var human := debug.get("human_playability", {}) as Dictionary
	_expect(int(human.get("main_table_root_vertical_scroll_count", -1)) == 0, "%s debug confirms zero root scroll owners" % viewport_size)
	_expect(int(human.get("main_table_drag_splitter_count", -1)) == 0, "%s debug confirms zero splitters" % viewport_size)
	_expect(int(human.get("sushi_track_visible_slot_count", 0)) == 10, "%s debug confirms ten track slots" % viewport_size)
	_expect(bool(human.get("primary_action_button_visible", false)), "%s fixed confirm action remains visible" % viewport_size)
	_expect(bool(human.get("public_action_feed_visible", false)), "%s fixed public action feed remains visible" % viewport_size)
	_expect(bool(human.get("asset_pool_visible", false)), "%s current assets remain visible" % viewport_size)
	_expect(bool(human.get("current_hand_visible", false)), "%s current hand remains visible" % viewport_size)
	var layout := human.get("single_viewport_layout", {}) as Dictionary
	_expect(bool(layout.get("main_table_single_viewport", false)), "%s uses the single-table layout contract" % viewport_size)
	_expect(float(layout.get("table_height", 0.0)) >= 220.0, "%s preserves a readable central planet" % viewport_size)
	var confirm := screen.find_child("CurrentActionConfirmButton", true, false) as Button
	var cancel := screen.find_child("CurrentActionCancelButton", true, false) as Button
	_expect(confirm != null and confirm.focus_mode == Control.FOCUS_ALL, "%s confirm button is keyboard focusable" % viewport_size)
	_expect(cancel != null and cancel.focus_mode == Control.FOCUS_ALL, "%s cancel button is keyboard focusable" % viewport_size)


func _assert_real_pointer_contract(context: Dictionary) -> void:
	"""Exercise the production V075 tree through SceneTree GUI dispatch.

	This is deliberately additive to the inherited data-flow checks above.  It
	never emits a Button signal, calls a Control's private input method, or calls
	a map/target resolver as a substitute for a mouse event.
	"""
	var screen := context.get("screen") as Control
	if screen == null:
		return
	var arrangement := screen.find_child(
		"CentralPublicActionArrangement", true, false
	) as Control
	var planet_board := screen.find_child("PlanetBoard", true, false) as Node
	var map := planet_board.call("get_embedded_map_view") as Control \
		if planet_board != null and planet_board.has_method("get_embedded_map_view") else null
	var hand_rail := screen.find_child("HandRail", true, false) as Control
	_expect(map != null, "real V075 production map view exists for pointer dispatch")
	_expect(hand_rail != null, "real V075 hand rail exists for pointer dispatch")
	if arrangement == null or map == null or hand_rail == null:
		return
	# Public cards now remain inspectable for the 30-second submission window.
	# Confirm that persistence first, then use the real collapse button before
	# sampling the map-input contract.
	await _wait_frames(3)
	await create_timer(1.20).timeout
	await _wait_frames(2)

	var panel := arrangement.find_child(
		"PublicArrangementCardTablePopout", true, false
	) as Control
	var toggle := arrangement.find_child("PopoutToggle", true, false) as Button
	var persistent_debug := arrangement.call("arrangement_debug_snapshot") as Dictionary
	_expect(
		bool(persistent_debug.get("submission_window_active", false))
		and bool(persistent_debug.get("public_arrangement_expanded", false)),
		"public card arrangement remains inspectable past the legacy peek timeout"
	)
	if panel != null and panel.is_visible_in_tree() and toggle != null and toggle.is_visible_in_tree():
		_real_pointer_trace.append(await _dispatch_real_click(
			toggle.get_global_rect().get_center(),
			"drawer_explicit_collapse"
		))
		await _wait_frames(2)
	var handle := arrangement.find_child(
		"PublicArrangementDrawerHandle", true, false
	) as Control
	panel = arrangement.find_child(
		"PublicArrangementCardTablePopout", true, false
	) as Control
	var host := arrangement.find_child(
		"PublicArrangementPopoutHost", true, false
	) as Control
	_expect(handle != null and handle.is_visible_in_tree(), "collapsed public drawer exposes a visible handle")
	_expect(handle != null and handle.get_global_rect().position.x <= map.get_global_rect().position.x + 12.0, "collapsed public drawer handle stays on the map left edge")
	_expect(panel == null or not panel.is_visible_in_tree(), "collapsed public drawer panel is absent from the hit-test tree")
	_expect(host == null or host.mouse_filter == Control.MOUSE_FILTER_IGNORE, "public drawer host is pointer-transparent")

	var board_counts := {
		"district_selected": 0,
		"map_background_clicked": 0,
		"camera_interacted": 0,
	}
	for signal_name in board_counts.keys():
		if planet_board != null and planet_board.has_signal(str(signal_name)):
			planet_board.connect(str(signal_name), func(_value: Variant = null) -> void:
				board_counts[signal_name] = int(board_counts[signal_name]) + 1
			)

	# A center click and four interior points are enough to prove that the
	# collapsed state does not swallow the map.  An idle district click opens the
	# inherited RegionPopup; close that intentional modal immediately through its
	# production button before sampling the next map point, so a popup cannot
	# masquerade as drawer passthrough evidence.
	var map_rect := map.get_global_rect()
	var region_popup := screen.find_child("RegionPopup", true, false) as Control
	var region_popup_close := screen.find_child(
		"RegionPopupClose", true, false
	) as Button
	var region_popup_swallowed_map_click_count := 0
	var idle_points := []
	for y_ratio in [0.14, 0.32, 0.50, 0.68, 0.86]:
		for x_ratio in [0.12, 0.31, 0.50, 0.69]:
			idle_points.append(Vector2(
				map_rect.position.x + map_rect.size.x * float(x_ratio),
				map_rect.position.y + map_rect.size.y * float(y_ratio),
			))
	var collapsed_map_view_hit_count := 0
	for point_index in range(idle_points.size()):
		var point := idle_points[point_index] as Vector2
		var trace := await _dispatch_real_click(point, "collapsed_map_%02d" % point_index)
		_real_pointer_trace.append(trace)
		var hovered_pressed_path := str((trace.get("hovered_pressed", {}) as Dictionary).get("path", ""))
		if hovered_pressed_path.contains("/OverlayLayer/RegionPopup/"):
			region_popup_swallowed_map_click_count += 1
		if hovered_pressed_path.contains("/MapHost/PlanetMapView"):
			collapsed_map_view_hit_count += 1
		_expect(
			hovered_pressed_path.contains("/MapHost/PlanetMapView"),
			"each collapsed drawer map sample is received by the production MapView"
		)
		if region_popup != null and region_popup.is_visible_in_tree():
			_expect(region_popup_close != null, "idle region inspection exposes a production close control")
			if region_popup_close != null and region_popup_close.is_visible_in_tree():
				_real_pointer_trace.append(await _dispatch_real_click(
					region_popup_close.get_global_rect().get_center(),
					"region_popup_close"
				))
				await _wait_frames(2)
			_expect(not region_popup.is_visible_in_tree(), "production RegionPopup closes before the next map sample")
	var collapsed_map_hits := int(board_counts["district_selected"]) + int(board_counts["map_background_clicked"])
	_expect(collapsed_map_hits >= 1, "collapsed drawer leaves a real map click reachable")
	_expect(int(board_counts["camera_interacted"]) >= 1, "collapsed drawer leaves real map camera interaction reachable")
	_expect(collapsed_map_view_hit_count >= 20, "real pointer gate samples at least twenty collapsed-map coordinates")
	_expect(region_popup_swallowed_map_click_count == 0, "collapsed drawer map samples never hit the modal RegionPopup")

	# Expand using the actual left handle, then click outside the panel through
	# the same dispatch path.  The arrangement may close itself, but it must not
	# consume the outside map gesture.
	if handle != null and handle.is_visible_in_tree():
		_real_pointer_trace.append(await _dispatch_real_click(handle.get_global_rect().get_center(), "drawer_handle"))
		await _wait_frames(2)
		panel = arrangement.find_child("PublicArrangementCardTablePopout", true, false) as Control
		if panel != null and panel.is_visible_in_tree():
			# The Candidate 5 sidecar occupies the map's right edge.  Choose a
			# point from the production map rect that is demonstrably outside the
			# live panel instead of relying on the old centered-drawer x offset.
			var outside := _safe_map_point_outside(map_rect, panel.get_global_rect())
			var before_camera := int(board_counts["camera_interacted"])
			_real_pointer_trace.append(await _dispatch_real_drag(outside, outside + Vector2(28.0, 0.0), "expanded_outside_map"))
			_expect(int(board_counts["camera_interacted"]) > before_camera, "expanded drawer outside area reaches the map")
		await _wait_frames(2)
		panel = arrangement.find_child("PublicArrangementCardTablePopout", true, false) as Control
		_expect(panel == null or not panel.is_visible_in_tree(), "outside map input collapses the expanded drawer")

	# Authority-to-visible parity and no-hover semantic fields use only the
	# production projection controls.  No hand is injected into the scene.
	var flow := context.get("flow") as Node
	var snapshot := flow.call("local_snapshot") as Dictionary if flow != null else {}
	var facts := (snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var authority_hand := facts.get("hand", []) as Array
	var projected_ids := {}
	var visible_ids := {}
	for child in hand_rail.get_children():
		if not (child is Control) or not child.has_method("payload"):
			continue
		var card := child as Control
		var payload := card.call("payload") as Dictionary
		var instance_id := str(payload.get("instance_id", ""))
		if instance_id.is_empty():
			continue
		projected_ids[instance_id] = true
		if _control_visible_inside_viewport(card, root.get_viewport().get_visible_rect()):
			visible_ids[instance_id] = true
			await _assert_no_hover_face_semantics(card)
	_expect(projected_ids.size() == authority_hand.size(), "general hand authority and production projection counts match")
	_expect(visible_ids.size() == projected_ids.size(), "every projected general hand card is visibly inside the viewport")

	# Select one real hand card, then use the map's own district coordinate
	# discovery only to choose a point.  The click itself remains a real GUI
	# dispatch and is accepted only when the production signal/receipt changes.
	var target_card: Control = null
	for child in hand_rail.get_children():
		if child is Control and child.has_method("payload"):
			var payload := child.call("payload") as Dictionary
			if not bool(payload.get("disabled", false)):
				target_card = child as Control
				break
	if target_card != null:
		_real_pointer_trace.append(await _dispatch_real_click(target_card.get_global_rect().get_center(), "target_card"))
		await _wait_frames(2)
		_expect(
			region_popup == null or not region_popup.is_visible_in_tree(),
			"ordinary hand target mode keeps the modal RegionPopup hidden"
		)
		var selected_panel := screen.find_child("CurrentActionPanel", true, false) as Control
		var before_binding := int((screen.call("debug_snapshot") as Dictionary).get("map_target_binding_count", 0))
		var before_selection := int(board_counts["district_selected"])
		var target_binding_seen := false
		var target_selection_seen := false
		if map.has_method("get_district_control_position"):
			# Coordinate discovery is deliberately limited to the production map's
			# own district controls.  A visible district may be illegal for the
			# selected card, so probe those real coordinates until the authority's
			# legal-target query accepts one; no resolver or binding method is called
			# by the test itself.
			for index in range(16):
				var local_position := map.call("get_district_control_position", index) as Vector2
				if local_position.x < 0.0 or local_position.y < 0.0:
					continue
				var target_position := map.global_position + local_position
				_real_pointer_trace.append(await _dispatch_real_click(target_position, "real_region_target_probe_%02d" % index))
				await _wait_frames(2)
				var current_debug := screen.call("debug_snapshot") as Dictionary
				var current_binding := int(current_debug.get("map_target_binding_count", 0))
				var current_selection := int(board_counts["district_selected"])
				if current_selection > before_selection:
					target_selection_seen = true
				if current_binding > before_binding:
					target_binding_seen = true
					break
		_expect(target_selection_seen, "real target click reaches the production district signal")
		_expect(target_binding_seen, "real target click creates a production target binding")
		_expect(selected_panel == null or selected_panel.is_visible_in_tree(), "target mode keeps the fixed action panel visible")

	print("V076_REAL_POINTER_TRACE=" + JSON.stringify(_real_pointer_trace))


func _dispatch_real_click(position: Vector2, state: String) -> Dictionary:
	_push_mouse_motion(position, Vector2.ZERO)
	await process_frame
	var hovered_before := root.gui_get_hovered_control()
	_push_mouse_button(MOUSE_BUTTON_LEFT, position, true, false)
	await process_frame
	var hovered_pressed := root.gui_get_hovered_control()
	_push_mouse_button(MOUSE_BUTTON_LEFT, position, false, false)
	await process_frame
	return {
		"state": state,
		"position": position,
		"hovered_before": _control_trace(hovered_before),
		"hovered_pressed": _control_trace(hovered_pressed),
	}


func _dispatch_real_drag(start: Vector2, finish: Vector2, state: String) -> Dictionary:
	_push_mouse_motion(start, Vector2.ZERO)
	await process_frame
	_push_mouse_button(MOUSE_BUTTON_LEFT, start, true, false)
	await process_frame
	_push_mouse_motion(finish, finish - start)
	await process_frame
	_push_mouse_button(MOUSE_BUTTON_LEFT, finish, false, false)
	await process_frame
	return {
		"state": state,
		"start": start,
		"finish": finish,
		"hovered": _control_trace(root.gui_get_hovered_control()),
	}


func _safe_map_point_outside(map_rect: Rect2, blocked_rect: Rect2) -> Vector2:
	var candidates := [
		map_rect.position + Vector2(map_rect.size.x * 0.16, map_rect.size.y * 0.50),
		map_rect.position + Vector2(map_rect.size.x * 0.28, map_rect.size.y * 0.50),
		map_rect.position + Vector2(map_rect.size.x * 0.12, map_rect.size.y * 0.72),
		map_rect.position + Vector2(map_rect.size.x * 0.50, map_rect.size.y * 0.22),
	]
	for candidate in candidates:
		if map_rect.has_point(candidate) and not blocked_rect.has_point(candidate):
			return candidate
	return map_rect.position + Vector2(8.0, map_rect.size.y * 0.5)


func _control_trace(control: Variant) -> Dictionary:
	if control == null or not is_instance_valid(control) or not (control is Control):
		return {"path": "<none>"}
	var chain: Array[String] = []
	var cursor: Node = control
	while cursor != null:
		chain.append(str(cursor.get_path()))
		cursor = cursor.get_parent()
	return {
		"path": str(control.get_path()),
		"chain": chain,
		"visible": control.is_visible_in_tree(),
		"mouse_filter": control.mouse_filter,
		"focus_mode": control.focus_mode,
		"z_index": control.z_index,
		"global_rect": control.get_global_rect(),
		"modulate_alpha": control.modulate.a,
	}


func _control_visible_inside_viewport(control: Control, viewport_rect: Rect2) -> bool:
	if control == null or not control.is_visible_in_tree() or control.modulate.a <= 0.01:
		return false
	var visible_rect := control.get_global_rect().intersection(viewport_rect)
	var cursor: Node = control.get_parent()
	while cursor != null:
		if cursor is Control:
			var parent_control := cursor as Control
			if parent_control.clip_contents:
				visible_rect = visible_rect.intersection(parent_control.get_global_rect())
		cursor = cursor.get_parent()
	return visible_rect.has_area()


func _assert_no_hover_face_semantics(card: Control) -> void:
	var face := card.find_child("CardFace", true, false) as Control
	if face == null:
		_expect(false, "production hand card contains its existing CardFace renderer")
		return
	for label_name in ["NameLabel", "CostLabel", "TypeLabel", "EffectLabel", "RouteGlyphLabel"]:
		var label := face.find_child(label_name, true, false) as Label
		_expect(
			label != null and label.is_visible_in_tree() and not label.text.strip_edges().is_empty()
			and _control_visible_inside_viewport(label, root.get_viewport().get_visible_rect()),
			"unhovered card exposes readable %s" % label_name
		)


func _assert_real_card_and_action_path(context: Dictionary) -> void:
	var screen := context.get("screen") as Control
	_pointer_activation_screen = screen
	var flow := context.get("flow") as Node
	var track_rail := screen.find_child("TrackRail", true, false) as HBoxContainer
	var unaffordable: Control
	var claimable_commodity: Control
	var normal_full_hand_affordance := false
	for child in track_rail.get_children():
		if not child.has_method("payload"):
			continue
		var payload := child.call("payload") as Dictionary
		if (
			str(payload.get("card_kind", "")) == "normal_card"
			and (child as Control).tooltip_text.contains("满手")
		):
			normal_full_hand_affordance = true
		if not bool(payload.get("claimable", false)) and unaffordable == null:
			unaffordable = child as Control
		if bool(payload.get("claimable", false)) and str(payload.get("card_kind", "")) == "commodity_card":
			claimable_commodity = child as Control
	var interactive_state_count := 0
	for child in track_rail.get_children():
		if child.has_method("payload") and (child.call("payload") as Dictionary).has("claimable"):
			interactive_state_count += 1
	_expect(interactive_state_count > 0, "every visible real track card exposes an explicit interaction state")
	_expect(normal_full_hand_affordance, "normal track cards visibly explain that a full five-card hand can still acquire to discard")
	if unaffordable != null:
		await _click_card(unaffordable)
		await process_frame
		var confirm := screen.find_child("CurrentActionConfirmButton", true, false) as Button
		var reason := screen.find_child("CurrentActionReason", true, false) as Label
		_expect(confirm.disabled, "illegal track selection cannot be confirmed")
		_expect(not reason.text.strip_edges().is_empty(), "illegal track selection exposes a concrete reason")
		var cancel := screen.find_child("CurrentActionCancelButton", true, false) as Button
		if cancel != null and not cancel.disabled:
			cancel.pressed.emit()
			await process_frame
			await process_frame
	_expect(claimable_commodity != null, "normal supply exposes a legal commodity acquisition")
	var before := flow.call("local_snapshot") as Dictionary
	var before_facts := (before.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary
	var before_count := int(before_facts.get("commodity_inventory_count", 0))
	_expect(
		(before_facts.get("hand", []) as Array).size() == 5,
		"commodity acquisition probe begins with the ordinary hand at its five-card limit"
	)
	_expect(before_count < 5, "commodity acquisition probe has capacity in the independent inventory")
	if claimable_commodity != null:
		await _click_card(claimable_commodity)
		for _frame in range(4):
			await process_frame
	var after_acquire := flow.call("local_snapshot") as Dictionary
	var after_count := int(((after_acquire.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary).get("commodity_inventory_count", 0))
	_expect(after_count == before_count + 1, "real track click commits one authoritative commodity acquisition")
	_expect(_receipt_count("track.acquire", true) >= 1, "human acquisition returns an accepted track.acquire receipt")
	var track_debug := (after_acquire.get("unified_track", {}) as Dictionary).get("debug", {}) as Dictionary
	_expect(int(track_debug.get("supply_cursor_delta_on_acquisition", 0)) == 0, "acquisition does not advance the supply cursor")
	_expect(int(track_debug.get("supply_rng_draw_delta_on_acquisition", 0)) == 0, "acquisition consumes no extra supply RNG")
	var commodity_tab := screen.find_child("CommodityHandTabButton", true, false) as Button
	var general_tab := screen.find_child("GeneralHandTabButton", true, false) as Button
	var hand_rail_control := screen.find_child("HandRail", true, false) as Control
	_expect(not commodity_tab.button_pressed and general_tab.button_pressed, "commodity acquisition keeps the ordinary-hand tab active")
	_expect(hand_rail_control.get_child_count() == (before_facts.get("hand", []) as Array).size(), "ordinary hand cards remain visible immediately after commodity acquisition")
	commodity_tab.pressed.emit()
	await process_frame
	_expect(hand_rail_control.get_child_count() == after_count, "commodity tab exposes every owned commodity card")
	general_tab.pressed.emit()
	await process_frame
	var hand_inventory := (((screen.call("debug_snapshot") as Dictionary).get("human_playability", {}) as Dictionary).get("hand_control_inventory", {}) as Dictionary)
	_expect(int(hand_inventory.get("hand_duplicate_instance_control_count", -1)) == 0, "commodity/general hand surfaces keep one control per card instance")
	_expect(int(hand_inventory.get("commodity_hand_control_count", -1)) == after_count, "commodity preview control count matches authority after returning to general hand")
	var legal_actions := after_acquire.get("legal_actions", []) as Array
	var playable_card_id := ""
	for option_variant in legal_actions:
		if option_variant is Dictionary:
			playable_card_id = str((option_variant as Dictionary).get("card_instance_id", ""))
			if not playable_card_id.is_empty():
				break
	var hand_rail := screen.find_child("HandRail", true, false) as HBoxContainer
	var hand_card: Control
	for child in hand_rail.get_children():
		if child.has_method("payload") and str((child.call("payload") as Dictionary).get("instance_id", "")) == playable_card_id:
			hand_card = child as Control
			break
	_expect(hand_card != null, "a legal authoritative hand card is reachable in the fixed dock")
	if hand_card != null:
		await _click_card(hand_card)
		await process_frame
	var target_rail := screen.find_child("TargetRail", true, false) as HBoxContainer
	var target_button: Button
	for child in target_rail.get_children():
		if child is Button and not (child as Button).disabled:
			target_button = child as Button
			break
	_expect(target_button != null, "selected hand card exposes a legal existing target-query button")
	if target_button != null:
		target_button.pressed.emit()
		await process_frame
		await process_frame
	var confirm := screen.find_child("CurrentActionConfirmButton", true, false) as Button
	if confirm != null and confirm.disabled:
		var virtual_target_rail := screen.find_child(
			"V074VirtualizedTargetRail",
			true,
			false
		) as Control
		if virtual_target_rail != null:
			for candidate in virtual_target_rail.find_children(
				"VirtualTargetRow*",
				"Button",
				true,
				false
			):
				var virtual_button := candidate as Button
				if virtual_button.visible and not virtual_button.disabled:
					virtual_button.pressed.emit()
					await process_frame
					break
	if confirm != null and confirm.disabled:
		var popup_choices := screen.find_child(
			"RegionPopupTargetChoices",
			true,
			false
		) as Control
		if popup_choices != null:
			for candidate in popup_choices.find_children("*", "Button", true, false):
				var popup_button := candidate as Button
				if not popup_button.disabled:
					popup_button.pressed.emit()
					await process_frame
					break
	_expect(confirm != null and not confirm.disabled, "target binding enables fixed card confirmation")
	if confirm != null and not confirm.disabled:
		confirm.pressed.emit()
		for _frame in range(4):
			await process_frame
	_expect(_receipt_count("card.queue", true) >= 1, "real hand-target-confirm path returns an accepted card.queue receipt")
	var queued := (flow.call("local_snapshot") as Dictionary).get("queued_actions", []) as Array
	_expect(not queued.is_empty(), "authoritative queue contains the human card plan")
	await _assert_public_mini_rail(context, playable_card_id)
	var lock_button := screen.find_child("LockButton", true, false) as Button
	var started_msec := Time.get_ticks_msec()
	lock_button.pressed.emit()
	var feed_wait_frame_count := 0
	for _frame in range(50):
		await process_frame
		feed_wait_frame_count += 1
		var human := (screen.call("debug_snapshot") as Dictionary).get("human_playability", {}) as Dictionary
		if int(human.get("public_action_feed_visible_count", 0)) > 0:
			break
	var elapsed := float(Time.get_ticks_msec() - started_msec) / 1000.0
	var human_debug := (screen.call("debug_snapshot") as Dictionary).get("human_playability", {}) as Dictionary
	print("V076_FIRST_PUBLIC_ACTION_TIMING|elapsed_seconds=%s|wait_frames=%d|feed_visible_count=%d|phase=%s" % [
		elapsed,
		feed_wait_frame_count,
		int(human_debug.get("public_action_feed_visible_count", 0)),
		str((flow.call("local_snapshot") as Dictionary).get("phase", "")),
	])
	_expect(int(human_debug.get("public_action_feed_visible_count", 0)) > 0, "public receipt history projects into the fixed action feed")
	_expect(int(human_debug.get("blank_public_action_count", -1)) == 0, "action feed never emits a blank action")
	_expect(int(human_debug.get("action_feed_duplicate_entry_count", -1)) == 0, "action feed presents no duplicate public receipt")
	_expect(elapsed <= 5.0, "production pace exposes the first resolved action within five wall seconds")
	var post_lock_snapshot := flow.call("local_snapshot") as Dictionary
	_expect(str(post_lock_snapshot.get("phase", "")) != "submission", "locked production batch leaves the acquisition phase")
	var receipt_count_before_phase_reject := _receipt_count("track.acquire", true)
	var refreshed_track := screen.find_child("TrackRail", true, false) as HBoxContainer
	var phase_revalidation_card: Control
	for child in refreshed_track.get_children():
		if child.has_method("payload") and bool((child.call("payload") as Dictionary).get("claimable", false)):
			phase_revalidation_card = child as Control
			break
	_expect(phase_revalidation_card != null, "post-lock track retains a card for phase revalidation")
	if phase_revalidation_card != null:
		await _click_card(phase_revalidation_card)
		await process_frame
		var phase_confirm := screen.find_child("CurrentActionConfirmButton", true, false) as Button
		var phase_reason := screen.find_child("CurrentActionReason", true, false) as Label
		_expect(phase_confirm.disabled, "non-submission track acquisition is visibly disabled")
		_expect(phase_reason.text == "当前阶段不能取得卡牌", "non-submission track acquisition names the exact phase reason")
		_expect(_receipt_count("track.acquire", true) == receipt_count_before_phase_reject, "phase revalidation emits no acquisition intent")


func _assert_pause_freezes_submission_timer(context: Dictionary) -> void:
	var screen := context.get("screen") as Control
	var flow := context.get("flow") as Node
	var pause := screen.find_child("PauseButton", true, false) as Button
	var speed_2x := screen.find_child("Speed2xButton", true, false) as Button
	_expect(pause != null and speed_2x != null, "Pause and 2x hidden controls remain wired for timer parity")
	if pause == null or speed_2x == null:
		return
	pause.pressed.emit()
	await process_frame
	var authority_before := flow.call("local_snapshot") as Dictionary
	var human_before := (screen.call("debug_snapshot") as Dictionary).get("human_playability", {}) as Dictionary
	await create_timer(0.12).timeout
	var authority_after := flow.call("local_snapshot") as Dictionary
	var human_after := (screen.call("debug_snapshot") as Dictionary).get("human_playability", {}) as Dictionary
	_expect(int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 0, "Pause sets the shared effective pace to zero")
	_expect(is_equal_approx(float(authority_before.get("submission_seconds_remaining", -1.0)), float(authority_after.get("submission_seconds_remaining", -2.0))), "Pause freezes authoritative submission time")
	_expect(is_equal_approx(float(human_before.get("visible_submission_seconds_remaining", -1.0)), float(human_after.get("visible_submission_seconds_remaining", -2.0))), "Pause freezes the visible submission countdown")
	speed_2x.pressed.emit()
	await process_frame
	_expect(int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 2, "timer parity check restores the requested 2x pace")


func _assert_pacing_controls(context: Dictionary) -> void:
	var screen := context.get("screen") as Control
	var flow := context.get("flow") as Node
	for entry in [
		{"node": "PauseButton", "multiplier": 0},
		{"node": "Speed1xButton", "multiplier": 1},
		{"node": "Speed2xButton", "multiplier": 2},
		{"node": "Speed4xButton", "multiplier": 4},
	]:
		var button := screen.find_child(str(entry.get("node")), true, false) as Button
		_expect(button != null and not button.is_visible_in_tree(), "%s hidden pace button remains wired" % str(entry.get("node")))
		if button == null:
			continue
		button.pressed.emit()
		await process_frame
		var pace := flow.call("pacing_snapshot") as Dictionary
		_expect(int(pace.get("multiplier", -1)) == int(entry.get("multiplier")), "%s pace request reaches the shared flow" % str(entry.get("node")))
		_expect(int(pace.get("logical_kernel_tick_hz", 0)) == 20, "%s preserves the 20 Hz logical Kernel" % str(entry.get("node")))
		_expect(not bool(pace.get("changes_rng_order", true)), "%s does not alter RNG order" % str(entry.get("node")))
	(screen.find_child("Speed1xButton", true, false) as Button).pressed.emit()
	await process_frame
	_expect(int((flow.call("pacing_snapshot") as Dictionary).get("multiplier", -1)) == 1, "production returns to the default 1x pace")
	_expect(int((flow.call("pacing_snapshot") as Dictionary).get("mode_count", 0)) == 4, "pace owner exposes exactly Pause, 1x, 2x and 4x")


func _assert_coach_step3(context: Dictionary) -> void:
	var screen := context.get("screen") as Control
	var guide := screen.find_child("GuideButton", true, false) as Button
	var coach := screen.get_node("V073PlaytestCoachMarks") as Node
	var next := coach.find_child("CoachNext", true, false) as Button
	var callout := coach.find_child("CoachCallout", true, false) as Control
	_expect(guide != null and next != null and callout != null, "existing Coach controls are production reachable")
	guide.pressed.emit()
	await process_frame
	next.pressed.emit()
	await process_frame
	next.pressed.emit()
	await process_frame
	var at_step3 := coach.call("debug_snapshot") as Dictionary
	_expect(int(at_step3.get("current_index", -1)) == 2, "two real Next presses enter Coach Step 3")
	var origin := callout.position
	for _iteration in range(30):
		callout.mouse_entered.emit()
		callout.mouse_exited.emit()
	for _iteration in range(10):
		next.mouse_entered.emit()
		next.mouse_exited.emit()
	await process_frame
	_expect(callout.position.distance_to(origin) <= 1.0, "thirty pointer entries do not move the Step 3 callout")
	_expect(next.is_visible_in_tree() and not next.disabled, "Step 3 Next stays visible and enabled")
	next.pressed.emit()
	await process_frame
	var after := coach.call("debug_snapshot") as Dictionary
	_expect(int(after.get("current_index", -1)) == 3, "one real Step 3 click advances exactly once")
	_expect(int(after.get("step3_next_click_advance_count", -1)) == 1, "Coach records one Step 3 Next click")
	_expect(int(after.get("step3_duplicate_advance_count", -1)) == 0, "Coach records no duplicate Step 3 advance")
	_expect(int(after.get("pointer_entry_recompute_count", -1)) == 0, "pointer entry never triggers placement recomputation")
	_expect(float(after.get("step3_pointer_entry_position_delta_px", -1.0)) <= 1.0, "Step 3 pointer-entry position delta is at most one pixel")
	_expect(int(after.get("step3_mouse_event_loss_count", -1)) == 0, "Coach loses no Step 3 mouse event")
	var close := coach.find_child("CoachClose", true, false) as Button
	if close != null:
		close.pressed.emit()
		await process_frame
		await process_frame
	var flow := context.get("flow") as Node
	var pacing := flow.call("pacing_snapshot") as Dictionary
	_expect(int(pacing.get("effective_multiplier", -1)) == 1, "Coach Close restores the saved 1x pace after the Step 3 check")


func _click_card(card: Control, expected_activation_count := 1) -> void:
	if card == null or not is_instance_valid(card):
		return
	var center := card.get_global_rect().get_center()
	var card_path := str(card.get_path())
	var card_rect := card.get_global_rect()
	var card_payload: Dictionary = card.call("payload") as Dictionary if card.has_method("payload") else {}
	var card_presentation: Dictionary = card.call("presentation_data") as Dictionary if card.has_method("presentation_data") else {}
	var card_debug_before: Dictionary = card.call("debug_snapshot") as Dictionary if card.has_method("debug_snapshot") else {}
	var activation_key := "hand_card_activation_count" if str(card_payload.get("authority_zone", "")) == "general_hand" else "track_card_activation_count"
	var activation_before := _screen_activation_count(activation_key)
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	root.get_viewport().push_input(motion, true)
	await process_frame
	var hovered_before := root.gui_get_hovered_control()
	var hovered_before_trace := _control_trace(hovered_before)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = center
	down.global_position = center
	root.get_viewport().push_input(down, true)
	var dispatch_route := "viewport.push_input"
	# The production handler may apply the activation on the release edge or the
	# next frame.  Read the count only after the full click sequence settles.
	var hovered_pressed := root.gui_get_hovered_control()
	var hovered_pressed_trace := _control_trace(hovered_pressed)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = center
	up.global_position = center
	root.get_viewport().push_input(up, true)
	for _frame in range(3):
		await process_frame
	var activated_after_release := _screen_activation_count(activation_key) - activation_before
	var hovered_after := root.gui_get_hovered_control()
	var hovered_after_trace := _control_trace(hovered_after)
	var card_debug_after: Dictionary = card.call("debug_snapshot") as Dictionary if is_instance_valid(card) and card.has_method("debug_snapshot") else {}
	_real_pointer_trace.append({
		"state": "track_card",
		"card_path": card_path,
		"global_rect": card_rect,
		"payload": card_payload,
		"presentation_data": card_presentation,
		"card_debug_before": card_debug_before,
		"card_debug_after": card_debug_after,
		"hovered_before": hovered_before_trace,
		"hovered_pressed": hovered_pressed_trace,
		"hovered_after": hovered_after_trace,
		"activated_count": activated_after_release,
		"dispatch_route": dispatch_route,
		"source_control_alive_after_down": is_instance_valid(card),
	})
	print("V076_CLICK_CARD|path=%s|expected=%d|activated=%d|disabled=%s|legality=%s|dispatch=%s" % [
		card_path,
		expected_activation_count,
		activated_after_release,
		str((card_presentation as Dictionary).get("disabled", false)),
		str((card_presentation as Dictionary).get("legality_state", "")),
		dispatch_route,
	])
	_expect(
		activated_after_release == expected_activation_count,
		"real viewport card pointer activates expected count"
	)


func _push_mouse_button(
	button_index: int,
	position: Vector2,
	pressed: bool,
	double_click: bool
) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	event.pressed = pressed
	event.double_click = double_click
	event.position = position
	event.global_position = position
	Input.parse_input_event(event)


func _screen_activation_count(key: String) -> int:
	if not is_instance_valid(_pointer_activation_screen):
		return 0
	var debug := _pointer_activation_screen.call("debug_snapshot") as Dictionary
	var human := debug.get("human_playability", {}) as Dictionary
	return int(human.get(key, 0))


func _push_mouse_motion(position: Vector2, relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	event.relative = relative
	Input.parse_input_event(event)


func _wait_frames(count: int) -> void:
	for _index in range(maxi(1, count)):
		await process_frame


func _receipt_count(intent_kind: String, accepted: bool) -> int:
	var count := 0
	for receipt in _receipts:
		if str(receipt.get("intent_kind", "")) == intent_kind and bool(receipt.get("accepted", false)) == accepted:
			count += 1
	return count


func _cleanup(context: Dictionary) -> void:
	var observer: Callable = context.get("public_mini_observer", Callable())
	if observer.is_valid() and process_frame.is_connected(observer):
		process_frame.disconnect(observer)
	var application := context.get("application") as Node
	if application != null and is_instance_valid(application):
		application.queue_free()
		await process_frame
		await process_frame


func _mini_frame_contains(outer: Rect2, inner: Rect2) -> bool:
	# The natural tween endpoint showed one float32 step (2^-16 px) between
	# face and frame. Only this local numeric comparison gets a 0.001px bound;
	# semantic rows, labels and all viewport/host/toolbar clipping stay exact.
	return outer.grow(0.001).encloses(inner)


func _mini_bounds_sample(outer: Rect2, inner: Rect2, label: String) -> Dictionary:
	return {"label": label, "outer": [outer.position.x, outer.position.y, outer.size.x, outer.size.y], "inner": [inner.position.x, inner.position.y, inner.size.x, inner.size.y], "contains": outer.encloses(inner), "overflow": [maxf(0.0, outer.position.x - inner.position.x), maxf(0.0, outer.position.y - inner.position.y), maxf(0.0, inner.end.x - outer.end.x), maxf(0.0, inner.end.y - outer.end.y)]}


func _mini_measure(wrapper: Control) -> Dictionary:
	if not is_instance_valid(wrapper):
		return {"present": false}
	var face := wrapper.get_node("CardFace") as Control
	var data := wrapper.call("presentation_data") as Dictionary
	var payload := wrapper.call("payload") as Dictionary
	var frame := face.get_node("CardFrame") as Control
	var rows := frame.get_node("CardMargin/CardRows") as Control
	var inner_bounds: Array[Dictionary] = [_mini_bounds_sample(Rect2(Vector2.ZERO, face.size), Rect2(frame.position, frame.size), "frame"), _mini_bounds_sample(Rect2(Vector2.ZERO, (rows.get_parent() as Control).size), Rect2(rows.position, rows.size), "rows")]
	var inside := _mini_frame_contains(Rect2(Vector2.ZERO, face.size), Rect2(frame.position, frame.size))
	inside = inside and Rect2(Vector2.ZERO, (rows.get_parent() as Control).size).encloses(Rect2(rows.position, rows.size))
	var labels := {}
	for name in ["NameLabel", "CostLabel", "TypeLabel", "StatLabel", "EffectLabel"]:
		var label := face.find_child(name, true, false) as Label
		var fits := label != null and label.is_visible_in_tree() and not label.text.is_empty() and label.size.x > 0.0 and label.size.y >= label.get_combined_minimum_size().y
		if label != null:
			fits = fits and Rect2(Vector2.ZERO, (label.get_parent() as Control).size).encloses(Rect2(label.position, label.size))
			labels[name] = {"text": label.text, "rect": str(label.get_global_rect()), "fits": fits}
		inside = inside and fits
	for row in rows.get_children():
		if row is Control and row.is_visible_in_tree():
			inner_bounds.append(_mini_bounds_sample(Rect2(Vector2.ZERO, rows.size), Rect2(row.position, row.size), str(row.name)))
			inside = inside and Rect2(Vector2.ZERO, rows.size).encloses(Rect2(row.position, row.size))
	var chips := face.find_child("KeywordChipRail", true, false) as Control
	var texts: Array[String] = []
	var chips_fit := true
	for chip in chips.get_children():
		var label := chip.find_child("CardFaceKeywordChipLabel", true, false) as Label
		texts.append(label.text)
		chips_fit = chips_fit and chip.position.y == 0.0 and Rect2(Vector2.ZERO, chips.size).encloses(Rect2(chip.position, chip.size))
		chips_fit = chips_fit and label.get_theme_font_size("font_size") >= 9 and not label.tooltip_text.is_empty() and label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x <= label.size.x
	var clipping: Array[String] = []
	var ancestors: Array[Dictionary] = []
	var ancestor := face.get_parent()
	while ancestor != null:
		if ancestor is Control and (ancestor as Control).clip_contents and not (ancestor as Control).get_global_rect().encloses(face.get_global_rect()):
			clipping.append(str(ancestor.name))
		if ancestor is Control:
			ancestors.append({"name": str(ancestor.name), "rect": str((ancestor as Control).get_global_rect()), "clip": (ancestor as Control).clip_contents})
		ancestor = ancestor.get_parent()
	var sidecar := root.find_child("PublicArrangementCardTablePopout", true, false) as Control
	var viewport_contains := root.get_visible_rect().encloses(face.get_global_rect())
	var sidecar_contains := sidecar != null and sidecar.get_global_rect().encloses(face.get_global_rect())
	var effect := face.find_child("EffectLabel", true, false) as Label
	return {"present": true, "frame": Engine.get_process_frames(), "rect": str(face.get_global_rect()), "wrapper": str(wrapper.get_global_rect()), "minimum": str(frame.get_combined_minimum_size()), "face_size": str(face.size), "frame_local": str(Rect2(frame.position, frame.size)), "rows_local": str(Rect2(rows.position, rows.size)), "rows_parent_size": str((rows.get_parent() as Control).size), "ancestors": ancestors, "viewport_contains": viewport_contains, "sidecar_contains": sidecar_contains, "data": data, "payload": payload, "labels": labels, "inside": inside, "inner_bounds": inner_bounds, "frame_roundoff_limit_px": 0.001, "numeric_tolerance_used": not bool(inner_bounds[0].get("contains")) and _mini_frame_contains(Rect2(Vector2.ZERO, face.size), Rect2(frame.position, frame.size)), "chips": texts, "chips_fit": chips_fit, "clipping": clipping, "art_clear": not (face.find_child("ArtLabel", true, false) as Control).visible and not bool(face.find_child("ArtView", true, false).get("show_semantic_overlay")), "single_line": effect.max_lines_visible == 1 and effect.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS, "tooltip_equal": face.tooltip_text == str(data.get("tooltip", "")) and wrapper.tooltip_text == face.tooltip_text, "draggable": bool((wrapper.call("debug_snapshot") as Dictionary).get("draggable", true))}


func _assert_mini_sample(sample: Dictionary, context: String, require_clip := false) -> void:
	_expect(bool(sample.get("present", false)), context + " actual face present")
	if not bool(sample.get("present", false)):
		return
	var data := sample.get("data", {}) as Dictionary
	_expect(data.get("presentation") == "dock_mini" and bool(sample.get("art_clear", false)), context + " reuses text-free dock miniature")
	_expect(sample.get("chips") == [str(data.get("target_type", "")), str(data.get("action_state", ""))] and bool(sample.get("chips_fit", false)), context + " exact target and public-state chips fit")
	_expect(bool(sample.get("inside", false)) and bool(sample.get("single_line", false)), context + " actual semantic rows fit with one-line summary")
	_expect(bool(sample.get("tooltip_equal", false)) and not str(data.get("effect", "")).is_empty(), context + " complete existing effect and tooltip retained")
	_expect(not bool(sample.get("draggable", true)) and data.get("actions") == [{"label": "查看公开详情", "disabled": false}], context + " inspect-only with no play authority")
	if require_clip:
		_expect((sample.get("clipping", ["missing"]) as Array).is_empty(), context + " fully visible interior card is not clipped")
	print("V076_PUBLIC_MINI_SAMPLE|context=%s|sample=%s" % [context, JSON.stringify(sample)])


func _mini_pointer_motion(position: Vector2) -> void:
	# get_global_rect() is viewport-local even under the production stretch
	# transform. Match the existing real-card test's local GUI input dispatch.
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	root.push_input(event, true)


func _capture_main_ai_mini(surface: Control, observed: Dictionary) -> void:
	if not observed.is_empty():
		return
	var records := surface.get("_active_transition_records") as Dictionary
	for id in records:
		var record := records[id] as Dictionary
		var ghost := record.get("ghost") as Control
		if bool(record.get("from_ai_seat", false)) and is_instance_valid(ghost) and ghost.modulate.a > 0.05 and ghost.modulate.a < 0.95:
			observed["id"] = str(id)
			observed["sample"] = _mini_measure(ghost)
			observed["alpha"] = ghost.modulate.a
			return


func _mini_scroll_with_hover_gutter(wrapper: Control, scroll: ScrollContainer, context: String) -> void:
	scroll.ensure_control_visible(wrapper)
	_mini_pointer_motion(Vector2(4.0, 4.0))
	await create_timer(0.16).timeout
	await _wait_frames(4)
	# Use the real scroll range, including the local first/last-card padding.
	# A selected interior card must not be left deliberately half-visible.
	var shift := wrapper.get_global_rect().get_center().x - scroll.get_global_rect().get_center().x
	scroll.scroll_horizontal += int(round(shift))
	await _wait_frames(4)
	var card_rect := wrapper.get_global_rect()
	var scroll_rect := scroll.get_global_rect()
	_expect(card_rect.position.x - scroll_rect.position.x >= 5.99 and scroll_rect.end.x - card_rect.end.x >= 5.99, context + " actual scroll leaves both hover gutters")


func _assert_public_mini_hover(wrapper: Control, context: String) -> void:
	var face := wrapper.get_node("CardFace") as Control
	_mini_pointer_motion(wrapper.get_global_rect().position + Vector2(24.0, wrapper.size.y * 0.55))
	var until := Time.get_ticks_msec() + 220
	var middle := {}
	var motion_clip_ok := true
	while Time.get_ticks_msec() < until:
		await process_frame
		var current := _mini_measure(wrapper)
		motion_clip_ok = motion_clip_ok and (current.get("clipping", ["missing"]) as Array).is_empty()
		if middle.is_empty() and face.scale.x > 1.0 and face.scale.x < 1.08:
			middle = current
	_assert_mini_sample(middle, context + " hover mid", true)
	_assert_mini_sample(_mini_measure(wrapper), context + " hover end", true)
	_expect(motion_clip_ok and bool((wrapper.call("debug_snapshot") as Dictionary).get("hovered", false)), context + " actual hover path has no transient clipping")


func _assert_public_mini_rail(context: Dictionary, own_id := "") -> void:
	var screen := context.get("screen") as Control
	var flow := context.get("flow") as Node
	var surface := screen.find_child("CentralPublicActionArrangement", true, false) as Control
	var rail := surface.find_child("PublicCardFaceRail", true, false) as Control
	var scroll := surface.find_child("PublicCardFaceScroll", true, false) as ScrollContainer
	await create_timer(0.36).timeout
	var wrapper: Control
	for slot in rail.get_children():
		var card := slot.get_child(slot.get_child_count() - 1) as Control
		var entry := card.call("payload") as Dictionary
		if (own_id.is_empty() and str(entry.get("card_face_mode", "back")) == "back") or (not own_id.is_empty() and str(entry.get("card_instance_id", "")) == own_id):
			wrapper = card
			break
	_expect(wrapper != null, "Main public miniature exists for " + ("AI back" if own_id.is_empty() else own_id))
	if wrapper == null:
		return
	# Bring an actual card into the existing scroll viewport, without changing
	# authority or treating an intentionally partial edge card as an error.
	var label := str(context.get("viewport_size")) + (" anonymous" if own_id.is_empty() else " own")
	await _mini_scroll_with_hover_gutter(wrapper, scroll, label)
	var payload := wrapper.call("payload") as Dictionary
	var expected_entries := surface.get("_last_entries") as Array
	_expect(expected_entries.has(payload), label + " exact existing public projection payload")
	var drawer := surface.get("_popout_panel") as Control
	var host := surface.get("_popout_host") as Control
	_expect(host.get_global_rect().encloses(drawer.get_global_rect()), label + " actual drawer fits its unchanged host")
	var toolbar := surface.get_parent().get_node_or_null("PlanetCameraControls") as Control
	_expect(toolbar != null and (not toolbar.is_visible_in_tree() or not toolbar.get_global_rect().intersects(drawer.get_global_rect())), label + " actual drawer does not cover existing map toolbar")
	var actual_ratio := drawer.get_global_rect().size.x / host.get_global_rect().size.x
	_expect(is_equal_approx(float((surface.call("arrangement_debug_snapshot") as Dictionary).get("public_arrangement_drawer_width_ratio", -1.0)), actual_ratio), label + " drawer width diagnostic reports actual geometry, not requested budget")
	var before_queue := _receipt_count("card.queue", true)
	var sample := _mini_measure(wrapper)
	_assert_mini_sample(sample, label + " rest", true)
	var data := sample.get("data", {}) as Dictionary
	_expect(data.get("action_state") == V075PublicActionArrangement.public_state_text(str(payload.get("state", "公开"))), label + " state derives only from this public entry")
	if own_id.is_empty():
		_expect(data.get("name") == "匿名牌" and not payload.has("card_instance_id") and not payload.has("card_definition_id"), label + " no AI private identity on public back")
		var ai_sample := (context.get("public_mini_observed", {}) as Dictionary).get("sample", {}) as Dictionary
		_assert_mini_sample(ai_sample, label + " opening AI ghost")
		var ai_payload := ai_sample.get("payload", {}) as Dictionary
		_expect(str(ai_payload.get("source_anchor", "")).begins_with("ai_seat_"), label + " natural AI ghost has a public anchor")
		_expect(expected_entries.has(ai_payload), label + " natural AI ghost is an exact existing public entry")
		_expect(not ai_payload.has("card_instance_id") and not ai_payload.has("card_definition_id"), label + " natural AI ghost contains no private card identity")
		_expect(str((context.get("public_mini_observed", {}) as Dictionary).get("id", "")) == str(ai_payload.get("presentation_correlation_id", "missing")), label + " natural AI ghost correlation matches its public payload")
	await _assert_public_mini_hover(wrapper, label)
	var face := wrapper.get_node("CardFace") as Control
	var activated: Array[Dictionary] = []
	var activation_observer: Callable = func(value: Dictionary) -> void:
		activated.append(value.duplicate(true))
	wrapper.activated.connect(activation_observer)
	var point := face.get_global_rect().position + Vector2(24.0, face.get_global_rect().size.y * 0.55)
	_mini_pointer_motion(point)
	await process_frame
	var exact_hit := root.gui_get_hovered_control() == face
	for pressed in [true, false]:
		var button := InputEventMouseButton.new()
		button.position = point
		button.global_position = point
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = pressed
		root.push_input(button, true)
		await process_frame
	wrapper.activated.disconnect(activation_observer)
	_real_pointer_trace.append({"state": "public_mini_inspect", "point": str(point), "exact_face_hit": exact_hit, "activation_count": activated.size(), "canvas_transform": str(root.get_canvas_transform()), "screen_transform": str(root.get_screen_transform())})
	_expect(exact_hit and activated == [payload], label + " actual pointer inspects exactly the selected public face once")
	_expect(wrapper.call("payload") == payload and _receipt_count("card.queue", true) == before_queue, label + " public inspection cannot submit or mutate its payload")
	_expect(rail.get_child_count() >= 2, label + " first and last coverage requires distinct rail entries")
	var edge_slots: Array[Node] = [rail.get_child(0), rail.get_child(rail.get_child_count() - 1)]
	for edge_index in range(edge_slots.size()):
		var slot := edge_slots[edge_index]
		var edge_face := slot.get_child(slot.get_child_count() - 1) as Control
		var edge_label := label + (" first" if edge_index == 0 else " last")
		var edge_payload := edge_face.call("payload") as Dictionary
		_expect(expected_entries.has(edge_payload), edge_label + " exact public entry at actual rail edge")
		await _mini_scroll_with_hover_gutter(edge_face, scroll, edge_label)
		_assert_mini_sample(_mini_measure(edge_face), edge_label + " rest", true)
		await _assert_public_mini_hover(edge_face, edge_label)
		_expect(edge_face.call("payload") == edge_payload and _receipt_count("card.queue", true) == before_queue, edge_label + " hover does not submit or mutate public entry")
	_mini_pointer_motion(Vector2(4.0, 4.0))
	await create_timer(0.16).timeout



func _measure_existing_acceptance_observers(context: Dictionary, observation_context: String = "functional_end") -> void:
	# Supplemental timing of existing read-only diagnostics, after all natural
	# observation and functional assertions. Never substitutes for live frames.
	var screen := context.get("screen") as Control
	var flow := context.get("flow") as Node
	var board := screen.find_child("PlanetBoard", true, false) as Node
	var map_view := board.call("get_embedded_map_view") as Node
	var timings: Array[Dictionary] = []
	for pair in [[flow, "debug_snapshot"], [map_view, "get_sceneization_debug_snapshot"], [screen, "_layout_collision_snapshot"], [screen, "_update_acceptance_state"]]:
		var target := pair[0] as Node
		var method := str(pair[1])
		var started := Time.get_ticks_usec()
		target.call(method)
		timings.append({"target": str(target.get_path()), "method": method, "duration_ms": float(Time.get_ticks_usec() - started) / 1000.0})
	print("V076_EXISTING_ACCEPTANCE_OBSERVER_COST|" + JSON.stringify({"classification": "SUPPLEMENTAL_READ_ONLY_METHOD_TIMING_NOT_FPS_PASS", "observation_context": observation_context, "coach_close_fence_active": bool(screen.get("_coach_close_fence_active")), "acceptance_refresh_suppressed": bool(screen.get("_v076_acceptance_refresh_suppressed")), "measurements": timings, "authority_mutation_count": 0}))


func _mini_focus_contents_valid(sample: Dictionary) -> bool:
	var clipping: Variant = sample.get("clipping")
	return bool(sample.get("present", false)) and bool(sample.get("inside", false)) and bool(sample.get("chips_fit", false)) and clipping is Array and clipping.is_empty() and bool(sample.get("viewport_contains", false)) and bool(sample.get("sidecar_contains", false))


func _mini_layout_completed_previous_frame(last_event_frame: int, current_frame: int) -> bool:
	# Godot 4.7 flushes the frame message queue before incrementing process_frames.
	# This is completed layout evidence, not a headless rendered-image claim.
	return last_event_frame >= 0 and last_event_frame < current_frame


func _record_mini_layout_location(state: Dictionary, signal_name: String, node_path: String, reason: String) -> void:
	var events := state["recent_events"] as Array
	events.append({"frame": Engine.get_process_frames(), "node": node_path, "signal": signal_name, "reason": reason})
	if events.size() > 24:
		events.pop_front()


func _observe_mini_layout_event(signal_name: String, state: Dictionary, node_path: String) -> void:
	var key := str({"minimum_size_changed": "minimum", "resized": "resize", "sort_children": "sort"}[signal_name])
	state[key] += 1
	state["revision"] += 1
	state["last_frame"] = Engine.get_process_frames()
	_record_mini_layout_location(state, signal_name, node_path, "layout_signal")


func _watch_mini_layout_subtree(node: Node, bindings: Dictionary, state: Dictionary) -> void:
	# node_added fires before children enter; each child is observed on its own
	# real entry event, never via get_path on a not-yet-entered child.
	if not node.is_inside_tree():
		return
	if node is Control:
		for signal_name in ["minimum_size_changed", "resized", "sort_children"]:
			if not node.has_signal(signal_name):
				continue
			var key := "%d:%s" % [node.get_instance_id(), signal_name]
			if bindings.has(key):
				continue
			var callback := Callable(self, "_observe_mini_layout_event").bind(signal_name, state, str(node.get_path()))
			node.connect(signal_name, callback)
			bindings[key] = {"node": node, "signal": signal_name, "callback": callback}
			# A newly discovered subtree must complete a real frame before use.
			state["revision"] += 1
			state["last_frame"] = Engine.get_process_frames()
			_record_mini_layout_location(state, signal_name, str(node.get_path()), "new_binding_discovered")
	for child in node.get_children():
		_watch_mini_layout_subtree(child, bindings, state)


func _assert_natural_public_mini_layout(context: Dictionary) -> void:
	_natural_public_mini_observation_completed = false
	# Observe the existing real-time Main loop. No lock click, clock advance,
	# synthetic receipt or authority call may replace the natural submission.
	var screen := context.get("screen") as Control
	var surface := screen.find_child("CentralPublicActionArrangement", true, false) as Control
	var drawer := surface.get("_popout_panel") as Control
	var host := surface.get("_popout_host") as Control
	var toolbar := surface.get_parent().get_node_or_null("PlanetCameraControls") as Control
	var phase_label := surface.get("_popout_phase") as Label
	var layout_events := {"minimum": 0, "resize": 0, "sort": 0, "revision": 0, "last_frame": -1, "recent_events": []}
	var layout_bindings: Dictionary = {}
	var node_added_observer: Callable = func(added: Node) -> void:
		if is_instance_valid(drawer) and (added == drawer or drawer.is_ancestor_of(added)):
			_watch_mini_layout_subtree(added, layout_bindings, layout_events)
	# Bind on the real entry frame, not when a later phase scan discovers a
	# rail chip that already completed layout in the preceding iteration.
	node_added.connect(node_added_observer)
	_watch_mini_layout_subtree(drawer, layout_bindings, layout_events)
	_expect(_mini_layout_completed_previous_frame(9, 10), "completed preceding-frame layout is eligible")
	_expect(not _mini_layout_completed_previous_frame(10, 10), "same-frame pending layout is not eligible")
	_expect(not _mini_layout_completed_previous_frame(11, 10), "future layout timestamp is rejected")
	_expect(not _mini_layout_completed_previous_frame(-1, 10), "unobserved layout is rejected")
	_expect(layout_bindings.size() > 3 and node_added.is_connected(node_added_observer), "layout observation covers the full drawer and newly entered descendants")
	var valid_contents := {"present": true, "inside": true, "chips_fit": true, "clipping": [], "viewport_contains": true, "sidecar_contains": true}
	_expect(_mini_focus_contents_valid(valid_contents), "complete focus content geometry is accepted")
	for invalid_field in ["present", "inside", "chips_fit", "clipping", "viewport_contains", "sidecar_contains"]:
		var invalid_contents := valid_contents.duplicate(true)
		invalid_contents[invalid_field] = ["real_clip"] if invalid_field == "clipping" else false
		_expect(not _mini_focus_contents_valid(invalid_contents), "focus content geometry rejects " + invalid_field)
	var missing_contents := valid_contents.duplicate(true)
	missing_contents.erase("clipping")
	_expect(not _mini_focus_contents_valid(missing_contents), "missing focus clipping evidence fails closed")
	var initial_entries := (surface.get("_last_entries") as Array).duplicate(true)
	var expected_count := initial_entries.size()
	var initial_correlations: Dictionary = {}
	for entry in initial_entries:
		initial_correlations[str(entry.get("presentation_correlation_id", ""))] = true
	var locked_entries: Dictionary = {}
	var start_receipts: Array[Dictionary] = []
	var event_timing: Array[Dictionary] = []
	var stage_transitions: Array[Dictionary] = []
	var receipt_stages: Dictionary = {}
	var starts: Array[String] = []
	var finishes: Array[String] = []
	var terminal_counts: Array[int] = []
	var start_observer: Callable = func(receipt: Dictionary, _evidence: Dictionary) -> void:
		_watch_mini_layout_subtree(drawer, layout_bindings, layout_events)
		starts.append(str(receipt.get("presentation_receipt_id", "")))
		start_receipts.append(receipt.duplicate(true))
		event_timing.append({"event": "start", "id": starts.back(), "frame": Engine.get_process_frames(), "ticks_ms": Time.get_ticks_msec(), "process_delta": surface.get_process_delta_time()})
	var finish_observer: Callable = func(receipt_id: String, evidence: Dictionary) -> void:
		finishes.append(receipt_id)
		terminal_counts.append(int(evidence.get("terminal_stage_count", -1)))
		event_timing.append({"event": "finish", "id": receipt_id, "frame": Engine.get_process_frames(), "ticks_ms": Time.get_ticks_msec(), "process_delta": surface.get_process_delta_time()})
	surface.resolution_presentation_started.connect(start_observer)
	surface.resolution_presentation_finished.connect(finish_observer)
	var started_ms := Time.get_ticks_msec()
	var seen_stages: Dictionary = {}
	var samples: Array[Dictionary] = []
	var violations: Array[Dictionary] = []
	var seen_signatures: Dictionary = {}
	var last_signature := ""
	var stable_frames := 0
	var sample_count := 0
	var legacy_stable_frame_samples := 0
	var rejected_first_receipt_boundaries: Array[Dictionary] = []
	var natural_complete := false
	while Time.get_ticks_msec() - started_ms < 90000:
		await process_frame
		# Pending anonymous IDs change at lock; the public correlation is the
		# existing stable bridge, never a private action-ID lookup.
		for entry in (surface.get("_last_entries") as Array):
			var correlation := str(entry.get("presentation_correlation_id", ""))
			var anonymous_id := str(entry.get("anonymous_action_id", ""))
			if initial_correlations.has(correlation) and anonymous_id.begins_with("anonymous."):
				locked_entries[anonymous_id] = (entry as Dictionary).duplicate(true)
		var stage := str(surface.get("_resolution_stage"))
		var receipt := surface.get("_resolution_current_receipt") as Dictionary
		var signature := stage + ":" + str(receipt.get("presentation_receipt_id", "")) + ":" + phase_label.text
		if signature != last_signature:
			_watch_mini_layout_subtree(drawer, layout_bindings, layout_events)
			stage_transitions.append({"stage": stage, "id": str(receipt.get("presentation_receipt_id", "")), "visible": drawer.is_visible_in_tree(), "frame": Engine.get_process_frames(), "ticks_ms": Time.get_ticks_msec(), "process_delta": surface.get_process_delta_time(), "layout_events": layout_events.duplicate(true)})
		if not starts.is_empty() and str(receipt.get("presentation_receipt_id", "")) == starts[0] and not _mini_layout_completed_previous_frame(int(layout_events["last_frame"]), Engine.get_process_frames()) and rejected_first_receipt_boundaries.size() < 16:
			rejected_first_receipt_boundaries.append({"stage": stage, "frame": Engine.get_process_frames(), "layout_events": layout_events.duplicate(true)})
		stable_frames = stable_frames + 1 if signature == last_signature else 0
		last_signature = signature
		# Retain the former three-identical-frame counter as diagnostics only.
		# Current geometry is eligible after the actual prior frame queue flush,
		# with every subtree layout event observed and same-frame events rejected.
		if stable_frames >= 2 and drawer.is_visible_in_tree():
			legacy_stable_frame_samples += 1
		if _mini_layout_completed_previous_frame(int(layout_events["last_frame"]), Engine.get_process_frames()) and drawer.is_visible_in_tree():
			var panel_rect := drawer.get_global_rect()
			var host_rect := host.get_global_rect()
			var toolbar_rect := toolbar.get_global_rect() if toolbar != null else Rect2()
			var fits := host_rect.encloses(panel_rect)
			var clear := toolbar != null and (not toolbar.is_visible_in_tree() or not toolbar_rect.intersects(panel_rect))
			sample_count += 1
			seen_stages[stage] = true
			var receipt_id := str(receipt.get("presentation_receipt_id", ""))
			if not receipt_id.is_empty():
				if not receipt_stages.has(receipt_id):
					receipt_stages[receipt_id] = {}
				receipt_stages[receipt_id][stage] = true
			var focus := surface.get("_resolution_focus_face") as Control
			var focus_settled := stage in ["RESOLVING", "EFFECT_PRESENTED"]
			var focus_required := stage in ["FOCUSED", "RESOLVING", "EFFECT_PRESENTED"]
			var focus_present := is_instance_valid(focus) and focus.is_visible_in_tree() and focus.modulate.a > 0.0 and focus.self_modulate.a > 0.0
			var focus_valid := not focus_required or (focus_present and (not focus_settled or (panel_rect.encloses(focus.get_global_rect()) and root.get_visible_rect().encloses(focus.get_global_rect()))))
			var sample_signature := signature + ":layout:" + str(layout_events["revision"])
			if not seen_signatures.has(sample_signature) or (not fits or not clear or not focus_valid) and violations.is_empty():
				var sample := {"stage": stage, "receipt_id": str(receipt.get("presentation_receipt_id", "")), "header": phase_label.text, "panel": str(panel_rect), "panel_minimum": str(drawer.get_combined_minimum_size()), "host": str(host_rect), "toolbar": str(toolbar_rect), "host_contains_panel": fits, "toolbar_clear": clear, "root_viewport": str(root.get_visible_rect()), "elapsed_ms": Time.get_ticks_msec() - started_ms}
				sample["settled_focus_valid"] = focus_valid
				sample["sampling_basis"] = "PREVIOUS_FRAME_LAYOUT_QUEUE_COMPLETE_NOT_HEADLESS_RENDER_PROOF"
				sample["layout_events"] = layout_events.duplicate(true)
				sample["observed_frame"] = Engine.get_process_frames()
				if is_instance_valid(focus):
					sample["focus_alpha"] = focus.modulate.a * focus.self_modulate.a
					sample["focus"] = _mini_measure(focus)
				var contents_valid := not focus_required or _mini_focus_contents_valid(sample.get("focus", {}))
				sample["focus_contents_valid"] = contents_valid
				samples.append(sample)
				seen_signatures[sample_signature] = true
				if not fits or not clear or not focus_valid or not contents_valid:
					violations.append(sample)
		if expected_count > 0 and finishes.size() == expected_count and stage == "IDLE" and stable_frames >= 2:
			natural_complete = true
			break
	surface.resolution_presentation_started.disconnect(start_observer)
	surface.resolution_presentation_finished.disconnect(finish_observer)
	node_added.disconnect(node_added_observer)
	for binding in layout_bindings.values():
		var observed_variant: Variant = binding["node"]
		if not is_instance_valid(observed_variant):
			continue
		var observed_node := observed_variant as Node
		if observed_node.is_connected(binding["signal"], binding["callback"]):
			observed_node.disconnect(binding["signal"], binding["callback"])
	var identities: Dictionary = {}
	for receipt_id in starts:
		identities[receipt_id] = true
	var matched_correlations: Dictionary = {}
	var complete_stage_coverage := starts.size() == expected_count
	var complete_identity_bridge := initial_correlations.size() == expected_count and not initial_correlations.has("")
	for receipt in start_receipts:
		var locked := locked_entries.get(str(receipt.get("anonymous_action_id", "")), {}) as Dictionary
		var correlation := str(locked.get("presentation_correlation_id", ""))
		complete_identity_bridge = complete_identity_bridge and initial_correlations.has(correlation) and not matched_correlations.has(correlation)
		matched_correlations[correlation] = true
		var stages := receipt_stages.get(str(receipt.get("presentation_receipt_id", "")), {}) as Dictionary
		for required_stage in ["FOCUSED", "RESOLVING", "EFFECT_PRESENTED"]:
			complete_stage_coverage = complete_stage_coverage and stages.has(required_stage)
	_expect(complete_identity_bridge and matched_correlations.size() == expected_count, "every initial public card maps through the existing lock correlation to one natural receipt")
	_expect(complete_stage_coverage, "every natural receipt has visible settled panel samples in all three presentation phases")
	_expect(expected_count > 0 and natural_complete, "natural Main batch completes without lock or authority injection")
	_expect(starts.size() == expected_count and finishes == starts, "natural resolution start and finish identities match every queued public entry")
	_expect(identities.size() == starts.size() and not identities.has(""), "natural resolution starts exactly once per nonempty public identity")
	_expect(terminal_counts.size() == expected_count and terminal_counts.all(func(value: int) -> bool: return value == 1), "natural public resolution terminates exactly once per receipt")
	_expect(sample_count > 0 and seen_stages.has("FOCUSED") and seen_stages.has("RESOLVING") and seen_stages.has("EFFECT_PRESENTED"), "natural geometry samples cover actual focus resolving and effect phases")
	_expect(violations.is_empty(), "natural header changes keep actual drawer inside host and clear of map toolbar")
	_measure_existing_acceptance_observers(context, "natural_batch_end")
	print("V076_PUBLIC_MINI_NATURAL_LAYOUT|" + JSON.stringify({"expected_count": expected_count, "starts": starts, "finishes": finishes, "terminal_counts": terminal_counts, "natural_complete": natural_complete, "sample_count": sample_count, "legacy_stable_frame_samples": legacy_stable_frame_samples, "layout_observer_bindings": layout_bindings.size(), "rejected_first_receipt_boundaries": rejected_first_receipt_boundaries, "stages": seen_stages, "samples": samples, "violations": violations, "initial_entries": initial_entries, "locked_entries": locked_entries, "start_receipts": start_receipts, "receipt_stages": receipt_stages, "event_timing": event_timing, "stage_transitions": stage_transitions, "lock_click_count": 0, "authority_injection_count": 0}))
	_natural_public_mini_observation_completed = true


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures.append(message)
	push_error(message)
