class_name AmbientLayer
extends Node2D
## The world around the battle, on the board: civilian traffic as small bone tokens (merchant
## shipping on the sea lanes, ferries between the islands, fishing fleets and coast guard cutters,
## their mix following the escalation: shipping thins out under a blockade while cutters and
## "fishing" fleets multiply); after dark, the lighthouse's turning beam and the red lights on
## masts and wind turbines (the board prints the lighthouse, the masts and the turbines); and the
## raid forecast's likely approach, printed in teal at the board's edge. Purely visual, and drawn
## under the fog of war, except the estimate, which is intelligence and sits over it.

var env := {}
var tiles := {}
var t := 0.0
var escalation := 1
var weather := "clear"
var _lanes: Array = []        # [PackedVector2Array points, PackedFloat32Array cumulative lengths]
var _ferries: Array = []      # [Vector2 a, Vector2 b]
var _ships: Array = []
var _bounds := Rect2()
var _rng := RandomNumberGenerator.new()
var _estimate := ""
var _estimate_layer: DrawLayer

## The kinds of civilian traffic (each one a civilian token on the board).
const BOATS := ["container", "tanker", "cutter", "ferry", "fishing"]
const _SECTORS := {"east": 0.0, "south-east": PI / 4, "south": PI / 2, "south-west": 3 * PI / 4,
	"west": PI, "north-west": -3 * PI / 4, "north": -PI / 2, "north-east": -PI / 4}
## A civilian token, recorded once: its tile (lit from the lamp, so never turned) and its glyph
## (turned to each boat's heading). The same drawing as Pieces.token(..., "civil", ...), without
## the grain, which does not show on so small a tile.
static var _tile_mesh: ArrayMesh
static var _glyph_mesh: ArrayMesh


func _init() -> void:
	_estimate_layer = DrawLayer.new()
	_estimate_layer.z_index = 1
	_estimate_layer.draw_fn = _draw_estimate
	add_child(_estimate_layer)


func setup(p_env: Dictionary, p_tiles: Dictionary) -> void:
	env = p_env
	tiles = p_tiles
	_rng.seed = hash(str(env.get("theater", {}))) + 11
	_lanes.clear()
	for lane in env.get("lanes", []):
		var pts := PackedVector2Array()
		for h in lane:
			pts.append(Hex.to_pixel(h))
		var cum := PackedFloat32Array([0.0])
		for i in range(1, pts.size()):
			cum.append(cum[i - 1] + pts[i - 1].distance_to(pts[i]))
		_lanes.append([pts, cum])
	_ferries.clear()
	for f in env.get("ferries", []):
		var a := _water_near(f[0])
		var b := _water_near(f[1])
		if a != Vector2.INF and b != Vector2.INF:
			_ferries.append([a, b])
	if not tiles.is_empty():
		_bounds = MapView.map_rect(tiles.keys())
	_spawn_ships()


func set_state(p_escalation: int, p_weather: String) -> void:
	weather = p_weather
	if p_escalation != escalation:
		escalation = p_escalation
		_spawn_ships()


func _water_near(h: Vector2i) -> Vector2:
	for nb in Hex.neighbors(h):
		if tiles.has(nb) and Defs.TERRAIN[tiles[nb]]["water"]:
			return Hex.to_pixel(h).lerp(Hex.to_pixel(nb), 0.75)
	return Vector2.INF


func _spawn_ships() -> void:
	_ships.clear()
	var merchants: int = [5, 3, 1, 0, 0][clampi(escalation, 0, 4)]
	var fishing: int = [3, 5, 6, 3, 2][clampi(escalation, 0, 4)]
	var cutters: int = [1, 3, 4, 3, 2][clampi(escalation, 0, 4)]
	if _lanes.is_empty():
		return
	for i in merchants:
		var li := i % _lanes.size()
		var cum: PackedFloat32Array = _lanes[li][1]
		_ships.append({"type": "tanker" if i % 3 == 1 else "container", "lane": li, "s": _rng.randf() * cum[cum.size() - 1],
			"speed": _rng.randf_range(7.0, 11.0), "dir": 1.0 if i % 2 == 0 else -1.0})
	for i in cutters:
		var li := 0
		var cum: PackedFloat32Array = _lanes[li][1]
		_ships.append({"type": "cutter", "lane": li, "s": _rng.randf() * cum[cum.size() - 1],
			"speed": _rng.randf_range(5.0, 8.0), "dir": 1.0 if i % 2 == 0 else -1.0, "offset": _rng.randf_range(-30, 30)})
	var east: PackedVector2Array = _lanes[0][0]
	for i in fishing:
		var anchor: Vector2 = east[_rng.randi_range(0, east.size() - 1)] + Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-30, 30))
		_ships.append({"type": "fishing", "center": anchor, "phase": _rng.randf() * TAU, "r": _rng.randf_range(6, 16)})
	for i in _ferries.size():
		_ships.append({"type": "ferry", "ferry": i, "phase": _rng.randf()})


func _lane_pos(li: int, s: float, offset: float = 0.0) -> Array:
	var pts: PackedVector2Array = _lanes[li][0]
	var cum: PackedFloat32Array = _lanes[li][1]
	var total: float = cum[cum.size() - 1]
	s = fposmod(s, maxf(total, 1.0))
	var i := 1
	while i < cum.size() - 1 and cum[i] < s:
		i += 1
	var seg := maxf(cum[i] - cum[i - 1], 0.001)
	var f := (s - cum[i - 1]) / seg
	var a: Vector2 = pts[i - 1]
	var b: Vector2 = pts[i]
	var dir := (b - a).normalized()
	return [a.lerp(b, f) + dir.orthogonal() * offset, dir]


func _process(delta: float) -> void:
	t += delta
	for sh in _ships:
		if sh.has("lane"):
			sh["s"] += sh["speed"] * sh["dir"] * delta
	queue_redraw()


## The raid forecast's likely approach ("North-East", "West" ...), or "" for none.
func set_estimate(sector: String) -> void:
	if sector == _estimate:
		return
	_estimate = sector
	_estimate_layer.queue_redraw()


## Where an approach sector lies from the board's centre: east 0, south PI / 2 (y points down),
## west PI, north -PI / 2; INF for anything else.
static func estimate_angle(sector: String) -> float:
	return _SECTORS.get(sector.to_lower(), INF)


func _draw() -> void:
	if _tile_mesh == null:
		var span := Pieces.HEX_W * Pieces.CIVIL
		var m: Dictionary = Palette.MATERIALS["civil"]
		var a := CanvasBatcher.new()
		Pieces.tile(a, Pieces.Shape.SQUARE, Vector2.ZERO, span, m["face"])
		_tile_mesh = a.build()
		var b := CanvasBatcher.new()
		Glyphs.draw(b, "ship", "civil", Vector2.ZERO, span * 0.66, m["ink"])
		_glyph_mesh = b.build()
	for sh in _ships:
		match sh["type"]:
			"fishing":
				var p: Vector2 = sh["center"] + Vector2(cos(t * 0.05 + sh["phase"]), sin(t * 0.04 + sh["phase"])) * sh["r"]
				_boat(p, sh["phase"] + t * 0.05)
			"ferry":
				var fr: Array = _ferries[sh["ferry"]]
				var k := 0.5 - 0.5 * cos(t * 0.06 + sh["phase"] * TAU)
				var dirv: Vector2 = (fr[1] - fr[0]).normalized()
				var going := sin(t * 0.06 + sh["phase"] * TAU) >= 0.0
				_boat((fr[0] as Vector2).lerp(fr[1], k), (dirv if going else -dirv).angle())
			_:
				var lp := _lane_pos(sh["lane"], sh["s"], sh.get("offset", 0.0))
				var dir: Vector2 = lp[1] * sh["dir"]
				_boat(lp[0], dir.angle())
	_draw_lights()


func _boat(p: Vector2, heading: float) -> void:
	draw_mesh(_tile_mesh, null, Transform2D(0.0, p))
	draw_mesh(_glyph_mesh, null, Transform2D(heading + PI * 0.5, p))


## After dark: the lighthouse's turning beam, and the red lights blinking on masts and turbines.
func _draw_lights() -> void:
	if MapView.dark <= 0.0:
		return
	var k := clampf(MapView.dark / 0.25, 0.0, 1.0)
	var lh: Vector2i = env.get("lighthouse", Hex.INVALID)
	if lh != Hex.INVALID:
		var lamp := MapView.lighthouse_point(tiles, lh) + Vector2(0, -17.5)
		for j in 2:
			var dir := Vector2.RIGHT.rotated(t * 0.8 + j * PI)
			var side := dir.orthogonal() * 10.0
			var tip := dir * 170.0
			draw_colored_polygon(PackedVector2Array([lamp, lamp + tip + side, lamp + tip - side]), Color(Palette.BONE, 0.05 * k))
			draw_colored_polygon(PackedVector2Array([lamp, lamp + tip * 0.5 + side * 0.35, lamp + tip * 0.5 - side * 0.35]), Color(Palette.BONE, 0.06 * k))
		_glow(lamp, Palette.BONE, k)
	for h in env.get("masts", []):
		if _blink(1.6, 0.35, float(h.x)):
			_glow(MapView.top_center(tiles, h) + Vector2(10, -16), Palette.SIGNAL_RED, 0.9 * k)
	var n := 0
	for h in env.get("windfarm", []):
		for p in MapView.turbine_spots(h):
			if _blink(2.0, 0.25, n * 0.37):
				_glow(p + Vector2(0, -12), Palette.SIGNAL_RED, 0.8 * k)
			n += 1


func _blink(period: float, on: float, phase: float) -> bool:
	return fposmod(t / period + phase, 1.0) < on


func _glow(p: Vector2, col: Color, k: float) -> void:
	draw_circle(p, 4.0, Color(col, 0.18 * k))
	draw_circle(p, 1.2, Color(col, 0.95 * k))


## The forecast's estimate: a dashed teal arc across the likely approach at the board's edge, an
## arrow pointing in and a "?".
func _draw_estimate(l: DrawLayer) -> void:
	var a := estimate_angle(_estimate)
	if is_inf(a) or _bounds.size == Vector2.ZERO:
		return
	var c := _bounds.get_center()
	var d := Vector2.RIGHT.rotated(a)
	var half := _bounds.size * 0.5
	var r := minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001)) * 0.94
	var col := Color(Palette.TEAL, 0.85)
	var span := 0.22
	var steps := 14
	for i in range(0, steps, 2):
		var a0 := a - span + 2.0 * span * i / steps
		var a1 := a - span + 2.0 * span * (i + 1) / steps
		l.draw_line(c + Vector2.RIGHT.rotated(a0) * r, c + Vector2.RIGHT.rotated(a1) * r, col, 2.0, true)
	var p := c + d * r
	var tip := p - d * 26.0
	l.draw_line(p, tip, col, 2.0, true)
	l.draw_colored_polygon(PackedVector2Array([tip - d * 7.0, tip + d.orthogonal() * 5.0, tip - d.orthogonal() * 5.0]), col)
	var font: Font = UITheme.font_bold if UITheme.font_bold != null else ThemeDB.fallback_font
	var w := font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	l.draw_string(font, p + d * 16.0 + Vector2(-w * 0.5, 7.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(Palette.TEAL, 0.95))
