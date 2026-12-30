extends SceneTree
## Plays the real game with touch events (one finger, two fingers), asserting that every gesture has
## the expected effect. The mouse appears only where a check is about using both. Needs a rendered
## window, e.g. under Xvfb:
##   xvfb-run godot --path . --resolution 1600x900 -s tests/touch_playtest.gd -- --sandbox
## Add --only=title,map to run just those flows. With --sandbox it uses separate save, score and
## settings files instead of the player's.
##
## Godot turns the first finger into a mouse as well, exactly as it does for a real touch, so keys
## and sliders are pressed the way a player presses them.

const FLOWS := ["title", "camera", "map", "orders", "console", "panels", "dialogs", "training", "turns", "mission", "finished", "skirmish"]

var failures := 0
var checks := 0
var Settings
var Session
var Touch
var game
var st: GameState


func _init() -> void:
	await process_frame
	Settings = root.get_node("/root/Settings")
	Session = root.get_node("/root/Session")
	Touch = root.get_node_or_null("/root/Touch")
	Settings.tutorial_hints = false
	Settings.tutorial_done = true
	Settings.anim_speed = 4.0
	Settings.touch_controls = -1   # whatever an earlier run left in the file
	Settings.show_aid = -1
	Settings.skip_animations = false
	Session.delete_save()
	if absf(root.get_visible_rect().size.y - 900.0) > 1.0:
		await view(Vector2(1600, 900))   # a small screen gave the window another shape
	print("window %s, viewport %s" % [DisplayServer.window_get_size(), root.get_visible_rect().size])
	var flows: Array = FLOWS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			flows = arg.trim_prefix("--only=").split(",")
	for f in flows:
		var t0 := Time.get_ticks_msec()
		await call("_%s_flow" % f)
		print("  (%s: %.0f s)" % [f, (Time.get_ticks_msec() - t0) / 1000.0])
	Session.delete_save()
	Session.reset_campaign()
	print("")
	print("%d touch checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 or checks == 0 else 0)


# --------------------------------------------------------------------------------------------
# Fingers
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


## Sends a finger landing or lifting at a point of the (stretched) game view.
func _send_touch(i: int, pos: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = i
	ev.position = root.get_final_transform() * pos
	ev.pressed = down
	Input.parse_input_event(ev)


func _send_drag(i: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = i
	ev.position = root.get_final_transform() * pos
	Input.parse_input_event(ev)


func touch(i: int, pos: Vector2, down: bool) -> void:
	_send_touch(i, pos, down)
	await frames(2)


## A tap lands and lifts in one go, so a slow machine can't turn it into a hold.
func tap(pos: Vector2) -> void:
	_send_touch(0, pos, true)
	_send_touch(0, pos, false)
	await frames(3)


## Moves a finger that is down, in steps, a frame apart. A finger that drags starts moving as it lands:
## send its landing with _send_touch, not touch, or on a slow machine it rests long enough to be a hold.
func slide(i: int, from: Vector2, to: Vector2, steps: int = 8) -> void:
	var tf := root.get_final_transform()
	for k in range(1, steps + 1):
		var ev := InputEventScreenDrag.new()
		ev.index = i
		ev.position = tf * from.lerp(to, k / float(steps))
		ev.relative = tf.basis_xform((to - from) / steps)
		Input.parse_input_event(ev)
		await frames(1)


## One finger from a to b, resting before the lift so nothing glides on.
func swipe(from: Vector2, to: Vector2) -> void:
	_send_touch(0, from, true)
	await slide(0, from, to)
	await wait(0.15)
	await touch(0, to, false)


## One finger from a to b, lifted in motion: the way comes in one move, a moment after the landing and in
## the same instant as the lift. More moves, a frame each, would be no flick on a slow machine. To catch
## the glide, land the next finger in that instant too (settle 0): a glide slows by the second, so after
## a frame or two a slow machine has none left.
func flick(from: Vector2, to: Vector2, settle: int = 2) -> void:
	_send_touch(0, from, true)
	_send_drag(0, from.move_toward(to, 14.0))   # at once, so a slow frame can't make a hold of it
	await wait(0.06)
	_send_drag(0, to)
	_send_touch(0, to, false)
	await frames(settle)


func pinch(centre: Vector2, r0: float, r1: float, steps: int = 8) -> void:
	_send_touch(0, centre - Vector2(r0, 0), true)
	_send_touch(1, centre + Vector2(r0, 0), true)
	for k in range(1, steps + 1):
		var a := lerpf(r0, r1, (k - 1) / float(steps))
		var b := lerpf(r0, r1, k / float(steps))
		await slide(0, centre - Vector2(a, 0), centre - Vector2(b, 0), 1)
		await slide(1, centre + Vector2(a, 0), centre + Vector2(b, 0), 1)
	await wait(0.15)
	await touch(1, centre + Vector2(r1, 0), false)
	await touch(0, centre - Vector2(r1, 0), false)


## The mouse, for the checks about using both.
func real_click(pos: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	pos = root.get_final_transform() * pos
	Input.warp_mouse(pos)
	_send_mouse_move(pos)
	await frames(2)
	for down in [true, false]:
		_send_mouse(pos, button, down)
		await frames(2)


func press_key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		await frames(2)


func _send_mouse_move(window_pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = window_pos
	ev.global_position = window_pos
	Input.parse_input_event(ev)


func _send_mouse(window_pos: Vector2, button: MouseButton, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = window_pos
	ev.global_position = window_pos
	ev.button_index = button
	ev.pressed = down
	Input.parse_input_event(ev)


# --------------------------------------------------------------------------------------------
# Finding things
# --------------------------------------------------------------------------------------------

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


func is_a(node, cls: String) -> bool:
	return node != null and is_instance_valid(node) and node.get_script() != null and node.get_script().get_global_name() == cls


func hex_screen(h: Vector2i) -> Vector2:
	return game.get_viewport().get_canvas_transform() * MapView.top_center(st.tiles, h)


## What a text may not say while touch controls are on: a click, a hover, or the name of a key.
var _mouse_words := RegEx.create_from_string("\\[(?:[A-Z]|Esc|Space)\\]|\\b(?:SPACE|Space|Esc|Shift|Tab|WASD)\\b|[Cc]lick|\\b[Hh]over|\\b[Mm]ouse")


## The texts on screen under `node` that name a mouse action or a key.
func mouse_words(node: Node) -> Array:
	var out: Array = []
	for c in node.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree():
			continue
		var t: String = c.get_parsed_text() if c is RichTextLabel else (c.text if c is Label or c is Button else "")
		if _mouse_words.search(t) != null:
			out.append(t.left(60))
	return out


## Every key on screen under `node` that is too small for a finger: name and size.
func small_keys(node: Node) -> Array:
	var out: Array = []
	for c in node.find_children("*", "Control", true, false):
		if (c is BaseButton or c is Slider or c is LineEdit) and c.is_visible_in_tree() and (c.size.y < 43.9 or c.size.x < 43.9):
			out.append("%s '%s' %s" % [c.get_class(), c.text if "text" in c else "", c.size])
	return out


## Whether Godot's own hover text is on screen: a small window of its own.
func godot_tip() -> bool:
	for w in root.get_children(true) + root.find_children("*", "PopupPanel", true, false):
		if w is Popup and not (w is PopupMenu) and w.visible:
			return true
	return false


## The first scrolling area under `node` that has more to show.
func scroller(node: Node) -> ScrollContainer:
	for c in node.find_children("*", "ScrollContainer", true, false):
		if c.is_visible_in_tree() and c.get_v_scroll_bar().visible:
			return c
	return null


## A dialog by touch: it fits the screen, its keys suit a finger and its texts name no key.
func check_dialog(m, what: String) -> void:
	await wait(0.35)   # its opening animation scales it
	if m == null or not is_instance_valid(m):
		check(false, "%s opens by touch" % what)
		return
	var r: Rect2 = m.panel.get_global_rect()
	check(root.get_visible_rect().grow(0.5).encloses(r), "%s opens by touch and fits the screen (%s)" % [what, r])
	check(small_keys(m).is_empty(), "%s: every key is big enough for a finger (%s)" % [what, ", ".join(small_keys(m).slice(0, 4))])
	check(mouse_words(m).is_empty(), "%s: no text names a key or a click (%s)" % [what, " | ".join(mouse_words(m).slice(0, 4))])


## Pairs of the console's panels that overlap.
func overlaps() -> Array:
	var hud = game.hud
	var boxes := {"left column": hud._left, "log": hud._log_panel, "player aid": hud._aid, "order bar": hud.order_bar, "map keys": hud.map_keys,
		"info": hud._info_panel, "threats": hud._threat_panel, "end turn": hud._end_btn, "ticker": hud._ticker_clip}
	if game.tutorial != null and is_instance_valid(game.tutorial):
		boxes["field training"] = game.tutorial._panel
	var names: Array = boxes.keys().filter(func(k): return boxes[k].is_visible_in_tree())
	var out: Array = []
	for i in names.size():
		for j in range(i + 1, names.size()):
			var a: Rect2 = boxes[names[i]].get_global_rect()
			var b: Rect2 = boxes[names[j]].get_global_rect()
			if a.grow(-0.5).intersects(b.grow(-0.5)):
				out.append("%s and %s" % [names[i], names[j]])
	for n in names:
		if not root.get_visible_rect().grow(0.5).encloses(boxes[n].get_global_rect()):
			out.append(n + " off the screen")
	return out


## The console as it stands: every key and label on it, its text and its height.
func console_now() -> Dictionary:
	var out := {}
	for c in game.hud.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and (c is Button or c is Label) and c != game.hud._ticker_label:
			out[game.hud.get_path_to(c)] = [c.text, snappedf(c.size.y, 0.1)]
	return out


## Reshapes the window so the game's view is `units` big. Only the shape counts: the picture scales, so
## the window is made as large as the screen has room for (Windows allows no larger one).
func view(units: Vector2) -> void:
	var room := Vector2(DisplayServer.screen_get_usable_rect().size) - Vector2(20, 60)
	var scale := minf(1.0, minf(room.x / units.x, room.y / units.y))
	root.min_size = Vector2i.ZERO
	root.size = Vector2i((units * scale).round())
	await until(func(): return absf(root.get_visible_rect().size.y - units.y) < 6.0, 3.0)
	await frames(4)
	check(absf(root.get_visible_rect().size.y - units.y) < 6.0 and absf(root.get_visible_rect().size.x - units.x) < 2.0, "the view is now %d x %d units" % [root.get_visible_rect().size.x, root.get_visible_rect().size.y])


## As if the screen had never been touched.
func never_touched() -> void:
	Touch._touched = false
	Settings.set_and_save("touch_controls", -1)
	await frames(2)


## Whether a point is on the open map: clear of the side panels, the order bar and the log.
func on_map(p: Vector2) -> bool:
	return p.x > 300 and p.x < 1190 and p.y > 190 and p.y < 680


## A hex on screen near the capital that `ok` accepts, `skip` places down the list.
func hex_where(ok: Callable, skip: int = 0) -> Vector2i:
	for r in range(1, 9):
		for h in Hex.ring(st.capital()["pos"], r):
			if st.tiles.has(h) and on_map(hex_screen(h)) and ok.call(h):
				if skip == 0:
					return h
				skip -= 1
	return Hex.INVALID


## Demolishes the selected site with its key: two taps, as it asks.
func demolish() -> void:
	for i in 2:
		var key: Button = null
		for b in game.hud._info_box.find_children("*", "Button", true, false):
			if b.text.to_lower().contains("demolish"):
				key = b
		check(key != null, "the panel offers to demolish it")
		if key == null:
			return
		game.hud._info_scroll.ensure_control_visible(key)
		await frames(3)
		await tap(center_of(key))
		await wait(0.5)


## Closes radio calls and hints, by touch.
func quiet() -> void:
	await until(func(): return not game._animating, 15.0)
	for i in 6:
		await frames(3)
		if game.hud.comms_visible():
			await tap(center_of(find_button(game.hud._comms, "Continue")))
		elif game.hud.hint_visible():
			await tap(center_of(find_button(game.hud._hint, "Got it")))
		else:
			break


## A new skirmish, with its radio calls and hints out of the way.
func skirmish(sd: int, diff: String = "recruit") -> void:
	Session.start_new(sd, diff)
	await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null and current_scene.state.seed_value == sd)
	await wait(0.9)
	game = current_scene
	st = game.state
	while game.hud.comms_visible():
		await tap(center_of(find_button(game.hud._comms, "Continue")))
	await until(func(): return game.hud._banner.modulate.a < 0.01, 4.0)


## Puts the mouse pointer somewhere, as Windows does when a finger lands there.
func warp(pos: Vector2) -> void:
	Input.warp_mouse(root.get_final_transform() * pos)
	await frames(2)


## Taps a drop-down, then its item number `i`.
func choose(ob: OptionButton, i: int) -> void:
	await tap(center_of(ob))
	await until(func(): return ob.get_popup().visible, 2.0)
	var pop := ob.get_popup()
	var frame := pop.get_theme_stylebox("panel")
	var top := frame.get_margin(SIDE_TOP)
	var row_h := (pop.size.y - top - frame.get_margin(SIDE_BOTTOM)) / pop.item_count
	await tap(Vector2(pop.position) + Vector2(pop.size.x * 0.5, top + row_h * (i + 0.5)))
	await until(func(): return not ob.get_popup().visible, 2.0)


# --------------------------------------------------------------------------------------------
# Flows
# --------------------------------------------------------------------------------------------

func _title_flow() -> void:
	print("- the title screen and the setting")
	change_scene_to_file("res://Scenes/Main.tscn")
	await wait(0.8)
	check(not Touch.on and not Touch.finger, "touch controls start off")
	await real_click(center_of(find_button(current_scene, "Settings")))
	await wait(0.4)
	check(is_a(current_scene._modal, "SettingsPanel") and not Touch.on and not Touch.finger, "the mouse opens Settings and leaves touch controls off")
	await real_click(center_of(find_button(current_scene._modal, "Done")))
	await wait(0.4)
	var told := [0]
	Touch.changed.connect(func(): told[0] += 1)
	await touch(0, center_of(find_button(current_scene, "Settings")), true)
	check(Touch.on and Touch.finger and told[0] == 0, "a finger on the screen turns touch controls on, and the interface waits for it to lift")
	await touch(0, center_of(find_button(current_scene, "Settings")), false)
	await wait(0.4)
	check(is_a(current_scene._modal, "SettingsPanel") and told[0] == 1, "the tap opens Settings, and then the interface is told once")
	check(root.gui_get_hovered_control() == null, "and nothing stays lit where the finger was")

	# Windows makes a right click out of a finger that is held. It must not reach the game.
	var spy := Control.new()
	spy.set_anchors_preset(Control.PRESET_FULL_RECT)
	var seen := {"left": 0, "right": 0}
	spy.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION:
			seen["right" if ev.button_index == MOUSE_BUTTON_RIGHT else "left"] += 1)
	root.add_child(spy)
	# Sent back to back, as Windows does, so a slow machine can't put time between them.
	var p := Vector2(1200, 300)
	var wp := root.get_final_transform() * p
	await touch(0, p, true)
	_send_mouse(wp, MOUSE_BUTTON_RIGHT, true)
	_send_mouse(wp, MOUSE_BUTTON_RIGHT, false)
	await frames(2)
	_send_touch(0, p, false)
	_send_mouse(wp, MOUSE_BUTTON_RIGHT, true)
	_send_mouse(wp, MOUSE_BUTTON_RIGHT, false)
	await frames(2)
	check(seen["right"] == 0 and Touch.finger, "a right click made from a held finger is ignored, while it is down and just after")
	_send_touch(0, p, true)
	_send_touch(0, p, false)
	_send_mouse(wp, MOUSE_BUTTON_RIGHT, true)
	await wait(0.6)
	_send_mouse(wp, MOUSE_BUTTON_RIGHT, false)
	await frames(2)
	check(seen["right"] == 0, "the release of an ignored press is ignored too, even much later")
	await real_click(p)
	check(seen["left"] == 2 and not Touch.finger and Touch.on, "half a second after a touch the mouse works, and touch controls stay on")
	# It also puts the pointer where the finger was, and says so again up to a second later, though no
	# one moved the mouse. (Recorded on Windows by tests/touch_windows.gd.)
	await tap(p)
	await wait(0.6)
	for off in [Vector2.ZERO, Vector2(4, 3)]:
		_send_mouse_move(wp + off)
		await frames(2)
	check(Touch.finger, "a pointer that only stands where the finger was is not the mouse")
	await frames(2)
	check(root.gui_get_hovered_control() == null, "and lights up nothing there")
	_send_mouse_move(wp + Vector2(60, 0))
	await frames(2)
	check(not Touch.finger, "one that moves away is")
	spy.queue_free()
	await frames(2)

	# The setting.
	var row: OptionButton = current_scene._modal.touch_choice
	check(row.text == "Automatic", "the setting starts at Automatic")
	await choose(row, 1)
	check(Settings.touch_controls == 1, "a tap in the drop-down chooses On")
	await wait(0.6)
	await real_click(center_of(row))
	check(row.get_popup().visible, "and the mouse still works after a drop-down was used by touch")
	row.get_popup().hide()
	await choose(row, 2)
	check(row.text == "Off" and Settings.touch_controls == 0 and not Touch.on, "Off turns touch controls off")
	await tap(center_of(find_button(current_scene._modal, "Done")))
	await wait(0.4)
	check(not is_instance_valid(current_scene._modal) and not Touch.on and not Touch.finger, "and a finger then works as a mouse")
	Settings.set_and_save("touch_controls", -1)
	check(Touch.on, "Automatic turns them back on: this screen has been touched")
	Settings.set_and_save("touch_controls", 1)
	check(Touch.on, "On turns them on")
	# What the file may hold.
	var saved: Dictionary = SafeFile.read_json(Settings.PATH)
	check(int(saved.get("touch_controls", 9)) == 1, "the choice is saved")
	for bad in [7, 0.5, "x", null, true]:
		saved["touch_controls"] = bad
		SafeFile.write_json(Settings.PATH, saved)
		Settings.touch_controls = -1
		Settings.load_settings()
		check(Settings.touch_controls == -1, "a settings file with touch_controls %s counts as Automatic" % [bad])
	saved["touch_controls"] = 0
	SafeFile.write_json(Settings.PATH, saved)
	Settings.load_settings()
	check(Settings.touch_controls == 0, "Off is remembered")
	Settings.set_and_save("touch_controls", -1)


## The camera under a finger: the point it grabbed stays under it, a pinch zooms around the point
## between two fingers, and a flick glides to a stop.
func _camera_flow() -> void:
	print("- the camera under a finger")
	await skirmish(4242)
	var Rig = game.cam.get_script()
	var cam = Rig.new()
	cam.bounds = Rect2(-5000, -5000, 10000, 10000)
	cam.enabled = false   # the game's own camera stays in charge of the screen
	root.add_child(cam)
	cam.set_process(false)
	cam.drag(Vector2(100, 100), Vector2(160, 140))
	check(cam.position.is_equal_approx(Vector2(-60, -40)), "dragging right and down moves the view left and up (%s)" % cam.position)
	cam.zoom = Vector2(0.8, 0.8)
	cam.drag(Vector2(160, 140), Vector2(100, 100))
	check(cam.position.is_equal_approx(Vector2(15, 10)), "zoomed out, the same drag covers more of the map (%s)" % cam.position)
	for f in [1.3, 10.0, 0.7, 0.01]:
		cam.position = Vector2(40, -30)
		cam.zoom = Vector2.ONE
		var held: Vector2 = cam.world_at(Vector2(500, 300))
		cam.pinch(Vector2(500, 300), Vector2(540, 320), f)
		var want := clampf(f, Rig.MIN_ZOOM, Rig.MAX_ZOOM)
		check(cam.world_at(Vector2(540, 320)).distance_to(held) < 0.01 and is_equal_approx(cam.zoom.x, want) and is_equal_approx(cam.target_zoom, want),
			"a pinch by %s zooms to %.2f and keeps the point between the fingers (%s off)" % [f, cam.zoom.x, cam.world_at(Vector2(540, 320)).distance_to(held)])
	cam.position = Vector2.ZERO
	cam.pinch(Vector2.ZERO, Vector2.ZERO, 1.0)
	cam.position = Vector2.ZERO
	cam.flick(Vector2(1000, 0))
	cam._process(0.1)
	check(cam.position.x < -40.0 and absf(cam.position.y) < 0.01, "a flick to the right lets the view glide on to the left (%s)" % cam.position)
	for i in 60:
		cam._process(0.05)
	var rest: Vector2 = cam.position
	cam._process(0.05)
	check(cam.position == rest and rest.x < -80.0 and rest.x > -600.0, "and it comes to rest (%s)" % rest)
	cam.flick(Vector2(1000, 0))
	cam._process(0.05)
	cam.drag(Vector2(300, 300), Vector2(300, 300))
	rest = cam.position
	cam._process(0.1)
	check(cam.position == rest, "a new drag stops the glide at once")
	cam.flick(Vector2(1000, 0))
	cam.stop()
	cam._process(0.1)
	check(cam.position == rest, "and so does a finger that lands")
	var z: float = cam.target_zoom
	cam.step_zoom(1.25)
	for i in 40:
		cam._process(0.05)
	check(cam.position.distance_to(rest) < 0.01 and absf(cam.zoom.x - z * 1.25) < 0.001, "the map keys zoom around the middle of the view (%.2f)" % cam.zoom.x)
	cam.free()


func _map_flow() -> void:
	print("- the map by finger")
	await skirmish(4242)
	var cam = game.cam   # no type: this script loads before the autoloads the camera's class needs
	var cap: Vector2i = st.capital()["pos"]
	# One finger moves the map.
	var a := Vector2(900, 420)
	var b := Vector2(780, 360)
	var under: Vector2 = cam.world_at(a)
	await swipe(a, b)
	check(cam.world_at(b).distance_to(under) < 1.0, "the point under a dragging finger stays under it (%.1f off)" % cam.world_at(b).distance_to(under))
	check(game.selected == Hex.INVALID and not game.hud._tooltip.visible, "dragging the map selects nothing")
	await flick(a, a + Vector2(-220, 0), 1)
	var moving: Vector2 = cam.position
	await wait(0.12)
	check(cam.position.distance_to(moving) > 1.0, "a flick lets it glide on")
	await touch(0, a, true)
	moving = cam.position
	await wait(0.2)
	check(cam.position == moving, "a finger that lands stops it")
	await wait(0.4)
	await touch(0, a, false)
	await flick(a, a + Vector2(-220, 0), 0)
	await tap(b)
	check(game.selected == Hex.INVALID, "a tap that stops it selects nothing")
	await tap(b)
	check(game.selected != Hex.INVALID, "the next one does")
	game.cancel()
	# A tap selects, when the finger lifts.
	cam.center_on(Hex.to_pixel(cap), true)
	await frames(3)
	await touch(0, hex_screen(cap), true)
	check(game.selected == Hex.INVALID, "a finger that lands selects nothing yet")
	await touch(0, hex_screen(cap), false)
	check(game.selected == cap, "a tap on the capital selects it")
	# Two fingers zoom.
	var c := Vector2(760, 420)
	var z: float = cam.target_zoom
	under = cam.world_at(c)
	await pinch(c, 100, 160)
	check(is_equal_approx(cam.target_zoom, minf(z * 1.6, cam.MAX_ZOOM)) and cam.world_at(c).distance_to(under) < 1.5, "spreading two fingers zooms in around the point between them (%.2f to %.2f)" % [z, cam.target_zoom])
	await pinch(c, 160, 100)
	check(absf(cam.target_zoom - z) < 0.02 and game.selected == cap, "and pinching zooms back out, with the selection as it was")
	# A finger that holds sees what the mouse sees by hovering.
	var other: Vector2i = cap + Vector2i(2, 0)
	await touch(0, hex_screen(cap), true)
	await wait(0.6)
	var tip: Control = game.hud._tooltip
	check(tip.visible and game.hover == cap and game.hud._tooltip_label.text.contains(st.capital()["name"]), "holding a finger on the capital explains it")
	check(tip.get_global_rect().end.y < hex_screen(cap).y - 30.0, "above the finger")
	await slide(0, hex_screen(cap), hex_screen(other))
	check(tip.visible and game.hover == other and game.selected == cap, "and follows the finger as it slides")
	await touch(0, hex_screen(other), false)
	check(not tip.visible and game.hover == Hex.INVALID and game.selected == cap, "lifting ends it and selects nothing")
	# The map and the console don't take each other's fingers.
	var cov: Button = game.hud._cov_btn
	var shown: bool = game.show_coverage
	_send_touch(0, a, true)
	await slide(0, a, center_of(cov))
	await frames(2)
	check(root.gui_get_hovered_control() == null, "a finger dragging the map lights up no key it passes over")
	await touch(0, center_of(cov), false)
	await frames(2)
	check(game.show_coverage == shown and not cov.is_hovered(), "lifting it over a key does not press the key")
	var at: Vector2 = cam.position
	await touch(0, a, true)
	await touch(0, a, false)
	check(cam.position == at, "and the map has let go of the finger")
	_send_touch(0, center_of(cov), true)
	await slide(0, center_of(cov), a)
	await touch(0, a, false)
	check(cam.position == at and game.show_coverage == shown, "a finger that starts on a key and slides off moves nothing and presses nothing")
	await touch(0, center_of(cov), true)
	_send_touch(1, a, true)
	await slide(1, a, a + Vector2(-60, 0))
	await wait(0.15)
	await touch(1, a + Vector2(-60, 0), false)
	check(cam.position != at, "with one finger on a key, a second one still moves the map")
	check(Touch.tip.visible, "while the key under the first explains itself")
	await touch(0, center_of(cov), false)
	check(game.show_coverage == shown, "so its lift does not press it")
	# A dialog that opens under a finger ends the gesture.
	_send_touch(0, a, true)
	await slide(0, a, a + Vector2(-40, 0), 3)
	game.open_research()
	await frames(2)
	at = cam.position
	await slide(0, a + Vector2(-40, 0), a + Vector2(-160, 0))
	check(cam.position == at, "a dialog that opens stops the drag under it")
	await touch(0, a + Vector2(-160, 0), false)
	game._modal.close()
	await wait(0.3)
	await swipe(a, b)
	check(cam.position != at, "the next drag works again")
	# Edge-of-screen panning is for the mouse. (The camera's own switch is what this checks: without
	# a window manager the test window never has the focus that panning also needs.)
	Settings.set_and_save("edge_pan", true)
	var edge := Vector2(1100, 896)
	await warp(edge)
	await tap(edge)
	at = cam.position
	await wait(0.5)
	check(cam.position == at and not cam.edge_pan, "a tap at the edge of the screen does not set the map moving")
	_send_mouse_move(root.get_final_transform() * a)
	await frames(3)
	check(cam.edge_pan and not Touch.finger, "the mouse pans at the edges again as soon as it moves")
	Settings.set_and_save("edge_pan", false)
	# Off: a finger is a mouse.
	Settings.set_and_save("touch_controls", 0)
	cam.center_on(Hex.to_pixel(cap), true)
	game.cancel()
	await frames(3)
	await warp(hex_screen(cap))
	await tap(hex_screen(cap))
	check(game.selected == cap, "with touch controls off, a tap still selects")
	at = cam.position
	await swipe(a, b)
	check(cam.position == at, "and a finger drags nothing, like the left mouse button")
	Settings.set_and_save("touch_controls", -1)
	# Another program comes to the front, or the game changes, with a finger on the map.
	_send_touch(0, a, true)
	await slide(0, a, a + Vector2(-60, 0), 3)
	Touch.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	at = cam.position
	await slide(0, a + Vector2(-60, 0), a + Vector2(-160, 0))
	check(cam.position == at and Touch._down.is_empty(), "losing the focus ends the gesture")
	await touch(0, a + Vector2(-160, 0), false)
	_send_touch(0, a, true)
	await slide(0, a, a + Vector2(-60, 0), 3)
	Session.start_new(777, "recruit")
	await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null and current_scene.state.seed_value == 777)
	await wait(0.9)
	game = current_scene
	st = game.state
	await touch(0, a, false)
	await quiet()
	await swipe(a, b)
	await tap(hex_screen(st.capital()["pos"]))
	check(game.selected == st.capital()["pos"] and Touch._down.is_empty(), "a finger held through a change of game leaves the next one working")


func _orders_flow() -> void:
	print("- orders in two taps")
	await skirmish(4242)
	var cap: Vector2i = st.capital()["pos"]
	game.cam.center_on(Hex.to_pixel(cap), true)
	st.supplies = 1000
	game.sync_view()
	await frames(3)
	var bar = game.hud.order_bar
	var free := func(h): return st.build_check("flak", h) == ""
	check(not bar.visible, "with nothing to order there is no order bar")
	game.hud.banner("TURN 3", Palette.POSTER_WHITE, 3.0, "4 aircraft downed")
	await wait(0.3)
	await tap(center_of(game.hud.build_button("flak")))
	await wait(0.3)
	check(bar.visible and game.hud._banner.modulate.a < 0.05, "choosing an order clears the turn's banner off the bar")
	await tap(center_of(bar.cancel_key))
	# Look, then build.
	var n: int = st.structures.size()
	await tap(center_of(game.hud.build_button("flak")))
	check(game.mode == game.Mode.BUILD and bar.visible and bar.go.disabled and bar.title.text == Defs.structure_name("flak"), "choosing a Flak Battery opens the order bar, with nothing to confirm yet")
	var spot := hex_where(free)
	await tap(hex_screen(spot))
	check(st.structures.size() == n and game.aim == spot and game.hover == spot, "one tap on the map builds nothing: it aims there")
	check(bar.go.text == "Build here" and not bar.go.disabled and bar.line.text == Orders.build(st, "flak", spot)["facts"], "and the bar says what would happen (%s)" % bar.line.text)
	check(not game.hud._tooltip.visible, "with no tooltip saying it twice")
	await tap(hex_screen(spot))
	check(st.structure_at(spot).get("kind", "") == "flak" and game.mode == game.Mode.IDLE and not bar.visible, "a second tap on it builds, and the bar goes")
	# Changing one's mind, and the bar's own key.
	await tap(center_of(game.hud.build_button("flak")))
	spot = hex_where(free, 1)
	var second := hex_where(free, 3)
	await tap(hex_screen(spot))
	await tap(hex_screen(second))
	check(game.aim == second and st.structures.size() == n + 1, "a tap elsewhere moves the aim instead of building")
	await tap(center_of(bar.go))
	check(st.structure_at(second).get("kind", "") == "flak" and st.structure_at(spot).is_empty(), "the bar's key builds where it aims")
	# Not there.
	await tap(center_of(game.hud.build_button("flak")))
	var sea := hex_where(func(h): return st.is_water(h) and st.explored.has(h))
	await tap(hex_screen(sea))
	check(bar.go.disabled and bar.line.text == st.build_check("flak", sea), "a tap on the sea says why not (%s)" % bar.line.text)
	await tap(hex_screen(sea))
	check(st.structures.size() == n + 2 and game.mode == game.Mode.BUILD, "and a second tap there builds nothing")
	# The aim survives moving the map; a hold slides it.
	spot = hex_where(free, 2)
	await tap(hex_screen(spot))
	await swipe(Vector2(700, 500), Vector2(640, 470))
	await pinch(Vector2(760, 420), 100, 110)
	check(game.aim == spot and st.structures.size() == n + 2 and bar.visible, "moving and zooming the map keep the aim")
	second = hex_where(free, 5)
	await touch(0, hex_screen(spot), true)
	await wait(0.6)
	await slide(0, hex_screen(spot), hex_screen(second))
	check(game.hover == second and game.aim == spot, "a finger held on the map looks around")
	await touch(0, hex_screen(second), false)
	check(game.aim == second and st.structures.size() == n + 2, "and lifting it aims there, without building")
	# An order that stops being possible.
	st.supplies = 5
	await tap(hex_screen(second))
	check(st.structures.size() == n + 2 and bar.go.disabled and bar.line.text == "Not enough supplies", "if the supplies are gone by the second tap, nothing is built and the bar says so")
	st.supplies = 1000
	game.sync_view()
	check(not bar.go.disabled, "and once they are back the key works again")
	await tap(center_of(bar.cancel_key))
	check(game.mode == game.Mode.IDLE and not bar.visible and game.aim == Hex.INVALID, "Cancel ends it")
	# Several in a row.
	await tap(center_of(game.hud.build_button("flak")))
	await tap(center_of(bar.keep_key))
	for i in 2:
		spot = hex_where(free, 1)
		await tap(hex_screen(spot))
		await tap(hex_screen(spot))
	check(st.structures.size() == n + 4 and game.mode == game.Mode.BUILD and bar.visible and bar.go.disabled, "with Keep building on, two go up and building goes on")
	await tap(center_of(bar.cancel_key))
	await tap(center_of(game.hud.build_button("flak")))
	check(not bar.keep and bar.keep_key.visible, "the next order starts with Keep building off")
	await tap(center_of(game.hud.build_button("flak")))
	check(game.mode == game.Mode.IDLE and not bar.visible, "tapping the same key again puts it away")
	# Recon.
	await tap(center_of(game.hud._recon_btn))
	check(bar.visible and not bar.keep_key.visible and bar.go.text == "Fly here", "a recon flight uses the bar too, without Keep building")
	var look := hex_where(func(h): return st.recon_check(h) == "" and Hex.distance(h, cap) >= 3)
	await tap(hex_screen(look))
	check(st.recon_used_turn != st.turn and game.aim == look, "one tap flies nothing")
	await tap(hex_screen(look))
	await quiet()
	check(st.recon_used_turn == st.turn and st.visible_hexes.has(look) and not bar.visible, "the second flies it")
	# Moving a battery.
	st.techs["guided_missiles"] = true
	var site := hex_where(func(h): return st.build_check("sam", h) == "" and st.relocate_sites(st.capital()["id"]).size() >= 0)
	var sam := st.build("sam", site)
	game.sync_view()
	await tap(hex_screen(site))
	await tap(center_of(find_button(game.hud._info_box, "Relocate")))
	var to := Hex.INVALID
	for h in game._reloc_sites:
		if on_map(hex_screen(h)):
			to = h
	await tap(hex_screen(to))
	check(sam["pos"] == site and bar.go.text == "Move here", "one tap moves no battery")
	await tap(center_of(bar.go))
	await wait(0.6)
	check(sam["pos"] == to and not bar.visible, "the bar's key moves it")
	# Demolishing what an order is for ends the order.
	await tap(hex_screen(to))
	st.turn += 1
	sam["acted"] = false
	sam["redeploying"] = false
	game.hud.show_selection(to)
	await frames(3)
	await tap(center_of(find_button(game.hud._info_box, "Relocate")))
	check(game.mode == game.Mode.RELOCATE and bar.visible, "the battery can move again")
	await demolish()
	check(st.structure_at(to).is_empty() and game.mode == game.Mode.IDLE and not bar.visible, "demolishing it ends the order to move it")
	await tap(hex_screen(cap))
	check(game.selected == cap, "and the map still answers taps")
	# A strike with two targets to choose from.
	var base := hex_where(func(h): return st.build_check("airbase", h) == "")
	var ab := st.build("airbase", base)
	var seas: Array = []
	for i in 12:
		var h := hex_where(func(x): return st.is_water(x) and st.visible_hexes.has(x) and st.unit_at(x).is_empty(), i * 2)
		if h != Hex.INVALID and not seas.has(h):
			seas.append(h)
	var cs: Array = st.carriers.values()
	for i in 2:
		cs[i]["pos"] = seas[i * 3]
	st.compute_visibility()
	game.sync_view()
	await tap(hex_screen(base))
	await tap(center_of(find_button(game.hud._info_box, "Air Strike")))
	check(game.mode == game.Mode.STRIKE and bar.visible, "an air strike with two targets asks which")
	await tap(hex_screen(cs[1]["pos"]))
	check(not ab.get("fired", false) and bar.go.text == "Strike" and bar.title.text.contains(cs[1].get("name", "carrier")), "one tap launches nothing and names the target (%s)" % bar.title.text)
	await tap(hex_screen(cs[1]["pos"]))
	await quiet()
	check(ab.get("fired", false) and not bar.visible, "the second launches it")
	for i in 2:   # out of the way again
		cs[i]["pos"] = Vector2i(-50 - i, 0)
	st.compute_visibility()
	game.sync_view()
	# A squadron: a tap selects it, two move it, two attack.
	var u := st.produce(ab["id"], "interceptor")
	u["new"] = false
	u["moved"] = false
	game.sync_view()
	await quiet()
	await tap(hex_screen(base))
	check(game.mode == game.Mode.UNIT and bar.visible and bar.title.text == Defs.unit_name("interceptor"), "one tap selects a squadron, and the bar shows it has orders")
	var dest := Hex.INVALID
	for h in game._reach:
		if on_map(hex_screen(h)) and Hex.distance(h, base) >= 2 and st.structure_at(h).is_empty():
			dest = h
			break
	await tap(hex_screen(dest))
	check(u["pos"] == base and bar.go.text == "Move here", "one tap on a highlighted hex moves nothing")
	await tap(hex_screen(dest))
	await wait(0.4)
	check(u["pos"] == dest, "the second moves it")
	var near := Hex.INVALID
	for nb in Hex.neighbors(dest):
		if st.tiles.has(nb) and on_map(hex_screen(nb)) and st.unit_at(nb).is_empty():
			near = nb
	var e := st._add_enemy("bomber", near, "East")
	st.compute_visibility()
	game.sync_view()
	await tap(hex_screen(dest))
	var plane: Vector2 = game.get_viewport().get_canvas_transform() * game.e_nodes[e["id"]].position
	await tap(plane)
	check(not u["attacked"] and bar.go.text == "Attack" and bar.title.text.contains(Defs.enemy_name("bomber")), "one tap on a bomber attacks nothing and names it")
	await tap(plane)
	await quiet()
	check(not st.units.has(u["id"]) or u["attacked"], "the second attacks")
	# Letting go of a unit.
	u = st.produce(ab["id"], "interceptor")
	u["new"] = false
	u["moved"] = false
	game.sync_view()
	await tap(hex_screen(base))
	await tap(center_of(bar.cancel_key))
	check(game.mode == game.Mode.IDLE and game.selected == Hex.INVALID and not bar.visible, "Cancel lets go of a selected squadron")
	await tap(hex_screen(base))
	var away := hex_where(func(h): return not game._reach.has(h) and st.is_water(h) and st.unit_at(h).is_empty(), 1)
	if away != Hex.INVALID:
		await tap(hex_screen(away))
		check(game.selected == away and not bar.visible, "so does a tap on a hex it has no business with")
	# Its airbase demolished, a squadron has no orders left to offer.
	game.cancel()
	game.cancel()
	await tap(hex_screen(base))
	check(game.mode == game.Mode.UNIT and bar.visible, "the squadron has orders")
	await demolish()
	check(st.structure_at(base).is_empty() and not bar.visible, "until its airbase is demolished")
	# Zoomed out, an aircraft doesn't take the taps meant for the hex above it.
	game.cancel()
	game.cam.pinch(Vector2(760, 420), Vector2(760, 420), 0.01)
	game.cam.center_on(Hex.to_pixel(cap), true)
	await frames(4)
	var up := Vector2i(0, -1)
	var under := hex_where(func(h): return st.build_check("flak", h + up) == "" and st.unit_at(h).is_empty() and st.unit_at(h + up).is_empty())
	var plane2 := st._add_enemy("bomber", under, "East")
	st.compute_visibility()
	game.sync_view()
	await frames(3)
	await tap(hex_screen(under + up))
	check(game.selected == under + up, "zoomed out, a tap on the hex above an aircraft selects that hex")
	await tap(game.get_viewport().get_canvas_transform() * game.e_nodes[plane2["id"]].position)
	check(game.selected == under, "and a tap on the aircraft its own")
	await tap(center_of(game.hud.build_button("flak")))
	await tap(hex_screen(under + up) + Vector2(0, 14) * game.cam.zoom.x)
	check(game.aim == under + up, "while building, anywhere on the free hex aims at it")
	await tap(center_of(bar.cancel_key))
	st.enemies.erase(plane2["id"])
	game.sync_view()
	game.cam.pinch(Vector2(760, 420), Vector2(760, 420), 1.8)
	await frames(4)
	# The mouse, on the same PC, gives orders in one click as ever.
	await wait(0.5)
	n = st.structures.size()
	spot = hex_where(free, 1)
	await real_click(center_of(game.hud.build_button("flak")))
	await real_click(hex_screen(spot))
	check(st.structures.size() == n + 1 and Touch.on, "a mouse click still builds at once")


func _console_flow() -> void:
	print("- the console at touch size")
	await skirmish(4242)
	game.cam.center_on(Hex.to_pixel(st.capital()["pos"]), true)
	await never_touched()
	var hud = game.hud
	var cov: Button = hud._cov_btn
	hud.order_bar.clear()
	check(not Touch.on and not hud.map_keys.visible, "before the first touch the console is the mouse's")
	check(overlaps().is_empty(), "no panel covers another (%s)" % ", ".join(overlaps()))
	var before := console_now()
	# The first touch presses what it lands on, and only then does the console grow.
	var shown: bool = game.show_coverage
	await touch(0, center_of(cov), true)
	check(console_now() == before, "the console holds still under the first finger")
	await touch(0, center_of(cov), false)
	await frames(4)
	check(game.show_coverage != shown, "the key it landed on is pressed")
	check(Touch.on and hud.map_keys.visible and hud._build_buttons["flak"].size.y >= 44.0, "and then the console grows")
	await tap(center_of(cov))
	for units in [Vector2(1600, 900), Vector2(1600, 1000), Vector2(1600, 1067), Vector2(1600, 2400)]:   # the last: a tablet held upright
		await view(units)
		var at := "at %d x %d" % [units.x, units.y]
		game._select(st.capital()["pos"])
		await tap(center_of(hud.build_button("flak")))
		if not hud._aid.visible:
			await tap(center_of(hud._aid_btn))
		await frames(4)
		check(small_keys(hud).is_empty(), "every key is big enough for a finger %s (%s)" % [at, ", ".join(small_keys(hud))])
		check(overlaps().is_empty(), "and no panel covers another %s (%s)" % [at, ", ".join(overlaps())])
		await tap(center_of(hud.order_bar.cancel_key))
	check(hud._log_panel.get_global_rect().size.y >= 119.0, "the log keeps room to read")
	await view(Vector2(1600, 900))
	for sel in ["nothing", "the capital"]:
		game.cancel()
		if sel != "nothing":
			game._select(st.capital()["pos"])
		await frames(2)
		check(mouse_words(hud).is_empty(), "with %s selected, no text names a key or a click (%s)" % [sel, " | ".join(mouse_words(hud))])
	check(not hud.find_children("*", "Control", true, false).any(func(c): return c.is_visible_in_tree() and _mouse_words.search(c.tooltip_text) != null), "nor does any explanation")
	# The map keys.
	var cam = game.cam
	var z: float = cam.target_zoom
	await tap(center_of(hud.map_keys.get_child(0)))
	check(cam.target_zoom > z * 1.1, "the first map key zooms in")
	await tap(center_of(hud.map_keys.get_child(1)))
	check(absf(cam.target_zoom - z) < 0.01, "the second zooms out")
	await swipe(Vector2(900, 420), Vector2(700, 300))
	await tap(center_of(hud.map_keys.get_child(2)))
	await wait(1.2)
	check(cam.position.distance_to(Hex.to_pixel(st.capital()["pos"])) < 40.0, "the third goes to the capital")
	st.supplies = 500
	var base := hex_where(func(h): return st.build_check("airbase", h) == "")
	var ab := st.build("airbase", base)
	var u := st.produce(ab["id"], "interceptor")
	u["new"] = false
	u["moved"] = false
	game.sync_view()
	await tap(center_of(hud.map_keys.get_child(3)))
	check(game.selected_unit == u["id"], "the fourth selects the next unit with orders left")
	game.cancel()
	game.cancel()
	# Off again: exactly the console from before.
	st.structures.erase(ab["id"])
	st.units.erase(u["id"])
	Settings.set_and_save("touch_controls", 0)
	game.sync_view()
	await wait(0.6)
	var after := console_now()
	var changed: Array = []
	for k in before:
		if after.has(k) and k.get_concatenated_names().contains("Label") == false and after[k][1] != before[k][1]:
			changed.append("%s %s -> %s" % [k, before[k], after[k]])
	check(changed.is_empty() and not hud.map_keys.visible, "turned off in Settings, the console is the mouse's again (%s)" % ", ".join(changed.slice(0, 4)))
	check(hud._research_btn.text == "Research [R]" and cov.text == "Coverage [V]", "with its key names back")
	check(overlaps().is_empty(), "and nothing overlapping (%s)" % ", ".join(overlaps()))
	Settings.set_and_save("touch_controls", -1)


func _panels_flow() -> void:
	print("- scrolling and explanations")
	await skirmish(4242)
	var hud = game.hud
	# A long text follows the finger.
	await tap(center_of(find_button(hud, "Menu")))
	await wait(0.3)
	await tap(center_of(find_button(game._modal, "How to Play")))
	await wait(0.3)
	var help: Node = game.ui.get_child(-1)
	var text := scroller(help)
	var mid := center_of(text)
	var bar := text.get_v_scroll_bar()
	await swipe(mid + Vector2(0, 100), mid - Vector2(0, 100))
	check(absf(bar.value - 200.0) < 12.0, "a finger dragged up a long text scrolls it as far as the finger went (%d)" % bar.value)
	await swipe(mid - Vector2(0, 100), mid + Vector2(0, 40))
	check(absf(bar.value - 60.0) < 14.0, "and back down (%d)" % bar.value)
	bar.value = 0
	_send_touch(0, mid, true)
	await slide(0, mid, mid + Vector2(10, -8), 1)
	await slide(0, mid + Vector2(10, -8), mid + Vector2(14, -200))
	await wait(0.15)
	await touch(0, mid + Vector2(14, -200), false)
	check(absf(bar.value - 200.0) < 14.0, "a drag that starts a little sideways scrolls too (%d)" % bar.value)
	bar.value = 0
	await swipe(mid, mid + Vector2(200, -6))
	check(bar.value == 0.0, "one that goes across doesn't")
	await flick(mid + Vector2(0, 120), mid - Vector2(0, 120), 1)
	var at := bar.value
	await wait(0.15)
	check(bar.value > at + 4.0, "a flick lets it glide on")
	await touch(0, mid, true)
	at = bar.value
	await wait(0.15)
	check(bar.value == at, "until the next touch")
	await touch(0, mid, false)
	bar.value = 0
	_send_touch(0, mid + Vector2(0, 120), true)
	_send_drag(0, mid - Vector2(0, 120))
	_send_touch(0, mid - Vector2(0, 120), false)
	await frames(1)
	at = bar.value
	await wait(0.15)
	check(absf(at - 240.0) < 12.0 and bar.value > at + 4.0 and bar.value < 1200.0, "so does one that arrives in one instant, after a frame that hung (%d, then %d)" % [at, bar.value])
	await tap(center_of(find_button(help, "Close")))
	await wait(0.3)
	await tap(center_of(find_button(game._modal, "Resume")))
	await wait(0.3)
	# A list of keys: a drag scrolls and presses nothing.
	await tap(center_of(hud._intel_btn))
	await wait(0.4)
	var codex = game._modal
	var list := scroller(codex)
	check(list != null, "the Intel Archive has more entries than fit")
	var shown: String = codex._detail.text
	mid = center_of(list)
	await swipe(mid + Vector2(0, 120), mid - Vector2(0, 100))
	check(list.scroll_vertical > 150 and codex._detail.text == shown, "a drag that starts on an entry scrolls the list and opens nothing (%d)" % list.scroll_vertical)
	var seen := list.get_global_rect()
	var entry: Button = null
	for b in list.find_children("*", "Button", true, false):
		var r: Rect2 = b.get_global_rect()
		if r.position.y > seen.position.y and r.end.y < seen.end.y and not shown.contains(b.text):
			entry = b
	check(entry != null, "another entry is in view")
	if entry != null:
		await tap(center_of(entry))
		check(codex._detail.text.contains(entry.text), "a tap opens it (%s)" % entry.text)
	list.scroll_vertical = 0
	await frames(2)
	shown = codex._detail.text
	await flick(mid + Vector2(0, 90), mid - Vector2(0, 90), 0)
	await tap(mid)
	at = list.get_v_scroll_bar().value
	check(at > 100.0 and at < list.get_v_scroll_bar().max_value - list.size.y - 5.0 and codex._detail.text == shown, "a tap that stops a gliding list opens nothing")
	# The dialog goes away with its list still gliding, and a finger lands the very next moment.
	var radar: Button = hud.build_button("radar")
	var tip: Control = Touch.tip
	list.scroll_vertical = 0
	await flick(mid + Vector2(0, 90), mid - Vector2(0, 90), 1)
	game._modal = null
	codex.queue_free()
	await touch(0, center_of(radar), true)
	await wait(0.6)
	check(tip.visible, "a finger that lands as a gliding list goes away is read like any other")
	await touch(0, center_of(radar), false)
	# Holding a key explains it and does not press it.
	await touch(0, center_of(radar), true)
	await wait(0.6)
	check(tip.visible and Touch.tip_text().contains(Defs.structure_name("radar")), "holding Radar Station explains it")
	check(not tip.get_global_rect().has_point(center_of(radar)) and root.get_visible_rect().encloses(tip.get_global_rect()), "beside the finger, on the screen (%s)" % tip.get_global_rect())
	check(not radar.button_pressed and radar.get_draw_mode() != BaseButton.DRAW_PRESSED, "and lets go of the key")
	await wait(0.6)
	check(not godot_tip() and tip.visible, "with no second text from Godot, however long it is held")
	await touch(0, center_of(radar), false)
	check(game.mode == game.Mode.IDLE and tip.visible, "lifting starts no building, and the text stays to be read")
	await tap(center_of(radar))
	check(game.mode == game.Mode.BUILD and not tip.visible, "the next touch clears it, and a plain tap still presses")
	await tap(center_of(radar))
	await touch(0, center_of(hud.build_button("sam")), true)
	await wait(0.6)
	check(tip.visible and Touch.tip_text().contains("LOCKED"), "a key that is switched off says why")
	await touch(0, center_of(hud.build_button("sam")), false)
	var gauge: Control = hud._chips["resolve"][3]
	await tap(center_of(gauge))
	check(tip.visible and Touch.tip_text().contains("Resolve"), "a gauge explains itself at a tap")
	check(tip.get_global_rect().position.y > center_of(gauge).y - 40.0, "beside the finger, where there is no room above it")
	await wait(1.0)
	check(tip.visible, "long enough to read")
	await touch(0, Vector2(800, 420), true)
	check(not tip.visible, "and a touch on the map clears it too")
	await touch(0, Vector2(800, 420), false)
	await frames(2)
	check(root.gui_get_hovered_control() == null, "nothing stays lit after a finger lifts")
	for what in ["a click", "a key", "another program in front"]:
		await tap(center_of(gauge))
		check(tip.visible, "explained again")
		if what == "a click":
			await wait(0.5)
			await real_click(Vector2(800, 420))
		elif what == "a key":
			await press_key(KEY_G)
			await press_key(KEY_G)
		else:
			Touch.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		await frames(2)
		check(not tip.visible, "%s takes it away" % what)
	game.cancel()
	# A slow press on a key with nothing to explain is still a press.
	var turn: int = st.turn
	Settings.skip_animations = true
	await touch(0, center_of(hud._end_btn), true)
	await wait(0.7)
	await touch(0, center_of(hud._end_btn), false)
	await until(func(): return st.turn > turn, 10.0)
	check(st.turn > turn, "a slow press on END TURN still ends the turn")
	Settings.skip_animations = false


func _dialogs_flow() -> void:
	print("- every dialog by touch")
	change_scene_to_file("res://Scenes/Main.tscn")
	await wait(0.8)
	var menu = current_scene
	for d in [["Settings", "Done"], ["How to Play", "Close"], ["Campaign", "Back"]]:
		await tap(center_of(find_button(menu, d[0])))
		await check_dialog(menu._modal, d[0])
		if d[0] == "Settings":
			var ob: OptionButton = menu._modal.touch_choice
			await tap(center_of(ob))
			await wait(0.2)
			check(ob.get_popup().size.y / float(ob.item_count) >= 44.0, "the rows of a drop-down suit a finger")
			ob.get_popup().hide()
		await tap(center_of(find_button(menu._modal, d[1])))
		await wait(0.35)
		check(not is_instance_valid(menu._modal), "%s closes by touch" % d[0])
	# The map seed, on a number pad.
	await tap(center_of(find_button(menu, "Skirmish")))
	await wait(0.4)
	var seed_field: LineEdit = menu._seed_edit
	var was := seed_field.text
	await tap(center_of(seed_field))
	await check_dialog(menu._modal, "the number pad")
	var pad = menu._modal
	check(is_a(pad, "NumberPad") and not seed_field.has_focus(), "tapping the seed opens a number pad")
	if is_a(pad, "NumberPad"):
		for n in ["4", "2", "4", "2"]:
			await tap(center_of(find_button(pad, n)))
		check(pad.value == "4242", "digits replace the old seed (%s)" % pad.value)
		await tap(center_of(find_button(pad, "Delete")))
		check(pad.value == "424", "Delete takes one back")
		await tap(center_of(find_button(pad, "2")))
		await tap(center_of(find_button(pad, "Done")))
		await wait(0.3)
		check(seed_field.text == "4242", "Done puts it in the field")
		await tap(center_of(seed_field))
		await wait(0.3)
		pad = menu._modal
		for i in 12:
			await tap(center_of(find_button(pad, "9")))
		check(pad.value.length() == 9, "nine digits at most")
		for i in 9:
			await tap(center_of(find_button(pad, "Delete")))
		check(pad.value == "" and find_button(pad, "Done").disabled, "an empty seed can't be taken")
		await tap(center_of(find_button(pad, "Random")))
		check(pad.value.is_valid_int() and int(pad.value) > 0, "Random picks one")
		await tap(center_of(find_button(pad, "Cancel")))
		await wait(0.3)
		check(seed_field.text == "4242", "Cancel keeps the seed (was %s)" % was)
	# In the game.
	await skirmish(4242)
	var hud = game.hud
	for d in [["Research", hud._research_btn, "Close"], ["Cyber Ops", hud._ops_btn, "Close"], ["Intel Archive", hud._intel_btn, "Close"], ["the menu", find_button(hud, "Menu"), "Resume"]]:
		await tap(center_of(d[1]))
		await check_dialog(game._modal, d[0])
		await tap(center_of(find_button(game._modal, d[2])))
		await wait(0.35)
		check(not is_instance_valid(game._modal), "%s closes by touch" % d[0])
	# A decision can wait.
	st.story._start_situation(st, "inspection")
	game._directive_deferred = false
	hud.refresh()
	await until(func(): return Time.get_ticks_msec() >= game._end_lock_ms, 2.0)
	await tap(center_of(hud._end_btn))
	await check_dialog(game._modal, "a decision")
	await tap(center_of(find_button(game._modal, "Decide later")))
	await wait(0.35)
	check(not is_instance_valid(game._modal) and st.story.pending != "", "Decide later closes it with the decision still to make")
	# The end of a skirmish.
	st.result = "defeat"
	st.result_reason = "The capital has fallen."
	st.phase = "over"
	game._show_game_over()
	await until(func(): return is_a(game._modal, "GameOverPanel"), 5.0)
	await check_dialog(game._modal, "the summary")
	# A story and a mission.
	Session.reset_campaign()
	Session.start_mission("live_fire")
	await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null and not current_scene.state.mission.is_empty(), 8.0)
	await wait(1.0)
	game = current_scene
	st = game.state
	await check_dialog(game._modal, "the prologue")
	var story = game._modal
	if is_a(story, "StoryPanel"):
		await tap(center_of(find_button(story, "Next")))
		await tap(center_of(find_button(story, "Next")))
		check(story.page == 2, "Next turns the story's pages")
		await tap(center_of(find_button(story, "◂")))
		check(story.page == 1, "and Back turns them back")
		await tap(center_of(find_button(story, "Skip")))
		await wait(0.4)
	await check_dialog(game._modal, "the briefing")
	await tap(center_of(find_button(game._modal, "Begin")))
	await quiet()
	st.result = "victory"
	st.result_reason = "Held."
	st.phase = "over"
	game._show_game_over()
	await until(func(): return is_a(game._modal, "DebriefPanel"), 5.0)
	await check_dialog(game._modal, "the debrief")
	# A swipe over the debrief's source links opens none of them.
	var sc := scroller(game._modal)
	var body: RichTextLabel = sc.find_children("*", "RichTextLabel", true, false)[0]
	for c in body.meta_clicked.get_connections():
		body.meta_clicked.disconnect(c["callable"])   # no browser here
	var opened := [0]
	body.meta_clicked.connect(func(_m): opened[0] += 1)
	var lines := ""
	for i in 80:
		lines += "[url=https://example.org/%d]A source link all the way across this line of the debrief, number %d[/url]\n" % [i, i]
	body.text = lines
	await frames(4)
	var on := Vector2(sc.get_global_rect().position.x + 160, center_of(sc).y)
	await swipe(on + Vector2(0, 100), on - Vector2(0, 100))
	check(sc.scroll_vertical > 150 and opened[0] == 0, "a swipe over source links scrolls and opens none (%d, %d)" % [sc.scroll_vertical, opened[0]])
	await tap(on)
	check(opened[0] == 1, "a tap on one opens it")
	Session.reset_campaign()


func _training_flow() -> void:
	print("- field training by touch")
	Settings.tutorial_done = false
	Session.delete_save()
	change_scene_to_file("res://Scenes/Main.tscn")
	await wait(0.8)
	await tap(center_of(find_button(current_scene, "Field Training")))
	await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null)
	await wait(1.2)
	game = current_scene
	st = game.state
	var coach = game.tutorial
	check(coach != null and coach.is_active(), "a tap starts Field Training")
	var hud = game.hud
	var step := func() -> String: return coach.STEPS[coach.step]["id"]
	check(step.call() == "situation" and mouse_words(coach).is_empty(), "its first step names no key or click (%s)" % " | ".join(mouse_words(coach)))
	check(small_keys(coach).is_empty(), "and its keys suit a finger (%s)" % ", ".join(small_keys(coach)))
	check(overlaps().is_empty(), "its panel covers none of the console (%s)" % ", ".join(overlaps()))
	await tap(hex_screen(st.capital()["pos"]))
	await wait(0.3)
	check(step.call() == "camera" and mouse_words(coach).is_empty(), "a tap on the capital finds it (%s)" % " | ".join(mouse_words(coach)))
	await swipe(Vector2(900, 420), Vector2(700, 320))
	await pinch(Vector2(760, 400), 100, 130)
	await wait(0.3)
	check(step.call() == "build" and mouse_words(coach).is_empty(), "a drag and a pinch look around (%s)" % " | ".join(mouse_words(coach)))
	await tap(center_of(hud.map_keys.get_child(2)))
	await wait(1.0)
	var site: Vector2i = coach.highlight_hexes[0]
	await tap(center_of(hud.build_button("flak")))
	await tap(hex_screen(site))
	check(step.call() == "build", "one tap on the marked hex only looks")
	await tap(hex_screen(site))
	await wait(0.3)
	check(st.structure_at(site).get("kind", "") == "flak" and step.call() == "coverage" and mouse_words(coach).is_empty(), "the second builds there (%s)" % " | ".join(mouse_words(coach)))
	await tap(center_of(hud._cov_btn))
	await wait(0.3)
	check(step.call() == "objective" and mouse_words(coach).is_empty(), "a tap on Coverage shows it (%s)" % " | ".join(mouse_words(coach)))
	await tap(center_of(hud._end_btn))
	await until(func(): return game.tutorial == null, 5.0)
	check(Settings.tutorial_done and hud._log_panel.visible and hud._aid.visible, "a tap on END TURN completes the training, and the log and the player aid are back")
	await until(func(): return st.turn == 2 and not game._animating, 40.0)
	check(st.turn == 2, "and the war goes on")


## Ends turns by touch, tapping away what comes up, until `cond` holds.
func play_until(cond: Callable, turns: int) -> void:
	for i in turns:
		if cond.call():
			return   # at once: the enemy phase may still be playing
		await quiet()
		if cond.call() or is_a(game._modal, "DirectivePanel") or st.result != "":
			return
		await until(func(): return Time.get_ticks_msec() >= game._end_lock_ms, 3.0)
		var t: int = st.turn
		await tap(center_of(game.hud._end_btn))
		await until(func(): return is_a(game._modal, "DirectivePanel") or cond.call() or (st.turn > t and not game._animating), 40.0)


## Plays on by touch until the game is decided, as a beginner might: guns and radars near the capital
## while supplies last, every call, hint and decision answered, then END TURN. Says what it did.
func play_to_end(turns: int = 60) -> Dictionary:
	var did := {"built": 0, "decided": 0}
	var hud = game.hud
	var aid: int = Settings.show_aid
	Settings.skip_animations = true
	if hud._aid.visible:
		await tap(center_of(hud._aid_btn))   # it lies over part of the map
	for i in turns:
		await quiet()
		if is_a(game._modal, "DirectivePanel"):
			await wait(0.3)
			var asked: String = st.story.pending
			for b in game._modal.find_children("*", "Button", true, false):
				if b.text == "Choose" and not b.disabled:
					await tap(center_of(b))
					break
			await wait(0.3)
			did["decided"] += 1 if st.story.pending != asked else 0
			await quiet()
		await tap(center_of(hud.map_keys.get_child(2)))   # back to the capital
		await until(func(): return not game.cam._gliding, 3.0)
		for kind in ["flak", "radar"]:
			var spot := hex_where(func(h): return st.build_check(kind, h) == "")
			if st.supplies < st.build_cost(kind) or spot == Hex.INVALID:
				continue
			var n: int = st.structures.size()
			await tap(center_of(hud.build_button(kind)))
			await tap(hex_screen(spot))
			await tap(hex_screen(spot))
			did["built"] += st.structures.size() - n
			if hud.order_bar.visible:
				await tap(center_of(hud.order_bar.cancel_key))
		await until(func(): return Time.get_ticks_msec() >= game._end_lock_ms, 3.0)
		var t: int = st.turn
		await tap(center_of(hud._end_btn))
		await until(func(): return st.result != "" or is_a(game._modal, "DirectivePanel") or (st.turn > t and not game._animating), 40.0)
		if st.result != "":
			break
	await until(func(): return is_a(game._modal, "DebriefPanel") or is_a(game._modal, "GameOverPanel"), 10.0)
	Settings.skip_animations = false
	Settings.set_and_save("show_aid", aid)   # the game remembers that it was hidden
	return did


func _turns_flow() -> void:
	print("- turns by touch")
	await skirmish(24681)
	var hud = game.hud
	st.supplies = 400
	# The first raid is announced on a card; a tap takes it away.
	Settings.set_and_save("anim_speed", 1.0)
	await play_until(func(): return hud.wave_alert_visible(), 5)
	Engine.time_scale = 0.2   # the raid must still be playing for the checks after this, on a slow machine too
	check(hud.wave_alert_visible(), "a raid is announced")
	check(mouse_words(hud._wave_panel).is_empty(), "the announcement names no key or click (%s)" % " | ".join(mouse_words(hud._wave_panel)))
	await tap(center_of(hud._wave_panel))
	check(not hud.wave_alert_visible(), "a tap takes it away")
	check(game._animating and hud._end_btn.text.begins_with("SKIP"), "the enemy phase is playing")
	check(not hud._end_sub.text.contains("tap"), "and nothing says to tap where a tap does nothing (%s)" % hud._end_sub.text)
	var from: Vector2 = game.cam.position
	_send_touch(0, Vector2(900, 420), true)
	await slide(0, Vector2(900, 420), Vector2(700, 340), 4)
	await touch(0, Vector2(700, 340), false)
	check(game._animating and game.cam.position.distance_to(from) > 40.0, "the map can be moved while it plays")
	await tap(Vector2(760, 420))
	check(game._animating and game.mode == game.Mode.BUSY, "but takes no orders")
	Engine.time_scale = 1.0
	await tap(center_of(hud._end_btn))
	var t0 := Time.get_ticks_msec()
	await until(func(): return not game._animating, 20.0)
	check(Time.get_ticks_msec() - t0 < 6000, "a tap on SKIP cuts it short")
	Settings.set_and_save("anim_speed", 4.0)
	# Decisions.
	Settings.skip_animations = true
	await play_until(func(): return is_a(game._modal, "DirectivePanel"), 6)
	check(is_a(game._modal, "DirectivePanel"), "a decision comes up")
	if is_a(game._modal, "DirectivePanel"):
		await wait(0.4)
		var asked: String = st.story.pending
		for b in game._modal.find_children("*", "Button", true, false):
			if b.text == "Choose" and not b.disabled:
				await tap(center_of(b))
				break
		await wait(0.4)
		check(st.story.pending != asked and st.story.choices.has(asked), "a tap on Choose decides it")
	Settings.skip_animations = false
	for i in 3:
		await quiet()
		if is_a(game._modal, "DirectivePanel"):
			await wait(0.4)
			await tap(center_of(find_button(game._modal, "Decide later")))
			await wait(0.4)
	# A raid whose make-up is known shows what is coming; its pictures explain themselves.
	hud.wave_alert({"wave": 2, "total": 8, "count": 2, "sector": "North", "composition": {"bomber": 2}, "doctrine": "Bombers."}, 30.0)
	await wait(0.5)
	var picture: Control = null
	for c in hud._wave_box.find_children("*", "HBoxContainer", true, false):
		if c.tooltip_text != "":
			picture = c
	await touch(0, center_of(picture), true)
	await wait(0.6)
	check(Touch.tip.visible and Touch.tip_text() == Defs.enemy_name("bomber") and hud.wave_alert_visible(), "a finger held on an aircraft of the announcement names it")
	await touch(0, center_of(picture), false)
	check(hud.wave_alert_visible(), "and leaves the announcement up")
	await tap(center_of(hud._wave_panel))
	check(not hud.wave_alert_visible(), "a tap takes it away")
	# The hints of a first game.
	Settings.tutorial_hints = true
	for h in ["hint_start", "hint_research", "hint_intent", "hint_units"]:
		st.story.flags.erase(h)
	st.rp = 50
	hud.hide_hint()
	game._maybe_hint()
	await frames(4)
	check(hud.hint_visible(), "a first game gets hints")
	for i in 8:   # closing one brings up the next that applies
		if not hud.hint_visible():
			break
		check(mouse_words(hud._hint).is_empty(), "this one names no key or click: %s" % hud._hint_label.get_parsed_text().left(34))
		await tap(center_of(find_button(hud._hint, "Got it")))
		await frames(4)
	check(not hud.hint_visible(), "taps on Got it close them all")
	Settings.tutorial_hints = false


func _mission_flow() -> void:
	print("- a campaign mission by touch")
	Settings.tutorial_hints = true
	Session.delete_save()
	Session.reset_campaign()
	change_scene_to_file("res://Scenes/Main.tscn")
	await wait(0.8)
	await tap(center_of(find_button(current_scene, "Campaign")))
	await wait(0.4)
	await tap(center_of(find_button(current_scene._modal, "Play")))
	await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null and String(current_scene.state.mission.get("id", "")) == "live_fire")
	await wait(1.2)
	game = current_scene
	st = game.state
	var story = game._modal
	check(is_a(story, "StoryPanel"), "Mission 1 opens with the prologue")
	for i in story.pages.size() - 1:
		await tap(center_of(find_button(story, "Next")))
	await tap(center_of(find_button(story, "To the briefing")))
	await wait(0.6)
	check(is_a(game._modal, "BriefingPanel"), "its last page leads to the briefing")
	await tap(center_of(find_button(game._modal, "Begin")))
	await wait(0.5)
	var hud = game.hud
	await until(func(): return hud.hint_visible(), 3.0)
	check(hud.hint_visible() and hud._hint_label.get_parsed_text().contains("tap it again to build") and mouse_words(hud._hint).is_empty(), "the first tip tells a finger what to do (%s)" % " | ".join(mouse_words(hud._hint)))
	check(overlaps().is_empty(), "the mission's console has nothing overlapping (%s)" % ", ".join(overlaps()))
	await quiet()
	var spot := hex_where(func(h): return st.build_check("flak", h) == "")
	await tap(center_of(hud.build_button("flak")))
	await tap(hex_screen(spot))
	await tap(hex_screen(spot))
	check(st.structure_at(spot).get("kind", "") == "flak", "guns go up in two taps")
	Settings.skip_animations = true
	await until(func(): return Time.get_ticks_msec() >= game._end_lock_ms, 2.0)
	await tap(center_of(hud._end_btn))
	await until(func(): return st.turn == 2 and not game._animating, 40.0)
	check(st.turn == 2, "the turn ends")
	var did: Dictionary = await play_to_end()
	check(st.result != "" and is_a(game._modal, "DebriefPanel"), "the mission is played to its end by touch: %s on turn %d, %d more sites built" % [st.result, st.turn, did["built"]])
	await check_dialog(game._modal, "the debrief")
	await tap(center_of(find_button(game._modal, "Campaign")))
	await until(func(): return current_scene != null and is_a(current_scene.get("_modal"), "CampaignPanel"), 8.0)
	check(is_a(current_scene.get("_modal"), "CampaignPanel"), "the debrief leads back to the campaign")
	Settings.skip_animations = false
	Settings.tutorial_hints = false
	Session.reset_campaign()
	Session.delete_save()


## Every key on screen under `node` that is off the screen, or hidden in a scroll area.
func out_of_reach(node: Node) -> Array:
	var out: Array = []
	for b in node.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not root.get_visible_rect().grow(0.5).encloses(b.get_global_rect()):
			out.append(b.text)
	return out


## Turns the mouse wheel down over a point.
func wheel_down(pos: Vector2, times: int) -> void:
	Input.warp_mouse(root.get_final_transform() * pos)
	await frames(2)
	for i in times:
		_send_mouse(root.get_final_transform() * pos, MOUSE_BUTTON_WHEEL_DOWN, true)
		_send_mouse(root.get_final_transform() * pos, MOUSE_BUTTON_WHEEL_DOWN, false)
		await frames(1)
	await frames(3)


## A player near the end: five missions won, a game saved. The title and the mission list are fuller.
func _finished_flow() -> void:
	print("- a nearly finished campaign and a saved game")
	Session.reset_campaign()
	change_scene_to_file("res://Scenes/Main.tscn")
	await wait(0.9)
	await real_click(center_of(find_button(current_scene, "Campaign")))
	await wait(0.5)
	var fresh: Rect2 = current_scene._modal.panel.get_global_rect()
	check(scroller(current_scene._modal) == null and root.get_visible_rect().encloses(fresh), "a new player's mission list shows whole, with nothing to scroll (%s)" % fresh)
	for id in Missions.ORDER.slice(0, 5):
		Session.record_mission(id, true, 3, 2500, [0, 1])
	await skirmish(4242)
	Session.save_game(st)
	var last: String = Missions.ORDER[5]
	for on in [0, 1]:
		var how := "by touch" if on == 1 else "with the mouse"
		Settings.set_and_save("touch_controls", on)
		change_scene_to_file("res://Scenes/Main.tscn")
		await wait(0.9)
		check(find_button(current_scene, "Continue") != null, "the title offers to continue")
		check(out_of_reach(current_scene).is_empty(), "every key of the title is on the screen %s (%s)" % [how, ", ".join(out_of_reach(current_scene))])
		if on == 1:
			await view(Vector2(1600, 2560))   # an upright tablet, turned once the list is open
		var open := find_button(current_scene, "Campaign")
		if on == 1:
			await tap(center_of(open))
		else:
			await real_click(center_of(open))
		await wait(0.5)
		var list = current_scene._modal
		if on == 1:
			check(scroller(list) == null, "upright, the whole mission list shows")
			await view(Vector2(1600, 900))
		check(root.get_visible_rect().grow(0.5).encloses(list.panel.get_global_rect()), "the mission list fits the screen %s (%s)" % [how, list.panel.get_global_rect()])
		check(root.get_visible_rect().encloses(find_button(list, "Back").get_global_rect()), "with its Back key in reach")
		var area := scroller(list)
		check(area != null, "and scrolls")
		if area == null:
			continue
		if on == 1:
			await swipe(center_of(area) + Vector2(0, 200), center_of(area) - Vector2(0, 200))
			await swipe(center_of(area) + Vector2(0, 200), center_of(area) - Vector2(0, 200))
		else:
			await wheel_down(center_of(area), 12)
		var play: Button = null
		for b in list.find_children("*", "Button", true, false):
			if b.text == "Play":
				play = b
		check(play != null and area.get_global_rect().grow(1.0).encloses(play.get_global_rect()), "down to the last mission's Play key %s" % how)
		if play == null:
			continue
		if on == 1:
			await tap(center_of(play))
			await wait(0.3)
			await tap(center_of(find_button(current_scene, "Start anyway")))   # over the saved game
			await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null and String(current_scene.state.mission.get("id", "")) == last)
			check(current_scene.has_method("end_turn") and String(current_scene.state.mission.get("id", "")) == last, "which starts it")
	Settings.set_and_save("touch_controls", -1)
	Session.reset_campaign()
	Session.delete_save()


## A whole skirmish, from the title to its summary and back, with a first game's hints on.
func _skirmish_flow() -> void:
	print("- a whole skirmish by touch")
	Settings.tutorial_hints = true
	Session.delete_save()
	change_scene_to_file("res://Scenes/Main.tscn")
	await wait(0.8)
	await tap(center_of(find_button(current_scene, "Skirmish")))
	await wait(0.4)
	await tap(center_of(find_button(current_scene, "Recruit")))   # after a first skirmish the title suggests Regular
	await tap(center_of(current_scene._seed_edit))
	await wait(0.4)
	var pad = current_scene._modal
	for digit in ["4", "2", "4", "2"]:
		await tap(center_of(find_button(pad, digit)))
	await tap(center_of(find_button(pad, "Done")))
	await wait(0.4)
	await tap(center_of(find_button(current_scene, "Deploy")))
	await until(func(): return current_scene != null and current_scene.has_method("end_turn") and current_scene.state != null)
	await wait(0.9)
	game = current_scene
	st = game.state
	check(st.seed_value == 4242 and st.difficulty == "recruit", "the title starts the skirmish that was asked for (%s, seed %d)" % [st.difficulty, st.seed_value])
	var did: Dictionary = await play_to_end()
	check(st.result != "" and is_a(game._modal, "GameOverPanel"), "it is played to its end by touch: %s on turn %d after %d of %d waves" % [st.result, st.turn, st.wave, st.waves_total])
	check(did["built"] > 5 and did["decided"] > 0, "with orders and decisions on the way (%d sites built, %d decisions)" % [did["built"], did["decided"]])
	await check_dialog(game._modal, "the summary")
	await tap(center_of(find_button(game._modal, "Main Menu")))
	await until(func(): return current_scene != null and not current_scene.has_method("end_turn") and find_button(current_scene, "Skirmish") != null, 8.0)
	check(find_button(current_scene, "Skirmish") != null, "and its Main Menu key leads back to the title")
	Settings.tutorial_hints = false
