class_name SettingsPanel
extends Modal
## Audio, animation and display settings.

var touch_choice: OptionButton
var _checks := {}
var _grid: GridContainer


func _init() -> void:
	super(Vector2(520, 0))
	title("SETTINGS")
	var grid := GridContainer.new()
	_grid = grid
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 12)
	content.add_child(grid)
	_slider(grid, "Master volume", "master_volume")
	_slider(grid, "Music volume", "music_volume")
	_slider(grid, "Effects volume", "sfx_volume")
	grid.add_child(UITheme.label("Battle animation speed", 15))
	var speed := OptionButton.new()
	speed.focus_mode = Control.FOCUS_NONE
	var names := ["Normal", "Fast", "Faster", "Fastest"]
	for i in Settings.SPEEDS.size():
		speed.add_item("%s (%sx)" % [names[i], str(Settings.SPEEDS[i])], i)
		if is_equal_approx(Settings.SPEEDS[i], Settings.anim_speed):
			speed.select(i)
	speed.item_selected.connect(func(i): Settings.set_and_save("anim_speed", Settings.SPEEDS[i]))
	grid.add_child(speed)
	_toggle(grid, "Skip battle animations", "skip_animations")
	_toggle(grid, "Follow the action", "follow_action")
	_toggle(grid, "Reduce flashing", "reduce_flashing")
	grid.add_child(UITheme.label("Screen shake", 15))
	var shake := OptionButton.new()
	shake.focus_mode = Control.FOCUS_NONE
	var levels := [0.0, 0.5, 1.0]
	for i in levels.size():
		shake.add_item(["Off", "Gentle", "Full"][i], i)
		if is_equal_approx(levels[i], Settings.screen_shake):
			shake.select(i)
	shake.item_selected.connect(func(i): Settings.set_and_save("screen_shake", levels[i]))
	grid.add_child(shake)
	_toggle(grid, "Show enemy intent lines", "show_intents")
	_toggle(grid, "Show hex grid", "show_grid")
	_toggle(grid, "Edge-of-screen panning", "edge_pan")
	grid.add_child(UITheme.label("Touch controls", 15))
	touch_choice = OptionButton.new()
	touch_choice.focus_mode = Control.FOCUS_NONE
	touch_choice.tooltip_text = "Larger keys, and orders given in two taps. Automatic turns them on the first time the screen is touched. Off lets a finger act as a mouse."
	var touch_values := [-1, 1, 0]
	for i in touch_values.size():
		touch_choice.add_item(["Automatic", "On", "Off"][i], i)
		if touch_values[i] == Settings.touch_controls:
			touch_choice.select(i)
	touch_choice.item_selected.connect(func(i): Settings.set_and_save("touch_controls", touch_values[i]))
	grid.add_child(touch_choice)
	_toggle(grid, "Tutorial hints", "tutorial_hints")
	grid.add_child(UITheme.label("One-minute field training", 15))
	var replay := UITheme.button("Replay in next skirmish" if Settings.tutorial_done else "Runs in next skirmish", 0, 32)
	replay.add_theme_font_size_override("font_size", 13)
	replay.disabled = not Settings.tutorial_done
	replay.tooltip_text = "Run the one-minute interactive tutorial at the start of your next new skirmish. Field Training on the main menu runs it any time."
	replay.pressed.connect(func():
		Audio.play("click")
		Settings.set_and_save("tutorial_done", false)
		replay.text = "Runs in next skirmish"
		replay.disabled = true)
	grid.add_child(replay)
	_toggle(grid, "Fullscreen", "fullscreen")
	var done := UITheme.button("Done", 160, 40)
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	done.pressed.connect(func(): Audio.play("click"); close())
	content.add_child(done)
	Settings.changed.connect(_sync_checks)


## At a finger's size the settings stand two to a row, or they would not fit the screen.
func fit() -> void:
	super()
	_grid.columns = 4 if Touch.on else 2


## F11 or Alt+Enter can switch fullscreen while this screen is open.
func _sync_checks() -> void:
	for key in _checks:
		_checks[key].set_pressed_no_signal(Settings.get(key))


func _slider(grid: GridContainer, text: String, key: String) -> void:
	grid.add_child(UITheme.label(text, 15))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = Settings.get(key)
	s.custom_minimum_size = Vector2(220, 24)
	s.focus_mode = Control.FOCUS_NONE
	# Saved on every change: the mouse wheel changes a slider without any drag.
	s.value_changed.connect(func(v):
		Settings.set(key, v)
		Settings.apply()
		Settings.save_settings())
	s.drag_ended.connect(func(_c): Audio.play("click"))
	grid.add_child(s)


func _toggle(grid: GridContainer, text: String, key: String) -> void:
	grid.add_child(UITheme.label(text, 15))
	var c := CheckButton.new()
	c.button_pressed = Settings.get(key)
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(v):
		Audio.play("click")
		Settings.set_and_save(key, v))
	grid.add_child(c)
	_checks[key] = c
