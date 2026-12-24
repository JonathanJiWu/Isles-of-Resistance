class_name Glyphs
extends RefCounted
## One glyph for every kind the board shows (the Command Table's symbol language): drawn in one colour
## in a 24-unit box, strokes about 2 units wide with round ends, pointing up at rotation 0. The same
## glyph appears on a piece on the board and on every key, panel, card and the player aid. A supplied
## glyph (the icon slots, see Art.icon_key) replaces the drawing, tinted the same colour.

const KINDS := {
	"structure": ["capital", "city", "foundry", "power", "cable", "flak", "radar", "harbor", "lab", "airbase", "sam",
		"bunker", "decoy", "missile", "laser", "ewar"],
	"unit": ["interceptor", "frigate", "droneboat", "recon", "strike"],
	"enemy": ["drone", "decoy", "kitefang", "fighter", "jammer", "aew", "bomber", "missile", "stealth", "gunship"],
	"ship": ["carrier", "landing", "civil"],
	"marker": ["damaged", "setup", "empty", "unknown"],
}
## The icon folder each glyph mode reads supplied art from (see Art.icon_key).
const ART_MODE := {"structure": "structure", "unit": "unit", "enemy": "aircraft", "ship": "carrier"}

# Shapes shared by several glyphs, in the 24-unit box.
const JET := [Vector2(0, -9), Vector2(1.6, -3), Vector2(8, 2), Vector2(8, 3.6), Vector2(1.6, 1.6), Vector2(1, 5), Vector2(3.6, 7),
	Vector2(3.6, 8), Vector2(0, 7.2), Vector2(-3.6, 8), Vector2(-3.6, 7), Vector2(-1, 5), Vector2(-1.6, 1.6), Vector2(-8, 3.6),
	Vector2(-8, 2), Vector2(-1.6, -3)]
const BOMBER := [Vector2(0, -10), Vector2(1.7, -4), Vector2(10.5, 1.2), Vector2(10.5, 3.2), Vector2(1.7, 0.8), Vector2(1.2, 6),
	Vector2(4.6, 8.6), Vector2(4.6, 9.6), Vector2(0, 8.7), Vector2(-4.6, 9.6), Vector2(-4.6, 8.6), Vector2(-1.2, 6),
	Vector2(-1.7, 0.8), Vector2(-10.5, 3.2), Vector2(-10.5, 1.2), Vector2(-1.7, -4)]
const DRONE := [Vector2(0, -8), Vector2(7.5, 6.5), Vector2(0, 3.2), Vector2(-7.5, 6.5)]
const MISSILE := [Vector2(0, -10), Vector2(2.2, -6), Vector2(2.2, 6), Vector2(4.6, 9.5), Vector2(-4.6, 9.5), Vector2(-2.2, 6),
	Vector2(-2.2, -6)]
const SAM := [Vector2(0, -11), Vector2(3, -6), Vector2(3, 5), Vector2(-3, 5), Vector2(-3, -6)]


static func has(mode: String, kind: String) -> bool:
	return KINDS.has(mode) and (KINDS[mode] as Array).has(kind)


## The supplied glyph for this kind, or "" when the game draws its own.
static func art_key(mode: String, kind: String) -> String:
	if not ART_MODE.has(mode):
		return ""
	return Art.icon_key(ART_MODE[mode], kind)


## Draws the glyph of `kind` centred on `c`, `size` pixels across (the 24-unit box), in `col`,
## turned by `rot` radians.
static func draw(ci, mode: String, kind: String, c: Vector2, size: float, col: Color, rot := 0.0) -> void:
	var key := art_key(mode, kind)
	if key != "":
		# A supplied glyph's 24-unit box (its 32-unit canvas less the margin) fills `size`.
		Art.draw(ci, key, c, rot, size / 24.0, col)
		return
	var k := size / 24.0
	var g := _Pen.new(ci, Transform2D(rot, Vector2(k, k), 0.0, c), k, col)
	match mode:
		"structure":
			_structure(g, kind)
		"unit":
			_unit(g, kind)
		"enemy":
			_enemy(g, kind)
		"ship":
			_ship(g, kind)
		"marker":
			_marker(g, kind)


## Draws in the glyph's own units: points, widths and radii are scaled and turned with it.
class _Pen:
	var ci
	var xf: Transform2D
	var k: float
	var col: Color

	func _init(p_ci, p_xf: Transform2D, p_k: float, p_col: Color) -> void:
		ci = p_ci
		xf = p_xf
		k = p_k
		col = p_col

	func p(u: Vector2) -> Vector2:
		return xf * u

	func line(a: Vector2, b: Vector2, w := 2.0) -> void:
		var pa := p(a)
		var pb := p(b)
		ci.draw_line(pa, pb, col, w * k, true)
		ci.draw_circle(pa, w * k * 0.5, col, true, -1.0, true)
		ci.draw_circle(pb, w * k * 0.5, col, true, -1.0, true)

	func path(pts: Array, w := 2.0, closed := false) -> void:
		var out := PackedVector2Array()
		for u in pts:
			out.append(p(u))
		if closed:
			out.append(out[0])
		ci.draw_polyline(out, col, w * k, true)
		if not closed:
			ci.draw_circle(out[0], w * k * 0.5, col, true, -1.0, true)
			ci.draw_circle(out[out.size() - 1], w * k * 0.5, col, true, -1.0, true)

	func fill(pts: Array) -> void:
		var out := PackedVector2Array()
		for u in pts:
			out.append(p(u))
		ci.draw_colored_polygon(out, col)
		out.append(out[0])
		ci.draw_polyline(out, col, 1.0, true)

	func rect(a: Vector2, b: Vector2) -> void:
		fill([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])

	func dot(u: Vector2, r: float) -> void:
		ci.draw_circle(p(u), r * k, col, true, -1.0, true)

	func ring(u: Vector2, r: float, w := 2.0) -> void:
		ci.draw_arc(p(u), r * k, 0.0, TAU, maxi(16, int(r * k * 2.0)), col, w * k, true)

	## An arc from angle a0 to a1 (radians, 0 = right, PI/2 = down in the glyph's own frame).
	func arc(u: Vector2, r: float, a0: float, a1: float, w := 2.0) -> void:
		var pts: Array = []
		var n := maxi(8, int(absf(a1 - a0) * r * 0.8))
		for i in n + 1:
			var a := lerpf(a0, a1, float(i) / n)
			pts.append(u + Vector2(cos(a), sin(a)) * r)
		path(pts, w)

	## A filled sector (part of a disc) from angle a0 to a1.
	func sector(u: Vector2, r: float, a0: float, a1: float) -> void:
		var pts: Array = []
		var n := maxi(8, int(absf(a1 - a0) * r * 0.8))
		for i in n + 1:
			var a := lerpf(a0, a1, float(i) / n)
			pts.append(u + Vector2(cos(a), sin(a)) * r)
		fill(pts)

	func shape(pts: Array, at := Vector2.ZERO, s := 1.0) -> void:
		var out: Array = []
		for u in pts:
			out.append(at + (u as Vector2) * s)
		fill(out)

	func zigzag(at: Vector2, flip: float) -> void:
		path([at + Vector2(0, -3), at + Vector2(2 * flip, -1), at + Vector2(-0.5 * flip, 1), at + Vector2(1.5 * flip, 3)], 1.6)


static func _structure(g: _Pen, kind: String) -> void:
	match kind:
		"capital":
			g.sector(Vector2(0, -2), 7.0, PI, TAU)
			g.line(Vector2(0, -9), Vector2(0, -10.6), 1.8)
			g.line(Vector2(-9, 0), Vector2(9, 0))
			for x in [-6.5, -2.2, 2.2, 6.5]:
				g.line(Vector2(x, 2), Vector2(x, 7))
			g.line(Vector2(-10, 9.5), Vector2(10, 9.5))
		"city":
			g.rect(Vector2(-9.5, -1), Vector2(-4.5, 9))
			g.rect(Vector2(-2.6, -9.5), Vector2(2.6, 9))
			g.rect(Vector2(4.5, -5), Vector2(9.5, 9))
			g.line(Vector2(-10.5, 10.4), Vector2(10.5, 10.4), 1.6)
		"foundry":
			g.path([Vector2(-7, -7), Vector2(7, -7), Vector2(7, 7), Vector2(-7, 7)], 2.2, true)
			g.rect(Vector2(-3, -3), Vector2(3, 3))
			for o in [-4.0, 0.0, 4.0]:
				g.line(Vector2(o, -7), Vector2(o, -10.4), 1.7)
				g.line(Vector2(o, 7), Vector2(o, 10.4), 1.7)
				g.line(Vector2(-7, o), Vector2(-10.4, o), 1.7)
				g.line(Vector2(7, o), Vector2(10.4, o), 1.7)
		"power":
			g.fill([Vector2(2.5, -11), Vector2(-6, 2), Vector2(-0.8, 2), Vector2(-3, 11), Vector2(6.5, -2.5), Vector2(1, -2.5)])
		"cable":
			g.rect(Vector2(-4, -6.5), Vector2(4, 0.5))
			g.line(Vector2(-2, -6.5), Vector2(-2, -10.2), 1.8)
			g.line(Vector2(2, -6.5), Vector2(2, -10.2), 1.8)
			g.line(Vector2(0, 0.5), Vector2(0, 5), 1.8)
			var wave: Array = []
			for i in 9:
				wave.append(Vector2(-10 + 2.5 * i, 7.5 + 1.8 * sin(i * PI * 0.5)))
			g.path(wave, 1.8)
		"flak":
			g.line(Vector2(-9, 7), Vector2(3, -5), 2.6)
			g.line(Vector2(-4, 9), Vector2(8, -3), 2.6)
			g.line(Vector2(-10, 10.3), Vector2(1, 10.3))
			for i in 6:
				var a := i * PI / 3.0
				g.line(Vector2(6, -8) + Vector2(cos(a), sin(a)) * 1.8, Vector2(6, -8) + Vector2(cos(a), sin(a)) * 3.8, 1.5)
		"radar":
			g.sector(Vector2(-1, 1), 8.5, PI * 0.25, PI * 1.25)
			g.line(Vector2(-1, 1), Vector2(4, -4), 2.0)
			g.dot(Vector2(4.6, -4.6), 1.7)
			g.arc(Vector2(4.6, -4.6), 3.2, -PI * 0.5, 0.0, 1.7)
			g.arc(Vector2(4.6, -4.6), 5.8, -PI * 0.5, 0.0, 1.7)
			g.line(Vector2(-3, 6), Vector2(-5, 10), 2.0)
			g.line(Vector2(-9, 10.3), Vector2(-1, 10.3), 2.0)
		"harbor":
			g.ring(Vector2(0, -8), 2.4, 1.8)
			g.line(Vector2(0, -5.6), Vector2(0, 9))
			g.line(Vector2(-5, -3), Vector2(5, -3))
			g.arc(Vector2(0, 1), 8.0, 0.0, PI)
			g.line(Vector2(-8, 1), Vector2(-9.6, 3.4))
			g.line(Vector2(8, 1), Vector2(9.6, 3.4))
		"lab":
			g.path([Vector2(-2.4, -10), Vector2(-2.4, -4), Vector2(-8, 6.5), Vector2(-6, 9), Vector2(6, 9), Vector2(8, 6.5),
				Vector2(2.4, -4), Vector2(2.4, -10)], 2.0)
			g.line(Vector2(-3.5, -10), Vector2(3.5, -10))
			g.fill([Vector2(-6.2, 4), Vector2(6.2, 4), Vector2(7.4, 7), Vector2(-7.4, 7)])
		"airbase":
			g.shape(JET, Vector2(0, -2), 1.05)
			for x in [-10.0, -5.0, 0.0, 5.0]:
				g.line(Vector2(x, 10.2), Vector2(x + 2.8, 10.2), 2.0)
		"sam":
			g.fill(SAM)
			g.fill([Vector2(-3, 1), Vector2(-7, 7), Vector2(-3, 6)])
			g.fill([Vector2(3, 1), Vector2(7, 7), Vector2(3, 6)])
			g.path([Vector2(-2, 8), Vector2(0, 11), Vector2(2, 8)], 1.6)
		"bunker":
			g.arc(Vector2(0, 5), 8.0, PI, TAU, 2.2)
			g.line(Vector2(-10.5, 5), Vector2(10.5, 5))
			g.sector(Vector2(0, 5), 3.6, PI, TAU)
			g.line(Vector2(-10.5, 9.5), Vector2(10.5, 9.5), 1.6)
		"decoy":
			var sq := [Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]
			for i in 4:
				var a: Vector2 = sq[i]
				var b: Vector2 = sq[(i + 1) % 4]
				for j in 3:
					g.line(a.lerp(b, j / 3.0 + 0.04), a.lerp(b, j / 3.0 + 0.22), 1.8)
			g.dot(Vector2.ZERO, 2.4)
		"missile":
			g.shape(SAM, Vector2(-4.5, 0.5), 0.85)
			g.shape(SAM, Vector2(4.5, 0.5), 0.85)
			g.line(Vector2(-9.5, 9.5), Vector2(9.5, 9.5))
		"laser":
			g.dot(Vector2(-5, 5), 4.2)
			g.line(Vector2(-5, 5), Vector2(8, -8), 1.6)
			for i in 4:
				var a := i * PI / 2.0 + PI / 4.0
				g.line(Vector2(8, -8) + Vector2(cos(a), sin(a)) * 1.4, Vector2(8, -8) + Vector2(cos(a), sin(a)) * 3.2, 1.4)
			g.line(Vector2(-10, 10.2), Vector2(0, 10.2))
		"ewar":
			g.line(Vector2(0, 10.5), Vector2(0, -2), 2.2)
			g.dot(Vector2(0, -3.5), 2.2)
			g.zigzag(Vector2(-5.5, -6), -1.0)
			g.zigzag(Vector2(5.5, -6), 1.0)
			g.line(Vector2(-4, 10.5), Vector2(4, 10.5), 1.8)


static func _unit(g: _Pen, kind: String) -> void:
	match kind:
		"interceptor":
			g.shape(JET, Vector2(0, 0.5), 1.2)
		"frigate":
			g.fill([Vector2(0, -11), Vector2(3.4, -7.5), Vector2(3.4, 9.5), Vector2(-3.4, 9.5), Vector2(-3.4, -7.5)])
			g.line(Vector2(-7, -1.5), Vector2(7, -1.5), 1.8)
		"droneboat":
			g.fill([Vector2(0, -8), Vector2(2.6, -5), Vector2(2.6, 4), Vector2(-2.6, 4), Vector2(-2.6, -5)])
			g.line(Vector2(-1.6, 5.5), Vector2(-5.5, 10.5), 1.6)
			g.line(Vector2(1.6, 5.5), Vector2(5.5, 10.5), 1.6)
		"recon":
			g.arc(Vector2(0, 7), 11.0, -PI * 0.82, -PI * 0.18, 2.0)
			g.arc(Vector2(0, -7), 11.0, PI * 0.18, PI * 0.82, 2.0)
			g.dot(Vector2.ZERO, 3.2)
		"strike":
			g.fill([Vector2(-3, -10.5), Vector2(3, -10.5), Vector2(3, 1.5), Vector2(8, 1.5), Vector2(0, 10.8), Vector2(-8, 1.5), Vector2(-3, 1.5)])


static func _enemy(g: _Pen, kind: String) -> void:
	match kind:
		"drone":
			g.shape(DRONE, Vector2(0, 0.5), 1.25)
		"decoy":
			var pts: Array = []
			for u in DRONE:
				pts.append((u as Vector2) * 1.2 + Vector2(0, 0.5))
			g.path(pts, 1.8, true)
		"kitefang":
			g.fill([Vector2(0, -10.5), Vector2(2.4, 1), Vector2(9, 6), Vector2(9, 8), Vector2(0, 5), Vector2(-9, 8), Vector2(-9, 6), Vector2(-2.4, 1)])
		"fighter":
			g.shape(JET, Vector2(0, 0.5), 1.25)
		"jammer":
			g.shape(JET, Vector2(0, 1.5), 0.95)
			g.zigzag(Vector2(-9, -5), -1.0)
			g.zigzag(Vector2(9, -5), 1.0)
		"aew":
			g.shape(JET, Vector2(0, 1.5), 1.15)
			g.dot(Vector2(0, -0.5), 4.4)
		"bomber":
			g.fill(BOMBER)
		"missile":
			g.fill(MISSILE)
		"stealth":
			g.fill([Vector2(0, -8), Vector2(11, 4), Vector2(6, 6.5), Vector2(3, 4), Vector2(0, 6.5), Vector2(-3, 4), Vector2(-6, 6.5), Vector2(-11, 4)])
		"gunship":
			g.line(Vector2(-9.5, -9.5), Vector2(9.5, 9.5), 1.6)
			g.line(Vector2(9.5, -9.5), Vector2(-9.5, 9.5), 1.6)
			g.dot(Vector2(0, -1), 4.0)
			g.line(Vector2(0, 2), Vector2(0, 10.5), 2.0)


static func _ship(g: _Pen, kind: String) -> void:
	match kind:
		"carrier":
			g.fill([Vector2(0, -11), Vector2(3.6, -8), Vector2(3.6, 10.5), Vector2(-3.6, 10.5), Vector2(-3.6, -8)])
			g.rect(Vector2(3.6, -2.5), Vector2(6.8, 3.5))
		"landing":
			g.fill([Vector2(-4, -5.5), Vector2(4, -5.5), Vector2(4, 10.5), Vector2(-4, 10.5)])
			g.path([Vector2(-3, -6.8), Vector2(-4.6, -10.6), Vector2(4.6, -10.6), Vector2(3, -6.8)], 1.6)
		"civil":
			g.path([Vector2(0, -11), Vector2(4.2, -8), Vector2(4.2, 10), Vector2(-4.2, 10), Vector2(-4.2, -8)], 1.6, true)
			for y in [-5.5, -0.5, 4.5]:
				g.rect(Vector2(-2.2, y - 1.8), Vector2(2.2, y + 1.8))


static func _marker(g: _Pen, kind: String) -> void:
	match kind:
		"damaged":
			g.fill([Vector2(-1.8, -10), Vector2(1.8, -10), Vector2(1.2, 3.5), Vector2(-1.2, 3.5)])
			g.dot(Vector2(0, 8), 2.1)
		"setup":
			g.line(Vector2(-7.5, 7.5), Vector2(3, -3), 2.6)
			g.arc(Vector2(5.5, -5.5), 3.4, PI * 0.25, PI * 1.75, 2.2)
		"empty":
			g.path([Vector2(-4, -10), Vector2(4, -10), Vector2(4, 10), Vector2(-4, 10)], 1.8, true)
			g.line(Vector2(-7.5, 9), Vector2(7.5, -9), 2.0)
		"unknown":
			g.arc(Vector2(0, -4), 5.0, PI, PI * 2.5, 2.2)
			g.line(Vector2(0, 1), Vector2(0, 3.5), 2.2)
			g.dot(Vector2(0, 8.2), 1.8)
