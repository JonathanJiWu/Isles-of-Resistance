class_name NumberPad
extends Modal
## Digits for a finger: the map seed. Godot can't open Windows' on-screen keyboard, so a tablet
## with no keyboard attached needs one of the game's own.

signal done(value: String)

var value := ""
var _max: int
var _fresh := true      # the first digit replaces the number it opened with
var _shown: Label
var _done: Button


func _init(p_value: String, max_digits: int) -> void:
	super(Vector2(320, 0))
	_max = max_digits
	title("MAP SEED")
	var window := PanelContainer.new()
	window.add_theme_stylebox_override("panel", UITheme.readout_box(Vector4(14, 6, 14, 6)))
	_shown = UITheme.label("", 26, UITheme.TEXT, UITheme.font_numbers)
	_shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	window.add_child(_shown)
	content.add_child(window)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Delete", "0", "Random"]:
		var b := UITheme.button(k, 92, 56)
		if k.length() == 1:
			b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(_press.bind(k))
		grid.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	content.add_child(row)
	var cancel := UITheme.button("Cancel", 142, 48)
	cancel.pressed.connect(func():
		Audio.play("click")
		close())
	row.add_child(cancel)
	_done = UITheme.button("Done", 142, 48)
	UITheme.style_key(_done, true)
	_done.pressed.connect(func():
		Audio.play("click")
		done.emit(value)
		close())
	row.add_child(_done)
	_show(p_value)


func _press(k: String) -> void:
	Audio.play("click", -4.0)
	match k:
		"Delete":
			_show(value.left(-1))
		"Random":
			_show(str(randi() % 1000000 + 1))
		_:
			_show(k if _fresh else (value + k).left(_max))
	_fresh = k == "Random"


func _show(v: String) -> void:
	value = v
	_shown.text = v if v != "" else " "
	_done.disabled = v == ""
