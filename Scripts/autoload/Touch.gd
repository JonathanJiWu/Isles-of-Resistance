extends Node
## Touch screens: whether touch controls are on, and what a finger does on the console and in dialogs.
##
## Godot turns the first finger into a mouse, so keys, switches and sliders already work by touch.
## This adds what a mouse has and a finger lacks: a drag scrolls lists and texts, and a held finger
## explains what it is on, as hovering does. The map reads fingers itself (TouchGestures, see Game).

## Touch controls went on or off. Only emitted once no finger is down, so nothing the player is
## pressing moves away from under the finger.
signal changed

## Windows also makes mouse events of its own from a touch (tests/touch_windows.gd shows them). A held
## finger becomes a right click as it lifts, so clicks this close to a touch are not the player's. And
## the pointer is put where the finger was, and reported there again up to a second later, so a mouse
## only counts as moved once it has left that spot.
const QUIET_MS := 400

## How far a text about what a finger covers stands from it, so the finger doesn't cover the text.
const CLEAR := 48.0
const TIP_WIDTH := 420.0
## A flicked list slows like a flicked map (CameraRig).
const GLIDE_DRAG := 5.0
const GLIDE_STOP := 24.0

## Touch controls: larger keys, the order bar, the map keys, and texts that say "tap". On from the
## first touch until the game closes, unless Settings says otherwise.
var on := false
## Whether the pointer used last was a finger. A mouse on the same PC keeps working as a mouse.
var finger := false
## The gestures of the map on screen, if there is one: its fingers stay with it wherever they go.
var map: TouchGestures = null
## The text by a held finger.
var tip: PanelContainer

var _touched := false        # the screen has been touched since the game started
var _told := false           # what `changed` said last
var _down := {}              # the fingers on the screen
var _mouse_finger := -1      # the one Godot makes a mouse of: the first to land
var _spot := Vector2.INF     # where that one was last
var _last_ms := -QUIET_MS    # when a finger last landed, moved or lifted
var _ignored := {}           # mouse buttons whose press was ignored
var _stale := false          # Godot's mouse was left behind by a finger: see _clear_hover
var _sending := false

# The mouse's finger while it is on the console or a dialog.
var _on_console := false
var _control: Control = null   # what it landed on
var _from := Vector2.ZERO      # where, and when
var _since := 0
var _at := Vector2.ZERO
var _still := false            # it hasn't moved: it may yet become a hold
var _taken := false            # it no longer presses what it landed on: it scrolls, or was told something
var _caught := false           # it landed on a list in motion, and stopped it
var _bar: ScrollBar = null     # the scroll area around it, if any
var _scrolling := false
var _trail: Array = []         # [ms, y] of a scrolling finger's last moments
var _glide := 0.0              # a flicked list's speed
var _tip_label: Label
var _tip_until := 0            # when the text goes; 0 while the finger is held


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The window hands every event out here first, also those an open drop-down keeps for itself.
	get_window().window_input.connect(_watch)
	Settings.changed.connect(func():
		_update()
		_tell())
	_build_tip()
	_update()
	_tell()


## Whether fingers have their own meaning. With touch controls off in Settings they act as a mouse.
func reads_touch() -> bool:
	return Settings.touch_controls != 0


## What the text by the finger says.
func tip_text() -> String:
	return _tip_label.text


## Where to put a box of `box` size about a finger at `at` on a screen of `screen` size: above the
## finger, or beside it where there is no room above.
static func above_finger(at: Vector2, box: Vector2, screen: Vector2) -> Vector2:
	var p := at - Vector2(box.x * 0.5, box.y + CLEAR)
	if p.y < 8.0:
		p = at + Vector2(CLEAR, -box.y * 0.5)
		if p.x + box.x > screen.x - 8.0:
			p.x = at.x - CLEAR - box.x
	return p.clamp(Vector2(8, 8), (screen - box - Vector2(8, 8)).max(Vector2(8, 8)))


# --------------------------------------------------------------------------------------------
# Which events are a finger's
# --------------------------------------------------------------------------------------------

func _notification(what: int) -> void:
	# Another program is in front: fingers on this one may lift without the game hearing of it.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if tip != null:
			tip.visible = false
		_down.clear()
		_mouse_finger = -1
		_let_go()
		if map != null:
			map.cancel()
		_tell()


## Counts the fingers on the screen.
func _watch(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch_seen()
		var id: int = event.index
		if event.pressed:
			_down[id] = true
			if _mouse_finger == -1:
				_mouse_finger = id
			return
		_down.erase(id)
		if _mouse_finger == id:
			_spot = get_window().get_final_transform().affine_inverse() * event.position
			_mouse_finger = -1
			_stale = reads_touch()
		_lifted.call_deferred()
	elif event is InputEventScreenDrag or (event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION):
		_touch_seen()   # Godot's mouse arrives just before the touch it is made from


## Once whatever was under the finger has had its lift. (A drop-down keeps lifts from _input.)
func _lifted() -> void:
	if _mouse_finger == -1:
		_let_go()
	_tell()


func _touch_seen() -> void:
	_last_ms = Time.get_ticks_msec()
	_touched = true
	finger = reads_touch()
	_update()   # told once the finger lifts


## This node comes before every scene, so its _input runs after theirs, but before the interface and
## the map see the event.
func _input(event: InputEvent) -> void:
	if _sending:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if reads_touch():
			_read_finger(event)
	elif event is InputEventKey and event.pressed:
		tip.visible = false   # the player has gone on to something else
	elif event is InputEventMouse:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			if _taken or (map != null and map.owns(_mouse_finger)):
				_stale = true   # nothing it passes over lights up
				get_viewport().set_input_as_handled()
		elif reads_touch() and _made_by_windows(event as InputEventMouse):
			# Godot has already lit up what the pointer stands on: the key just tapped.
			_stale = _stale or _down.is_empty()
			get_viewport().set_input_as_handled()
		else:
			finger = false
			if event.is_pressed():
				tip.visible = false


## A mouse event that belongs to a touch: made while a finger is down or just after, or a pointer that
## still stands where the finger was. The release of a press ignored this way is ignored too, whenever
## it comes, and any other release goes through.
func _made_by_windows(event: InputEventMouse) -> bool:
	var near := not _down.is_empty() or Time.get_ticks_msec() - _last_ms < QUIET_MS
	if not (event is InputEventMouseButton):
		return near or (finger and event.position.distance_to(_spot) < TouchGestures.SLOP)
	var button := (event as InputEventMouseButton).button_index
	if not event.is_pressed():
		return _ignored.erase(button)
	if near:
		_ignored[button] = true
	return near


func _update() -> void:
	on = Settings.touch_controls == 1 or (Settings.touch_controls == -1 and _touched)
	if not reads_touch():
		finger = false
	Wording.touch = on
	UITheme.touch = on


func _tell() -> void:
	if on != _told and _down.is_empty():
		_told = on
		changed.emit()


# --------------------------------------------------------------------------------------------
# A finger on the console or a dialog
# --------------------------------------------------------------------------------------------

func _read_finger(event: InputEvent) -> void:
	var id: int = event.index
	if event is InputEventScreenTouch and event.pressed:
		tip.visible = false
		var moving := _bar if absf(_glide) > TouchGestures.CATCH else null
		_glide = 0.0
		if id == _mouse_finger:
			_land(event.position)
			if moving != null and moving == _bar:
				_still = false
				_caught = true
				_take()   # it only stops the list, or drags it on
	elif map != null and map.owns(id):
		if event is InputEventScreenDrag:
			map.move(id, event.position, _last_ms)
		else:
			map.lift(id, event.position, _last_ms)
		get_viewport().set_input_as_handled()
	elif _on_console and event is InputEventScreenDrag and id == _mouse_finger:
		_slide(event.position)
	elif _on_console and event is InputEventScreenTouch and _mouse_finger == -1:
		_lift()
		_let_go()


func _land(pos: Vector2) -> void:
	# Godot's mouse press came first, so this is what it is on.
	_control = get_viewport().gui_get_hovered_control()
	_on_console = _control != null
	_from = pos
	_at = pos
	_since = _last_ms
	_still = true
	_bar = _scroll_bar_of(_control)


func _slide(pos: Vector2) -> void:
	var way := pos - _from
	if way.length() >= TouchGestures.SLOP:
		_still = false
	if not _scrolling and _bar != null and (not _taken or _caught) and absf(way.y) >= TouchGestures.SLOP:
		_scrolling = true
		_take()
		_at = _from   # so the text catches up with the finger
	if _scrolling and is_instance_valid(_bar):
		_bar.value -= pos.y - _at.y
		_trail.append([_last_ms, pos.y])
		get_viewport().set_input_as_handled()
	_at = pos


func _lift() -> void:
	if _scrolling:
		while _trail.size() > 2 and _last_ms - int(_trail[0][0]) > TouchGestures.SPEED_MS:
			_trail.pop_front()
		if _trail.size() >= 2 and _last_ms - int(_trail[-1][0]) <= TouchGestures.REST_MS:
			var v: float = (_trail[-1][1] - _trail[0][1]) / (maxi(int(_trail[-1][0]) - int(_trail[0][0]), 1) / 1000.0)
			_glide = v if absf(v) >= TouchGestures.FLICK else 0.0
	elif _still and not _taken and is_instance_valid(_control) and not (_control is BaseButton):
		_explain()   # nothing to press here, so a tap is enough
	if tip.visible:
		_tip_until = _last_ms + int(clampf(1.0 + _tip_label.text.length() * 0.05, 2.0, 9.0) * 1000.0)


## The finger is gone, wherever it was lifted.
func _let_go() -> void:
	_on_console = false
	_control = null
	_still = false
	_taken = false
	_caught = false
	_scrolling = false
	_trail = []


func _process(delta: float) -> void:
	if _stale:
		_stale = false
		_clear_hover()
	if _on_console and _still and Time.get_ticks_msec() - _since >= TouchGestures.HOLD_MS:
		_still = false
		if is_instance_valid(_control) and _explain():
			_take()
	if _glide != 0.0:
		if is_instance_valid(_bar):
			var at := _bar.value
			_bar.value -= _glide * delta
			_glide *= exp(-GLIDE_DRAG * delta)
			if _bar.value == at:
				_glide = 0.0   # at its end
		if not is_instance_valid(_bar) or absf(_glide) < GLIDE_STOP:
			_glide = 0.0
	if tip.visible:
		_place_tip()
		if _tip_until > 0 and Time.get_ticks_msec() > _tip_until:
			tip.visible = false


## Takes the finger away from what it landed on, so lifting it presses nothing there. The control is
## told first, as when Godot itself starts a scroll: for a key, a mouse that merely lifts elsewhere
## still counts as a press.
func _take() -> void:
	if is_instance_valid(_control):
		_control.notification(Control.NOTIFICATION_SCROLL_BEGIN)
	_clear_hover(true)
	_taken = true


## The mouse Godot makes from a finger stays where the finger was, and whatever is there would stay
## drawn as if a mouse were over it. Sent off the screen, it is over nothing. With `release` it lets
## go of what it holds first: moved while it still holds a key, it would bring up Godot's hover text.
func _clear_hover(release := false) -> void:
	const NOWHERE := Vector2(-9999, -9999)
	_sending = true
	if release:
		var up := InputEventMouseButton.new()
		up.device = InputEvent.DEVICE_ID_EMULATION
		up.button_index = MOUSE_BUTTON_LEFT
		up.position = NOWHERE
		up.global_position = NOWHERE
		get_viewport().push_input(up, true)
	var away := InputEventMouseMotion.new()
	away.device = InputEvent.DEVICE_ID_EMULATION
	away.position = NOWHERE
	away.global_position = NOWHERE
	get_viewport().push_input(away, true)
	_sending = false


## The scroll bar of the innermost scroll area around `c` that has more to show. A text that scrolls
## itself is left to Godot, and so is a slider or a text field.
func _scroll_bar_of(c: Control) -> ScrollBar:
	if c is Range or c is LineEdit or c is TextEdit:
		return null
	var n: Node = c
	while n is Control:
		if n is RichTextLabel and n.scroll_active and n.get_v_scroll_bar().visible:
			return null
		if n is ScrollContainer and n.get_v_scroll_bar().visible:
			return n.get_v_scroll_bar()
		n = n.get_parent()
	return null


# --------------------------------------------------------------------------------------------
# Explanations
# --------------------------------------------------------------------------------------------

## Shows what hovering over the touched control shows. False if that is nothing.
func _explain() -> bool:
	var c := _control
	var text := ""
	while c != null and text == "":
		text = c.get_tooltip(c.get_global_transform_with_canvas().affine_inverse() * _from)
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			break
		c = c.get_parent() as Control
	if text == "":
		return false
	_tip_label.text = text
	var font := _tip_label.get_theme_font("font")
	var natural := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _tip_label.get_theme_font_size("font_size")).x
	_tip_label.custom_minimum_size.x = minf(ceilf(natural) + 2.0, TIP_WIDTH)
	_tip_until = 0
	tip.visible = true
	_place_tip()
	return true


func _place_tip() -> void:
	tip.reset_size()
	tip.position = above_finger(_from, tip.size, get_viewport().get_visible_rect().size)


func _build_tip() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	tip = PanelContainer.new()
	tip.theme = UITheme.theme
	tip.add_theme_stylebox_override("panel", UITheme.readout_box(Vector4(14, 9, 14, 9)))
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.visible = false
	layer.add_child(tip)
	_tip_label = UITheme.label("", 15)
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_child(_tip_label)
