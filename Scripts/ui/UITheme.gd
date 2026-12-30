class_name UITheme
extends RefCounted
## Builds the shared UI theme (fonts, panels, buttons, sliders...) in code.

## The console: every panel a machined metal module, every button a keycap (see ConsoleStyle).
const PANEL := Color(Palette.NIGHT_NAVY, 0.93)
const PANEL_LIGHT := Color(Palette.NIGHT_NAVY, 0.97)
const BORDER := Color(Palette.COBALT, 0.5)
const ACCENT := Palette.COBALT
const TEXT := Palette.TEXT
const TEXT_DIM := Palette.TEXT_DIM
const TEXT_OFF := Palette.TEXT_OFF
## The least height of a key for a finger: about 7.5 mm on a 13-inch tablet.
const TOUCH_KEY := 44.0

## Whether touch controls are on (set by Touch): keys made from now on are sized for a finger.
static var touch := false

static var font_regular: Font          # body text: Barlow
static var font_semibold: Font
static var font_bold: Font             # bold labels and buttons: Barlow Condensed
static var font_heading: Font
static var font_heading_italic: Font
static var font_label: Font            # map labels and signs: narrow, so names collide less
static var font_numbers: Font          # HUD numbers: Chakra Petch
static var theme: Theme
static var _heading_font: FontVariation
static var _spaced := {}


static func init() -> void:
	if theme != null:
		return
	# Barlow lacks a few symbols the game's text uses (arrows, stars, ticks): every font falls back
	# to Chakra Petch, then to Noto Sans Symbols 2.
	var symbols: Font = load("res://Assets/fonts/NotoSansSymbols2-Regular.ttf")
	var chain: Array[Font] = [_font("ChakraPetch-Regular", [symbols]), symbols]
	font_regular = _font("Barlow-Regular", chain)
	font_semibold = _font("Barlow-SemiBold", chain)
	font_bold = _font("BarlowCondensed-Bold", chain)
	font_heading = _font("BarlowCondensed-ExtraBold", chain)
	font_heading_italic = _font("BarlowCondensed-ExtraBoldItalic", chain)
	font_label = _font("BarlowCondensed-SemiBold", chain)
	font_numbers = _font("ChakraPetch-SemiBold", [symbols])
	theme = Theme.new()
	theme.default_font = font_regular
	theme.default_font_size = 16

	var focus := focus_ring()
	for cls in ["Button", "OptionButton", "MenuButton"]:
		theme.set_stylebox("normal", cls, key_style(false, "normal"))
		theme.set_stylebox("hover", cls, key_style(false, "hover"))
		theme.set_stylebox("pressed", cls, key_style(false, "pressed"))
		theme.set_stylebox("hover_pressed", cls, key_style(false, "pressed"))
		theme.set_stylebox("disabled", cls, key_style(false, "disabled"))
		theme.set_stylebox("focus", cls, focus)
		theme.set_font("font", cls, font_semibold)
		theme.set_color("font_color", cls, TEXT)
		theme.set_color("font_hover_color", cls, Color.WHITE)
		theme.set_color("font_pressed_color", cls, Color.WHITE)
		theme.set_color("font_hover_pressed_color", cls, Color.WHITE)
		theme.set_color("font_focus_color", cls, TEXT)
		theme.set_color("font_disabled_color", cls, TEXT_OFF)

	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))
	theme.set_color("default_color", "RichTextLabel", TEXT)
	theme.set_font("bold_font", "RichTextLabel", font_bold)
	theme.set_font("normal_font", "RichTextLabel", font_regular)
	for key in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
		theme.set_font_size(key, "RichTextLabel", 15)

	theme.set_stylebox("panel", "PanelContainer", module_box(false))
	theme.set_stylebox("panel", "Panel", module_box(false))
	var tip := readout_box()
	tip.content_margin_left = 10
	tip.content_margin_right = 10
	tip.content_margin_top = 6
	tip.content_margin_bottom = 6
	theme.set_stylebox("panel", "TooltipPanel", tip)
	theme.set_color("font_color", "TooltipLabel", TEXT)
	theme.set_font("font", "TooltipLabel", font_regular)
	theme.set_font_size("font_size", "TooltipLabel", 14)

	theme.set_stylebox("background", "ProgressBar", box(Color(0.03, 0.05, 0.08, 0.9), Color(0, 0, 0, 0), 0, 3))
	theme.set_stylebox("fill", "ProgressBar", box(ACCENT, Color(0, 0, 0, 0), 0, 3))
	theme.set_font_size("font_size", "ProgressBar", 12)

	var slider := box(Color(0.1, 0.16, 0.23), Color(0, 0, 0, 0), 0, 3, Vector4(0, 3, 0, 3))
	theme.set_stylebox("slider", "HSlider", slider)
	theme.set_stylebox("grabber_area", "HSlider", box(Color(ACCENT, 0.7), Color(0, 0, 0, 0), 0, 3, Vector4(0, 3, 0, 3)))
	theme.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT, Color(0, 0, 0, 0), 0, 3, Vector4(0, 3, 0, 3)))
	theme.set_stylebox("focus", "HSlider", focus)
	theme.set_stylebox("focus", "RichTextLabel", focus)
	theme.set_icon("grabber", "HSlider", _circle_icon(9, Color.WHITE))
	theme.set_icon("grabber_highlight", "HSlider", _circle_icon(9, ACCENT.lightened(0.4)))

	for cls in ["CheckButton", "CheckBox"]:
		theme.set_color("font_color", cls, TEXT)
		theme.set_color("font_hover_color", cls, Color.WHITE)
		theme.set_color("font_pressed_color", cls, TEXT)
		theme.set_color("font_hover_pressed_color", cls, Color.WHITE)
		theme.set_stylebox("normal", cls, StyleBoxEmpty.new())
		theme.set_stylebox("hover", cls, StyleBoxEmpty.new())
		theme.set_stylebox("pressed", cls, StyleBoxEmpty.new())
		theme.set_stylebox("hover_pressed", cls, StyleBoxEmpty.new())
		theme.set_stylebox("focus", cls, focus)

	theme.set_stylebox("panel", "PopupMenu", module_box(false))
	theme.set_stylebox("hover", "PopupMenu", box(Palette.COBALT_TILE, Color(0, 0, 0, 0), 0, 3))
	theme.set_color("font_color", "PopupMenu", TEXT)
	theme.set_color("font_hover_color", "PopupMenu", Color.WHITE)

	var field := readout_box()
	field.content_margin_top = 6
	field.content_margin_bottom = 6
	theme.set_stylebox("normal", "LineEdit", field)
	theme.set_stylebox("focus", "LineEdit", focus)
	theme.set_color("font_color", "LineEdit", TEXT)
	theme.set_color("caret_color", "LineEdit", ACCENT)

	var sb_bg := box(Color(0.03, 0.05, 0.08, 0.6), Color(0, 0, 0, 0), 0, 4)
	var grab := box(Color(Palette.KEY_TOP.lightened(0.25), 0.9), Color(0, 0, 0, 0), 0, 4)
	var grab_hi := box(ACCENT, Color(0, 0, 0, 0), 0, 4)
	for cls in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", cls, sb_bg)
		theme.set_stylebox("grabber", cls, grab)
		theme.set_stylebox("grabber_highlight", cls, grab_hi)
		theme.set_stylebox("grabber_pressed", cls, grab_hi)

	var sep := StyleBoxLine.new()
	sep.color = Color(BORDER, 0.35)
	sep.thickness = 1
	theme.set_stylebox("separator", "HSeparator", sep)
	theme.set_constant("separation", "HSeparator", 10)


## Keyboard focus (KeyNav): a 2 px gold ring just outside the control, distinct from the hover.
static func focus_ring() -> StyleBoxFlat:
	var focus := box(Color(0, 0, 0, 0), Palette.MEDAL_GOLD, 2, 7, Vector4.ZERO)
	focus.draw_center = false
	focus.set_expand_margin_all(3)
	return focus


## A machined metal module (a panel), with hex-socket screws in its corners unless `screws` is false.
static func module_box(screws := true, margins := Vector4.ZERO) -> ConsoleStyle:
	var s := ConsoleStyle.new()
	s.kind = "module"
	s.screws = screws
	return _with_margins(s, margins)


## The rail: the metal strip along the top of the screen.
static func rail_box() -> ConsoleStyle:
	var s := ConsoleStyle.new()
	s.kind = "rail"
	return s


## A recessed glass window for a readout.
static func readout_box(margins := Vector4.ZERO) -> ConsoleStyle:
	var s := ConsoleStyle.new()
	s.kind = "readout"
	return _with_margins(s, margins)


## A backlit lamp (alerts, LIVE): text on it is poster white.
static func lamp_box() -> ConsoleStyle:
	var s := ConsoleStyle.new()
	s.kind = "lamp"
	return s


## Printed paper: documents and the player aid. Text on it is ink.
static func paper_box(margins := Vector4.ZERO) -> ConsoleStyle:
	var s := ConsoleStyle.new()
	s.kind = "paper"
	return _with_margins(s, margins)


## Content margins (left, top, right, bottom) in place of the surface's own, unless all zero.
static func _with_margins(s: ConsoleStyle, m: Vector4) -> ConsoleStyle:
	if m != Vector4.ZERO:
		s.content_margin_left = m.x
		s.content_margin_top = m.y
		s.content_margin_right = m.z
		s.content_margin_bottom = m.w
	return s


## A recessed slot (the ticker's).
static func slot_box() -> ConsoleStyle:
	var s := ConsoleStyle.new()
	s.kind = "slot"
	return s


## A keycap in one of its states: "normal", "hover", "pressed" or "disabled"; the primary key is cobalt.
static func key_style(primary: bool, state: String) -> ConsoleStyle:
	var s := ConsoleStyle.new()
	s.kind = "key_primary" if primary else "key"
	s.state = state
	return s


## Makes a button a keycap (the primary one cobalt), in all four states, keeping the gold focus ring.
static func style_key(b: Button, primary := false) -> void:
	b.add_theme_stylebox_override("normal", key_style(primary, "normal"))
	b.add_theme_stylebox_override("hover", key_style(primary, "hover"))
	b.add_theme_stylebox_override("pressed", key_style(primary, "pressed"))
	b.add_theme_stylebox_override("hover_pressed", key_style(primary, "pressed"))
	b.add_theme_stylebox_override("disabled", key_style(primary, "disabled"))
	b.add_theme_stylebox_override("focus", focus_ring())
	var legend := Color.WHITE if primary else TEXT
	b.add_theme_color_override("font_color", legend)
	b.add_theme_color_override("font_focus_color", legend)
	b.add_theme_color_override("font_disabled_color", TEXT_OFF)


## How long a chip counts up to a new value: 0.3 s at normal speed, quicker when animations run
## faster, and not at all when they are skipped.
static func count_time(skip: bool, speed: float) -> float:
	return 0.0 if skip else 0.3 / maxf(speed, 0.01)


## A speaker's line in their faction's colour, lightened just enough to read on a module.
## A role colour as text on a key (a cost, a warning): keys are the lightest surface on the console.
static func on_key(c: Color) -> Color:
	return Palette.on_dark(c, ConsoleStyle.lightest("key"))


static func speaker_color(c: Color) -> Color:
	return Palette.on_dark(c, ConsoleStyle.lightest("module"))


## `font` with `spacing` pixels between its letters (cached).
static func spaced(font: Font, spacing: int) -> Font:
	if font == null:
		return null
	var key := "%s|%d" % [font.resource_path if font.resource_path != "" else str(font.get_instance_id()), spacing]
	if not _spaced.has(key):
		var v := FontVariation.new()
		v.base_font = font
		v.spacing_glyph = spacing
		_spaced[key] = v
	return _spaced[key]


## A document's letterhead: a cream strip, 26 px tall, naming the sender (a faction or government),
## with its colour as a small swatch.
static func letterhead(faction: Dictionary) -> PanelContainer:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", paper_box(Vector4(10, 3, 10, 3)))
	strip.custom_minimum_size = Vector2(0, 26)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(hb)
	var sw := ColorRect.new()
	sw.color = faction.get("color", Palette.INK)
	sw.custom_minimum_size = Vector2(10, 10)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(sw)
	var l := label("FROM  ·  " + String(faction.get("name", "")).to_upper(), 12, Palette.INK, spaced(font_semibold, 2))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(l)
	return strip


## A heading: poster white, Barlow Condensed, letterspaced capitals.
static func heading(text: String, size: int) -> Label:
	if _heading_font == null and font_bold != null:
		_heading_font = FontVariation.new()
		_heading_font.base_font = font_bold
		_heading_font.spacing_glyph = 2
	return label(text.to_upper(), size, Palette.POSTER_WHITE, _heading_font)


static func box(bg: Color, border: Color, border_w: int = 1, radius: int = 6, margins: Vector4 = Vector4(8, 6, 8, 6)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margins.x
	sb.content_margin_top = margins.y
	sb.content_margin_right = margins.z
	sb.content_margin_bottom = margins.w
	sb.anti_aliasing = true
	return sb


static func _circle_icon(r: int, col: Color) -> ImageTexture:
	var img := Image.create(r * 2 + 2, r * 2 + 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(r + 1, r + 1)
	for y in img.get_height():
		for x in img.get_width():
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d <= r:
				img.set_pixel(x, y, Color(col, clampf(r - d + 0.5, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## Convenience label factory.
static func label(text: String, size: int = 16, color: Color = TEXT, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


static func button(text: String, min_w: float = 0.0, min_h: float = 38.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, min_h)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_fit_one(b)
	return b


## Gives every key, slider and text field under `root` at least a finger's size while touch controls
## are on, and its own size back when they are off.
static func fit(root: Node) -> void:
	for c in root.find_children("*", "Control", true, false):
		if c is BaseButton or c is Slider or c is LineEdit:
			_fit_one(c)


static func _fit_one(c: Control) -> void:
	if not c.has_meta("mouse_size"):
		c.set_meta("mouse_size", c.custom_minimum_size)
	var own: Vector2 = c.get_meta("mouse_size")
	c.custom_minimum_size = own.max(Vector2(TOUCH_KEY, TOUCH_KEY)) if touch else own
	if c is OptionButton:
		var list: PopupMenu = c.get_popup()
		if touch:
			list.add_theme_constant_override("v_separation", 24)
		else:
			list.remove_theme_constant_override("v_separation")


## A bundled font, falling back on `fallbacks` for the characters it lacks.
static func _font(file: String, fallbacks: Array[Font]) -> Font:
	var f: Font = load("res://Assets/fonts/%s.ttf" % file)
	f.fallbacks = fallbacks
	return f


static func kind_color(kind: String) -> Color:
	match kind:
		"good":
			return Defs.GOOD
		"bad":
			return Defs.BAD
		"warn":
			return Defs.WARN
		"intel":
			return Defs.INTEL
		"intercept":
			return Palette.NEON_PINK
	return TEXT_DIM


## A picture (mission art and the like) cropped to fill `box`, ignoring the mouse.
static func picture(tex: Texture2D, box: Vector2) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = box
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


## Emblem IconRect for a person (by Lore id).
static func person_emblem(person_id: String, size: float = 44.0) -> IconRect:
	var p: Dictionary = Lore.person(person_id)
	var f: Dictionary = Lore.faction(p["faction"])
	if Art.has("portraits/" + person_id):
		var pic := IconRect.new(person_id, "portrait", size, 1.0)
		pic.color = f["color"]
		return pic
	var icon := IconRect.new(f["emblem"], "emblem", size, size / 30.0)
	icon.color = f["color"]
	return icon
