class_name IconRect
extends Control
## Draws an icon (structure, unit, aircraft, UI glyph, faction emblem or portrait) inside a UI
## control: plug-in art when installed (see Art), otherwise the procedural drawing.

var kind := ""
var mode := "structure"   # structure | unit | aircraft | glyph | carrier | emblem | portrait
var color := UITheme.ACCENT
var icon_scale := 1.0
var dimmed := false
var _t := 0.0


func _init(p_kind: String = "", p_mode: String = "structure", p_size: float = 34.0, p_scale: float = 1.0) -> void:
	kind = p_kind
	mode = p_mode
	icon_scale = p_scale
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if mode == "structure" and (kind == "radar" or kind == "laser"):
		_t += delta
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var a := 0.45 if dimmed else 1.0
	if mode == "portrait":
		Art.draw_portrait(self, "portraits/" + kind, c, minf(size.x, size.y) * 0.5 - 1.5, Color(color, a), a)
		return
	var art := Art.icon_key(mode, kind)
	if art != "":
		Art.draw(self, art, c, 0.0, icon_scale, Color(color, a) if Art.icon_tinted(art) else Color(1, 1, 1, a))
		return
	match mode:
		"structure":
			Icons.structure(self, kind, c, icon_scale, _t, a)
		"unit":
			if kind == "frigate":
				Icons.frigate(self, c, -PI * 0.15, icon_scale, a)
			elif kind == "droneboat":
				Icons.droneboat(self, c, -PI * 0.15, icon_scale * 1.3, a)
			else:
				Icons.aircraft(self, kind, c, -PI * 0.25, icon_scale, 0.0, false, a)
		"aircraft":
			Icons.aircraft(self, kind, c, -PI * 0.5, icon_scale, 0.0, true, a)
		"carrier":
			Icons.carrier(self, c, -PI * 0.15, icon_scale, a)
		"glyph":
			Icons.ui_glyph(self, kind, c, icon_scale, Color(color, a))
		"emblem":
			Icons.emblem(self, kind, c, icon_scale, Color(color, a))
