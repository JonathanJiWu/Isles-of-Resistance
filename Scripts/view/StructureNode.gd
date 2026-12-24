class_name StructureNode
extends Node2D
## A player site on the board: a counter (see Pieces) whose glyph says what it does and whose numbers
## band gives its strength and its reach or yield. The counter at rest is drawn once into a child
## layer; health pips, its marker chit, the selection lift, targeting arcs and its name are drawn on
## top every frame.

var id := -1
var kind := ""
var label := ""
var label_dy := 0.0       # how far the name drops below its usual line to clear a neighbour's (see layout_names)
var show_name := true     # false when a names layer above all the pieces draws it (see draw_names)
var show_sub := true      # the capital's or foundry's second line (see layout_names)
var hp := 1
var max_hp := 1
var targeted := false
var order_ready := false         # an order is available here (train, commission, strike)
var foundry := false
## The figures the numbers band prints (GameState.counter_numbers); the kind's own until set.
var numbers := PackedStringArray():
	set(v):
		if v != numbers:
			numbers = v
			if _base != null:
				_base.queue_redraw()
			queue_redraw()
var marker := "":                # "", "damaged", "setup" or "empty" (see marker_for)
	set(v):
		if v != marker:
			marker = v
			queue_redraw()
## A selected site's counter is picked up: lifted LIFT inside white corner brackets.
var selected := false:
	set(v):
		if v != selected:
			selected = v
			if _base != null:
				_base.queue_redraw()
			queue_redraw()
var _t := 0.0
var _base: DrawLayer

const LABEL_Y := 39.0          # where a structure's name sits: its baseline, below the structure
const SUB_SIZE := 9            # the second line under the capital's and the foundry's names
const LIFT := 6.0


## The font size of a structure's name, or 0 for structures that show none.
static func label_size(p_kind: String) -> int:
	match p_kind:
		"capital":
			return 13
		"city":
			return 12
		"power", "cable":
			return 11
	return 0


## A kind's numbers before terrain and research (the art kit's references, and a counter whose site
## the game hasn't given figures yet): strength on the left; on the right its yield ("+" supplies per
## turn) when it has one, else its weapon reach ("R" and hexes), else how far it sees. In play the
## game sets each counter's own figures (GameState.counter_numbers).
static func counter_numbers(p_kind: String) -> PackedStringArray:
	var d: Dictionary = Defs.STRUCTURES.get(p_kind, {})
	var right := ""
	if int(d.get("income", 0)) > 0:
		right = "+%d" % int(d["income"])
	elif d.has("range"):
		right = "R%d" % int(d["range"])
	else:
		right = "R%d" % int(d.get("vision", 0))
	return PackedStringArray([str(int(d.get("hp", 0))), right])


## The marker a site's counter carries, the most urgent first.
static func marker_for(p_hp: int, p_max: int, setting_up: bool, out_of_interceptors: bool) -> String:
	if out_of_interceptors:
		return "empty"
	if setting_up:
		return "setup"
	if float(p_hp) / maxf(1.0, float(p_max)) < 0.6:
		return "damaged"
	return ""


## Places neighbouring structures' names so they never overlap. Takes [{id, pos, text, size}] and
## returns {id: how far that name drops below its usual line}. The capital keeps its place first,
## then cities, then the power station and cable landing; a name that would overlap one already
## placed drops a line at a time.
static func layout_labels(tags: Array) -> Dictionary:
	var font := label_font()
	var order := tags.duplicate()
	order.sort_custom(func(a, b): return int(a["size"]) > int(b["size"]) if int(a["size"]) != int(b["size"]) else int(a["id"]) < int(b["id"]))
	var placed: Array = []
	var out := {}
	for t in order:
		var fs: int = t["size"]
		var w := label_width(font, String(t["text"]), fs)
		var dy := 0.0
		var sub: bool = t.get("sub", false)
		var r := label_rect(t["pos"], w, fs, dy, sub)
		for i in 6:
			if not _overlaps(r, placed):
				break
			dy += fs + 2.0
			r = label_rect(t["pos"], w, fs, dy, sub)
		placed.append(r)
		out[t["id"]] = dy
	return out


## The font of names and signs on the map (loaded directly where the interface theme isn't set up).
static func label_font() -> Font:
	return UITheme.font_label if UITheme.font_label != null else load("res://Assets/fonts/BarlowCondensed-SemiBold.ttf")


## How wide a name is on the map, including its outline.
static func label_width(font: Font, text: String, fs: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0


## The box a name covers: centred under the structure, its baseline LABEL_Y (plus dy) below it;
## `sub` adds the second line the capital and the foundry carry.
static func label_rect(pos: Vector2, width: float, fs: int, dy: float, sub := false) -> Rect2:
	return Rect2(pos + Vector2(-width * 0.5, LABEL_Y + dy - fs), Vector2(width, fs + 4.0 + (SUB_SIZE + 2.0 if sub else 0.0)))


## The colour of a structure's name.
func name_color() -> Color:
	if kind == "capital":
		return Defs.GOLD
	if kind == "city":
		return Palette.TEXT
	return Color(Palette.STEEL_SILVER, 0.9)


## Draws these structures' names onto one layer that sits above every piece, so a neighbour's
## counter can never cover a name. Each node's own name is turned off (show_name) when this is used.
static func draw_names(ci: CanvasItem, nodes: Array) -> void:
	for n in nodes:
		if is_instance_valid(n) and n.visible and label_size(n.kind) > 0 and n.label != "":
			n.draw_name(ci, n.position)


## Lays out the names of these structure nodes (see layout_labels).
static func layout_names(nodes: Array) -> void:
	var tags: Array = []
	for i in nodes.size():
		var n: StructureNode = nodes[i]
		if label_size(n.kind) > 0 and n.label != "":
			tags.append({"id": i, "pos": n.position, "text": n.label, "size": label_size(n.kind), "sub": n.subtitle() != ""})
	var drops := layout_labels(tags)
	for t in tags:
		var n: StructureNode = nodes[t["id"]]
		var dy: float = drops[t["id"]]
		if not is_equal_approx(n.label_dy, dy):
			n.label_dy = dy
			n.queue_redraw()
	# The names sit above every piece, so a second line prints only where it clears every other
	# counter; without it the capital still reads by its gold counter and ring, and its panel says.
	for n in nodes:
		if not is_instance_valid(n) or n.subtitle() == "":
			continue
		var r: Rect2 = n.sub_rect()
		var clear := true
		for o in nodes:
			if o != n and is_instance_valid(o) and r.intersects(o.counter_rect()):
				clear = false
				break
		if clear != n.show_sub:
			n.show_sub = clear
			n.queue_redraw()


static func _overlaps(r: Rect2, others: Array) -> bool:
	for o in others:
		if r.intersects(o):
			return true
	return false


func setup(s: Dictionary) -> void:
	id = s["id"]
	kind = s["kind"]
	label = s.get("name", "")
	hp = s["hp"]
	max_hp = s["max_hp"]
	foundry = s.get("foundry", false)
	_t = randf() * 10.0
	if _base == null:
		_base = DrawLayer.new()
		_base.show_behind_parent = true
		_base.batched = true
		_base.draw_fn = _draw_base
		add_child(_base)
	_base.queue_redraw()
	set_process(true)


## The counter's width: the capital and the foundry are larger.
func span() -> float:
	if kind == "capital":
		return Pieces.HEX_W * Pieces.CAPITAL
	if foundry:
		return Pieces.HEX_W * Pieces.FOUNDRY
	return Pieces.HEX_W * Pieces.COUNTER


## What the capital's and the foundry's second name line says.
## The counter's box on the board (at rest).
func counter_rect() -> Rect2:
	var sp := span()
	return Rect2(position - Vector2(sp, sp) * 0.5, Vector2(sp, sp))


## The box the second line covers under the name, where it is drawn.
func sub_rect() -> Rect2:
	var w := label_width(label_font(), subtitle(), SUB_SIZE)
	var base := position.y + LABEL_Y + label_dy + SUB_SIZE + 3.0
	return Rect2(position.x - w * 0.5, base - SUB_SIZE, w, SUB_SIZE + 3.0)


func subtitle() -> String:
	if kind == "capital":
		return "CAPITAL · OBJECTIVE"
	if foundry:
		return "FOUNDRY · SCIENCE PARK" if Defs.real else "FOUNDRY · GLASS SHIELD"
	return ""


## Picks up supplied glyphs (or their removal) and redraws.
func refresh_art() -> void:
	if _base != null:
		_base.queue_redraw()
	queue_redraw()


func appear() -> void:
	scale = Vector2(0.2, 0.2)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_hp(p_hp: int, p_max: int) -> void:
	if p_hp == hp and p_max == max_hp:
		return
	hp = p_hp
	max_hp = p_max
	queue_redraw()


func flash() -> void:
	modulate = Effects.hit_tint(Color(2.2, 0.8, 0.7))
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.35)


func _process(delta: float) -> void:
	_t += delta
	if targeted or order_ready:
		queue_redraw()


func _draw_counter(ci, lift: float) -> void:
	Pieces.counter(ci, Vector2.ZERO, span(), Pieces.material_for(kind, foundry), "foundry" if foundry else kind,
		numbers if numbers.size() == 2 else counter_numbers(kind), lift, foundry)


## The counter at rest, drawn once (a selected counter is drawn lifted in _draw instead).
func _draw_base(l) -> void:
	if not selected:
		_draw_counter(l, 0.0)


func _draw() -> void:
	var sp := span()
	if kind == "capital":
		var r := sp * 0.86
		for i in 24:
			if i % 2 == 0:
				draw_arc(Vector2(0, 2), r, TAU * i / 24.0, TAU * (i + 1) / 24.0, 4, Color(Palette.MEDAL_GOLD, 0.85), 1.4, true)
	var lift := LIFT if selected else 0.0
	if selected:
		_draw_counter(self, lift)
		var h := sp * 0.5 + 5.0
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var corner := Vector2(c.x * h, c.y * h - lift)
			draw_line(corner, corner - Vector2(c.x * 6.0, 0), Color.WHITE, 1.8)
			draw_line(corner, corner - Vector2(0, c.y * 6.0), Color.WHITE, 1.8)
	var bottom := sp * 0.5 + Pieces.edge(sp) + 2.0
	if hp < max_hp or kind == "capital":
		Pieces.pips(self, Vector2(0, bottom), hp, max_hp, sp / 40.0)
	if marker != "":
		Pieces.chit(self, Vector2(sp * 0.39, -sp * 0.41 - lift), sp * 0.37, marker)
	if order_ready:
		var bob := sin(_t * 3.0) * 2.0
		var p := Vector2(0, -sp * 0.5 - 10.0 - lift + bob)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -3), p + Vector2(0, 2), p + Vector2(5, -3), p + Vector2(0, -8)]), Color(Palette.COBALT, 0.95))
		draw_polyline(PackedVector2Array([p + Vector2(-5, -3), p + Vector2(0, 2), p + Vector2(5, -3), p + Vector2(0, -8), p + Vector2(-5, -3)]), Color(1, 1, 1, 0.9), 1.0, true)
	if targeted:
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		var tr := sp * 0.78 + pulse * 2.0
		var col := Color(Defs.ENEMY_COLOR, 0.55 + 0.35 * pulse)
		for k in 4:
			var a := k * PI * 0.5 + PI * 0.25
			draw_arc(Vector2.ZERO, tr, a - 0.35, a + 0.35, 6, col, 2.0, true)
	if show_name and label_size(kind) > 0 and label != "":
		draw_name(self, Vector2.ZERO)


## The name printed under the counter, and the capital's or the foundry's second line.
func draw_name(ci: CanvasItem, at: Vector2) -> void:
	var y := LABEL_Y + label_dy
	EntityNodes.outlined_text(ci, at + Vector2(0, y), label, label_size(kind), name_color())
	var sub := subtitle()
	if sub != "" and show_sub:
		EntityNodes.outlined_text(ci, at + Vector2(0, y + SUB_SIZE + 3.0), sub, SUB_SIZE, Palette.MEDAL_GOLD if kind == "capital" else Palette.NEON_PINK)
