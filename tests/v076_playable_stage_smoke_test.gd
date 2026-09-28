extends SceneTree

# A bounded, player-facing path through the current Main. This does not replace
# the historical full behavioral smoke, including save/load and terminal play.
const MAIN_SCENE := "res://scenes/main.tscn"
const FIXED_SEED := 900626424
const PublicCardProjection := preload(
	"res://scripts/presentation/v075_card_codex_projection.gd"
)

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1600, 960)
	var packed := load(MAIN_SCENE) as PackedScene
	if not _expect(packed != null, "production Main loads"):
		_finish()
		return
	if not _expect(change_scene_to_packed(packed) == OK, "Main enters SceneTree"):
		_finish()
		return
	await scene_changed
	for _frame in range(8):
		await process_frame
	var application := current_scene
	var screen := application.get_node_or_null("V075GameScreen") as Control
	var flow := application.get_node_or_null("V075RuntimeComposition") as Node
	var menu := application.get_node_or_null("CommercialMenuLifecycleApplicationFlowController") as Node
	var overlay := application.get_node_or_null(
		"V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay"
	) as Control
	if not _expect(screen != null and flow != null and menu != null
			and overlay != null and overlay.is_visible_in_tree(),
		"production root menu, screen and flow are live"):
		_finish()
		return
	var lobby := overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	if not _expect(lobby != null, "existing root lobby is shown"):
		_finish()
		return
	var new_game := lobby.call("get_action_button", "new_run") as Button
	if not _expect(await _pointer_click(new_game), "pointer clicks root New Game"):
		_finish()
		return
	var setup := screen.get_node_or_null("OverlayLayer/StartOverlay") as Control
	var count_option := screen.find_child("PlayerCountOption", true, false) as OptionButton
	var seed_input := screen.find_child("SeedInput", true, false) as LineEdit
	var start := screen.find_child("StartConfiguredButton", true, false) as Button
	if not _expect(setup != null and setup.is_visible_in_tree() and not overlay.visible
			and count_option != null and seed_input != null and start != null,
		"configured-start page receives New Game"):
		_finish()
		return
	var four_player_index := -1
	for index in range(count_option.item_count):
		if int(count_option.get_item_metadata(index)) == 4:
			four_player_index = index
			break
	if not _expect(four_player_index >= 0, "four-player option exists"):
		_finish()
		return
	count_option.select(four_player_index)
	seed_input.text = str(FIXED_SEED)
	if not _expect(await _pointer_click(start), "pointer clicks configured Start"):
		_finish()
		return
	var deadline := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < deadline:
		if bool((flow.call("local_snapshot") as Dictionary).get("match_started", false)):
			break
		await process_frame
	var started := flow.call("local_snapshot") as Dictionary
	var match_id := _match_id(flow)
	if not _expect(bool(started.get("match_started", false))
			and (started.get("roster", []) as Array).size() == 4
			and not match_id.is_empty(),
		"one human and three AI enter an identified match"):
		_finish()
		return
	var coach := screen.get_node_or_null("V073PlaytestCoachMarks") as Node
	var skip := coach.find_child("CoachSkipAll", true, false) as Button if coach != null else null
	deadline = Time.get_ticks_msec() + 10000
	while coach != null and Time.get_ticks_msec() < deadline:
		if bool((coach.call("debug_snapshot") as Dictionary).get("active", false)):
			break
		await process_frame
	if not _expect(coach != null and skip != null
			and bool((coach.call("debug_snapshot") as Dictionary).get("active", false)),
		"production coach is active"):
		_finish()
		return
	if not _expect(await _pointer_click(skip), "pointer dismisses production coach"):
		_finish()
		return
	for _frame in range(4):
		await process_frame
	_expect(int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 1,
		"coach releases play at normal pace")
	var intents: Array[Dictionary] = []
	var application_receipts: Array[Dictionary] = []
	var private_receipts: Array[Dictionary] = []
	screen.application_intent_requested.connect(func(intent: Dictionary) -> void:
		intents.append(intent.duplicate(true))
	)
	flow.receipt_ready.connect(func(receipt: Dictionary) -> void:
		application_receipts.append(receipt.duplicate(true))
	)
	flow.deck_lifecycle_presentation_receipt_ready.connect(func(receipt: Dictionary) -> void:
		private_receipts.append(receipt.duplicate(true))
	)
	var track := screen.find_child("TrackRail", true, false) as Control
	var normal: Control
	var offer: Dictionary = {}
	if track != null:
		for child in track.get_children():
			if not child.has_method("payload"):
				continue
			var item := child.call("payload") as Dictionary
			if str(item.get("card_kind", "")) == "normal_card" \
					and bool(item.get("claimable", false)):
				normal = child as Control
				offer = item.duplicate(true)
				break
	if not _expect(normal != null, "natural seed presents a legal ordinary offer"):
		_finish()
		return
	var source_id := str(offer.get("instance_id", ""))
	var definition_id := str(offer.get("card_definition_id", ""))
	if not _expect(not source_id.is_empty() and not definition_id.is_empty(),
		"selected offer has stable source and definition identities"):
		_finish()
		return
	var before := _facts(flow)
	var hand_before := _ids(before.get("hand", []) as Array)
	var discard_before := _ids(before.get("discard", []) as Array)
	var commodity_before := _ids(before.get("commodity_inventory", []) as Array)
	var activation_before := _track_activation_count(screen)
	_expect(hand_before.size() == 5, "natural purchase begins with a full hand")
	if not _expect(await _pointer_click(normal), "pointer clicks the ordinary offer once"):
		_finish()
		return
	deadline = Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		var intake_seen := false
		for receipt in private_receipts:
			if str(receipt.get("event_kind", "")) == "CARD_ACQUIRE" \
					and str(receipt.get("source_track_instance_id", "")) == source_id:
				intake_seen = true
		if intake_seen:
			break
		await process_frame
	for _frame in range(4):
		await process_frame
	var matching_intents: Array[Dictionary] = []
	for intent in intents:
		if str(intent.get("intent_kind", "")) == "track.acquire" \
				and str((intent.get("parameters", {}) as Dictionary).get("source_instance_id", "")) == source_id:
			matching_intents.append(intent)
	_expect(_track_activation_count(screen) == activation_before + 1,
		"one pointer release activates one track card")
	_expect(matching_intents.size() == 1,
		"one ordinary offer creates one matching acquisition intent")
	var intent_id := str(matching_intents[0].get("intent_id", "")) \
		if matching_intents.size() == 1 else ""
	var matching_app: Array[Dictionary] = []
	for receipt in application_receipts:
		if not intent_id.is_empty() and str(receipt.get("intent_id", "")) == intent_id:
			matching_app.append(receipt)
	var application_accepted := false
	if matching_app.size() == 1:
		application_accepted = bool(matching_app[0].get("accepted", false)) \
			and str(matching_app[0].get("card_kind", "")) == "normal_card" \
			and str(matching_app[0].get("destination_zone", "")) in ["discard", "personal_discard"]
	_expect(application_accepted,
		"authority accepts the exact ordinary acquisition once into discard")
	var matching_private: Array[Dictionary] = []
	for receipt in private_receipts:
		if str(receipt.get("event_kind", "")) == "CARD_ACQUIRE" \
				and str(receipt.get("source_track_instance_id", "")) == source_id:
			matching_private.append(receipt)
	_expect(matching_private.size() == 1,
		"owner-private intake records the same source exactly once")
	var card_id := str(matching_private[0].get("card_instance_id", "")) \
		if matching_private.size() == 1 else ""
	var after := _facts(flow)
	var discard_after := _ids(after.get("discard", []) as Array)
	_expect(_ids(after.get("hand", []) as Array) == hand_before,
		"full hand remains unchanged")
	_expect(_ids(after.get("commodity_inventory", []) as Array) == commodity_before,
		"ordinary card does not enter commodity inventory")
	_expect(not card_id.is_empty() and card_id != source_id
		and discard_after.size() == discard_before.size() + 1
		and discard_after.count(card_id) == 1 and not discard_before.has(card_id),
		"one new personal identity enters discard exactly once")
	if matching_private.size() == 1:
		_expect(str(matching_private[0].get("card_definition_id", "")) == definition_id
			and str(matching_private[0].get("target_zone", "")) == "discard",
			"intake definition and destination match the selected offer")
	var deck_surface := screen.find_child(
		"V076DeckLifecyclePresentation", true, false
	) as Control
	var recent := deck_surface.find_child(
		"RecentDeckEvent", true, false
	) as Label if deck_surface != null else null
	var discard_label := deck_surface.find_child(
		"DiscardPileCount", true, false
	) as Label if deck_surface != null else null
	var public_card := PublicCardProjection.project(definition_id)
	var expected_name := "%s·%s %s" % [
		str(public_card.get("industry_label", "")),
		str(public_card.get("family_name", "")),
		str(public_card.get("rank_label", "")),
	]
	var expected_feedback := "购入 %s → 弃牌堆" % expected_name
	deadline = Time.get_ticks_msec() + 3000
	while recent != null and discard_label != null and Time.get_ticks_msec() < deadline:
		if recent.text == expected_feedback \
				and discard_label.text == "弃牌堆 %d" % discard_after.size():
			break
		await process_frame
	_expect(bool(public_card.get("valid", false))
		and recent != null and recent.is_visible_in_tree()
		and recent.text == expected_feedback
		and not recent.text.contains(definition_id),
		"real Main shows the purchased definition's public name and discard destination")
	_expect(discard_label != null
		and discard_label.text == "弃牌堆 %d" % discard_after.size(),
		"real Main discard HUD matches the authoritative private count")
	if recent != null and deck_surface != null:
		var text_width := recent.get_theme_font("font").get_string_size(
			recent.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			recent.get_theme_font_size("font_size")
		).x
		var dock_header := screen.get_node_or_null(
			"RootMargin/Shell/DockPanel/DockMargin/DockRows/DockHeader"
		) as Control
		_expect(text_width <= recent.size.x
			and recent.get_line_count() == recent.get_visible_line_count()
			and dock_header != null
			and dock_header.get_global_rect().encloses(deck_surface.get_global_rect()),
			"real Main feedback is fully visible inside the original dock")
	var header := screen.get_node_or_null(
		"RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/CommercialMenuButton"
	) as Button
	var pause_before := int(menu.get("_pause_open_count"))
	if not _expect(await _pointer_click(header), "pointer opens the production pause menu"):
		_finish()
		return
	_expect(int(menu.get("_pause_open_count")) == pause_before + 1
		and overlay.is_visible_in_tree()
		and int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 0,
		"one pause menu opens and freezes the live match")
	var back := overlay.find_child("MenuBackButton", true, false) as Button
	if not _expect(await _pointer_click(back), "pointer returns from pause to root lobby"):
		_finish()
		return
	_expect(bool((overlay.call("debug_snapshot") as Dictionary).get("root_table_menu", false))
		and int(menu.get("_v075_pause_depth")) == 1
		and _match_id(flow) == match_id
		and _ids(_facts(flow).get("discard", []) as Array).count(card_id) == 1,
		"root lobby retains one pause and the purchased card in the same match")
	lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	var continue_button := lobby.call("get_action_button", "continue") as Button \
		if lobby != null else null
	var close_before := int(menu.get("_close_count"))
	if not _expect(await _pointer_click(continue_button), "pointer clicks live Continue"):
		_finish()
		return
	_expect(current_scene == application and _match_id(flow) == match_id
		and not overlay.visible and int(menu.get("_close_count")) == close_before + 1
		and int(menu.get("_v075_pause_depth")) == 0
		and int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 1,
		"Continue resumes the original Main and match exactly once")
	_finish()


func _pointer_click(target: Control) -> bool:
	if target == null or not is_instance_valid(target) or not target.is_visible_in_tree():
		return false
	if target is BaseButton and (target as BaseButton).disabled:
		return false
	for _frame in range(2):
		await process_frame
	var point := target.get_global_rect().get_center()
	if not root.get_visible_rect().has_point(point):
		return false
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	root.push_input(move, true)
	await process_frame
	var hovered := root.gui_get_hovered_control()
	if hovered != target and not (hovered != null and target.is_ancestor_of(hovered)):
		return false
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	root.push_input(down, true)
	await process_frame
	var up := InputEventMouseButton.new()
	up.position = point
	up.global_position = point
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	root.push_input(up, true)
	for _frame in range(4):
		await process_frame
	return true


func _match_id(flow: Node) -> String:
	var debug := flow.call("debug_snapshot") as Dictionary
	return str((debug.get("runtime", {}) as Dictionary).get("match_id", ""))


func _facts(flow: Node) -> Dictionary:
	var snapshot := flow.call("local_snapshot") as Dictionary
	return ((snapshot.get("personal_dbg", {}) as Dictionary).get("facts", {}) as Dictionary).duplicate(true)


func _ids(cards: Array) -> Array[String]:
	var result: Array[String] = []
	for card in cards:
		result.append(str((card as Dictionary).get("instance_id", "")))
	return result


func _track_activation_count(screen: Control) -> int:
	var debug := screen.call("debug_snapshot") as Dictionary
	return int((debug.get("human_playability", {}) as Dictionary).get("track_card_activation_count", -1))


func _expect(ok: bool, label: String) -> bool:
	_checks += 1
	if not ok:
		_failures.append(label)
		push_error(label)
	return ok


func _finish() -> void:
	print("V076_PLAYABLE_STAGE_SMOKE|status=%s|passed=%d|total=%d|failures=%s" % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks - _failures.size(), _checks, JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)
