class_name StructureNode
extends Node2D
## A player structure (installation, city or strategic infrastructure) on the map.
## The installation art is drawn once into a child layer (redrawn only when the damage stage
## changes); lights, moving parts, smoke, signs and the HP bar are drawn every frame on top.

var id := -1
var kind := ""
var label := ""
var label_dy := 0.0       # how far the name drops below its usual line to clear a neighbour's (see layout_names)
var hidden_signs: Array = []   # shop signs left out because they would cover a neighbour's name
var show_name := true     # false when a names layer above all the buildings draws it (see draw_names)
var hp := 1
var max_hp := 1
var targeted := false
var order_ready := false         # an order is available here (train, commission, strike)
var foundry := false
var info := {}
var _t := 0.0
var _signs: Array = []
var _base: DrawLayer
var _stage := 0
var _art := {}            # plug-in art for this structure (see Art.structure); {} = procedural
var _glow: DrawLayer      # additive lights overlay, when the art has one

const ART_SCALE := 1.22
const LABEL_Y := 39.0          # where a structure's name sits: its baseline, below the structure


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


## Places neighbouring structures' names so they never overlap. Takes [{id, pos, text, size}] and
## returns {id: how far that name drops below its usual line}. The capital keeps its place first,
## then cities, then the power station and cable landing; a name that would overlap one already
## placed drops a line at a time.
static func layout_labels(tags: Array) -> Dictionary:
	var font: Font = UITheme.font_semibold
	if font == null:
		font = load("res://Assets/fonts/ChakraPetch-SemiBold.ttf")
	var order := tags.duplicate()
	order.sort_custom(func(a, b): return int(a["size"]) > int(b["size"]) if int(a["size"]) != int(b["size"]) else int(a["id"]) < int(b["id"]))
	var placed: Array = []
	var out := {}
	for t in order:
		var fs: int = t["size"]
		var w := label_width(font, String(t["text"]), fs)
		var dy := 0.0
		var r := label_rect(t["pos"], w, fs, dy)
		for i in 6:
			if not _overlaps(r, placed):
				break
			dy += fs + 2.0
			r = label_rect(t["pos"], w, fs, dy)
		placed.append(r)
		out[t["id"]] = dy
	return out


## How wide a name is on the map, including its outline.
static func label_width(font: Font, text: String, fs: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0


## The box a name covers: centred under the structure, its baseline LABEL_Y (plus dy) below it.
static func label_rect(pos: Vector2, width: float, fs: int, dy: float) -> Rect2:
	return Rect2(pos + Vector2(-width * 0.5, LABEL_Y + dy - fs), Vector2(width, fs + 4.0))


## The colour of a structure's name.
func name_color() -> Color:
	if kind == "capital":
		return Defs.GOLD
	if kind == "city":
		return Color(0.92, 0.95, 0.98)
	return Color(0.75, 0.85, 0.95, 0.9)


## Draws these structures' names onto one layer that sits above every building, so a neighbour's
## artwork can never cover a name. Each node's own name is turned off (show_name) when this is used.
static func draw_names(ci: CanvasItem, nodes: Array) -> void:
	for n in nodes:
		if is_instance_valid(n) and n.visible and label_size(n.kind) > 0 and n.label != "":
			EntityNodes.outlined_text(ci, n.position + Vector2(0, LABEL_Y + n.label_dy), n.label, label_size(n.kind), n.name_color())


## Lays out the names of these structure nodes (see layout_labels), then leaves out any shop sign
## that would cover another structure's name: names are information, signs are decoration.
static func layout_names(nodes: Array) -> void:
	var font: Font = UITheme.font_semibold
	if font == null:
		font = load("res://Assets/fonts/ChakraPetch-SemiBold.ttf")
	var tags: Array = []
	for i in nodes.size():
		var n: StructureNode = nodes[i]
		if label_size(n.kind) > 0 and n.label != "":
			tags.append({"id": i, "pos": n.position, "text": n.label, "size": label_size(n.kind)})
	var drops := layout_labels(tags)
	var names := {}
	for t in tags:
		var n: StructureNode = nodes[t["id"]]
		var dy: float = drops[t["id"]]
		if not is_equal_approx(n.label_dy, dy):
			n.label_dy = dy
			n.queue_redraw()
		names[t["id"]] = label_rect(t["pos"], label_width(font, t["text"], t["size"]), t["size"], dy)
	for i in nodes.size():
		var n: StructureNode = nodes[i]
		var hide: Array = []
		for k in n._signs.size():
			var r := sign_rect(String(n._signs[k][0]), n._signs[k][1])
			r.position += n.position
			for j in names:
				if j != i and r.intersects(names[j]):
					hide.append(k)
					break
		if hide != n.hidden_signs:
			n.hidden_signs = hide
			n.queue_redraw()


## The box a shop sign covers, glow included, around its offset from the structure.
static func sign_rect(text: String, offset: Vector2) -> Rect2:
	var font: Font = UITheme.font_bold
	if font == null:
		font = load("res://Assets/fonts/ChakraPetch-Bold.ttf")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	return Rect2(offset - Vector2(w * 0.5 + 4.0, 8.0), Vector2(w + 8.0, 11.0)).grow(2.0)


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
	var facing: int = s.get("facing", -1)
	var seed_value: int = absi(hash(label if label != "" else str(s.get("pos", Vector2i(id, 0))))) % 100003
	info = {"kind": kind, "facing": facing, "axis": s.get("axis", 0.5236), "seed": seed_value,
		"foundry": foundry, "stage": 0}
	if kind == "city" and not foundry:
		info["style"] = Installations.city_style(label, facing)
	_t = randf() * 10.0
	_signs.clear()
	if kind == "capital":
		_signs = [[label.to_upper() if Defs.real else "LUMEN", Vector2(-27, -40), Lore.SIGN_COLORS[1]], ["ASSEMBLY" if not Defs.real else "LEGISLATURE", Vector2(20, -24), Lore.SIGN_COLORS[2]]]
	elif foundry:
		_signs = [["SCIENCE PARK" if Defs.real else "TLW · FAB 18", Vector2(-14, -27), Lore.SIGN_COLORS[2]], ["CLEANROOM", Vector2(26, -6), Lore.SIGN_COLORS[1]]]
	elif kind == "city":
		var h: int = absi(hash(label))
		var signs: Array = Lore.SIGNS_REAL if Defs.real else Lore.SIGNS
		for k in 2:
			var txt: String = signs[(h + k * 7) % signs.size()]
			var pos := Vector2(-25, -30) if k == 0 else Vector2(27, -7)
			_signs.append([txt, pos, Lore.SIGN_COLORS[(h / 3 + k) % Lore.SIGN_COLORS.size()]])
	if _base == null:
		_base = DrawLayer.new()
		_base.show_behind_parent = true
		_base.draw_fn = _draw_base
		_base.scale = Vector2(ART_SCALE, ART_SCALE)
		add_child(_base)
	_stage = _stage_for(hp, max_hp)
	info["stage"] = _stage
	refresh_art()
	set_process(true)


## Picks up plug-in art (or its removal) and redraws.
func refresh_art() -> void:
	_art = Art.structure(kind, info)
	_base.batched = _art.is_empty()
	if not _art.is_empty() and _art["lights"] != "":
		if _glow == null:
			_glow = DrawLayer.new()
			var mat := CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			_glow.material = mat
			_glow.draw_fn = _draw_lights
			add_child(_glow)
		_glow.visible = true
		_glow.animate = true
	elif _glow != null:
		_glow.visible = false
		_glow.animate = false
	_base.queue_redraw()


func appear() -> void:
	scale = Vector2(0.2, 0.2)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _stage_for(p_hp: int, p_max: int) -> int:
	var r := float(p_hp) / maxf(1.0, float(p_max))
	if r >= 0.6:
		return 0
	if r >= 0.3:
		return 1
	return 2


func set_hp(p_hp: int, p_max: int) -> void:
	if p_hp == hp and p_max == max_hp:
		return
	hp = p_hp
	max_hp = p_max
	var st := _stage_for(hp, max_hp)
	if st != _stage:
		_stage = st
		info["stage"] = st
		if _base != null:
			_base.queue_redraw()
	queue_redraw()


func flash() -> void:
	modulate = Effects.hit_tint(Color(2.2, 0.8, 0.7))
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.35)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw_base(l) -> void:
	if kind == "capital" or kind == "city":
		var warm := Color(1.0, 0.45, 0.75) if foundry else Color(1.0, 0.6, 0.3)
		for r in [48.0, 36.0, 25.0]:
			l.draw_circle(Vector2(0, 4), r, Color(warm, 0.04))
	if not _art.is_empty():
		var img := Art.structure_image(_art, _stage)
		Art.draw(l, img[0], Vector2.ZERO, 0.0, 1.0 / ART_SCALE, Color.WHITE, img[1])
		if img[2]:
			Installations.damage_marks(l, _stage, int(info.get("seed", 0)), kind)
		return
	Installations.draw_base(l, info)


func _draw_lights(l) -> void:
	var pulse := 0.8 + 0.2 * sin(_t * TAU / maxf(0.1, _art.get("pulse", 2.0)))
	Art.draw(l, _art["lights"], Vector2.ZERO, 0.0, 1.0, Color(1, 1, 1, pulse), _art["lights_flip"])


func _draw() -> void:
	if kind == "capital" or foundry:
		_draw_searchlights()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(ART_SCALE, ART_SCALE))
	if _art.is_empty():
		Installations.draw_live(self, info, _t)
	else:
		if _art["anim"] != "":
			Art.draw(self, _art["anim"], Vector2.ZERO, 0.0, 1.0 / ART_SCALE, Color.WHITE, _art["anim_flip"], Art.anim_frame(_art["anim"], _t))
		if _stage > 0 and _art["smoke"]:
			Installations.smoke(self, Vector2(-3, -4), _t, float(int(info.get("seed", 0)) % 97) * 0.13, 1.0 if _stage == 1 else 1.6, _stage >= 2)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _art.is_empty() or _art["signs"]:
		for k in _signs.size():
			if not hidden_signs.has(k):
				_draw_sign(_signs[k][0], _signs[k][1], _signs[k][2])
	var bar_y := 26.0
	if hp < max_hp or kind == "capital":
		EntityNodes.hp_bar(self, Vector2(0, bar_y), 30.0 if kind != "capital" else 38.0, float(hp) / max_hp)
	if show_name and label_size(kind) > 0 and label != "":
		EntityNodes.outlined_text(self, Vector2(0, LABEL_Y + label_dy), label, label_size(kind), name_color())
	if order_ready:
		var top := -Installations.top_extent(kind, foundry) * ART_SCALE - 6.0
		if not _art.is_empty() and _art["top"] > 0.0:
			top = -float(_art["top"]) - 6.0
		var bob := sin(_t * 3.0) * 2.0
		var p := Vector2(0, top + bob)
		draw_circle(p, 9.0, Color(Defs.PLAYER_COLOR, 0.12 + 0.08 * sin(_t * 3.0)))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -3), p + Vector2(0, 2), p + Vector2(5, -3), p + Vector2(0, -8)]), Color(Defs.PLAYER_COLOR, 0.95))
		draw_polyline(PackedVector2Array([p + Vector2(-5, -3), p + Vector2(0, 2), p + Vector2(5, -3), p + Vector2(0, -8), p + Vector2(-5, -3)]), Color(0.9, 1.0, 1.0, 0.9), 1.0, true)
	if targeted:
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		var r := 31.0 + pulse * 2.0
		var col := Color(Defs.ENEMY_COLOR, 0.55 + 0.35 * pulse)
		for k in 4:
			var a := k * PI * 0.5 + PI * 0.25
			draw_arc(Vector2.ZERO, r, a - 0.35, a + 0.35, 6, col, 2.0, true)


func _draw_searchlights() -> void:
	for k in 2:
		var a := _t * (0.35 if kind == "capital" else -0.28) + k * PI + (0.6 if foundry else 0.0)
		var dir := Vector2.RIGHT.rotated(a)
		var side := dir.orthogonal() * 9.0
		var tip := dir * 150.0
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, tip + side, tip - side]), Color(0.7, 0.95, 1.0, 0.05))
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, tip * 0.6 + side * 0.4, tip * 0.6 - side * 0.4]), Color(0.8, 1.0, 1.0, 0.05))


func _draw_sign(text: String, pos: Vector2, col: Color) -> void:
	var font: Font = UITheme.font_bold
	var fs := 8
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var flick := 0.88 + 0.12 * sin(_t * 3.1 + pos.x)
	if sin(_t * 7.3 + pos.y * 3.0 + float(id)) > 0.985:
		flick = 0.25
	var c := Color(col, flick)
	var rect := Rect2(pos - Vector2(w * 0.5 + 4.0, 8.0), Vector2(w + 8.0, 11.0))
	draw_rect(rect.grow(2.0), Color(col, 0.12 * flick), false, 3.0)
	draw_rect(rect, Color(0.02, 0.02, 0.05, 0.78))
	draw_rect(rect, c, false, 1.1)
	draw_string(font, pos - Vector2(w * 0.5, -1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
