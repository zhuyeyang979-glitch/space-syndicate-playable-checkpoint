extends SceneTree
const MAIN_SCENE := preload("res://scenes/main.tscn")
const LayoutAudit := preload("res://scripts/ui/v074/v074_ui_layout_collision_audit_v1.gd")
const SIZES := [Vector2i(1366, 768), Vector2i(1600, 960), Vector2i(1920, 1080)]
var _checks := 0
var _failures: Array[String] = []
var _rows: Array[Dictionary] = []
var _mini_rows: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_assert_strict_boundary_auditor()
	for dimensions in SIZES:
		await _run_size(dimensions)
	await _assert_card_density_roundtrip()
	print("V076_MINI_CARD_GEOMETRY|rows=%s" % JSON.stringify(_mini_rows))
	print("V076_COMMODITY_LOADED_VIEWPORT_TEST|status=%s|passed=%d|total=%d|human_green=false|rows=%s|failures=%s" % ["PASS" if _failures.is_empty() else "FAIL", _checks - _failures.size(), _checks, JSON.stringify(_rows), JSON.stringify(_failures)])
	quit(0 if _failures.is_empty() else 1)

func _run_size(dimensions: Vector2i) -> void:
	root.size = dimensions
	root.content_scale_size = dimensions
	var main := MAIN_SCENE.instantiate()
	root.add_child(main)
	await _frames(8)
	var screen := main.get_node("V075GameScreen") as Control
	var flow := main.get_node("V075RuntimeComposition")
	var lobby := screen.find_child("MainMenuPlanetLobbyPanel", true, false)
	await _click(lobby.call("get_action_button", "new_run") as Control)
	await _click(screen.find_child("StartConfiguredButton", true, false) as Control)
	var initial_boundary := _assert_table(screen, dimensions, "start_initial", false)
	await _frames(20)
	_expect(bool((flow.call("local_snapshot") as Dictionary).get("match_started", false)), str(dimensions) + " pointer new-game starts")
	await _click(screen.find_child("CoachSkipAll", true, false) as Control)
	await _frames(20)
	var rail := screen.find_child("TrackRail", true, false)
	var before := _facts(flow)
	_expect(int(before.get("hand_count", -1)) == 5 and int(before.get("commodity_inventory_count", -1)) == 0, str(dimensions) + " starts with five ordinary and zero commodity cards")
	_assert_table(screen, dimensions, "empty")
	_assert_action_details(screen, "idle", false)
	var target: Control
	for child in rail.get_children():
		var payload: Variant = child.get("_payload")
		if payload is Dictionary and str(payload.get("card_kind", "")) == "commodity_card" and bool(payload.get("claimable", false)):
			target = child as Control
			break
	_expect(target != null, str(dimensions) + " authority exposes claimable commodity")
	if target != null:
		await _click(target)
		await _frames(20)
		var after := _facts(flow)
		_expect(int(after.get("commodity_inventory_count", -1)) == int(before.get("commodity_inventory_count", 0)) + 1, str(dimensions) + " one pointer claims exactly one commodity")
		_expect(int(after.get("hand_count", -1)) == int(before.get("hand_count", -2)), str(dimensions) + " commodity keeps ordinary hand count")
		_assert_inventory_projection(screen, flow)
		_assert_table(screen, dimensions, "loaded")
		_assert_miniatures(screen, flow, "loaded")
		await _assert_hover_cards(screen, flow, "loaded")
		await _click(screen.find_child("CommodityHandTabButton", true, false) as Control)
		await _frames(12)
		_expect((screen.find_child("CommodityHandTabButton", true, false) as Button).button_pressed, "commodity tab actually selected")
		_assert_inventory_projection(screen, flow)
		_assert_table(screen, dimensions, "commodity_tab")
		_assert_miniatures(screen, flow, "commodity_tab")
		await _assert_hover_cards(screen, flow, "commodity_tab")
		await _click(screen.find_child("GeneralHandTabButton", true, false) as Control)
		await _frames(12)
		_expect((screen.find_child("GeneralHandTabButton", true, false) as Button).button_pressed, "ordinary tab actually selected")
		_assert_inventory_projection(screen, flow)
		_assert_table(screen, dimensions, "returned_hand")
		_expect(int(_facts(flow).get("commodity_inventory_count", -1)) == int(after.get("commodity_inventory_count", -2)), str(dimensions) + " tabs never repeat acquisition")
	# Exercise an authority-listed ordinary card through the same real pointer
	# route; selecting it must not submit it or hide a boundary failure.
	var playable_id := ""
	for option in (flow.call("local_snapshot") as Dictionary).get("legal_actions", []) as Array:
		if option is Dictionary:
			playable_id = str(option.get("card_instance_id", ""))
			if not playable_id.is_empty():
				break
	var playable: Control
	for child in screen.find_child("HandRail", true, false).get_children():
		if child is Control and child.is_visible_in_tree() and child.has_method("payload"):
			if str((child.call("payload") as Dictionary).get("instance_id", "")) == playable_id:
				playable = child as Control
				break
	_expect(not playable_id.is_empty() and playable != null, str(dimensions) + " authority-listed ordinary card can be selected")
	var human_before := (screen.call("debug_snapshot") as Dictionary).get("human_playability", {}) as Dictionary
	var hand_before_selection := int(_facts(flow).get("hand_count", -1))
	if playable != null:
		await _click(playable)
	var human_after := (screen.call("debug_snapshot") as Dictionary).get("human_playability", {}) as Dictionary
	_expect(str(human_after.get("current_action_mode", "")) == "card_play" and int(human_after.get("hand_card_activation_count", -1)) == int(human_before.get("hand_card_activation_count", -2)) + 1, str(dimensions) + " one real pointer selects one ordinary card")
	_expect(int(_facts(flow).get("hand_count", -1)) == hand_before_selection, str(dimensions) + " selection alone never submits the card")
	await _move_away_and_assert_rest(screen, "selected_only")
	_assert_selected_instance(screen, playable_id, true)
	_assert_miniatures(screen, flow, "selected_hand")
	var selected_boundary := _assert_table(screen, dimensions, "selected_hand", false)
	_assert_action_details(screen, "selected_unbound", true)
	var attached_initial := 0
	var attached_selected := 0
	for row in _rows:
		if row.get("viewport", "") != str(dimensions):
			continue
		if row.get("phase", "") == "empty":
			row["additional_boundary_samples"] = [initial_boundary]
			attached_initial += 1
			_expect(int(initial_boundary.get("sample_frame", 0)) < int(row.get("sample_frame", 0)), str(dimensions) + " initial geometry was captured before settling")
		elif row.get("phase", "") == "returned_hand":
			row["additional_boundary_samples"] = [selected_boundary]
			attached_selected += 1
			_expect(int(selected_boundary.get("sample_frame", 0)) > int(row.get("sample_frame", 0)), str(dimensions) + " selected geometry is a later independent sample")
	_expect(attached_initial == 1 and attached_selected == 1, str(dimensions) + " records exactly one initial and one selected boundary sample")
	await _bind_visible_action_target(screen, flow)
	await _click(screen.find_child("CurrentActionCancelButton", true, false) as Control)
	await _move_away_and_assert_rest(screen, "cancelled_selection")
	_assert_selected_instance(screen, playable_id, false)
	_assert_action_details(screen, "cancelled", false)
	main.queue_free()
	await _frames(4)

func _assert_action_details(screen: Control, phase: String, selected: bool) -> void:
	var details := screen.find_child("CurrentActionDetails", true, false) as Label
	var panel := screen.find_child("CurrentActionPanel", true, false) as Control
	_expect(details != null and details.is_visible_in_tree(), phase + " action details visible in production")
	if details == null:
		return
	var font_height := details.get_theme_font("font").get_height(details.get_theme_font_size("font_size"))
	_expect(details.get_theme_font_size("font_size") >= 10 and details.size.y >= font_height * 2.0 + maxf(0.0, details.get_theme_constant("line_spacing")), phase + " action details reserve two readable lines, not one pixel")
	_expect(details.get_line_count() > 0 and details.get_visible_line_count() >= details.get_line_count(), phase + " actual action details are fully visible")
	_expect(details.visible_characters == -1 and is_equal_approx(details.visible_ratio, 1.0), phase + " action text is not partially revealed")
	for line in details.text.split("\n"):
		_expect(details.get_theme_font("font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, details.get_theme_font_size("font_size")).x <= details.size.x, phase + " short decision line needs no horizontal ellipsis")
	_expect(details.tooltip_text == details.text and not details.text.is_empty(), phase + " complete current details available on hover")
	_expect(panel.get_global_rect().encloses(details.get_global_rect()), phase + " details stay inside fixed action panel")
	_assert_clip_ancestors(details, phase + " action details")
	var previous_end := -1.0
	for child in details.get_parent().get_children():
		if child is Control and child.is_visible_in_tree():
			_expect(child.position.y >= previous_end and Rect2(Vector2.ZERO, (child.get_parent() as Control).size).encloses(Rect2(child.position, child.size)), phase + " action rows do not overlap or escape " + str(child.name))
			previous_end = child.position.y + child.size.y
	if selected:
		_expect(details.text.contains("成本：") and details.text.contains("任务：") and details.text.contains("目标："), phase + " existing cost task and target retained")
	print("V076_CURRENT_ACTION_GEOMETRY|sample=%s" % JSON.stringify({"viewport": str(root.size), "phase": phase, "text": details.text, "tooltip": details.tooltip_text, "rect": str(details.get_global_rect()), "font_height": font_height, "line_spacing": details.get_theme_constant("line_spacing"), "action_queue_path": str(panel.get_parent().get_parent().get_path()), "action_queue_minimum": str((panel.get_parent().get_parent() as Control).get_combined_minimum_size()), "action_queue_size": str((panel.get_parent().get_parent() as Control).size), "line_count": details.get_line_count(), "visible_lines": details.get_visible_line_count(), "minimum": str(details.get_combined_minimum_size()), "panel_rect": str(panel.get_global_rect())}))

func _bind_visible_action_target(screen: Control, flow: Node) -> void:
	var before := flow.call("local_snapshot") as Dictionary
	var confirm := screen.find_child("CurrentActionConfirmButton", true, false) as Button
	var selected_id := str(screen.get("_selected_card_id"))
	_expect((screen.get("_pending_confirm_binding") as Dictionary).is_empty() and confirm.disabled, "unbound selected card cannot already confirm")
	var target_rail := screen.find_child("TargetRail", true, false)
	var open_button: Button
	for child in target_rail.get_children():
		if child is Button and child.is_visible_in_tree() and not child.disabled:
			open_button = child
			break
	_expect(open_button != null, "existing target-list opener is available")
	if open_button != null:
		await _click(open_button)
	await _frames(5)
	var virtual_rail := screen.find_child("V074VirtualizedTargetRail", true, false)
	var row: Button
	var clip := virtual_rail.find_child("TargetScroll", true, false) as Control
	for child in virtual_rail.find_children("VirtualTargetRow*", "Button", true, false):
		if child.is_visible_in_tree() and not child.disabled and int(child.get_meta("entry_index", -1)) >= 0 and root.get_visible_rect().encloses(child.get_global_rect()) and clip.get_global_rect().encloses(child.get_global_rect()):
			row = child
			break
	_expect(row != null, "authority-projected visible target row is reachable")
	var expected_binding: Dictionary = {}
	var rail_before := virtual_rail.call("debug_snapshot") as Dictionary
	if row != null:
		var entries := virtual_rail.get("_filtered_entries") as Array
		var entry := entries[int(row.get_meta("entry_index"))] as Dictionary
		expected_binding = (entry.get("binding", {}) as Dictionary).duplicate(true)
		_expect(str(entry.get("entry_kind", "")) == "target_binding" and str(expected_binding.get("card_instance_id", "")) == selected_id and str(expected_binding.get("source_surface", "")) == "target_rail", "exact visible row belongs to selected card and inherited target rail")
		var matching_legal := 0
		for option in before.get("legal_actions", []) as Array:
			var match_fields := true
			for field in ["card_instance_id", "card_definition_id", "target_region_id", "target_slot_id", "facility_type", "industry_id", "facility_action_mode"]:
				match_fields = match_fields and str(option.get(field, "")) == str(expected_binding.get(field, ""))
			if match_fields:
				matching_legal += 1
		_expect(matching_legal == 1, "visible target maps to exactly one current legal action")
		await _click(row)
	await _frames(8)
	var rail_after := virtual_rail.call("debug_snapshot") as Dictionary
	_expect(not expected_binding.is_empty() and (screen.get("_pending_confirm_binding") as Dictionary) == expected_binding, "pointer binds exact observed card region slot and fingerprint")
	_expect(int(rail_after.get("activation_count", -1)) == int(rail_before.get("activation_count", -2)) + 1 and str(rail_after.get("last_binding_fingerprint", "")) == str(expected_binding.get("binding_fingerprint", "missing")), "one pointer activates the observed binding exactly once")
	print("V076_CURRENT_ACTION_BINDING|sample=%s" % JSON.stringify({"viewport": str(root.size), "match_id": before.get("match_id", ""), "window_id": before.get("submission_window_id", ""), "expected_binding": expected_binding, "actual_binding": screen.get("_pending_confirm_binding"), "rail_before": rail_before, "rail_after": rail_after}))
	var details := screen.find_child("CurrentActionDetails", true, false) as Label
	_expect(confirm.is_visible_in_tree() and not confirm.disabled and not details.text.contains("请选择"), "real target pointer binds explicit target and enables fixed confirmation")
	var after := flow.call("local_snapshot") as Dictionary
	_expect(str(before.get("phase", "")) == "submission" and str(after.get("phase", "")) == "submission" and before.get("match_id", "") == after.get("match_id", "missing") and before.get("batch_id", "") == after.get("batch_id", "missing") and before.get("submission_window_id", "") == after.get("submission_window_id", "missing"), "target evidence remains in the same live submission window")
	_expect(before.get("queued_actions", []) == after.get("queued_actions", []) and _inventory_ids((before.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary, "hand") == _inventory_ids(_facts(flow), "hand"), "target selection does not submit or consume the card")
	_assert_action_details(screen, "bound_target", true)

func _assert_strict_boundary_auditor() -> void:
	var viewport := Rect2(0.0, 0.0, 1600.0, 960.0)
	var auditor := LayoutAudit.new()
	var inside := auditor.audit_controls([{ "node_path": "hand_dock", "visible": true, "global_rect": Rect2(12.0, 718.0, 1576.0, 242.0) }], viewport)
	var overflow := auditor.audit_controls([{ "node_path": "hand_dock", "visible": true, "global_rect": Rect2(12.0, 720.0, 1576.0, 242.0) }], viewport)
	_expect(int(inside.get("offscreen_count", -1)) == 0, "existing auditor accepts a dock exactly at the viewport bottom")
	_expect(int(overflow.get("offscreen_count", -1)) == 1 and overflow.get("offscreen", []) == ["hand_dock"], "existing auditor rejects the observed two-pixel bottom overflow")

func _assert_inventory_projection(screen: Control, flow: Node) -> void:
	var inventory := _facts(flow).get("commodity_inventory", []) as Array
	var observed: Array[String] = []
	for rail_name in ["HandRail", "CommodityHandPreviewRail"]:
		var rail := screen.find_child(rail_name, true, false)
		for child in rail.get_children():
			if child is Control and child.is_visible_in_tree() and child.has_method("payload"):
				var payload := child.call("payload") as Dictionary
				if str(payload.get("authority_zone", "")) == "commodity_hand":
					observed.append(str(payload.get("instance_id", "")))
	_expect(inventory.size() == 1 and observed.size() == 1 and not observed[0].is_empty() and observed[0] == str((inventory[0] as Dictionary).get("instance_id", "")), "exactly one visible commodity control matches the existing authority instance")

func _facts(flow: Node) -> Dictionary:
	return ((flow.call("local_snapshot") as Dictionary).get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary

func _assert_table(screen: Control, dimensions: Vector2i, phase: String, record_legacy: bool = true) -> Dictionary:
	var viewport := Rect2(Vector2.ZERO, Vector2(dimensions))
	var root_scroll := screen.get_node("RootMargin") as ScrollContainer
	_expect(root_scroll.scroll_vertical == 0 and root_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, str(dimensions) + phase + " no root scroll")
	var measured := {}
	var audit_controls: Array = []
	for name in ["RootMargin", "Shell", "Header", "DockPanel", "CommandRow", "CommercialMenuButton", "FinishMaintenanceButton", "LockButton", "CurrentActionConfirmButton"]:
		var control := screen.find_child(name, true, false) as Control
		_expect(control != null and control.is_visible_in_tree(), str(dimensions) + phase + " visible " + name)
		if control != null:
			var rect := control.get_global_rect()
			measured[name] = {"x": rect.position.x, "y": rect.position.y, "width": rect.size.x, "height": rect.size.y}
			audit_controls.append({"node_path": name, "global_rect": rect, "visible": control.is_visible_in_tree()})
			_expect(viewport.encloses(rect), str(dimensions) + phase + " fully inside " + name)
	var boundary_audit := LayoutAudit.new().audit_controls(audit_controls, viewport)
	_expect(audit_controls.size() == 9 and int(boundary_audit.get("offscreen_count", -1)) == 0, str(dimensions) + phase + " unchanged strict auditor sees all nine controls inside")
	var planet := screen.find_child("PlanetStageViewport", true, false) as Control
	_expect(planet != null and planet.size.y >= 188.0, str(dimensions) + phase + " real planet retains minimum")
	var minimums := {}
	for target_name in ["RootMargin", "Shell", "Header", "TrackPanel", "TableArea", "PlanetBoard", "PlanetRows", "PlanetStageViewport", "TargetPanel", "DockPanel", "DockRows", "DockBody", "HandScroll", "HandRail", "CommodityHandPreviewPanel", "PreviewRows", "CommodityHandPreviewRail", "CommandRow", "DockHeader", "DockTitle", "AssetRail", "QueuePanel"]:
		var target := screen.find_child(target_name, true, false) as Control
		if target != null:
			minimums[target_name] = {"minimum": str(target.get_combined_minimum_size()), "custom": str(target.custom_minimum_size), "size": str(target.size)}
	var sample := {"viewport": str(dimensions), "phase": phase, "sample_frame": Engine.get_process_frames(), "geometry": measured, "minimums": minimums, "strict_offscreen_count": boundary_audit.get("offscreen_count", -1), "strict_offscreen": boundary_audit.get("offscreen", [])}
	if record_legacy:
		_rows.append(sample)
	return sample

func _click(control: Control) -> void:
	_expect(control != null and control.is_visible_in_tree(), "pointer target visible")
	if control == null or not control.is_visible_in_tree():
		return
	await _frames(2)
	var point := control.get_global_rect().get_center()
	_expect(root.get_visible_rect().has_point(point), "pointer target inside viewport")
	if not root.get_visible_rect().has_point(point):
		return
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	root.push_input(move, true)
	await process_frame
	var hovered := root.gui_get_hovered_control()
	_expect(hovered == control or (hovered != null and control.is_ancestor_of(hovered)), "pointer target not covered")
	if hovered != control and not (hovered != null and control.is_ancestor_of(hovered)):
		return
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame
	await _frames(4)

func _frames(count: int) -> void:
	for index in range(count):
		await process_frame

# Component compatibility below is separate from the production pointer route.
# No fixture data is written into Main or its authoritative Owners.
func _assert_card_density_roundtrip() -> void:
	var card := load("res://scenes/CardUI.tscn").instantiate() as Control
	root.add_child(card)
	card.custom_minimum_size = Vector2.ZERO
	var data := {"name": "目标侦查", "type": "情报", "rank": "III", "cost": "0", "effect": "查看区域；保留完整后续说明。", "summary": "查看区域；保留完整后续说明。", "target_type": "区域", "legality_state": "不可用", "disabled": true, "use_case": "目标侦查", "keywords_authoritative": true, "keywords": [{"text": "目标侦查", "tooltip": "用途"}, {"text": "区域", "tooltip": "既有目标区域"}, {"text": "不可用", "tooltip": "当前不可用"}], "tooltip": "完整规则，不因小卡裁剪而丢失。", "presentation": "dock_mini"}
	for mode in ["dock_mini", "inspector_full", "mini_hand", "dock_mini", "codex_full"]:
		data["presentation"] = mode
		card.size = Vector2(116, 116) if mode == "dock_mini" else Vector2(240, 320)
		card.call("set_card_data", data)
		await _frames(5)
		var dock: bool = mode == "dock_mini"
		_expect((card.find_child("ArtLabel", true, false) as Control).visible == not dock, mode + " restores state-overlay visibility")
		_expect(bool(card.find_child("ArtView", true, false).get("show_semantic_overlay")) == not dock, mode + " restores procedural semantic overlay")
		_expect(str((card.call("get_card_data") as Dictionary).get("tooltip", "")) == str(data["tooltip"]) and card.tooltip_text.contains(str(data["effect"])), mode + " preserves original full effect and detailed payload")
		if dock:
			var chips := _mini_chip_texts(card)
			_expect(chips == ["区域", "不可用"], "use-case containing target never displaces exact target or disabled state")
			_assert_face_geometry(card, "component_" + mode)
		else:
			_expect((card.find_child("TypeLabel", true, false) as Label).text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING, mode + " restores original full/generic type behavior")
	card.queue_free()
	await _frames(3)

func _mini_chip_texts(face: Control) -> Array[String]:
	var texts: Array[String] = []
	for node in face.find_children("CardFaceKeywordChipLabel", "Label", true, false):
		if node.is_visible_in_tree():
			texts.append(str(node.text))
	return texts

func _assert_face_geometry(face: Control, context: String) -> Dictionary:
	var frame := face.get_node("CardFrame") as Control
	var local_face := Rect2(Vector2.ZERO, face.size)
	_expect(local_face.encloses(Rect2(frame.position, frame.size)), context + " CardFrame fits actual face, not only wrapper")
	_expect(frame.get_combined_minimum_size().x <= face.size.x and frame.get_combined_minimum_size().y <= face.size.y, context + " content minimum fits actual face")
	var rows := frame.get_node("CardMargin/CardRows") as Control
	_expect(Rect2(Vector2.ZERO, (rows.get_parent() as Control).size).encloses(Rect2(rows.position, rows.size)), context + " all semantic rows fit actual content margin")
	_expect(not (face.find_child("ArtLabel", true, false) as Control).visible and not bool(face.find_child("ArtView", true, false).get("show_semantic_overlay")), context + " no duplicate miniature art semantics")
	var effect := face.find_child("EffectLabel", true, false) as Label
	_expect(effect.max_lines_visible == 1 and effect.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS, context + " summary uses explicit single-line ellipsis, not full-text claim")
	var measured := {}
	for row in rows.get_children():
		if row is Control and row.is_visible_in_tree():
			_expect(Rect2(Vector2.ZERO, rows.size).encloses(Rect2(row.position, row.size)), context + " semantic row fits " + str(row.name))
	for name in ["NameLabel", "CostLabel", "TypeLabel", "StatLabel", "EffectLabel"]:
		var label := face.find_child(name, true, false) as Label
		_expect(label != null and label.is_visible_in_tree() and not label.text.is_empty() and label.size.x > 0.0 and label.size.y >= label.get_combined_minimum_size().y, context + " readable " + name)
		if label != null:
			_expect(Rect2(Vector2.ZERO, (label.get_parent() as Control).size).encloses(Rect2(label.position, label.size)), context + " label fits its actual row " + name)
			measured[name] = {"text": label.text, "rect": str(label.get_global_rect()), "minimum": str(label.get_combined_minimum_size()), "font_size": label.get_theme_font_size("font_size")}
	_expect((face.find_child("NameLabel", true, false) as Label).get_theme_font_size("font_size") >= 12, context + " name is not shrunk to hide overflow")
	_expect((face.find_child("StatLabel", true, false) as Label).text in ["I", "II", "III", "IV"], context + " Roman rank remains explicit")
	var chips := face.find_child("KeywordChipRail", true, false) as Control
	_expect(chips.get_child_count() == 2, context + " two visible semantic chips")
	var first_y := 0.0
	for index in range(chips.get_child_count()):
		var chip := chips.get_child(index) as Control
		if index == 0:
			first_y = chip.position.y
		_expect(chip.position.y == first_y and Rect2(Vector2.ZERO, chips.size).encloses(Rect2(chip.position, chip.size)), context + " chips stay in one uncut row")
		var label := chip.find_child("CardFaceKeywordChipLabel", true, false) as Label
		if label != null:
			_expect(label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x <= label.size.x, context + " target/state text fits without clipping")
		_expect(label != null and label.get_theme_font_size("font_size") >= 9 and not label.tooltip_text.is_empty(), context + " semantic chip retains readable text and full explanation")
	var strip := face.find_child("CommercialAccentStrip", true, false) as Control
	_expect(not strip.is_visible_in_tree() or strip.size.y == 4.0, context + " decoration remains a four-pixel strip")
	return {"frame": str(frame.get_global_rect()), "face": str(face.get_global_rect()), "minimum": str(frame.get_combined_minimum_size()), "chips": _mini_chip_texts(face), "labels": measured}

func _assert_miniatures(screen: Control, flow: Node, phase: String) -> void:
	var ordinary_ids: Array[String] = []
	var commodity_ids: Array[String] = []
	var snapshot := flow.call("local_snapshot") as Dictionary
	for rail_name in ["HandRail", "CommodityHandPreviewRail"]:
		var rail := screen.find_child(rail_name, true, false) as Control
		var previous: Control
		for child in rail.get_children():
			if not (child is Control) or not child.is_visible_in_tree() or not child.has_method("payload"):
				continue
			var wrapper := child as Control
			var face := wrapper.get_node("CardFace") as Control
			var presentation := wrapper.call("presentation_data") as Dictionary
			var payload := wrapper.call("payload") as Dictionary
			var id := str(payload.get("instance_id", ""))
			if str(payload.get("authority_zone", "")) == "commodity_hand":
				commodity_ids.append(id)
			else:
				ordinary_ids.append(id)
				_assert_ordinary_semantics(snapshot, id, presentation)
			var full_tooltip := str(presentation.get("tooltip", ""))
			var drag_hint := "\n拖到中央公开排列出牌"
			_expect(not full_tooltip.is_empty() and face.tooltip_text == full_tooltip and wrapper.tooltip_text in [full_tooltip, full_tooltip + drag_hint], phase + " full tooltip preserved with only the existing optional drag hint")
			var context: String = str(root.size) + phase + rail_name + str(wrapper.get_index())
			var sample := _assert_face_geometry(face, context)
			_expect(str(presentation.get("presentation", "")) == "dock_mini", context + " uses existing production miniature")
			var chips := _mini_chip_texts(face)
			var expected: Array[String] = [str(presentation.get("target_type", "")), str(presentation.get("legality_state", ""))]
			_expect(chips == expected, context + " visible chips match authoritative presentation target and state")
			if str((wrapper.call("payload") as Dictionary).get("authority_zone", "")) == "commodity_hand":
				_expect(chips == ["商品库存", "可查看"], context + " commodity is inventory inspection, not new install authority")
			if previous != null:
				_expect(previous.get_global_rect().end.x <= wrapper.get_global_rect().position.x, context + " desktop cards do not cover neighboring names/ranks")
			previous = wrapper
			_assert_clip_ancestors(face, context)
			sample["context"] = context
			sample["full_tooltip"] = full_tooltip
			sample["wrapper_tooltip"] = wrapper.tooltip_text
			sample["face_tooltip"] = face.tooltip_text
			sample["sample_frame"] = Engine.get_process_frames()
			_mini_rows.append(sample)
	ordinary_ids.sort()
	commodity_ids.sort()
	var expect_ordinary: Array[String] = []
	if (screen.find_child("GeneralHandTabButton", true, false) as Button).button_pressed:
		expect_ordinary = _inventory_ids(_facts(flow), "hand")
	_expect(ordinary_ids == expect_ordinary, phase + " exact ordinary authority instance set appears once")
	_expect(commodity_ids == _inventory_ids(_facts(flow), "commodity_inventory"), phase + " exact commodity authority instance set appears once")

func _assert_clip_ancestors(face: Control, context: String) -> void:
	var ancestor := face.get_parent()
	while ancestor != null:
		if ancestor is Control and (ancestor as Control).clip_contents:
			_expect((ancestor as Control).get_global_rect().encloses(face.get_global_rect()), context + " animated face fits clipping ancestor " + str(ancestor.name))
		ancestor = ancestor.get_parent()
	_expect(root.get_visible_rect().encloses(face.get_global_rect()), context + " animated face stays in viewport")

func _assert_hover_cards(screen: Control, flow: Node, phase: String) -> void:
	var before := _facts(flow)
	for rail_name in ["HandRail", "CommodityHandPreviewRail"]:
		var rail := screen.find_child(rail_name, true, false)
		var cards: Array[Control] = []
		for child in rail.get_children():
			if child is Control and child.is_visible_in_tree() and child.has_method("payload"):
				cards.append(child as Control)
		for index in range(cards.size()):
			if index != 0 and index != cards.size() - 1:
				continue
			var wrapper := cards[index]
			var face := wrapper.get_node("CardFace") as Control
			var resting_wrapper := wrapper.get_global_rect()
			var move := InputEventMouseMotion.new()
			move.position = resting_wrapper.get_center()
			move.global_position = move.position
			root.push_input(move, true)
			await _sample_hover_motion(wrapper, phase)
			var context: String = str(root.size) + phase + rail_name + str(index)
			_expect(bool(wrapper.get("_hovered")), context + " real pointer enters face hover")
			_expect(wrapper.get_global_rect() == resting_wrapper, context + " hover never reflows wrapper")
			_expect(face.scale.is_equal_approx(Vector2.ONE * V075InteractiveCardFace.HOVER_SCALE) and is_equal_approx(face.position.y, -V075InteractiveCardFace.HOVER_LIFT_PX), context + " retains original hover scale and lift")
			_assert_clip_ancestors(face, context)
			_mini_rows.append({"context": context, "instance_id": str((wrapper.call("payload") as Dictionary).get("instance_id", "")), "phase": "hover", "face": str(face.get_global_rect()), "wrapper": str(resting_wrapper), "sample_frame": Engine.get_process_frames()})
	await _move_away_and_assert_rest(screen, phase)
	_expect(_inventory_ids(_facts(flow), "hand") == _inventory_ids(before, "hand") and _inventory_ids(_facts(flow), "commodity_inventory") == _inventory_ids(before, "commodity_inventory"), phase + " hover never changes either inventory instance set")

func _sample_hover_motion(wrapper: Control, phase: String) -> void:
	var face := wrapper.get_node("CardFace") as Control
	var deadline := Time.get_ticks_msec() + int((V075InteractiveCardFace.HOVER_SECONDS + 0.06) * 1000.0)
	var samples: Array[Dictionary] = []
	var overflow: Array[String] = []
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var rect := face.get_global_rect()
		var ancestor := face.get_parent()
		while ancestor != null:
			if ancestor is Control and (ancestor as Control).clip_contents and not (ancestor as Control).get_global_rect().encloses(rect):
				overflow.append(str(ancestor.get_path()))
			ancestor = ancestor.get_parent()
		if not root.get_visible_rect().encloses(rect):
			overflow.append("viewport")
		samples.append({"frame": Engine.get_process_frames(), "rect": str(rect)})
	_expect(not samples.is_empty() and overflow.is_empty(), phase + " complete observed hover trajectory stays inside clipping ancestors")
	_mini_rows.append({"phase": "hover_motion", "viewport": str(root.size), "instance_id": str((wrapper.call("payload") as Dictionary).get("instance_id", "")), "samples": samples, "overflow": overflow})

func _inventory_ids(facts: Dictionary, field: String) -> Array[String]:
	var ids: Array[String] = []
	for card in facts.get(field, []) as Array:
		ids.append(str((card as Dictionary).get("instance_id", "")))
	ids.sort()
	return ids

func _move_away_and_assert_rest(screen: Control, phase: String) -> void:
	var away := InputEventMouseMotion.new()
	away.position = Vector2(4, 4)
	away.global_position = away.position
	root.push_input(away, true)
	await create_timer(V075InteractiveCardFace.HOVER_SECONDS + 0.06).timeout
	for rail_name in ["HandRail", "CommodityHandPreviewRail"]:
		for wrapper in screen.find_child(rail_name, true, false).get_children():
			if not (wrapper is Control) or not wrapper.is_visible_in_tree() or not wrapper.has_method("debug_snapshot"):
				continue
			var state := wrapper.call("debug_snapshot") as Dictionary
			var selected := bool(state.get("selected", false))
			var face := wrapper.get_node("CardFace") as Control
			_expect(not bool(state.get("hovered", true)), phase + " pointer departure clears hover")
			_expect(face.scale.is_equal_approx(Vector2.ONE * (V075InteractiveCardFace.SELECT_SCALE if selected else 1.0)) and is_equal_approx(face.position.y, -V075InteractiveCardFace.SELECT_LIFT_PX if selected else 0.0), phase + " actual selected/rest geometry restored")
			_assert_clip_ancestors(face, phase + str(state.get("instance_id", "")))

func _assert_selected_instance(screen: Control, id: String, selected: bool) -> void:
	var found := 0
	var selected_ids: Array[String] = []
	for wrapper in screen.find_child("HandRail", true, false).get_children():
		if not wrapper.has_method("debug_snapshot"):
			continue
		var state := wrapper.call("debug_snapshot") as Dictionary
		var actual_id := str(state.get("instance_id", ""))
		if actual_id == id:
			found += 1
			_expect(bool(state.get("selected", false)) == selected and not bool(state.get("hovered", true)), "exact authority-listed instance selected-only/cancelled")
		if bool(state.get("selected", false)):
			selected_ids.append(actual_id)
	_expect(found == 1 and selected_ids == ([id] if selected else []), "exactly the requested card is selected, or none after real cancel")

func _assert_ordinary_semantics(snapshot: Dictionary, id: String, presentation: Dictionary) -> void:
	var matching: Array = []
	for option in snapshot.get("legal_actions", []) as Array:
		if str((option as Dictionary).get("card_instance_id", "")) == id:
			matching.append(option)
	var available := str(snapshot.get("phase", "")) == "submission" and not bool(snapshot.get("submission_locked", false)) and not matching.is_empty()
	_expect(str(presentation.get("legality_state", "")) == ("可出牌" if available else "不可用"), "ordinary visible legality agrees with live authority actions")
	if not matching.is_empty():
		var action := matching[0] as Dictionary
		var target := str(action.get("target_type", ""))
		if target.is_empty() and not str(action.get("target_region_id", "")).is_empty():
			target = "区域"
		elif target.is_empty() and not str(action.get("target_monster_source_instance_id", "")).is_empty():
			target = "怪兽"
		if not target.is_empty():
			_expect(str(presentation.get("target_type", "")) == target, "ordinary target agrees with independent live action fields")

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)
