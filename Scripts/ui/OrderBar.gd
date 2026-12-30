class_name OrderBar
extends PanelContainer
## With touch controls on: what the order being chosen would do, and the keys to give it, to keep
## building, or to cancel. A tap on the map aims (see Game.aim); a second tap there, or the main key,
## gives the order. It stands at the top of the map, so it never covers what is being aimed at.

signal confirmed
signal cancelled

const WIDTH := 720.0

var title: Label
var line: Label
var go: Button
var keep_key: Button
var cancel_key: Button
## Whether building goes on after this one, as holding Shift does.
var keep: bool:
	get:
		return keep_key.visible and keep_key.button_pressed


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UITheme.module_box(false, Vector4(16, 9, 12, 9 + ConsoleStyle.THICK)))
	custom_minimum_size = Vector2(WIDTH, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	title = UITheme.label("", 18, UITheme.TEXT, UITheme.font_bold)
	title.clip_text = true
	text.add_child(title)
	line = UITheme.label("", 13, UITheme.TEXT_DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(line)
	go = UITheme.button("", 140, UITheme.TOUCH_KEY)
	UITheme.style_key(go, true)
	go.pressed.connect(func(): confirmed.emit())
	row.add_child(go)
	keep_key = UITheme.button("Keep building", 130, UITheme.TOUCH_KEY)
	keep_key.toggle_mode = true
	keep_key.pressed.connect(func(): Audio.play("click"))
	row.add_child(keep_key)
	cancel_key = UITheme.button("Cancel", 90, UITheme.TOUCH_KEY)
	cancel_key.pressed.connect(func():
		Audio.play("click")
		cancelled.emit())
	row.add_child(cancel_key)
	for b in [go, keep_key, cancel_key]:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Shows an order (see Orders). `aimed`: it is about a hex, so when it can't be given its line is the
## reason, in red; before that the line only says what to tap.
func offer(order: Dictionary, aimed: bool, building: bool) -> void:
	title.text = order["title"]
	line.text = order["facts"]
	line.add_theme_color_override("font_color", Palette.on_dark(Defs.BAD) if aimed and not order["ok"] else UITheme.TEXT_DIM)
	go.text = order["verb"]
	go.disabled = not order["ok"]
	keep_key.visible = building
	visible = true


func clear() -> void:
	visible = false
	keep_key.set_pressed_no_signal(false)
