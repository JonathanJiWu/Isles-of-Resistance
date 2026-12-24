extends Control
## Title screen: animated archipelago backdrop, campaign setup, settings, help and high scores.

var _bg_world: Node2D
var _bg_cam: Camera2D
var _bg_map: MapView
var _air: Node2D
var _flyers: Array = []
var _cam_t := 0.0
var _modal: Modal
var _seed_edit: LineEdit
var _diff := "recruit"
var _diff_buttons := {}
var _diff_desc: Label
var _new_panel: PanelContainer
var _menu_box: VBoxContainer
var _first_button: Button          # what Tab or an arrow key focuses first: Continue, else Campaign
var _skirmish_button: Button
var _ticker: Label
var _ticker_clip: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Defs.real = false   # the menu, How to Play and Skirmish live in the fictional world
	_build_background()
	_build_ui()
	Audio.music("theme")
	if Session.open_campaign:
		Session.open_campaign = false
		_open(CampaignPanel.new())


func _build_background() -> void:
	var art := Art.tex("ui/menu_background")
	if art != null:
		# Plug-in key art replaces the live archipelago.
		var pic := TextureRect.new()
		pic.texture = art
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pic)
		_add_shade(0.6)
		return
	var vp_container := SubViewportContainer.new()
	vp_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp_container.stretch = true
	vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vp_container)
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	vp_container.add_child(vp)
	_bg_world = Node2D.new()
	vp.add_child(_bg_world)
	var gen := MapGen.generate(randi() % 100000 + 1, Defs.MAP_W, Defs.MAP_H, 4, 2)
	var rect := MapView.map_rect(gen["cells"])
	var ocean := ColorRect.new()
	ocean.position = rect.position - Vector2(1200, 900)
	ocean.size = rect.size + Vector2(2400, 1800)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://Shaders/ocean.gdshader")
	mat.set_shader_parameter("size", ocean.size)
	Art.apply_ocean(mat)
	ocean.material = mat
	_bg_world.add_child(ocean)
	var hubs: Array = [gen["capital"]]
	for c in gen["cities"]:
		hubs.append(c["pos"])
	var occupied: Array = hubs.duplicate()
	for k in ["power", "cable", "start_radar", "start_flak"]:
		if gen.get(k, Hex.INVALID) != Hex.INVALID:
			occupied.append(gen[k])
			if k == "power" or k == "cable":
				hubs.append(gen[k])
	var env := EnvGen.generate(randi() % 100000 + 1, gen["tiles"], gen["cells"], Defs.MAP_W, Defs.MAP_H, hubs, occupied)
	_bg_map = MapView.new()
	_bg_map.show_grid = false
	_bg_map.setup(gen["tiles"], gen["cells"], env)
	_bg_world.add_child(_bg_map)
	var amb := AmbientLayer.new()
	_bg_world.add_child(amb)
	amb.setup(env, gen["tiles"])
	var deco := Node2D.new()
	deco.y_sort_enabled = true
	_bg_world.add_child(deco)
	var sites: Array = [["capital", gen["capital"], gen["capital_name"]]]
	for c in gen["cities"]:
		sites.append(["city", c["pos"], c["name"]])
	for k in [["radar", "start_radar", ""], ["flak", "start_flak", ""], ["power", "power", Lore.POWER_NAMES[0]], ["cable", "cable", Lore.CABLE_NAMES[0]]]:
		if gen.get(k[1], Hex.INVALID) != Hex.INVALID:
			sites.append([k[0], gen[k[1]], k[2]])
	var occ := {}
	var nodes: Array = []
	for site in sites:
		var sn := StructureNode.new()
		var hp: int = Defs.STRUCTURES[site[0]]["hp"]
		sn.setup({"id": 0, "kind": site[0], "name": site[2], "hp": hp, "max_hp": hp, "pos": site[1], "facing": _facing(gen["tiles"], site[1])})
		sn.position = MapView.top_center(gen["tiles"], site[1])
		deco.add_child(sn)
		occ[site[1]] = true
		sn.show_name = false
		nodes.append(sn)
	StructureNode.layout_names(nodes)
	# Names on one layer above all the buildings, so the one below a town can't cover its name.
	var names := DrawLayer.new()
	names.draw_fn = func(l): StructureNode.draw_names(l, nodes)
	_bg_world.add_child(names)
	_bg_map.set_occupied(occ)
	_air = Node2D.new()
	_bg_world.add_child(_air)
	_bg_cam = Camera2D.new()
	_bg_cam.zoom = Vector2(1.1, 1.1)
	_bg_cam.position = Hex.to_pixel(gen["capital"]) + Vector2(260, 0)
	_bg_world.add_child(_bg_cam)
	_bg_cam.make_current()
	for i in 7:
		_spawn_flyer(true)
	_add_shade(1.0)


## F6 reloads plug-in art from disk and rebuilds the title screen (see docs/ART_GUIDE.md). Tab or
## an arrow key starts keyboard use of the menu (KeyNav).
func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F6:
		Art.rescan()
		get_tree().reload_current_scene()
	elif get_viewport().gui_get_focus_owner() == null and KeyNav.starts(e) and not is_instance_valid(_modal) \
			and KeyNav.begin(self, _first_button):
		get_viewport().set_input_as_handled()


## Vignette and tint over the backdrop, darker on the left where the menu sits.
func _add_shade(strength: float) -> void:
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float strength = 1.0;
void fragment() {
	vec2 uv = UV - vec2(0.5);
	float v = smoothstep(0.25, 0.85, length(uv * vec2(1.0, 1.3)));
	float left = smoothstep(0.6, 0.05, UV.x) * 0.8;
	COLOR = vec4(0.01, 0.03, 0.06, clamp(v * 0.75 + left, 0.0, 0.9) * strength);
}"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("strength", strength)
	shade.material = sm
	add_child(shade)


func _spawn_flyer(initial: bool) -> void:
	var kinds := ["bomber", "fighter", "fighter", "drone", "gunship", "bomber"]
	var n := AircraftNode.new()
	var id := randi() % 1000
	n.setup({"id": id, "kind": kinds[randi() % kinds.size()], "hp": 1, "max_hp": 1})
	var y := _bg_cam.position.y + randf_range(-420, 420)
	var x := _bg_cam.position.x + (randf_range(-700, 900) if initial else 950.0)
	n.position = Vector2(x, y)
	n.heading = PI + randf_range(-0.15, 0.15)
	n.set_meta("speed", randf_range(40, 85) * (1.4 if n.kind == "fighter" else 1.0))
	_air.add_child(n)
	_flyers.append(n)


func _build_ticker() -> void:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.03, 0.06, 0.85), Color(Palette.NEON_PINK, 0.35), 0, 0, Vector4(0, 2, 0, 2)))
	strip.set_anchors_preset(Control.PRESET_TOP_WIDE)
	strip.offset_bottom = 24
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	_ticker_clip = Control.new()
	_ticker_clip.clip_contents = true
	_ticker_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(_ticker_clip)
	var items: Array = []
	for outlet in ["hnn", "ccb", "lpb", "sol"]:
		var pool: Array = Lore.NEWS[outlet]["quiet"]
		items.append("%s · %s" % [Lore.NEWS[outlet]["tag"], pool[randi() % pool.size()].format({"city": "Saltmere"})])
	items.append(Lore.ADS[randi() % Lore.ADS.size()])
	items.append(Lore.ADS[randi() % Lore.ADS.size()])
	_ticker = UITheme.label("     ◆     ".join(items), 13, Color(0.95, 0.85, 0.95), UITheme.font_semibold)
	_ticker.position = Vector2(1600, 1)
	_ticker_clip.add_child(_ticker)


func _process(delta: float) -> void:
	if _ticker != null:
		_ticker.position.x -= 60.0 * delta
		if _ticker.position.x < -_ticker.size.x:
			_ticker.position.x = _ticker_clip.size.x
	_cam_t += delta
	if _bg_cam != null:
		_bg_cam.position += Vector2(cos(_cam_t * 0.05), sin(_cam_t * 0.07)) * delta * 9.0
	for n in _flyers.duplicate():
		if not is_instance_valid(n):
			_flyers.erase(n)
			continue
		n.position += Vector2.RIGHT.rotated(n.heading) * n.get_meta("speed") * delta
		if n.position.x < _bg_cam.position.x - 1000:
			_flyers.erase(n)
			n.queue_free()
			_spawn_flyer(false)


func _build_ui() -> void:
	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 110)
	root.add_theme_constant_override("margin_top", 90)
	root.add_theme_constant_override("margin_bottom", 60)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(col)
	var kicker := UITheme.label("THE LANTERN STRAIT · A TURN-BASED AIR DEFENSE GAME", 15, Color(Palette.NEON_PINK, 0.9), UITheme.font_semibold)
	col.add_child(kicker)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", -26)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title_box)
	var logo := Art.tex("ui/logo")
	if logo != null:
		var lr := TextureRect.new()
		lr.texture = logo
		lr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		lr.custom_minimum_size = Vector2(150.0 * logo.get_width() / maxf(1.0, logo.get_height()), 150)
		lr.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		lr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_box.add_theme_constant_override("separation", 0)
		title_box.add_child(lr)
	else:
		var t1 := UITheme.label("ISLES OF", 64, UITheme.TEXT, UITheme.font_bold)
		var t2 := UITheme.label("RESISTANCE", 80, UITheme.ACCENT, UITheme.font_bold)
		t1.add_theme_constant_override("outline_size", 10)
		t1.add_theme_color_override("font_outline_color", Color(0.01, 0.03, 0.06, 0.8))
		t2.add_theme_constant_override("outline_size", 14)
		t2.add_theme_color_override("font_outline_color", Color(Palette.COBALT, 0.22))
		title_box.add_child(t1)
		title_box.add_child(t2)
	var sub := UITheme.label("The old order is buffering. A rising power wants its turn. Tessera wants a vote.", 18, UITheme.TEXT)
	col.add_child(sub)
	var pro := UITheme.label("Tessera makes nearly every advanced chip on Earth. The Celestine Commonwealth calls it a lost province.\nThe Hesperian Federation calls it “strategically ambiguous.” Tonight, the Commonwealth declared a quarantine.", 14, UITheme.TEXT_DIM)
	col.add_child(pro)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 30)
	col.add_child(gap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 10)
	row.add_child(_menu_box)
	if Session.has_save():
		var info := Session.save_summary()
		if not info.is_empty():
			var cb := _menu_button("Continue", func(): Session.continue_game())
			_first_button = cb
			var what := "Skirmish · %s · Turn %d · Wave %d/%d" % [info["difficulty"], info["turn"], info["wave"], info["waves_total"]]
			if int(info.get("mission", 0)) > 0:
				what = "Campaign · Mission %d: %s · Turn %d" % [info["mission"], info["mission_title"], info["turn"]]
			var l := UITheme.label(what, 12, UITheme.TEXT_DIM)
			_menu_box.add_child(cb)
			_menu_box.add_child(l)
		else:
			# A save exists but no copy of it reads back sound: say so rather than hide it.
			var cb := _menu_button("Continue", func(): pass)
			cb.disabled = true
			cb.tooltip_text = "This saved game is damaged or was made by an incompatible version."
			_menu_box.add_child(cb)
			_menu_box.add_child(UITheme.label("The saved game can't be read. Starting a new game replaces it.", 12, Defs.WARN))
	var camp := _menu_button("Campaign", func(): _open(CampaignPanel.new()))
	camp.tooltip_text = "Defend Taiwan: six short missions, from the first drone incursions to the crossing. Each one adds a few new tools, so it is the best place to start."
	_menu_box.add_child(camp)
	if _first_button == null:
		_first_button = camp
	var sk := _menu_button("Skirmish", _toggle_new_panel)
	_skirmish_button = sk
	sk.tooltip_text = "The full sandbox in the fictional Lantern Strait: a random archipelago, every system unlocked, your choice of difficulty."
	_menu_box.add_child(sk)
	var training := _menu_button("Field Training", func():
		Modal.replace_save_then(self, func(): Session.start_new(randi() % 1000000 + 1, "recruit", true)))
	training.tooltip_text = "A one-minute interactive tutorial at the start of a Recruit skirmish: camera, building, coverage and your objective."
	_menu_box.add_child(training)
	_menu_box.add_child(_menu_button("How to Play", func(): _open(HowToPlayPanel.new())))
	_menu_box.add_child(_menu_button("Settings", func(): _open(SettingsPanel.new())))
	_menu_box.add_child(_menu_button("Quit", func(): get_tree().quit()))
	_build_new_panel(row)
	_build_scores()
	_build_ticker()
	var ver := UITheme.label("v%s  ·  Godot %s" % [ProjectSettings.get_setting("application/config/version", ""), Engine.get_version_info()["string"]], 12, Color(UITheme.TEXT_DIM, 0.7))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.offset_left = 16
	ver.offset_top = -28
	add_child(ver)


static func _facing(tiles: Dictionary, h: Vector2i) -> int:
	for i in 6:
		var nb: Vector2i = h + Hex.DIRS[i]
		if tiles.has(nb) and Defs.TERRAIN[tiles[nb]]["water"]:
			return i
	return -1


func _menu_button(text: String, cb: Callable) -> Button:
	var b := UITheme.button(text, 300, 50)
	b.add_theme_font_size_override("font_size", 20)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func():
		Audio.play("click")
		cb.call())
	b.mouse_entered.connect(func(): Audio.play("hover", -6.0))
	return b


func _build_new_panel(row: HBoxContainer) -> void:
	_new_panel = PanelContainer.new()
	_new_panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.04, 0.08, 0.12, 0.94), UITheme.ACCENT, 1, 8, Vector4(22, 18, 22, 18)))
	_new_panel.custom_minimum_size = Vector2(500, 0)
	_new_panel.visible = false
	_new_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_new_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_new_panel.add_child(vb)
	vb.add_child(UITheme.label("SKIRMISH", 22, UITheme.ACCENT, UITheme.font_bold))
	vb.add_child(UITheme.label("Difficulty", 14, UITheme.TEXT_DIM))
	var dr := HBoxContainer.new()
	dr.add_theme_constant_override("separation", 8)
	vb.add_child(dr)
	for d in Defs.DIFFICULTY_ORDER:
		var b := UITheme.button(Defs.DIFFICULTY[d]["name"], 112, 42)
		b.toggle_mode = true
		b.pressed.connect(func():
			Audio.play("click")
			_set_diff(d))
		dr.add_child(b)
		_diff_buttons[d] = b
	_diff_desc = UITheme.label("", 14, UITheme.TEXT)
	_diff_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diff_desc.custom_minimum_size = Vector2(472, 44)
	vb.add_child(_diff_desc)
	vb.add_child(UITheme.label("Map seed", 14, UITheme.TEXT_DIM))
	var sr := HBoxContainer.new()
	sr.add_theme_constant_override("separation", 8)
	_seed_edit = LineEdit.new()
	_seed_edit.text = str(randi() % 1000000 + 1)
	_seed_edit.custom_minimum_size = Vector2(220, 40)
	_seed_edit.max_length = 9
	# Clicking still focuses it; Tab reaches it only while the menu itself is used from the keyboard
	# (KeyNav), never from inside a dialog on top.
	_seed_edit.focus_mode = Control.FOCUS_CLICK
	sr.add_child(_seed_edit)
	var dice := UITheme.button("Randomize", 0, 40)
	dice.pressed.connect(func():
		Audio.play("click")
		_seed_edit.text = str(randi() % 1000000 + 1))
	sr.add_child(dice)
	vb.add_child(sr)
	var go := UITheme.button("Deploy  ▸", 0, 52)
	go.add_theme_font_size_override("font_size", 22)
	go.add_theme_stylebox_override("normal", UITheme.box(Color(0.1, 0.36, 0.38, 0.97), UITheme.ACCENT, 2, 7))
	go.add_theme_stylebox_override("hover", UITheme.box(Color(0.14, 0.46, 0.47, 1.0), Color.WHITE, 2, 7))
	go.pressed.connect(_start)
	vb.add_child(go)
	# First skirmish: start on Recruit. Returning commanders default to Regular.
	_set_diff("recruit" if Session.highscores().is_empty() else "regular")


func _set_diff(d: String) -> void:
	_diff = d
	for k in _diff_buttons:
		_diff_buttons[k].set_pressed_no_signal(k == d)
	_diff_desc.text = Defs.DIFFICULTY[d]["desc"]


func _toggle_new_panel() -> void:
	_new_panel.visible = not _new_panel.visible
	if _new_panel.visible:
		_new_panel.modulate.a = 0.0
		create_tween().tween_property(_new_panel, "modulate:a", 1.0, 0.2)
	# From the keyboard, focus follows the setup panel in and back out.
	var f := get_viewport().gui_get_focus_owner()
	if f != null and is_ancestor_of(f):
		KeyNav.begin(self, _diff_buttons.get(_diff) if _new_panel.visible else _skirmish_button)


func _start() -> void:
	Audio.play("build")
	var text := _seed_edit.text.strip_edges()
	var sd := int(text) if text.is_valid_int() else 0
	if sd <= 0:
		sd = hash(text) % 1000000 + 1
	Modal.replace_save_then(self, func(): Session.start_new(absi(sd), _diff))


func _build_scores() -> void:
	var scores := Session.highscores()
	if scores.is_empty():
		return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(0.04, 0.08, 0.12, 0.85), UITheme.BORDER, 1, 8, Vector4(18, 14, 18, 14)))
	p.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	p.offset_left = -390
	p.offset_right = -24
	p.offset_bottom = -24
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	p.add_child(vb)
	vb.add_child(UITheme.label("HALL OF FAME", 16, Defs.GOLD, UITheme.font_bold))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	vb.add_child(grid)
	var i := 1
	for s in scores.slice(0, 6):
		grid.add_child(UITheme.label("%d." % i, 13, UITheme.TEXT_DIM))
		grid.add_child(UITheme.label(str(s["score"]), 13, UITheme.TEXT, UITheme.font_bold))
		grid.add_child(UITheme.label(Defs.DIFFICULTY.get(s["difficulty"], {"name": "?"})["name"], 13, UITheme.TEXT_DIM))
		var res := UITheme.label("Victory" if s["result"] == "victory" else "Defeat · wave %s" % s["waves"], 13, Defs.GOOD if s["result"] == "victory" else Defs.BAD)
		grid.add_child(res)
		i += 1


func _open(m: Modal) -> void:
	if _modal != null and is_instance_valid(_modal):
		_modal.queue_free()
	_modal = m
	add_child(m)
	m.open_anim()
