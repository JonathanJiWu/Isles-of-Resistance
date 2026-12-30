extends SceneTree
## Drives the real game (rendered, e.g. under Xvfb) and captures screenshots of key screens.
##   godot --path . --resolution 1600x900 -s tests/screenshots.gd -- --sandbox <out_dir>
## Add --campaign-only or --touch-only for just those.

var out_dir := "user://shots"


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out_dir = a
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var Settings = root.get_node("/root/Settings")
	var Session = root.get_node("/root/Session")
	Settings.tutorial_hints = true
	Settings.anim_speed = 1.5
	Settings.skip_animations = false
	Session.delete_save()
	if OS.get_cmdline_user_args().has("--campaign-only"):
		await _campaign_shots(Settings, Session)
		quit()
		return

	if OS.get_cmdline_user_args().has("--touch-only"):
		await _touch_shot(Settings, Session)
		quit()
		return

	change_scene_to_file("res://Scenes/Main.tscn")
	await _wait(2.5)
	await _shot("01_menu")
	var menu := current_scene
	menu.call("_toggle_new_panel")
	await _wait(0.6)
	await _shot("02_new_campaign")

	Session.pending = {"mode": "new", "seed": 4242, "difficulty": "veteran"}
	change_scene_to_file("res://Scenes/Game.tscn")
	await _wait(2.0)
	var game := current_scene
	var st: GameState = game.state
	await _shot("03_turn1")
	game.open_intel()
	await _wait(0.5)
	await _shot("03b_intel_archive")
	await _clear_ui(game)

	# Build a few things like a player would, then preview a placement.
	var bot := TestBot.new(7)
	bot.play_turn(st)
	game.sync_view()
	game.hud.hide_hint()
	game.call("_on_build_selected", "flak")
	var cap: Dictionary = st.capital()
	var spot := Hex.INVALID
	for h in Hex.in_range(cap["pos"], 3):
		if st.build_check("flak", h) == "":
			spot = h
			break
	if spot != Hex.INVALID:
		game.cam.center_on(Hex.to_pixel(spot), true)
		await _wait(0.3)
		var screen: Vector2 = game.get_viewport().get_canvas_transform() * MapView.top_center(st.tiles, spot)
		Input.warp_mouse(screen * (Vector2(DisplayServer.window_get_size()) / game.get_viewport().get_visible_rect().size))
	await _wait(0.4)
	await _shot("04_build_mode")
	game.call("_set_mode", 0)

	# Play forward with the bot until a wave is airborne and visible.
	Settings.skip_animations = true
	var shot_directive := false
	var guard := 0
	while guard < 12:
		guard += 1
		if st.story.pending != "" and not shot_directive:
			shot_directive = true
			await _clear_ui(game)
			game.open_directive()
			await _wait(0.5)
			await _shot("04b_directive")
		await _clear_ui(game)
		bot.play_turn(st)
		game.sync_view()
		await game.end_turn()
		await _wait(0.2)
		var spotted := 0
		for e in st.enemies.values():
			if st.enemy_detected(e):
				spotted += 1
		if spotted >= 4 and st.turn >= 6:
			break
	game.hud.hide_wave_alert()
	game.hud.hide_hint()
	# Centre on the action.
	var focus := Vector2.ZERO
	var n := 0
	for e in st.enemies.values():
		if st.enemy_detected(e):
			focus += Hex.to_pixel(e["pos"])
			n += 1
	if n > 0:
		game.cam.center_on((focus / n + Hex.to_pixel(cap["pos"])) * 0.5, true)
	game.show_coverage = true
	game.overlay_low.queue_redraw()
	await _wait(0.6)
	await _shot("05_enemies_inbound")
	game.show_coverage = false

	await _clear_ui(game)
	st.rp += 40
	game.open_ops()
	await _wait(0.5)
	await _shot("05b_cyber_ops")
	await _clear_ui(game)
	# Watch a live enemy phase with animations, zoomed in on the defended Capital.
	Settings.skip_animations = false
	Settings.anim_speed = 1.0
	await _clear_ui(game)
	bot.play_turn(st)
	game.sync_view()
	game.cam.target_zoom = 1.25
	game.cam.center_on(Hex.to_pixel(cap["pos"]) + Vector2(60, -20), true)
	await _wait(0.4)
	game.end_turn()
	await _wait(1.6)
	await _shot("06_battle_a")
	await _wait(1.3)
	await _shot("07_battle_b")
	# Pausing mid-battle must freeze playback and resume cleanly.
	game.open_pause()
	await _wait(1.0)
	print("paused during battle: ", paused, " animating: ", game._animating)
	game._modal.close()
	await _wait(0.3)
	print("resumed: ", not paused)
	var guard2 := 0
	while game._animating and guard2 < 300:
		guard2 += 1
		await _wait(0.2)
	print("battle finished after resume: ", not game._animating)
	await _wait(0.5)
	await _shot("08_after_battle")
	game.cam.target_zoom = 1.0

	# Select a structure for the info panel.
	var pick: Dictionary = st.structures.get(st.story.foundry_id, st.capital())
	game.cam.center_on(Hex.to_pixel(pick["pos"]), true)
	game.call("_select", pick["pos"])
	await _wait(0.3)
	await _shot("09_selection")

	game.open_research()
	await _wait(0.5)
	await _shot("10_research")
	game._modal.close()
	await _wait(0.3)
	game.open_pause()
	await _wait(0.4)
	await _shot("11_pause")
	game._modal.close()
	await _wait(0.3)

	# Finish the campaign quickly and show the summary.
	Settings.skip_animations = true
	guard = 0
	while st.result == "" and guard < 80:
		guard += 1
		if game._modal != null and is_instance_valid(game._modal):
			game._modal.close()
		game.hud._comms.visible = false
		bot.play_turn(st)
		game.sync_view()
		# End Turn ignores a press for a moment after each turn, against double presses; a
		# script that never double-presses would otherwise lose most of its turns to it.
		game._end_lock_ms = 0
		await game.end_turn()
		await process_frame
	await _wait(2.0)
	await _shot("12_game_over")
	print("final: ", st.result, " turn ", st.turn, " score ", st.score)

	# ---- Part 2: air power, carriers and defeat ------------------------------------------
	Session.pending = {"mode": "new", "seed": 9090, "difficulty": "veteran"}
	change_scene_to_file("res://Scenes/Game.tscn")
	await _wait(1.5)
	game = current_scene
	st = game.state
	game.hud.hide_hint()
	st.supplies = 3000
	st.rp = 600
	for t in ["guided_missiles", "logistics", "cruise_missiles", "naval_aa", "jet_interceptors", "improved_radar"]:
		st.research(t)
	for h in st.cells:
		st.explored[h] = true
	var east := Hex.INVALID
	for h in st.cells:
		if st.build_check("airbase", h) == "" and (east == Hex.INVALID or Hex.to_pixel(h).x > Hex.to_pixel(east).x):
			east = h
	var ab: Dictionary = st.build("airbase", east)
	for nb in Hex.neighbors(east):
		if st.build_check("missile", nb) == "":
			st.build("missile", nb)
			break
	for nb in Hex.neighbors(east):
		if st.build_check("radar", nb) == "":
			st.build("radar", nb)
			break
	var harbor := {}
	for h in Hex.in_range(east, 3):
		if st.build_check("harbor", h) == "":
			harbor = st.build("harbor", h)
			break
	st.produce(ab["id"], "interceptor")
	st.produce(ab["id"], "interceptor")
	if not harbor.is_empty():
		st.produce(harbor["id"], "frigate")
	st.compute_visibility()
	game.sync_view()
	Settings.skip_animations = true
	while st.turn < 4:
		if st.story.pending != "":
			st.choose_directive(0)
		await _clear_ui(game)
		await game.end_turn()
		await _wait(0.2)
	game.hud.hide_wave_alert()
	game.hud.hide_hint()
	var unit := {}
	for u in st.units.values():
		if u["kind"] == "interceptor":
			unit = u
	if not unit.is_empty():
		game.cam.center_on(Hex.to_pixel(unit["pos"]), true)
		game.call("_select", unit["pos"])
		await _wait(0.5)
		await _shot("13_interceptor_orders")
	game.call("_set_mode", 0)
	# Recon toward the nearest carrier and strike it.
	Settings.skip_animations = false
	var carrier: Dictionary = st.carriers.values()[0]
	for c in st.carriers.values():
		if Hex.distance(c["pos"], east) < Hex.distance(carrier["pos"], east):
			carrier = c
	game.cam.center_on((Hex.to_pixel(carrier["pos"]) + Hex.to_pixel(east)) * 0.5, true)
	if st.recon_check(carrier["pos"]) == "":
		await game._run_player_events(st.recon_flight(carrier["pos"]))
	await _wait(0.3)
	await _shot("14_recon_carrier")
	if st.strike_check(ab["id"], carrier["id"]) == "":
		game.call("_do_strike", ab["id"], carrier["id"])
		await _wait(0.55)
		await _shot("15_air_strike")
		while game._animating:
			await _wait(0.1)
	for s in st.structures.values():
		if s["kind"] == "missile" and st.strike_check(s["id"], carrier["id"]) == "":
			game.call("_do_strike", s["id"], carrier["id"])
			await _wait(0.5)
			await _shot("16_missile_strike")
			while game._animating:
				await _wait(0.1)
	await _wait(0.6)
	game.call("_select", carrier["pos"])
	await _wait(0.3)
	await _shot("17_carrier_damaged")
	if not st.last_wave_report.is_empty():
		game.hud.wave_alert(st.last_wave_report, 5.0)
		await _wait(0.6)
		await _shot("18_wave_alert")
		game.hud.hide_wave_alert()
	# Defeat.
	var cap2: Dictionary = st.capital()
	var evs: Array = []
	st._destroy_structure(cap2, evs)
	game.sync_view()
	game.call("_show_game_over")
	await _wait(2.2)
	await _shot("19_defeat")
	Session.delete_save()
	await _campaign_shots(Settings, Session)
	quit()


## The story campaign: mission list, a briefing, a mission in play, the crossing and a debrief.
## Touch controls, with an order aimed (docs/screenshots/touch.png in the game guide).
func _touch_shot(Settings, Session) -> void:
	Settings.touch_controls = 1
	Settings.apply()
	Settings.tutorial_hints = false
	Settings.tutorial_done = true
	Settings.show_aid = 0
	Session.pending = {"mode": "new", "seed": 4242, "difficulty": "veteran"}
	change_scene_to_file("res://Scenes/Game.tscn")
	await _wait(2.0)
	var game := current_scene
	var st: GameState = game.state
	var bot := TestBot.new(7)
	for i in 7:
		bot.play_turn(st)
		st.end_turn()
	st.story.pending = ""
	st.story.beats.clear()
	st.supplies = maxi(st.supplies, 90)
	game.sync_view()
	await _clear_ui(game)
	game._select(st.capital()["pos"])
	game._on_build_selected("sam" if st.build_locked_reason("sam") == "" else "flak")
	for h in Hex.in_range(st.capital()["pos"], 3):
		if st.build_check(game.build_kind, h) == "" and st.terrain(h) == "hills":
			game._aim_at(h)
			break
	Input.warp_mouse(Vector2(4, 4))
	root.get_node("/root/Touch").finger = true
	await _wait(3.0)
	await _shot("29_touch")
	Settings.touch_controls = -1


func _campaign_shots(Settings, Session) -> void:
	Session.reset_campaign()
	Session.record_mission("live_fire", true, 3, 900)
	Session.record_mission("quarantine", true, 2, 1300)
	Session.record_mission("cut_off", true, 2, 1700)
	change_scene_to_file("res://Scenes/Main.tscn")
	await _wait(2.0)
	current_scene.call("_open", load("res://Scripts/ui/CampaignPanel.gd").new())
	await _wait(0.8)
	await _shot("20_campaign")
	Settings.tutorial_hints = true
	Settings.skip_animations = false
	var game = await _start_mission(Session, "live_fire")
	# The first time, the prologue comes first: show its Tainan page, then the last one.
	for i in 3:
		game._modal.next_page()
	await _wait(0.8)
	await _shot("21a_prologue")
	for i in 3:
		game._modal.next_page()
	await _wait(0.8)
	await _shot("21b_prologue_end")
	game._modal.next_page()
	await _wait(1.0)
	await _shot("21_briefing")
	game._modal.close()
	await _wait(0.8)
	await _shot("22_mission_hint")
	var st: GameState = game.state
	var bot := TestBot.new(11)
	Settings.skip_animations = true
	while st.turn < 4 and st.result == "":
		bot.play_turn(st)
		game.sync_view()
		await _clear_ui(game)
		await game.end_turn()
		await _wait(0.2)
	await _clear_ui(game)
	game.cam.target_zoom = 1.0
	await _wait(0.6)
	await _shot("23_mission_play")
	# Mission 4: the briefing for missile night.
	game = await _start_mission(Session, "missile_night")
	await _shot("24_briefing_missiles")
	# Mission 5: amphibious groups crossing the strait.
	game = await _start_mission(Session, "crossing")
	game._modal.close()
	st = game.state
	bot = TestBot.new(5)
	while st.turn < 3 and st.result == "":
		bot.play_turn(st)
		game.sync_view()
		await _clear_ui(game)
		await game.end_turn()
		await _wait(0.2)
	await _clear_ui(game)
	var lg: Dictionary = st.landings.values()[0] if not st.landings.is_empty() else {}
	if not lg.is_empty():
		game.cam.target_zoom = 0.62
		game.cam.center_on((Hex.to_pixel(lg["pos"]) + Hex.to_pixel(st.capital()["pos"])) * 0.5 + Vector2(0, 260), true)
		await _wait(0.8)
		await _shot("25_crossing")
	st.result = "victory"
	st.result_reason = "Mission complete: %s." % st.mission["title"]
	game.call("_show_game_over")
	await _wait(2.4)
	await _shot("26_debrief")
	# The last mission's debrief, then the epilogue's first page.
	Session.record_mission("missile_night", true, 1, 100)
	Session.record_mission("crossing", true, 1, 100)
	game = await _start_mission(Session, "hold")
	game._modal.close()
	await _wait(0.6)
	game.state.result = "victory"
	game.state.result_reason = "Mission complete: %s." % game.state.mission["title"]
	game.call("_show_game_over")
	await _wait(2.4)
	await _shot("27_debrief_hold")
	game._modal.open_epilogue()
	await _wait(1.0)
	await _shot("28_epilogue")
	Settings.skip_animations = false
	Session.delete_save()
	Session.reset_campaign()


func _start_mission(Session, id: String):
	var m := Missions.config(id)
	Session.pending = {"mode": "new", "seed": int(m["seed"]), "difficulty": m["difficulty"], "mission": m}
	change_scene_to_file("res://Scenes/Game.tscn")
	await _wait(2.2)
	return current_scene


## Closes any open dialog and comms card so scripted play can continue.
func _clear_ui(game) -> void:
	if game._modal != null and is_instance_valid(game._modal):
		game._modal.close()
	game.hud._comms.visible = false
	game.hud.hide_hint()
	await _wait(0.25)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	var path := out_dir.path_join(name + ".png")
	img.save_png(path)
	print("saved ", path, " ", img.get_size())
