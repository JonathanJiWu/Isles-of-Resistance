class_name MapView
extends Node2D
## The board, printed in layers and drawn once: dotted soundings in the deep, the two shelves, the
## island with its south edge and bone coastline, high ground, the inks and cartographic symbols,
## roads, settlements and landmarks, ruins (flipped counters), the grid, hex numbers and names.
## Redrawn only when the set of occupied hexes or ruins changes. The sea itself is the ocean shader
## beneath it.

var tiles := {}
var cells: Array = []
var ruins := {}
var env := {}
var occupied := {}
var show_grid := true
static var tint := Color(1, 1, 1)
## How far the lamp over the board is dimmed for the mission's hour: 0 by day, 0.25 at full night
## (see dark_for_date and lamp).
static var dark := 0.0

## Distances of the two dotted soundings from the coast, in hex sizes.
## The width of the dark keyline under the board's printed names, in pixels.
const KEYLINE := 4
const SOUNDINGS := [1.9, 2.6]
## The south edges of the shelves and of the island, in world units.
const SHELF_EDGE := 2.0
const ISLAND_EDGE := 5.0
## How far the inner shelf reaches into the shallows: each land hex's footprint, grown.
const _INNER_GROW := 1.42
const _LAMP := Vector2(-0.70710678, -0.70710678)   # toward the lamp: north-west
const _SHADOW := Vector2(0.6, 0.8)                 # shadows fall down and to the right
const _NEAR: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]

var _dots := PackedVector2Array()   # the soundings, worked out once per map
var _dots_ready := false
var _village_set := {}


func setup(p_tiles: Dictionary, p_cells: Array, p_env: Dictionary = {}, p_date := "") -> void:
	tiles = p_tiles
	cells = p_cells
	env = p_env
	tint = EnvGen.season_data(env)["tint"] if not env.is_empty() else Color(1, 1, 1)
	dark = dark_for_date(p_date)
	_dots_ready = false
	_village_set.clear()
	for h in env.get("villages", []):
		_village_set[h] = true
	queue_redraw()


func set_ruins(p_ruins: Dictionary) -> void:
	ruins = p_ruins.duplicate()
	queue_redraw()


## Hexes covered by structures: village houses, fields and landmarks step aside for them.
func set_occupied(p: Dictionary) -> void:
	if p.size() == occupied.size():
		var same := true
		for k in p:
			if not occupied.has(k):
				same = false
				break
		if same:
			return
	occupied = p.duplicate()
	queue_redraw()


## The lamp's dimming for a mission's date line ("Day 6 · 02:05"): a quarter at full night (21:00
## to 03:00), fading in from 19:30 and out by 04:30, from the first valid H:MM or HH:MM in it;
## nothing without one.
static func dark_for_date(date: String) -> float:
	var re := RegEx.create_from_string("(?<!\\d)(\\d{1,2}):(\\d{2})(?!\\d)")
	for m in re.search_all(date):
		var hh := int(m.get_string(1))
		var mm := int(m.get_string(2))
		if hh > 23 or mm > 59:
			continue
		var h := hh + mm / 60.0
		var depth := 0.0
		if h >= 21.0 or h < 3.0:
			depth = 1.0
		elif h >= 19.5:
			depth = (h - 19.5) / 1.5
		elif h < 4.5:
			depth = 1.0 - (h - 3.0) / 1.5
		return 0.25 * depth
	return 0.0


## The lamp over the board: the season's tint, then dimmed by `dark` and cooled toward night navy.
## It grades the board's printing only: the pieces, the console and projected light keep their
## colours at every hour, so the pieces read the same by day and by night.
static func lamp(c: Color) -> Color:
	var t := Color(clampf(c.r * tint.r, 0, 1), clampf(c.g * tint.g, 0, 1), clampf(c.b * tint.b, 0, 1), c.a)
	if dark <= 0.0:
		return t
	return t.darkened(dark).lerp(Color(Palette.NIGHT_NAVY, t.a), dark * 0.3)


## Sets the ocean shader's inks and the lamp from the palette (call after setup).
static func sea(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("ink_nw", Palette.SEA_NW)
	mat.set_shader_parameter("ink_se", Palette.SEA_SE)
	mat.set_shader_parameter("swell_color", Palette.SWELL)
	mat.set_shader_parameter("swell_strength", 0.07)
	mat.set_shader_parameter("dark", dark)
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("night", Palette.NIGHT_NAVY)


static func elev(t: String) -> float:
	return float(Defs.TERRAIN.get(t, {}).get("elev", 0))


static func top_center(p_tiles: Dictionary, h: Vector2i) -> Vector2:
	return Hex.to_pixel(h) - Vector2(0, elev(p_tiles.get(h, "deep")))


static func map_rect(p_cells: Array) -> Rect2:
	var r := Rect2(Hex.to_pixel(p_cells[0]), Vector2.ZERO)
	for h in p_cells:
		r = r.expand(Hex.to_pixel(h))
	return r.grow(Hex.SIZE * 1.2)


func _hash(h: Vector2i, k: int) -> float:
	var v := sin(float(h.x * 374761 + h.y * 668265 + k * 1442695)) * 43758.5453
	return v - floor(v)


func _is_water(h: Vector2i) -> bool:
	return Defs.TERRAIN[tiles.get(h, "deep")]["water"]


func _is_deep(h: Vector2i) -> bool:
	return tiles.get(h, "") == "deep"


func _is_land(h: Vector2i) -> bool:
	return tiles.has(h) and not Defs.TERRAIN[tiles[h]]["water"]


## The whole static map is recorded into one batched mesh (see CanvasBatcher): one draw call
## instead of several thousand. It is rebuilt only when the map changes.
var _c: CanvasBatcher
var _mesh: ArrayMesh


func _draw() -> void:
	if cells.is_empty():
		return
	_c = CanvasBatcher.new()
	_paint()
	_mesh = _c.submit(self)
	_c = null


func _paint() -> void:
	_soundings()
	_shelves()
	_island()
	_waterworks()
	for r in env.get("roads", []):
		_road(r)
	_settlements()
	for h in ruins:
		Pieces.back(_c, top_center(tiles, h), Pieces.HEX_W * Pieces.COUNTER, String(ruins[h]))
	if show_grid:
		_grid()
	_median()
	for l in env.get("labels", []):
		_label(l["text"], l["pos"], String(l["kind"]))
	if dark > 0.0:
		_lamps()


# --------------------------------------------------------------------------------------------
# The layers
# --------------------------------------------------------------------------------------------

## Dotted soundings in the deep, following the coast at the SOUNDINGS distances: dots along the
## shelf's outer edges pushed out, round its corners, and none closer to the shallows than that.
func _soundings() -> void:
	if not _dots_ready:
		_dots = _sounding_dots()
		_dots_ready = true
	var col := lamp(Color(Palette.SOUNDING, 0.4))
	for p in _dots:
		_c.draw_rect(Rect2(p - Vector2(0.8, 0.8), Vector2(1.6, 1.6)), col)


func _sounding_dots() -> PackedVector2Array:
	var out := PackedVector2Array()
	for dist in SOUNDINGS:
		var o: float = (dist - Hex.SQRT3) * Hex.SIZE   # beyond the shelf, one hex out from the coast
		for h in cells:
			if _is_deep(h):
				continue
			var c := Hex.to_pixel(h)
			for i in 6:
				if not _is_deep(h + Hex.DIRS[i]):
					continue
				var e := Hex.edge(c, i, Hex.SIZE)
				var n := ((e[0] + e[1]) * 0.5 - c).normalized()
				var a := e[0] + n * o
				var b := e[1] + n * o
				var steps := maxi(1, int(a.distance_to(b) / 6.0))
				for k in steps:
					_keep_dot(out, a.lerp(b, (k + 0.5) / steps), o)
				# Round a convex corner: the next edge clockwise is open water too.
				var j := (i + 5) % 6
				if _is_deep(h + Hex.DIRS[j]):
					var e2 := Hex.edge(c, j, Hex.SIZE)
					var n2 := ((e2[0] + e2[1]) * 0.5 - c).normalized()
					var arc := maxi(1, int(o * PI / 3.0 / 6.0))
					for k in arc:
						var d := n.slerp(n2, (k + 0.5) / arc)
						_keep_dot(out, e[1] + d * o, o)
	return out


func _keep_dot(out: PackedVector2Array, p: Vector2, o: float) -> void:
	var hp := Hex.from_pixel(p)
	if not _is_deep(hp):
		return
	for d in _NEAR:
		var q: Vector2i = hp + d
		if tiles.has(q) and not _is_deep(q) and _hex_distance(p - Hex.to_pixel(q)) < o - 1.0:
			return
	out.append(p)


## Distance from a point (relative to a hex's centre) to that hex: pointy-top, circumradius SIZE.
static func _hex_distance(v: Vector2) -> float:
	var p := Vector2(absf(v.y), absf(v.x))   # a flat-top hexagon's distance, axes swapped
	var k := Vector2(-0.8660254, 0.5)
	p -= 2.0 * minf(k.dot(p), 0.0) * k
	var r := Hex.SIZE * 0.8660254
	p -= Vector2(clampf(p.x, -0.57735027 * r, 0.57735027 * r), r)
	return p.length() * signf(p.y)


## The shelves, raised sheets of the shallows: the outer one over every shallow hex, the inner one
## hugging the coast. Each has a south edge, a soft shadow on the layer below and a lit rim.
func _shelves() -> void:
	var outer := lamp(Palette.SHELF_OUTER)
	var inner := lamp(Palette.SHELF_INNER)
	var edges: Array = []   # [a, b, outward normal]
	for h in cells:
		if tiles[h] != "shallow":
			continue
		var c := Hex.to_pixel(h)
		for i in 6:
			if _is_deep(h + Hex.DIRS[i]):
				var e := Hex.edge(c, i, Hex.SIZE)
				edges.append([e[0], e[1], ((e[0] + e[1]) * 0.5 - c).normalized()])
	_layer_sides(edges, SHELF_EDGE, Palette.edge_of(outer), 5.0)
	for h in cells:
		if tiles[h] == "shallow":
			_c.draw_colored_polygon(Hex.corners(Hex.to_pixel(h), Hex.SIZE + 0.5), outer)
	_rims(edges, lamp(Palette.RIM_OUTER))
	# The inner shelf: every land hex's footprint grown into the shallows; its rim is the part of
	# each grown edge that no neighbouring footprint covers.
	var inner_edges: Array = []
	for h in cells:
		if not _is_land(h):
			continue
		var c := Hex.to_pixel(h)
		for i in 6:
			if _is_land(h + Hex.DIRS[i]) or not tiles.has(h + Hex.DIRS[i]):
				continue
			var e := Hex.edge(c, i, Hex.SIZE * _INNER_GROW)
			var parts: Array = [PackedVector2Array([e[0], e[1]])]
			for nb in [h + Hex.DIRS[(i + 1) % 6], h + Hex.DIRS[(i + 5) % 6]]:
				if not _is_land(nb):
					continue
				var poly := Hex.corners(Hex.to_pixel(nb), Hex.SIZE * _INNER_GROW)
				var kept: Array = []
				for part in parts:
					kept.append_array(Geometry2D.clip_polyline_with_polygon(part, poly))
				parts = kept
			var n := ((e[0] + e[1]) * 0.5 - c).normalized()
			for part in parts:
				if part.size() >= 2:
					inner_edges.append([part[0], part[part.size() - 1], n])
	_layer_sides(inner_edges, SHELF_EDGE, Palette.edge_of(inner), 5.0)
	for h in cells:
		if _is_land(h):
			_c.draw_colored_polygon(Hex.corners(Hex.to_pixel(h), Hex.SIZE * _INNER_GROW), inner)
	_rims(inner_edges, lamp(Palette.RIM_INNER))


## A raised layer's sides: a soft shadow down and to the right of every edge that faces it, and the
## edge itself, `th` deep, on every edge that faces south.
func _layer_sides(edges: Array, th: float, edge_col: Color, shadow: float) -> void:
	var dark_col := Color(Palette.SHADOW_INK, 0.32)
	var clear := Color(Palette.SHADOW_INK, 0.0)
	for e in edges:
		var n: Vector2 = e[2]
		if n.dot(_SHADOW) <= 0.05:
			continue
		var drop := Vector2(0, th) if n.y > 0.1 else Vector2.ZERO
		var a: Vector2 = e[0] + drop
		var b: Vector2 = e[1] + drop
		var s := _SHADOW * shadow
		_c.draw_polygon(PackedVector2Array([a, b, b + s, a + s]), PackedColorArray([dark_col, dark_col, clear, clear]))
	var foot := edge_col.darkened(0.3)
	for e in edges:
		var n: Vector2 = e[2]
		if n.y <= 0.1:
			continue
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		_c.draw_polygon(PackedVector2Array([a, b, b + Vector2(0, th), a + Vector2(0, th)]), PackedColorArray([edge_col, edge_col, foot, foot]))


## A layer's rim: a fine line just inside each edge, bright where it faces the lamp.
func _rims(edges: Array, col: Color) -> void:
	for e in edges:
		var n: Vector2 = e[2]
		var lit := n.dot(_LAMP)
		if lit < -0.3:
			continue
		var a: Vector2 = e[0] - n * 0.7
		var b: Vector2 = e[1] - n * 0.7
		_c.draw_line(a, b, Color(col, col.a * (0.35 + 0.65 * maxf(lit, 0.0))), 1.2, true)


## The island: its shadow on the shallows, then row by row (nearer hexes overlap farther ones) its
## south edge, the walls of high ground, the inks with shaded relief on high ground and the printed
## symbols; then the bone coastline.
func _island() -> void:
	var dark_col := Color(Palette.SHADOW_INK, 0.4)
	var clear := Color(Palette.SHADOW_INK, 0.0)
	for h in cells:
		if not _is_land(h):
			continue
		var c := Hex.to_pixel(h)
		for i in [0, 4, 5]:
			if _is_land(h + Hex.DIRS[i]):
				continue
			var e := Hex.edge(c, i, Hex.SIZE)
			var drop := Vector2(0, ISLAND_EDGE) if i != 0 else Vector2.ZERO
			var s := _SHADOW * 7.0
			_c.draw_polygon(PackedVector2Array([e[0] + drop, e[1] + drop, e[1] + drop + s, e[0] + drop + s]), PackedColorArray([dark_col, dark_col, clear, clear]))
	var earth := lamp(Palette.EARTH_EDGE)
	var foot := earth.darkened(0.35)
	var farms := {}
	for h in env.get("farms", []):
		farms[h] = true
	for h in cells:
		var t: String = tiles[h]
		var def: Dictionary = Defs.TERRAIN[t]
		if def["water"]:
			continue
		var e := elev(t)
		var base := Hex.to_pixel(h)
		var c := base - Vector2(0, e)
		var top := Hex.corners(c, Hex.SIZE + 0.5)
		var bot := Hex.corners(base, Hex.SIZE + 0.5)
		var dv := Vector2(0, ISLAND_EDGE)
		_c.draw_polygon(PackedVector2Array([bot[1], bot[2], bot[3], bot[3] + dv, bot[2] + dv, bot[1] + dv]), PackedColorArray([earth, earth, earth, foot, foot, foot]))
		var ink := lamp(def["color"]).lightened((_hash(h, 1) - 0.5) * 0.07)
		if e > 0.0:
			_c.draw_colored_polygon(PackedVector2Array([top[1], top[2], top[3], bot[3], bot[2], bot[1]]), ink.darkened(0.5))
			var cols := PackedColorArray()
			for p in top:
				var k := clampf((p - c).dot(-_LAMP) / (Hex.SIZE * 0.9), -1.0, 1.0)
				cols.append(ink.lerp(Color.WHITE, 0.1 * -k) if k < 0.0 else ink.lerp(Color.BLACK, 0.12 * k))
			_c.draw_polygon(top, cols)
		else:
			_c.draw_colored_polygon(top, ink)
		if farms.has(h) and not occupied.has(h):
			_fields(h, c, ink)
		else:
			_symbols(h, t, c, ink)
	var bone := lamp(Palette.BONE)
	for h in cells:
		if not _is_land(h):
			continue
		var c := top_center(tiles, h)
		for i in 6:
			var nb: Vector2i = h + Hex.DIRS[i]
			if tiles.has(nb) and not _is_land(nb):
				var e := Hex.edge(c, i, Hex.SIZE + 0.5)
				_c.draw_line(e[0], e[1], bone, 2.0, true)


# --------------------------------------------------------------------------------------------
# Printed symbols
# --------------------------------------------------------------------------------------------

## A small round mark: an n-sided polygon, cheaper than a circle.
func _blob(p: Vector2, r: float, col: Color, n := 7) -> void:
	var pts := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		pts.append(p + Vector2(cos(a), sin(a)) * r)
	_c.draw_colored_polygon(pts, col)


func _symbols(h: Vector2i, t: String, c: Vector2, ink: Color) -> void:
	match t:
		"forest":
			# Rows of small round crowns, each with a lit edge toward the lamp.
			var lit := ink.lightened(0.16)
			var crown := ink.darkened(0.3)
			var rows := [[-10.0, [-9.0, 0.0, 9.0]], [0.0, [-13.5, -4.5, 4.5, 13.5]], [10.0, [-9.0, 0.0, 9.0]]]
			for row in rows:
				for x in row[1]:
					var k := int(x * 3.0 + row[0] * 7.0) + 100
					var p := c + Vector2(x, row[0]) + Vector2((_hash(h, k) - 0.5) * 2.4, (_hash(h, k + 1) - 0.5) * 2.0)
					var r := 3.3 + _hash(h, k + 2) * 0.8
					_blob(p - Vector2(0.7, 0.7), r, lit)
					_blob(p + Vector2(0.25, 0.25), r - 0.3, crown)
		"hills":
			# Pairs of arcs, each with a lit left side.
			var line := ink.darkened(0.38)
			var lit := ink.lightened(0.2)
			for spot in [Vector2(-9, -3), Vector2(7, 8)]:
				var p: Vector2 = c + spot + Vector2((_hash(h, 7) - 0.5) * 3.0, 0)
				for b in 2:
					var q := p + Vector2(b * 9.0, 0)
					var rx := 5.0 - b
					var arc := PackedVector2Array()
					for j in 6:
						var a := PI + PI * j / 5.0
						arc.append(q + Vector2(cos(a) * rx, sin(a) * rx * 0.62))
					_c.draw_polyline(arc, line, 1.3, true)
					var lit_arc := PackedVector2Array()
					for j in 3:
						var a := PI + PI * 0.5 * j / 2.0
						lit_arc.append(q + Vector2(cos(a) * rx, sin(a) * rx * 0.62) + Vector2(-0.6, -0.9))
					_c.draw_polyline(lit_arc, lit, 1.0, true)
		"mountain":
			# Peaks with a lit face, a shaded face and hatching on the shade.
			for pk in [[Vector2(-5, 4), 1.0], [Vector2(9, 8), 0.7]]:
				var base: Vector2 = c + pk[0]
				var s: float = pk[1]
				var apex := base + Vector2(0, -15) * s
				var l := base + Vector2(-10, 0) * s
				var r := base + Vector2(10, 0) * s
				_c.draw_colored_polygon(PackedVector2Array([l, apex, base]), ink.lightened(0.22))
				_c.draw_colored_polygon(PackedVector2Array([base, apex, r]), ink.darkened(0.2))
				var hatch := ink.darkened(0.45)
				for k in 3:
					var q := apex.lerp(r, 0.3 + 0.25 * k)
					_c.draw_line(q, Vector2(q.x, base.y), hatch, 0.8, true)
				_c.draw_polyline(PackedVector2Array([l, apex, r]), ink.darkened(0.5), 1.0, true)
		"town":
			# Roof blocks, each with its front wall.
			var roof := ink.lightened(0.28)
			var wall := ink.darkened(0.35)
			for gy in 3:
				for gx in 3:
					if _hash(h, gx * 5 + gy * 11 + 200) < 0.2:
						continue
					var p := c + Vector2(-13.0 + gx * 9.5, -10.0 + gy * 8.5) + Vector2((_hash(h, gx + gy * 3 + 210) - 0.5) * 2.0, 0)
					var w := 5.5 + _hash(h, gx + gy * 3 + 220) * 2.0
					_c.draw_rect(Rect2(p + Vector2(0, 3.6), Vector2(w, 1.4)), wall)
					_c.draw_rect(Rect2(p, Vector2(w, 3.6)), roof)
		"mainland":
			# A built-up coast across the strait, seen from far off.
			var roof := ink.lightened(0.12)
			for k in 3:
				var p := c + Vector2((_hash(h, k * 5) - 0.5) * 36.0, (_hash(h, k * 5 + 2) - 0.5) * 26.0)
				_c.draw_rect(Rect2(p, Vector2(5.0, 3.0)), roof)


## Fields: strips in two shades of the ink.
func _fields(h: Vector2i, c: Vector2, ink: Color) -> void:
	var rot := (_hash(h, 3) - 0.5) * 0.5
	var shades := [ink.lightened(0.08), ink.darkened(0.08)]
	for gy in 2:
		for gx in 3:
			var p := c + Vector2(-13.0 + gx * 13.0, -6.0 + gy * 12.0).rotated(rot)
			var q := PackedVector2Array()
			for v in [Vector2(-5.6, -4.8), Vector2(5.6, -4.8), Vector2(5.6, 4.8), Vector2(-5.6, 4.8)]:
				q.append(p + v.rotated(rot))
			_c.draw_colored_polygon(q, shades[(gx + gy + h.x) % 2])


## Works standing in the water: fish farms (net pens) and the wind farm's turbines.
func _waterworks() -> void:
	var pen := lamp(Color(Palette.BONE, 0.55))
	var walk := lamp(Color(Palette.BONE, 0.4))
	for h in env.get("fishfarms", []):
		var c := Hex.to_pixel(h)
		_c.draw_line(c + Vector2(-9, -7), c + Vector2(9, 7), walk, 1.0, true)
		_c.draw_line(c + Vector2(7, -8), c + Vector2(-7, 8), walk, 1.0, true)
		for s in [Vector2(-9, -7), Vector2(7, -8), Vector2(-7, 8), Vector2(9, 7)]:
			var ring := PackedVector2Array()
			for k in 11:
				var a := TAU * k / 10.0
				ring.append(c + s + Vector2(cos(a), sin(a)) * 4.5)
			_c.draw_polyline(ring, pen, 1.0, true)
	var tower := lamp(Color(Palette.BONE, 0.6))
	for h in env.get("windfarm", []):
		for p in turbine_spots(h):
			_blob(p, 1.3, tower, 6)
			_c.draw_line(p, p + Vector2(0, -11), tower, 0.8, true)
			for b in 3:
				var hub: Vector2 = p + Vector2(0, -11)
				_c.draw_line(hub, hub + Vector2.RIGHT.rotated(-PI / 2 + b * TAU / 3.0) * 5.0, tower, 0.8, true)


static func turbine_spots(h: Vector2i) -> Array:
	var c := Hex.to_pixel(h)
	return [c + Vector2(-13, -6), c + Vector2(9, -11), c + Vector2(2, 12)]


static func lighthouse_point(p_tiles: Dictionary, h: Vector2i) -> Vector2:
	var c := top_center(p_tiles, h)
	for i in 6:
		var nb: Vector2i = h + Hex.DIRS[i]
		if p_tiles.has(nb) and Defs.TERRAIN[p_tiles[nb]]["water"]:
			return c + Vector2.RIGHT.rotated(-PI / 3.0 * i) * 14.0
	return c


func _road(path: Array) -> void:
	if path.size() < 2:
		return
	var col := lamp(Color(Palette.ROAD, 0.62))
	var casing := lamp(Color(Palette.INK, 0.7))
	for i in range(path.size() - 1):
		var a := top_center(tiles, path[i])
		var b := top_center(tiles, path[i + 1])
		if _is_water(path[i]) or _is_water(path[i + 1]):
			# A bridge: the road between two dark casing lines.
			var n := (b - a).normalized().orthogonal()
			_c.draw_line(a + n * 2.6, b + n * 2.6, casing, 1.0, true)
			_c.draw_line(a - n * 2.6, b - n * 2.6, casing, 1.0, true)
		_c.draw_line(a, b, col, 2.2, true)


## Settlements, coastal defences and landmarks, as printed symbols.
func _settlements() -> void:
	var bone := lamp(Palette.BONE)
	var ink := lamp(Color(Palette.INK, 0.55))
	var shade := Color(Palette.SHADOW_INK, 0.35)
	for h in env.get("obstacles", []):
		if occupied.has(h):
			continue
		var c := top_center(tiles, h)
		for i in [0, 1, 5]:
			var nb: Vector2i = h + Hex.DIRS[i]
			if not tiles.has(nb) or not _is_water(nb):
				continue
			var e := Hex.edge(c, i, Hex.SIZE - 7.0)
			for k in 4:
				var p: Vector2 = e[0].lerp(e[1], (k + 0.5) / 4.0)
				_c.draw_line(p + Vector2(-2.2, -2.2), p + Vector2(2.2, 2.2), ink, 1.0, true)
				_c.draw_line(p + Vector2(-2.2, 2.2), p + Vector2(2.2, -2.2), ink, 1.0, true)
		if _hash(h, 61) < 0.5:
			_c.draw_rect(Rect2(c + Vector2(-7, 2), Vector2(5, 4)), ink)
	for h in env.get("villages", []):
		if occupied.has(h):
			continue
		var c := top_center(tiles, h)
		for p in _house_spots(h, c):
			_c.draw_rect(Rect2(p + Vector2(-1.0, -0.8), Vector2(3.2, 2.8)), shade)
			_c.draw_rect(Rect2(p - Vector2(1.6, 1.4), Vector2(3.2, 2.8)), bone)
	var temple: Vector2i = env.get("temple", Hex.INVALID)
	if temple != Hex.INVALID and not occupied.has(temple):
		var tc := top_center(tiles, temple) + Vector2(0, 4)
		_c.draw_rect(Rect2(tc + Vector2(-3, -3), Vector2(6, 5)), bone)
		_c.draw_colored_polygon(PackedVector2Array([tc + Vector2(-5, -3), tc + Vector2(0, -7.5), tc + Vector2(5, -3)]), bone)
	var lh: Vector2i = env.get("lighthouse", Hex.INVALID)
	if lh != Hex.INVALID and not occupied.has(lh):
		var lc := lighthouse_point(tiles, lh)
		_c.draw_colored_polygon(PackedVector2Array([lc + Vector2(-2.4, 2), lc + Vector2(2.4, 2), lc + Vector2(1.4, -16), lc + Vector2(-1.4, -16)]), bone)
		_c.draw_rect(Rect2(lc + Vector2(-2.0, -10), Vector2(4.0, 2.0)), ink)
		_c.draw_rect(Rect2(lc + Vector2(-1.8, -19), Vector2(3.6, 3.0)), ink)
	var mast := lamp(Color(Palette.BONE, 0.75))
	for h in env.get("masts", []):
		if occupied.has(h):
			continue
		var p := top_center(tiles, h) + Vector2(10, 2)
		_c.draw_line(p, p + Vector2(0, -18), mast, 1.0, true)
		_c.draw_line(p + Vector2(-2.5, 0), p + Vector2(0, -6), mast, 0.8, true)
		_c.draw_line(p + Vector2(2.5, 0), p + Vector2(0, -6), mast, 0.8, true)
		_c.draw_line(p + Vector2(-1.8, -12), p + Vector2(1.8, -12), mast, 0.8, true)


func _house_spots(h: Vector2i, c: Vector2) -> Array:
	var spots := [Vector2(-12, -6), Vector2(2, -10), Vector2(13, -3), Vector2(-6, 6), Vector2(9, 9), Vector2(-16, 9)]
	var out: Array = []
	for k in 4 + int(_hash(h, 11) * 3.0):
		out.append(c + spots[k] + Vector2((_hash(h, k + 20) - 0.5) * 4.0, (_hash(h, k + 30) - 0.5) * 3.0))
	return out


## The hex grid (ink on land, a faint light line at sea), each edge once, and four-digit hex numbers.
func _grid() -> void:
	var font: Font = UITheme.font_numbers if UITheme.font_numbers != null else ThemeDB.fallback_font
	var land_line := lamp(Color(Palette.INK, 0.22))
	var sea_line := lamp(Color(Palette.SWELL, 0.07))
	var land_num := lamp(Color(Palette.INK, 0.42))
	var sea_num := lamp(Color(Palette.SWELL, 0.22))
	for h in cells:
		var water := _is_water(h)
		for i in 6:
			var nb: Vector2i = h + Hex.DIRS[i]
			var inside := tiles.has(nb)
			if inside and i > 2:
				continue
			if (not inside or _is_water(nb)) != water:
				continue   # the coastline marks it
			var e: PackedVector2Array
			if inside and elev(tiles[nb]) > elev(tiles[h]):
				e = Hex.edge(top_center(tiles, nb), (i + 3) % 6, Hex.SIZE)
			else:
				e = Hex.edge(top_center(tiles, h), i, Hex.SIZE)
			_c.draw_line(e[0], e[1], sea_line if water else land_line, 1.0, true)
		var off := Hex.axial_to_offset(h)
		var txt := "%02d%02d" % [off.x + 1, off.y + 1]
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		_c.draw_string(font, top_center(tiles, h) + Vector2(-w * 0.5, -Hex.SIZE * 0.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, sea_num if water else land_num)


## The campaign map's median line: a bone dashed line.
func _median() -> void:
	var median: Array = env.get("median", [])
	if median.size() != 2:
		return
	var a: Vector2 = median[0]
	var b: Vector2 = median[1]
	var col := lamp(Color(Palette.BONE, 0.5))
	var n := int(a.distance_to(b) / 9.0)
	for i in n:
		if i % 2 == 0:
			_c.draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), col, 1.6, true)


## How a kind of name is printed on the board: its size, its ink (with alpha), whether it is
## letterspaced, and the keyline under it (alpha 0: none).
static func label_style(kind: String) -> Dictionary:
	var out := {"size": 13, "col": Color(Palette.BONE, 0.85), "spaced": false, "keyline": Color(Palette.SHADOW_INK, 0.75)}
	match kind:
		"sea":
			out.merge({"size": 15, "col": Color(Palette.SWELL, 0.95), "spaced": true}, true)
		"mainland":
			out.merge({"size": 15, "col": Color(Palette.BONE, 0.8), "spaced": true}, true)
		"mainland_city":
			out.merge({"size": 12, "col": Color(Palette.BONE, 0.8)}, true)
		"island":
			out.merge({"size": 12, "col": Color(Palette.BONE, 0.9), "spaced": true}, true)
		"line":
			out.merge({"size": 11, "col": Color(Palette.BONE, 0.8)}, true)
	return out


## Names, in letterspaced Barlow Condensed.
func _label(text: String, p: Vector2, kind: String) -> void:
	var font: Font = UITheme.font_label if UITheme.font_label != null else ThemeDB.fallback_font
	var st := label_style(kind)
	var size: int = st["size"]
	if st["spaced"]:
		text = " ".join(text.split(""))
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := p - Vector2(w * 0.5, 0)
	var keyline: Color = st["keyline"]
	if keyline.a > 0.0:
		_c.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, KEYLINE, lamp(keyline))
	_c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, lamp(st["col"]))


## After dark the towns' and villages' lamps glow as small warm points (they are light, so the lamp
## over the board does not dim them).
func _lamps() -> void:
	var k := clampf(dark / 0.25, 0.0, 1.0)
	var glow := Color(Palette.AMBER, 0.16 * k)
	var point := Color(Palette.AMBER, 0.9 * k)
	for h in cells:
		var t: String = tiles[h]
		var spots: Array = []
		if t == "town" or t == "mainland":
			var c := top_center(tiles, h)
			for j in (5 if t == "town" else 2):
				spots.append(c + Vector2((_hash(h, j * 3 + 300) - 0.5) * 34.0, (_hash(h, j * 3 + 301) - 0.5) * 24.0))
		elif _village_set.has(h) and not occupied.has(h):
			var houses := _house_spots(h, top_center(tiles, h))
			spots = houses.slice(0, 3)
		for p in spots:
			_blob(p, 3.2, glow, 8)
			_blob(p, 0.9, point, 6)
