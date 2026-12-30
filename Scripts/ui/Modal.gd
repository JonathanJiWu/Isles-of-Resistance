class_name Modal
extends Control
## Base class for full-screen modal dialogs: dims the screen and centers a panel.

signal closed

var panel: PanelContainer
var content: VBoxContainer
var dismiss_on_backdrop := true
## Whether Esc closes the dialog.
var close_on_escape := true
## Whether Tab and the arrow keys move a keyboard focus through the dialog (KeyNav). A dialog with
## its own keys for them (the story pages) turns it off.
var keyboard_nav := true
## What Tab or an arrow key focuses first: the dialog's main action. The first control if unset.
var default_focus: Control = null
var _backdrop: ColorRect
var _closing := false
var _opened_at := 0


func _init(min_size: Vector2 = Vector2(520, 0)) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.01, 0.02, 0.04, 0.72)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	panel = PanelContainer.new()
	panel.custom_minimum_size = min_size
	panel.add_theme_stylebox_override("panel", UITheme.module_box(true, Vector4(26, 20, 26, 22 + ConsoleStyle.THICK)))
	center.add_child(panel)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)


func open_anim() -> void:
	modulate.a = 0.0
	panel.scale = Vector2(0.96, 0.96)
	panel.pivot_offset = panel.size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.18)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A dialog opens with nothing focused, even if a control behind it had the focus: Tab or an arrow
## key then focuses this dialog, not what is behind it (KeyNav).
func _notification(what: int) -> void:
	if what == NOTIFICATION_READY:
		_opened_at = Time.get_ticks_msec()
		var f := get_viewport().gui_get_focus_owner()
		if f != null and not is_ancestor_of(f):
			f.release_focus()
		fit()
		Touch.changed.connect(fit)


## Sizes the dialog's keys for a finger or for the mouse.
func fit() -> void:
	UITheme.fit(self)


func close() -> void:
	if _closing:
		return
	_closing = true
	KeyNav.release_within(self)
	closed.emit()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.14)
	tw.tween_callback(queue_free)


## A yes/no question shown on top of `host`; `on_ok` runs only if the player confirms.
static func ask(host: Node, heading: String, body: String, ok_text: String, on_ok: Callable) -> Modal:
	var m := Modal.new(Vector2(500, 0))
	m.title(heading)
	var l := UITheme.label(body, 15, UITheme.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(440, 0)
	m.content.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var cancel := UITheme.button("Cancel", 150, 42)
	cancel.pressed.connect(func():
		Audio.play("click")
		m.close())
	row.add_child(cancel)
	var ok := UITheme.button(ok_text, 200, 42)
	ok.pressed.connect(func():
		Audio.play("click")
		m.close()
		on_ok.call())
	row.add_child(ok)
	m.content.add_child(row)
	host.add_child(m)
	m.open_anim()
	return m


## Runs `start` at once, or after the player agrees to replace the saved game (one save slot).
static func replace_save_then(host: Node, start: Callable) -> void:
	if not Session.has_save():
		start.call()
		return
	var info := Session.save_summary()
	var what := "your saved game"
	if not info.is_empty():
		if int(info.get("mission", 0)) > 0:
			what = "your saved game (Mission %d: %s, turn %d)" % [info["mission"], info["mission_title"], info["turn"]]
		else:
			what = "your saved game (%s skirmish, turn %d)" % [info["difficulty"], info["turn"]]
	ask(host, "Replace saved game?", "Starting this game replaces %s. There is one save slot." % what, "Start anyway", start)


func title(text: String, subtitle: String = "") -> void:
	var l := UITheme.heading(text, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(l)
	if subtitle != "":
		var s := UITheme.label(subtitle, 14, UITheme.TEXT_DIM)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(s)


func _on_backdrop_input(event: InputEvent) -> void:
	if dismiss_on_backdrop and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close()


## Tab and the arrow keys reach the dialog before Godot's own focus handling, which, with nothing
## focused, would hand the focus to the first control it finds, possibly one behind the dialog.
## They stop here either way; a fresh press after the first moments starts keyboard use (KeyNav).
func _input(event: InputEvent) -> void:
	_nav_key(event)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
		if close_on_escape:
			get_viewport().set_input_as_handled()
			close()
	else:
		_nav_key(event)   # for a dialog whose own _input doesn't pass keys on


func _nav_key(event: InputEvent) -> void:
	if _closing or not KeyNav.is_nav_key(event) or get_viewport().gui_get_focus_owner() != null:
		return
	get_viewport().set_input_as_handled()
	if keyboard_nav and KeyNav.starts(event) and Time.get_ticks_msec() - _opened_at >= KeyNav.GRACE_MS:
		KeyNav.begin(panel, default_focus)
