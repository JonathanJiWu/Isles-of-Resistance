class_name IconRect
extends Control
## Draws an icon inside a UI control. Sites, units, enemy aircraft and carriers show the same glyph as
## their piece on the board (see Glyphs); interface glyphs, faction emblems and portraits use plug-in
## art when installed (see Art), otherwise the procedural drawing.

var kind := ""
var mode := "structure"   # structure | unit | aircraft | glyph | carrier | emblem | portrait
var color := UITheme.ACCENT
var icon_scale := 1.0
var dimmed := false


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
	var a := 0.45 if dimmed else 1.0
	if mode == "portrait":
		Art.draw_portrait(self, "portraits/" + kind, c, minf(size.x, size.y) * 0.5 - 1.5, Color(color, a), a)
		return
	if GLYPH_MODE.has(mode):
		Glyphs.draw(self, GLYPH_MODE[mode], kind, c, minf(size.x, size.y) * 0.8, Color(color, a))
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
