class_name FogView
extends Node2D
## Fog of war as smoked glass laid over the board: night navy over hexes never seen (UNSEEN) and,
## lighter, over hexes seen before but not now (REMEMBERED), with a fine grain in the glass. The
## board shows through; the player's pieces never sit under it.

## The alpha of night navy over hexes never seen, and over hexes seen before but not now.
const UNSEEN := 0.62
const REMEMBERED := 0.34
const _GRAIN := 0.1

var cells: Array = []
var tiles := {}
var explored := {}
var visible_hexes := {}


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func setup(p_tiles: Dictionary, p_cells: Array) -> void:
	tiles = p_tiles
	cells = p_cells


func update_fog(p_explored: Dictionary, p_visible: Dictionary) -> void:
	explored = p_explored.duplicate()
	visible_hexes = p_visible.duplicate()
	queue_redraw()


## Recorded into one batched mesh (see CanvasBatcher), and the grain into a second, textured one;
## rebuilt only when the fog changes.
var _c: CanvasBatcher
var _mesh: ArrayMesh
var _grain_mesh: ArrayMesh


func _draw() -> void:
	_c = CanvasBatcher.new()
	var g := CanvasBatcher.new()
	g.texture = Pieces.grain_texture()
	for h in cells:
		var alpha := 0.0
		if not explored.has(h):
			alpha = UNSEEN
		elif not visible_hexes.has(h):
			alpha = REMEMBERED
		if alpha <= 0.0:
			continue
		for poly in sheet(h):
			_c.draw_colored_polygon(poly, Color(Palette.NIGHT_NAVY, alpha))
			var uvs := PackedVector2Array()
			for p in poly:
				uvs.append(p / 256.0)
			g.draw_atlas_polygon(poly, uvs, Color(1, 1, 1, _GRAIN))
	_mesh = _c.submit(self)
	_grain_mesh = g.submit(self)
	_c = null


## The glass over one hex: its top, and the band of its south edge (or wall) wherever the hex to
## the south does not cover it, so fogged neighbours never overlap.
func sheet(h: Vector2i) -> Array:
	var t: String = tiles.get(h, "deep")
	var top := MapView.top_center(tiles, h)
	var out: Array = [Hex.corners(top, Hex.SIZE + 0.6)]
	if Defs.TERRAIN[t]["water"]:
		return out
	var e := MapView.elev(t)
	var c := Hex.corners(top, Hex.SIZE + 0.6)
	for d in [[4, 2, 3], [5, 1, 2]]:   # the south-west and south-east edges, by their corners
		var nb: Vector2i = h + Hex.DIRS[d[0]]
		var drop := e + MapView.ISLAND_EDGE
		if tiles.has(nb) and not Defs.TERRAIN[tiles[nb]]["water"]:
			drop = e - MapView.elev(tiles[nb])
		if drop <= 0.0:
			continue
		var a: Vector2 = c[d[1]]
		var b: Vector2 = c[d[2]]
		out.append(PackedVector2Array([a, b, b + Vector2(0, drop), a + Vector2(0, drop)]))
	return out
