extends SceneTree
## Plug-in art in the real game (rendered, e.g. under Xvfb). Writes a few flat-coloured test
## images, points the game at them and checks that the menu, the map, a structure, the sea, the
## prologue, a mission briefing, a portrait and a build icon show them; then takes the art away
## again, as F6 would, and checks the procedural drawing comes back.
##   godot --path . --resolution 1600x900 -s tests/art_test.gd -- --sandbox [<screenshot folder>]

const MAGENTA := Color(1, 0, 1)
const YELLOW := Color(1, 1, 0)

var checks := 0
var failures := 0
var shots := ""


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if not String(a).begins_with("--"):
			shots = a
	await process_frame
	var Settings = root.get_node("/root/Settings")
	var Session = root.get_node("/root/Session")
	Settings.tutorial_hints = false
	Settings.skip_animations = true
	Session.delete_save()
	var dir := OS.get_user_data_dir().path_join("art_test")
	_remove(dir)
	_make_art(dir)
	Art.extra_dirs = [dir]
	Art.standard_dirs = false
	Art.rescan()
	_check(Art.file_count() == 10, "the 10 test images are found (got %d)" % Art.file_count())
	_check(Art.folders()[0] == dir, "the test folder is searched first")

	# The title screen: background and logo.
	change_scene_to_file("res://Scenes/Main.tscn")
	await _wait(1.5)
	_check(_find_texture(current_scene, Art.tex("ui/menu_background")), "the menu shows the background image")
	_check(_find_texture(current_scene, Art.tex("ui/logo")), "the menu shows the logo")
	await _shot("art_menu")

	# A skirmish: the capital's counter, the printed board (supplied terrain tiles and sea texture
	# are no longer drawn), a build icon.
	Session.pending = {"mode": "new", "seed": 4242, "difficulty": "veteran"}
	change_scene_to_file("res://Scenes/Game.tscn")
	await _wait(2.0)
	var game = current_scene
	await _clear(game)
	var cap: StructureNode = null
	for n in game.s_nodes.values():
		if n.kind == "capital":
			cap = n
	_check(cap != null, "the capital's counter is on the board")
	_check(game._ocean_mat != null and game._ocean_mat.get_shader_parameter("ink_nw") == Palette.SEA_NW
		and game._ocean_mat.get_shader_parameter("ink_se") == Palette.SEA_SE, "the sea shader uses the palette's inks")
	_check(Art.icon_key("structure", "flak") != "", "the build bar finds the flak icon")
	if cap == null:
		quit(1)
		return
	game.cam.target_zoom = 1.0
	game.cam.center_on(cap.global_position, true)
	await _wait(0.6)
	var img := await _shot("art_map")
	var spots: Array = [Vector2(0, -12), Vector2(-8, -4), Vector2(6, -34), Vector2(-12, -20)]
	_check(_count(game, img, cap.global_position, spots, MAGENTA) == 0, "no supplied image is drawn on the map: sites are counters")
	var face: Array = [Vector2(-13, -13), Vector2(13, -13), Vector2(-13, 2), Vector2(13, 2), Vector2(-14, -5), Vector2(14, -5)]
	_check(_count(game, img, cap.global_position, face, Palette.MEDAL_GOLD, 0.15) >= 3, "the capital is a gold counter")
	var plains := _plains_near(game, cap)
	_check(plains.size() >= 2, "there are open plains near the capital to look at (%d)" % plains.size())
	var inked := 0
	for p in plains:
		if _count(game, img, p, [Vector2(-9, -5), Vector2(9, -5), Vector2(0, 9), Vector2(-9, 6), Vector2(9, 6)], MapView.lamp(Palette.INKS["plains"]), 0.08) >= 3:
			inked += 1
	_check(inked * 2 >= plains.size(), "plains hexes show the plains ink, not the supplied tile (%d of %d)" % [inked, plains.size()])
	# The selected-site panel: the counter in its tray and, supplied, the site's photograph.
	game._select(game.state.capital()["pos"])
	await _wait(0.3)
	_check(_find_texture(game.hud, Art.tex("structures/capital")), "selecting the capital shows its photograph")
	await _shot("art_selected_site")

	# Take the art away as F6 would: everything falls back to the procedural drawing.
	Art.extra_dirs = []
	game.reload_art()
	await _wait(0.4)
	img = await _shot("art_map_procedural")
	game._select(game.state.capital()["pos"])
	await _wait(0.3)
	_check(not _has_texture_rect(game.hud._info_box) and game.hud._info_box.get_child_count() > 0, "without art the panel shows the counter in its tray and no photograph")
	await _shot("art_selected_site_procedural")
	_check(_count(game, img, cap.global_position, face, Palette.MEDAL_GOLD, 0.15) >= 3, "without art the capital is still a gold counter")
	Art.extra_dirs = [dir]
	Art.rescan()

	# Mission 1, first time: the prologue with its picture, then the briefing with the mission
	# picture and the speaker's portrait.
	Session.reset_campaign()
	var m := Missions.config("live_fire")
	Session.pending = {"mode": "new", "seed": int(m["seed"]), "difficulty": m["difficulty"], "mission": m}
	change_scene_to_file("res://Scenes/Game.tscn")
	await _wait(2.2)
	game = current_scene
	# (By script path: naming the class would compile it before the Audio autoload exists.)
	_check(game._modal != null and String(game._modal.get_script().resource_path).ends_with("StoryPanel.gd"), "Mission 1 opens with the prologue the first time")
	if game._modal != null:
		_check(_find_texture(game._modal, Art.tex("missions/prologue")), "the prologue shows its picture")
		await _shot("art_prologue")
		game._modal.close()
		await _wait(0.8)
	_check(game._modal != null and String(game._modal.get_script().resource_path).ends_with("BriefingPanel.gd"), "closing it opens the briefing")
	if game._modal != null:
		_check(_find_texture(game._modal, Art.tex("missions/live_fire")), "the briefing shows the mission picture")
		_check(_find_portrait(game._modal), "the briefing shows the speaker's portrait")
	await _shot("art_briefing")

	Art.extra_dirs = []
	Art.standard_dirs = true
	Art.rescan()
	_remove(dir)
	Session.delete_save()
	Session.reset_campaign()
	print("Art test: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)


## Flat-coloured test images at the slots' sizes (smaller where the game allows it).
func _make_art(dir: String) -> void:
	_img(dir, "structures/capital", Vector2i(384, 448), Rect2i(110, 120, 164, 200), MAGENTA)
	_img(dir, "terrain/plains", Vector2i(256, 288), Rect2i(0, 0, 256, 288), YELLOW)
	_img(dir, "terrain/ocean", Vector2i(256, 256), Rect2i(0, 0, 256, 256), Color(0, 0.8, 0.2))
	_img(dir, "ui/menu_background", Vector2i(960, 540), Rect2i(0, 0, 960, 540), Color(0.35, 0.1, 0.12))
	_img(dir, "ui/logo", Vector2i(600, 180), Rect2i(20, 20, 560, 140), Color.WHITE)
	_img(dir, "missions/live_fire", Vector2i(640, 360), Rect2i(0, 0, 640, 360), Color(0.2, 0.3, 0.6))
	_img(dir, "missions/prologue", Vector2i(640, 360), Rect2i(0, 0, 640, 360), Color(0.6, 0.45, 0.2))
	_img(dir, "portraits/duty", Vector2i(128, 128), Rect2i(0, 0, 128, 128), Color(0.9, 0.6, 0.4))
	_img(dir, "icons/structures/flak", Vector2i(128, 128), Rect2i(16, 16, 96, 96), Color(1, 0.5, 0))
	_img(dir, "aircraft/drone", Vector2i(192, 192), Rect2i(40, 80, 112, 32), Color(1, 0.5, 0))
	var f := FileAccess.open(dir.path_join("art.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"terrain/plains": {"grade": "none"}, "terrain/ocean": {"mix": 1.0}}))
	f.close()


static func _img(dir: String, key: String, size: Vector2i, rect: Rect2i, col: Color) -> void:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill_rect(rect, col)
	var path := dir.path_join(key + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)


static func _remove(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub in DirAccess.get_directories_at(dir):
		_remove(dir.path_join(sub))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


## Open plains hexes (no structure, road, village or farm) within three hexes of the capital.
func _plains_near(game, cap: StructureNode) -> Array:
	var st: GameState = game.state
	var env: Dictionary = st.env
	var busy := {}
	for k in ["villages", "farms", "obstacles", "masts"]:
		for h in env.get(k, []):
			busy[h] = true
	for r in env.get("roads", []):
		for h in r:
			busy[h] = true
	var c := Hex.INVALID
	for s in st.structures.values():
		busy[s["pos"]] = true
		if s["id"] == cap.id:
			c = s["pos"]
	var out: Array = []
	for h in Hex.in_range(c, 3):
		if st.tiles.get(h, "") == "plains" and not busy.has(h):
			out.append(MapView.top_center(st.tiles, h))
	return out


## How many of the `offsets` (world units from `world`) show colour `col` on screen.
func _count(game, img: Image, world: Vector2, offsets: Array, col: Color, tol := 0.25) -> int:
	var xf: Transform2D = game.get_viewport().get_canvas_transform()
	var n := 0
	for o in offsets:
		var p: Vector2 = xf * (world + o)
		if p.x < 0 or p.y < 0 or p.x >= img.get_width() or p.y >= img.get_height():
			continue
		var c := img.get_pixel(int(p.x), int(p.y))
		if absf(c.r - col.r) < tol and absf(c.g - col.g) < tol and absf(c.b - col.b) < tol:
			n += 1
	return n


func _find_texture(node: Node, tex: Texture2D) -> bool:
	if tex == null:
		return false
	if node is TextureRect and node.texture == tex and node.is_visible_in_tree():
		return true
	for ch in node.get_children():
		if _find_texture(ch, tex):
			return true
	return false


func _has_texture_rect(node: Node) -> bool:
	if node is TextureRect and node.texture != null and node.is_visible_in_tree():
		return true
	for ch in node.get_children():
		if _has_texture_rect(ch):
			return true
	return false


func _find_portrait(node: Node) -> bool:
	if node is IconRect and node.mode == "portrait":
		return true
	for ch in node.get_children():
		if _find_portrait(ch):
			return true
	return false


func _clear(game) -> void:
	if game._modal != null and is_instance_valid(game._modal):
		game._modal.close()
	game.hud._comms.visible = false
	game.hud.hide_hint()
	await _wait(0.3)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(name: String) -> Image:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
		img.save_png(shots.path_join(name + ".png"))
	return img
