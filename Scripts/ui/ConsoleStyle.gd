class_name ConsoleStyle
extends StyleBox
## The console's surfaces, drawn in code through the RenderingServer: machined metal (modules and
## the rail), recessed glass (readouts and the ticker's slot), keycaps (the primary one cobalt)
## with a wall and travel, backlit lamps and printed paper. One lamp from the north-west lights
## them all: a lit top lip, a dark seam, the thickness on the south side and a soft shadow down and
## to the right. Text on any of them keeps its contrast against the lightest point of the surface,
## texture included (see lightest).

var kind := "module":   # module, rail, readout, key, key_primary, lamp, paper, slot
	set(v):
		kind = v
		_margins()
var state := "normal":  # normal, hover, pressed, disabled
	set(v):
		state = v
		_margins()
var screws := false     # hex-socket screws in the corners
var inlay := false      # a strip of the prismatic ramp along the top edge

const THICK := 5.0          # a module's visible thickness
const WALL := 4.0           # a keycap's wall
const TRAVEL := 3.0         # how far a key goes down when pressed
const METAL_GRAIN := 0.26   # the brushed-and-grain texture over metal
const KEY_GRAIN := 0.12
const PAPER_GRAIN := 0.5
const FIBRES := 0.34
const _GRAIN_MAX := 0.6     # the brightest texel of Pieces.grain_texture()
const _BRUSH_MAX := 0.4     # the brightest texel of the brushed texture
const _REFLECTION := 0.075

static var _brush: ImageTexture
static var _fibre: ImageTexture


func _init() -> void:
	_margins()


## The glass of readouts and slots.
static func glass() -> Color:
	return Palette.SEAM.lerp(Palette.METAL_FOOT, 0.5)


## The lightest colour a surface reaches, its texture included: what text on it is measured against.
static func lightest(k: String) -> Color:
	match k:
		"module", "rail":
			return Palette.METAL_TOP.lerp(Color.WHITE, METAL_GRAIN * _BRUSH_MAX)
		"readout", "slot":
			return glass().lerp(Color.WHITE, _REFLECTION)
		"key":
			return Palette.KEY_TOP.lerp(Color.WHITE, KEY_GRAIN * _GRAIN_MAX)
		"key_primary":
			return Palette.KEY_COBALT_TOP.lerp(Color.WHITE, KEY_GRAIN * _GRAIN_MAX)
		"lamp":
			return Palette.LAMP_RED
		"paper":
			return Palette.PAPER_TOP.lerp(Color.WHITE, PAPER_GRAIN * _GRAIN_MAX)
	return Color.WHITE


func _margins() -> void:
	var m := Vector4(12, 8, 12, 8)
	match kind:
		"module":
			m = Vector4(14, 12, 14, 12 + THICK)
		"rail":
			m = Vector4(16, 4, 12, 4 + 4.0)
		"readout":
			m = Vector4(8, 2, 8, 2)
		"slot":
			m = Vector4(0, 2, 0, 2)
		"key", "key_primary":
			m = Vector4(12, 5, 12, 5 + WALL)
			if state == "pressed":
				m = Vector4(12, 5 + TRAVEL, 12, 5 + WALL - TRAVEL)
		"lamp":
			m = Vector4(10, 2, 10, 2)
		"paper":
			m = Vector4(22, 18, 22, 20)
	content_margin_left = m.x
	content_margin_top = m.y
	content_margin_right = m.z
	content_margin_bottom = m.w


func _get_draw_rect(rect: Rect2) -> Rect2:
	match kind:
		"lamp":
			return rect.grow(8)
		"readout", "slot":
			return rect
	return rect.grow_individual(2, 2, 9, 11)


func _draw(ci: RID, rect: Rect2) -> void:
	match kind:
		"module", "rail":
			_draw_metal(ci, rect)
		"readout", "slot":
			_draw_glass(ci, rect)
		"key", "key_primary":
			_draw_key(ci, rect)
		"lamp":
			_draw_lamp(ci, rect)
		"paper":
			_draw_paper(ci, rect)


# --------------------------------------------------------------------------------------------
# Surfaces
# --------------------------------------------------------------------------------------------

func _draw_metal(ci: RID, rect: Rect2) -> void:
	var th := THICK if kind == "module" else 4.0
	var r := 4.0 if kind == "module" else 0.0
	_shadow(ci, rect, r, 3)
	var face := Rect2(rect.position, rect.size - Vector2(0, th))
	# The thickness on the south side, darkening to its foot, then the face.
	var side := Palette.METAL_FOOT.darkened(0.35)
	_round_gradient(ci, rect, r, side, side.darkened(0.4))
	_round_gradient(ci, face, r, Palette.METAL_TOP, Palette.METAL_FOOT)
	_texture(ci, face.grow(-1), _brush_texture(), Color(1, 1, 1, METAL_GRAIN))
	RenderingServer.canvas_item_add_line(ci, face.position + Vector2(r, 0.5), Vector2(face.end.x - r, face.position.y + 0.5), Color(1, 1, 1, 0.14), 1.0)
	RenderingServer.canvas_item_add_line(ci, Vector2(face.position.x + r, face.end.y), Vector2(face.end.x - r, face.end.y), Palette.SEAM, 1.0)
	_outline(ci, rect, r, Palette.SEAM)
	if inlay:
		_ramp_strip(ci, Rect2(face.position + Vector2(r, 1), Vector2(face.size.x - 2 * r, 2)))
	if screws and face.size.x > 40 and face.size.y > 30:
		for p in [face.position + Vector2(7, 7), Vector2(face.end.x - 7, face.position.y + 7), Vector2(face.position.x + 7, face.end.y - 7), face.end - Vector2(7, 7)]:
			_screw(ci, p)


func _draw_glass(ci: RID, rect: Rect2) -> void:
	var r := 3.0 if kind == "readout" else 0.0
	_round_gradient(ci, rect, r, glass(), glass())
	# The inner shadow along the top and left, where the bezel overhangs.
	var top := Color(Palette.SHADOW_INK, 0.55)
	var clear := Color(Palette.SHADOW_INK, 0.0)
	RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x, rect.position.y + 4), rect.position + Vector2(0, 4)]), PackedColorArray([top, top, clear, clear]))
	RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([rect.position, rect.position + Vector2(3, 0), Vector2(rect.position.x + 3, rect.end.y), Vector2(rect.position.x, rect.end.y)]), PackedColorArray([top, clear, clear, top]))
	if kind == "readout":
		var w := rect.size.x
		RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([rect.position + Vector2(w * 0.08, 0), rect.position + Vector2(w * 0.42, 0), Vector2(rect.position.x + w * 0.22, rect.end.y), Vector2(rect.position.x, rect.end.y)]), PackedColorArray([Color(1, 1, 1, _REFLECTION)]))
	# A light lower lip where the window meets the metal.
	RenderingServer.canvas_item_add_line(ci, Vector2(rect.position.x + r, rect.end.y - 0.5), Vector2(rect.end.x - r, rect.end.y - 0.5), Color(1, 1, 1, 0.12), 1.0)


func _draw_key(ci: RID, rect: Rect2) -> void:
	var primary := kind == "key_primary"
	var top_c: Color = Palette.KEY_COBALT_TOP if primary else Palette.KEY_TOP
	var foot_c: Color = Palette.KEY_COBALT_FOOT if primary else Palette.KEY_FOOT
	var down := TRAVEL if state == "pressed" else 0.0
	if state == "disabled":
		top_c = top_c.lerp(Palette.METAL_FOOT, 0.55)
		foot_c = foot_c.lerp(Palette.METAL_FOOT, 0.55)
	var r := 4.0
	_shadow(ci, Rect2(rect.position + Vector2(0, down), rect.size - Vector2(0, down)), r, 2 if down == 0.0 else 1)
	var body := Rect2(rect.position + Vector2(0, down), rect.size - Vector2(0, down))
	var face := Rect2(body.position, body.size - Vector2(0, WALL - down))
	var wall := foot_c.darkened(0.45)
	_round_gradient(ci, body, r, wall, wall.darkened(0.35))
	_round_gradient(ci, face, r, top_c, foot_c)
	if state != "disabled":
		_texture(ci, face.grow(-1), Pieces.grain_texture(), Color(1, 1, 1, KEY_GRAIN))
		var lip := 0.3 if state == "hover" else 0.16
		RenderingServer.canvas_item_add_line(ci, face.position + Vector2(r, 0.5), Vector2(face.end.x - r, face.position.y + 0.5), Color(1, 1, 1, lip), 1.0)
	_outline(ci, body, r, Palette.SEAM)
	if state == "hover":
		_outline(ci, face.grow(-1), r - 1, Color(1, 1, 1, 0.18))


func _draw_lamp(ci: RID, rect: Rect2) -> void:
	# The glow of the backlit diffuser, then the diffuser itself.
	for k in 4:
		var g := rect.grow(2.0 + k * 2.0)
		_round_gradient(ci, g, 4.0 + k * 2.0, Color(Palette.LAMP_RED, 0.09), Color(Palette.LAMP_RED, 0.09))
	_round_gradient(ci, rect, 3.0, Palette.LAMP_RED, Palette.LAMP_RED.darkened(0.22))
	_outline(ci, rect, 3.0, Palette.LAMP_RED.darkened(0.55))


func _draw_paper(ci: RID, rect: Rect2) -> void:
	_shadow(ci, rect, 0.0, 4)
	_round_gradient(ci, rect, 0.0, Palette.PAPER_TOP, Palette.PAPER_FOOT)
	_texture(ci, rect, Pieces.grain_texture(), Color(1, 1, 1, PAPER_GRAIN))
	_texture(ci, rect, _fibre_texture(), Color(1, 1, 1, FIBRES))
	RenderingServer.canvas_item_add_line(ci, Vector2(rect.position.x, rect.end.y - 0.5), Vector2(rect.end.x, rect.end.y - 0.5), Palette.PAPER_FOOT.darkened(0.25), 1.0)


# --------------------------------------------------------------------------------------------
# Drawing helpers
# --------------------------------------------------------------------------------------------

static func _round_points(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	if rad <= 0.5:
		return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var centres := [r.position + Vector2(rad, rad), Vector2(r.end.x - rad, r.position.y + rad), r.end - Vector2(rad, rad), Vector2(r.position.x + rad, r.end.y - rad)]
	for i in 4:
		for k in 4:
			var a := PI + (i + k / 3.0) * PI * 0.5
			pts.append(centres[i] + Vector2(cos(a), sin(a)) * rad)
	return pts


## A rounded rectangle shaded from `top` to `foot`.
static func _round_gradient(ci: RID, r: Rect2, rad: float, top: Color, foot: Color) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var pts := _round_points(r, rad)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(top.lerp(foot, clampf((p.y - r.position.y) / r.size.y, 0.0, 1.0)))
	RenderingServer.canvas_item_add_polygon(ci, pts, cols)


static func _outline(ci: RID, r: Rect2, rad: float, col: Color) -> void:
	var pts := _round_points(r, rad)
	pts.append(pts[0])
	RenderingServer.canvas_item_add_polyline(ci, pts, PackedColorArray([col]), 1.0)


## A soft shadow falling down and to the right, from `n` stacked copies.
static func _shadow(ci: RID, r: Rect2, rad: float, n: int) -> void:
	for k in n:
		var t := float(k + 1) / n
		var s := Rect2(r.position + Vector2(1.5, 2.5) * t * 2.0, r.size)
		_round_gradient(ci, s, rad + 1.0, Color(Palette.SHADOW_INK, 0.16), Color(Palette.SHADOW_INK, 0.16))


## A texture laid over `r` at its own size, tile by tile (no repeat needed on the canvas item).
static func _texture(ci: RID, r: Rect2, tex: Texture2D, modulate: Color) -> void:
	var ts := tex.get_size()
	var y := r.position.y
	while y < r.end.y - 0.01:
		var h := minf(ts.y, r.end.y - y)
		var x := r.position.x
		while x < r.end.x - 0.01:
			var w := minf(ts.x, r.end.x - x)
			RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(x, y, w, h), tex.get_rid(), Rect2(0, 0, w, h), modulate)
			x += w
		y += h


static func _ramp_strip(ci: RID, r: Rect2) -> void:
	var n: int = Palette.RAMP.size()
	for i in n:
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position.x + r.size.x * i / n, r.position.y, r.size.x / n + 0.5, r.size.y), Palette.RAMP[i])


## A hex-socket screw.
static func _screw(ci: RID, p: Vector2) -> void:
	RenderingServer.canvas_item_add_circle(ci, p + Vector2(0.6, 0.9), 3.4, Color(Palette.SHADOW_INK, 0.5))
	RenderingServer.canvas_item_add_circle(ci, p, 3.2, Palette.METAL_TOP.lightened(0.22))
	RenderingServer.canvas_item_add_circle(ci, p + Vector2(-0.6, -0.6), 2.2, Palette.METAL_TOP.lightened(0.32))
	var hexa := PackedVector2Array()
	for k in 6:
		hexa.append(p + Vector2.RIGHT.rotated(TAU * k / 6.0 + 0.3) * 1.5)
	RenderingServer.canvas_item_add_polygon(ci, hexa, PackedColorArray([Palette.SEAM]))


## Brushed metal: long horizontal streaks over a fine grain, light and dark, at most 40 % alpha.
static func _brush_texture() -> Texture2D:
	if _brush == null:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var rows := PackedFloat32Array()
		for y in 256:
			rows.append(rng.randf() * 2.0 - 1.0)
		for y in 256:
			for x in 256:
				var v := clampf(0.55 * rows[y] * (0.75 + 0.25 * sin(x * 0.05 + y)) + 0.45 * (rng.randf() * 2.0 - 1.0), -1.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, v * _BRUSH_MAX) if v > 0.0 else Color(0, 0, 0, -v * _BRUSH_MAX))
		_brush = ImageTexture.create_from_image(img)
	return _brush


## Paper fibres: short dark strands on clear.
static func _fibre_texture() -> Texture2D:
	if _fibre == null:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var ink := Palette.PAPER_FOOT.darkened(0.45)
		for k in 160:
			var p := Vector2(rng.randf() * 256.0, rng.randf() * 256.0)
			var d := Vector2.RIGHT.rotated(rng.randf() * TAU)
			var n := rng.randi_range(2, 6)
			for j in n:
				var q := p + d * j
				img.set_pixel(int(posmod(int(q.x), 256)), int(posmod(int(q.y), 256)), Color(ink, 0.8))
		_fibre = ImageTexture.create_from_image(img)
	return _fibre
