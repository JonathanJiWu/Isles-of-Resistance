class_name AircraftNode
extends Node2D
## An enemy aircraft on the board: a red diamond token (see Pieces) with its glyph turned to its
## heading, a speed leader and a trail of history dots, all projected in red. The token is drawn
## once into a child layer and drawn again only when its heading changes.

var id := -1
var kind := ""
var heading := PI
var hp := 1
var max_hp := 1
var high := true
var hovered := false
var history: Array = []   # its last positions, oldest first, one per move (see HISTORY)
var _dying := false
var _shown := true
var _fade_tween: Tween
var _piece: DrawLayer
var _drawn_heading := INF
var _drawn_key := []   # what _draw last drew from; it draws again only when this changes

## Small diamonds: drones, decoys, loitering munitions and missiles; everything else is large.
const SMALL := ["drone", "decoy", "kitefang", "missile"]
const HISTORY := 5
## Half the wingspan in world units, where the art kit marks navigation lights on its templates.
## Kept for the art kit until it is rewritten for the new art pipeline.
const WINGSPAN := {"bomber": 15.0, "fighter": 9.0, "drone": 8.0, "stealth": 14.0, "gunship": 0.0, "missile": 0.0,
	"decoy": 8.0, "kitefang": 0.0, "jammer": 9.5, "aew": 13.0}


func setup(e: Dictionary) -> void:
	id = e["id"]
	kind = e["kind"]
	hp = e["hp"]
	max_hp = e["max_hp"]
	high = Defs.ENEMIES[kind]["alt"] == "high"
	heading = PI
	if _piece == null:
		_piece = DrawLayer.new()
		_piece.batched = true
		_piece.show_behind_parent = true
		_piece.draw_fn = _draw_piece
		add_child(_piece)


## The token's width: corner to corner of its diamond.
func span() -> float:
	return Pieces.HEX_W * (Pieces.DIAMOND_SMALL if SMALL.has(kind) else Pieces.DIAMOND_LARGE)


## How far the speed leader reaches beyond the token: longer for faster aircraft.
static func leader_length(p_kind: String) -> float:
	return 8.0 + 6.0 * float(Defs.ENEMIES[p_kind]["speed"])


## Whether the token, drawn at heading `drawn`, must be drawn again for heading `now`.
static func needs_redraw(drawn: float, now: float) -> bool:
	return is_inf(drawn) or absf(wrapf(now - drawn, -PI, PI)) > 0.03


static func jitter(p_id: int) -> Vector2:
	var a := p_id * 2.39996
	return Vector2(cos(a), sin(a)) * (6.0 + float(p_id % 3) * 3.0)


func set_shown(v: bool, fade: float = 0.25) -> void:
	if v == _shown:
		return
	_shown = v
	if _fade_tween:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 1.0 if v else 0.0, fade)
	if v:
		visible = true
	else:
		_fade_tween.tween_callback(func(): visible = false)


func force_shown(v: bool) -> void:
	if _fade_tween:
		_fade_tween.kill()
	_shown = v
	visible = v
	modulate.a = 1.0 if v else 0.0


func fly_to(target: Vector2, dur: float) -> void:
	history.append(position)
	while history.size() > HISTORY:
		history.pop_front()
	if not is_inside_tree() or dur <= 0.0:
		if target.distance_to(position) > 0.5:
			heading = (target - position).angle()
		position = target
		return
	if target.distance_to(position) > 0.5:
		var want := (target - position).angle()
		var tw0 := create_tween()
		tw0.tween_method(func(a): heading = a, heading, heading + wrapf(want - heading, -PI, PI), minf(dur * 0.4, 0.2))
	var tw := create_tween()
	tw.tween_property(self, "position", target, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func flash() -> void:
	var t := Effects.hit_tint(Color(2.5, 2.0, 1.5))
	modulate = Color(t.r, t.g, t.b, modulate.a)
	create_tween().tween_property(self, "modulate", Color(1, 1, 1, modulate.a), 0.25)


func die() -> void:
	_dying = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "rotation", rotation + (5.0 if id % 2 == 0 else -5.0), 1.0)
	tw.tween_property(self, "scale", Vector2(0.25, 0.25), 1.0).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position", position + Vector2(10, 40), 1.0).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 1.0).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)


func depart() -> void:
	_dying = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)


func _process(_delta: float) -> void:
	if needs_redraw(_drawn_heading, heading) and _piece != null:
		_piece.queue_redraw()
	var key := [position, heading, hovered, hp, max_hp, history.size(), _dying]
	if key != _drawn_key:
		_drawn_key = key
		queue_redraw()


func _draw_piece(l) -> void:
	_drawn_heading = heading
	Pieces.token(l, Vector2.ZERO, span(), "hostile", "enemy", kind, heading)


func _draw() -> void:
	var sp := span()
	var red := Palette.SIGNAL_RED
	if not _dying:
		var n := history.size()
		for i in n:
			draw_circle(history[i] - position, 2.0, Color(red, 0.2 + 0.5 * float(i + 1) / (n + 1)))
		var dir := Vector2.RIGHT.rotated(heading)
		var a := dir * sp * 0.55
		var b := dir * (sp * 0.55 + leader_length(kind))
		draw_line(a, b, red, 1.6, true)
		draw_colored_polygon(PackedVector2Array([b + dir * 5.0, b + dir.orthogonal() * 3.2, b - dir.orthogonal() * 3.2]), red)
	if hovered:
		draw_arc(Vector2.ZERO, sp * 0.62, 0, TAU, 32, Color(Color.WHITE, 0.9), 1.4, true)
	if hp < max_hp and not _dying:
		Pieces.pips(self, Vector2(0, sp * 0.5 + 3.0), hp, max_hp, sp / 46.0)
