extends SceneTree

const ArrangementScene := preload(
	"res://scenes/ui/v075/V075PublicActionArrangement.tscn"
)

var _checks := 0
var _failures: Array[String] = []
var _mini_moves: Dictionary = {}
var _mini_ghosts: Dictionary = {}
var _mini_focus: Dictionary = {}
var _mini_observer: Callable


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var arrangement := ArrangementScene.instantiate()
	root.add_child(arrangement)
	await process_frame
	_watch_mini(arrangement)
	var dropped: Array[Dictionary] = []
	arrangement.card_drop_requested.connect(
		func(payload: Dictionary) -> void:
			dropped.append(payload.duplicate(true))
	)
	arrangement.apply_public_arrangement(
		[
			{
				"id": "pending.a",
				"resolution_id": -1,
				"lane": "queue",
				"kind": "queue",
				"label": "匿名行动",
				"owner_hint": "匿名",
				"state": "等待提交",
				"active": false,
			},
			{
				"id": "active.b",
				"resolution_id": 0,
				"lane": "active",
				"kind": "active",
				"label": "设施行动",
				"owner_hint": "你",
				"state": "正在结算",
				"active": true,
			},
			{
				"id": "history.c",
				"resolution_id": 1,
				"lane": "history",
				"kind": "history",
				"label": "军队行动",
				"owner_hint": "匿名",
				"state": "已结算",
				"active": false,
			},
		],
		"30秒·悬停",
		"按权威顺序排列",
		"匿名身份保持隐藏。"
	)
	await process_frame
	var debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(int(debug.get("entry_count", 0)) == 3, "arrangement renders pending/active/history entries")
	_expect(int(debug.get("queue_count", 0)) == 1, "pending queue lane remains visible")
	_expect(int(debug.get("active_count", 0)) == 1, "active lane remains visible")
	_expect(int(debug.get("history_count", 0)) == 1, "history lane remains visible")
	_expect(not bool(debug.get("has_private_text", true)), "arrangement keeps private tokens out of rendered text")
	await create_timer(1.18).timeout
	debug = arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(bool(debug.get("submission_window_active", false)), "submission window remains active past the legacy peek timeout")
	_expect(bool(debug.get("public_arrangement_expanded", false)), "public cards remain inspectable for the submission window")

	arrangement.apply_public_arrangement(
		[{
			"id": "active.b",
				"lane": "active",
				"kind": "active",
			"label": "设施行动",
			"owner_hint": "你",
			"state": "正在结算",
		}],
		"匿名轮转结算",
		"当前行动",
		"匿名身份保持隐藏。"
	)
	await process_frame
	debug = arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(int(debug.get("arrangement_animation_count", 0)) >= 1, "arrangement transition animates")

	arrangement.begin_drag_drop_mode()
	await process_frame
	var drop_rect := arrangement.drag_drop_rect() as Rect2
	_expect(drop_rect.has_area(), "real drag mode exposes a bounded drop rectangle")
	var local_drop: Vector2 = arrangement.get_global_transform().affine_inverse() * drop_rect.get_center()
	arrangement._drop_data(local_drop, {
		"drag_type": "v073_card",
		"payload": {"instance_id": "card.local.1", "definition_id": "facility.factory.life.rank_1"},
	})
	_expect(dropped.size() == 1, "valid drag payload emits one drop signal")
	arrangement._drop_data(local_drop, {
		"drag_type": "invalid",
		"payload": {"instance_id": "card.local.2"},
	})
	_expect(dropped.size() == 1, "invalid drag payload is rejected")
	arrangement.end_drag_drop_mode()

	var move_before := int((arrangement.arrangement_debug_snapshot() as Dictionary).get(
		"card_move_animation_count",
		0
	))
	arrangement.register_card_source_transition(
		"card.local.transition",
		{},
		Rect2(Vector2(20.0, 20.0), Vector2(96.0, 128.0))
	)
	arrangement.apply_public_arrangement(
		[{
			"id": "pending.transition",
			"presentation_correlation_id": "public.card.transition",
			"source_receipt": "queue.transition",
			"card_instance_id": "card.local.transition",
			"target_type": "区域",
			"card_definition_id": "facility.factory.life.rank_1",
			"viewer_owned": true,
			"card_face_mode": "face",
			"projection_role": "public_pending_card",
			"lane": "pending",
			"kind": "pending",
			"label": "工厂",
			"owner_hint": "你",
			"state": "等待提交",
		}],
		"30秒·悬停",
		"按权威顺序排列",
		"匿名身份保持隐藏。"
	)
	await process_frame
	await process_frame
	var move_after := int((arrangement.arrangement_debug_snapshot() as Dictionary).get(
		"card_move_animation_count",
		0
	))
	_expect(
		move_after == move_before + 1,
		"registered human source starts one visible move when its target row appears"
	)
	arrangement.register_card_source_transition(
		"card.local.transition",
		{},
		Rect2(Vector2(20.0, 20.0), Vector2(96.0, 128.0))
	)
	await process_frame
	_expect(
		int((arrangement.arrangement_debug_snapshot() as Dictionary).get(
			"card_move_animation_count",
			0
		)) == move_after,
		"duplicate receipt registration does not replay the same card move"
	)

	await create_timer(0.45).timeout
	var own_sample := _mini_measure(_mini_face(arrangement, "public.card.transition"))
	_assert_mini_sample(own_sample, "own rail", true)
	_expect(own_sample.get("chips") == ["区域", "等待提交"], "own fixture target and existing public state stay distinct")
	_expect((own_sample.get("payload", {}) as Dictionary).get("card_instance_id") == "card.local.transition", "own rail keeps exact original card identity")
	arrangement.set_source_anchor_rects({"ai_seat_01": Rect2(20.0, 20.0, 96.0, 128.0)})
	var ai_entry := {"id": "mini.ai.back", "presentation_correlation_id": "public.mini.ai.back", "source_receipt": "queue.mini.ai.back", "source_anchor": "ai_seat_01", "card_face_mode": "back", "projection_role": "public_pending_card", "lane": "pending", "kind": "pending", "label": "匿名牌", "owner_hint": "匿名", "state": "QUEUED", "detail": "公开顺序结算", "target_type": "公开顺序"}
	arrangement.apply_public_arrangement([ai_entry], "30秒·悬停", "公开队列", "匿名身份保持隐藏。")
	await create_timer(0.45).timeout
	var ai_sample := _mini_measure(_mini_face(arrangement, "public.mini.ai.back"))
	_assert_mini_sample(ai_sample, "anonymous rail", true)
	_expect(ai_sample.get("payload") == ai_entry and ai_sample.get("chips") == ["公开顺序", "已排队"], "AI back preserves exact public entry and state without private identity")
	_expect((ai_sample.get("data", {}) as Dictionary).get("name") == "匿名牌" and not (ai_sample.get("payload", {}) as Dictionary).has("card_definition_id"), "AI miniature does not invent hidden definition")
	for id in ["public.card.transition", "public.mini.ai.back"]:
		var move := _mini_moves.get(id, {}) as Dictionary
		_expect(not move.is_empty() and bool((move.get("start", {}) as Dictionary).get("from_ai_seat", false)) == (id == "public.mini.ai.back"), id + " exact transition branch observed")
		for stage in ["mid", "end"]:
			var sample := move.get(stage, {}) as Dictionary
			_assert_mini_sample(sample, id + stage)
			_expect(sample.get("payload") == (move.get("start", {}) as Dictionary).get("entry"), id + stage + " original transition payload unchanged")
	var pass_entry := {"id": "mini.public.pass", "card_face_mode": "none", "state": "PASS", "label": "明确 PASS", "detail": "本次跳过", "target_type": "公开顺序"}
	arrangement.apply_public_arrangement([pass_entry], "30秒·悬停", "公开状态", "匿名身份保持隐藏。")
	await create_timer(0.35).timeout
	var pass_sample := _mini_measure(_mini_face(arrangement, "mini.public.pass"))
	_assert_mini_sample(pass_sample, "explicit PASS rail", true)
	_expect(pass_sample.get("payload") == pass_entry and pass_sample.get("chips") == ["公开顺序", "跳过"], "explicit PASS stays a public status rather than a playable card")

	var resolution_receipts: Array[Dictionary] = [
		{
			"accepted": true,
			"receipt_id": "resolution.theater.test.001",
			"anonymous_action_id": "anonymous.action.test.001",
			"action_domain": "facility",
			"facility_type": "factory",
			"target_region_id": "region.000",
			"outcome_id": "facility_action_resolved",
			"public_effect_label": "工厂建成",
			"card_definition_id": "facility.factory.life.rank_1",
		},
		{
			"accepted": true,
			"receipt_id": "resolution.theater.test.002",
			"anonymous_action_id": "anonymous.action.test.002",
			"action_domain": "facility",
			"facility_type": "market",
			"target_region_id": "region.001",
			"outcome_id": "facility_action_resolved",
			"public_effect_label": "市场建成",
			"card_definition_id": "facility.market.life.rank_1",
		},
	]
	var resolving_entries: Array[Dictionary] = [
		{
			"id": "anonymous.action.test.001",
			"presentation_correlation_id": "resolution.theater.test.001",
			"source_receipt": "resolution.theater.test.001",
			"card_definition_id": "facility.factory.life.rank_1",
			"lane": "active",
			"kind": "active",
			"label": "工厂行动",
			"owner_hint": "匿名玩家",
			"state": "正在结算",
		},
		{
			"id": "anonymous.action.test.002",
			"presentation_correlation_id": "resolution.theater.test.002",
			"source_receipt": "resolution.theater.test.002",
			"card_definition_id": "facility.market.life.rank_1",
			"lane": "queue",
			"kind": "queue",
			"label": "市场行动",
			"owner_hint": "匿名玩家",
			"state": "等待结算",
		},
	]
	# First schedule the discoverability PEEK, then enter the authoritative
	# resolving projection before its timer fires.  This is the production race
	# that used to collapse the sidecar while the second receipt was starting.
	arrangement.apply_public_arrangement(
		resolving_entries,
		"公开更新",
		"两张公开牌等待结算",
		"匿名身份保持隐藏。",
		{
			"phase": "public_update",
			"batch_id": "batch.resolution.theater.test",
			"revision": 1,
		}
	)
	await process_frame
	arrangement.apply_public_arrangement(
		resolving_entries,
		"结算中",
		"按权威顺序逐张展示",
		"匿名身份保持隐藏。",
		{
			"phase": "resolving",
			"batch_id": "batch.resolution.theater.test",
			"revision": 2,
		}
	)
	await process_frame
	await process_frame
	var pre_resolution_debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(
		bool(pre_resolution_debug.get("resolution_window_active", false))
		and bool(pre_resolution_debug.get("public_arrangement_expanded", false))
		and (pre_resolution_debug.get(
			"resolution_sidecar_panel_rect",
			Rect2()
		) as Rect2).has_area(),
		"resolving projection opens one visible sidecar with a real rectangle"
	)
	var pre_resolution_toggle := arrangement.find_child(
		"PopoutToggle",
		true,
		false
	) as Button
	_expect(pre_resolution_toggle != null, "resolution sidecar exposes its collapse intent")
	if pre_resolution_toggle != null:
		pre_resolution_toggle.pressed.emit()
		await process_frame
	var blocked_collapse_debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(
		bool(blocked_collapse_debug.get("resolution_window_active", false))
		and bool(blocked_collapse_debug.get("public_arrangement_expanded", false))
		and (blocked_collapse_debug.get(
			"resolution_sidecar_panel_rect",
			Rect2()
		) as Rect2).has_area()
		and not bool(blocked_collapse_debug.get(
			"public_arrangement_user_toggled",
			true
		)),
		"collapse intent remains fail-visible and leaves no terminal-close override"
	)
	for resolution_receipt in resolution_receipts:
		var resolution_result := arrangement.consume_public_resolution_receipt(
			resolution_receipt
		) as Dictionary
		_expect(
			bool(resolution_result.get("accepted", false))
			and not bool(resolution_result.get("replayed", false)),
			"each accepted public resolution receipt enters the existing theater once"
		)
	var focus_deadline := Time.get_ticks_msec() + 1_000
	var focus_debug := {}
	while Time.get_ticks_msec() < focus_deadline:
		await process_frame
		focus_debug = arrangement.arrangement_debug_snapshot() as Dictionary
		if (focus_debug.get("resolution_focus_global_rect", Rect2()) as Rect2).has_area():
			break
	_expect(
		bool(focus_debug.get("public_arrangement_expanded", false)),
		"resolution receipt forcibly auto-opens the bounded sidecar"
	)
	_expect(
		bool(focus_debug.get("resolution_focus_within_sidecar", false)),
		"focused resolution card rect stays inside the sidecar"
	)
	_expect(
		not bool(focus_debug.get("resolution_focus_over_planet_center", true)),
		"focused resolution card does not move over the planet center"
	)
	_expect(
		float(focus_debug.get("resolution_sidecar_center_occlusion_area_px", -1.0)) == 0.0,
		"sidecar reports zero measured planet-center overlap"
	)
	await create_timer(1.18).timeout
	var post_peek_debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(
		bool(post_peek_debug.get("resolution_window_active", false))
		and bool(post_peek_debug.get("public_arrangement_expanded", false))
		and (post_peek_debug.get(
			"resolution_sidecar_panel_rect",
			Rect2()
		) as Rect2).has_area()
		and int(post_peek_debug.get("resolution_prestart_failure_count", -1)) == 0,
		"two-receipt resolution remains visible beyond the stale PEEK timeout"
	)
	var stage_deadline := Time.get_ticks_msec() + 6_000
	var terminal_history: Array = []
	while Time.get_ticks_msec() < stage_deadline:
		await process_frame
		var resolution_debug := arrangement.arrangement_debug_snapshot() as Dictionary
		terminal_history = resolution_debug.get("resolution_stage_history", []) as Array
		if terminal_history.size() >= 10 and not bool(
			resolution_debug.get("resolution_window_active", true)
		):
			break
	var expected_stages := [
		"QUEUED", "FOCUSED", "RESOLVING", "EFFECT_PRESENTED", "RESOLVED",
		"QUEUED", "FOCUSED", "RESOLVING", "EFFECT_PRESENTED", "RESOLVED",
	]
	_expect(
		terminal_history == expected_stages,
		"two public cards record complete ordered resolution theater stages"
	)
	var post_resolution_debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(
		int(post_resolution_debug.get("resolution_focus_animation_count", 0)) == 2
		and int(post_resolution_debug.get("resolution_effect_presented_count", 0)) == 2
		and int(post_resolution_debug.get("resolution_terminal_count", 0)) == 2
		and int(post_resolution_debug.get("resolution_prestart_failure_count", -1)) == 0,
		"two public cards each have one focus, effect presentation, and terminal stage"
	)
	_expect(
		not bool(post_resolution_debug.get("resolution_window_active", true))
		and not bool(post_resolution_debug.get("public_arrangement_expanded", true)),
		"resolution theater auto-closes after the final card presentation"
	)
	for resolution_receipt in resolution_receipts:
		var duplicate_result := arrangement.consume_public_resolution_receipt(
			resolution_receipt
		) as Dictionary
		_expect(
			bool(duplicate_result.get("accepted", false))
			and bool(duplicate_result.get("replayed", false))
			and str(duplicate_result.get("reason_code", ""))
				== "resolution_receipt_duplicate_suppressed",
			"each resolution receipt is suppressed exact-once after presentation"
		)
	var collision_receipt := resolution_receipts[0].duplicate(true)
	collision_receipt["target_region_id"] = "region.002"
	var collision_result := arrangement.consume_public_resolution_receipt(
		collision_receipt
	) as Dictionary
	_expect(
		not bool(collision_result.get("accepted", false))
		and str(collision_result.get("reason_code", "")) == "resolution_receipt_identity_collision",
		"same resolution identity with a different fingerprint fails closed"
	)
	var collision_debug := arrangement.arrangement_debug_snapshot() as Dictionary
	_expect(int(collision_debug.get("resolution_duplicate_suppression_count", 0)) == 2, "duplicate suppression ledger records both receipts once")
	_expect(int(collision_debug.get("resolution_collision_count", 0)) == 1, "collision ledger increments once")

	for receipt in resolution_receipts:
		var id := str(receipt.get("receipt_id", ""))
		var focus := _mini_focus.get(id, {}) as Dictionary
		_expect(not focus.is_empty(), id + " exact focus start observed")
		for stage in ["mid", "end"]:
			var sample := focus.get(stage, {}) as Dictionary
			_assert_mini_sample(sample, id + stage)
			var expected: Dictionary = resolving_entries[resolution_receipts.find(receipt)]
			_expect(sample.get("payload") == expected, id + stage + " exact original focus payload preserved")
			_expect(sample.get("chips") == ["公开顺序", str(expected.get("state"))], id + stage + " independently expected public target and state")
			_expect(bool(sample.get("sidecar_contains", false)) and bool(sample.get("viewport_contains", false)), id + stage + " actual focus inside sidecar and viewport")
	if process_frame.is_connected(_mini_observer):
		process_frame.disconnect(_mini_observer)
	_assert_mini_frame_roundoff()
	await _assert_deferred_resolution_reset(arrangement)
	await _assert_resolution_header_projection_continuity(arrangement)
	arrangement.queue_free()
	_finish()


func _assert_mini_frame_roundoff() -> void:
	var outer := Rect2(0.0, 0.0, 100.0, 100.0)
	for direction in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
		_expect(_mini_frame_contains(outer, Rect2(direction * 0.00001, outer.size)), "local frame admits only subpixel float32 roundoff " + str(direction))
		_expect(not _mini_frame_contains(outer, Rect2(direction * 0.01, outer.size)), "local frame rejects 0.01px overflow " + str(direction))
		_expect(not _mini_frame_contains(outer, Rect2(direction, outer.size)), "local frame rejects visible one-pixel overflow " + str(direction))


func _assert_resolution_header_projection_continuity(arrangement: Control) -> void:
	# Presentation-only contract fixture, separate from the natural Main proof.
	arrangement.call("reset_for_new_game", "header_projection_continuity")
	var receipt := {"accepted": true, "receipt_id": "mini.header.continuity", "outcome_id": "facility_action_resolved", "reason_code": "facility_action_resolved", "anonymous_action_id": "mini.header.action"}
	var accepted := arrangement.call("consume_public_resolution_receipt", receipt) as Dictionary
	_expect(accepted.get("accepted") == true, "header continuity receipt is accepted")
	var deadline := Time.get_ticks_msec() + 2000
	while Time.get_ticks_msec() < deadline and str(arrangement.get("_resolution_stage")) != "FOCUSED":
		await process_frame
	_expect(str(arrangement.get("_resolution_stage")) == "FOCUSED", "header continuity observes an actual active focus")
	var header := arrangement.get("_popout_phase") as Label
	var detail := arrangement.get("_popout_detail") as Label
	var expected_header := header.text
	var expected_detail := detail.text
	var current_receipt := (arrangement.get("_resolution_current_receipt") as Dictionary).duplicate(true)
	var current_queue := (arrangement.get("_resolution_receipt_queue") as Array).duplicate(true)
	for phase in ["resolving", "submission"]:
		var public_label := "结算中" if phase == "resolving" else "30秒·悬停"
		arrangement.call("apply_public_arrangement", [], public_label, "公开队列", "匿名身份保持隐藏。", {"phase": phase, "batch_id": "mini.header.next", "revision": 2 if phase == "submission" else 1})
		_expect(header.text == expected_header, phase + " projection preserves active receipt header")
		_expect(detail.text == expected_detail, phase + " projection preserves active receipt detail")
		_expect(arrangement.get("_resolution_current_receipt") == current_receipt, phase + " projection does not replace active receipt")
		_expect(arrangement.get("_resolution_receipt_queue") == current_queue and str(arrangement.get("_resolution_stage")) == "FOCUSED", phase + " projection does not alter presentation queue or stage")
	deadline = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline and str(arrangement.get("_resolution_stage")) != "IDLE":
		await process_frame
	_expect(str(arrangement.get("_resolution_stage")) == "IDLE", "header continuity presentation naturally finishes")
	_expect(header.text == "30秒·悬停" and str(arrangement.get("_last_public_phase")) == header.text, "idle header restores latest public projection phase")


func _assert_deferred_resolution_reset(arrangement: Control) -> void:
	arrangement.call("reset_for_new_game", "prestart_test")
	var starts: Array[String] = []
	var finishes: Array[String] = []
	var terminals: Array[int] = []
	var start_observer: Callable = func(receipt: Dictionary, _evidence: Dictionary) -> void:
		starts.append(str(receipt.get("presentation_receipt_id", "")))
	var finish_observer: Callable = func(receipt_id: String, evidence: Dictionary) -> void:
		finishes.append(receipt_id)
		terminals.append(int(evidence.get("terminal_stage_count", -1)))
	arrangement.resolution_presentation_started.connect(start_observer)
	arrangement.resolution_presentation_finished.connect(finish_observer)
	var cancelled := {"accepted": true, "receipt_id": "mini.prestart.cancelled", "outcome_id": "facility_action_resolved", "reason_code": "facility_action_resolved", "anonymous_action_id": "mini.cancelled"}
	arrangement.call("consume_public_resolution_receipt", cancelled)
	await process_frame
	arrangement.call("reset_for_new_game", "during_prestart")
	for _frame in range(4):
		await process_frame
	_expect(starts.is_empty() and finishes.is_empty(), "reset during deferred prestart emits neither a stale start nor a finish without start")
	_expect((arrangement.get("_resolution_current_receipt") as Dictionary).is_empty() and (arrangement.get("_resolution_receipt_queue") as Array).is_empty(), "reset discards old pending presentation without revival")
	var expected: Array[String] = ["mini.after_reset.one", "mini.after_reset.two"]
	for receipt_id in expected:
		var receipt := cancelled.duplicate(true)
		receipt["receipt_id"] = receipt_id
		receipt["anonymous_action_id"] = receipt_id
		var accepted := arrangement.call("consume_public_resolution_receipt", receipt) as Dictionary
		_expect(accepted.get("accepted") == true, "fresh post-reset public receipt accepted " + receipt_id)
	var deadline := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < deadline and finishes.size() < expected.size():
		await process_frame
	_expect(starts == expected and finishes == expected, "concurrent deferred starts retain ordered exact-once fresh receipt delivery")
	_expect(terminals == [1, 1], "fresh post-reset receipts each terminate once")
	arrangement.resolution_presentation_started.disconnect(start_observer)
	arrangement.resolution_presentation_finished.disconnect(finish_observer)


func _mini_face(arrangement: Control, identity: String) -> Control:
	var rail := arrangement.find_child("PublicCardFaceRail", true, false) as Control
	for wrapper in rail.get_children():
		if str(wrapper.get_meta("presentation_id", "")) == identity:
			return wrapper.get_child(wrapper.get_child_count() - 1) as Control
	return null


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


func _watch_mini(arrangement: Control) -> void:
	arrangement.card_transition_started.connect(func(id: String, evidence: Dictionary) -> void:
		_mini_moves[id] = {"start": evidence.duplicate(true), "mid": {}, "end": {}}
	)
	arrangement.card_transition_finished.connect(func(id: String, evidence: Dictionary) -> void:
		if _mini_moves.has(id):
			_mini_moves[id]["end_evidence"] = evidence.duplicate(true)
			var ghost := (_mini_ghosts.get(id) as WeakRef).get_ref() as Control if _mini_ghosts.has(id) else null
			_mini_moves[id]["end"] = _mini_measure(ghost)
	)
	arrangement.resolution_presentation_started.connect(func(receipt: Dictionary, evidence: Dictionary) -> void:
		var id := str(receipt.get("presentation_receipt_id", ""))
		_mini_focus[id] = {"start": evidence.duplicate(true), "mid": {}, "end": {}}
	)
	arrangement.resolution_focus_ready.connect(func(receipt: Dictionary, _rect: Rect2) -> void:
		var id := str(receipt.get("presentation_receipt_id", ""))
		if _mini_focus.has(id):
			_mini_focus[id]["end"] = _mini_measure(arrangement.get("_resolution_focus_face") as Control)
	)
	_mini_observer = _observe_mini.bind(arrangement)
	process_frame.connect(_mini_observer)


func _observe_mini(arrangement: Control) -> void:
	# Observe actual natural tween frames, never seek/pause/advance a tween.
	for id in arrangement.get("_active_transition_records"):
		if not _mini_moves.has(id):
			continue
		var record := (arrangement.get("_active_transition_records") as Dictionary)[id] as Dictionary
		var ghost := record.get("ghost") as Control
		_mini_ghosts[id] = weakref(ghost)
		if (_mini_moves[id]["mid"] as Dictionary).is_empty() and ghost.modulate.a > 0.05 and ghost.modulate.a < 0.95:
			_mini_moves[id]["mid"] = _mini_measure(ghost)
			_mini_moves[id]["mid_alpha"] = ghost.modulate.a
	var focus := arrangement.get("_resolution_focus_face") as Control
	if is_instance_valid(focus) and focus.scale.x > 0.82 and focus.scale.x < 1.0:
		var id := str((arrangement.get("_resolution_current_receipt") as Dictionary).get("presentation_receipt_id", ""))
		if _mini_focus.has(id) and (_mini_focus[id]["mid"] as Dictionary).is_empty():
			_mini_focus[id]["mid"] = _mini_measure(focus)
			_mini_focus[id]["mid_scale"] = focus.scale.x


func _expect(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)


func _finish() -> void:
	if _failures.is_empty():
		print("V076_PUBLIC_ACTION_ARRANGEMENT_TEST|status=PASS|checks=%d" % _checks)
	else:
		print("V076_PUBLIC_ACTION_ARRANGEMENT_TEST|status=FAIL|checks=%d|failures=%s" % [_checks, JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)
