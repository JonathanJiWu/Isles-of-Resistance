class_name Pieces
extends RefCounted
## The pieces of the Command Table: every site, unit, aircraft and marker is the same object, a
## printed face on a laminated tile, lit by one lamp from the north-west (see the art direction
## spec, Pieces). Shape says what a piece is (square: a site; disc: your unit; diamond: a hostile),
## colour whose it is, the glyph (see Glyphs) what it does. Everything here draws with the calls
## CanvasBatcher mirrors, so pieces can go into batched layers too.

enum Shape { SQUARE, DISC, DIAMOND }

## The width of a hex in map units (Hex.SIZE × √3); piece sizes are fractions of it.
const HEX_W := 58.89
const COUNTER := 0.58
const CAPITAL := 0.65
const FOUNDRY := 0.6
const DISC := 0.36
const DIAMOND_LARGE := 0.43
const DIAMOND_SMALL := 0.28
const CIVIL := 0.25

const _LAMP := Vector2(-0.70710678, -0.70710678)   # toward the lamp: north-west
const _EMPTY_PIP := Color("#1B2238")
const _CIVIL_KINDS := ["city", "power", "cable", "harbor", "lab", "bunker"]

static var _grain: ImageTexture
static var _num_font: Font


## A tile's thickness: 8.5 % of its span, never thinner than 1.2.
static func edge(span: float) -> float:
	return maxf(1.2, span * 0.085)


## The counter material for a site kind (see Palette.MATERIALS).
static func material_for(kind: String, foundry := false) -> String:
	if foundry:
		return "foundry"
	if kind == "capital":
		return "capital"
	return "civil" if _CIVIL_KINDS.has(kind) else "military"


## How many of the five pips are lit, and their colour.
static func pip_count(hp: int, max_hp: int) -> int:
	return clampi(ceili(5.0 * hp / maxf(1.0, float(max_hp))), 0, 5)


static func pip_color(hp: int, max_hp: int) -> Color:
	var r := float(hp) / maxf(1.0, float(max_hp))
	if r >= 0.6:
		return Palette.BONE
	return Palette.AMBER if r >= 0.3 else Palette.SIGNAL_RED


## A shape's outline: `span` across, centred on `c`, shrunk by `ins`. Pieces under 30 units (the
## tokens) get fewer points: the difference is under a fifth of a unit.
static func outline_points(shape: int, c: Vector2, span: float, ins := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := 3 if span < 30.0 else 4   # points on each rounded corner
	match shape:
		Shape.DISC:
			var r := maxf(0.1, span * 0.5 - ins)
			var n := clampi(int(span * 0.75), 16, 48)
			for i in n:
				var a := TAU * i / n
				pts.append(c + Vector2(cos(a), sin(a)) * r)
		Shape.DIAMOND:
			var d := maxf(0.1, span * 0.5 - ins * 1.4142)
			var corner := [c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]
			_round_corners(pts, corner, minf(span * 0.08, d * 0.4), steps)
		_:
			var h := maxf(0.1, span * 0.5 - ins)
			var corner := [c + Vector2(-h, -h), c + Vector2(h, -h), c + Vector2(h, h), c + Vector2(-h, h)]
			_round_corners(pts, corner, clampf(span * 0.13 - ins, 0.3, h * 0.9), steps)
	return pts


static func _round_corners(out: PackedVector2Array, corner: Array, r: float, steps := 4) -> void:
	var n := corner.size()
	for i in n:
		var p0: Vector2 = corner[(i - 1 + n) % n]
		var p1: Vector2 = corner[i]
		var p2: Vector2 = corner[(i + 1) % n]
		var a := p1 + (p0 - p1).normalized() * r
		var b := p1 + (p2 - p1).normalized() * r
		for k in steps:
			var t := k / float(steps - 1)
			out.append(a.lerp(p1, t).lerp(p1.lerp(b, t), t))


## A tile: its soft and contact shadows on the board, its edge, its lit face, grain and bevel.
## `lift` raises it off the board (a selected piece).
static func tile(ci, shape: int, c: Vector2, span: float, face: Color, lift := 0.0) -> void:
	var th := edge(span)
	var top := c - Vector2(0, lift)
	var sx := span * 0.04 + lift * 0.9
	var sy := th + span * 0.05 + lift * 1.5
	# The soft shadow is stacked copies; small pieces take two, each darker, to the same depth.
	var copies := 2 if span < 30.0 else 3
	var alpha := 1.0 - pow(1.0 - (0.14 if lift <= 0.0 else 0.11), 3.0 / copies)
	for i in copies:
		var t := (i + 1) / float(copies)
		ci.draw_colored_polygon(outline_points(shape, c + Vector2(sx * t, sy * t), span), Color(Palette.SHADOW_INK, alpha))
	if lift <= 0.0:
		ci.draw_colored_polygon(outline_points(shape, c + Vector2(span * 0.01, th + span * 0.012), span), Color(Palette.SHADOW_INK, 0.6))
	var ed := Palette.edge_of(face)
	ci.draw_colored_polygon(outline_points(shape, top + Vector2(0, th), span), ed.darkened(0.35))
	ci.draw_colored_polygon(outline_points(shape, top + Vector2(0, th * 0.55), span), ed)
	var pts := outline_points(shape, top, span)
	var cols := PackedColorArray()
	for p in pts:
		var t := clampf((p - top).dot(-_LAMP) / (span * 0.7), -1.0, 1.0)
		cols.append(face.lerp(Color.WHITE, 0.13 * -t) if t < 0.0 else face.lerp(Color.BLACK, 0.12 * t))
	ci.draw_polygon(pts, cols)
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append((p - top) / 128.0 + Vector2(0.5, 0.5))
	ci.draw_colored_polygon(pts, Color(1, 1, 1, 0.2), uvs, grain_texture())
	_bevel(ci, outline_points(shape, top, span, maxf(0.55, span / 72.0)), maxf(0.9, span / 36.0))


## Per-edge light on a face's rim: white where it faces the lamp, black where it faces away.
static func _bevel(ci, pts: PackedVector2Array, w: float) -> void:
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var d := b - a
		if d.length_squared() < 0.0001:
			continue
		var normal := Vector2(d.y, -d.x).normalized()
		var lit := normal.dot(_LAMP)
		if lit > 0.05:
			ci.draw_line(a, b, Color(1, 1, 1, 0.6 * lit), w, true)
		elif lit < -0.05:
			ci.draw_line(a, b, Color(0, 0, 0, 0.34 * -lit), w, true)


## A glyph printed on a face: a hair of relief below it, then the ink.
static func _print_glyph(ci, mode: String, kind: String, c: Vector2, size: float, ink: Color, rot := 0.0) -> void:
	var u := maxf(0.5, size * 0.022)
	var light_ink := ink.get_luminance() > 0.5
	Glyphs.draw(ci, mode, kind, c + Vector2(u * 0.6, u * 0.9), size, Color(0, 0, 0, 0.36) if light_ink else Color(1, 1, 1, 0.6), rot)
	Glyphs.draw(ci, mode, kind, c, size, ink, rot)


## A site counter: a square tile of its material, a printed frame, its glyph, and the numbers band
## (strength left, reach or yield right). `foil` marks the foundry: the strip of the ramp along the
## top, and the foundry's glyph whatever kind its site is.
static func counter(ci, c: Vector2, span: float, material: String, kind: String, numbers := PackedStringArray(), lift := 0.0, foil := false) -> void:
	var m: Dictionary = Palette.MATERIALS[material]
	var face: Color = m["face"]
	var ink: Color = m["ink"]
	var light := ink.get_luminance() < 0.5
	tile(ci, Shape.SQUARE, c, span, face, lift)
	var top := c - Vector2(0, lift)
	var frame := outline_points(Shape.SQUARE, top, span, span * 0.072)
	frame.append(frame[0])
	ci.draw_polyline(frame, Color(ink, 0.3 if light else 0.38), maxf(0.6, span / 52.0), true)
	if foil:
		_foil(ci, Rect2(top.x - span * 0.348, top.y - span * 0.467, span * 0.696, span * 0.06))
	var has_numbers := numbers.size() == 2
	_print_glyph(ci, "structure", "foundry" if foil else kind, top - Vector2(0, span * 0.087 if has_numbers else 0.0), span * (0.56 if has_numbers else 0.62), ink)
	if has_numbers:
		var band := Rect2(top.x - span * 0.413, top.y + span * 0.217, span * 0.826, span * 0.207)
		ci.draw_rect(band, Color(Palette.INK, 0.13) if light else Color(Palette.SHADOW_INK, 0.34))
		ci.draw_line(band.position + Vector2(span * 0.04, span * 0.01), Vector2(band.end.x - span * 0.04, band.position.y + span * 0.01), Color(0, 0, 0, 0.4), maxf(0.6, span / 52.0))
		ci.draw_line(Vector2(band.position.x + span * 0.04, band.end.y - span * 0.008), band.end - Vector2(span * 0.04, span * 0.008), Color(1, 1, 1, 0.55 if light else 0.16), maxf(0.5, span / 66.0))
		var font := _numbers_font()
		var fs := maxi(4, int(round(span * 0.196)))
		var base := top.y + span * 0.378
		ci.draw_string(font, Vector2(top.x - span * 0.348, base), numbers[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		var w := font.get_string_size(numbers[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		ci.draw_string(font, Vector2(top.x + span * 0.348 - w, base), numbers[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


static func _foil(ci, r: Rect2) -> void:
	var n := Palette.RAMP.size()
	for i in n - 1:
		var x0 := r.position.x + r.size.x * i / (n - 1)
		var x1 := r.position.x + r.size.x * (i + 1) / (n - 1)
		var a: Color = Palette.RAMP[i]
		var b: Color = Palette.RAMP[i + 1]
		ci.draw_polygon(PackedVector2Array([Vector2(x0, r.position.y), Vector2(x1, r.position.y), Vector2(x1, r.end.y), Vector2(x0, r.end.y)]),
			PackedColorArray([a, b, b, a]))
	var mid := r.position.x + r.size.x * 0.5
	ci.draw_line(Vector2(mid, r.position.y), Vector2(mid, r.end.y), Color(1, 1, 1, 0.55), r.size.x * 0.08)


## A unit or vehicle token: a cobalt disc (yours), a red diamond (hostile) or a small bone square
## (civilian), with a white inner frame and its glyph turned to its heading. Tokens are small and
## many, so their glyphs are printed flat (no relief) and the diamond's frame has plain corners.
static func token(ci, c: Vector2, span: float, side: String, mode: String, kind: String, heading := 0.0, lift := 0.0) -> void:
	var top := c - Vector2(0, lift)
	var rot := heading + PI * 0.5
	match side:
		"friendly":
			var m: Dictionary = Palette.MATERIALS["friendly"]
			tile(ci, Shape.DISC, c, span, m["face"], lift)
			ci.draw_arc(top, span * 0.5 - span * 0.086, 0.0, TAU, clampi(int(span * 0.75), 16, 64) + 1, Color(1, 1, 1, 0.9), maxf(0.8, span / 24.0), true)
			Glyphs.draw(ci, mode, kind, top, span * 0.72, m["ink"], rot)
		"hostile":
			var m: Dictionary = Palette.MATERIALS["hostile"]
			tile(ci, Shape.DIAMOND, c, span, m["face"], lift)
			var d := span * 0.5 - span * 0.064 * 1.4142
			var inner := PackedVector2Array([top + Vector2(0, -d), top + Vector2(d, 0), top + Vector2(0, d), top + Vector2(-d, 0), top + Vector2(0, -d)])
			ci.draw_polyline(inner, Color(1, 1, 1, 0.9), maxf(0.8, span / 28.0), true)
			Glyphs.draw(ci, mode, kind, top, span * 0.56, m["ink"], rot)
		_:
			var m: Dictionary = Palette.MATERIALS["civil"]
			tile(ci, Shape.SQUARE, c, span, m["face"], lift)
			Glyphs.draw(ci, mode, kind, top, span * 0.66, m["ink"], rot)


## A marker chit (amber) for a site's state: "damaged", "setup" or "empty".
static func chit(ci, c: Vector2, span: float, marker: String) -> void:
	var m: Dictionary = Palette.MATERIALS["chit"]
	tile(ci, Shape.SQUARE, c, span, m["face"])
	_print_glyph(ci, "marker", marker, c, span * 0.74, m["ink"])


## The grey back of a destroyed site's counter, its glyph struck through.
static func back(ci, c: Vector2, span: float, kind: String) -> void:
	var m: Dictionary = Palette.MATERIALS["back"]
	tile(ci, Shape.SQUARE, c, span, m["face"])
	Glyphs.draw(ci, "structure", kind, c, span * 0.56, m["ink"])
	var h := span * 0.3
	ci.draw_line(c + Vector2(-h, -h), c + Vector2(h, h), m["ink"], maxf(1.0, span * 0.06), true)


## A printed dashed outline of a piece, with no tile: a known enemy at a stale position.
static func outline(ci, shape: int, c: Vector2, span: float, col: Color) -> void:
	var pts := outline_points(shape, c, span)
	pts.append(pts[0])
	var dash := span * 0.12
	var gap := span * 0.08
	var w := maxf(1.0, span / 30.0)
	var carry := 0.0
	var drawing := true
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		var pos := 0.0
		while pos < seg:
			var left := (dash if drawing else gap) - carry
			var step := minf(left, seg - pos)
			if drawing:
				ci.draw_line(a.lerp(b, pos / seg), a.lerp(b, (pos + step) / seg), col, w, true)
			pos += step
			carry += step
			if carry >= (dash if drawing else gap) - 0.0001:
				carry = 0.0
				drawing = not drawing


## Five health pips in a groove, centred on `c` (the groove's top centre).
static func pips(ci, c: Vector2, hp: int, max_hp: int, scale := 1.0) -> void:
	var w := 4.4 * scale
	var gap := 1.2 * scale
	var total := 5.0 * w + 4.0 * gap + 3.0 * scale
	var r := Rect2(c.x - total * 0.5, c.y, total, 4.6 * scale)
	ci.draw_rect(r, Color(Palette.SHADOW_INK, 0.85))
	ci.draw_line(r.position + Vector2(scale, 0.5 * scale), Vector2(r.end.x - scale, r.position.y + 0.5 * scale), Color(0, 0, 0, 0.9), maxf(0.6, scale * 0.8))
	ci.draw_line(Vector2(r.position.x + scale, r.end.y - 0.3 * scale), r.end - Vector2(scale, 0.3 * scale), Color(1, 1, 1, 0.12), maxf(0.5, scale * 0.6))
	var lit := pip_count(hp, max_hp)
	var col := pip_color(hp, max_hp)
	for i in 5:
		var x := r.position.x + 1.5 * scale + i * (w + gap)
		ci.draw_rect(Rect2(x, c.y + 1.2 * scale, w, 2.2 * scale), col if i < lit else _EMPTY_PIP)


## A printed legend with no tile (keys, panels, the player aid): the piece's face and its glyph.
static func legend(ci, mode: String, kind: String, c: Vector2, span: float) -> void:
	var material := "friendly"
	var shape := Shape.DISC
	match mode:
		"structure":
			material = material_for(kind, kind == "foundry")
			shape = Shape.SQUARE
		"enemy":
			material = "hostile"
			shape = Shape.DIAMOND
		"ship":
			material = "civil" if kind == "civil" else "hostile"
			shape = Shape.SQUARE if kind == "civil" else Shape.DIAMOND
		"marker":
			material = "chit"
			shape = Shape.SQUARE
	var m: Dictionary = Palette.MATERIALS[material]
	var pts := outline_points(shape, c, span)
	ci.draw_colored_polygon(pts, m["face"])
	var frame := outline_points(shape, c, span, span * 0.07)
	frame.append(frame[0])
	ci.draw_polyline(frame, Color(m["ink"], 0.36), maxf(0.6, span / 52.0), true)
	var glyph_kind := "foundry" if mode == "structure" and kind == "foundry" else kind
	Glyphs.draw(ci, mode, glyph_kind, c, span * (0.62 if shape == Shape.SQUARE else 0.56 if shape == Shape.DIAMOND else 0.72), m["ink"])


## Fine print grain: 256 × 256 texels over 128 units (half-unit specks), each white or black with
## alpha by its noise (made once).
static func grain_texture() -> Texture2D:
	if _grain == null:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for y in 256:
			for x in 256:
				var n := rng.randf() * 2.0 - 1.0
				img.set_pixel(x, y, Color(1, 1, 1, n * 0.6) if n > 0.0 else Color(0, 0, 0, -n * 0.6))
		_grain = ImageTexture.create_from_image(img)
	return _grain


static func _numbers_font() -> Font:
	if UITheme.font_numbers != null:
		return UITheme.font_numbers
	if _num_font == null:
		_num_font = load("res://Assets/fonts/ChakraPetch-SemiBold.ttf")
	return _num_font
