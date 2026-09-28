extends SceneTree

const Definitions := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const Combat := preload("res://scripts/v075/combat/v075_combat_catalog.gd")
const PublicProjection := preload("res://scripts/presentation/v075_card_codex_projection.gd")
const Request := preload("res://scripts/runtime/codex_open_request.gd")
var _checks := 0
var _failures: Array[String] = []
var _app: Node
var _overlay: Control
var _surface: Node
var _navigation: Node
var _screen: Node
var _visited := {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1600, 960)
	_app = load("res://scenes/main.tscn").instantiate()
	root.add_child(_app)
	await _frames(8)
	_overlay = _app.get_node("V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay")
	_surface = _overlay.get_codex_surface()
	_navigation = _app.get_node("CodexNavigationRuntimeController")
	_screen = _app.get_node("V075GameScreen")
	var source: Node = _app.get_node("CardCodexPublicSourceService")
	var ids: Array = source.ordered_card_ids()
	var expected := Definitions.all_definition_ids()
	_expect(ids == expected, "all current identities, in authority order")
	_expect(Definitions.standard_definition_ids().size() == 288 and Definitions.starter_definition_ids().size() == 12, "authority has 288 standard and 12 starter definitions")
	_expect(source.current_catalog_composition() == {"standard": 288, "starter_bootstrap": 12}, "composition from real enumerated definitions")
	var unique := {}
	for id in ids:
		_expect(not unique.has(id), "unique:" + id)
		unique[id] = true
		var definition := Definitions.definition(id)
		var facts: Dictionary = source.compose_card_facts(id)
		_expect(facts.get("card_name") == id and int(facts.get("rank", 0)) == int(definition.level) and facts.get("industry_id") == definition.primary_color, "identity rank color:" + id)
		_expect(str(facts.activation_cost_text).contains(str(definition.primary_asset_cost)), "current asset cost:" + id)
		_expect(str(facts.display_name).contains("起始牌") == bool(definition.starter_badge), "origin badge:" + id)
		_expect(PublicProjection.illustration_texture(id) != null and PublicProjection.illustration_texture(id).resource_path == PublicProjection.illustration_path(id), "exact mapped texture loads:" + id)
		var detail: Dictionary = source.compose_detail(id, ids.find(id), ids.size())
		var face: Dictionary = detail.get("detail", {}).get("card_face", {})
		_expect(str(face.get("illustration_key", "")) == PublicProjection.KEY_PREFIX + id and str(face.get("effect", "")) == str(facts.full_effect_text), "detail selected identity and semantic content:" + id)
		_expect(face.get("keywords_authoritative", false), "no inferred legacy face rules:" + id)
		var upgrades: Array = source.compose_upgrades(id)
		_expect(upgrades.size() == 4, "current standard rank comparison:" + id)
		for row in upgrades:
			var target := Definitions.definition(str(row.card_id))
			_expect(not target.is_empty() and target.origin_class == Definitions.ORIGIN_STANDARD and target.card_type == definition.card_type and target.primary_color == definition.primary_color, "rank comparison stable identity:" + id)
	for retired in ["unit.monster.spore_tide_emperor.rank_1", "interaction.phase_veto.rank_1", "工厂", " " + str(ids[0])]:
		_expect(source.resolve_card_id(retired).is_empty() and source.compose_detail(retired, 0, 300).is_empty(), "reject retired/display/foreign identity:" + retired)
	_expect(source.compose_browser({"names": [ids[0], ids[0]]}).is_empty(), "duplicate identities rejected")
	_expect(source.compose_browser({"names": ids, "players": []}).is_empty(), "private channel rejected")
	var request := Request.new()
	request.domain = "card"; request.view = "detail"; request.filter_id = "all"
	request.stable_item_id = ids[0]; request.optional_index = 1; request.request_revision = 1
	_expect((_app.get_node("CompendiumReadOnlyQueryPort").resolve_request(request, {}, 1000.0, 600.0) as Dictionary).is_empty(), "mismatched stable ID and ordinal rejected")
	var before := _game_fingerprint()
	var lobby: Node = _overlay.find_child("MainMenuPlanetLobbyPanel", true, false)
	await _click(lobby.get_action_button("compendium"))
	_expect(_surface.get("_mode") == "card" and _surface.get("_view") == "browser", "native input main menu to browser")
	var browser: Node = _surface.get("card_browser")
	var page_count: int = int((_surface.get("_last_page") as Dictionary).browser.page_count)
	for page in range(page_count):
		var grid: Node = browser.find_child("CardCodexThumbnailGrid", true, false)
		for thumbnail in grid.get_children():
			var id: String = thumbnail.card_name()
			_expect(unique.has(id) and not _visited.has(id), "visible page exact membership:" + id)
			_visited[id] = true
		if page + 1 < page_count:
			await _click(browser.find_child("CardCodexThumbnailNextButton", true, false))
	_expect(_visited.size() == ids.size(), "all 300 entries reached through native page buttons")
	var chips: Node = browser.find_child("CardCodexCategoryChipRow", true, false)
	for chip in chips.get_children():
		if str(chip.text).contains("怪兽单位"):
			await _click(chip)
			break
	_expect(_navigation.card_codex_filter == "monster", "existing category filter uses current membership")
	# A nonzero page, filtered list and nonzero scroll must survive detail steps.
	await _click(browser.find_child("CardCodexThumbnailPreviousButton", true, false))
	var grid: Node = browser.find_child("CardCodexThumbnailGrid", true, false)
	var selected: Control = grid.get_child(0)
	var selected_id: String = selected.card_name()
	var page_before: int = _navigation.card_codex_grid_page
	await _wheel(Vector2(1380, 680), 3)
	var scroll_before: int = _overlay.content_scroll_value()
	_expect(scroll_before > 0, "real nonzero browser scroll before detail")
	# Pick a currently visible card after scrolling, not a stale coordinate.
	for candidate in grid.get_children():
		var rect: Rect2 = candidate.get_global_rect()
		if rect.position.y > 300 and rect.end.y < 850:
			selected = candidate
			selected_id = selected.card_name()
			break
	browser.card_detail_requested.connect(func(id: String): print("CODEX_DETAIL_SIGNAL " + id))
	browser.card_preview_requested.connect(func(id: String): print("CODEX_PREVIEW_SIGNAL " + id))
	await _click(selected, true)
	_expect(_surface.get("_view") == "detail" and _navigation.get("_stable_item_id") == selected_id, "native double click opens same card detail: %s" % JSON.stringify({"expected": selected_id, "actual": _navigation.get("_stable_item_id"), "view": _surface.get("_view"), "scroll": scroll_before, "nav": _navigation.navigation_snapshot(), "face": (_surface.get("_last_page") as Dictionary).get("detail", {}).get("card_face", {}).get("illustration_key", ""), "rect": str(selected.get_global_rect())}))
	await _click(_overlay.find_child("MenuBestiaryNextButton", true, false))
	await _click(_overlay.find_child("MenuBestiaryBackButton", true, false))
	_expect(_surface.get("_view") == "browser" and _navigation.card_codex_grid_page == page_before, "detail step then back restores original page")
	_expect(_overlay.content_scroll_value() == scroll_before, "detail back restores original scroll")
	await _click(_overlay.find_child("MenuBestiaryBackButton", true, false))
	_expect(bool(_overlay.debug_snapshot().root_table_menu), "list back restores existing main menu")
	_expect(_game_fingerprint() == before, "public browsing never mutates game snapshots or acquisition state")
	await _active_match_browse()
	_app.queue_free()
	await _frames(3)
	print("CURRENT_CARD_CODEX_TEST " + JSON.stringify({"checks": _checks, "failures": _failures, "visited": _visited.size(), "standard": Definitions.standard_definition_ids().size(), "starter": Definitions.starter_definition_ids().size()}))
	quit(0 if _failures.is_empty() else 1)


func _active_match_browse() -> void:
	var lobby: Node = _overlay.find_child("MainMenuPlanetLobbyPanel", true, false)
	await _click(lobby.get_action_button("new_run"))
	await _click(_screen.find_child("StartConfiguredButton", true, false))
	var flow: Node = _app.get_node("V075RuntimeComposition")
	for _index in range(600):
		if bool(flow.local_snapshot().get("match_started", false)) and not _app.get_node("V075NewGameLoadingOverlay").visible: break
		await _frames(1)
	_expect(bool(flow.local_snapshot().get("match_started", false)), "real native new game is active")
	var coach_close: Control = _screen.find_child("CoachClose", true, false)
	if coach_close != null and coach_close.is_visible_in_tree(): await _click(coach_close)
	await _frames(40)
	var pace: int = int(flow.pacing_snapshot().effective_multiplier)
	_expect(pace > 0 and int(flow.presentation_authority_guard_snapshot().kernel_current_tick) > 0, "native coach close starts real positive-pace kernel progression")
	await _click(_screen.find_child("CommercialMenuButton", true, false))
	_expect(int(flow.pacing_snapshot().effective_multiplier) == 0, "existing pause menu pauses active game")
	var guard: Dictionary = flow.presentation_authority_guard_snapshot()
	_expect(bool(guard.get("valid", false)) and int(guard.get("component_count", 0)) == 7, "all seven authority and RNG components captured")
	var before := _game_fingerprint()
	await _click(_overlay.find_child("MenuBackButton", true, false))
	lobby = _overlay.find_child("MainMenuPlanetLobbyPanel", true, false)
	await _click(lobby.get_action_button("compendium"))
	var browser: Node = _surface.get("card_browser")
	var first: Control = browser.find_child("CardCodexThumbnailGrid", true, false).get_child(0)
	var starter_id: String = first.card_name()
	await _click(first, true)
	_expect(_surface.get("_view") == "detail" and _navigation.get("_stable_item_id") == starter_id and Definitions.is_starter_definition(starter_id), "active match starter detail has selected stable identity")
	await _click(_overlay.find_child("MenuBestiaryBackButton", true, false))
	await _click(_overlay.find_child("MenuBestiaryBackButton", true, false))
	var after: Dictionary = flow.presentation_authority_guard_snapshot()
	_expect(guard == after, "active browsing leaves all seven authority components, RNG, intent sequence and pacing unchanged")
	_expect(before == _game_fingerprint(), "active browsing leaves snapshots and pending acquisition unchanged")
	print("CODEX_ACTIVE_READONLY " + JSON.stringify({"before": guard, "after": after, "saved_pace": pace}))
	lobby = _overlay.find_child("MainMenuPlanetLobbyPanel", true, false)
	await _click(lobby.get_action_button("continue"))
	_expect(not _overlay.visible and int(flow.pacing_snapshot().effective_multiplier) == pace, "existing continue restores prior pacing after nested menu pages")


func _find_button(parent: Node, label: String) -> Control:
	for child in parent.get_children():
		if child is Button and child.is_visible_in_tree() and str(child.text) == label: return child
		var found := _find_button(child, label)
		if found != null: return found
	return null


func _click(control: Control, double_click := false) -> void:
	_expect(control != null and control.is_visible_in_tree(), "input target visible")
	if control == null: return
	var position := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = position; motion.global_position = position
	Input.parse_input_event(motion)
	await _frames(2)
	position = control.get_global_rect().get_center()
	if double_click:
		print("CODEX_INPUT_AUDIT " + JSON.stringify({"target": control.card_name(), "position": str(position), "hovered": str(root.gui_get_hovered_control().get_path()) if root.gui_get_hovered_control() != null else "", "navigation_before": _navigation.navigation_snapshot(), "page_before": (_surface.get("_last_page") as Dictionary).get("browser", {}).get("page_text", "")}))
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT; down.position = position; down.global_position = position
	down.pressed = true; down.double_click = double_click
	Input.parse_input_event(down)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT; up.position = position; up.global_position = position
	Input.parse_input_event(up)
	await _frames(4)


func _wheel(position: Vector2, count: int) -> void:
	for _index in range(count):
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN; wheel.pressed = true
		wheel.position = position; wheel.global_position = position
		Input.parse_input_event(wheel)
		var release := wheel.duplicate() as InputEventMouseButton
		release.pressed = false
		Input.parse_input_event(release)
	await _frames(4)


func _frames(count: int) -> void:
	for _index in range(count): await process_frame


func _game_fingerprint() -> String:
	return JSON.stringify([_screen.get("_snapshot"), _screen.get("_v075_snapshot"), _screen.get("_pending_deck_acquisition_contexts"), _screen.get("_pending_public_card_instance_ids"), _screen.get("_pending_track_event")]).sha256_text()


func _expect(value: bool, message: String) -> void:
	_checks += 1
	if not value: _failures.append(message)
