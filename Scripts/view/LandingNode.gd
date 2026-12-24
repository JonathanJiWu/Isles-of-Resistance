class_name LandingNode
extends Node2D
## An enemy landing group: one large hostile diamond token (the landing glyph) with its target and
## ETA, or at its last-seen position a printed dashed outline.
## Shows a ghost at its last known position when out of sight.

var id := -1
var hp := 1
var max_hp := 1
var eta := 0
var label := ""
var ghost := false
var heading := PI
var _t := 0.0


func setup(lg: Dictionary) -> void:
	id = lg["id"]
	hp = lg["hp"]
	max_hp = lg["max_hp"]
	label = lg["name"]
	_t = randf() * 5.0


func move_to(target: Vector2, dur: float) -> void:
	if target.distance_to(position) > 0.5:
		heading = (target - position).angle()
	create_tween().tween_property(self, "position", target, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func flash() -> void:
	modulate = Effects.hit_tint(Color(2.2, 1.6, 1.2))
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.3)


func sink() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 1.6)
	tw.tween_property(self, "scale", Vector2(0.7, 0.7), 1.6)
	tw.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## The ships of a landing group, by role (each has a recognition-drawing slot, ships/landing_<role>).
const SHIPS := ["assault", "ship", "escort"]


## The token's width: a larger diamond than an aircraft's.
static func span() -> float:
	return Pieces.HEX_W * Pieces.DIAMOND_LARGE * 1.2


func _draw() -> void:
	draw_into(self)


func draw_into(ci) -> void:
	var sp := span()
	var txt := "%s · ETA %d" % [label, eta] if not ghost else "%s (last seen)" % label
	if ghost:
		Pieces.outline(ci, Pieces.Shape.DIAMOND, Vector2.ZERO, sp, Color(Palette.SIGNAL_RED, 0.9))
		Glyphs.draw(ci, "ship", "landing", Vector2.ZERO, sp * 0.5, Color(Palette.SIGNAL_RED, 0.9), heading + PI * 0.5)
	else:
		ci.draw_arc(Vector2.ZERO, sp * 0.68, 0, TAU, 32, Color(Defs.ENEMY_COLOR, 0.25 + 0.15 * sin(_t * 2.5)), 2.0, true)
		Pieces.token(ci, Vector2.ZERO, sp, "hostile", "ship", "landing", heading)
		if hp < max_hp:
			Pieces.pips(ci, Vector2(0, sp * 0.5 + 3.0), hp, max_hp, sp / 46.0)
	EntityNodes.outlined_text(ci, Vector2(0, sp * 0.5 + 14.0), txt, 11, Color(1.0, 0.6, 0.6, 0.95))
