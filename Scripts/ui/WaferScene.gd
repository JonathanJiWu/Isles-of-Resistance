class_name WaferScene
extends Control
## The title screen's picture, drawn in code from the approved concept: a dusk sky over a still sea,
## a silicon wafer rising behind the island like a moon (its die grid, a thin-film rim in the ramp
## and a specular highlight), the island's silhouette (a radar dome with its red light, the
## lighthouse and its beam, the city's towers, the foundry's prism roof), a four-jet formation
## drawing one spectral line, its reflection in the sea, and a fine grain.

## Where things sit, from the concept: the horizon and the wafer's centre as fractions of the
## height (and the width for x), its radius as a fraction of the height.
const HORIZON := 0.648
const WAFER_C := Vector2(0.703, 0.619)
const WAFER_R := 0.294


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	paint(self, size)


## Draws the scene `s` across into `ci` (a CanvasItem or a CanvasBatcher).
static func paint(ci, s: Vector2) -> void:
	var hy := s.y * HORIZON
	_sky(ci, s, hy)
	_stars(ci, s, hy)
	_wafer(ci, s, hy)
	_sea(ci, s, hy)
	_island(ci, s, hy)
	_jets(ci, s, hy)
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)])
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(p / 256.0)
	ci.draw_colored_polygon(pts, Color(1, 1, 1, 0.06), uvs, Pieces.grain_texture())


## The sky's colour `t` of the way down to the horizon, darker toward the left where the menu sits.
static func sky_color(t: float, xf := 1.0) -> Color:
	var stops: Array = Palette.DUSK_SKY
	var c: Color = stops[0][1]
	for i in range(1, stops.size()):
		if t <= stops[i][0]:
			var a: Array = stops[i - 1]
			var b: Array = stops[i]
			c = (a[1] as Color).lerp(b[1], clampf((t - a[0]) / maxf(b[0] - a[0], 0.0001), 0.0, 1.0))
			break
		c = stops[i][1]
	var left := clampf(1.0 - xf / 0.65, 0.0, 1.0) * t * t * 0.55
	return c.lerp(Palette.DUSK_TOP, left)


static func _sky(ci, s: Vector2, hy: float) -> void:
	var cols := 8
	var rows := 18
	for r in rows:
		var t0 := float(r) / rows
		var t1 := float(r + 1) / rows
		for k in cols:
			var x0 := s.x * k / cols
			var x1 := s.x * (k + 1) / cols
			ci.draw_polygon(PackedVector2Array([Vector2(x0, hy * t0), Vector2(x1, hy * t0), Vector2(x1, hy * t1), Vector2(x0, hy * t1)]),
				PackedColorArray([sky_color(t0, x0 / s.x), sky_color(t0, x1 / s.x), sky_color(t1, x1 / s.x), sky_color(t1, x0 / s.x)]))


static func _hash(i: int, k: int) -> float:
	var v := sin(float(i * 374761 + k * 668265)) * 43758.5453
	return v - floor(v)


static func _stars(ci, s: Vector2, hy: float) -> void:
	for i in 70:
		var p := Vector2(_hash(i, 1) * s.x, _hash(i, 2) * hy * 0.55)
		var r := 0.6 + _hash(i, 3) * 0.9
		ci.draw_rect(Rect2(p - Vector2(r, r) * 0.5, Vector2(r, r)), Color(Palette.BONE, 0.25 + 0.45 * _hash(i, 4)))


## The wafer's film colour `u` of the way across it (0 at its left edge, 1 at its right), a shade
## darker toward its crown (`v` 0 at the top, 1 at the bottom).
static func film(u: float, v := 0.6) -> Color:
	var f: Array = Palette.WAFER_FILM
	var x := clampf(u, 0.0, 1.0) * (f.size() - 1)
	var i := mini(int(x), f.size() - 2)
	return (f[i] as Color).lerp(f[i + 1], x - i).darkened(0.12 * (1.0 - clampf(v, 0.0, 1.0)))


static func _circle(c: Vector2, r: float, n := 72) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


static func _wafer(ci, s: Vector2, hy: float) -> void:
	var c := Vector2(s.x * WAFER_C.x, s.y * WAFER_C.y)
	var r := s.y * WAFER_R
	# The disc: the thin film in vertical bands across it, darker toward the crown.
	var strips := 40
	for k in strips:
		var x0 := c.x - r + 2.0 * r * k / strips
		var x1 := c.x - r + 2.0 * r * (k + 1) / strips
		var h0 := sqrt(maxf(r * r - pow(x0 - c.x, 2.0), 0.0))
		var h1 := sqrt(maxf(r * r - pow(x1 - c.x, 2.0), 0.0))
		var u0 := float(k) / strips
		var u1 := float(k + 1) / strips
		var t0 := c.y - h0
		var t1 := c.y - h1
		var b0 := c.y + h0
		var b1 := c.y + h1
		ci.draw_polygon(PackedVector2Array([Vector2(x0, t0), Vector2(x1, t1), Vector2(x1, b1), Vector2(x0, b0)]),
			PackedColorArray([film(u0, (t0 - c.y + r) / (2.0 * r)), film(u1, (t1 - c.y + r) / (2.0 * r)), film(u1, 1.0), film(u0, 1.0)]))
	var disc := _circle(c, r)
	# Dies catching the light differently: a scatter of cells, a shade lighter or darker.
	var cell := s.y * 0.024
	for k in 90:
		var gx := int((_hash(k, 21) - 0.5) * 2.0 * r / cell)
		var gy := int((_hash(k, 22) - 0.5) * 2.0 * r / cell)
		var q := c + Vector2(gx, gy) * cell
		if (q + Vector2(cell, cell) * 0.5).distance_to(c) > r - cell:
			continue
		var tint := film((q.x + cell * 0.5 - c.x + r) / (2.0 * r), (q.y - c.y + r) / (2.0 * r))
		tint = tint.lightened(0.16) if _hash(k, 23) > 0.5 else tint.darkened(0.14)
		tint.a = 0.3
		ci.draw_rect(Rect2(q, Vector2(cell, cell)), tint)
	# A soft specular highlight across the upper left.
	var band := PackedVector2Array([c + Vector2(-r * 1.2, -r * 0.2), c + Vector2(-r * 0.2, -r * 1.2), c + Vector2(r * 0.15, -r * 0.85), c + Vector2(-r * 0.85, r * 0.15)])
	for poly in Geometry2D.intersect_polygons(band, disc):
		ci.draw_colored_polygon(poly, Color(1, 1, 1, 0.035))
	# The die grid.
	var g := s.y * 0.024
	var lines := Color(1, 1, 1, 0.09)
	var steps := int(r / g)
	for k in range(-steps, steps + 1):
		var o := k * g
		var h := sqrt(maxf(r * r - o * o, 0.0))
		ci.draw_line(c + Vector2(o, -h), c + Vector2(o, h), lines, 1.0, true)
		ci.draw_line(c + Vector2(-h, o), c + Vector2(h, o), lines, 1.0, true)
	# The thin-film rim: the ramp, desaturated, round the edge.
	var n := 72
	var inner := r * 0.955
	var ramp: Array = Palette.RAMP
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var col := (ramp[int(float(k) / n * ramp.size() * 2.0) % ramp.size()] as Color).lerp(Palette.STEEL_SILVER, 0.5)
		col.a = 0.2
		ci.draw_polygon(PackedVector2Array([c + Vector2(cos(a0), sin(a0)) * inner, c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r, c + Vector2(cos(a1), sin(a1)) * inner]), PackedColorArray([col]))
	var rim := disc.duplicate()
	rim.append(rim[0])
	ci.draw_polyline(rim, Color(Palette.BONE, 0.3), 1.2, true)
	# The notch at its crown, cut back to the sky.
	var top := c + Vector2(0, -r)
	var nw := s.y * 0.009
	ci.draw_colored_polygon(PackedVector2Array([top + Vector2(-nw, -1.5), top + Vector2(nw, -1.5), top + Vector2(0, nw * 1.3)]), sky_color((top.y) / hy, top.x / s.x))


static func _sea(ci, s: Vector2, hy: float) -> void:
	var rows := 10
	for k in rows:
		var t0 := float(k) / rows
		var t1 := float(k + 1) / rows
		var y0 := hy + (s.y - hy) * t0
		var y1 := hy + (s.y - hy) * t1
		var c0 := (Palette.DUSK_SEA[0] as Color).lerp(Palette.DUSK_SEA[1], sqrt(t0))
		var c1 := (Palette.DUSK_SEA[0] as Color).lerp(Palette.DUSK_SEA[1], sqrt(t1))
		var l0 := c0.lerp(Palette.DUSK_SEA[1], 0.55)
		var l1 := c1.lerp(Palette.DUSK_SEA[1], 0.55)
		ci.draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(s.x, y0), Vector2(s.x, y1), Vector2(0, y1)]), PackedColorArray([l0, c0, c1, l1]))
	# The wafer's reflection, broken into the still water's streaks.
	var c := Vector2(s.x * WAFER_C.x, s.y * WAFER_C.y)
	var r := s.y * WAFER_R
	var mc := Vector2(c.x, hy * 2.0 - c.y)
	var y := hy + 4.0
	var i := 0
	while y < hy + (s.y - hy) * 0.62:
		var dy := y - mc.y
		if absf(dy) < r:
			var half := sqrt(r * r - dy * dy)
			var fade := 1.0 - (y - hy) / ((s.y - hy) * 0.62)
			var x := mc.x - half
			while x < mc.x + half:
				var w := 10.0 + _hash(i, 7) * 46.0
				if _hash(i, 8) > 0.38:
					var col := film((x - mc.x + r) / (2.0 * r), 1.0)
					col.a = 0.22 * fade
					ci.draw_rect(Rect2(x, y, minf(w, mc.x + half - x), 1.6), col)
				x += w + 4.0 + _hash(i, 9) * 14.0
				i += 1
		y += 5.0


## The island's top edge above the horizon at `x`.
static func ridge(s: Vector2, x: float) -> float:
	var u := x / s.x
	if u < 0.395:
		return 0.0
	var rise := clampf((u - 0.395) / 0.06, 0.0, 1.0)
	var h := 0.012 + 0.006 * sin(u * 31.0) + 0.004 * sin(u * 83.0 + 1.3) + 0.01 * exp(-pow((u - 0.70) / 0.09, 2.0))
	return s.y * h * rise


static func _island(ci, s: Vector2, hy: float) -> void:
	var land := Palette.DUSK_LAND
	var pts := PackedVector2Array([Vector2(s.x * 0.38, hy + 2.0)])
	var n := 90
	for k in n + 1:
		var x := s.x * (0.38 + 0.62 * k / n)
		pts.append(Vector2(x, hy - ridge(s, x)))
	pts.append(Vector2(s.x, hy + 2.0))
	ci.draw_colored_polygon(pts, land)
	var u := s.y / 1080.0
	# The radar dome, and the mast beside it with its red light.
	var dx := s.x * 0.565
	var dome := Vector2(dx, hy - ridge(s, dx) + 2.0)
	var half := PackedVector2Array()
	for k in 13:
		var a := PI + PI * k / 12.0
		half.append(dome + Vector2(cos(a), sin(a)) * 16.0 * u)
	ci.draw_colored_polygon(half, land)
	var mx := s.x * 0.548
	var mast := Vector2(mx, hy - ridge(s, mx))
	ci.draw_rect(Rect2(mast + Vector2(-1.2 * u, -58.0 * u), Vector2(2.4 * u, 58.0 * u)), land)
	_light(ci, mast + Vector2(0, -60.0 * u), Palette.SIGNAL_RED, u)
	# The lighthouse and its beam over the water to the west.
	var lx := s.x * 0.485
	var foot := Vector2(lx, hy - ridge(s, lx))
	var lamp := foot + Vector2(0, -46.0 * u)
	ci.draw_colored_polygon(PackedVector2Array([foot + Vector2(-4.0 * u, 1), foot + Vector2(4.0 * u, 1), lamp + Vector2(2.2 * u, 2), lamp + Vector2(-2.2 * u, 2)]), land)
	ci.draw_colored_polygon(PackedVector2Array([lamp, Vector2(s.x * 0.36, lamp.y - 34.0 * u), Vector2(s.x * 0.36, lamp.y + 30.0 * u)]), Color(Palette.BONE, 0.05))
	_light(ci, lamp, Palette.BONE, u)
	# The city's towers, their windows lit.
	var towers := [[0.792, 0.010, 62.0], [0.803, 0.008, 96.0], [0.812, 0.011, 72.0], [0.821, 0.007, 118.0], [0.829, 0.010, 84.0], [0.838, 0.008, 52.0], [0.846, 0.009, 40.0]]
	var tallest := Vector2.ZERO
	for t in towers:
		var tx: float = s.x * t[0]
		var tw: float = s.x * t[1]
		var th: float = t[2] * u
		var base := hy - ridge(s, tx) + 2.0
		ci.draw_rect(Rect2(tx - tw * 0.5, base - th, tw, th), land)
		if th > tallest.y:
			tallest = Vector2(tx, th)
		var row := 0
		var wy := base - th + 6.0 * u
		while wy < base - 4.0 * u:
			for col in 2:
				if _hash(int(tx) + row * 7, col) > 0.55:
					ci.draw_rect(Rect2(tx - tw * 0.25 + col * tw * 0.3, wy, 1.6 * u, 1.6 * u), Color(Palette.AMBER, 0.85) if _hash(row, col + int(tx)) > 0.3 else Color(Palette.BONE, 0.8))
			wy += 7.0 * u
			row += 1
	_light(ci, Vector2(tallest.x, hy - ridge(s, tallest.x) - tallest.y), Palette.SIGNAL_RED, u)
	# The foundry: three halls under a prism roof lit in the ramp.
	for k in 3:
		var fx := s.x * (0.888 + k * 0.016)
		var base2 := hy - ridge(s, fx) + 2.0
		var fw := s.x * 0.013
		ci.draw_rect(Rect2(fx - fw * 0.5, base2 - 16.0 * u, fw, 16.0 * u), land)
		var ramp: Array = Palette.RAMP
		for j in ramp.size():
			ci.draw_rect(Rect2(fx - fw * 0.5 + fw * j / ramp.size(), base2 - 18.0 * u, fw / ramp.size() + 0.4, 2.4 * u), ramp[j])
	# Lights along the shore, and their reflections.
	for k in 40:
		var x := s.x * (0.44 + _hash(k, 11) * 0.55)
		var p := Vector2(x, hy - ridge(s, x) * (0.2 + _hash(k, 12) * 0.6))
		var col := Color(Palette.AMBER, 0.85) if _hash(k, 13) > 0.4 else Color(Palette.BONE, 0.75)
		ci.draw_rect(Rect2(p - Vector2(0.9, 0.9) * u, Vector2(1.8, 1.8) * u), col)
		for j in 3:
			ci.draw_rect(Rect2(Vector2(p.x - 2.0 * u, hy + 8.0 + j * 9.0 + _hash(k, j) * 4.0), Vector2(4.0 * u, 1.2)), Color(col, 0.18 - j * 0.05))


static func _light(ci, p: Vector2, col: Color, u: float) -> void:
	ci.draw_circle(p, 6.0 * u, Color(col, 0.18))
	ci.draw_circle(p, 2.0 * u, col)


## The formation, and the spectral line it draws across the sky (and in the water).
static func _jets(ci, s: Vector2, hy: float) -> void:
	var u := s.y / 1080.0
	var a := Vector2(s.x * 0.455, s.y * 0.565)
	var ctrl := Vector2(s.x * 0.565, s.y * 0.462)
	var lead := Vector2(s.x * 0.633, s.y * 0.452)
	var ramp: Array = Palette.RAMP
	var n := 28
	var pts := PackedVector2Array()
	for k in n + 1:
		var t := float(k) / n
		pts.append(a.lerp(ctrl, t).lerp(ctrl.lerp(lead, t), t))
	for i in ramp.size():
		var off := (i - 2.5) * 1.7 * u
		for k in n:
			var d := (pts[k + 1] - pts[k]).normalized().orthogonal()
			var t := float(k) / n
			ci.draw_line(pts[k] + d * off, pts[k + 1] + d * off, Color(ramp[i], 0.85 * t), 1.5 * u, true)
			# The reflection, mirrored at the horizon and fainter.
			var m0 := Vector2(pts[k].x, hy * 2.0 - pts[k].y) + d * off
			var m1 := Vector2(pts[k + 1].x, hy * 2.0 - pts[k + 1].y) + d * off
			ci.draw_line(m0, m1, Color(ramp[i], 0.16 * t), 1.2 * u, true)
	var heading := (pts[n] - pts[n - 1]).angle()
	for off in [Vector2.ZERO, Vector2(-22, 10), Vector2(-14, 22), Vector2(-34, 24)]:
		var p: Vector2 = lead + (off as Vector2).rotated(heading + PI * 0.15) * u
		Glyphs.draw(ci, "unit", "interceptor", p, 22.0 * u, Palette.POSTER_WHITE, heading + PI * 0.5)
