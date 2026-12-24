class_name IconRect
extends Control
## Draws an icon inside a UI control. Sites, units, enemy aircraft and carriers show their piece's
## printed face and glyph, exactly as on the board (see Pieces.legend and Glyphs); interface glyphs,
## faction emblems and portraits use plug-in art when installed (see Art), otherwise the procedural
## drawing.

var kind := ""
var mode := "structure"   # structure | unit | aircraft | glyph | carrier | emblem | portrait
var color := UITheme.ACCENT
var icon_scale := 1.0
## Dimmed icons (locked or unaffordable) draw at 45 %.
var dimmed := false:
	set(v):
		dimmed = v
		self_modulate.a = 0.45 if v else 1.0
		queue_redraw()


func _init(p_kind: String = "", p_mode: String = "structure", p_size: float = 34.0, p_scale: float = 1.0) -> void:
	kind = p_kind
	mode = p_mode
	icon_scale = p_scale
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The glyph mode each icon mode draws (see Glyphs): sites, units, enemy aircraft and carriers.
const GLYPH_MODE := {"structure": "structure", "unit": "unit", "aircraft": "enemy", "carrier": "ship"}


func _draw() -> void:
	var c := size * 0.5
	var a := 1.0   # dimming is applied as self_modulate (see dimmed)
	if mode == "portrait":
		Art.draw_portrait(self, "portraits/" + kind, c, minf(size.x, size.y) * 0.5 - 1.5, Color(color, a), a)
		return
	if GLYPH_MODE.has(mode):
		Pieces.legend(self, GLYPH_MODE[mode], kind, c, minf(size.x, size.y) * 0.9)
		return
	var art := Art.icon_key(mode, kind)
	if art != "":
		Art.draw(self, art, c, 0.0, icon_scale, Color(color, a) if Art.icon_tinted(art) else Color(1, 1, 1, a))
		return
	match mode:
		"glyph":
			Icons.ui_glyph(self, kind, c, icon_scale, Color(color, a))
		"emblem":
			Icons.emblem(self, kind, c, icon_scale, Color(color, a))
