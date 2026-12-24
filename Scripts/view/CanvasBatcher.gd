class_name CanvasBatcher
extends RefCounted
## Records 2D drawing into a single vertex-coloured triangle mesh.
##
## The Compatibility renderer issues one draw call per polygon, circle and thick line, so a static
## layer built from thousands of small shapes (the terrain, the installations, the fog) cost
## thousands of draw calls a frame. Static layers draw into a CanvasBatcher instead, which mirrors
## the subset of CanvasItem's drawing API they use, and then submit everything with one
## draw_mesh(). Antialiased lines fade over one unit at each edge and keep the ink of their width,
## which is what Godot does too.
## Text and textures cannot go into the mesh; they are replayed on top, in order.

var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _xf := Transform2D.IDENTITY
var _scale := 1.0
var _passthrough: Array = []   # [transform, method, args]
## Optional atlas: when set before drawing, every vertex carries a UV and the mesh is drawn with
## this texture. Untextured shapes sample `white_uv`, a white texel, so they look as before.
var texture: Texture2D
var white_uv := Vector2.ZERO
var _uvs := PackedVector2Array()

const FEATHER := 1.0


func draw_set_transform(pos: Vector2, rot: float = 0.0, scale: Vector2 = Vector2.ONE) -> void:
	_xf = Transform2D(rot, scale, 0.0, pos)
	_scale = absf(scale.x)


func draw_set_transform_matrix(m: Transform2D) -> void:
	_xf = m
	_scale = m.get_scale().x


## The box around every vertex recorded so far (text and textures replayed on top are not
## counted), or an empty Rect2 when nothing has been recorded.
func bounds() -> Rect2:
	if _pts.is_empty():
		return Rect2()
	var r := Rect2(_pts[0], Vector2.ZERO)
	for p in _pts:
		r = r.expand(p)
	return r


func vertex_count() -> int:
	return _pts.size()


# --------------------------------------------------------------------------------------------
# Primitives
# --------------------------------------------------------------------------------------------

func _tri(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	_pts.append(_xf * a)
	_pts.append(_xf * b)
	_pts.append(_xf * c)
	_cols.append(ca)
	_cols.append(cb)
	_cols.append(cc)
	if texture != null:
		_uvs.append(white_uv)
		_uvs.append(white_uv)
		_uvs.append(white_uv)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	_tri(a, b, c, ca, cb, cc)
	_tri(a, c, d, ca, cc, cd)


## A polygon textured from the atlas (`texture`), with one UV per point.
func draw_atlas_polygon(points: PackedVector2Array, uvs: PackedVector2Array, color: Color) -> void:
	if texture == null or points.size() < 3 or uvs.size() != points.size():
		draw_colored_polygon(points, color)
		return
	var idx := Geometry2D.triangulate_polygon(points)
	for i in range(0, idx.size(), 3):
		for j in 3:
			_pts.append(_xf * points[idx[i + j]])
			_cols.append(color)
			_uvs.append(uvs[idx[i + j]])


## Textured polygons (plug-in art) cannot join the mesh; they are replayed on top, in order.
func draw_colored_polygon(points: PackedVector2Array, color: Color, uvs = null, tex = null) -> void:
	if tex != null:
		_passthrough.append([_xf, "draw_colored_polygon", [points, color, uvs, tex]])
		return
	var n := points.size()
	if n < 3 or color.a <= 0.0:
		return
	if n == 3:
		_tri(points[0], points[1], points[2], color, color, color)
		return
	var idx := Geometry2D.triangulate_polygon(points)
	for i in range(0, idx.size(), 3):
		_tri(points[idx[i]], points[idx[i + 1]], points[idx[i + 2]], color, color, color)


func draw_polygon(points: PackedVector2Array, colors: PackedColorArray, _unused_uvs = null, _unused_texture = null) -> void:
	if colors.size() <= 1:
		draw_colored_polygon(points, colors[0] if colors.size() == 1 else Color.WHITE)
		return
	if points.size() < 3:
		return
	var idx := Geometry2D.triangulate_polygon(points)
	for i in range(0, idx.size(), 3):
		_tri(points[idx[i]], points[idx[i + 1]], points[idx[i + 2]], colors[idx[i]], colors[idx[i + 1]], colors[idx[i + 2]])


func draw_rect(rect: Rect2, color: Color, filled: bool = true, width: float = -1.0, antialiased: bool = false) -> void:
	if not filled:
		var p := rect.position
		var s := rect.size
		draw_polyline(PackedVector2Array([p, p + Vector2(s.x, 0), p + s, p + Vector2(0, s.y), p]), color, width, antialiased)
		return
	var a := rect.position
	var b := a + Vector2(rect.size.x, 0)
	var c := a + rect.size
	var d := a + Vector2(0, rect.size.y)
	_quad(a, b, c, d, color, color, color, color)


func draw_circle(center: Vector2, radius: float, color: Color, filled: bool = true, width: float = -1.0, antialiased: bool = false) -> void:
	if not filled:
		draw_arc(center, radius, 0.0, TAU, _segments(radius) + 1, color, width, antialiased)
		return
	if radius <= 0.0 or color.a <= 0.0:
		return
	var n := _segments(radius)
	var prev := center + Vector2(radius, 0)
	for i in range(1, n + 1):
		var a := TAU * i / n
		var cur := center + Vector2(cos(a), sin(a)) * radius
		_tri(center, prev, cur, color, color, color)
		prev = cur


func _segments(radius: float) -> int:
	return clampi(int(radius * _scale * 1.4) + 6, 8, 40)


func draw_line(from: Vector2, to: Vector2, color: Color, width: float = -1.0, antialiased: bool = false) -> void:
	if color.a <= 0.0:
		return
	var d := to - from
	var l := d.length()
	if l <= 0.0001:
		return
	var n := Vector2(-d.y, d.x) / l
	var unit := 1.0 / maxf(_scale, 0.01)   # one unit of the finished drawing, in local units
	if not antialiased:
		var h := maxf(width, unit) * 0.5
		_quad(from + n * h, to + n * h, to - n * h, from - n * h, color, color, color, color)
		return
	# Antialiased, the line keeps the ink of its width, as Godot's own lines do: its edges fade over
	# one unit centred on them, and a line thinner than that is one unit wide at a lighter alpha.
	var w := unit if width <= 0.0 else width   # no width: a hairline, as Godot draws it
	var f := FEATHER * unit
	if w <= f:
		var thin := Color(color, color.a * w / f)
		var h := f * 0.5
		_quad(from + n * h, to + n * h, to - n * h, from - n * h, thin, thin, thin, thin)
		return
	var core := (w - f) * 0.5
	var outer := (w + f) * 0.5
	var clear := Color(color, 0.0)
	_quad(from + n * core, to + n * core, to - n * core, from - n * core, color, color, color, color)
	_quad(from + n * outer, to + n * outer, to + n * core, from + n * core, clear, clear, color, color)
	_quad(from - n * core, to - n * core, to - n * outer, from - n * outer, color, color, clear, clear)


func draw_polyline(points: PackedVector2Array, color: Color, width: float = -1.0, antialiased: bool = false) -> void:
	for i in range(points.size() - 1):
		draw_line(points[i], points[i + 1], color, width, antialiased)
	# Fill the outer wedge at each bend so thick lines don't crack at the corners.
	if width > 2.0:
		for i in range(1, points.size() - 1):
			draw_circle(points[i], width * 0.5, color)


func draw_multiline(points: PackedVector2Array, color: Color, width: float = -1.0, antialiased: bool = false) -> void:
	for i in range(0, points.size() - 1, 2):
		draw_line(points[i], points[i + 1], color, width, antialiased)


func draw_arc(center: Vector2, radius: float, start_angle: float, end_angle: float, point_count: int, color: Color, width: float = -1.0, antialiased: bool = false) -> void:
	if point_count < 2:
		return
	var pts := PackedVector2Array()
	pts.resize(point_count)
	for i in point_count:
		var a := lerpf(start_angle, end_angle, float(i) / (point_count - 1))
		pts[i] = center + Vector2(cos(a), sin(a)) * radius
	draw_polyline(pts, color, width, antialiased)


# --------------------------------------------------------------------------------------------
# Pass-through (text, textures): drawn after the mesh, in order
# --------------------------------------------------------------------------------------------

func draw_string(font: Font, pos: Vector2, text: String, alignment: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, font_size: int = 16, modulate: Color = Color.WHITE, justification_flags: int = 3, direction: int = 0, orientation: int = 0) -> void:
	_passthrough.append([_xf, "draw_string", [font, pos, text, alignment, width, font_size, modulate, justification_flags, direction, orientation]])


func draw_string_outline(font: Font, pos: Vector2, text: String, alignment: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, font_size: int = 16, size: int = 1, modulate: Color = Color.WHITE, justification_flags: int = 3, direction: int = 0, orientation: int = 0) -> void:
	_passthrough.append([_xf, "draw_string_outline", [font, pos, text, alignment, width, font_size, size, modulate, justification_flags, direction, orientation]])


func draw_texture(tex: Texture2D, pos: Vector2, modulate: Color = Color.WHITE) -> void:
	_passthrough.append([_xf, "draw_texture", [tex, pos, modulate]])


# --------------------------------------------------------------------------------------------
# Output
# --------------------------------------------------------------------------------------------

## Builds the mesh (or null if nothing was drawn).
func build() -> ArrayMesh:
	if _pts.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _pts
	arrays[Mesh.ARRAY_COLOR] = _cols
	if texture != null:
		arrays[Mesh.ARRAY_TEX_UV] = _uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Draws everything recorded onto `ci` (call from its _draw). Returns the mesh, which the caller
## must keep alive for as long as the canvas item shows it.
func submit(ci: CanvasItem) -> ArrayMesh:
	var mesh := build()
	if mesh != null:
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		ci.draw_mesh(mesh, texture)
	for p in _passthrough:
		ci.draw_set_transform_matrix(p[0])
		ci.callv(p[1], p[2])
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return mesh
