class_name CampaignPanel
extends Modal
## Mission select for the story campaign: six missions in order, each unlocked by the one before.

var _scroll: ScrollContainer
var _cards: VBoxContainer
var _next: Control = null     # the first mission still to win


func _init() -> void:
	super(Vector2(900, 0))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(UITheme.person_emblem("duty", 54))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", -2)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_child(UITheme.heading("Campaign · Defend Taiwan", 28))
	hv.add_child(UITheme.label("The first two weeks of a war that starts tomorrow. Six short missions, each adding a few new tools.", 14, UITheme.TEXT))
	head.add_child(hv)
	content.add_child(head)
	var note := UITheme.label("Fiction grounded in open-source analysis, not a forecast: real countries, cities and weapon types; every character is invented. Sources are in each mission's debrief.", 12, UITheme.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(840, 0)
	content.add_child(note)
	content.add_child(HSeparator.new())
	var progress := Session.campaign_progress()
	# A won mission's card is taller, so near the end the list is taller than the screen: it scrolls.
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(_scroll)
	_cards = VBoxContainer.new()
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards.add_theme_constant_override("separation", 10)
	_scroll.add_child(_cards)
	for id in Missions.ORDER:
		var card := _card(id, progress)
		_cards.add_child(card)
		if _next == null and not progress.get(id, {}).get("done", false):
			_next = card
	_cards.minimum_size_changed.connect(_size_list)
	resized.connect(_size_list)   # a tablet was turned
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	var total := 0
	for id in progress:
		total += int(progress[id].get("stars", 0))
	var stars := UITheme.label("%d / %d stars" % [total, Missions.ORDER.size() * 3], 13, Defs.GOLD, UITheme.font_semibold)
	stars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(stars)
	foot.add_theme_constant_override("separation", 10)
	var pro := UITheme.button("Prologue", 120, 38)
	pro.tooltip_text = "%s: the war's first hour, at home." % Missions.PROLOGUE["title"]
	pro.pressed.connect(func(): Audio.play("click"); read(Missions.PROLOGUE, "prologue"))
	foot.add_child(pro)
	var epi := UITheme.button("Epilogue", 120, 38)
	epi.disabled = not Session.campaign_complete()
	epi.tooltip_text = "Win the last mission to read it." if epi.disabled else "%s: the same people, forty days on." % Missions.EPILOGUE["title"]
	epi.pressed.connect(func(): Audio.play("click"); read(Missions.EPILOGUE, "epilogue"))
	foot.add_child(epi)
	var back := UITheme.button("Back", 120, 38)
	back.pressed.connect(func(): Audio.play("click"); close())
	foot.add_child(back)
	content.add_child(foot)


func fit() -> void:
	super()
	_size_list.call_deferred()


## As tall as its cards, or as the screen has room for, and showing the next mission to play.
func _size_list() -> void:
	if not is_inside_tree():
		return
	var rest := panel.get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	_scroll.custom_minimum_size.y = minf(_cards.get_combined_minimum_size().y, get_viewport_rect().size.y - rest - 16.0)
	if _next != null:
		_scroll.ensure_control_visible.call_deferred(_next)


func _card(id: String, progress: Dictionary) -> Control:
	var m: Dictionary = Missions.MISSIONS[id]
	var unlocked := Session.mission_unlocked(id)
	var rec: Dictionary = progress.get(id, {})
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.module_box(false, Vector4(14, 9, 12, 9 + ConsoleStyle.THICK)) if unlocked else UITheme.readout_box(Vector4(14, 9, 12, 9)))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	card.add_child(hb)
	var num := UITheme.label(str(int(m["num"])), 30, Palette.POSTER_WHITE if unlocked else UITheme.TEXT_DIM, UITheme.font_bold)
	num.custom_minimum_size = Vector2(28, 0)
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(num)
	var art := Art.tex("missions/" + id)
	if art != null:
		var pic := UITheme.picture(art, Vector2(112, 63))
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pic.modulate = Color(1, 1, 1, 1.0 if unlocked else 0.35)
		hb.add_child(pic)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 10)
	title.add_child(UITheme.label(m["title"], 18, UITheme.TEXT if unlocked else UITheme.TEXT_DIM, UITheme.font_bold))
	title.add_child(UITheme.label("%s · %s" % [m["date"], m["place"]], 12, Defs.GOLD if unlocked else UITheme.TEXT_DIM))
	vb.add_child(title)
	var sum := UITheme.label(m["summary"] if unlocked else "Complete the mission before this one to unlock it.", 12, UITheme.TEXT_DIM)
	sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum.custom_minimum_size = Vector2(520, 0)
	vb.add_child(sum)
	var icons := HBoxContainer.new()
	icons.add_theme_constant_override("separation", 4)
	for n in m.get("new", []):
		var ic := IconRect.new(n["icon"], n["mode"], 24, 0.75 if n["mode"] != "glyph" else 0.95)
		ic.color = UITheme.ACCENT
		ic.dimmed = not unlocked
		ic.tooltip_text = _tool_name(n)
		icons.add_child(ic)
	vb.add_child(icons)
	hb.add_child(vb)
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 4)
	var st := int(rec.get("stars", 0))
	var stars := UITheme.label("★".repeat(st) + "☆".repeat(3 - st), 18, Defs.GOLD if st > 0 else UITheme.TEXT_DIM)
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars.mouse_filter = Control.MOUSE_FILTER_STOP
	stars.tooltip_text = _stars_tip(m, rec) if unlocked else ""
	right.add_child(stars)
	if rec.get("done", false):
		var best := UITheme.label("Best %d" % int(rec.get("score", 0)), 11, UITheme.TEXT_DIM)
		best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		right.add_child(best)
	var b := UITheme.button("Replay" if rec.get("done", false) else "Play", 110, 36)
	b.disabled = not unlocked
	b.pressed.connect(func():
		Audio.play("click")
		Modal.replace_save_then(self, func(): Session.start_mission(id)))
	right.add_child(b)
	# From the keyboard, the next mission to play comes first.
	if unlocked and not rec.get("done", false) and default_focus == null:
		default_focus = b
	hb.add_child(right)
	return card


## Opens the prologue or epilogue on top of the mission list.
func read(data: Dictionary, key: String) -> void:
	var sp := StoryPanel.new(data, "Close")
	sp.closed.connect(func(): Session.mark_story_seen(key))
	add_child(sp)
	sp.open_anim()


## What each star is for: the win, then each bonus goal (marked when a winning run met it).
static func _stars_tip(m: Dictionary, rec: Dictionary) -> String:
	var bonus: Array = m.get("bonus", [])
	var met: Array = rec.get("bonus", [])
	if not rec.has("bonus") and int(rec.get("stars", 0)) > bonus.size():
		met = range(bonus.size())  # recorded before bonus goals were tracked, with every star
	var lines: Array = ["%s Win the mission" % ("★" if rec.get("done", false) else "☆")]
	for i in bonus.size():
		lines.append("%s %s" % ["★" if met.has(i) else "☆", bonus[i].get("text", "")])
	return "\n".join(lines)


## Display name for a "new tools" entry.
static func _tool_name(n: Dictionary) -> String:
	match n["mode"]:
		"structure":
			return RealNames.STRUCTURES.get(n["icon"], {}).get("name", n["icon"])
		"unit":
			return RealNames.UNITS.get(n["icon"], {}).get("name", n["icon"])
		"aircraft":
			return RealNames.ENEMIES.get(n["icon"], {}).get("name", n["icon"])
	return {"stock": "Interceptor stock", "alert": "Ballistic missiles", "recon": "Recon flights", "ally": "Allied support"}.get(n["icon"], String(n["icon"]).capitalize())
