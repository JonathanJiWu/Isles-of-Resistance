class_name RecognitionCard
extends Control
## The recognition card of an inspected token or unit: a cream card printed with its drawing (a
## supplied picture, or its glyph large when there is none), its name, its role and the numbers
## the game gives it.

var mode := ""
var kind := ""
var title := ""
var role := ""
var numbers: Array = []   # [[label, value], ...]
var picture := ""         # the drawing's art key, "" when there is none

const _W := 272.0
const _PAD := 10.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(_W, 0)


func setup(p_mode: String, p_kind: String, p_name: String, p_role: String, p_numbers: Array) -> void:
	mode = p_mode
	kind = p_kind
	title = p_name
	role = p_role
	numbers = p_numbers
	picture = Art.card_key(mode, kind)
	custom_minimum_size = Vector2(_W, _picture_rect().end.y + 52.0 + 16.0 * numbers.size() + _PAD)
	queue_redraw()


func _picture_rect() -> Rect2:
	var w := _W - _PAD * 2.0
	return Rect2(_PAD, _PAD, w, w * 9.0 / 16.0)


func _draw() -> void:
	draw_style_box(UITheme.paper_box(), Rect2(Vector2.ZERO, size))
	var pic := _picture_rect()
	draw_rect(pic, Palette.PAPER_FOOT.darkened(0.06))
	draw_picture(self, pic)
	draw_rect(pic, Color(Palette.INK, 0.35), false, 1.0)
	var bold: Font = UITheme.font_bold if UITheme.font_bold != null else ThemeDB.fallback_font
	var body: Font = UITheme.font_regular if UITheme.font_regular != null else ThemeDB.fallback_font
	var y := pic.end.y + 24.0
	draw_string(bold, Vector2(_PAD, y), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, size.x - _PAD * 2.0, 18, Palette.INK)
	y += 18.0
	draw_string(body, Vector2(_PAD, y), role, HORIZONTAL_ALIGNMENT_LEFT, size.x - _PAD * 2.0, 12, Color(Palette.INK, 0.75))
	y += 8.0
	for row in numbers:
		y += 16.0
		draw_string(body, Vector2(_PAD, y), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(Palette.INK, 0.75))
		draw_string(bold, Vector2(_PAD + 110.0, y), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, size.x - _PAD * 2.0 - 110.0, 13, Palette.INK)


## The card's drawing in `r`: the supplied picture, or the glyph large, printed in ink.
func draw_picture(ci, r: Rect2) -> void:
	var t := Art.tex(picture) if picture != "" else null
	if t != null:
		ci.draw_texture_rect(t, r, false)
		return
	Glyphs.draw(ci, mode, kind, r.get_center(), r.size.y * 0.78, Palette.INK)
