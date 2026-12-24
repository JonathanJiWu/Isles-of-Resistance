class_name UnitNode
extends Node2D
## One of the player's units on the board: a cobalt disc token (see Pieces) with its glyph turned to its
## heading. While it moves it leaves a spectral trail, six hairlines in the prismatic ramp.

var id := -1
var kind := ""
var heading := PI
var hp := 1
var max_hp := 1
var spent := false
var trail: Array = []   # recent positions while moving, oldest first (see TRAIL)
var _move_tween: Tween
var _last_pos := Vector2.INF
var _still := 0.0
var _drawn_key := []   # what _draw last drew from; it draws again only when this changes

const TRAIL := 18


func setup(u: Dictionary) -> void:
	id = u["id"]
	kind = u["kind"]
	heading = u.get("heading", PI)
	hp = u["hp"]
	max_hp = u["max_hp"]


func update_from(u: Dictionary) -> void:
	heading = u.get("heading", heading)
	hp = u["hp"]
	max_hp = u["max_hp"]
	spent = u["moved"] and (u["attacked"] or kind == "frigate")
	self_modulate.a = 0.55 if spent else 1.0


func move_to(target: Vector2, dur: float) -> void:
	if target.distance_to(position) > 1.0:
		heading = (target - position).angle()
	if _move_tween:
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.tween_property(self, "position", target, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func lunge(target: Vector2, dur: float, home: Vector2) -> void:
	if _move_tween:
		_move_tween.kill()
	heading = (target - home).angle() if target.distance_to(home) > 1.0 else heading
	var mid := home.lerp(target, 0.55)
	_move_tween = create_tween()
	_move_tween.tween_property(self, "position", mid, dur * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_move_tween.tween_property(self, "position", home, dur * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func flash() -> void:
	modulate = Effects.hit_tint(Color(2.2, 0.8, 0.7))
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.3)


func die() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "rotation", rotation + 4.0, 0.9)
	tw.tween_property(self, "scale", Vector2(0.3, 0.3), 0.9)
	tw.tween_property(self, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(queue_free)


## The token's width: a disc 0.36 of a hex across.
func span() -> float:
	return Pieces.HEX_W * Pieces.DISC


func _process(delta: float) -> void:
	if position.distance_to(_last_pos) > 2.0:
		if _last_pos != Vector2.INF:
			trail.append(_last_pos)
			while trail.size() > TRAIL:
				trail.pop_front()
		_last_pos = position
		_still = 0.0
	else:
		_still += delta
		if _still > 0.12 and not trail.is_empty():
			trail.pop_front()
			_still = 0.0
	var key := [position, heading, hp, max_hp, trail.size()]
	if key != _drawn_key:
		_drawn_key = key
		queue_redraw()


func _draw() -> void:
	if trail.size() > 1:
		var pts := PackedVector2Array()
		for p in trail:
			pts.append(p - position)
		pts.append(Vector2.ZERO)
		for i in Palette.RAMP.size():
			var o := (i - 2.5) * 1.3
			for j in range(1, pts.size()):
				var a := pts[j - 1]
				var b := pts[j]
				var n := (b - a).normalized().orthogonal()
				var k := float(j) / pts.size()
				draw_line(a + n * o, b + n * o, Color(Palette.RAMP[i], 0.85 * k), 1.2, true)
	Pieces.token(self, Vector2.ZERO, span(), "friendly", "unit", kind, heading)
	if hp < max_hp:
		Pieces.pips(self, Vector2(0, span() * 0.5 + 3.0), hp, max_hp, span() / 46.0)
