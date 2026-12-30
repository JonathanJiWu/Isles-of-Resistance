extends SceneTree
## Plays the real game with touch events (one finger, two fingers), asserting that every gesture has
## the expected effect. The mouse appears only where a check is about using both. Needs a rendered
## window, e.g. under Xvfb:
##   xvfb-run -a -s "-screen 0 1600x1100x24" godot --path . --resolution 1600x900 -s tests/touch_playtest.gd -- --sandbox
## Add --only=title,map to run just those flows. With --sandbox it uses separate save, score and
## settings files instead of the player's.
##
## Godot turns the first finger into a mouse as well, exactly as it does for a real touch, so keys
## and sliders are pressed the way a player presses them.

const FLOWS := ["title", "camera", "map"]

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
	Session.delete_save()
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


func touch(i: int, pos: Vector2, down: bool) -> void:
	_send_touch(i, pos, down)
	await frames(2)


## A tap lands and lifts in one go, so a slow machine can't turn it into a hold.
func tap(pos: Vector2) -> void:
	_send_touch(0, pos, true)
	_send_touch(0, pos, false)
	await frames(3)


## Moves a finger that is down, in steps, a frame apart.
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
	await touch(0, from, true)
	await slide(0, from, to)
	await wait(0.15)
	await touch(0, to, false)


## One finger from a to b, lifted in motion: the lift comes in the same instant as the last move.
func flick(from: Vector2, to: Vector2) -> void:
	await touch(0, from, true)
	await slide(0, from, from.lerp(to, 0.7), 3)
	var ev := InputEventScreenDrag.new()
	ev.position = root.get_final_transform() * to
	Input.parse_input_event(ev)
	_send_touch(0, to, false)
	await frames(2)


func pinch(centre: Vector2, r0: float, r1: float, steps: int = 8) -> void:
	await touch(0, centre - Vector2(r0, 0), true)
	await touch(1, centre + Vector2(r0, 0), true)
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
	var mv := InputEventMouseMotion.new()
	mv.position = pos
	mv.global_position = pos
	Input.parse_input_event(mv)
	await frames(2)
	for down in [true, false]:
		_send_mouse(pos, button, down)
		await frames(2)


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
	spy.queue_free()
	await frames(2)

	# The setting.
	var row: OptionButton = current_scene._modal.touch_choice
	check(row.text == "Automatic", "the setting starts at Automatic")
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
	await flick(a, a + Vector2(-220, 0))
	var moving: Vector2 = cam.position
	await wait(0.12)
	check(cam.position.distance_to(moving) > 1.0, "a flick lets it glide on")
	await touch(0, a, true)
	moving = cam.position
	await wait(0.2)
	check(cam.position == moving, "a finger that lands stops it")
	await wait(0.4)
	await touch(0, a, false)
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
	await touch(0, a, true)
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
	await touch(0, center_of(cov), true)
	await slide(0, center_of(cov), a)
	await touch(0, a, false)
	check(cam.position == at and game.show_coverage == shown, "a finger that starts on a key and slides off moves nothing and presses nothing")
	await touch(0, center_of(cov), true)
	await touch(1, a, true)
	await slide(1, a, a + Vector2(-60, 0))
	await wait(0.15)
	await touch(1, a + Vector2(-60, 0), false)
	check(cam.position != at, "with one finger on a key, a second one still moves the map")
	await touch(0, center_of(cov), false)
	check(game.show_coverage != shown, "and the key is pressed when its finger lifts")
	await tap(center_of(cov))
	# A dialog that opens under a finger ends the gesture.
	await touch(0, a, true)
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
	await warp(a)
	await frames(2)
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
