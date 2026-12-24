class_name CarrierNode
extends Node2D
## An enemy carrier: a large hostile diamond token in plain sight, or, at its last-seen position, a
## printed dashed outline with its glyph (a stale contact is never a tile).

var id := -1
var hp := 1
var max_hp := 1
var ghost := false
var seen_ago := 0
var _t := 0.0


func setup(c: Dictionary) -> void:
	id = c["id"]
	hp = c["hp"]
	max_hp = c["max_hp"]
	_t = randf() * 10.0


func move_to(target: Vector2, dur: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, "position", target, dur).set_trans(Tween.TRANS_SINE)


func flash() -> void:
	modulate = Color(2.2, 1.0, 0.8, modulate.a)
	create_tween().tween_property(self, "modulate", Color(1, 1, 1, modulate.a), 0.4)


func sink() -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "rotation", 0.5, 2.0)
	tw.tween_property(self, "scale", Vector2(0.7, 0.7), 2.0)
	tw.tween_property(self, "modulate:a", 0.0, 2.0)
	tw.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## The token's width: a larger diamond than an aircraft's.
static func span() -> float:
	return Pieces.HEX_W * Pieces.DIAMOND_LARGE * 1.2


func _draw() -> void:
	draw_into(self)


func draw_into(ci) -> void:
	var sp := span()
	if ghost:
		Pieces.outline(ci, Pieces.Shape.DIAMOND, Vector2.ZERO, sp, Color(Palette.SIGNAL_RED, 0.9))
		Glyphs.draw(ci, "ship", "carrier", Vector2.ZERO, sp * 0.5, Color(Palette.SIGNAL_RED, 0.9), PI * 1.5)
		EntityNodes.outlined_text(ci, Vector2(0, sp * 0.5 + 12.0), "last seen %d turn%s ago" % [seen_ago, "" if seen_ago == 1 else "s"], 11, Color(1, 0.8, 0.8, 0.8))
		return
	Pieces.token(ci, Vector2.ZERO, sp, "hostile", "ship", "carrier", PI)
	if hp < max_hp:
		Pieces.pips(ci, Vector2(0, sp * 0.5 + 3.0), hp, max_hp, sp / 46.0)
