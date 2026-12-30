class_name HUD
extends Control
## In-game heads-up display: resources, construction panel, selection info, log, end turn,
## banners, wave alerts, tooltips and tutorial hints.

signal build_selected(kind: String)
signal recon_selected
signal end_turn_pressed
signal skip_pressed
signal action_pressed(action: String, id: int)
signal research_pressed
signal coverage_toggled
signal menu_pressed
signal ops_pressed
signal intel_pressed
signal directive_pressed
signal comms_dismissed
signal hint_closed
signal procure_pressed
signal zoom_pressed(factor: float)
signal capital_pressed
signal next_unit_pressed

const LEFT_W := 252.0
const RIGHT_W := 316.0
## The message log: its size, and the least height worth giving it under the left column.
const LOG_SIZE := Vector2(470, 166)
const LOG_LEAST := 120.0

var st: GameState
var _chips := {}
var _build_buttons := {}
var _recon_btn: Button
var _info_scroll: ScrollContainer
var _info_box: VBoxContainer
var _log: RichTextLabel
var _end_btn: Button
var _end_sub: Label
var _banner: PanelContainer
var _banner_label: Label
var _banner_sub: Label
var _intercept_queue: Array = []
var _wave_panel: PanelContainer
var _wave_box: VBoxContainer
var _tooltip: PanelContainer
var _tooltip_label: RichTextLabel
var _tip_at := Vector2.INF   # the finger the tooltip belongs to; INF: the mouse
var _toast: PanelContainer
var _toast_label: Label
var _hint: PanelContainer
var _hint_label: RichTextLabel
var _cov_btn: Button
var _intel_label: RichTextLabel
var _busy := false
var _research_btn: Button
var _end_lock_tween: Tween
var _log_hold := 0
var _active_build := ""
var _wave_tween: Tween
var _banner_tween: Tween
var _toast_tween: Tween
var _ticker_clip: Control
var _ticker_label: Label
var _ticker_text := ""
var _ops_btn: Button
var _intel_btn: Button
var _comms: PanelContainer
var _comms_icon_slot: Control
var _comms_name: Label
var _comms_title: Label
var _comms_text: RichTextLabel
var _intercept: PanelContainer
var _intercept_label: RichTextLabel
var _intercept_tween: Tween
var _subtitle: Label
var _procure_btn: Button
var _scope: ThreatScope
var _threat_count: RichTextLabel
var _count_tweens := {}
var _end_primary := -1   # which keycap the end-turn button wears: 1 primary, 0 plain
var _aid: PlayerAid
var _aid_btn: Button
var order_bar: OrderBar
var map_keys: VBoxContainer   # zoom, capital, next unit: what only the keyboard does otherwise
var _left: PanelContainer
var _log_panel: PanelContainer
var _info_panel: PanelContainer
var _threat_panel: PanelContainer
var _shown := Hex.INVALID     # what the info panel is about
## Field training has its panel at the bottom of the map.
var training := false:
	set(v):
		training = v
		_layout()
var _worded: Array = []       # [control, property, text] of the texts with a touch version (Wording)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func build(p_state: GameState) -> void:
	st = p_state
	_build_top_bar()
	_build_ticker()
	_build_left_panel()
	_build_right_panel()
	_build_log()
	_build_aid()
	_build_end_turn()
	_build_map_keys()
	_build_overlays()
	resized.connect(_layout)
	_left.minimum_size_changed.connect(_layout)
	Touch.changed.connect(apply_touch)
	apply_touch()


## Sizes, texts and keys for a finger or for the mouse, whichever Touch says.
func apply_touch() -> void:
	UITheme.fit(self)
	_left.get_child(0).add_theme_constant_override("separation", 3 if Touch.on else 4)
	map_keys.visible = Touch.on
	for w in _worded:
		w[0].set(w[1], Wording.of(w[2]))
	refresh()
	show_selection(_shown)
	_layout()


## A text of the console that has a touch version (see Wording).
func _word(c: Control, property: String, text: String) -> void:
	c.set(property, Wording.of(text))
	_worded.append([c, property, text])


## Stands the message log under the left column where there is room for it, or else beside it, and the
## player aid after it.
func _layout() -> void:
	_left.reset_size()
	var column := _left.position.y + _left.size.y + 8.0
	var under := size.y - 10.0 - column >= LOG_LEAST
	var x := 10.0 if under else _left.position.x + _left.size.x + 10.0
	_log_panel.offset_left = x
	_log_panel.offset_right = x + LOG_SIZE.x
	_log_panel.offset_top = maxf(-10.0 - LOG_SIZE.y, column - size.y) if under else -10.0 - LOG_SIZE.y
	_aid.offset_left = _log_panel.offset_right + 10.0
	_aid.offset_right = _aid.offset_left + _aid.custom_minimum_size.x
	# With the log beside the column, field training's panel would cover half of it and of the aid.
	var crowded := training and not under
	_log_panel.visible = not crowded
	_aid.visible = _aid_btn.button_pressed and not crowded
	# Intercepted voices are captioned at the bottom, clear of the log if it stands there.
	_intercept.offset_bottom = -24.0 if under else -20.0 - LOG_SIZE.y
	_intercept.offset_top = _intercept.offset_bottom - 72.0


## The height at the bottom of the screen that messages must clear.
func _foot() -> float:
	return 120.0 if _log_panel.offset_left < LEFT_W else 22.0 + LOG_SIZE.y + _toast.size.y


# --------------------------------------------------------------------------------------------
# Construction
# --------------------------------------------------------------------------------------------

## A machined metal module.
func _panel(_bg: Color = UITheme.PANEL) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.module_box())
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UITheme.rail_box())
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size.y = 52
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)
	var tb := VBoxContainer.new()
	tb.add_theme_constant_override("separation", -5)
	tb.alignment = BoxContainer.ALIGNMENT_CENTER
	tb.add_child(UITheme.heading("Isles of Resistance", 17))
	_subtitle = UITheme.label("%s · SCORE 0" % Defs.DIFFICULTY[st.difficulty]["name"].to_upper(), 11, UITheme.TEXT_DIM, UITheme.font_semibold)
	tb.add_child(_subtitle)
	var wafer := Control.new()
	wafer.custom_minimum_size = Vector2(30, 30)
	wafer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wafer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wafer.draw.connect(func(): draw_wafer(wafer, wafer.size * 0.5, 13.0))
	row.add_child(wafer)
	row.add_child(tb)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	for k in [["supplies", Defs.GOLD, "Supplies: spent on construction, units, repairs and strikes. Income arrives each turn from your Capital, Cities and Harbors."],
			["research", Palette.TEAL, "Research points: spend them in the Research tree{ [R]|}. Produced by your Capital and Research Labs."],
			["turn", UITheme.TEXT, "Current turn and today's weather."],
			["wave", Defs.ENEMY_COLOR, "Enemy waves launched so far, and when intelligence expects the next one. Poor intelligence widens the window."],
			["stock", Palette.COBALT, "Interceptor stockpile. Every %s shot uses one; trying to stop a ballistic missile uses %d. %s delivers more each turn, and you can order an emergency batch from OPERATIONS. When it runs dry, the %s fall silent." % [Defs.structure_name("sam"), Defs.BMD_COST, Defs.term("factory").capitalize(), Defs.term("sams")]],
			["alert", Palette.AMBER, ""],
			["resolve", Defs.GOLD, "Public Resolve: " + Defs.term("island") + "'s will to keep going. Defiant (75+) adds 10% income; Shaken (below 40) and Breaking (below 20) cut it. Losing cities hurts it; repelling waves, sinking carriers and some directives raise it."],
			["ally", Palette.STEEL_SILVER, ("Allied Support: how far the US and its partners are willing to go. At 55+ every repelled raid brings a resupply convoy, bigger the higher it goes." if Defs.real else "Hesperian Commitment: how much the Federation is willing to help. At 55+ every repelled wave brings an arms shipment, bigger the higher it goes.")]]:
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 6)
		_word(chip, "tooltip_text", k[2])
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		var icon := IconRect.new(k[0], "glyph", 26, 1.0)
		icon.color = k[1]
		chip.add_child(icon)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", -4)
		var v := UITheme.label("0", 17, UITheme.TEXT, UITheme.font_numbers)
		var s := UITheme.label("", 11, UITheme.TEXT_DIM)
		# The reading sits in a recessed glass window.
		var win := PanelContainer.new()
		win.add_theme_stylebox_override("panel", UITheme.readout_box())
		win.mouse_filter = Control.MOUSE_FILTER_IGNORE
		win.add_child(v)
		vb.add_child(win)
		vb.add_child(s)
		_backlight(v, UITheme.TEXT)
		chip.add_child(vb)
		row.add_child(chip)
		_chips[k[0]] = [v, s, icon, chip]
		if not st.mission.is_empty():
			chip.visible = not (k[0] == "research" or (k[0] == "stock" and not st.mission.get("build", []).has("sam")) or st.mission.get("hide_stats", []).has(k[0]))
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp2)
	var rb := UITheme.button("", 0, 36)
	_word(rb, "text", "Research{ [R]|}")
	rb.pressed.connect(func(): Audio.play("click"); research_pressed.emit())
	row.add_child(rb)
	rb.visible = st.mission.is_empty()
	_research_btn = rb
	_aid_btn = UITheme.button("AID", 0, 36)
	_aid_btn.toggle_mode = true
	_aid_btn.tooltip_text = "The player aid: how to read the pieces and marks on the board."
	_aid_btn.toggled.connect(func(on): Audio.play("click"); toggle_aid(on))
	row.add_child(_aid_btn)
	_cov_btn = UITheme.button("", 0, 36)
	_word(_cov_btn, "text", "Coverage{ [V]|}")
	_cov_btn.toggle_mode = true
	_cov_btn.tooltip_text = "Show the combined reach of your air defenses."
	_cov_btn.pressed.connect(func(): Audio.play("click"); coverage_toggled.emit())
	row.add_child(_cov_btn)
	var mb := UITheme.button("", 0, 36)
	_word(mb, "text", "Menu{ [Esc]|}")
	mb.pressed.connect(func(): Audio.play("click"); menu_pressed.emit())
	row.add_child(mb)
	for b in [rb, _aid_btn, _cov_btn, mb]:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _build_ticker() -> void:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UITheme.slot_box())
	strip.set_anchors_preset(Control.PRESET_TOP_WIDE)
	strip.offset_top = 52
	strip.offset_bottom = 76
	strip.mouse_filter = Control.MOUSE_FILTER_STOP
	strip.tooltip_text = "Headlines from Taipei, Fujian, the markets and the region: the same crisis, told from different places." if Defs.real else "Broadcasts: CCB (Commonwealth state media), HNN (Hesperian), LPB (Lumen Public Broadcasting), Strait Talk (pirate radio) and advertisers. Each tells the same war differently."
	add_child(strip)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 0)
	strip.add_child(hb)
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", UITheme.lamp_box())
	var tl := UITheme.label("LIVE", 12, Palette.POSTER_WHITE, UITheme.font_bold)
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_child(tl)
	hb.add_child(tag)
	_ticker_clip = Control.new()
	_ticker_clip.clip_contents = true
	_ticker_clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticker_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_ticker_clip)
	_ticker_label = UITheme.label("", 13, UITheme.TEXT, UITheme.font_semibold)
	_ticker_label.position = Vector2(1600, 1)
	_ticker_clip.add_child(_ticker_label)


func _build_left_panel() -> void:
	var p := _panel()
	p.position = Vector2(10, 84)
	p.custom_minimum_size = Vector2(LEFT_W, 0)
	add_child(p)
	_left = p
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	p.add_child(vb)
	vb.add_child(UITheme.heading("Construct", 14))
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-"]
	var i := 0
	for kind in st.build_list():
		var b := _make_build_button(kind, keys[i] if i < keys.size() else "")
		vb.add_child(b)
		_build_buttons[kind] = b
		i += 1
	vb.add_child(HSeparator.new())
	vb.add_child(UITheme.heading("Operations", 14))
	_recon_btn = _make_row_button("recon", "glyph", "Recon Flight", str(Defs.RECON_COST))
	_recon_btn.tooltip_text = "Fly a reconnaissance sortie: reveal a radius-%d area within %d hexes of your Capital or an Airbase until your next turn. Use it to find enemy carriers. Once per turn." % [Defs.RECON_RADIUS, Defs.RECON_RANGE]
	_recon_btn.pressed.connect(func(): Audio.play("click"); recon_selected.emit())
	vb.add_child(_recon_btn)
	_procure_btn = _make_row_button("stock", "glyph", "Order Interceptors", str(Defs.PROCURE_COST))
	_procure_btn.pressed.connect(func(): Audio.play("click"); procure_pressed.emit())
	vb.add_child(_procure_btn)
	_ops_btn = _make_row_button("cyber", "glyph", "", "")
	_word(_ops_btn.get_meta("name"), "text", "Cyber Ops{  [O]|}")
	_ops_btn.tooltip_text = "Spend research points on hacking operations against the Commonwealth's networks."
	_ops_btn.pressed.connect(func(): Audio.play("click"); ops_pressed.emit())
	vb.add_child(_ops_btn)
	_intel_btn = _make_row_button("intel", "glyph", "", "")
	_word(_intel_btn.get_meta("name"), "text", "Intel Archive{  [I]|}")
	_intel_btn.tooltip_text = "Dossiers, documents, intercepts and contradictory accounts collected during the war."
	_intel_btn.pressed.connect(func(): Audio.play("click"); intel_pressed.emit())
	vb.add_child(_intel_btn)
	if not st.mission.is_empty():
		var ops: Array = st.mission.get("ops", [])
		_recon_btn.visible = ops.has("recon")
		_procure_btn.visible = ops.has("procure")
		_ops_btn.visible = false
		_intel_btn.visible = false
		_recon_btn.tooltip_text = "Fly a reconnaissance sortie: reveal a radius-%d area within %d hexes of %s or an air base until your next turn. Use it to find amphibious groups. Once per turn." % [Defs.RECON_RADIUS, Defs.RECON_RANGE, st.capital().get("name", "the capital")]
		var any_ops := ops.has("recon") or ops.has("procure")
		vb.get_child(vb.get_child_count() - 5).visible = any_ops
		vb.get_child(vb.get_child_count() - 6).visible = any_ops


func _make_row_button(kind: String, mode: String, text: String, cost: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(LEFT_W - 24, 34)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 6
	hb.offset_right = -10
	hb.offset_bottom = -ConsoleStyle.WALL
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 8)
	b.add_child(hb)
	var icon := IconRect.new(kind, mode, 30, 0.9)
	if mode == "glyph":
		icon.icon_scale = 1.3
	hb.add_child(icon)
	var name_l := UITheme.label(text, 14, UITheme.TEXT, UITheme.font_semibold)
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.clip_text = true
	hb.add_child(name_l)
	var cost_l := UITheme.label(cost, 14, Defs.GOLD, UITheme.font_bold)
	cost_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(cost_l)
	b.set_meta("icon", icon)
	b.set_meta("name", name_l)
	b.set_meta("cost", cost_l)
	b.set_meta("legend", hb)
	_backlight(name_l, UITheme.TEXT)
	return b


func _make_build_button(kind: String, hotkey: String) -> Button:
	var def: Dictionary = Defs.STRUCTURES[kind]
	var b := _make_row_button(kind, "structure", Defs.structure_name(kind), str(def["cost"]))
	b.toggle_mode = true
	b.set_meta("hotkey", hotkey)
	if hotkey != "":
		# The quick-build key, engraved in the cap's corner (a light edge below the cut).
		var key := UITheme.label("", 11, UITheme.TEXT_DIM, UITheme.font_bold)
		_word(key, "text", "{%s|}" % hotkey)
		key.position = Vector2(4, 13)
		key.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.16))
		key.add_theme_constant_override("shadow_offset_x", 0)
		key.add_theme_constant_override("shadow_offset_y", 1)
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(key)
	# An LED that lights on the active key.
	var led := ColorRect.new()
	led.size = Vector2(4, 4)
	led.position = Vector2(LEFT_W - 24 - 7, 3)
	led.color = Palette.SEAM
	led.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(led)
	b.set_meta("led", led)
	b.pressed.connect(func():
		Audio.play("click")
		build_selected.emit(kind))
	b.mouse_entered.connect(func():
		if not Touch.finger:
			Audio.play("hover", -8.0))
	return b


func _build_right_panel() -> void:
	var p := _panel()
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.offset_left = -RIGHT_W - 10
	p.offset_right = -10
	p.offset_top = 84
	p.offset_bottom = 560
	add_child(p)
	_info_panel = p
	_info_scroll = ScrollContainer.new()
	_info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(_info_scroll)
	_info_box = VBoxContainer.new()
	_info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_box.add_theme_constant_override("separation", 6)
	_info_scroll.add_child(_info_box)


func _build_log() -> void:
	var p := _panel(Color(0.03, 0.06, 0.1, 0.82))
	p.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	p.offset_bottom = -10   # the rest is _layout's
	add_child(p)
	_log_panel = p
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", 13)
	_log.add_theme_font_size_override("bold_font_size", 13)
	_log.add_theme_font_size_override("italics_font_size", 13)
	_log.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(_log)


## The player aid, on the console's lower left beside the log.
func _build_aid() -> void:
	_aid = PlayerAid.new()
	_aid.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_aid.offset_top = -10 - _aid.custom_minimum_size.y
	_aid.offset_bottom = -10
	add_child(_aid)
	_aid_btn.set_pressed_no_signal(PlayerAid.shown(Settings.show_aid, st.difficulty, int(st.mission.get("num", 0))))


## Shows or hides the player aid; the choice is remembered.
func toggle_aid(on: bool) -> void:
	Settings.show_aid = 1 if on else 0
	Settings.save_settings()
	_layout()


func _build_end_turn() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	box.offset_left = -RIGHT_W - 10
	box.offset_right = -10
	box.offset_top = -330
	box.offset_bottom = -10
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var intel := _panel()
	_threat_panel = intel
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 4)
	iv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intel.add_child(iv)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scope = ThreatScope.new()
	_scope.custom_minimum_size = Vector2(58, 58)
	head.add_child(_scope)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hv.add_child(UITheme.heading("Threats", 13))
	_threat_count = RichTextLabel.new()
	_threat_count.bbcode_enabled = true
	_threat_count.fit_content = true
	_threat_count.add_theme_font_size_override("normal_font_size", 12)
	_threat_count.add_theme_font_size_override("bold_font_size", 12)
	_threat_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hv.add_child(_threat_count)
	head.add_child(hv)
	iv.add_child(head)
	_intel_label = RichTextLabel.new()
	_intel_label.bbcode_enabled = true
	_intel_label.fit_content = true
	_intel_label.add_theme_font_size_override("normal_font_size", 12)
	_intel_label.add_theme_font_size_override("bold_font_size", 12)
	_intel_label.add_theme_font_size_override("italics_font_size", 12)
	_intel_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	iv.add_child(_intel_label)
	box.add_child(intel)
	_end_btn = Button.new()
	_end_btn.custom_minimum_size = Vector2(RIGHT_W, 66)
	_end_btn.focus_mode = Control.FOCUS_NONE
	_end_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_end_btn.add_theme_font_override("font", UITheme.font_bold)
	_end_btn.add_theme_font_size_override("font_size", 24)
	_set_end_key(true)
	# "SPACE", printed small on the cap.
	var cap := UITheme.label("", 10, Color(1, 1, 1, 0.72), UITheme.font_bold)
	_word(cap, "text", "{SPACE|}")
	cap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cap.offset_left = -70
	cap.offset_right = -12
	cap.offset_top = 7
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_btn.add_child(cap)
	_end_btn.pressed.connect(func():
		Audio.play("click")
		if _busy:
			skip_pressed.emit()
		elif st.story.pending != "" and st.result == "":
			directive_pressed.emit()
		else:
			end_turn_pressed.emit())
	box.add_child(_end_btn)
	_end_sub = UITheme.label("", 12, UITheme.TEXT_DIM)
	_end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_end_sub)


## At the map's right edge, for a finger: zoom in, zoom out, the capital, the next unit.
func _build_map_keys() -> void:
	map_keys = VBoxContainer.new()
	map_keys.add_theme_constant_override("separation", 6)
	map_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_keys.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map_keys.offset_right = -RIGHT_W - 20
	map_keys.offset_left = map_keys.offset_right - 52
	map_keys.offset_top = 172
	add_child(map_keys)
	for k in [["+", "", "Zoom in", func(): zoom_pressed.emit(1.25)], ["−", "", "Zoom out", func(): zoom_pressed.emit(0.8)],
			["", "structure capital", "Go to %s" % st.capital().get("name", "the capital"), func(): capital_pressed.emit()],
			["", "unit interceptor", "Select the next unit with orders left", func(): next_unit_pressed.emit()]]:
		var b := UITheme.button(k[0], 52, 56)
		b.add_theme_font_override("font", UITheme.font_bold)
		b.add_theme_font_size_override("font_size", 24)
		b.tooltip_text = k[2]
		b.pressed.connect(func():
			Audio.play("click")
			k[3].call())
		if k[1] != "":
			var icon := IconRect.new(k[1].get_slice(" ", 1), k[1].get_slice(" ", 0), 34)
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
			icon.offset_bottom -= ConsoleStyle.WALL
			b.add_child(icon)
		map_keys.add_child(b)


func _build_overlays() -> void:
	# Under the ticker, in the middle of the map between the side panels.
	order_bar = OrderBar.new()
	order_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	order_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	order_bar.offset_left = (LEFT_W - RIGHT_W) * 0.5
	order_bar.offset_right = order_bar.offset_left
	order_bar.offset_top = 84
	order_bar.visibility_changed.connect(func():
		if order_bar.visible:
			_clear_banner())
	add_child(order_bar)

	_banner = PanelContainer.new()
	_banner.add_theme_stylebox_override("panel", UITheme.module_box(false, Vector4(28, 10, 28, 12 + ConsoleStyle.THICK)))
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.offset_top = 92
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.modulate.a = 0.0
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 0)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(bv)
	_banner_label = UITheme.heading("", 26)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(_banner_label)
	_banner_sub = UITheme.label("", 14, UITheme.TEXT)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.visible = false
	bv.add_child(_banner_sub)
	add_child(_banner)

	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override("panel", UITheme.module_box(false))
	_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hint.offset_top = 172
	_hint.custom_minimum_size = Vector2(560, 0)
	_hint.offset_left = -280
	_hint.offset_right = 280
	_hint.visible = false
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_hint.add_child(hb)
	_hint_label = RichTextLabel.new()
	_hint_label.bbcode_enabled = true
	_hint_label.fit_content = true
	_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_label.add_theme_font_size_override("normal_font_size", 14)
	_hint_label.add_theme_font_size_override("bold_font_size", 14)
	_hint_label.add_theme_font_size_override("italics_font_size", 14)
	hb.add_child(_hint_label)
	var close := UITheme.button("", 0, 30)
	_word(close, "text", "Got it{  [Space]|}")
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func():
		Audio.play("click")
		dismiss_hint())
	hb.add_child(close)
	add_child(_hint)

	_comms = PanelContainer.new()
	_comms.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_comms.offset_top = 172
	_comms.custom_minimum_size = Vector2(640, 0)
	_comms.offset_left = -320
	_comms.offset_right = 320
	_comms.visible = false
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	_comms.add_child(cv)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_comms_icon_slot = Control.new()
	_comms_icon_slot.custom_minimum_size = Vector2(40, 40)
	head.add_child(_comms_icon_slot)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -3)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_comms_name = UITheme.label("", 16, UITheme.TEXT, UITheme.font_bold)
	_comms_title = UITheme.label("", 12, UITheme.TEXT_DIM)
	names.add_child(_comms_name)
	names.add_child(_comms_title)
	head.add_child(names)
	var cont := UITheme.button("Continue  ▸", 0, 32)
	cont.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_word(cont, "tooltip_text", "{SPACE|}")
	cont.pressed.connect(dismiss_comms)
	head.add_child(cont)
	cv.add_child(head)
	_comms_text = RichTextLabel.new()
	_comms_text.bbcode_enabled = true
	_comms_text.fit_content = true
	_comms_text.add_theme_font_size_override("normal_font_size", 15)
	_comms_text.add_theme_font_size_override("bold_font_size", 15)
	_comms_text.add_theme_font_size_override("italics_font_size", 15)
	cv.add_child(_comms_text)
	add_child(_comms)

	_intercept = PanelContainer.new()
	_intercept.add_theme_stylebox_override("panel", UITheme.readout_box(Vector4(14, 7, 14, 7)))
	_intercept.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_intercept.custom_minimum_size = Vector2(600, 0)
	_intercept.offset_left = -300
	_intercept.offset_right = 300
	_intercept.offset_top = -96
	_intercept.offset_bottom = -24
	_intercept.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_intercept.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intercept.modulate.a = 0.0
	_intercept_label = RichTextLabel.new()
	_intercept_label.bbcode_enabled = true
	_intercept_label.fit_content = true
	_intercept_label.add_theme_font_size_override("normal_font_size", 14)
	_intercept_label.add_theme_font_size_override("bold_font_size", 13)
	_intercept_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intercept.add_child(_intercept_label)
	add_child(_intercept)

	_wave_panel = PanelContainer.new()
	_wave_panel.add_theme_stylebox_override("panel", UITheme.module_box(true, Vector4(26, 16, 26, 18 + ConsoleStyle.THICK)))
	_wave_panel.set_anchors_preset(Control.PRESET_CENTER)
	_wave_panel.custom_minimum_size = Vector2(560, 0)
	_wave_panel.offset_left = -280
	_wave_panel.offset_right = 280
	_wave_panel.offset_top = -170
	_wave_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_wave_panel.visible = false
	# A click closes it; a finger closes it by lifting, so one held on a picture can have it explained.
	_wave_panel.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed != Touch.finger and Rect2(Vector2.ZERO, _wave_panel.size).has_point(ev.position):
			hide_wave_alert())
	_wave_box = VBoxContainer.new()
	_wave_box.add_theme_constant_override("separation", 8)
	_wave_panel.add_child(_wave_box)
	add_child(_wave_panel)

	_toast = PanelContainer.new()
	_toast.add_theme_stylebox_override("panel", UITheme.readout_box(Vector4(16, 8, 16, 8)))
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.offset_top = -120
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	_toast_label = UITheme.label("", 16, UITheme.TEXT, UITheme.font_semibold)
	_toast.add_child(_toast_label)
	add_child(_toast)

	_tooltip = PanelContainer.new()
	_tooltip.add_theme_stylebox_override("panel", UITheme.readout_box(Vector4(10, 7, 10, 7)))
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.visible = false
	_tooltip_label = RichTextLabel.new()
	_tooltip_label.bbcode_enabled = true
	_tooltip_label.fit_content = true
	_tooltip_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tooltip_label.add_theme_font_size_override("normal_font_size", 13)
	_tooltip_label.add_theme_font_size_override("bold_font_size", 14)
	_tooltip_label.add_theme_font_size_override("italics_font_size", 13)
	_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.add_child(_tooltip_label)
	add_child(_tooltip)


## The end-turn button's keycap: the cobalt primary key, or a plain one (skipping, a directive).
func _set_end_key(primary: bool) -> void:
	if _end_primary == int(primary):
		return
	_end_primary = int(primary)
	UITheme.style_key(_end_btn, primary)


## A keycap's legend sits on its face, and goes down with the key while it is held (the active build).
func _key_down(b: Button, down: bool) -> void:
	var hb: Control = b.get_meta("legend")
	hb.offset_top = ConsoleStyle.TRAVEL if down else 0.0
	hb.offset_bottom = -ConsoleStyle.WALL + (ConsoleStyle.TRAVEL if down else 0.0)
	var led: ColorRect = b.get_meta("led", null)
	if led != null:
		led.color = Palette.AMBER if down else Palette.SEAM
		led.position.y = 3.0 + (ConsoleStyle.TRAVEL if down else 0.0)


## After dark, readouts and key legends are backlit: a faint glow in their own colour.
func _backlight(l: Label, col: Color) -> void:
	if MapView.dark <= 0.0:
		return
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(col, 0.16))


## Counts a chip up (or down) to `value` over UITheme.count_time(), or shows it at once.
func _count(k: String, value: int) -> void:
	var l: Label = _chips[k][0]
	var from: int = l.get_meta("value", value)
	l.set_meta("value", value)
	if _count_tweens.has(k):
		_count_tweens[k].kill()
		_count_tweens.erase(k)
	var dur := UITheme.count_time(Settings.skip_animations, Settings.anim_speed)
	if dur <= 0.0 or from == value or not is_inside_tree():
		l.text = str(value)
		return
	var tw := create_tween()
	tw.tween_method(func(x: float): l.text = str(int(round(x))), float(from), float(value), dur)
	_count_tweens[k] = tw


## The game's emblem, drawn in code: a silicon wafer, its dies lit in the prismatic ramp.
static func draw_wafer(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c + Vector2(0.8, 1.2), r, Color(Palette.SHADOW_INK, 0.5))
	var n: int = Palette.RAMP.size()
	for i in n:
		var y0 := -r + 2.0 * r * i / n
		var y1 := -r + 2.0 * r * (i + 1) / n
		var pts := PackedVector2Array()
		for k in 7:
			var y := lerpf(y0, y1, k / 6.0)
			pts.append(c + Vector2(sqrt(maxf(r * r - y * y, 0.0)), y))
		for k in 7:
			var y := lerpf(y1, y0, k / 6.0)
			pts.append(c + Vector2(-sqrt(maxf(r * r - y * y, 0.0)), y))
		ci.draw_colored_polygon(pts, Palette.RAMP[i])
	var grid := Color(Palette.NIGHT_NAVY, 0.35)
	var step := r * 0.42
	for k in range(-2, 3):
		var o := k * step
		var h := sqrt(maxf(r * r - o * o, 0.0))
		ci.draw_line(c + Vector2(o, -h), c + Vector2(o, h), grid, 1.0, true)
		ci.draw_line(c + Vector2(-h, o), c + Vector2(h, o), grid, 1.0, true)
	ci.draw_arc(c, r, 0.0, TAU, 40, Color(Palette.BONE, 0.85), 1.2, true)
	ci.draw_line(c + Vector2(-r * 0.4, r * 0.92), c + Vector2(r * 0.4, r * 0.92), Color(Palette.NIGHT_NAVY, 0.9), 2.0)


# --------------------------------------------------------------------------------------------
# Refresh
# --------------------------------------------------------------------------------------------

## Controls the tutorial points at.
func build_button(kind: String) -> Control:
	return _build_buttons.get(kind)


func coverage_button() -> Control:
	return _cov_btn


func end_turn_button() -> Control:
	return _end_btn


func refresh() -> void:
	if st == null:
		return
	_count("supplies", st.supplies)
	_chips["supplies"][1].text = "+%d / turn" % st.income()
	_count("research", st.rp)
	_chips["research"][1].text = "+%d / turn" % st.rp_income()
	if st.mission.is_empty():
		_subtitle.text = "%s · SCORE %d" % [Defs.DIFFICULTY[st.difficulty]["name"].to_upper(), st.score]
	else:
		_subtitle.text = "MISSION %d · %s" % [int(st.mission.get("num", 0)), String(st.mission.get("title", "")).to_upper()]
	_chips["turn"][0].text = "Turn %d" % st.turn
	_chips["turn"][1].text = "%s · %s" % ["Enemy phase" if _busy else "Your phase", EnvGen.weather_name(st.weather)]
	_chips["turn"][1].add_theme_color_override("font_color", Defs.WARN if st.weather in ["storm", "fog"] else UITheme.TEXT_DIM)
	_chips["turn"][3].tooltip_text = "Turn %d. Weather: %s. %s\n%s" % [st.turn, EnvGen.weather_name(st.weather), EnvGen.weather_fx(st.weather), EnvGen.theater_title(st.env)]
	_chips["wave"][0].text = "Wave %d/%d" % [st.wave, st.waves_total]
	var cd := st.countdown()
	var eta := wave_window()
	if st.wave >= st.waves_total:
		_chips["wave"][1].text = "final wave inbound" if not st.enemies.is_empty() else "all waves launched"
		_chips["wave"][1].add_theme_color_override("font_color", UITheme.TEXT_DIM)
	elif eta[0] != eta[1]:
		_chips["wave"][1].text = "expected turn %d-%d" % eta
		_chips["wave"][1].add_theme_color_override("font_color", Palette.on_dark(Defs.ENEMY_COLOR if eta[0] <= st.turn else Defs.WARN))
	elif cd <= 0:
		_chips["wave"][1].text = "launches end of this turn"
		_chips["wave"][1].add_theme_color_override("font_color", Palette.on_dark(Defs.ENEMY_COLOR))
	else:
		_chips["wave"][1].text = "next: end of turn %d" % st.next_wave_turn
		_chips["wave"][1].add_theme_color_override("font_color", Defs.WARN if cd == 1 else UITheme.TEXT_DIM)
	_chips["stock"][0].text = "%d/%d" % [st.interceptors, Defs.INTERCEPTOR_CAP]
	_chips["stock"][0].add_theme_color_override("font_color", Palette.on_dark(Defs.BAD if st.interceptors < 6 else (Defs.WARN if st.interceptors < 12 else UITheme.TEXT)))
	_chips["stock"][1].text = "+%d / turn" % st.interceptor_regen()
	_chips["stock"][1].add_theme_color_override("font_color", Palette.on_dark(Defs.BAD if st.interceptors < 6 else (Defs.WARN if st.interceptors < 12 else UITheme.TEXT_DIM)))
	var esc := st.escalation()
	var ed: Dictionary = Defs.ESCALATION[esc]
	_chips["alert"][0].text = ed["name"]
	_chips["alert"][0].add_theme_color_override("font_color", Palette.on_dark(ed["color"]))
	_chips["alert"][2].color = ed["color"]
	_chips["alert"][2].queue_redraw()
	_chips["alert"][1].text = "pressure %d%s" % [st.story.pressure, (" → %d" % Defs.ESCALATION_THRESHOLDS[esc]) if esc < 4 else ""]
	var rng: Array = st.mission.get("escalation", [])
	if rng.size() == 2 and int(rng[0]) == int(rng[1]):
		_chips["alert"][1].text = "stage %d of %d" % [esc + 1, Defs.ESCALATION.size()]
	var ladder: Array = []
	for i in Defs.ESCALATION.size():
		ladder.append(("▶ " if i == esc else "   ") + Defs.ESCALATION[i]["name"])
	_chips["alert"][3].tooltip_text = "ESCALATION: %s (pressure %d/100)\n%s\n\n%s\n\nPressure rises with every raid and with provocative choices; restraint, pauses and diplomacy lower it." % [ed["name"], st.story.pressure, ed["desc"], "\n".join(ladder)]
	_count("resolve", st.story.resolve)
	_chips["resolve"][1].text = "%s · x%.2f" % [st.story.resolve_label(), st.story.resolve_mult()]
	_chips["resolve"][1].add_theme_color_override("font_color", Palette.on_dark(Defs.BAD if st.story.resolve < 40 else UITheme.TEXT_DIM))
	_count("ally", st.story.ally)
	var ship := st.story.shipment_size()
	_chips["ally"][1].text = ("+%d / wave" % ship) if ship > 0 else "no shipments"
	for kind in _build_buttons:
		var b: Button = _build_buttons[kind]
		var locked := st.build_locked_reason(kind)
		var cost := st.build_cost(kind)
		var icon: IconRect = b.get_meta("icon")
		var cost_l: Label = b.get_meta("cost")
		b.disabled = locked != "" or _busy or st.result != ""
		# Dimmed when locked or unaffordable, so the cost's red isn't the only sign.
		icon.dimmed = locked != "" or st.supplies < cost
		icon.queue_redraw()
		if locked != "":
			cost_l.text = "locked"
			cost_l.add_theme_color_override("font_color", UITheme.TEXT_DIM)
			cost_l.add_theme_font_size_override("font_size", 11)
		else:
			cost_l.text = str(cost)
			cost_l.add_theme_font_size_override("font_size", 14)
			cost_l.add_theme_color_override("font_color", UITheme.on_key(Defs.GOLD if st.supplies >= cost else Defs.BAD))
		b.set_pressed_no_signal(_active_build == kind)
		_key_down(b, _active_build == kind)
		b.tooltip_text = _structure_tooltip(kind, locked)
	_recon_btn.disabled = _busy or st.result != "" or st.recon_used_turn == st.turn or st.supplies < Defs.RECON_COST
	if not _recon_btn.has_meta("tip"):
		_recon_btn.set_meta("tip", _recon_btn.tooltip_text)
	var why := ""
	if st.recon_used_turn == st.turn:
		why = "Already flown this turn."
	elif st.supplies < Defs.RECON_COST:
		why = "Needs %d supplies." % Defs.RECON_COST
	_recon_btn.tooltip_text = _recon_btn.get_meta("tip") + ("\n" + why if why != "" else "")
	var pc := st.procure_check()
	_procure_btn.disabled = _busy or st.result != "" or pc != ""
	_procure_btn.tooltip_text = "Emergency order from " + Defs.term("factory") + ": +%d interceptors for %d supplies, once per turn. Stockpile %d/%d.%s" % [Defs.PROCURE_AMOUNT, Defs.PROCURE_COST, st.interceptors, Defs.INTERCEPTOR_CAP, ("\n" + pc) if pc != "" else ""]
	_ops_btn.disabled = _busy or st.result != ""
	_research_btn.disabled = _busy or st.result != ""
	var ready_ops := 0
	for op in Lore.OPS:
		if st.story.op_check(st, op) == "":
			ready_ops += 1
	var ops_cost: Label = _ops_btn.get_meta("cost")
	ops_cost.text = "%d ready" % ready_ops if ready_ops > 0 else ""
	ops_cost.add_theme_font_size_override("font_size", 11)
	var intel_cost: Label = _intel_btn.get_meta("cost")
	intel_cost.text = "%d new" % st.story.codex_unseen if st.story.codex_unseen > 0 else ""
	intel_cost.add_theme_font_size_override("font_size", 11)
	intel_cost.add_theme_color_override("font_color", UITheme.on_key(Palette.NEON_PINK))
	_set_ticker(st.story.news)
	_refresh_end_button()
	_refresh_intel()
	if _log_hold == 0:
		_render_log(st.messages.size())


func _structure_tooltip(kind: String, locked: String) -> String:
	var def: Dictionary = Defs.STRUCTURES[kind]
	var key: String = _build_buttons[kind].get_meta("hotkey", "") if _build_buttons.has(kind) else ""
	var lines: Array = ["%s  (%d supplies)%s" % [Defs.structure_name(kind), def["cost"], Wording.of("{  ·  key %s|}" % key) if key != "" else ""], Defs.structure_desc(kind)]
	# Current figures, with research and weather applied (hills add 1 range and vision on site).
	var probe := {"kind": kind, "pos": Hex.INVALID}
	if def.has("weapon"):
		var shots := st.s_shots(probe)
		lines.append("Range %d  |  %d shot%s/phase  |  dmg %d low / %d high  |  %d%% accuracy" % [def["range"], shots, "" if shots == 1 else "s", st.weapon_damage(def, "low"), st.weapon_damage(def, "high"), int(def["acc"] * 100)])
	lines.append("HP %d  |  Vision %d" % [def["hp"], st.s_vision(probe)])
	if locked != "":
		lines.append("LOCKED: " + locked)
	return "\n".join(lines)


func _refresh_end_button() -> void:
	if _busy:
		_end_btn.text = "SKIP  ▸▸"
		_set_end_key(false)
		_end_btn.add_theme_color_override("font_color", UITheme.TEXT)
		_end_sub.text = Wording.of("Enemy phase in progress{  ·  SPACE to skip animations|}")
	elif st.story.pending != "" and st.result == "":
		_end_btn.text = "DIRECTIVE  ▸"
		_set_end_key(false)
		_end_btn.add_theme_color_override("font_color", Defs.GOLD)
		_end_sub.text = "A decision awaits before you can end the turn"
	elif st.result != "":
		if st.mission.is_empty():
			_end_btn.text = "VICTORY  ·  SUMMARY" if st.result == "victory" else "DEFEAT  ·  SUMMARY"
		else:
			_end_btn.text = "COMPLETE  ·  DEBRIEF" if st.result == "victory" else "FAILED  ·  DEBRIEF"
		_set_end_key(true)
		_end_sub.text = Wording.of("The war is over{  ·  SPACE to view the summary|}" if st.mission.is_empty() else "The mission is over{  ·  SPACE to view the debrief|}")
	else:
		_end_btn.text = "END TURN  ▸"
		_set_end_key(true)
		var cd := st.countdown()
		var eta := wave_window()
		if st.wave < st.waves_total and eta[0] != eta[1] and eta[0] <= st.turn:
			_end_sub.text = Wording.of("Wave %d may launch when you end this turn{  ·  SPACE|}") % (st.wave + 1)
		elif st.wave < st.waves_total and cd <= 0:
			_end_sub.text = Wording.of("Wave %d launches when you end this turn{  ·  SPACE|}") % (st.wave + 1)
		else:
			_end_sub.text = Wording.of("Turn %d{  ·  press SPACE to end turn|}") % st.turn


## When intelligence expects the next wave: [first, last] turn. Exact when confidence is high.
func wave_window() -> Array:
	var fc: Dictionary = st.forecast
	if not fc.is_empty() and fc.get("wave", 0) == st.wave + 1:
		return fc["eta"]
	return [st.next_wave_turn, st.next_wave_turn]


func _refresh_intel() -> void:
	var lines: Array = []
	var r: Dictionary = st.last_wave_report
	var spotted := 0
	for e in st.enemies.values():
		if st.enemy_detected(e):
			spotted += 1
	var conf := st.intel_confidence()
	var conf_col: Color = [Palette.SIGNAL_RED, Palette.MEDAL_GOLD, Palette.GOOD][conf]
	lines.append("[b]%s[/b]  %s%s" % [Palette.bb(Palette.SIGNAL_RED, "ENEMY INTEL"), Palette.bb(Palette.TEXT_DIM, "%d airborne, %d spotted · confidence " % [st.enemies.size(), spotted]), Palette.bb(conf_col, GameState.confidence_label(conf))])
	var unseen := st.enemies.size() - spotted
	_threat_count.text = "%s%s" % [Palette.bb(Palette.SIGNAL_RED if spotted > 0 else Palette.TEXT_DIM, "[b]%d[/b] spotted" % spotted), ("  " + Palette.bb(Palette.TEAL, "[b]?%d[/b] unseen" % unseen)) if unseen > 0 else ""]
	_scope.set_contacts(st)
	var fc: Dictionary = st.forecast
	if not fc.is_empty() and st.wave < st.waves_total:
		var eta: Array = fc["eta"]
		var when := ("turn %d" % eta[0]) if eta[0] == eta[1] else ("turns %d-%d" % eta)
		var size := ("%d" % fc["size"][0]) if fc["size"][0] == fc["size"][1] else ("%d-%d" % fc["size"])
		lines.append("%s %s" % [Palette.bb(Palette.AMBER, "[b]Forecast · wave %d[/b]" % fc["wave"]), Palette.bb(Palette.TEXT, "%s · %s aircraft · likely %s" % [when, size, fc["sector"]])])
		if not fc["types"].is_empty():
			lines.append(Palette.bb(Palette.TEXT_DIM, "Expect %s." % ", ".join(fc["types"])))
		elif conf == 0:
			lines.append(Palette.bb(Palette.TEXT_DIM, "Composition unknown. %s would sharpen this." % _intel_sources()))
	elif not r.is_empty():
		var sector: String = r["sector"] if r["sector"] != "" else "unknown vector"
		lines.append(Palette.bb(Palette.TEXT, "Wave %d: %d aircraft, %s." % [r["wave"], r["count"], sector]))
		if not r["composition"].is_empty():
			var parts: Array = []
			for k in r["composition"]:
				parts.append("%d %s" % [r["composition"][k], Defs.enemy_name(k)])
			lines.append(Palette.bb(Palette.TEXT_DIM, ", ".join(parts)))
		lines.append(Palette.bb(Palette.TEAL, "[i]%s[/i]" % r["doctrine"]))
	elif st.wave < st.waves_total:
		lines.append(Palette.bb(Palette.TEXT_DIM, "No raids yet. Expect the first around turn %d." % st.next_wave_turn))
	if not st.mission.is_empty():
		for g in st.mission.get("goals", []):
			var gs := MissionRules.goal_status(st, g)
			var mark: String = {"done": Palette.bb(Palette.GOOD, "✓"), "failed": Palette.bb(Palette.SIGNAL_RED, "✗")}.get(gs, Palette.bb(Palette.MEDAL_GOLD, "•"))
			var prog := MissionRules.goal_progress(st, g)
			lines.append("%s %s%s" % [mark, Palette.bb(Palette.TEXT, g.get("text", "")), (" " + Palette.bb(Palette.TEXT_DIM, "(%s)" % prog)) if prog != "" else ""])
		# Bonus goals (a star each): visible during play, not just in the briefing and debrief. A goal
		# held so far ("lose no installation") shows its count, so a lit star doesn't read as banked.
		for g in st.mission.get("bonus", []):
			var bs := MissionRules.goal_status(st, g)
			var bprog := MissionRules.goal_progress(st, g)
			# A met goal shows ★, a missed one ✗ and an open one ☆, so the state doesn't hang on a grey.
			var mark := Palette.bb(Palette.MEDAL_GOLD, "★") if bs == "done" else (Palette.bb(Palette.SIGNAL_RED, "✗") if bs == "failed" else Palette.bb(Palette.TEXT_DIM, "☆"))
			lines.append("%s %s%s" % [mark, Palette.bb(Palette.TEXT_DIM if bs == "failed" else Palette.TEXT, g.get("text", "")), (" " + Palette.bb(Palette.TEXT_DIM, "(%s)" % bprog)) if bprog != "" else ""])
	for o in st.story.active_objectives(st):
		var left: int = int(o["deadline"]) - st.turn
		var due := ""
		if o["kind"] != "stop_landing":
			due = " · %s" % ("this turn" if left <= 0 else "%d turn%s left" % [left, "" if left == 1 else "s"])
		elif st.landings.has(o["target"]):
			var le := st.landing_eta(st.landings[o["target"]])
			due = " · lands in %d turn%s" % [le, "" if le == 1 else "s"]
		lines.append(Palette.bb(Palette.MEDAL_GOLD, "[b]Objective[/b] %s%s" % [st.story.objective_title(st, o), due]))
	var status: Array = []
	if st.brownout():
		status.append(Palette.bb(Palette.SIGNAL_RED, "rolling blackouts"))
	if st.comms_degraded():
		status.append(Palette.bb(Palette.SIGNAL_RED, "comms degraded"))
	if st.escalation() >= 2:
		status.append(Palette.bb(Palette.SIGNAL_RED if st.energy <= 3 else Palette.MEDAL_GOLD, "LNG %d day%s" % [st.energy, "" if st.energy == 1 else "s"]))
	if not st.landings.is_empty():
		status.append(Palette.bb(Palette.SIGNAL_RED, "%d landing group%s at sea" % [st.landings.size(), "" if st.landings.size() == 1 else "s"]))
	if st.mission.is_empty() or not st.carriers.is_empty():
		status.append("%d carrier%s afloat" % [st.carriers.size(), "" if st.carriers.size() == 1 else "s"])
	if not status.is_empty():
		lines.append(Palette.bb(Palette.TEXT_DIM, " · ".join(status)))
	_intel_label.text = "\n".join(lines)


func set_busy(v: bool) -> void:
	_busy = v
	refresh()


## Dims END TURN while it ignores presses, so a second tap on SKIP cannot end the next turn.
func lock_end_button(sec: float) -> void:
	if _end_lock_tween:
		_end_lock_tween.kill()
	_end_btn.modulate.a = 0.45
	_end_lock_tween = create_tween()
	_end_lock_tween.tween_property(_end_btn, "modulate:a", 1.0, sec).set_ease(Tween.EASE_IN)


func set_active_build(kind: String) -> void:
	_active_build = kind
	for k in _build_buttons:
		_build_buttons[k].set_pressed_no_signal(k == kind)
		_key_down(_build_buttons[k], k == kind)


func set_coverage(on: bool) -> void:
	_cov_btn.set_pressed_no_signal(on)


# --------------------------------------------------------------------------------------------
# Log
# --------------------------------------------------------------------------------------------

func log_hold(pending: int) -> void:
	_log_hold = pending
	_render_log(st.messages.size() - pending)


func log_advance() -> void:
	if _log_hold > 0:
		_log_hold -= 1
	_render_log(st.messages.size() - _log_hold)


func log_release() -> void:
	_log_hold = 0
	_render_log(st.messages.size())


func _render_log(upto: int) -> void:
	var lines: Array = []
	var start := maxi(0, upto - 40)
	for i in range(start, clampi(upto, 0, st.messages.size())):
		var m: Dictionary = st.messages[i]
		lines.append("%s  %s" % [Palette.bb(Palette.TEXT_DIM, "T%d" % m["turn"]), Palette.bb(UITheme.kind_color(m["kind"]), m["text"])])
	_log.text = "\n".join(lines)


# --------------------------------------------------------------------------------------------
# Selection info panel
# --------------------------------------------------------------------------------------------

func _info_clear() -> void:
	for c in _info_box.get_children():
		c.queue_free()


func _info_title(text: String, sub: String = "", icon: Control = null) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	if icon != null:
		hb.add_child(icon)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -2)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := UITheme.label(text, 19, UITheme.TEXT, UITheme.font_bold)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(t)
	if sub != "":
		var sl := UITheme.label(sub, 12, UITheme.TEXT_DIM)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.custom_minimum_size = Vector2(200, 0)
		vb.add_child(sl)
	hb.add_child(vb)
	_info_box.add_child(hb)


## The selected site's counter, lifted in a recessed tray.
func _tray(s: Dictionary) -> Control:
	var tray := PanelContainer.new()
	tray.add_theme_stylebox_override("panel", UITheme.readout_box(Vector4(4, 4, 4, 4)))
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var piece := Control.new()
	piece.custom_minimum_size = Vector2(56, 56)
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kind: String = s["kind"]
	var foundry: bool = s.get("foundry", false)
	var numbers := st.counter_numbers(s)
	piece.draw.connect(func():
		Pieces.counter(piece, piece.size * 0.5 + Vector2(-1, 3), 40.0, Pieces.material_for(kind, foundry), kind, numbers, StructureNode.LIFT, foundry))
	tray.add_child(piece)
	return tray


## A site's photograph as a print: a bone border and a soft shadow.
func _print(t: Texture2D) -> Control:
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.BONE
	sb.set_content_margin_all(4)
	sb.shadow_color = Color(Palette.SHADOW_INK, 0.45)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(2, 3)
	frame.add_theme_stylebox_override("panel", sb)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.texture = t
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = Vector2(0, 150)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(pic)
	return frame


## The inspected token's recognition card, its numbers set by the game.
func _card(mode: String, kind: String, title: String, role: String, rows: Array) -> void:
	var card := RecognitionCard.new()
	card.setup(mode, kind, title, role, rows)
	_info_box.add_child(card)


func _info_hp(hp: int, max_hp: int, col: Color) -> void:
	var bar := ProgressBar.new()
	bar.max_value = max_hp
	bar.value = hp
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 16)
	bar.add_theme_stylebox_override("fill", UITheme.box(col, Color(0, 0, 0, 0), 0, 3))
	var l := UITheme.label("HP %d / %d" % [hp, max_hp], 11, Color.WHITE, UITheme.font_semibold)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(l)
	_info_box.add_child(bar)


func _info_stats(rows: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 1)
	for r in rows:
		grid.add_child(UITheme.label(r[0], 13, UITheme.TEXT_DIM))
		var v := UITheme.label(str(r[1]), 13, UITheme.TEXT, UITheme.font_semibold)
		grid.add_child(v)
	_info_box.add_child(grid)


func _info_text(bb: String, size: int = 13) -> void:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_font_size_override("italics_font_size", size)
	r.text = Wording.of(bb)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_box.add_child(r)


func _info_action(text: String, reason: String, action: String, id: int, tip: String = "") -> void:
	var b := UITheme.button(text, 0, 36)
	b.disabled = reason != "" or _busy or st.result != ""
	b.tooltip_text = reason if reason != "" else tip
	b.pressed.connect(func():
		Audio.play("click")
		action_pressed.emit(action, id))
	_info_box.add_child(b)


func _sep() -> void:
	_info_box.add_child(HSeparator.new())


func show_selection(h: Vector2i) -> void:
	_shown = h
	_info_clear()
	if st == null:
		return
	if h == Hex.INVALID or not st.tiles.has(h):
		_info_title("No selection", Wording.of("{Click|Tap} a hex for details"))
		_info_text(Palette.bb(Palette.TEXT_DIM, "Choose a structure in the [b]CONSTRUCT[/b] panel{ and click a hex to build it|, then tap a hex to see what it would do there, and tap it again to build}. Select your units and facilities to give orders.\n\n{[b]Controls[/b]\nLeft click: select / build / order\nShift+click: keep building\nRight click or Esc: cancel\nWASD / arrows / right-drag: pan\nMouse wheel or Q/E: zoom\n%s\nV: coverage, G: grid, Tab: next unit\n%sH: find %s, F1: %s\nSpace: end turn / skip\nF11: fullscreen|[b]On the map[/b]\nTap: select, or aim an order\nTap again: give the order\nDrag: move the map\nTwo fingers: zoom\nHold: see what is there\n\nHold a finger on a key to see what it does.}" % ["1-0: quick build, R: research" if st.mission.is_empty() else "1-%s: quick build" % ("0" if st.build_list().size() >= 10 else str(st.build_list().size())), "I: Intel Archive, O: Cyber Ops\n" if st.mission.is_empty() else "", st.capital().get("name", "the capital"), "how to play" if st.mission.is_empty() else "briefing"]))
		return
	if not st.explored.has(h) and st.landing_at(h).is_empty():
		_info_title("Uncharted waters", "Unexplored")
		_info_text(Palette.bb(Palette.TEXT_DIM, "Extend your vision with Radar Stations, frigates or a Recon Flight."))
		return
	var u := st.unit_at(h)
	if not u.is_empty():
		_show_unit(u)
		_sep()
	var s := st.structure_at(h)
	if not s.is_empty():
		_show_structure(s)
		_sep()
	var es := st.visible_enemies_at(h)
	for e in es:
		_show_enemy(e)
		_sep()
	var c := st.carrier_at(h)
	if not c.is_empty() and st.carrier_visible(c):
		_show_carrier(c)
		_sep()
	var lg := st.landing_at(h)
	if not lg.is_empty():
		_show_landing(lg)
		_sep()
	var t: String = st.terrain(h)
	var tdef: Dictionary = Defs.TERRAIN[t]
	var o := Hex.axial_to_offset(h)
	var vis := "In sight" if st.visible_hexes.has(h) else "Out of sight"
	if st.radar_cov.has(h):
		vis += " · radar coverage"
	if s.is_empty() and u.is_empty() and es.is_empty():
		_info_title(tdef["name"], "Hex %d,%d · %s" % [o.x, o.y, vis])
	else:
		_info_box.add_child(UITheme.label("%s  ·  %s" % [tdef["name"], vis], 13, Palette.POSTER_WHITE, UITheme.font_semibold))
	_info_text(Palette.bb(Palette.TEXT_DIM, tdef["desc"]))
	if st.ruins.has(h) and s.is_empty():
		var ruin := Art.site_photo("ruin")
		if ruin != null:
			_info_box.add_child(_print(ruin))
		_info_text(Palette.bb(Palette.CRIMSON, "Ruins of a destroyed %s." % Defs.structure_name(st.ruins[h]).to_lower()))
		if Defs.REBUILD.has(st.ruins[h]):
			var rk: String = st.ruins[h]
			_info_action("Rebuild %s  (%d)" % [Defs.structure_name(rk), Defs.REBUILD[rk]], st.rebuild_check(h), "rebuild", -1, "Bring it back at half strength. Strategic infrastructure cannot be built anywhere else.")


func _show_structure(s: Dictionary) -> void:
	var def: Dictionary = Defs.STRUCTURES[s["kind"]]
	var title: String = Defs.structure_name(s["kind"])
	var sub := ""
	if s["kind"] == "capital" or s["kind"] == "city":
		title = s["name"]
		sub = Defs.structure_name(s["kind"])
		if s.get("foundry", false):
			sub = "Science park · chip fabs" if Defs.real else "Foundry City · TLW Fab 18"
	elif s["kind"] == "decoy":
		sub = "Enemy believes this is a Research Lab"
	var known: bool = st.ai.known.has(s["id"])
	sub += ("  ·  " if sub != "" else "") + ("[spotted by enemy]" if known else "[unknown to enemy]")
	_info_title(title, sub, _tray(s))
	var photo := Art.photo_for(s)
	if photo != null:
		_info_box.add_child(_print(photo))
	_info_hp(s["hp"], s["max_hp"], Defs.GOOD)
	var rows: Array = []
	if def.has("weapon"):
		rows.append(["Range", "%d hex%s%s" % [st.s_range(s), "" if st.s_range(s) == 1 else "es", " (hills +1)" if st.terrain(s["pos"]) == "hills" else ""]])
		rows.append(["Shots / enemy phase", st.s_shots(s)])
		rows.append(["Damage (low / high alt)", "%d / %d" % [st.weapon_damage(def, "low"), st.weapon_damage(def, "high")]])
		rows.append(["Accuracy", "%d%%" % int(def["acc"] * 100)])
	rows.append(["Vision", st.s_vision(s)])
	if def.has("income"):
		var extra := st.story.foundry_income(st) if s.get("foundry", false) else 0
		rows.append(["Supplies", "+%d / turn" % (int(def["income"]) + extra)])
	if def.has("rp") or s.get("foundry", false):
		var extra_rp := st.story.foundry_rp(st) if s.get("foundry", false) else 0
		rows.append(["Research", "+%d / turn" % (int(def.get("rp", 0)) + extra_rp)])
	if s.get("foundry", false):
		rows.append(["Glass Shield", "INTACT" if st.story.glass == "intact" else "CRACKED"])
	match s["kind"]:
		"sam":
			rows.append(["Interceptor stock", "%d / %d" % [st.interceptors, Defs.INTERCEPTOR_CAP]])
			if st.has_tech("hit_to_kill"):
				rows.append(["Ballistic defense", "%d interceptors / try" % Defs.BMD_COST])
		"power":
			rows.append(["Grid", "ROLLING BLACKOUTS" if st.brownout() else "Normal"])
			rows.append(["LNG reserve", "%d days%s" % [st.energy, " (draining)" if st.escalation() >= 2 else ""]])
		"cable":
			rows.append(["Communications", "DEGRADED" if st.comms_degraded() else "Normal"])
			rows.append(["Intel confidence", GameState.confidence_label(st.intel_confidence())])
		"ewar":
			rows.append(["Jamming radius", "%d hexes" % int(def["aura"])])
		"laser":
			if st.weather_laser_penalty() > 0.0:
				rows.append(["Weather", "-%d%% accuracy" % int(st.weather_laser_penalty() * 100)])
			if st.brownout():
				rows.append(["Power", "NO POWER: cannot fire"])
	if s["kills"] > 0:
		rows.append(["Aircraft downed", s["kills"]])
	_info_stats(rows)
	_info_text(Palette.bb(Palette.TEXT_DIM, Defs.structure_desc(s["kind"])), 12)
	if s.get("foundry", false) and not Defs.real:
		if st.story.glass == "intact":
			_info_text(Palette.bb(Palette.MEDAL_GOLD, "The Glass Shield holds: Commonwealth planners keep Silica Point off their target lists, because they need Fab 18 too."), 12)
		else:
			_info_text(Palette.bb(Palette.SIGNAL_RED, "The Glass Shield has cracked. Silica Point is now a prime target. Defend it."), 12)
	var targeted_by: Array = []
	for e in st.enemies.values():
		if st.enemy_detected(e) and e["target"].get("type", "") == "structure" and e["target"].get("id", -1) == s["id"]:
			targeted_by.append(Defs.enemy_name(e["kind"]))
	if not targeted_by.is_empty():
		_info_text(Palette.bb(Palette.SIGNAL_RED, "[b]Targeted by:[/b] %s" % ", ".join(targeted_by)))
	if s.get("redeploying", false):
		_info_text(Palette.bb(Palette.MEDAL_GOLD, "Setting up after relocating: it holds fire during the next raid."), 12)
	if s["kind"] == "sam" and st.interceptors <= 0:
		_info_text(Palette.bb(Palette.SIGNAL_RED, "Out of interceptors: this battery cannot fire. Order more from OPERATIONS."), 12)
	if s["hp"] < s["max_hp"]:
		_info_action("Repair  (+%d HP for %d)" % [st.repair_amount(s), st.repair_cost(s)], st.repair_check(s["id"]), "repair", s["id"])
	match s["kind"]:
		"airbase":
			var n := st.units_from(s["id"])
			if st.produce_check(s["id"], "interceptor") != "Not available in this mission":
				_info_action("Train %s  (%d)  [%d/2]" % ["F-16V" if Defs.real else "Interceptor", Defs.UNITS["interceptor"]["cost"], n], st.produce_check(s["id"], "interceptor"), "train", s["id"], Defs.unit_desc("interceptor"))
			_info_action("Air Strike  (%d)" % Defs.AIR_STRIKE_COST, st.strike_check(s["id"]), "strike", s["id"], "Launch a strike package at a spotted carrier or landing group within %d hexes." % Defs.AIR_STRIKE_RANGE)
		"harbor":
			var n2 := st.units_from(s["id"], "frigate")
			if st.produce_check(s["id"], "frigate") != "Not available in this mission":
				_info_action("Commission Corvette  (%d)  [%d/2]" % [Defs.UNITS["frigate"]["cost"], n2], st.produce_check(s["id"], "frigate"), "frigate", s["id"], Defs.unit_desc("frigate"))
			var nb := st.units_from(s["id"], "droneboat")
			if st.produce_check(s["id"], "droneboat") != "Not available in this mission":
				_info_action("Launch %s  (%d)  [%d/%d]" % ["Strike Boats" if Defs.real else "Drone Boats", Defs.UNITS["droneboat"]["cost"], nb, Defs.UNITS["droneboat"]["max_per"]], st.produce_check(s["id"], "droneboat"), "boats", s["id"], Defs.unit_desc("droneboat"))
		"missile":
			_info_action("%s  (%d)" % ["Fire Harpoons" if Defs.real else "Launch Cruise Missile", Defs.MISSILE_COST], st.strike_check(s["id"]), "strike", s["id"], "Fire at a spotted carrier or landing group within %d hexes." % Defs.MISSILE_RANGE)
	if Defs.MOBILE.has(s["kind"]):
		_info_action("Relocate  (%d)" % Defs.RELOCATE_COST, st.relocate_check(s["id"]), "relocate", s["id"], "Shoot and scoot: move up to %d hexes. Enemy planners lose track of it, but it holds fire during the next raid while it sets up." % Defs.RELOCATE_RANGE)
	if def.get("build", false):
		_info_demolish(s)


## Demolish takes two clicks: the first arms the button for a few seconds, the second confirms.
func _info_demolish(s: Dictionary) -> void:
	var label := "Demolish  (+%d)" % st.demolish_refund(s)
	var warn := st.demolish_warning(s["id"])
	var b := UITheme.button(label, 0, 36)
	b.disabled = _busy or st.result != ""
	b.tooltip_text = "Remove this structure and recover part of its cost." + ("\n" + warn if warn != "" else "")
	var sid: int = s["id"]
	b.pressed.connect(func():
		if b.get_meta("armed", false):
			# A double-click arms and confirms in one go: ignore a confirm that comes too soon.
			if Time.get_ticks_msec() - int(b.get_meta("armed_at", 0)) < 400:
				return
			Audio.play("click")
			action_pressed.emit("demolish", sid)
			return
		Audio.play("click")
		b.set_meta("armed", true)
		b.set_meta("armed_at", Time.get_ticks_msec())
		b.text = Wording.of("{Click|Tap} again to demolish")
		b.add_theme_color_override("font_color", UITheme.on_key(Defs.BAD))
		b.add_theme_color_override("font_hover_color", UITheme.on_key(Defs.BAD))
		if warn != "":
			toast(warn)
		get_tree().create_timer(3.0).timeout.connect(func():
			if is_instance_valid(b):
				b.set_meta("armed", false)
				b.text = label
				b.remove_theme_color_override("font_color")
				b.remove_theme_color_override("font_hover_color")))
	_info_box.add_child(b)


func _show_unit(u: Dictionary) -> void:
	var def: Dictionary = Defs.UNITS[u["kind"]]
	var status := "Ready"
	var grounded := st.unit_grounded(u)
	if grounded != "":
		status = grounded
	elif u["kind"] == "interceptor":
		if u["attacked"]:
			status = "Engaged this turn"
		elif u.get("new", false):
			status = "Just deployed · on patrol"
		elif u["moved"]:
			status = "Moved · on patrol"
		else:
			status = "Ready · on patrol"
	elif u.get("new", false):
		status = "Just deployed · moves next turn"
	elif u["moved"]:
		status = "Moved"
	var rows: Array = [["Move", "%d hexes" % st.u_move(u)], ["Vision", st.u_vision(u)]]
	if u["kind"] == "interceptor":
		rows.append(["Cannon damage", st.u_dmg(u)])
		rows.append(["Patrol radius", "2 hexes"])
	elif u["kind"] == "droneboat":
		rows.append(["Strike damage", int(Defs.UNITS["droneboat"]["strike_dmg"] * (1.5 if st.has_tech("precision_strikes") else 1.0))])
		rows.append(["Attack reach", "%d hex" % Defs.BOAT_RANGE])
	else:
		rows.append(["AA range", st.u_range(u)])
		rows.append(["Shots / enemy phase", st.u_shots(u)])
	_card("unit", u["kind"], Defs.unit_name(u["kind"]), status, rows)
	_info_hp(u["hp"], u["max_hp"], Defs.PLAYER_COLOR)
	if u["kind"] == "droneboat":
		_info_text(Palette.bb(Palette.TEXT_DIM, "{Click|Tap} a %s to sail, or a %s next to you to attack. The flotilla is spent in the attack; escorts stop about one in five." % [Palette.bb(Palette.COBALT, "highlighted hex"), Palette.bb(Palette.SIGNAL_RED, "ringed carrier or landing group")]), 12)
	elif u["kind"] == "interceptor":
		_info_text(Palette.bb(Palette.TEXT_DIM, "{Click|Tap} a %s to move, or a %s to attack. Squadrons that hold fire engage the first enemy within 2 hexes during the enemy phase. Heals at an Airbase." % [Palette.bb(Palette.COBALT, "highlighted hex"), Palette.bb(Palette.SIGNAL_RED, "ringed enemy")]), 12)
	else:
		_info_text(Palette.bb(Palette.TEXT_DIM, "{Click|Tap} a %s to sail. Fires automatically during the enemy phase. Repairs next to a Harbor." % Palette.bb(Palette.COBALT, "highlighted hex")), 12)


func _show_enemy(e: Dictionary) -> void:
	var def: Dictionary = Defs.ENEMIES[e["kind"]]
	var sub := "%s altitude" % ("High" if def["alt"] == "high" else "Low")
	if e["state"] == "rtb":
		sub += " · returning to base"
	var tgt := "—"
	var t: Dictionary = e["target"]
	match t.get("type", ""):
		"structure":
			var s: Dictionary = st.structures.get(t["id"], {})
			if not s.is_empty():
				tgt = s["name"] if s["name"] != "" else Defs.structure_name(s["kind"])
		"unit":
			tgt = "your %s" % Defs.unit_name(st.units[t["id"]]["kind"]).to_lower() if st.units.has(t["id"]) else "your units"
		"escort":
			tgt = "escorting bombers"
		"scout":
			tgt = "scouting your islands"
		"exit":
			tgt = "leaving the area"
	_card("enemy", e["kind"], Defs.enemy_name(e["kind"]), sub, [["Speed", "%d hexes / turn" % def["speed"]], ["Payload", def["dmg"] if def["dmg"] > 0 else "none"], ["Intent", tgt]])
	_info_hp(e["hp"], e["max_hp"], Defs.ENEMY_COLOR)
	_info_text(Palette.bb(Palette.TEXT_DIM, Defs.enemy_desc(e["kind"])), 12)


func _show_landing(lg: Dictionary) -> void:
	var eta := st.landing_eta(lg)
	_card("ship", "landing", lg["name"], "Amphibious group (Type 075 / 071)" if Defs.real else "Amphibious landing group",
		[["Heading for", lg["target_name"]], ["Arrives", "in %d turn%s" % [eta, "" if eta == 1 else "s"]], ["Speed", "%d hex%s / turn" % [st.landing_speed(), "" if st.landing_speed() == 1 else "es"]]])
	_info_hp(lg["hp"], lg["max_hp"], Defs.ENEMY_COLOR)
	_info_text(Palette.bb(Palette.TEXT_DIM, ("An assault ship, landing docks, escorts and requisitioned ferries." if Defs.real else "An assault ship, two tank landing ships and an escort.") + " If it reaches the beach, %s falls. Hit it with air strikes, cruise missiles and drone boats; its escorts launch attack helicopters as it closes." % lg["target_name"]), 12)


func _show_carrier(c: Dictionary) -> void:
	_card("ship", "carrier", c.get("name", Defs.CARRIER["name"]), Defs.CARRIER["name"], [["Repairs", "3 HP / turn"]])
	_info_hp(c["hp"], c["max_hp"], Defs.ENEMY_COLOR)
	_info_text(Palette.bb(Palette.TEXT_DIM, "%s Repairs 3 HP per turn." % Defs.CARRIER["desc"]), 12)


# --------------------------------------------------------------------------------------------
# Transient UI
# --------------------------------------------------------------------------------------------

func banner(text: String, col: Color = Palette.POSTER_WHITE, hold: float = 1.1, sub: String = "") -> void:
	_banner_label.text = text
	_banner_label.add_theme_color_override("font_color", Palette.on_dark(col))
	_banner_sub.text = sub
	_banner_sub.visible = sub != ""
	_banner.reset_size()
	_banner.offset_left = -_banner.size.x * 0.5
	_banner.offset_right = _banner.size.x * 0.5
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.18)
	_banner_tween.tween_interval(hold)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.4)


## The player has gone on to an order: the turn's banner stands where the order bar does.
func _clear_banner() -> void:
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.1)


func toast(text: String) -> void:
	_toast_label.text = text
	_toast.reset_size()
	_toast.offset_left = -_toast.size.x * 0.5
	_toast.offset_right = _toast.size.x * 0.5
	# Above everything, and above the field-training coach when it sits at the bottom.
	var top := _foot()
	for c in get_children():
		if c.has_method("top_edge") and c.visible:
			top = maxf(top, size.y - c.top_edge() + 12.0 + _toast.size.y)
	_toast.offset_top = -top
	_toast.offset_bottom = -top + _toast.size.y
	move_child(_toast, -1)
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast.modulate.a = 1.0
	# Long enough to read: about 20 characters a second, never under 2 s or over 5 s.
	_toast_tween.tween_interval(clampf(1.0 + text.length() * 0.05, 2.0, 5.0))
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _in_mission() -> bool:
	return st != null and st.story != null and st.story.mission_mode


## What would sharpen the intel picture, naming only tools this game offers: the campaign has no
## research, and recon flights only in the missions that hand them out.
func _intel_sources() -> String:
	if not _in_mission():
		return "Radar, recon, the satellite uplink or allied intel"
	return "Radar coverage and recon flights" if st.mission.get("ops", []).has("recon") else "Wider radar coverage"


func wave_alert(r: Dictionary, auto_hide: float = 4.0) -> void:
	for c in _wave_box.get_children():
		c.queue_free()
	# Reports from older saves have only the act.
	var kicker := String(r.get("kicker", Lore.ACTS[int(r["act"])]["title"] if r.has("act") else ""))
	if kicker != "":
		var at := UITheme.label(kicker, 12, Defs.GOLD, UITheme.font_semibold)
		at.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_wave_box.add_child(at)
	var lamp := PanelContainer.new()
	lamp.add_theme_stylebox_override("panel", UITheme.lamp_box())
	lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := UITheme.label("WAVE %d / %d INBOUND" % [r["wave"], r["total"]], 28, Palette.POSTER_WHITE, UITheme.font_bold)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lamp.add_child(t)
	_wave_box.add_child(lamp)
	var sector: String = ("Approach vector: %s" % r["sector"]) if r["sector"] != "" else ("Approach vector unknown. Extend radar coverage." if _in_mission() else "Approach vector unknown. Extend radar coverage or research Coastwatchers.")
	var s := UITheme.label("%d aircraft  ·  %s" % [r["count"], sector], 15, UITheme.TEXT, UITheme.font_semibold)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wave_box.add_child(s)
	if not r["composition"].is_empty():
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 14)
		for k in r["composition"]:
			var item := HBoxContainer.new()
			item.add_child(IconRect.new(k, "aircraft", 30, 0.9))
			item.add_child(UITheme.label("x%d" % r["composition"][k], 15, UITheme.TEXT, UITheme.font_bold))
			item.tooltip_text = Defs.enemy_name(k)
			hb.add_child(item)
		_wave_box.add_child(hb)
	var d := RichTextLabel.new()
	d.bbcode_enabled = true
	d.fit_content = true
	d.add_theme_font_size_override("normal_font_size", 14)
	d.add_theme_font_size_override("italics_font_size", 14)
	var brief: String = (Palette.bb(Palette.TEXT, "%s: “%s”" % [r.get("speaker", "Capt. Ardent"), r["briefing"]]) + "\n") if r.has("briefing") else ""
	d.text = "[center]%s%s[/center]" % [brief, Palette.bb(Palette.TEAL, "[i]HQ Intelligence: %s[/i]" % r["doctrine"])]
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_box.add_child(d)
	var hint := UITheme.label(Wording.of("{click or Space|tap} to dismiss"), 12, UITheme.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_box.add_child(hint)
	_wave_panel.visible = true
	_wave_panel.modulate.a = 0.0
	_wave_panel.scale = Vector2(0.9, 0.9)
	_wave_panel.pivot_offset = Vector2(280, 80)
	if _wave_tween:
		_wave_tween.kill()
	_wave_tween = create_tween()
	_wave_tween.set_parallel(true)
	_wave_tween.tween_property(_wave_panel, "modulate:a", 1.0, 0.2)
	_wave_tween.tween_property(_wave_panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_wave_tween.chain().tween_interval(auto_hide)
	_wave_tween.chain().tween_property(_wave_panel, "modulate:a", 0.0, 0.5)
	_wave_tween.chain().tween_callback(func(): _wave_panel.visible = false)


func wave_alert_visible() -> bool:
	return _wave_panel.visible


func hide_wave_alert() -> void:
	if _wave_tween:
		_wave_tween.kill()
	_wave_panel.visible = false


func show_hint(bb: String) -> void:
	_hint_label.text = Wording.of(bb)
	_hint.visible = true
	_hint.modulate.a = 0.0
	create_tween().tween_property(_hint, "modulate:a", 1.0, 0.3)


func hide_hint() -> void:
	_hint.visible = false


func hint_visible() -> bool:
	return _hint.visible


## What the hint's "Got it" does, also from the keyboard: close it and let queued story continue.
func dismiss_hint() -> void:
	hide_hint()
	hint_closed.emit()


## The tooltip follows the mouse, or stands above a finger at `at`.
func set_tooltip(bb: String, at := Vector2.INF) -> void:
	_tip_at = at
	if bb == "":
		_tooltip.visible = false
		return
	_tooltip_label.text = bb
	_tooltip.visible = true
	_tooltip.reset_size()
	_place_tooltip()


func _place_tooltip() -> void:
	if _tip_at.is_finite():
		_tooltip.position = Touch.above_finger(_tip_at, _tooltip.size, size)
		return
	var m := get_local_mouse_position()
	var p := m + Vector2(18, 18)
	var sz := _tooltip.size
	if p.x + sz.x > size.x - 8:
		p.x = m.x - sz.x - 12
	if p.y + sz.y > size.y - 8:
		p.y = m.y - sz.y - 12
	_tooltip.position = p


func _process(delta: float) -> void:
	if _tooltip.visible:
		_place_tooltip()
	if _ticker_label != null and _ticker_text != "":
		_ticker_label.position.x -= 70.0 * delta
		if _ticker_label.position.x < -_ticker_label.size.x:
			_ticker_label.position.x = _ticker_clip.size.x


## True if the mouse is over an interactive HUD element.
func mouse_over_ui() -> bool:
	var hovered := get_viewport().gui_get_hovered_control()
	return hovered != null and hovered != self


# --------------------------------------------------------------------------------------------
# Story widgets
# --------------------------------------------------------------------------------------------

func _set_ticker(items: Array) -> void:
	var text := "     ◆     ".join(items)
	if text == _ticker_text:
		return
	_ticker_text = text
	_ticker_label.text = text
	_ticker_label.reset_size()
	_ticker_label.position.x = _ticker_clip.size.x if _ticker_clip.size.x > 0 else 1400.0


func show_comms(beat: Dictionary) -> void:
	var p: Dictionary = Lore.person(beat["speaker"])
	var f: Dictionary = Lore.faction(p["faction"])
	for c in _comms_icon_slot.get_children():
		c.queue_free()
	_comms_icon_slot.add_child(UITheme.person_emblem(beat["speaker"], 40))
	_comms_name.text = beat.get("title", p["name"]) if beat.get("act", false) else p["name"]
	_comms_name.add_theme_color_override("font_color", Defs.GOLD if beat.get("act", false) else UITheme.TEXT)
	_comms_title.text = ("%s · %s" % [p["name"], p["title"]]) if beat.get("act", false) else p["title"]
	_comms_text.text = beat["text"]
	_comms.add_theme_stylebox_override("panel", UITheme.module_box(false, Vector4(16, 12, 16, 14 + ConsoleStyle.THICK)))
	_comms.visible = true
	_comms.modulate.a = 0.0
	create_tween().tween_property(_comms, "modulate:a", 1.0, 0.25)
	hide_hint()


func comms_visible() -> bool:
	return _comms.visible


## Closes the comms card (its Continue button, or SPACE) and lets the next story beat through.
func dismiss_comms() -> void:
	if not _comms.visible:
		return
	Audio.play("click")
	_comms.visible = false
	comms_dismissed.emit()


## Intercepted transmissions queue up, so a second one never replaces the first unread.
func show_intercept(speaker: String, text: String, hold: float = 3.2) -> void:
	_intercept_queue.append([speaker, text, hold])
	if _intercept_queue.size() == 1:
		_next_intercept()


func _next_intercept() -> void:
	if _intercept_queue.is_empty():
		return
	var it: Array = _intercept_queue[0]
	_intercept_label.text = "%s\n%s" % [Palette.bb(Palette.NEON_PINK, "[b]INTERCEPT · %s[/b]" % it[0]), Palette.bb(Palette.TEXT, "“%s”" % it[1])]
	if _intercept_tween:
		_intercept_tween.kill()
	_intercept_tween = create_tween()
	_intercept_tween.tween_property(_intercept, "modulate:a", 1.0, 0.2)
	_intercept_tween.tween_interval(it[2])
	_intercept_tween.tween_property(_intercept, "modulate:a", 0.0, 0.5)
	_intercept_tween.tween_callback(func():
		_intercept_queue.pop_front()
		_next_intercept())
