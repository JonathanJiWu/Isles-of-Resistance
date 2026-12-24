class_name DebriefPanel
extends Modal
## End of a campaign mission: what happened, the objectives, stars, and what the real world
## looks like (labeled, sourced notes).

signal next_mission
signal retry
signal to_campaign
signal keep_viewing


func _init(st: GameState) -> void:
	super(Vector2(900, 0))
	dismiss_on_backdrop = false
	var m: Dictionary = st.mission
	var win := st.result == "victory"
	panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.04, 0.08, 0.12, 0.98), UITheme.ACCENT if win else Defs.ENEMY_COLOR, 2, 8, Vector4(28, 18, 28, 20)))
	var t := UITheme.label("MISSION COMPLETE" if win else "MISSION FAILED", 34, Defs.GOLD if win else Defs.ENEMY_COLOR, UITheme.font_bold)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(t)
	var sub := UITheme.label("Mission %d · %s · %s" % [int(m.get("num", 0)), m.get("title", ""), m.get("date", "")], 15, UITheme.TEXT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(sub)
	if win:
		var n := MissionRules.stars(st)
		var stars := UITheme.label("★".repeat(n) + "☆".repeat(3 - n), 26, Defs.GOLD)
		stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(stars)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(840, 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("normal_font_size", 14)
	body.add_theme_font_size_override("bold_font_size", 14)
	body.add_theme_font_size_override("italics_font_size", 14)
	# Only web links open, and they come from the game's own mission data (GameState.mission_from_save).
	body.meta_clicked.connect(func(meta):
		var url := str(meta)
		if url.begins_with("https://"):
			OS.shell_open(url))
	var parts: Array = []
	parts.append("[font_size=15]%s[/font_size]" % m.get("debrief_win" if win else "debrief_loss", ""))
	if not win:
		parts.append(Palette.bb(Palette.SIGNAL_RED, st.result_reason))
	var home := MissionRules.home_note(st)
	if String(home.get("text", "")) != "":
		var who: Dictionary = Lore.person(home["speaker"])
		parts.append("[b]%s[/b]  %s\n[font_size=15]%s[/font_size]" % [Palette.bb(Palette.MEDAL_GOLD, "ON THE ISLAND"), Palette.bb(Palette.TEXT_DIM, "%s · %s" % [who["name"], who["title"]]), home["text"]])
	var goals: Array = []
	for g in m.get("goals", []):
		goals.append(_line(st, g, false))
	for g in m.get("bonus", []):
		goals.append(_line(st, g, true))
	parts.append("[b]%s[/b]\n" % Palette.bb(Palette.COBALT, "OBJECTIVES") + "\n".join(goals))
	var notes: Array = []
	for r in m.get("reality", []):
		var col: Color = Missions.REALITY_COLORS.get(r["label"], Palette.TEXT_DIM)
		var src: String = r["source"]
		if String(r.get("url", "")) != "":
			src = "[url=%s]%s[/url]" % [r["url"], src]
		notes.append("%s %s\n%s" % [Palette.bb(col, "[b][%s][/b]" % r["label"]), r["text"], Palette.bb(Palette.TEXT_DIM, "[i]%s[/i]" % src)])
	parts.append("[b]%s[/b]  %s\n" % [Palette.bb(Palette.COBALT, "IN THE REAL WORLD"), Palette.bb(Palette.TEXT_DIM, "(open sources, labeled as fact, assessment or contested; the game is fiction)")] + "\n\n".join(notes))
	body.text = "\n\n".join(parts)
	scroll.add_child(body)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 12)
	var view := UITheme.button("View Map", 130, 40)
	view.pressed.connect(func(): Audio.play("click"); keep_viewing.emit(); close())
	foot.add_child(view)
	var camp := UITheme.button("Campaign", 140, 40)
	camp.pressed.connect(func(): Audio.play("click"); to_campaign.emit())
	foot.add_child(camp)
	var again := UITheme.button("Retry", 120, 40)
	again.pressed.connect(func(): Audio.play("click"); retry.emit())
	foot.add_child(again)
	default_focus = again if not win else camp
	var nxt := Missions.next_after(String(m.get("id", "")))
	if win and nxt != "":
		var go := UITheme.button("Next: %s  ▸" % Missions.MISSIONS[nxt]["title"], 230, 40)
		go.pressed.connect(func(): Audio.play("click"); next_mission.emit())
		foot.add_child(go)
		default_focus = go
	elif win:
		var ep := UITheme.button("Epilogue  ▸", 170, 40)
		ep.tooltip_text = "%s: the people from the prologue, forty days on." % Missions.EPILOGUE["title"]
		ep.pressed.connect(func(): Audio.play("click"); open_epilogue())
		foot.add_child(ep)
		default_focus = ep
	content.add_child(foot)


## Forty Days, after the last mission is won. It opens on top of the debrief.
func open_epilogue() -> void:
	var sp := StoryPanel.new(Missions.EPILOGUE, "Close")
	sp.closed.connect(func(): Session.mark_story_seen("epilogue"))
	add_child(sp)
	sp.open_anim()


static func _line(st: GameState, g: Dictionary, bonus: bool) -> String:
	var s := MissionRules.goal_status(st, g)
	if st.result == "victory" and s == "" and not bonus:
		s = "done"
	var mark: String = {"done": Palette.bb(Palette.GOOD, "✓"), "failed": Palette.bb(Palette.SIGNAL_RED, "✗")}.get(s, Palette.bb(Palette.TEXT_DIM, "–"))
	if bonus:
		mark = Palette.bb(Palette.MEDAL_GOLD, "★") if s == "done" else Palette.bb(Palette.TEXT_DIM, "☆")
	return "%s %s" % [mark, g.get("text", "")]
