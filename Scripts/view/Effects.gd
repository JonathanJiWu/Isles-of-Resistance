class_name Effects
extends Node2D
## The fighting, drawn as projected light on the board: rings, spark lines, tracers and reticles. The
## player's shots are spectral hairlines (the prismatic ramp around a white core); the enemy's are red.
## A downed aircraft leaves a white circled cross that stays until the turn ends (clear_marks).

var speed := 1.0
var _parts: Array = []
var _shots: Array = []
var _beams: Array = []
var _texts: Array = []
var _rings: Array = []
var _anims: Array = []   # plug-in effect strips (fx/explosion ...), played once
var _marks: Array = []   # positions of aircraft downed this turn
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func clear_all() -> void:
	_parts.clear()
	_shots.clear()
	_beams.clear()
	_texts.clear()
	_rings.clear()
	_anims.clear()
	queue_redraw()


func busy() -> bool:
	return not (_shots.is_empty() and _beams.is_empty())


# --------------------------------------------------------------------------------------------
# Spawners
# --------------------------------------------------------------------------------------------

func _part(p: Vector2, v: Vector2, life: float, size: float, col: Color, grow: float = 0.0, drag: float = 2.0, kind: int = 0) -> void:
	_parts.append({"p": p, "v": v, "life": life, "max": life, "size": size, "col": col, "grow": grow, "drag": drag, "kind": kind})


## Plays a plug-in effect strip once, if the art is installed. Returns whether it did.
func _anim(key: String, p: Vector2, size: float) -> bool:
	if not Art.has(key):
		return false
	var m := Art.meta(key)
	var dur := float(m.get("duration", ArtSlots.spec(key).get("duration", 0.6)))
	if m.has("fps"):
		dur = Art.frames(key) / maxf(1.0, float(m["fps"]))
	_anims.append({"key": key, "p": p, "s": size, "life": dur, "max": dur, "flip": _rng.randf() < 0.5})
	return true


## Reduce flashing: no explosion flashes or lightning, and hits tint gently instead of flashing.
## Settings sets it. It lives here so the map can be drawn without the Settings autoload (the
## headless tests and the art kit draw it).
static var reduce_flashing := false


## The colour a hit briefly tints a structure, unit or ship: a bright flash, or with Reduce
## flashing on, a gentle tint that never gets brighter than the picture itself.
static func hit_tint(bright: Color) -> Color:
	return Color(1.15, 0.92, 0.88) if reduce_flashing else bright


## A burst of projected light: an expanding ring in `col`, a quick white one inside it (left out with
## Reduce flashing) and short spark lines.
func burst(p: Vector2, size: float, col: Color) -> void:
	_rings.append({"p": p, "r0": 4.0 * size, "r1": 30.0 * size, "life": 0.45, "max": 0.45, "col": Color(col, 0.9)})
	if not reduce_flashing:
		_rings.append({"p": p, "r0": 2.0 * size, "r1": 16.0 * size, "life": 0.22, "max": 0.22, "col": Color(1, 1, 1, 0.9)})
	for i in int(8 * maxf(0.5, size)):
		var a := _rng.randf() * TAU
		_part(p, Vector2.RIGHT.rotated(a) * _rng.randf_range(60.0, 150.0) * size, _rng.randf_range(0.25, 0.45), 1.4, col.lerp(Color.WHITE, 0.3), 0.0, 3.5, 1)


func explosion(p: Vector2, size: float = 1.0) -> void:
	if not _anim("fx/explosion", p, size):
		burst(p, size, Palette.AMBER)


## The destruction of a site: a larger burst with a red ring; its counter turns to its grey back.
func demolition(p: Vector2, size: float = 1.0) -> void:
	if not _anim("fx/demolition", p, size):
		burst(p, 1.6 * size, Palette.AMBER)
		_rings.append({"p": p, "r0": 10.0, "r1": 70.0 * size, "life": 0.7, "max": 0.7, "col": Color(Palette.SIGNAL_RED, 0.8)})


## A flak shell bursting in the air: a small white ring and four sparks.
func airburst(p: Vector2) -> void:
	var off := Vector2(_rng.randf_range(-10, 10), _rng.randf_range(-10, 10))
	if _anim("fx/airburst", p + off, 1.0):
		return
	_rings.append({"p": p + off, "r0": 1.0, "r1": 9.0, "life": 0.25, "max": 0.25, "col": Color(1, 1, 1, 0.85)})
	for i in 4:
		var a := TAU * i / 4.0 + _rng.randf() * 0.6
		_part(p + off, Vector2.RIGHT.rotated(a) * 60.0, 0.2, 1.2, Color(1, 1, 1, 0.9), 0.0, 3.0, 1)


func splash(p: Vector2) -> void:
	if _anim("fx/splash", p, 1.0):
		return
	_rings.append({"p": p, "r0": 3.0, "r1": 16.0, "life": 0.5, "max": 0.5, "col": Color(Palette.BONE, 0.7)})
	for i in 6:
		var a := _rng.randf_range(-PI * 0.9, -PI * 0.1)
		_part(p, Vector2.RIGHT.rotated(a) * _rng.randf_range(30, 70), 0.4, 1.2, Color(Palette.BONE, 0.8), 0.0, 2.5, 1)


## Where an aircraft was downed this turn: a white circled cross, until clear_marks().
func mark_splash(p: Vector2) -> void:
	_marks.append(p)
	queue_redraw()


func clear_marks() -> void:
	_marks.clear()
	queue_redraw()


func marks() -> Array:
	return _marks


func sparkle(p: Vector2, col: Color) -> void:
	for i in 12:
		var a := TAU * i / 12.0
		_part(p, Vector2.RIGHT.rotated(a) * 70.0, 0.6, 2.2, col, -2.0, 2.0, 1)
	_rings.append({"p": p, "r0": 6.0, "r1": 26.0, "life": 0.5, "max": 0.5, "col": col})


## A piece set down on the board (built, moved, trained, rebuilt): a brief cobalt ring.
func placed(p: Vector2) -> void:
	_rings.append({"p": p, "r0": 8.0, "r1": 30.0, "life": 0.5, "max": 0.5, "col": Color(Palette.COBALT, 0.8)})


## A reticle closing on a target: a white ring with four ticks that tightens as it fades.
func reticle(p: Vector2) -> void:
	_rings.append({"p": p, "r0": 18.0, "r1": 11.0, "life": 0.55, "max": 0.55, "col": Color(1, 1, 1, 0.95), "ticks": true})


func ring(p: Vector2, r0: float, r1: float, dur: float, col: Color) -> void:
	_rings.append({"p": p, "r0": r0, "r1": r1, "life": dur, "max": dur, "col": col})


func float_text(p: Vector2, text: String, col: Color, size: int = 16) -> void:
	# Readable at any animation speed: at least 0.8 s on screen.
	var life := 1.2 * maxf(1.0, speed / 1.5)
	_texts.append({"p": p + Vector2(_rng.randf_range(-6, 6), -14), "text": text, "col": col, "life": life, "max": life, "size": size})


## Generic projectile. kind: tracer | missile | bomb | rocket | flak
## `dur` is in real seconds (callers already divide by the animation speed), so it is converted to
## effect time here, which runs `speed` times faster.
## `spectral`: one of the player's shots, drawn as a white core with ramp fringes.
func projectile(kind: String, a: Vector2, b: Vector2, dur: float, col: Color, on_hit: Callable = Callable(), arc: float = 0.0, spectral := false) -> void:
	_shots.append({"kind": kind, "a": a, "b": b, "t": 0.0, "dur": maxf(dur * speed, 0.01), "col": col, "on_hit": on_hit, "arc": arc, "spectral": spectral})


func beam(a: Vector2, b: Vector2, col: Color, dur: float = 0.25, spectral := false) -> void:
	_beams.append({"a": a, "b": b, "col": col, "life": dur, "max": dur, "spectral": spectral})


# --------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var d := delta * speed
	if _parts.is_empty() and _shots.is_empty() and _beams.is_empty() and _texts.is_empty() and _rings.is_empty() and _anims.is_empty():
		return
	for i in range(_anims.size() - 1, -1, -1):
		_anims[i]["life"] -= d
		if _anims[i]["life"] <= 0.0:
			_anims.remove_at(i)
	for i in range(_parts.size() - 1, -1, -1):
		var q: Dictionary = _parts[i]
		q["life"] -= d
		if q["life"] <= 0.0:
			_parts.remove_at(i)
			continue
		q["p"] += q["v"] * d
		q["v"] *= maxf(0.0, 1.0 - q["drag"] * d)
		q["size"] = maxf(0.3, q["size"] + q["grow"] * d)
	var hits: Array = []
	for i in range(_shots.size() - 1, -1, -1):
		var s: Dictionary = _shots[i]
		s["t"] += d
		var k: float = s["t"] / s["dur"]
		if k >= 1.0:
			_shots.remove_at(i)
			hits.append(s["on_hit"])
	for i in range(_beams.size() - 1, -1, -1):
		_beams[i]["life"] -= d
		if _beams[i]["life"] <= 0.0:
			_beams.remove_at(i)
	for i in range(_texts.size() - 1, -1, -1):
		var tx: Dictionary = _texts[i]
		tx["life"] -= d
		tx["p"] += Vector2(0, -28) * d
		if tx["life"] <= 0.0:
			_texts.remove_at(i)
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i]["life"] -= d
		if _rings[i]["life"] <= 0.0:
			_rings.remove_at(i)
	for cb in hits:
		if cb is Callable and cb.is_valid():
			cb.call()
	queue_redraw()


func _shot_pos(s: Dictionary, k: float) -> Vector2:
	var a: Vector2 = s["a"]
	var b: Vector2 = s["b"]
	var p := a.lerp(b, k)
	if s["arc"] != 0.0:
		p.y -= sin(k * PI) * s["arc"]
	return p


## A white core with two fringes from the ramp: the player's light.
func _spectral(a: Vector2, b: Vector2, alpha: float, w := 1.4) -> void:
	var n := (b - a).normalized().orthogonal() * (w * 0.9)
	draw_line(a + n, b + n, Color(Palette.RAMP[0], 0.8 * alpha), w * 0.8, true)
	draw_line(a - n, b - n, Color(Palette.RAMP[4], 0.8 * alpha), w * 0.8, true)
	draw_line(a, b, Color(1, 1, 1, alpha), w, true)


func _draw() -> void:
	for p in _marks:
		draw_arc(p, 9.0, 0, TAU, 24, Color(1, 1, 1, 0.9), 1.4, true)
		draw_line(p + Vector2(-4.5, -4.5), p + Vector2(4.5, 4.5), Color(1, 1, 1, 0.9), 1.6, true)
		draw_line(p + Vector2(4.5, -4.5), p + Vector2(-4.5, 4.5), Color(1, 1, 1, 0.9), 1.6, true)
	for a in _anims:
		var k := 1.0 - float(a["life"]) / float(a["max"])
		var n := Art.frames(a["key"])
		Art.draw(self, a["key"], a["p"], 0.0, a["s"], Color.WHITE, a["flip"], mini(n - 1, int(k * n)))
	for r in _rings:
		var k: float = 1.0 - r["life"] / r["max"]
		var col: Color = r["col"]
		var rr := lerpf(r["r0"], r["r1"], k)
		var rc := Color(col, col.a * (1.0 - k))
		draw_arc(r["p"], rr, 0, TAU, 32, rc, 2.0 * (1.0 - k) + 0.6, true)
		if r.get("ticks", false):
			for j in 4:
				var dv := Vector2.RIGHT.rotated(j * PI * 0.5)
				draw_line(r["p"] + dv * (rr + 2.0), r["p"] + dv * (rr + 7.0), rc, 1.6, true)
	for q in _parts:
		var k: float = q["life"] / q["max"]
		var col: Color = q["col"]
		col.a *= clampf(k * 1.5, 0.0, 1.0)
		if q["kind"] == 1:
			draw_line(q["p"], q["p"] - q["v"] * 0.03, col, q["size"], true)
		else:
			draw_circle(q["p"], q["size"], col)
	for s in _shots:
		var k: float = minf(s["t"] / s["dur"], 1.0)
		var pos := _shot_pos(s, k)
		var col: Color = s["col"]
		var spec: bool = s.get("spectral", false)
		match s["kind"]:
			"tracer", "flak":
				var tail := _shot_pos(s, maxf(k - 0.22, 0.0))
				if spec:
					_spectral(tail, pos, 0.9, 1.2)
				elif col.a > 0.0:
					draw_line(tail, pos, col, 1.6, true)
			"missile", "rocket":
				var tail := _shot_pos(s, maxf(k - 0.2, 0.0))
				if spec:
					_spectral(tail, pos, 0.95, 1.4)
					draw_circle(pos, 1.8, Color.WHITE)
				else:
					draw_line(tail, pos, Color(Palette.SIGNAL_RED, 0.9), 1.6, true)
					draw_circle(pos, 1.8, Palette.SIGNAL_RED)
			"ballistic":
				var tail := _shot_pos(s, maxf(k - 0.18, 0.0))
				draw_line(tail, pos, Color(Palette.SIGNAL_RED, 0.4), 4.0, true)
				draw_line(tail.lerp(pos, 0.5), pos, Color(Palette.AMBER, 0.95), 1.8, true)
				draw_circle(pos, 2.4, Color(1, 1, 1, 0.95))
			"boat":
				var dir2 := (s["b"] - s["a"]).normalized() as Vector2
				_spectral(pos - dir2 * 14.0, pos, 0.85, 1.2)
				draw_circle(pos, 1.8, Color.WHITE)
			"bomb":
				for j in 3:
					var kk := clampf(k - j * 0.1, 0.0, 1.0)
					var bp := _shot_pos(s, kk) + Vector2((j - 1) * 5.0, 0)
					draw_circle(bp, 2.0 * (1.0 - kk * 0.4), Palette.SIGNAL_RED)
			"jet":
				var dir := (s["b"] - s["a"]).normalized() as Vector2
				var ang := dir.angle()
				for j in 3:
					var off := Vector2(-10.0 * j, (j - 1) * 10.0).rotated(ang)
					Pieces.token(self, pos + off, Pieces.HEX_W * Pieces.DISC * 0.6, "friendly", "unit", "interceptor", ang)
	for b in _beams:
		var k: float = b["life"] / b["max"]
		var col: Color = b["col"]
		if b.get("spectral", false):
			_spectral(b["a"], b["b"], k, 2.0)
		else:
			draw_line(b["a"], b["b"], Color(col, 0.35 * k), 6.0 * k, true)
			draw_line(b["a"], b["b"], Color(col.lerp(Color.WHITE, 0.6), 0.9 * k), 1.6, true)
	for tx in _texts:
		var k: float = tx["life"] / tx["max"]
		var col: Color = tx["col"]
		col.a = clampf(k * 2.0, 0.0, 1.0)
		EntityNodes.outlined_text(self, tx["p"], tx["text"], tx["size"], col, UITheme.font_bold)
