class_name StoryPanel
extends Modal
## A short story told in pages: the campaign's prologue and epilogue (Missions.PROLOGUE and
## Missions.EPILOGUE). Each page is a time, a place, the person it follows and a paragraph.
## Right, Space or Enter turns the page, Left goes back, Esc closes it. `finished` fires when the
## last page is read; `closed` fires however it ends.

signal finished

const CIVIL := Palette.MEDAL_GOLD
const SHEET := Vector2(772, 470)
## Printed on paper: ink, and role colours darkened just enough to read on it.
const INK := Palette.INK

var story: Dictionary
var pages: Array
var page := 0
var _end_label: String
var _count: Label
var _time: Label
var _place: Label
var _who: HBoxContainer
var _body: RichTextLabel
var _note: Label
var _skip: Button
var _back: Button
var _next: Button
var _sheet: VBoxContainer
var _tween: Tween


## `end_label` names the last page's button: "To the briefing" before Mission 1, "Close" when
## the story is read again from the mission list or a debrief.
func _init(p_story: Dictionary, end_label: String = "Close") -> void:
	super(Vector2(860, 0))
	# The pages have their own keys: Right, Space or Enter forward, Left back, Esc to skip.
	keyboard_nav = false
	story = p_story
	pages = story.get("pages", [])
	_end_label = end_label
	dismiss_on_backdrop = false
	_backdrop.color = Color(0.0, 0.01, 0.025, 0.94)
	panel.add_theme_stylebox_override("panel", UITheme.paper_box(Vector4(44, 24, 44, 22)))
	content.add_theme_constant_override("separation", 8)
	var art := Art.tex("missions/" + String(story.get("art", "")))
	if art != null:
		content.add_child(UITheme.picture(art, Vector2(SHEET.x, 170)))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var kick := UITheme.label(("%s · %s" % [story.get("kicker", ""), story.get("title", "")]).to_upper(), 13, Palette.on_paper(CIVIL), UITheme.font_semibold)
	kick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(kick)
	head.add_child(UITheme.label(String(story.get("date", "")).to_upper(), 12, Palette.on_paper(UITheme.TEXT_DIM), UITheme.font_semibold))
	_count = UITheme.label("", 12, Palette.on_paper(CIVIL), UITheme.font_semibold)
	head.add_child(_count)
	content.add_child(head)
	content.add_child(HSeparator.new())

	# The page itself, a fixed height so the dialog does not jump as the pages turn.
	_sheet = VBoxContainer.new()
	_sheet.custom_minimum_size = SHEET
	_sheet.add_theme_constant_override("separation", 4)
	_time = UITheme.label("", 46, Palette.on_paper(CIVIL), UITheme.font_bold)
	_sheet.add_child(_time)
	_place = UITheme.label("", 15, Palette.on_paper(UITheme.TEXT_DIM), UITheme.font_semibold)
	_sheet.add_child(_place)
	_who = HBoxContainer.new()
	_who.add_theme_constant_override("separation", 10)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	_sheet.add_child(gap)
	_sheet.add_child(_who)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 8)
	_sheet.add_child(gap2)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.custom_minimum_size = Vector2(SHEET.x, 0)
	_body.add_theme_font_size_override("normal_font_size", 18)
	_body.add_theme_font_size_override("italics_font_size", 18)
	_body.add_theme_font_size_override("bold_font_size", 18)
	_body.add_theme_constant_override("line_separation", 6)
	_body.add_theme_color_override("default_color", INK)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_body)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sheet.add_child(fill)
	_note = UITheme.label("", 14, Palette.on_paper(UITheme.TEXT_DIM))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(SHEET.x, 0)
	_sheet.add_child(_note)
	content.add_child(_sheet)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	_skip = UITheme.button("Close" if end_label == "Close" else "Skip", 110, 40)
	_skip.pressed.connect(func():
		Audio.play("click")
		close())
	foot.add_child(_skip)
	var keys := UITheme.label(Wording.of("{→ or Space: next   ←: back   Esc: %s|}" % ("close" if end_label == "Close" else "skip")), 12, Palette.on_paper(UITheme.TEXT_DIM))
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_child(keys)
	_back = UITheme.button("◂  Back", 120, 40)
	_back.pressed.connect(back_page)
	foot.add_child(_back)
	_next = UITheme.button("Next  ▸", 200, 40)
	_next.pressed.connect(next_page)
	foot.add_child(_next)
	content.add_child(foot)
	_show(0)


func next_page() -> void:
	if _closing:
		return
	if page >= pages.size() - 1:
		Audio.play("click")
		finished.emit()
		close()
		return
	Audio.play("click", -6.0)
	_show(page + 1)


func back_page() -> void:
	if _closing or page <= 0:
		return
	Audio.play("click", -6.0)
	_show(page - 1)


func _show(i: int) -> void:
	page = clampi(i, 0, maxi(pages.size() - 1, 0))
	var p: Dictionary = pages[page] if not pages.is_empty() else {}
	_count.text = "%d / %d" % [page + 1, pages.size()]
	_time.text = String(p.get("time", ""))
	_place.text = String(p.get("place", "")).to_upper()
	for c in _who.get_children():
		_who.remove_child(c)
		c.queue_free()
	var who := String(p.get("who", ""))
	_who.visible = who != ""
	if who != "":
		var person: Dictionary = Lore.person(who)
		_who.add_child(UITheme.person_emblem(who, 36))
		var nv := VBoxContainer.new()
		nv.add_theme_constant_override("separation", -2)
		nv.add_child(UITheme.label(person["name"], 16, INK, UITheme.font_semibold))
		nv.add_child(UITheme.label(person["title"], 13, Palette.on_paper(Lore.faction(person["faction"])["color"])))
		_who.add_child(nv)
	_body.text = String(p.get("text", ""))
	_note.text = String(p.get("note", ""))
	_note.visible = _note.text != ""
	_back.disabled = page == 0
	var last := page == pages.size() - 1
	_next.text = ("%s  ▸" % _end_label) if last else "Next  ▸"
	# On the last page the right-hand button already closes it; a second Close (or a Skip with
	# nothing left to skip) would only repeat it. Faded out rather than hidden, so the footer
	# keeps its layout.
	_skip.disabled = last
	_skip.modulate.a = 0.0 if last else 1.0
	_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE if last else Control.MOUSE_FILTER_STOP
	if is_inside_tree():
		if _tween != null:
			_tween.kill()
		_sheet.modulate.a = 0.0
		_tween = create_tween()
		_tween.tween_property(_sheet, "modulate:a", 1.0, 0.35)


## The pages' keys, taken before Godot's focus handling so nothing behind the pages takes the
## arrows. Tab, Up and Down do nothing here; Esc still skips (Modal).
func _input(event: InputEvent) -> void:
	if _closing or not (event is InputEventKey) or not event.is_pressed():
		return
	if event.is_echo():
		if KeyNav.is_nav_key(event):
			get_viewport().set_input_as_handled()
		return
	match (event as InputEventKey).keycode:
		KEY_RIGHT, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_PAGEDOWN:
			get_viewport().set_input_as_handled()
			next_page()
		KEY_LEFT, KEY_BACKSPACE, KEY_PAGEUP:
			get_viewport().set_input_as_handled()
			back_page()
		_:
			if KeyNav.is_nav_key(event):
				get_viewport().set_input_as_handled()
