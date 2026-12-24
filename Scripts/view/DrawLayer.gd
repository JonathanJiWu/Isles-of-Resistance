class_name DrawLayer
extends Node2D
## A Node2D whose drawing is delegated to a callable: draw_fn(layer: DrawLayer).

var draw_fn: Callable
var animate := false
## Static content: record into one batched mesh (one draw call). draw_fn then receives a
## CanvasBatcher, so it may only use the drawing calls CanvasBatcher mirrors.
var batched := false
var _mesh: ArrayMesh


func _process(_delta: float) -> void:
	if animate:
		queue_redraw()


func _draw() -> void:
	if not draw_fn.is_valid():
		return
	if batched:
		var c := CanvasBatcher.new()
		draw_fn.call(c)
		_mesh = c.submit(self)
	else:
		draw_fn.call(self)


func hex_fill(h: Vector2i, top: Vector2, col: Color, inset: float = 1.0) -> void:
	draw_colored_polygon(Hex.corners(top, Hex.SIZE - inset), col)


func hex_outline(top: Vector2, col: Color, width: float = 2.0, inset: float = 2.0) -> void:
	var pts := Hex.corners(top, Hex.SIZE - inset)
	pts.append(pts[0])
	draw_polyline(pts, col, width, true)


## The scope style for ranges and coverage: the outer boundary of a set of hexes, dotted, with a
## short tick at the middle of each edge pointing into the area (left out with `ticks` false).
func scope_outline(hexes: Dictionary, tiles: Dictionary, col: Color, width: float = 1.5, ticks := true) -> void:
	for h in hexes:
		var top := MapView.top_center(tiles, h)
		for i in 6:
			if not hexes.has(h + Hex.DIRS[i]):
				var e := Hex.edge(top, i, Hex.SIZE - 1.0)
				draw_dashed_line(e[0], e[1], col, width, 2.0)
				if ticks:
					var m := (e[0] + e[1]) * 0.5
					draw_line(m, m + (top - m).normalized() * 5.0, col, width)
