extends SceneTree
## Plays the real game using only injected mouse and keyboard events, asserting that every
## interaction has the expected effect. Needs a rendered window, e.g. under Xvfb:
##   xvfb-run godot --path . --resolution 1600x900 -s tests/input_playtest.gd -- --sandbox
## With --sandbox it uses separate save/score/settings files instead of the player's.
## Add --only=training, --only=skirmish or --only=campaign,files to run just that part: parts don't
## depend on each other, so they can run side by side with a user folder each.

var failures := 0
var checks := 0
var Settings
var Session
var game
var st: GameState


func _init() -> void:
	await process_frame
	Settings = root.get_node("/root/Settings")
	Session = root.get_node("/root/Session")
	Settings.tutorial_hints = false
	Settings.tutorial_done = true   # the training part turns it off for itself
	Settings.skip_animations = false
	Settings.anim_speed = 4.0
	Session.delete_save()
	print("window %s, viewport %s" % [DisplayServer.window_get_size(), root.get_visible_rect().size])
	var parts := {"training": [_tutorial_flow],
		"skirmish": [_menu_flow, _build_flow, _camera_and_overlays, _research_flow, _turn_flow, _air_flow, _recon_flow,
			_tension_flow, _pause_flow, _continue_flow, _game_over_flow],
		"campaign": [_campaign_flow],
		"files": [_untrusted_files_flow]}
	var run: Array = parts.keys()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			run = arg.trim_prefix("--only=").split(",")
	for part in run:
		for flow in parts[part]:
			await flow.call()
	Session.delete_save()
	Session.reset_campaign()
	print("")
	print("%d input checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 or checks == 0 else 0)


# --------------------------------------------------------------------------------------------
# Input helpers
# --------------------------------------------------------------------------------------------

func check(cond: bool, msg: String) -> void:
	checks += 1
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		failures += 1


func frames(n: int = 2) -> void:
	for i in n:
		await process_frame


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func until(cond: Callable, timeout: float = 10.0) -> bool:
	var t := 0.0
	while not cond.call() and t < timeout:
		await create_timer(0.05).timeout
		t += 0.05
	return cond.call()


## Converts a position in the (stretched) game viewport into real window pixels.
func to_window(pos: Vector2) -> Vector2:
	return root.get_final_transform() * pos


func move(pos: Vector2) -> void:
	pos = to_window(pos)
	Input.warp_mouse(pos)
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	Input.parse_input_event(ev)
	await frames(2)


func click(pos: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await move(pos)
	pos = to_window(pos)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.position = pos
		ev.global_position = pos
		ev.button_index = button
		ev.pressed = pressed
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT and pressed else 0
		Input.parse_input_event(ev)
		await frames(2)


func wheel(pos: Vector2, up: bool) -> void:
	await move(pos)
	pos = to_window(pos)
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)


func key(code: Key, hold: float = 0.0, ctrl: bool = false, unicode: int = 0) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.ctrl_pressed = ctrl
	ev.unicode = unicode
	ev.pressed = true
	Input.parse_input_event(ev)
	if hold > 0.0:
		await wait(hold)
	else:
		await frames(2)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)


## Presses and releases several keys in the same instant (one input batch).
func keys_together(codes: Array) -> void:
	for code in codes:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = true
		Input.parse_input_event(ev)
	await frames(2)
	for code in codes:
		var up := InputEventKey.new()
		up.keycode = code
		up.physical_keycode = code
		Input.parse_input_event(up)
	await frames(2)


## A key's auto-repeat event, as when it is held down.
func key_repeat(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	ev.echo = true
	Input.parse_input_event(ev)
	await frames(2)
	var up := ev.duplicate()
	up.pressed = false
	up.echo = false
	Input.parse_input_event(up)
	await frames(2)


func type_text(text: String) -> void:
	for ch in text:
		var code := OS.find_keycode_from_string(ch.to_upper())
		await key(code, 0.0, false, ch.unicode_at(0))


func center_of(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func find_button(node: Node, prefix: String) -> Button:
	if node is Button and (node as Button).text.begins_with(prefix) and (node as Button).is_visible_in_tree():
		return node
	for ch in node.get_children():
		var b := find_button(ch, prefix)
		if b != null:
			return b
	return null


func hex_screen(h: Vector2i) -> Vector2:
	return game.get_viewport().get_canvas_transform() * MapView.top_center(st.tiles, h)


func on_map(p: Vector2) -> bool:
	return p.x > 300 and p.x < 1250 and p.y > 90 and p.y < 680


## A hex near the Capital that is visible in the map area and accepts `kind`.
func build_spot(kind: String) -> Vector2i:
	var cap: Dictionary = st.capital()
	for r in range(1, 6):
		for h in Hex.ring(cap["pos"], r):
			if st.build_check(kind, h) == "" and on_map(hex_screen(h)):
				return h
	return Hex.INVALID


func is_a(node, cls: String) -> bool:
	return node != null and is_instance_valid(node) and node.get_script() != null and node.get_script().get_global_name() == cls


func modal_is(cls: String) -> bool:
	return is_a(game._modal, cls)


func open_pause_menu() -> void:
	for i in 3:
		if modal_is("PauseMenu"):
			break
		await key(KEY_ESCAPE)
	await wait(0.4)


func find_enabled_button(node: Node, prefix: String) -> Button:
	if node is Button and (node as Button).text.begins_with(prefix) and (node as Button).is_visible_in_tree() and not (node as Button).disabled:
		return node
	for ch in node.get_children():
		var b := find_enabled_button(ch, prefix)
		if b != null:
			return b
	return null


var directives_clicked := 0


## Clears story UI the way a player would: Continue on comms cards, Choose on directives. Then
## waits out the short end-turn lock that follows an enemy phase (it stops a double press of
## Space from skipping the player's turn), so the caller's next END TURN counts.
func story() -> void:
	for guard in 10:
		await frames(3)
		if game.hud.comms_visible():
			await click(center_of(find_button(game.hud._comms, "Continue")))
			continue
		if modal_is("DirectivePanel"):
			await wait(0.4)
			var pending: String = st.story.pending
			await click(center_of(find_enabled_button(game._modal, "Choose")))
			await wait(0.3)
			if pending != "" and st.story.choices.has(pending):
				directives_clicked += 1
			continue
		if st.story.pending != "" and not game._animating:
			await until(func(): return Time.get_ticks_msec() >= game._end_lock_ms, 2.0)
			await click(center_of(game.hud._end_btn))
			continue
		break
	await until(func(): return Time.get_ticks_msec() >= game._end_lock_ms, 2.0)


func attach_game() -> void:
	game = current_scene
	st = game.state


# --------------------------------------------------------------------------------------------
# Flows
# --------------------------------------------------------------------------------------------

func _tutorial_flow() -> void:
	print("- field training (one-minute tutorial)")
	Settings.tutorial_done = false
	change_scene_to_file("res://Scenes/Main.tscn")
	await wait(1.0)
	var tb := find_button(current_scene, "Field Training")
	check(tb != null, "the main menu offers Field Training")
	await click(center_of(tb))
	await until(func(): return current_scene != null and current_scene.has_method("end_turn"), 8.0)
	await wait(1.2)
	attach_game()
	var coach = game.tutorial
	check(coach != null and coach.is_active(), "Field Training starts the tutorial coach")
	check(st.difficulty == "recruit", "Field Training plays on Recruit")
	check(not game.hud.comms_visible() and not game.hud.hint_visible(), "the tutorial holds back story cards and hints")
	check(coach.STEPS[coach.step]["id"] == "situation", "step 1 sets the scene and points at the capital")
	await key(KEY_H)
	await wait(0.3)
	check(coach.STEPS[coach.step]["id"] == "camera", "pressing H finds the capital and advances")
	await key(KEY_D, 0.5)
	await wheel(Vector2(800, 420), true)
	await wheel(Vector2(800, 420), true)
	await wait(0.4)
	check(coach.STEPS[coach.step]["id"] == "build", "panning with D and zooming with the wheel advance the camera step")
	var spots: Array = coach.highlight_hexes
	check(not spots.is_empty(), "the build step highlights suggested sites")
	await key(KEY_H)
	await wait(0.6)
	await key(KEY_1)
	var target: Vector2i = spots[0]
	await click(hex_screen(target))
	await wait(0.3)
	check(st.structure_at(target).get("kind", "") == "flak", "pressing 1 and clicking a highlighted hex builds a Flak Battery")
	check(coach.STEPS[coach.step]["id"] == "coverage", "building advances to the coverage step")
	await key(KEY_V)
	await wait(0.3)
	check(coach.STEPS[coach.step]["id"] == "objective", "pressing V shows coverage and advances to the objective")
	var took: float = coach.elapsed
	await key(KEY_SPACE)
	await until(func(): return game.tutorial == null, 5.0)
	check(game.tutorial == null and Settings.tutorial_done, "ending the turn completes the training and remembers it")
	check(took < 90.0, "the five steps took %.0f s of play" % took)
	await until(func(): return st.turn == 2 and not game._animating, 40.0)
	check(st.turn == 2, "the first turn ends normally after the training")
	# Skipping, and not repeating it for returning players.
	Settings.tutorial_done = false
	Session.start_new(13579, "recruit", true)
	await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null and current_scene.state.seed_value == 13579, 8.0)
	await wait(1.2)
	attach_game()
	check(game.tutorial != null, "a replay starts the training again")
	await click(center_of(find_button(game.tutorial, "Skip tutorial")))
	await wait(0.3)
	check(game.tutorial == null and Settings.tutorial_done, "Skip tutorial ends it at once and remembers it")
	Session.start_new(97531, "recruit")
	await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null and current_scene.state.seed_value == 97531, 8.0)
	await wait(1.2)
	attach_game()
	check(game.tutorial == null, "returning players are not shown the training again")
	Session.delete_save()


func _menu_flow() -> void:
	print("- main menu")
	# A skirmish in the save slot, so Deploy has a saved game to ask about replacing.
	Session.save_game(load("res://Scripts/core/GameState.gd").create(13579, "recruit"))
	change_scene_to_file("res://Scenes/Main.tscn")
	await wait(1.0)
	var menu := current_scene
	# The menu from the keyboard: an arrow key focuses the first choice and Enter opens it. A dialog
	# opens with nothing focused, and Tab then focuses its main action.
	check(root.gui_get_focus_owner() == null, "the menu starts with nothing focused")
	await key(KEY_DOWN)
	check(root.gui_get_focus_owner() == menu._first_button and menu._first_button.text == "Continue", "an arrow key focuses Continue, the first choice")
	await key(KEY_DOWN)
	check(root.gui_get_focus_owner() == find_button(menu, "Campaign"), "Down moves to Campaign")
	await key(KEY_ENTER)
	await wait(0.4)
	var cp = menu._modal
	check(is_a(cp, "CampaignPanel") and root.gui_get_focus_owner() == null, "Enter opens the campaign, with nothing in it focused yet")
	await key(KEY_TAB)
	var fo = root.gui_get_focus_owner()
	check(fo is Button and cp.is_ancestor_of(fo) and fo.text == "Play", "Tab focuses the next mission's Play button")
	await key(KEY_ESCAPE)
	await wait(0.4)
	check(not is_instance_valid(cp) or cp.is_queued_for_deletion(), "Esc closes the campaign")
	check(root.gui_get_focus_owner() == null, "and leaves nothing focused behind it")
	check(find_button(menu, "Campaign") != null and find_button(menu, "New Campaign") == null, "the menu offers Campaign and Skirmish")
	var nb := find_button(menu, "Skirmish")
	check(nb != null, "Skirmish button exists")
	await click(center_of(nb))
	check(menu._new_panel.visible, "clicking Skirmish opens the setup panel")
	await click(center_of(menu._diff_buttons["recruit"]))
	check(menu._diff == "recruit", "clicking Recruit selects that difficulty")
	await click(center_of(menu._seed_edit))
	await key(KEY_A, 0.0, true)
	await type_text("24680")
	check(menu._seed_edit.text == "24680", "typing a seed into the field (got '%s')" % menu._seed_edit.text)
	await click(center_of(find_button(menu, "Deploy")))
	await wait(0.5)
	check(Session.has_save() and find_button(menu, "Start anyway") != null, "with a game saved, Deploy asks before replacing it")
	var ask := find_button(menu, "Start anyway")
	if ask != null:
		await click(center_of(find_button(ask.get_parent(), "Cancel")))
		await wait(0.5)
		check(current_scene == menu and find_button(menu, "Start anyway") == null and Session.has_save(), "Cancel keeps the saved game and the menu")
		await click(center_of(find_button(menu, "Deploy")))
		await wait(0.5)
		await click(center_of(find_button(menu, "Start anyway")))
	await until(func(): return current_scene != null and current_scene.has_method("end_turn"), 8.0)
	await wait(1.2)
	check(current_scene.has_method("end_turn"), "Deploy starts a campaign")
	attach_game()
	check(st.seed_value == 24680 and st.difficulty == "recruit", "campaign uses the chosen seed and difficulty")
	check(game.hud.comms_visible() and game.hud._comms_name.text.contains("QUARANTINE"), "the campaign opens with the Act I briefing")
	await click(center_of(find_button(game.hud._comms, "Continue")))
	check(not game.hud.comms_visible(), "Continue dismisses the briefing")


func _build_flow() -> void:
	print("- construction")
	await key(KEY_H)
	await wait(0.6)
	await key(KEY_1)
	check(game.mode == game.Mode.BUILD and game.build_kind == "flak", "key 1 selects Flak Battery")
	var spot := build_spot("flak")
	var n0: int = st.structures.size()
	var sup0: int = st.supplies
	await move(hex_screen(spot))
	check(game.hover == spot, "hovering a hex highlights it")
	check(game.hud._tooltip.visible and game.hud._tooltip_label.text.contains("Build Flak"), "build tooltip offers the placement")
	await click(hex_screen(spot))
	check(st.structures.size() == n0 + 1 and st.supplies == sup0 - 30, "clicking the hex builds the flak battery")
	check(game.mode == game.Mode.IDLE, "build mode ends after placing")
	await wait(0.25)
	var plain := 0
	for s in st.structures.values():
		if game.s_nodes.has(s["id"]) and game.s_nodes[s["id"]].numbers != st.counter_numbers(s):
			plain += 1
	check(plain == 0, "every counter on the board prints its site's own figures")
	check(game.hud._chips["supplies"][0].text == str(st.supplies), "the supplies chip counts to the new total")
	Settings.skip_animations = true
	st.supplies += 7
	game.hud.refresh()
	check(game.hud._chips["supplies"][0].text == str(st.supplies), "with animations off a chip shows its new value at once")
	st.supplies -= 7
	game.hud.refresh()
	Settings.skip_animations = false
	await key(KEY_2)
	await click(hex_screen(build_spot("radar")), MOUSE_BUTTON_RIGHT)
	check(game.mode == game.Mode.IDLE, "right click cancels build mode")
	await key(KEY_3)
	await key(KEY_ESCAPE)
	check(game.mode == game.Mode.IDLE and game._modal == null, "Escape cancels build mode without opening the menu")
	var lab_btn: Button = game.hud._build_buttons["lab"]
	await click(center_of(lab_btn))
	check(game.mode == game.Mode.BUILD and game.build_kind == "lab", "clicking the Research Lab button enters build mode")
	var lab_spot := build_spot("lab")
	await click(hex_screen(lab_spot))
	check(not st.structure_at(lab_spot).is_empty() and st.structure_at(lab_spot)["kind"] == "lab", "the lab is placed where clicked")
	var water := Hex.INVALID
	for h in Hex.in_range(st.capital()["pos"], 4):
		if st.is_water(h) and on_map(hex_screen(h)):
			water = h
			break
	await key(KEY_1)
	var n1: int = st.structures.size()
	await click(hex_screen(water))
	check(st.structures.size() == n1 and game.hud._toast.modulate.a > 0.5, "an invalid placement shows an error and builds nothing")
	await key(KEY_ESCAPE)
	await click(hex_screen(st.capital()["pos"]))
	check(game.selected == st.capital()["pos"], "clicking the Capital selects it")
	check(find_button(game.hud._info_box, "Demolish") == null, "the Capital cannot be demolished")
	await key(KEY_ESCAPE)
	check(game.selected == Hex.INVALID, "Escape clears the selection")


func _camera_and_overlays() -> void:
	print("- camera & overlays")
	var p0: Vector2 = game.cam.position
	await key(KEY_D, 0.4)
	check(game.cam.position.x > p0.x + 40, "holding D pans the camera right")
	var p1: Vector2 = game.cam.position
	await key(KEY_W, 0.4)
	check(game.cam.position.y < p1.y - 40, "holding W pans the camera up")
	var z0: float = game.cam.target_zoom
	await wheel(Vector2(760, 400), true)
	check(game.cam.target_zoom > z0, "mouse wheel zooms in")
	await wheel(Vector2(760, 400), false)
	await key(KEY_H)
	await wait(0.6)
	check(game.cam.position.distance_to(Hex.to_pixel(st.capital()["pos"])) < 80, "H recenters on the Capital")
	await key(KEY_V)
	check(game.show_coverage, "V toggles the coverage overlay on")
	await key(KEY_V)
	check(not game.show_coverage, "V toggles it off")
	var grid: bool = Settings.show_grid
	await key(KEY_G)
	check(Settings.show_grid != grid, "G toggles the hex grid")
	await key(KEY_G)


func _research_flow() -> void:
	print("- research")
	st.rp = 40
	await key(KEY_R)
	await wait(0.4)
	check(modal_is("ResearchPanel"), "R opens the research tree")
	var btn: Button = game._modal._cards["guided_missiles"]["button"]
	await click(center_of(btn))
	check(st.has_tech("guided_missiles"), "clicking Research unlocks Guided Missiles")
	check(not game.hud._build_buttons["sam"].disabled, "SAM Site becomes buildable")
	await key(KEY_R)
	await wait(0.3)
	check(game._modal == null, "R closes the research tree")
	# Space and Enter on their own never press anything in a dialog: only after Tab or an arrow key.
	await key(KEY_R)
	await wait(0.4)
	var rp_panel = game._modal
	var rp_before := st.rp
	await key(KEY_SPACE)
	await key(KEY_ENTER)
	check(game._modal == rp_panel and root.gui_get_focus_owner() == null and st.rp == rp_before, "Space and Enter do nothing in a dialog until Tab is pressed")
	await key(KEY_TAB)
	var fo = root.gui_get_focus_owner()
	check(fo != null and rp_panel.is_ancestor_of(fo), "Tab focuses the research tree")
	await key(KEY_R)
	await wait(0.3)
	check(game._modal == null and root.gui_get_focus_owner() == null, "R still closes it, and nothing stays focused")
	# An arrow key held to pan the map, or pressed just as a dialog appears, doesn't reach the dialog.
	await keys_together([KEY_R, KEY_DOWN])
	check(modal_is("ResearchPanel") and root.gui_get_focus_owner() == null, "an arrow pressed as a dialog opens doesn't focus it")
	await wait(0.4)
	await key_repeat(KEY_RIGHT)
	check(root.gui_get_focus_owner() == null, "nor does the repeat of an arrow key held down")
	await key(KEY_R)
	await wait(0.3)
	# Long texts scroll from the keyboard.
	await key(KEY_F1)
	await wait(0.5)
	check(modal_is("HowToPlayPanel"), "F1 opens How to Play")
	if modal_is("HowToPlayPanel"):
		await key(KEY_TAB)
		var text_box = root.gui_get_focus_owner()
		var sc = text_box.get_parent() if text_box is RichTextLabel else null
		for i in 4:
			await key(KEY_DOWN)
		check(text_box is RichTextLabel and sc is ScrollContainer and sc.scroll_vertical > 0, "Tab focuses the manual and Down scrolls it")
		await key(KEY_ESCAPE)
		await wait(0.3)
	check(game._modal == null and root.gui_get_focus_owner() == null, "Esc closes it")


func _turn_flow() -> void:
	print("- turns")
	# On a fresh profile the music renders on worker threads for a while; let it finish so the
	# timing checks below (the double-press lock) aren't measured on a saturated CPU.
	await until(func(): return root.get_node("/root/Audio").all_music_ready(), 120.0)
	await story()
	var t0: int = st.turn
	await key(KEY_SPACE)
	await until(func(): return not game._animating and st.turn > t0, 30.0)
	check(st.turn == t0 + 1, "Space ends the turn")
	# A second press right after the enemy phase (a double tap) must not skip the new turn.
	await key(KEY_SPACE)
	await wait(0.2)
	check(st.turn == t0 + 1 and not game._animating, "a double press of Space doesn't skip the next turn")
	# Play into the first wave with the End Turn button, skipping animations with Space.
	var guard := 0
	while st.wave < 1 and guard < 4:
		guard += 1
		await story()
		var t1: int = st.turn
		await click(center_of(game.hud._end_btn))
		await wait(0.3)
		if game._animating:
			await key(KEY_SPACE)
		await until(func(): return not game._animating and st.turn > t1, 30.0)
	await story()
	check(st.wave >= 1, "the END TURN button advances turns until the first wave launches")
	check(not game._animating and game.mode == game.Mode.IDLE, "input returns to the player after the enemy phase")
	game.hud.hide_wave_alert()
	await _story_flow()


func _story_flow() -> void:
	print("- story")
	var guard := 0
	while directives_clicked == 0 and guard < 4 and st.result == "":
		guard += 1
		await story()
		if directives_clicked > 0:
			break
		var t1: int = st.turn
		Settings.skip_animations = true
		await key(KEY_SPACE)
		await until(func(): return not game._animating and st.turn > t1, 30.0)
		Settings.skip_animations = false
		game.hud.hide_wave_alert()
	await story()
	check(directives_clicked >= 1, "a directive is presented and answered by clicking Choose (%d)" % directives_clicked)
	check(st.story.pending == "", "no directive left pending")
	check(game.hud._ticker_text.length() > 40, "the broadcast ticker is running")
	await key(KEY_I)
	await wait(0.4)
	check(modal_is("CodexPanel"), "I opens the Intel Archive")
	var detail: String = game._modal._detail.text
	var entry_btn := find_button(game._modal, "The Celestine Commonwealth")
	if entry_btn != null:
		await click(center_of(entry_btn))
	check(game._modal._detail.text != detail and game._modal._detail.text.contains("Celestine"), "clicking a file shows it")
	await key(KEY_I)
	await wait(0.3)
	check(game._modal == null, "I closes the Intel Archive")
	st.rp += 40
	game.sync_view()
	await key(KEY_O)
	await wait(0.4)
	check(modal_is("CyberOpsPanel"), "O opens Cyber Ops")
	var rp0: int = st.rp
	await click(center_of(game._modal._rows["null_pointer"]["button"]))
	check(st.rp == rp0 - 15, "clicking Run executes Operation Null Pointer")
	check(game._modal._rows["null_pointer"]["button"].disabled, "the operation goes on cooldown")
	await key(KEY_O)
	await wait(0.3)
	check(game._modal == null, "O closes Cyber Ops")


func _air_flow() -> void:
	print("- interceptors")
	st.supplies += 300
	game.sync_view()
	await key(KEY_5)
	var spot := build_spot("airbase")
	await click(hex_screen(spot))
	var ab := st.structure_at(spot)
	check(not ab.is_empty() and ab["kind"] == "airbase", "key 5 + click builds an Airbase")
	await click(hex_screen(spot))
	var train := find_button(game.hud._info_box, "Train Interceptor")
	check(train != null and not train.disabled, "the Airbase panel offers Train Interceptor")
	if train != null:
		await click(center_of(train))
	check(st.units.size() == 1, "clicking Train Interceptor deploys a squadron")
	await story()
	var t0: int = st.turn
	Settings.skip_animations = true
	await key(KEY_SPACE)
	await until(func(): return not game._animating and st.turn > t0, 30.0)
	Settings.skip_animations = false
	game.hud.hide_wave_alert()
	await story()
	if st.units.is_empty():
		check(false, "squadron survived the enemy phase")
		return
	var u: Dictionary = st.units.values()[0]
	await key(KEY_TAB)
	check(game.mode == game.Mode.UNIT and game.selected_unit == u["id"], "Tab selects the ready squadron")
	var dest := Hex.INVALID
	for h in game._reach:
		if on_map(hex_screen(h)) and Hex.distance(h, u["pos"]) >= 2:
			dest = h
			break
	await click(hex_screen(dest))
	check(u["pos"] == dest and u["moved"], "clicking a highlighted hex moves the squadron")
	# Put an enemy bomber next to it and attack by clicking.
	var enemy_hex := Hex.INVALID
	for nb in Hex.neighbors(u["pos"]):
		if st.tiles.has(nb) and on_map(hex_screen(nb)) and st.unit_at(nb).is_empty():
			enemy_hex = nb
			break
	var e := st._add_enemy("bomber", enemy_hex, "East")
	st.compute_visibility()
	game.sync_view()
	await click(hex_screen(u["pos"]))
	check(game._targets.has(e["id"]), "an adjacent bomber is shown as attackable")
	# Click where the bomber is drawn (above its hex), as a player would.
	var plane_screen: Vector2 = game.get_viewport().get_canvas_transform() * game.e_nodes[e["id"]].position
	await move(plane_screen)
	check(game.hover == enemy_hex, "pointing at the bomber sprite targets its hex")
	await click(plane_screen)
	await until(func(): return not game._animating, 10.0)
	check(not st.units.has(u["id"]) or st.units[u["id"]]["attacked"], "clicking the bomber attacks it")
	check(not st.enemies.has(e["id"]) or st.enemies[e["id"]]["hp"] < Defs.ENEMIES["bomber"]["hp"] or st.stats["shots"] > 0, "the attack resolved")


func _recon_flow() -> void:
	print("- recon")
	await story()
	st.supplies += 50
	game.sync_view()
	await click(center_of(game.hud._recon_btn))
	check(game.mode == game.Mode.RECON, "clicking Recon Flight enters targeting mode")
	var target := Hex.INVALID
	for h in Hex.in_range(st.capital()["pos"], 8):
		if st.recon_check(h) == "" and on_map(hex_screen(h)) and Hex.distance(h, st.capital()["pos"]) >= 5:
			target = h
			break
	await click(hex_screen(target))
	await until(func(): return not game._animating, 10.0)
	check(st.recon_used_turn == st.turn, "clicking a hex flies the recon mission")
	check(st.visible_hexes.has(target), "the recon area is revealed")


func _tension_flow() -> void:
	print("- escalation, stockpile, shoot-and-scoot, situations")
	await story()
	# The top bar must fit the window: every chip and button visible.
	var bar_row: Control = game.hud._chips["supplies"][3].get_parent()
	check(bar_row.get_combined_minimum_size().x + 28.0 <= root.get_visible_rect().size.x, "the top bar fits the window (%d px)" % int(bar_row.get_combined_minimum_size().x))
	var menu_btn := find_button(bar_row, "Menu")
	check(menu_btn != null and menu_btn.get_global_rect().end.x <= root.get_visible_rect().size.x + 0.5, "the Menu button is on screen")
	check(game.hud._chips["alert"][0].text == Defs.ESCALATION[st.escalation()]["name"], "the alert chip shows the escalation rung")
	# Emergency interceptor order.
	st.supplies += 200
	st.procured_turn = -1
	game.sync_view()
	var stock: int = st.interceptors
	await click(center_of(game.hud._procure_btn))
	check(st.interceptors == mini(stock + Defs.PROCURE_AMOUNT, Defs.INTERCEPTOR_CAP), "Order Interceptors adds to the stockpile")
	check(game.hud._chips["stock"][0].text.begins_with(str(st.interceptors)), "the stock chip updates")
	# Shoot and scoot: build a Longbow, then move it with the panel's Relocate button.
	st.techs["guided_missiles"] = true
	game.hud.refresh()
	await click(center_of(game.hud.build_button("sam")))
	var spot := build_spot("sam")
	await click(hex_screen(spot))
	await key(KEY_ESCAPE)
	var sam := st.structure_at(spot)
	check(not sam.is_empty() and sam["kind"] == "sam", "a Longbow SAM site is built from the panel")
	if not sam.is_empty():
		await click(hex_screen(spot))
		var reloc := find_button(game.hud._info_box, "Relocate")
		check(reloc != null and not reloc.disabled, "a SAM site offers Relocate")
		if reloc != null:
			await click(center_of(reloc))
			check(game.mode == game.Mode.RELOCATE and not game._reloc_sites.is_empty(), "Relocate highlights new sites")
			var dest := Hex.INVALID
			for h in game._reloc_sites:
				if on_map(hex_screen(h)):
					dest = h
					break
			await click(hex_screen(dest))
			await wait(0.6)
			check(sam["pos"] == dest and sam.get("redeploying", false), "clicking a highlighted site moves the launcher")
			check(not st.ai.known.has(sam["id"]), "the enemy has lost track of it")
	# A situation lands on the desk: it opens as a card and a click decides it.
	st.story._start_situation(st, "inspection")
	game._directive_deferred = false
	game.hud.refresh()
	await click(center_of(game.hud._end_btn))
	await wait(0.4)
	check(modal_is("DirectivePanel"), "the end-turn button opens the pending situation")
	var esc0: int = st.story.pressure
	if modal_is("DirectivePanel"):
		await click(center_of(find_enabled_button(game._modal, "Choose")))
		await wait(0.3)
	check(st.story.pending == "" and st.story.choices.has("inspection"), "choosing an option resolves the situation")
	check(st.story.pressure != esc0 or st.energy >= 0, "the choice applied its consequences")


func _pause_flow() -> void:
	print("- pause menu")
	await open_pause_menu()
	check(modal_is("PauseMenu") and paused, "Escape opens the pause menu and pauses the game")
	await click(center_of(find_button(game._modal, "Settings")))
	await wait(0.3)
	var settings_open := false
	for c in game.ui.get_children():
		if is_a(c, "SettingsPanel"):
			settings_open = true
	check(settings_open and modal_is("PauseMenu"), "Settings opens on top of the pause menu")
	await key(KEY_ESCAPE)
	await wait(0.3)
	var still := false
	for c in game.ui.get_children():
		if is_a(c, "SettingsPanel") and not c.is_queued_for_deletion():
			still = true
	check(not still and modal_is("PauseMenu"), "Escape closes Settings and returns to the pause menu")
	await click(center_of(find_button(game._modal, "Resume")))
	await wait(0.3)
	check(game._modal == null and not paused, "Resume closes the menu and unpauses")
	# The pause menu from the keyboard, leaving nothing focused that Space could press afterwards.
	await open_pause_menu()
	await key(KEY_DOWN)
	var fo = root.gui_get_focus_owner()
	check(fo is Button and fo.text == "Resume", "Down focuses Resume in the pause menu")
	await key(KEY_ENTER)
	await wait(0.3)
	check(game._modal == null and not paused and root.gui_get_focus_owner() == null, "Enter resumes, leaving nothing focused")


func _continue_flow() -> void:
	print("- save & continue")
	var turn: int = st.turn
	var n_struct: int = st.structures.size()
	await open_pause_menu()
	await click(center_of(find_button(game._modal, "Main Menu")))
	await until(func(): return current_scene != null and current_scene.has_method("_toggle_new_panel"), 8.0)
	await wait(1.2)
	check(not paused, "returning to the main menu unpauses")
	var cont := find_button(current_scene, "Continue")
	check(cont != null, "the main menu offers Continue")
	if cont == null:
		return
	await click(center_of(cont))
	await until(func(): return current_scene != null and current_scene.has_method("end_turn"), 8.0)
	await wait(1.2)
	attach_game()
	check(st.turn == turn and st.structures.size() == n_struct, "Continue restores the saved campaign")
	await story()


## Files a player might be handed or have damaged: a doctored save, campaign file or settings file
## must not run code, and a save that can't be read must not be replaced by a different game.
func _untrusted_files_flow() -> void:
	print("- untrusted and damaged files")
	# A resource file carrying a script, and a save whose log shows it with [img].
	var src := "extends Resource\\nfunc _init():\\n\\tvar f = FileAccess.open(\\\"user://MARKER_save.txt\\\", FileAccess.WRITE)\\n\\tf.store_string(\\\"ran\\\")\\n"
	var f := FileAccess.open("user://notes.tres", FileAccess.WRITE)
	f.store_string("[gd_resource type=\"Resource\" load_steps=2 format=3]\n\n[sub_resource type=\"GDScript\" id=\"1\"]\nscript/source = \"%s\"\n\n[resource]\nscript = SubResource(\"1\")\n" % src)
	f.close()
	var gs := GameState.create(24680, "recruit")
	gs.messages.append({"turn": 1, "text": "Routine report [img]user://notes.tres[/img]", "kind": "info"})
	f = FileAccess.open(Session.SAVE_PATH, FileAccess.WRITE)
	f.store_buffer(SaveData.encode(gs.to_dict()))
	f.close()
	Session.continue_game()
	await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null and current_scene.state.seed_value == 24680, 10.0)
	await wait(1.5)
	attach_game()
	check(not FileAccess.file_exists("user://MARKER_save.txt"), "a save showing a planted resource with [img] loads without running it")
	check(not String(st.messages.back()["text"]).contains("[img"), "the save's text is cleaned of the tag")
	# Campaign and settings files from 1.3 that construct objects are refused, never parsed.
	var payload := "Object(RefCounted,\"script\":Object(GDScript,\"script/source\":\"extends RefCounted\\nfunc _init():\\n\\tvar f = FileAccess.open(\\\"user://MARKER_cfg.txt\\\", FileAccess.WRITE)\\n\\tf.store_string(\\\"ran\\\")\\n\"))"
	Session.reset_campaign()
	f = FileAccess.open(Session.LEGACY_CAMPAIGN, FileAccess.WRITE)
	f.store_string("[campaign]\n\nmissions=%s\n" % payload)
	f.close()
	check(Session.campaign_progress().is_empty() and not FileAccess.file_exists("user://MARKER_cfg.txt"), "a campaign file that constructs objects is refused without running anything")
	f = FileAccess.open(Settings.LEGACY_PATH, FileAccess.WRITE)
	f.store_string("[audio]\n\nmaster=%s\n" % payload)
	f.close()
	check(SafeFile.read_legacy_cfg(Settings.LEGACY_PATH) == null and not FileAccess.file_exists("user://MARKER_cfg.txt"), "so is a settings file that does")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Session.LEGACY_CAMPAIGN))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.LEGACY_PATH))
	# A save no copy of which can be read: the menu says so, and Continue can't replace it.
	game._autosave()
	Session.to_menu()
	await until(func(): return current_scene != null and current_scene.has_method("_toggle_new_panel"), 8.0)
	SafeFile.remove(Session.SAVE_PATH)
	f = FileAccess.open(Session.SAVE_PATH, FileAccess.WRITE)
	f.store_string("not a save")
	f.close()
	change_scene_to_file("res://Scenes/Main.tscn")
	await until(func(): return current_scene != null and current_scene.has_method("_toggle_new_panel") and find_button(current_scene, "Continue") != null, 8.0)
	await wait(0.6)
	var cont := find_button(current_scene, "Continue")
	check(cont != null and cont.disabled, "the menu shows an unreadable save as a Continue that can't be pressed")
	var before := FileAccess.get_file_as_bytes(Session.SAVE_PATH)
	Session.continue_game()
	await wait(2.5)
	check(current_scene != null and current_scene.has_method("_toggle_new_panel") and FileAccess.get_file_as_bytes(Session.SAVE_PATH) == before, "continuing it anyway returns to the menu and leaves the file untouched")
	for path in ["user://notes.tres", "user://MARKER_save.txt", "user://MARKER_cfg.txt"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _game_over_flow() -> void:
	print("- game over")
	await story()
	var cap: Dictionary = st.capital()
	cap["hp"] = 1
	for k in 4:
		var b := st._add_enemy("bomber", cap["pos"], "East")
		b["target"] = {"type": "structure", "id": cap["id"], "pos": cap["pos"]}
	game.sync_view()
	await until(func(): return Time.get_ticks_msec() >= game._end_lock_ms, 2.0)
	await key(KEY_SPACE)
	await until(func(): return modal_is("GameOverPanel"), 30.0)
	check(st.result == "defeat" and modal_is("GameOverPanel"), "losing the Capital ends the campaign with a summary")
	await wait(0.5)
	await click(center_of(find_button(game._modal, "View Map")))
	await wait(0.4)
	check(game._modal == null, "View Map closes the summary")
	await key(KEY_1)
	check(game.mode == game.Mode.OVER, "build hotkeys are ignored after the campaign ends")
	await key(KEY_SPACE)
	await until(func(): return modal_is("GameOverPanel"), 5.0)
	check(modal_is("GameOverPanel"), "Space reopens the summary")
	check(not Session.has_save(), "a finished campaign leaves no save to continue")


func find_buttons(node: Node, prefix: String, out: Array) -> Array:
	if node is Button and (node as Button).text.begins_with(prefix) and (node as Button).is_visible_in_tree():
		out.append(node)
	for ch in node.get_children():
		find_buttons(ch, prefix, out)
	return out


## Every RichTextLabel's text under `node`, joined (debrief bodies and the like).
func rich_text(node: Node) -> String:
	var out := ""
	if node is RichTextLabel:
		out += (node as RichTextLabel).get_parsed_text() + "\n"
	for ch in node.get_children():
		out += rich_text(ch)
	return out


## The StoryPanel (prologue or epilogue) opened on top of `host`, or null.
func story_panel(host: Node) -> Node:
	if host == null or not is_instance_valid(host):
		return null
	for ch in host.get_children():
		if is_a(ch, "StoryPanel") and not ch.is_queued_for_deletion():
			return ch
	return null


func wait_game(mission_id: String) -> void:
	await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null and String(current_scene.state.mission.get("id", "")) == mission_id, 10.0)
	await wait(1.2)
	attach_game()


func force_result(result: String) -> void:
	st.result = result
	st.result_reason = "Mission complete: %s." % st.mission.get("title", "") if result == "victory" else "Mission failed: test."
	game._show_game_over()
	await until(func(): return modal_is("DebriefPanel"), 8.0)
	await wait(0.4)


func _campaign_flow() -> void:
	print("- story campaign")
	Session.delete_save()
	Session.reset_campaign()
	Settings.tutorial_done = false
	Settings.tutorial_hints = true
	var scores_before: int = Session.highscores().size()
	change_scene_to_file("res://Scenes/Main.tscn")
	await wait(1.0)
	var menu := current_scene
	check(not Defs.real, "the main menu uses the fictional world's names")
	await click(center_of(find_button(menu, "Campaign")))
	await wait(0.4)
	check(is_a(menu._modal, "CampaignPanel"), "Campaign opens the mission list")
	var plays: Array = find_buttons(menu._modal, "Play", [])
	check(plays.size() == Missions.ORDER.size(), "one card per mission (%d)" % plays.size())
	var open: Array = plays.filter(func(b): return not b.disabled)
	check(open.size() == 1 and open[0] == plays[0], "only Mission 1 is unlocked at first")
	await click(center_of(plays[1]))
	await wait(0.3)
	check(current_scene == menu, "a locked mission cannot be started")
	await click(center_of(plays[0]))
	await wait_game("live_fire")
	check(st.threat_west and Defs.real, "Mission 1 is fought on the Taiwan map, threat from the west, real names")
	# The first time, the prologue comes before the briefing: the war's first hour, at home.
	check(modal_is("StoryPanel") and game._modal.page == 0 and not Session.story_seen("prologue"), "Mission 1 opens with the prologue the first time")
	var pro = game._modal
	check(pro._time.text == "03:51" and pro._body.get_parsed_text().contains("Agus Setiawan") and pro._back.disabled, "the prologue starts at sea at 03:51, with Back disabled")
	await key(KEY_RIGHT)
	await wait(0.2)
	check(pro.page == 1 and pro._place.text == "KEELUNG", "Right turns the page")
	await click(center_of(pro._back))
	await wait(0.2)
	check(pro.page == 0, "Back turns it back")
	await key(KEY_SPACE)
	await wait(0.2)
	await click(center_of(find_button(pro, "Next")))
	await wait(0.2)
	check(pro.page == 2 and pro._time.text == "04:02", "Space and Next each turn a page")
	await key(KEY_LEFT)
	await wait(0.2)
	check(pro.page == 1, "Left goes back a page")
	for guard in 12:
		if pro.page >= pro.pages.size() - 1:
			break
		await key(KEY_ENTER)
		await wait(0.15)
	check(pro.page == pro.pages.size() - 1 and pro._time.text == "04:40" and pro._note.visible and pro._note.text.contains("invented"), "the last page is 04:40 and says its people are invented")
	check(find_button(pro, "To the briefing") != null, "the last page leads to the briefing")
	check(pro._skip.disabled and pro._skip.modulate.a == 0.0 and pro._skip.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the last page drops the Skip button, which would only repeat it")
	await key(KEY_LEFT)
	await wait(0.2)
	check(not pro._skip.disabled and pro._skip.modulate.a == 1.0, "and Skip comes back a page earlier")
	await key(KEY_RIGHT)
	await wait(0.2)
	await click(center_of(find_button(pro, "To the briefing")))
	await wait(0.6)
	check(Session.story_seen("prologue"), "the prologue is marked as read")
	check(modal_is("BriefingPanel"), "the mission opens with its briefing")
	check(game.tutorial == null, "the campaign skips the skirmish tutorial")
	check(find_button(game.hud, "Research") == null, "no research in the campaign")
	check(game.hud._build_buttons.size() == 2 and game.hud._build_buttons.has("flak") and game.hud._build_buttons.has("radar"), "CONSTRUCT offers only this mission's two structures")
	await click(center_of(find_button(game._modal, "Begin")))
	await wait(0.5)
	check(game._modal == null, "Begin closes the briefing")
	await until(func(): return game.hud.hint_visible(), 3.0)
	check(game.hud.hint_visible() and game.hud._hint_label.text.contains("35 mm AA Guns"), "the first mission hint explains the guns")
	await click(center_of(find_button(game.hud._hint, "Got it")))
	await wait(0.3)
	check(not game.hud.hint_visible(), "Got it closes the hint")
	await key(KEY_F1)
	await wait(0.4)
	check(modal_is("BriefingPanel") and find_button(game._modal, "Back to the map") != null, "F1 reopens the briefing as a reference")
	await click(center_of(find_button(game._modal, "Back to the map")))
	await wait(0.4)
	check(game._modal == null, "Back to the map closes it")
	await key(KEY_R)
	await key(KEY_O)
	await wait(0.3)
	check(game._modal == null, "R and O do nothing in the campaign")
	await open_pause_menu()
	var mb := find_button(game._modal, "Mission Briefing")
	check(mb != null and find_button(game._modal, "How to Play") == null, "the pause menu offers the briefing instead of the sandbox manual")
	await click(center_of(find_button(game._modal, "Resume")))
	await wait(0.3)
	await key(KEY_3)
	check(game.mode != game.Mode.BUILD, "key 3 does nothing with two structures on offer")
	await key(KEY_2)
	check(game.build_kind == "radar", "key 2 selects the radar")
	await key(KEY_1)
	check(game.build_kind == "flak", "key 1 selects the guns")
	var spot := build_spot("flak")
	await click(hex_screen(spot))
	await wait(0.3)
	check(st.structure_at(spot).get("kind", "") == "flak", "clicking a hex builds 35 mm AA Guns")
	check(game.hud._intel_label.text.contains("Shoot down 3 drones"), "the intel panel lists the mission goals")
	check(not game.hud._intel_label.text.contains("satellite uplink") and not game.hud._intel_label.text.contains("Coastwatchers"), "and suggests no Skirmish research the campaign does not have")
	await key(KEY_ESCAPE)
	await key(KEY_SPACE)
	await until(func(): return st.turn == 2 and not game._animating, 40.0)
	check(st.turn == 2, "the turn ends")
	await until(func(): return game.hud.comms_visible(), 3.0)
	check(game.hud.comms_visible() and game.hud._comms_text.text.contains("Radar has the first drones"), "turn 2 brings the scripted radio call")
	await story()
	# Win, then go back to the campaign.
	await force_result("victory")
	check(modal_is("DebriefPanel"), "a finished mission shows the debrief")
	var dtext := rich_text(game._modal)
	check(dtext.contains("ON THE ISLAND") and dtext.contains("Hsu Pei-chen") and dtext.contains(MissionRules.home_note(st)["text"].left(30)), "the debrief has a note from home")
	var rec: Dictionary = Session.campaign_progress().get("live_fire", {})
	check(rec.get("done", false) and int(rec.get("stars", 0)) >= 1, "the win is recorded with its stars (%d)" % int(rec.get("stars", 0)))
	check(not Session.has_save() and Session.highscores().size() == scores_before, "no save left behind and no Hall of Fame entry")
	check(find_button(game._modal, "Next") != null, "the debrief offers the next mission")
	await click(center_of(find_button(game._modal, "View Map")))
	await wait(0.4)
	check(game._modal == null, "View Map closes the debrief")
	await key(KEY_SPACE)
	await until(func(): return modal_is("DebriefPanel"), 5.0)
	check(modal_is("DebriefPanel"), "Space reopens the debrief")
	await click(center_of(find_button(game._modal, "Campaign")))
	await until(func(): return current_scene != null and current_scene.has_method("_toggle_new_panel") and is_a(current_scene._modal, "CampaignPanel"), 8.0)
	await wait(0.6)
	menu = current_scene
	check(is_a(menu._modal, "CampaignPanel"), "Campaign returns to the mission list")
	# The prologue can be read again from the mission list; the epilogue waits for the last mission.
	var pb := find_button(menu._modal, "Prologue")
	var eb := find_button(menu._modal, "Epilogue")
	check(pb != null and eb != null and not pb.disabled and eb.disabled, "the mission list offers the prologue; the epilogue is locked")
	await click(center_of(pb))
	await wait(0.4)
	var again = story_panel(menu._modal)
	check(again != null and again.page == 0 and find_button(again, "Close") != null and find_button(again, "Skip") == null, "Prologue opens it again, with Close instead of Skip")
	await key(KEY_DOWN)
	await key(KEY_TAB)
	check(root.gui_get_focus_owner() == null and again.page == 0, "Down and Tab on the pages don't reach the mission list behind them")
	await key(KEY_ESCAPE)
	await wait(0.4)
	check(story_panel(menu._modal) == null and is_a(menu._modal, "CampaignPanel"), "Esc closes it and leaves the mission list open")
	check(not Defs.real, "back on the menu, names are fictional again")
	check(find_buttons(menu._modal, "Replay", []).size() == 1, "Mission 1 now offers Replay")
	plays = find_buttons(menu._modal, "Play", [])
	open = plays.filter(func(b): return not b.disabled)
	check(open.size() == 1, "Mission 2 is unlocked")
	await click(center_of(open[0]))
	await wait_game("quarantine")
	check(modal_is("BriefingPanel"), "Mission 2 opens with its briefing")
	check(game.hud._build_buttons.size() == st.build_list().size() and game.hud._build_buttons.has("airbase"), "Mission 2 adds the air base")
	await click(center_of(find_button(game._modal, "Begin")))
	await wait(0.5)
	await story()
	if game.hud.hint_visible():
		await click(center_of(find_button(game.hud._hint, "Got it")))
	# Save, quit, continue.
	await open_pause_menu()
	await click(center_of(find_button(game._modal, "Main Menu")))
	await until(func(): return current_scene != null and current_scene.has_method("_toggle_new_panel"), 8.0)
	await wait(1.0)
	check(not Defs.real, "peeking at a mission save leaves the menu's names alone")
	var cont := find_button(current_scene, "Continue")
	var label_ok := false
	for l in current_scene._menu_box.get_children():
		if l is Label and (l as Label).text.contains("Mission 2: Quarantine"):
			label_ok = true
	check(cont != null and label_ok, "Continue names the mission in progress")
	await click(center_of(cont))
	await wait_game("quarantine")
	check(Defs.real and st.threat_west and game._modal == null, "Continue restores the mission without a second briefing")
	# Lose, retry, win, next.
	await force_result("defeat")
	check(find_button(game._modal, "Next") == null, "a failed mission offers no Next")
	rec = Session.campaign_progress().get("quarantine", {})
	check(not rec.get("done", false) and int(rec.get("attempts", 0)) == 1, "the loss counts as an attempt, not a completion")
	await click(center_of(find_button(game._modal, "Retry")))
	await wait_game("quarantine")
	check(st.turn == 1 and modal_is("BriefingPanel"), "Retry restarts the mission from its briefing")
	await click(center_of(find_button(game._modal, "Begin")))
	await wait(0.4)
	await force_result("victory")
	await click(center_of(find_button(game._modal, "Next")))
	await wait_game("cut_off")
	check(modal_is("BriefingPanel") and st.mission.get("num", 0) == 3, "Next starts Mission 3")
	# Progress rules.
	var before: Dictionary = Session.campaign_progress()["live_fire"]
	Session.record_mission("live_fire", true, 1, int(before["score"]) - 1)
	Session.record_mission("live_fire", false, 0, 0)
	rec = Session.campaign_progress()["live_fire"]
	check(int(rec["stars"]) == int(before["stars"]) and rec["done"] and int(rec["score"]) == int(before["score"]) and int(rec["attempts"]) == int(before["attempts"]) + 2, "weaker replays and losses keep the best result")
	# Loaded at run time: naming the class would compile the panel (and its autoloads) before they exist.
	var tip: String = load("res://Scripts/ui/CampaignPanel.gd")._stars_tip(Missions.MISSIONS["live_fire"], rec)
	check(tip.begins_with("★ Win the mission") and tip.contains("Lose no installation") and tip.contains("Bring down a WZ-7"), "the stars tooltip lists the win and each bonus goal")
	check(Session.mission_unlocked("cut_off") and not Session.mission_unlocked("missile_night") and not Session.mission_unlocked("hold"), "later missions stay locked until the one before is complete")
	check(Session.story_seen("prologue"), "recording results keeps the prologue marked as read")
	# The last mission: no prologue, and its debrief leads to the epilogue.
	for id in ["cut_off", "missile_night", "crossing"]:
		Session.record_mission(id, true, 1, 100)
	Session.start_mission("hold")
	await wait_game("hold")
	check(modal_is("BriefingPanel"), "Mission 6 opens with its briefing, no prologue")
	await click(center_of(find_button(game._modal, "Begin")))
	await wait(0.4)
	await force_result("victory")
	check(find_button(game._modal, "Next") == null and find_button(game._modal, "Epilogue") != null, "the last debrief offers the epilogue instead of a next mission")
	check(rich_text(game._modal).contains("Su A-chu"), "the last note from home is from the radio")
	await click(center_of(find_button(game._modal, "Epilogue")))
	await wait(0.5)
	var ep = story_panel(game._modal)
	check(ep != null and ep.story["title"] == "Forty Days" and ep._time.text == "03:51", "Epilogue opens Forty Days")
	for guard in 12:
		if ep.page >= ep.pages.size() - 1:
			break
		await key(KEY_RIGHT)
		await wait(0.15)
	check(ep.page == ep.pages.size() - 1 and ep._body.get_parsed_text().contains("Nothing happens") and not ep._who.visible, "it ends at 04:40, when nothing happens")
	await click(center_of(ep._next))
	await wait(0.5)
	check(story_panel(game._modal) == null and modal_is("DebriefPanel") and Session.story_seen("epilogue"), "closing it returns to the debrief and marks it read")
	check(Session.campaign_complete(), "the campaign is complete")
	# A skirmish afterwards is back in the fictional world.
	Session.start_new(86420, "recruit")
	await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null and current_scene.state.seed_value == 86420, 10.0)
	await wait(1.0)
	attach_game()
	check(not Defs.real and not st.threat_west and st.mission.is_empty(), "a skirmish after the campaign uses the fictional world")
	Settings.tutorial_hints = false
