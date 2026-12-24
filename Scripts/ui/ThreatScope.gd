class_name ThreatScope
extends Control
## A round scope behind glass in a machined bezel: the island in green, range rings, and the known
## hostiles by bearing from the capital as small red diamonds. Redrawn when set_contacts is called.

var _island := PackedVector2Array()   # land hex centres, in scope units (-1..1)
var _hostiles := PackedVector2Array()
var _scale := 1.0


func _init() -> void:
	custom_minimum_size = Vector2(60, 60)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_contacts(st: GameState) -> void:
	_island.clear()
	_hostiles.clear()
	if st == null or st.cells.is_empty():
		queue_redraw()
		return
	var cap := st.capital()
	var centre := Hex.to_pixel(cap["pos"]) if not cap.is_empty() else MapView.map_rect(st.cells).get_center()
	var far := 1.0
	for h in st.cells:
		far = maxf(far, Hex.to_pixel(h).distance_to(centre))
	_scale = 1.0 / far
	for h in st.cells:
		if not st.is_water(h):
			_island.append((Hex.to_pixel(h) - centre) * _scale)
	for e in st.enemies.values():
		if st.enemy_detected(e):
			_hostiles.append((Hex.to_pixel(e["pos"]) - centre) * _scale)
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	# The bezel: machined metal, lit from the north-west, then the glass.
	draw_circle(c + Vector2(1, 2), r, Color(Palette.SHADOW_INK, 0.45))
	draw_circle(c, r, Palette.METAL_TOP.lightened(0.12))
	draw_circle(c + Vector2(0.6, 0.8), r - 2.0, Palette.METAL_FOOT)
	var g := r - 4.0
	draw_circle(c, g, ConsoleStyle.glass())
	# Range rings and the cross.
	var ring := Color(Palette.TEAL, 0.22)
	for k in [0.34, 0.67]:
		draw_arc(c, g * k, 0.0, TAU, 32, ring, 1.0, true)
	draw_line(c - Vector2(g, 0), c + Vector2(g, 0), Color(ring, 0.12), 1.0)
	draw_line(c - Vector2(0, g), c + Vector2(0, g), Color(ring, 0.12), 1.0)
	var dot := maxf(1.2, g * 0.045)
	for p in _island:
		draw_rect(Rect2(c + p * g - Vector2(dot, dot), Vector2(dot, dot) * 2.0), Color(Palette.INKS["plains"], 0.95))
	for p in _hostiles:
		var q := c + p * g
		var d := maxf(2.2, g * 0.08)
		draw_colored_polygon(PackedVector2Array([q + Vector2(0, -d), q + Vector2(d, 0), q + Vector2(0, d), q + Vector2(-d, 0)]), Palette.SIGNAL_RED)
	# The glass: a faint diagonal reflection and a lit lower lip.
	draw_arc(c, g, PI * 0.15, PI * 0.85, 24, Color(1, 1, 1, 0.12), 1.0, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-g * 0.7, -g * 0.55), c + Vector2(-g * 0.2, -g * 0.9), c + Vector2(g * 0.05, -g * 0.75), c + Vector2(-g * 0.55, -g * 0.25)]), Color(1, 1, 1, 0.075))
