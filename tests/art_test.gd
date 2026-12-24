extends SceneTree
## Plug-in art in the real game (rendered, e.g. under Xvfb). Writes flat-coloured test pictures,
## points the game at them and checks each reference picture where the table shows it: the title's
## key art, a site's photograph and the ruins' in the selected-site panel, a bomber's recognition
## card, a supplied glyph on the flak build key and on the board's flak counter, the prologue and a
## mission picture, a portrait as a print. Then it takes the art away again, as F6 would, and checks
## every fallback: the drawn title, the counter, the glyph on the card, the drawn glyphs, no
## pictures in the story and briefing.
##   godot --path . --resolution 1600x900 -s tests/art_test.gd -- --sandbox [<screenshot folder>]

const MAGENTA := Color(1, 0, 1)
const ORANGE := Color(1, 0.5, 0)
const PORTRAIT := Color(0.9, 0.6, 0.4)
const CARD := Color(0.1, 0.7, 0.3)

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
	_check(Art.file_count() == 8, "the 8 test pictures are found (got %d)" % Art.file_count())
	_check(Art.folders()[0] == dir, "the test folder is searched first")

	# The title screen: the supplied key art in place of the drawn scene.
	change_scene_to_file("res://Scenes/Main.tscn")
	await _wait(1.5)
	_check(_find_texture(current_scene, Art.tex("ui/menu_background")) and _find_script(current_scene, "WaferScene.gd") == null,
		"the menu shows the supplied key art instead of the drawn title scene")
	await _shot("art_menu")

	# A skirmish: the board is printed (no picture is drawn on it), the panels show the pictures.
	Session.pending = {"mode": "new", "seed": 4242, "difficulty": "veteran"}
	change_scene_to_file("res://Scenes/Game.tscn")
	await _wait(2.0)
	var game = current_scene
	await _clear(game)
	var st: GameState = game.state
	var cap: StructureNode = null
	for n in game.s_nodes.values():
		if n.kind == "capital":
			cap = n
	_check(cap != null, "the capital's counter is on the board")
	_check(game._ocean_mat != null and game._ocean_mat.get_shader_parameter("ink_nw") == Palette.SEA_NW
		and game._ocean_mat.get_shader_parameter("ink_se") == Palette.SEA_SE, "the sea shader uses the palette's inks")
	if cap == null:
		quit(1)
		return
	# A flak battery near the capital, and an enemy bomber in sight.
	var cpos: Vector2i = st.capital()["pos"]
	st.supplies = 999
	var flak := {}
	var bomber := {}
	for h in Hex.in_range(cpos, 3):
		if flak.is_empty() and st.build_check("flak", h) == "":
			flak = st.build("flak", h)
	for h in Hex.in_range(cpos, 2):
		if bomber.is_empty() and h != cpos and st.visible_hexes.has(h) and st.structure_at(h).is_empty() and (flak.is_empty() or h != flak["pos"]):
			bomber = st._add_enemy("bomber", h, "East")
	st.compute_visibility()
	game.sync_view()
	_check(not flak.is_empty() and not bomber.is_empty(), "a flak battery is built and a bomber is in sight")
	game.cam.target_zoom = 1.0
	game.cam.center_on(cap.global_position, true)
	await _wait(0.6)
	var img := await _shot("art_map")
	var spots: Array = [Vector2(0, -12), Vector2(-8, -4), Vector2(6, -34), Vector2(-12, -20)]
	_check(_count(game, img, cap.global_position, spots, MAGENTA) == 0, "no site photograph is drawn on the board: sites are counters")
	var face: Array = [Vector2(-13, -13), Vector2(13, -13), Vector2(-13, 2), Vector2(13, 2), Vector2(-14, -5), Vector2(14, -5)]
	_check(_count(game, img, cap.global_position, face, Palette.MEDAL_GOLD, 0.15) >= 3, "the capital is a gold counter")
	var plains := _plains_near(game, cap)
	_check(plains.size() >= 2, "there are open plains near the capital to look at (%d)" % plains.size())
	var inked := 0
	for p in plains:
		if _count(game, img, p, [Vector2(-9, -5), Vector2(9, -5), Vector2(0, 9), Vector2(-9, 6), Vector2(9, 6)], MapView.lamp(Palette.INKS["plains"]), 0.08) >= 3:
			inked += 1
	_check(inked * 2 >= plains.size(), "plains hexes are printed in the plains ink (%d of %d)" % [inked, plains.size()])
	var glyph: Array = [Vector2(0, -3), Vector2(-4, -6), Vector2(4, -6), Vector2(-4, 0), Vector2(4, 0)]
	var flak_node: StructureNode = game.s_nodes.get(int(flak.get("id", -1)))
	_check(flak_node != null and _count(game, img, flak_node.global_position, glyph, ORANGE, 0.2) >= 4, "the board's flak counter prints the supplied glyph")
	_check(_ui_colour(img, _icon_in(game.hud._build_buttons.get("flak")), ORANGE, 0.2), "the flak build key prints the supplied glyph")
	# The selected-site panel: the capital's photograph.
	game._select(cpos)
	await _wait(0.3)
	_check(_find_texture(game.hud, Art.tex("structures/capital")), "selecting the capital shows its photograph")
	await _shot("art_selected_site")
	# Ruins show the ruins' photograph.
	var ruin := Hex.INVALID
	for h in Hex.in_range(cpos, 4):
		if ruin == Hex.INVALID and st.is_land(h) and st.structure_at(h).is_empty() and st.unit_at(h).is_empty() and st.enemies_at(h).is_empty():
			ruin = h
	st.ruins[ruin] = "flak"
	game._select(ruin)
	await _wait(0.3)
	_check(_find_texture(game.hud, Art.tex("structures/ruin")), "selecting ruins shows the ruins' photograph")
	# The bomber's recognition card, with its drawing.
	game._select(bomber.get("pos", Hex.INVALID))
	await _wait(0.3)
	var card: RecognitionCard = _find_card(game.hud._info_box)
	img = await _shot("art_card")
	_check(card != null and card.picture == "aircraft/bomber" and _ui_colour(img, _card_centre(card), CARD, 0.12), "inspecting the bomber shows its recognition card with the drawing")

	# Take the art away as F6 would: everything falls back to what the game draws.
	Art.extra_dirs = []
	game.reload_art()
	await _wait(0.4)
	img = await _shot("art_map_procedural")
	_check(_count(game, img, cap.global_position, face, Palette.MEDAL_GOLD, 0.15) >= 3, "without art the capital is still a gold counter")
	_check(flak_node != null and _count(game, img, flak_node.global_position, glyph, ORANGE, 0.2) == 0 and not _ui_colour(img, _icon_in(game.hud._build_buttons.get("flak")), ORANGE, 0.2),
		"without art the flak counter and build key print the drawn glyph")
	game._select(cpos)
	await _wait(0.3)
	_check(not _has_texture_rect(game.hud._info_box) and game.hud._info_box.get_child_count() > 0, "without art the panel shows the counter in its tray and no photograph")
	await _shot("art_selected_site_procedural")
	game._select(ruin)
	await _wait(0.3)
	_check(not _has_texture_rect(game.hud._info_box), "without art the ruins show no photograph")
	game._select(bomber.get("pos", Hex.INVALID))
	await _wait(0.3)
	card = _find_card(game.hud._info_box)
	img = await _shot("art_card_procedural")
	_check(card != null and card.picture == "" and not _ui_colour(img, _card_centre(card), CARD, 0.12) and _ui_colour(img, _card_centre(card), Palette.INK, 0.12),
		"without art the card prints the bomber's glyph")
	change_scene_to_file("res://Scenes/Main.tscn")
	await _wait(1.5)
	_check(_find_script(current_scene, "WaferScene.gd") != null and not _has_texture_rect(current_scene), "without art the menu draws the title scene")
	await _shot("art_menu_procedural")

	# Mission 1, first time: the prologue with its picture, then the briefing with the mission
	# picture and the speaker's portrait as a print; then again without art.
	for with_art in [true, false]:
		Art.extra_dirs = [dir] if with_art else []
		Art.rescan()
		Session.reset_campaign()
		var m := Missions.config("live_fire")
		Session.pending = {"mode": "new", "seed": int(m["seed"]), "difficulty": m["difficulty"], "mission": m}
		change_scene_to_file("res://Scenes/Game.tscn")
		await _wait(2.2)
		game = current_scene
		var tag := "" if with_art else "without art "
		# (By script path: naming the class would compile it before the Audio autoload exists.)
		_check(game._modal != null and String(game._modal.get_script().resource_path).ends_with("StoryPanel.gd"), tag + "Mission 1 opens with the prologue the first time")
		if game._modal != null:
			if with_art:
				_check(_find_texture(game._modal, Art.tex("missions/prologue")), "the prologue shows its picture")
			else:
				_check(not _has_texture_rect(game._modal), "without art the prologue has no picture")
			await _shot("art_prologue" if with_art else "art_prologue_procedural")
			game._modal.close()
			await _wait(0.8)
		_check(game._modal != null and String(game._modal.get_script().resource_path).ends_with("BriefingPanel.gd"), tag + "closing it opens the briefing")
		if game._modal == null:
			continue
		img = await _shot("art_briefing" if with_art else "art_briefing_procedural")
		var face_ir: IconRect = _find_portrait(game._modal)
		if with_art:
			_check(_find_texture(game._modal, Art.tex("missions/live_fire")), "the briefing shows the mission picture")
			_check(face_ir != null and _ui_colour(img, _centre(face_ir), PORTRAIT, 0.1) and _edge_is(img, face_ir, Palette.BONE),
				"the briefing prints the speaker's portrait as a square print with a bone border")
		else:
			_check(not _has_texture_rect(game._modal), "without art the briefing has no mission picture")
			_check(face_ir == null or not _ui_colour(img, _centre(face_ir), PORTRAIT, 0.1), "without art the briefing prints no portrait")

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


## Flat-coloured test pictures, smaller than recommended where the game allows it.
func _make_art(dir: String) -> void:
	_img(dir, "structures/capital", Vector2i(512, 288), Rect2i(0, 0, 512, 288), MAGENTA)
	_img(dir, "structures/ruin", Vector2i(512, 288), Rect2i(0, 0, 512, 288), Color(0.4, 0.35, 0.3))
	_img(dir, "aircraft/bomber", Vector2i(384, 216), Rect2i(48, 40, 288, 136), CARD)
	_img(dir, "ui/menu_background", Vector2i(960, 540), Rect2i(0, 0, 960, 540), Color(0.35, 0.1, 0.12))
	_img(dir, "missions/live_fire", Vector2i(640, 360), Rect2i(0, 0, 640, 360), Color(0.2, 0.3, 0.6))
	_img(dir, "missions/prologue", Vector2i(640, 360), Rect2i(0, 0, 640, 360), Color(0.6, 0.45, 0.2))
	_img(dir, "portraits/duty", Vector2i(128, 128), Rect2i(0, 0, 128, 128), PORTRAIT)
	_img(dir, "icons/structures/flak", Vector2i(128, 128), Rect2i(16, 16, 96, 96), ORANGE)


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


func _find_portrait(node: Node) -> IconRect:
	if node is IconRect and node.mode == "portrait" and node.is_visible_in_tree():
		return node
	for ch in node.get_children():
		var r := _find_portrait(ch)
		if r != null:
			return r
	return null


func _find_card(node: Node) -> RecognitionCard:
	if node is RecognitionCard and node.is_visible_in_tree():
		return node
	for ch in node.get_children():
		var r := _find_card(ch)
		if r != null:
			return r
	return null


## The first node under `node` whose script file is `file` ("WaferScene.gd"), or null.
func _find_script(node: Node, file: String) -> Node:
	var sc: Script = node.get_script()
	if sc != null and sc.resource_path.get_file() == file:
		return node
	for ch in node.get_children():
		var r := _find_script(ch, file)
		if r != null:
			return r
	return null


## Where a control's centre is on screen.
func _centre(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size * 0.5)


## Where a recognition card's picture is centred on screen.
func _card_centre(card: RecognitionCard) -> Vector2:
	if card == null:
		return Vector2(-100, -100)
	return card.get_global_transform_with_canvas() * card._picture_rect().get_center()


## Where the icon on a key is centred on screen (off screen when there is none).
func _icon_in(node: Node) -> Vector2:
	if node == null:
		return Vector2(-100, -100)
	if node is IconRect:
		return _centre(node)
	for ch in node.get_children():
		var p := _icon_in(ch)
		if p.x >= 0.0:
			return p
	return Vector2(-100, -100)


## Whether the screen shows `col` at `p` (at least three of five pixels around it).
func _ui_colour(img: Image, p: Vector2, col: Color, tol: float) -> bool:
	var n := 0
	for o in [Vector2.ZERO, Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
		var q: Vector2 = p + o
		if q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height():
			continue
		var c := img.get_pixel(int(q.x), int(q.y))
		if absf(c.r - col.r) < tol and absf(c.g - col.g) < tol and absf(c.b - col.b) < tol:
			n += 1
	return n >= 3


## Whether a portrait's print shows `col` along its right edge: any of the pixels across the border.
func _edge_is(img: Image, ir: IconRect, col: Color) -> bool:
	var r := minf(ir.size.x, ir.size.y) * 0.5 - 1.5
	var xf := ir.get_global_transform_with_canvas()
	for dx in [-3.0, -2.0, -1.0, 0.0]:
		var q: Vector2 = xf * (ir.size * 0.5 + Vector2(r + dx, 0))
		if q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height():
			continue
		var c := img.get_pixel(int(q.x), int(q.y))
		if absf(c.r - col.r) < 0.1 and absf(c.g - col.g) < 0.1 and absf(c.b - col.b) < 0.1:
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
