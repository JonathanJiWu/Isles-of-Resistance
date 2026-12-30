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

const FLOWS := ["title"]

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
