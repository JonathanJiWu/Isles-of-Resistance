extends SceneTree
## Captures the README's pictures that are not plain screenshots (rendered, e.g. under Xvfb): the
## banner and download buttons, drawn with the game's own title scene, keys and fonts; a Patriot
## battery being placed near Hsinchu and a missile raid on northern Taiwan (Missile Night), as a
## still and as frames for the clip; and a skirmish raid with a landing fleet at sea. The other
## README and docs pictures are crops of tests/screenshots.gd's set.
##   godot --path . --resolution 1600x900 -s tests/readme_shots.gd -- --sandbox <out_dir>
##   python3 tests/readme_gif.py <out_dir>/raid_frames docs/readme/raid.gif

var out_dir := "user://readme_shots"


func _init() -> void:
	# It deletes the save and resets the campaign: only ever in the sandbox, never the player's own.
	if not OS.get_cmdline_user_args().has("--sandbox"):
		printerr("readme_shots: run with -- --sandbox (it replaces the save and resets campaign progress)")
		quit(1)
		return
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out_dir = a
	DirAccess.make_dir_recursive_absolute(out_dir)
	await process_frame
	var Settings = root.get_node("/root/Settings")
	var Session = root.get_node("/root/Session")
	Settings.tutorial_hints = false
	Settings.tutorial_done = true
	Settings.anim_speed = 1.0
	Settings.follow_action = false
	Settings.show_aid = 0
	Session.delete_save()
	Session.reset_campaign()
	UITheme.init()
	_save(await _render(Vector2i(1600, 400), _banner(), false), "banner")
	_save(await _render(Vector2i(640, 128), _download("Download for Windows", "Most PCs · Windows 10 and 11"), true), "download-windows")
	_save(await _render(Vector2i(640, 128), _download("Windows on ARM", "Snapdragon laptops and tablets"), true), "download-arm")
	await _missile_night(Settings, Session)
	await _assault(Settings, Session)
	Settings.skip_animations = false
	Session.delete_save()
	Session.reset_campaign()
	quit()


# --------------------------------------------------------------------------------------------
# The banner and the download buttons
# --------------------------------------------------------------------------------------------

## The title scene with the title set over its calm left side.
func _banner() -> Control:
	var c := Control.new()
	c.size = Vector2(1600, 400)
	var scene := WaferScene.new()
	scene.position = Vector2(0, -260)
	scene.size = Vector2(1600, 900)
	c.add_child(scene)
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(Palette.NIGHT_NAVY, 0.82))
	g.set_color(1, Color(Palette.NIGHT_NAVY, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.size = Vector2(980, 400)
	c.add_child(shade)
	_text(c, Vector2(84, 74), "THE LANTERN STRAIT  ·  A TURN-BASED AIR DEFENSE GAME", UITheme.spaced(UITheme.font_semibold, 5), 15, Palette.MEDAL_GOLD)
	_text(c, Vector2(80, 104), "ISLES OF", UITheme.spaced(UITheme.font_label, 14), 40, Palette.POSTER_WHITE)
	_text(c, Vector2(76, 138), "RESISTANCE", UITheme.spaced(UITheme.font_heading, 3), 92, Palette.POSTER_WHITE)
	var rule := ColorRect.new()
	rule.color = Palette.AMBER
	rule.position = Vector2(84, 262)
	rule.size = Vector2(72, 3)
	c.add_child(rule)
	_text(c, Vector2(84, 282), "Defend an island from the air, one turn at a time.", UITheme.font_regular, 24, UITheme.TEXT)
	return c


## A primary key with a download glyph, a title and a line under it.
func _download(title: String, sub: String) -> Control:
	var c := Control.new()
	c.size = Vector2(640, 128)
	var key := Panel.new()
	key.add_theme_stylebox_override("panel", UITheme.key_style(true, "normal"))
	key.position = Vector2(4, 4)
	key.size = Vector2(632, 116)
	c.add_child(key)
	var glyph := Control.new()
	glyph.position = Vector2(40, 28)
	glyph.size = Vector2(56, 60)
	glyph.draw.connect(func():
		var w := Color.WHITE
		glyph.draw_line(Vector2(28, 2), Vector2(28, 38), w, 6.0)
		glyph.draw_colored_polygon(PackedVector2Array([Vector2(12, 26), Vector2(44, 26), Vector2(28, 44)]), w)
		glyph.draw_polyline(PackedVector2Array([Vector2(4, 40), Vector2(4, 54), Vector2(52, 54), Vector2(52, 40)]), w, 6.0))
	c.add_child(glyph)
	_text(c, Vector2(124, 12), title, UITheme.font_heading, 44, Color.WHITE)
	_text(c, Vector2(126, 68), sub, UITheme.font_semibold, 22, Color(1, 1, 1, 0.86))
	return c


func _text(parent: Control, pos: Vector2, text: String, font: Font, size: int, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)


## Draws `node` into an image of `px` pixels.
func _render(px: Vector2i, node: Control, transparent: bool) -> Image:
	var vp := SubViewport.new()
	vp.size = px
	vp.transparent_bg = transparent
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.add_child(node)
	root.add_child(vp)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img


# --------------------------------------------------------------------------------------------
# Missile Night: placing a Patriot battery, then the raid
# --------------------------------------------------------------------------------------------

func _missile_night(Settings, Session) -> void:
	var game = await _start_mission(Session, "missile_night")
	await _clear_ui(game)
	var st: GameState = game.state
	var taipei := _city(st, "Taipei")
	var hsinchu := _city(st, "Hsinchu")
	game.cam.target_zoom = 1.15
	await _place(game, MapView.top_center(st.tiles, hsinchu), Vector2(640, 470))
	# Place a Patriot battery near Hsinchu: the build preview shows the cover.
	game.call("_on_build_selected", "sam")
	var spot := Hex.INVALID
	for h in Hex.in_range(hsinchu, 2):
		if st.build_check("sam", h) == "" and (spot == Hex.INVALID or Hex.distance(h, hsinchu) < Hex.distance(spot, hsinchu)):
			spot = h
	if spot != Hex.INVALID:
		var screen: Vector2 = game.get_viewport().get_canvas_transform() * MapView.top_center(st.tiles, spot)
		Input.warp_mouse(screen * (Vector2(DisplayServer.window_get_size()) / game.get_viewport().get_visible_rect().size))
		await _wait(0.5)
	game.hud.hide_hint()
	await _wait(0.2)
	_save(await _shot(), "build_full")
	game.call("_set_mode", 0)
	if spot != Hex.INVALID:
		st.build("sam", spot)
	TestBot.new(9).play_turn(st)
	game.sync_view()
	await _clear_ui(game)
	# The opening raid: the Rocket Force's missiles and the first wave, recorded from the north coast.
	game.cam.target_zoom = 0.9
	await _place(game, MapView.top_center(st.tiles, taipei), Vector2(907, 485))
	Settings.skip_animations = false
	var frames: Array = []
	var done := [false]
	_record(game, frames, 10.0, done)
	await game.end_turn()
	done[0] = true
	await _wait(0.3)
	_write_frames(frames, out_dir.path_join("raid_frames"))


## Keeps a frame about every 1/12 s for `seconds` (or until done[0]), dismissing the wave alert so
## the raid shows.
func _record(game, frames: Array, seconds: float, done: Array) -> void:
	var t0 := Time.get_ticks_msec()
	var last := -1000
	while Time.get_ticks_msec() - t0 < seconds * 1000.0 and not done[0]:
		await process_frame
		if game.hud.wave_alert_visible():
			game.hud.hide_wave_alert()
		var t := Time.get_ticks_msec() - t0
		if t - last >= 83:
			last = t
			frames.append([t, root.get_texture().get_image()])


func _write_frames(frames: Array, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for i in frames.size():
		var img: Image = frames[i][1]
		img.save_png(dir.path_join("f%04d_%06d.png" % [i, frames[i][0]]))


## Moves the camera (at its target zoom) so the world point `world` shows at `screen`.
func _place(game, world: Vector2, screen: Vector2) -> void:
	game.cam.zoom = Vector2.ONE * game.cam.target_zoom
	game.cam.center_on(world, true)
	await _wait(0.3)
	for i in 3:
		var xf: Transform2D = game.get_viewport().get_canvas_transform()
		var at: Vector2 = xf * world
		var centre: Vector2 = xf.affine_inverse() * (game.get_viewport().get_visible_rect().size * 0.5)
		game.cam.center_on(centre + (at - screen) / xf.get_scale().x, true)
		await _wait(0.3)


func _city(st: GameState, city_name: String) -> Vector2i:
	for s in st.structures.values():
		if String(s.get("name", "")).begins_with(city_name):
			return s["pos"]
	return st.capital()["pos"]


# --------------------------------------------------------------------------------------------
# A skirmish late in the war: ballistic missiles inbound while a landing fleet sails
# --------------------------------------------------------------------------------------------

func _assault(Settings, Session) -> void:
	Session.pending = {"mode": "new", "seed": 4242, "difficulty": "veteran"}
	change_scene_to_file("res://Scenes/Game.tscn")
	await _wait(2.0)
	var game = current_scene
	await _clear_ui(game)
	var st: GameState = game.state
	var bot := TestBot.new(3)
	# Play quietly until the ladder's last rung puts the landing groups to sea (or give up at turn 30).
	Settings.skip_animations = true
	while st.result == "" and st.turn < 30 and (st.story.escalation < 4 or st.landings.is_empty()):
		bot.play_turn(st)
		game.sync_view()
		await _clear_ui(game)
		await game.end_turn()
		await _wait(0.1)
	await _clear_ui(game)
	if st.result != "" or st.landings.is_empty():
		print("readme_shots: no landing fleet by turn %d; skipped the assault frames" % st.turn)
		return
	bot.play_turn(st)
	game.sync_view()
	await _clear_ui(game)
	# The islands' middle, held above the message log in the lower left.
	var mid := Vector2.ZERO
	for s in st.structures.values():
		mid += MapView.top_center(st.tiles, s["pos"])
	mid /= maxi(1, st.structures.size())
	game.cam.target_zoom = 0.62
	await _place(game, mid, Vector2(767, 372))
	Settings.skip_animations = false
	var frames: Array = []
	var done := [false]
	_record(game, frames, 6.0, done)
	await game.end_turn()
	done[0] = true
	await _wait(0.3)
	_write_frames(frames, out_dir.path_join("assault_frames"))


# --------------------------------------------------------------------------------------------

func _start_mission(Session, id: String):
	var m := Missions.config(id)
	Session.pending = {"mode": "new", "seed": int(m["seed"]), "difficulty": m["difficulty"], "mission": m}
	change_scene_to_file("res://Scenes/Game.tscn")
	await _wait(2.2)
	var game = current_scene
	# The first time, a mission's story pages come before the briefing.
	while game._modal != null and String(game._modal.get_script().resource_path).ends_with("StoryPanel.gd"):
		game._modal.close()
		await _wait(0.6)
	return game


func _clear_ui(game) -> void:
	for i in 6:
		if game._modal == null or not is_instance_valid(game._modal):
			break
		game._modal.close()
		await _wait(0.3)
	game.hud._comms.visible = false
	game.hud.hide_hint()
	await _wait(0.2)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot() -> Image:
	await process_frame
	await process_frame
	return root.get_texture().get_image()


func _save(img: Image, name: String) -> void:
	img.save_png(out_dir.path_join(name + ".png"))
