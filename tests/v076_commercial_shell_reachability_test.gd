extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"

var _checks := 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1600, 960)
	var packed := load(MAIN_SCENE) as PackedScene
	_expect(packed != null, "commercial main scene loads")
	if packed == null:
		_finish()
		return
	var scene_error := change_scene_to_packed(packed)
	_expect(scene_error == OK, "commercial Main enters through SceneTree")
	if scene_error != OK:
		_finish()
		return
	await scene_changed
	var application := current_scene
	for _frame in range(8):
		await process_frame
	var controller := application.get_node_or_null(
		"CommercialMenuLifecycleApplicationFlowController"
	) as Node
	var overlay := application.get_node_or_null(
		"V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay"
	) as Control
	var screen := application.get_node_or_null("V075GameScreen") as Control
	var flow := application.get_node_or_null("V075RuntimeComposition") as Node
	_expect(controller != null, "single commercial menu lifecycle owner is reachable")
	_expect(overlay != null and overlay.visible, "root menu is visible from production main")
	_expect(screen != null and flow != null, "production screen and flow remain bound")
	if controller == null or overlay == null or screen == null or flow == null:
		application.queue_free()
		await process_frame
		_finish()
		return
	var root_lobby := overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	_expect(root_lobby != null, "historical MenuRootLobby is attached to the one shell")
	var root_snapshot := overlay.call("debug_snapshot") as Dictionary
	_expect(bool(root_snapshot.get("root_table_menu", false)), "root shell is marked as main menu")
	var settings_button := root_lobby.call("get_action_button", "settings") as Button
	var compendium_button := root_lobby.call("get_action_button", "compendium") as Button
	var rules_button := root_lobby.call("get_action_button", "rules") as Button
	var new_game_button := root_lobby.call("get_action_button", "new_run") as Button
	_expect(settings_button != null and compendium_button != null and rules_button != null and new_game_button != null, "main menu exposes New Game, Settings, Codex and Rules")

	settings_button.pressed.emit()
	await process_frame
	var settings := overlay.find_child("CommercialSettingsSurface", true, false) as Control
	_expect(settings != null and settings.visible, "settings surface is production reachable")
	if settings != null and settings.has_method("debug_snapshot"):
		var settings_debug := settings.call("debug_snapshot") as Dictionary
		_expect(bool(settings_debug.get("presentation_only", false)) and not bool(settings_debug.get("owns_gameplay_state", true)), "settings stays outside gameplay authority")
	var back_button := overlay.find_child("MenuBackButton", true, false) as Button
	if back_button != null:
		back_button.pressed.emit()
	await process_frame

	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	compendium_button = root_lobby.call("get_action_button", "compendium") as Button if root_lobby != null else null
	if compendium_button != null:
		compendium_button.pressed.emit()
	await process_frame
	var codex := overlay.find_child("CodexCompendiumSurface", true, false) as Control
	_expect(codex != null and codex.visible, "existing Codex surface is production reachable")
	if codex != null and codex.has_method("debug_snapshot"):
		var codex_debug := codex.call("debug_snapshot") as Dictionary
		_expect(bool(codex_debug.get("contracts_ready", false)), "Codex surface contracts remain valid")
	var catalog_back := overlay.find_child("MenuBestiaryBackButton", true, false) as Button
	if catalog_back != null and catalog_back.visible:
		catalog_back.pressed.emit()
	await process_frame

	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	rules_button = root_lobby.call("get_action_button", "rules") as Button if root_lobby != null else null
	if rules_button != null:
		rules_button.pressed.emit()
	await process_frame
	var rules_board := overlay.find_child("RulesQuickReferencePanel", true, false) as Control
	_expect(rules_board != null and rules_board.visible, "Rules Quick Reference is production reachable")
	back_button = overlay.find_child("MenuBackButton", true, false) as Button
	if back_button != null:
		back_button.pressed.emit()
	await process_frame

	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	new_game_button = root_lobby.call("get_action_button", "new_run") as Button if root_lobby != null else null
	if new_game_button != null:
		new_game_button.pressed.emit()
	await process_frame
	var start_overlay := screen.get_node_or_null("OverlayLayer/StartOverlay") as Control
	var seed_input := screen.find_child("SeedInput", true, false) as LineEdit
	_expect(start_overlay != null and start_overlay.visible, "New Game returns to the inherited embedded setup surface")
	_expect(not overlay.visible, "shell closes before embedded New Game input")
	_expect(seed_input != null and seed_input.has_focus(), "commercial New Game hands GUI focus to the visible Seed input")
	var snapshot := flow.call("local_snapshot") as Dictionary
	_expect(str(flow.call("runtime_phase")) == "idle", "first menu reads the authoritative idle phase without a player projection")
	_expect(not bool(snapshot.get("match_started", false)), "shell navigation does not start a match")

	var new_game_receipt := flow.call("submit_intent", {
		"intent_id": "test.new_game.receipt.durable.001",
		"intent_kind": "new_game.start",
		"parameters": {"player_count": 4, "seed": 917592522},
	}) as Dictionary
	var pacing_receipt := flow.call("submit_intent", {
		"intent_id": "test.pacing.after.new_game.001",
		"intent_kind": "ui.pacing.set",
		"parameters": {"multiplier": 2},
	}) as Dictionary
	var receipt_snapshot := flow.call("debug_snapshot") as Dictionary
	var latest_receipt := receipt_snapshot.get("last_receipt", {}) as Dictionary
	var durable_new_game_receipt := receipt_snapshot.get(
		"last_new_game_receipt",
		{}
	) as Dictionary
	_expect(
		bool(new_game_receipt.get("accepted", false))
			and int(durable_new_game_receipt.get("seed", 0)) == 917592522,
		"accepted New Game publishes one durable Seed receipt"
	)
	_expect(
		bool(pacing_receipt.get("accepted", false))
			and str(latest_receipt.get("intent_kind", "")) == "ui.pacing.set"
			and int(durable_new_game_receipt.get("seed", 0)) == 917592522,
		"later pacing receipt cannot overwrite the durable New Game Seed receipt"
	)

	for _frame in range(20):
		await process_frame
	var coach_skip := screen.find_child("CoachSkipAll", true, false) as Button
	if coach_skip != null and coach_skip.is_visible_in_tree():
		await _click_visible_button(coach_skip)
	for _frame in range(20):
		await process_frame
	_expect(not start_overlay.visible, "TEST_PRECONDITION new-game setup no longer covers the table")
	_expect(not bool(screen.get("_coach_close_fence_active")), "TEST_PRECONDITION tutorial close has settled")
	var inherited_new_game_button := screen.find_child("NewGameButton", true, false) as Button
	_expect(inherited_new_game_button != null and inherited_new_game_button.disabled
		and not inherited_new_game_button.is_visible_in_tree(),
		"active table hides the inherited header New Game bypass")
	# The production header must reach the existing owner through real pointer input.
	var header_menu := screen.get_node_or_null("RootMargin/Shell/Header/HeaderMargin/HeaderRows/HeaderPrimaryRow/CommercialMenuButton") as Button
	_expect(header_menu != null and header_menu.is_visible_in_tree(), "in-game menu button is visible on the production table")
	var pause_before := int(controller.get("_pause_open_count"))
	if header_menu != null:
		await _click_visible_button(header_menu)
	_expect(int(controller.get("_pause_open_count")) == pause_before + 1, "one header pointer click opens the pause owner exactly once")
	_expect(overlay.is_visible_in_tree(), "header pointer click presents the pause shell")
	back_button = overlay.find_child("MenuBackButton", true, false) as Button
	_expect(back_button != null and back_button.is_visible_in_tree(), "pause menu exposes its existing return-to-lobby button")
	var roots_before := int(controller.get("_root_open_count"))
	if back_button != null and back_button.is_visible_in_tree():
		await _click_visible_button(back_button)
	_expect(int(controller.get("_root_open_count")) == roots_before + 1, "one pause return pointer click opens root exactly once")
	root_snapshot = overlay.call("debug_snapshot") as Dictionary
	_expect(bool(root_snapshot.get("root_table_menu", false)), "pause return selects the real root lobby")
	_expect(int(controller.get("_v075_pause_depth")) == 1, "pause to root retains one pause level")
	_expect(int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 0, "root keeps the active table paused")
	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	var active_new_game_button := root_lobby.call("get_action_button", "new_run") as Button if root_lobby != null else null
	_expect(active_new_game_button != null and active_new_game_button.is_visible_in_tree() and active_new_game_button.disabled,
		"active root lobby disables New Game while Continue remains available")
	var active_debug := flow.call("debug_snapshot") as Dictionary
	var active_runtime := active_debug.get("runtime", {}) as Dictionary
	var active_match_id := str(active_runtime.get("match_id", ""))
	if active_new_game_button != null:
		active_new_game_button.pressed.emit()
	await process_frame
	active_debug = flow.call("debug_snapshot") as Dictionary
	active_runtime = active_debug.get("runtime", {}) as Dictionary
	_expect(current_scene == application and overlay.is_visible_in_tree()
		and not start_overlay.visible
		and str(active_runtime.get("match_id", "")) == active_match_id,
		"even a forced active New Game signal cannot replace or reopen the current match")
	var active_rules_button := root_lobby.call("get_action_button", "rules") as Button if root_lobby != null else null
	if active_rules_button != null and active_rules_button.is_visible_in_tree():
		await _click_visible_button(active_rules_button)
	var active_quick_setup := overlay.find_child("MenuQuickNavSetupButton", true, false) as Button
	_expect(active_quick_setup != null and active_quick_setup.is_visible_in_tree()
		and active_quick_setup.disabled,
		"active subpage disables its inherited quick New Game navigation")
	back_button = overlay.find_child("MenuBackButton", true, false) as Button
	if back_button != null and back_button.is_visible_in_tree():
		await _click_visible_button(back_button)
	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	var continue_button := root_lobby.call("get_action_button", "continue") as Button if root_lobby != null else null
	_expect(continue_button != null and continue_button.is_visible_in_tree() and not continue_button.disabled, "live table exposes a reachable continue action")
	var closes_before := int(controller.get("_close_count"))
	if continue_button != null and not continue_button.disabled:
		await _click_visible_button(continue_button)
	for _frame in range(2):
		await process_frame
	_expect(int(controller.get("_close_count")) == closes_before + 1, "continue closes the shell exactly once")
	_expect(not overlay.visible and int(controller.get("_v075_pause_depth")) == 0, "continue returns to the table and releases the one pause")
	_expect(int((flow.call("pacing_snapshot") as Dictionary).get("effective_multiplier", -1)) == 1, "continue restores the tutorial's prior one-times pace")
	# A completed match remains visible through its settlement screen, but the
	# root lobby must not offer a live-table continuation afterward.
	var completed := flow.call("submit_intent", {
		"intent_id": "test.menu.terminal.accelerate.001",
		"intent_kind": "sample.accelerate",
		"parameters": {"max_steps": 4000},
	}) as Dictionary
	var terminal_snapshot := flow.call("local_snapshot") as Dictionary
	_expect(
		bool(completed.get("accepted", false))
			and str(terminal_snapshot.get("phase", "")) == "settled",
		"production match reaches terminal state before testing lobby continuation"
	)
	var settlement_close := screen.find_child("SettlementClose", true, false) as Button
	var settlement_deadline := Time.get_ticks_msec() + 120000
	while (
		settlement_close != null
		and not settlement_close.is_visible_in_tree()
		and Time.get_ticks_msec() < settlement_deadline
	):
		await process_frame
	_expect(
		settlement_close != null and settlement_close.is_visible_in_tree(),
		"terminal result is visible before returning to the lobby"
	)
	if settlement_close != null and settlement_close.is_visible_in_tree():
		await _click_visible_button(settlement_close)
	var questionnaire_skip := screen.find_child("QuestionnaireSkip", true, false) as Button
	if questionnaire_skip != null and questionnaire_skip.is_visible_in_tree():
		await _click_visible_button(questionnaire_skip)
	if header_menu != null and header_menu.is_visible_in_tree():
		await _click_visible_button(header_menu)
	back_button = overlay.find_child("MenuBackButton", true, false) as Button
	if back_button != null and back_button.is_visible_in_tree():
		await _click_visible_button(back_button)
	root_lobby = overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	continue_button = root_lobby.call("get_action_button", "continue") as Button if root_lobby != null else null
	_expect(
		continue_button != null and continue_button.disabled
			and continue_button.text == "暂无牌桌",
		"settled production match disables Continue in the real root lobby"
	)
	var settled_debug := flow.call("debug_snapshot") as Dictionary
	var settled_runtime := settled_debug.get("runtime", {}) as Dictionary
	var first_match_id := str(settled_runtime.get("match_id", ""))
	_expect(
		not first_match_id.is_empty()
			and int(settled_runtime.get("final_settlement_count", -1)) == 1
			and int(settled_runtime.get("final_settlement_presentation_count", -1)) == 1
			and int(settled_runtime.get("duplicate_settlement_count", -1)) == 0,
		"first run settles once before starting a second run"
	)
	var first_scene_id := application.get_instance_id()
	var first_scene_weak: WeakRef = weakref(application)
	new_game_button = root_lobby.call("get_action_button", "new_run") as Button
	_expect(new_game_button != null and new_game_button.is_visible_in_tree(),
		"settled lobby exposes its existing New Game action")
	if new_game_button != null:
		await _click_visible_button(new_game_button)
	var restart_deadline := Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < restart_deadline:
		if current_scene != null and current_scene.get_instance_id() != first_scene_id:
			break
		await process_frame
	var fresh_application := current_scene
	_expect(fresh_application != null and fresh_application.get_instance_id() != first_scene_id,
		"one settled lobby pointer click replaces the old Main scene")
	if fresh_application == null or fresh_application.get_instance_id() == first_scene_id:
		_finish()
		return
	await process_frame
	_expect(first_scene_weak.get_ref() == null,
		"SceneTree releases the completed Main instead of keeping two runtimes")
	var main_count := 0
	for child in root.get_children():
		if child.name == "Main":
			main_count += 1
	_expect(main_count == 1, "only one Main scene exists after restart")
	var fresh_flow := fresh_application.get_node_or_null("V075RuntimeComposition") as Node
	var fresh_menu := fresh_application.get_node_or_null(
		"CommercialMenuLifecycleApplicationFlowController"
	) as Node
	var fresh_screen := fresh_application.get_node_or_null("V075GameScreen") as Control
	_expect(fresh_flow != null and fresh_menu != null and fresh_screen != null,
		"fresh Main owns one Flow, menu controller and game screen")
	if fresh_flow == null or fresh_menu == null or fresh_screen == null:
		_finish()
		return
	var fresh_overlay := fresh_application.get_node_or_null(
		"V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay"
	) as Control
	var fresh_setup := fresh_screen.get_node_or_null("OverlayLayer/StartOverlay") as Control
	var fresh_seed := fresh_screen.find_child("SeedInput", true, false) as LineEdit
	for _frame in range(4):
		await process_frame
	_expect(fresh_overlay != null and not fresh_overlay.visible
			and fresh_setup != null and fresh_setup.is_visible_in_tree()
			and fresh_seed != null and fresh_seed.has_focus(),
		"fresh Main opens the existing visible New Game setup with Seed focus")
	var fresh_debug := fresh_flow.call("debug_snapshot") as Dictionary
	var fresh_runtime := fresh_debug.get("runtime", {}) as Dictionary
	_expect(
		str(fresh_runtime.get("match_id", "?")) == ""
			and str(fresh_runtime.get("phase", "?")) == "idle"
			and int(fresh_runtime.get("player_count", -1)) == 0
			and int(fresh_runtime.get("final_settlement_count", -1)) == 0
			and int(fresh_runtime.get("final_settlement_presentation_count", -1)) == 0
			and int(fresh_runtime.get("duplicate_settlement_count", -1)) == 0
			and int(fresh_debug.get("new_game_publication_count", -1)) == 0
			and (fresh_debug.get("last_new_game_receipt", {}) as Dictionary).is_empty(),
		"second setup has no prior match, players, settlement or publication"
	)
	var second_seed := 917592523
	if fresh_seed != null:
		fresh_seed.text = str(second_seed)
	var start_configured := fresh_screen.find_child(
		"StartConfiguredButton", true, false
	) as Button
	_expect(start_configured != null and start_configured.is_visible_in_tree(),
		"second setup exposes its existing configured Start button")
	if start_configured != null:
		await _click_visible_button(start_configured)
	var second_deadline := Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < second_deadline:
		fresh_debug = fresh_flow.call("debug_snapshot") as Dictionary
		if int(fresh_debug.get("new_game_publication_count", 0)) == 1:
			break
		await process_frame
	fresh_runtime = fresh_debug.get("runtime", {}) as Dictionary
	var second_receipt := fresh_debug.get("last_new_game_receipt", {}) as Dictionary
	_expect(
		int(second_receipt.get("seed", -1)) == second_seed
			and not str(second_receipt.get("match_id", "")).is_empty()
			and str(second_receipt.get("match_id", "")) != first_match_id
			and str(fresh_runtime.get("match_id", "")) == str(second_receipt.get("match_id", ""))
			and int(fresh_runtime.get("player_count", 0)) >= 3
			and int(fresh_debug.get("new_game_publication_count", -1)) == 1
			and int(fresh_runtime.get("final_settlement_count", -1)) == 0,
		"real Start pointer opens exactly one independent second match"
	)

	var failed_owner := fresh_flow.get_node_or_null("V075RuntimeOwner") as Node
	_expect(failed_owner != null, "second run exposes its existing runtime fault owner")
	if failed_owner == null:
		current_scene = null
		fresh_application.queue_free()
		await process_frame
		_finish()
		return
	# Warm the public snapshot cache before a real owner fault signal.
	fresh_flow.call("local_snapshot")
	var fault := failed_owner.call("_fail", "test_injected_runtime_fault", {}) as Dictionary
	var failed_local := fresh_flow.call("local_snapshot") as Dictionary
	_expect(not bool(fault.get("accepted", true))
		and str(failed_owner.call("phase")) == "failed"
		and str(failed_local.get("phase", "")) == "failed",
		"runtime fault invalidates the cached public phase before menu routing")
	if str(failed_local.get("phase", "")) != "failed":
		current_scene = null
		fresh_application.queue_free()
		await process_frame
		_finish()
		return
	var failed_menu_opened := bool(fresh_menu.call("open_root_menu"))
	await process_frame
	var failed_lobby := fresh_overlay.find_child("MainMenuPlanetLobbyPanel", true, false) as Control
	var failed_continue := failed_lobby.call("get_action_button", "continue") as Button if failed_lobby != null else null
	var failed_new_game := failed_lobby.call("get_action_button", "new_run") as Button if failed_lobby != null else null
	_expect(failed_menu_opened and failed_continue != null and failed_continue.disabled
		and failed_new_game != null and failed_new_game.is_visible_in_tree()
		and not failed_new_game.disabled,
		"failed root lobby disables Continue and exposes New Game")
	var failed_scene_id := fresh_application.get_instance_id()
	var failed_scene_weak: WeakRef = weakref(fresh_application)
	if failed_new_game != null and not failed_new_game.disabled:
		await _click_visible_button(failed_new_game)
	var failed_restart_deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < failed_restart_deadline:
		if current_scene != null and current_scene.get_instance_id() != failed_scene_id:
			break
		await process_frame
	var final_application := current_scene
	_expect(final_application != null and final_application.get_instance_id() != failed_scene_id,
		"failed lobby pointer click replaces the faulted Main once")
	if final_application == null or final_application.get_instance_id() == failed_scene_id:
		current_scene = null
		fresh_application.queue_free()
		await process_frame
		_finish()
		return
	await process_frame
	_expect(failed_scene_weak.get_ref() == null, "faulted Main is released after restart")
	var final_main_count := 0
	for child in root.get_children():
		if child.name == "Main":
			final_main_count += 1
	_expect(final_main_count == 1, "failed restart leaves exactly one Main scene")
	var final_flow := final_application.get_node_or_null("V075RuntimeComposition") as Node
	var final_screen := final_application.get_node_or_null("V075GameScreen") as Control
	var final_overlay := final_application.get_node_or_null(
		"V075GameScreen/OverlayLayer/CommercialShellSurfaceLayer/MenuModalOverlay"
	) as Control
	var final_setup := final_screen.get_node_or_null("OverlayLayer/StartOverlay") as Control if final_screen != null else null
	var final_local: Dictionary = final_flow.call("local_snapshot") as Dictionary if final_flow != null else {}
	_expect(final_flow != null and final_screen != null
		and final_overlay != null and not final_overlay.visible
		and final_setup != null and final_setup.is_visible_in_tree()
		and str(final_flow.call("runtime_phase")) == "idle"
		and final_local.is_empty(),
		"failed restart opens the existing idle setup without the prior match")
	var prepublication_owner := final_flow.get_node_or_null("V075RuntimeOwner") as Node
	_expect(prepublication_owner != null, "fresh idle Main exposes its runtime owner")
	if prepublication_owner == null:
		current_scene = null
		final_application.queue_free()
		await process_frame
		_finish()
		return
	var prepublication_local := final_flow.call("local_snapshot") as Dictionary
	_expect(prepublication_local.is_empty() and str(final_flow.call("runtime_phase")) == "idle",
		"an unpublished idle run has no local player projection")
	var prepublication_fault := prepublication_owner.call(
		"_fail", "test_prepublication_runtime_fault", {}
	) as Dictionary
	_expect(not bool(prepublication_fault.get("accepted", true))
		and str(final_flow.call("runtime_phase")) == "failed"
		and (final_flow.call("local_snapshot") as Dictionary).is_empty(),
		"read-only runtime phase exposes failure even without any player projection")
	var final_menu := final_application.get_node_or_null(
		"CommercialMenuLifecycleApplicationFlowController"
	) as Node
	var prepublication_menu_opened := bool(final_menu.call("open_root_menu")) if final_menu != null else false
	await process_frame
	var prepublication_lobby := final_overlay.find_child(
		"MainMenuPlanetLobbyPanel", true, false
	) as Control
	var prepublication_new_game := prepublication_lobby.call(
		"get_action_button", "new_run"
	) as Button if prepublication_lobby != null else null
	_expect(prepublication_menu_opened and prepublication_new_game != null
		and prepublication_new_game.is_visible_in_tree()
		and not prepublication_new_game.disabled,
		"unpublished failed run can use the existing New Game menu action")
	var prepublication_scene_id := final_application.get_instance_id()
	var prepublication_scene_weak: WeakRef = weakref(final_application)
	if prepublication_new_game != null and not prepublication_new_game.disabled:
		await _click_visible_button(prepublication_new_game)
	var prepublication_deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < prepublication_deadline:
		if current_scene != null and current_scene.get_instance_id() != prepublication_scene_id:
			break
		await process_frame
	var recovered_application := current_scene
	_expect(recovered_application != null
		and recovered_application.get_instance_id() != prepublication_scene_id,
		"unpublished failed run replaces Main from the real menu pointer")
	if recovered_application == null or recovered_application.get_instance_id() == prepublication_scene_id:
		current_scene = null
		final_application.queue_free()
		await process_frame
		_finish()
		return
	await process_frame
	_expect(prepublication_scene_weak.get_ref() == null,
		"unpublished failed Main is released")
	var recovered_flow := recovered_application.get_node_or_null("V075RuntimeComposition") as Node
	var recovered_screen := recovered_application.get_node_or_null("V075GameScreen") as Control
	var recovered_setup := recovered_screen.get_node_or_null("OverlayLayer/StartOverlay") as Control if recovered_screen != null else null
	_expect(recovered_flow != null and recovered_setup != null
		and recovered_setup.is_visible_in_tree()
		and str(recovered_flow.call("runtime_phase")) == "idle"
		and (recovered_flow.call("local_snapshot") as Dictionary).is_empty(),
		"unpublished fault returns to an isolated idle New Game setup")
	current_scene = null
	recovered_application.queue_free()
	await process_frame
	await process_frame
	_finish()


func _click_visible_button(button: Button) -> void:
	if not button.is_visible_in_tree() or button.disabled:
		_expect(false, "pointer target must be visible and enabled")
		return
	for _frame in range(3):
		await process_frame
	var point := button.get_global_rect().get_center()
	if not root.get_visible_rect().has_point(point):
		_expect(false, "TEST_PRECONDITION pointer target is inside the viewport")
		return
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	root.push_input(move, true)
	await process_frame
	var hovered := root.gui_get_hovered_control()
	if hovered != button and not (hovered != null and button.is_ancestor_of(hovered)):
		_expect(false, "TEST_PRECONDITION pointer target is not occluded: " + str(button.get_path()) + " hovered=" + str(hovered.get_path() if hovered != null else NodePath()))
		return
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


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		return
	_failures.append(message)
	push_error(message)


func _finish() -> void:
	print((
		"V076_COMMERCIAL_SHELL_REACHABILITY_TEST|status=%s|passed=%d|total=%d|failures=%s"
	) % [
		"PASS" if _failures.is_empty() else "FAIL",
		_checks - _failures.size(),
		_checks,
		JSON.stringify(_failures),
	])
	quit(0 if _failures.is_empty() else 1)
