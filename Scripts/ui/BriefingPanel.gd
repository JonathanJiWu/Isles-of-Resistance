class_name BriefingPanel
extends Modal
## Mission briefing: the situation, what is new this mission, and the objectives.

signal begin


## `reopened`: shown again mid-mission (F1 or the pause menu) as a reference.
func _init(st: GameState, reopened := false) -> void:
	super(Vector2(900, 0))
	dismiss_on_backdrop = reopened
	var m: Dictionary = st.mission
	var p: Dictionary = Lore.person(m.get("speaker", "duty"))
	var f: Dictionary = Lore.faction(p["faction"])
	panel.add_theme_stylebox_override("panel", UITheme.module_box(true, Vector4(26, 18, 26, 18 + ConsoleStyle.THICK)))
	var art := Art.tex("missions/" + String(m.get("id", "")))
	if art != null:
		content.add_child(UITheme.picture(art, Vector2(848, 150)))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	content.add_child(UITheme.letterhead(f))
	head.add_child(UITheme.person_emblem(m.get("speaker", "duty"), 56))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", -2)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_child(UITheme.label("MISSION %d · %s · %s" % [int(m.get("num", 0)), String(m.get("date", "")).to_upper(), String(m.get("place", "")).to_upper()], 12, Defs.GOLD, UITheme.font_semibold))
	hv.add_child(UITheme.label(m.get("title", ""), 28, UITheme.TEXT, UITheme.font_bold))
	hv.add_child(UITheme.label("%s · %s" % [p["name"], p["title"]], 13, UITheme.speaker_color(f["color"])))
	head.add_child(hv)
	content.add_child(head)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.custom_minimum_size = Vector2(840, 0)
	body.add_theme_font_size_override("normal_font_size", 15)
	body.text = m.get("briefing", "")
	content.add_child(body)
	content.add_child(HSeparator.new())
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 24)
	content.add_child(cols)
	# New this mission.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(UITheme.heading("New this mission", 13))
	for n in m.get("new", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var ic := IconRect.new(n["icon"], n["mode"], 34, 1.0 if n["mode"] != "glyph" else 1.2)
		ic.color = UITheme.ACCENT
		row.add_child(ic)
		var tv := VBoxContainer.new()
		tv.add_theme_constant_override("separation", -2)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(UITheme.label(CampaignPanel._tool_name(n), 14, UITheme.TEXT, UITheme.font_semibold))
		var d := UITheme.label(n["text"], 12, UITheme.TEXT_DIM)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(440, 0)
		tv.add_child(d)
		row.add_child(tv)
		left.add_child(row)
	cols.add_child(left)
	# Objectives.
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.custom_minimum_size = Vector2(320, 0)
	right.add_child(UITheme.heading("Objectives", 13))
	for g in m.get("goals", []):
		var l := UITheme.label("•  " + String(g.get("text", "")), 14, UITheme.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		right.add_child(l)
	var lose := UITheme.label("•  Keep %s standing" % st.capital().get("name", "the capital"), 14, UITheme.TEXT)
	right.add_child(lose)
	right.add_child(UITheme.label("BONUS STARS", 13, Defs.GOLD, UITheme.font_bold))
	for g in m.get("bonus", []):
		var l2 := UITheme.label("☆  " + String(g.get("text", "")), 13, UITheme.TEXT_DIM)
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		right.add_child(l2)
	cols.add_child(right)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 10)
	var tip := UITheme.label(Wording.of("Hints appear during the mission. {Hover|Hold a finger on} anything for details."), 12, UITheme.TEXT_DIM)
	tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(tip)
	var go := UITheme.button("Back to the map" if reopened else "Begin  ▸", 170 if reopened else 150, 42)
	go.pressed.connect(func():
		Audio.play("click" if reopened else "research")
		if not reopened:
			begin.emit()
		close())
	foot.add_child(go)
	default_focus = go
	content.add_child(foot)

