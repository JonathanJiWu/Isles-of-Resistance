extends "res://tests/touch_playtest.gd"
## Plays with touches that Windows itself makes (tests/touch_inject.ps1), not with simulated events:
## they take the whole way from the system's touch input through the window to the game, with every
## mouse event Windows adds to a touch. Windows only; run it from the project folder:
##   godot --path . --resolution 1600x900 -s tests/touch_windows.gd -- --sandbox

var _seen: Array = []
var _began := 0
var _looked := false


func _init() -> void:
	await process_frame
	Settings = root.get_node("/root/Settings")
	Session = root.get_node("/root/Session")
	Touch = root.get_node("/root/Touch")
	Settings.tutorial_hints = false
	Settings.tutorial_done = true
	Settings.touch_controls = -1
	Session.delete_save()
	root.window_input.connect(func(e):
		if e is InputEventMouseMotion:
			if e.device != InputEvent.DEVICE_ID_EMULATION:
				_seen.append(["mouse to %s by %s after %d ms" % [e.position.round(), e.relative.round(), Time.get_ticks_msec() - _began], 1])
			return
		var what: String = e.get_class().trim_prefix("InputEvent")
		if e is InputEventMouseButton:
			what += " %d" % e.button_index
		if e is InputEventMouse:
			what += " (Godot's)" if e.device == InputEvent.DEVICE_ID_EMULATION else " (Windows')"
		what += "" if e is InputEventScreenDrag else (" down" if e.is_pressed() else " up")
		if _seen.is_empty() or _seen[-1][0] != what:
			_seen.append([what, 1])
		else:
			_seen[-1][1] += 1)
	# Whatever else is on this desktop must not lie over the game: a touch goes to the window it hits.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	DisplayServer.window_move_to_foreground()
	await wait(0.5)
	if OS.get_environment("CI") == "true":
		# A fresh runner can still be showing Windows' own first-run screen, on top of everything.
		var c := on_screen(root.get_visible_rect().size * 0.5)
		var out: Array = []
		OS.execute("powershell.exe", powershell("clear", [c.x, c.y, OS.get_process_id()]), out, true)
		print("".join(out).strip_edges())
	print("screen %s, window at %s, %s, focused %s; touch screen reported: %s" % [DisplayServer.screen_get_size(), DisplayServer.window_get_position(), DisplayServer.window_get_size(), DisplayServer.window_is_focused(), DisplayServer.is_touchscreen_available()])
	await _play()
	Session.delete_save()
	print("")
	print("%d touch checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 or checks == 0 else 0)


## The arguments that have PowerShell run tests/touch_inject.ps1.
func powershell(what: String, numbers: Array) -> Array:
	return ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ProjectSettings.globalize_path("res://tests/touch_inject.ps1"), what] + numbers.map(func(n): return str(roundi(n)))


## Asks Windows for a gesture at points of the game's view, and waits until it has been made and seen.
func inject(gesture: String, numbers: Array) -> void:
	_seen = []
	_began = Time.get_ticks_msec()
	var pid := OS.create_process("powershell.exe", powershell(gesture, numbers))
	await until(func(): return not OS.is_process_running(pid), 60.0)
	check(OS.get_process_exit_code(pid) == 0, "Windows makes the %s" % gesture)
	await wait(0.3)
	print("    events: ", ", ".join(_seen.map(func(s): return s[0] if s[1] == 1 else "%s x%d" % s)))
	if _seen.is_empty() and not _looked:
		_looked = true
		var out: Array = []
		OS.execute("powershell.exe", powershell("look", numbers.slice(0, 2)) + [OS.get_environment("RUNNER_TEMP") + "\\touch_screen.png"], out, true)
		print("    nothing arrived; ", "".join(out).strip_edges())


## A point of the game's view as a point of the screen.
func on_screen(p: Vector2) -> Vector2:
	return Vector2(DisplayServer.window_get_position()) + root.get_final_transform() * p


func _play() -> void:
	print("- touches made by Windows")
	await skirmish(4242)
	game.cam.center_on(Hex.to_pixel(st.capital()["pos"]), true)
	await frames(4)
	var cam = game.cam
	var cap: Vector2i = st.capital()["pos"]
	var p := on_screen(hex_screen(cap))
	await inject("tap", [p.x, p.y])
	check(game.selected == cap and Touch.on, "a tap on the capital selects it, with touch controls on")
	check(Touch.finger and not game.hud._tooltip.visible, "and the finger is still the pointer, with no hover text left behind")
	game.cancel()
	var a := Vector2(900, 420)
	var b := Vector2(740, 340)
	var under: Vector2 = cam.world_at(a)
	var from := on_screen(a)
	var to := on_screen(b)
	await inject("drag", [from.x, from.y, to.x, to.y, 400])
	await wait(1.0)
	check(cam.world_at(b).distance_to(under) < 400.0 and cam.world_at(a).distance_to(under) > 60.0 and game.selected == Hex.INVALID, "a drag moves the map and selects nothing")
	var z: float = cam.target_zoom
	var c := on_screen(Vector2(760, 420))
	await inject("pinch", [c.x, c.y, 80, 130, 400])
	check(cam.target_zoom > z * 1.3 and game.selected == Hex.INVALID, "two fingers zoom in (%.2f to %.2f)" % [z, cam.target_zoom])
	# A held finger explains, and the right click Windows makes of it cancels nothing.
	cam.pinch(Vector2(800, 450), Vector2(800, 450), 0.6)
	cam.center_on(Hex.to_pixel(cap), true)
	await frames(4)
	st.supplies = 500
	game.sync_view()
	var key := on_screen(center_of(game.hud.build_button("flak")))
	await inject("tap", [key.x, key.y])
	check(game.mode == game.Mode.BUILD, "a tap on Flak Battery starts building")
	var spot := hex_where(func(h): return st.build_check("flak", h) == "")
	p = on_screen(hex_screen(spot))
	await inject("tap", [p.x, p.y])
	check(game.aim == spot and st.structure_at(spot).is_empty(), "one tap aims")
	await inject("hold", [p.x, p.y, 1200])
	await wait(0.6)
	check(game.mode == game.Mode.BUILD and game.aim == spot, "a held finger leaves the order as it was")
	await inject("tap", [p.x, p.y])
	check(st.structure_at(spot).get("kind", "") == "flak", "a second tap builds")
	# The mouse on the same PC.
	await wait(0.5)
	p = on_screen(hex_screen(cap))
	await inject("click", [p.x, p.y])
	check(game.selected == cap and not Touch.finger and Touch.on, "a mouse click selects, as a mouse")
	# A dialog's text.
	await inject("tap", [on_screen(center_of(game.hud._intel_btn)).x, on_screen(center_of(game.hud._intel_btn)).y])
	await wait(0.4)
	var list := scroller(game._modal) if game._modal != null else null
	check(list != null, "a tap opens the Intel Archive")
	if list != null:
		var m := on_screen(center_of(list))
		await inject("drag", [m.x, m.y + 100, m.x, m.y - 100, 500])
		check(list.scroll_vertical > 100, "and a drag scrolls its list (%d)" % list.scroll_vertical)
