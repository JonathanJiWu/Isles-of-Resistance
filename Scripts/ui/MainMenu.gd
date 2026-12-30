extends Control
## Title screen: the wafer at dusk (or supplied key art), campaign setup, settings, help and
## high scores.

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
	if art == null:
		var scene := WaferScene.new()
		scene.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(scene)
		return
	# Supplied key art, darkened toward the left where the menu sits.
	var pic := TextureRect.new()
	pic.texture = art
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pic)
	var grad := Gradient.new()
	grad.set_color(0, Color(Palette.NIGHT_NAVY, 0.85))
	grad.set_color(1, Color(Palette.NIGHT_NAVY, 0.15))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_to = Vector2(0.75, 0)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


## F6 reloads plug-in art from disk and rebuilds the title screen (see docs/ART_GUIDE.md). Tab or
## an arrow key starts keyboard use of the menu (KeyNav).
func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F6:
		Art.rescan()
		get_tree().reload_current_scene()
	elif get_viewport().gui_get_focus_owner() == null and KeyNav.starts(e) and not is_instance_valid(_modal) \
			and KeyNav.begin(self, _first_button):
		get_viewport().set_input_as_handled()


func _build_ticker() -> void:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UITheme.slot_box())
	strip.set_anchors_preset(Control.PRESET_TOP_WIDE)
	strip.offset_bottom = 24
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 0)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(hb)
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", UITheme.lamp_box())
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl := UITheme.label("LIVE", 12, Palette.POSTER_WHITE, UITheme.font_bold)
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_child(tl)
	hb.add_child(tag)
	_ticker_clip = Control.new()
	_ticker_clip.clip_contents = true
	_ticker_clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticker_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_ticker_clip)
	var items: Array = []
	for outlet in ["hnn", "ccb", "lpb", "sol"]:
		var pool: Array = Lore.NEWS[outlet]["quiet"]
		items.append("%s · %s" % [Lore.NEWS[outlet]["tag"], pool[randi() % pool.size()].format({"city": "Saltmere"})])
	items.append(Lore.ADS[randi() % Lore.ADS.size()])
	items.append(Lore.ADS[randi() % Lore.ADS.size()])
	_ticker = UITheme.label("     ◆     ".join(items), 13, UITheme.TEXT, UITheme.font_semibold)
	_ticker.position = Vector2(1600, 1)
	_ticker_clip.add_child(_ticker)


func _process(delta: float) -> void:
	if _ticker != null:
		_ticker.position.x -= 60.0 * delta
		if _ticker.position.x < -_ticker.size.x:
			_ticker.position.x = _ticker_clip.size.x


func _build_ui() -> void:
	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 110)
	# Continue and its line need room: with a saved game everything moves up and closer together.
	var full := Session.has_save()
	root.add_theme_constant_override("margin_top", 48 if full else 90)
	root.add_theme_constant_override("margin_bottom", 60)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(col)
	var kicker := UITheme.label("THE LANTERN STRAIT · A TURN-BASED AIR DEFENSE GAME", 13, Palette.MEDAL_GOLD, UITheme.spaced(UITheme.font_bold, 5))
	col.add_child(kicker)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", -26)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title_box)
	# "ISLES OF" letterspaced over "RESISTANCE", poster white, no glow.
	title_box.add_theme_constant_override("separation", -40)
	title_box.add_child(UITheme.label("ISLES OF", 50, Palette.POSTER_WHITE, UITheme.spaced(UITheme.font_label, 16)))
	title_box.add_child(UITheme.label("RESISTANCE", 104, Palette.POSTER_WHITE, UITheme.spaced(UITheme.font_heading, 3)))
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(560, 14)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func():
		rule.draw_line(Vector2(2, 7), Vector2(110, 7), Palette.AMBER, 2.0)
		rule.draw_line(Vector2(122, 7), Vector2(560, 7), Color(Palette.TEXT_DIM, 0.3), 1.0))
	col.add_child(rule)
	var sub := UITheme.label("The old order is buffering. A rising power wants its turn. Tessera wants a vote.", 18, UITheme.TEXT)
	col.add_child(sub)
	var pro := UITheme.label("Tessera makes nearly every advanced chip on Earth. The Celestine Commonwealth calls it a lost province.\nThe Hesperian Federation calls it “strategically ambiguous.” Tonight, the Commonwealth declared a quarantine.", 14, UITheme.TEXT_DIM)
	col.add_child(pro)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6 if full else 30)
	col.add_child(gap)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 8 if full else 10)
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
	for b in _menu_box.get_children():
		if b is Button:
			UITheme.style_key(b, b == _first_button)
	_build_new_panel(row)
	UITheme.fit(self)
	Touch.changed.connect(func(): UITheme.fit(self))
	_build_scores()
	_build_ticker()
	var ver := UITheme.label("v%s  ·  Godot %s" % [ProjectSettings.get_setting("application/config/version", ""), Engine.get_version_info()["string"]], 12, Color(UITheme.TEXT_DIM, 0.7))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.offset_left = 16
	ver.offset_top = -28
	add_child(ver)
	if Art.tex("ui/menu_background") == null:
		var cap := UITheme.label("FAB 18 · SILICA POINT · DUSK", 11, Color(UITheme.TEXT_DIM, 0.7), UITheme.spaced(UITheme.font_semibold, 3))
		cap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		cap.offset_left = -360
		cap.offset_right = -24
		cap.offset_top = -28
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(cap)


func _menu_button(text: String, cb: Callable) -> Button:
	var b := UITheme.button(text, 300, 50)
	b.add_theme_font_size_override("font_size", 20)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func():
		Audio.play("click")
		cb.call())
	b.mouse_entered.connect(func():
		if not Touch.finger:
			Audio.play("hover", -6.0))
	return b


func _build_new_panel(row: HBoxContainer) -> void:
	_new_panel = PanelContainer.new()
	_new_panel.add_theme_stylebox_override("panel", UITheme.module_box(true, Vector4(22, 18, 22, 18 + ConsoleStyle.THICK)))
	_new_panel.custom_minimum_size = Vector2(500, 0)
	_new_panel.visible = false
	_new_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_new_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_new_panel.add_child(vb)
	vb.add_child(UITheme.heading("Skirmish", 22))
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
	_seed_edit.gui_input.connect(_on_seed_input)
	sr.add_child(_seed_edit)
	var dice := UITheme.button("Randomize", 0, 40)
	dice.pressed.connect(func():
		Audio.play("click")
		_seed_edit.text = str(randi() % 1000000 + 1))
	sr.add_child(dice)
	vb.add_child(sr)
	var go := UITheme.button("Deploy  ▸", 0, 52)
	go.add_theme_font_size_override("font_size", 22)
	UITheme.style_key(go, true)
	go.pressed.connect(_start)
	vb.add_child(go)
	# First skirmish: start on Recruit. Returning commanders default to Regular.
	_set_diff("recruit" if Session.highscores().is_empty() else "regular")


## A finger gets a number pad: Godot can't open Windows' on-screen keyboard.
func _on_seed_input(event: InputEvent) -> void:
	if not Touch.finger or not (event is InputEventMouseButton and event.pressed):
		return
	_seed_edit.accept_event()
	_seed_edit.release_focus()
	var pad := NumberPad.new(_seed_edit.text, _seed_edit.max_length)
	pad.done.connect(func(v): _seed_edit.text = v)
	_open(pad)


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
	p.add_theme_stylebox_override("panel", UITheme.module_box(true, Vector4(18, 14, 18, 14 + ConsoleStyle.THICK)))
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
		var res := UITheme.label("Victory" if s["result"] == "victory" else "Defeat · wave %s" % s["waves"], 13, Palette.on_dark(Defs.GOOD if s["result"] == "victory" else Defs.BAD))
		grid.add_child(res)
		i += 1


func _open(m: Modal) -> void:
	if _modal != null and is_instance_valid(_modal):
		_modal.queue_free()
	_modal = m
	add_child(m)
	m.open_anim()
