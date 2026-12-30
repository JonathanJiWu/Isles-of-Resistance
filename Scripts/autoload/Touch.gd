extends Node
## Touch screens: whether touch controls are on, and which events come from a finger.
##
## Godot turns the first finger into a mouse, so keys, switches and sliders already work by touch.
## The map reads fingers itself (TouchGestures, see Game), and this keeps the two apart.

## Touch controls went on or off. Only emitted once no finger is down, so nothing the player is
## pressing moves away from under the finger.
signal changed

## Windows also makes mouse events of its own from a touch: a held finger becomes a right click as it
## lifts. Mouse events this close to a touch are not the player's mouse.
const QUIET_MS := 400

## How far a text about what a finger covers stands from it, so the finger doesn't cover the text.
const CLEAR := 48.0

## Touch controls: larger keys, the order bar, the map keys, and texts that say "tap". On from the
## first touch until the game closes, unless Settings says otherwise.
var on := false
## Whether the pointer used last was a finger. A mouse on the same PC keeps working as a mouse.
var finger := false
## The gestures of the map on screen, if there is one: its fingers stay with it wherever they go.
var map: TouchGestures = null

var _touched := false        # the screen has been touched since the game started
var _told := false           # what `changed` said last
var _down := {}              # the fingers on the screen
var _mouse_finger := -1      # the one Godot makes a mouse of: the first to land
var _last_ms := -QUIET_MS    # when a finger last landed, moved or lifted
var _ignored := {}           # mouse buttons whose press was ignored
var _stale := false          # Godot's mouse was left behind by a finger: see _clear_hover
var _sending := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.changed.connect(func():
		_update()
		_tell())
	_update()
	_tell()


## Whether fingers have their own meaning. With touch controls off in Settings they act as a mouse.
func reads_touch() -> bool:
	return Settings.touch_controls != 0


## Where to put a box of `box` size about a finger at `at` on a screen of `screen` size: above the
## finger, or beside it where there is no room above.
static func above_finger(at: Vector2, box: Vector2, screen: Vector2) -> Vector2:
	var p := at - Vector2(box.x * 0.5, box.y + CLEAR)
	if p.y < 8.0:
		p = at + Vector2(CLEAR, -box.y * 0.5)
		if p.x + box.x > screen.x - 8.0:
			p.x = at.x - CLEAR - box.x
	return p.clamp(Vector2(8, 8), (screen - box - Vector2(8, 8)).max(Vector2(8, 8)))


func _notification(what: int) -> void:
	# Fingers lifted while another window is in front are never reported.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_down.clear()
		_mouse_finger = -1
		if map != null:
			map.cancel()
		_tell()


## This node comes before every scene, so its _input runs after theirs, but before the interface and
## the map see the event.
func _input(event: InputEvent) -> void:
	if _sending:
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_finger(event)
	elif event is InputEventMouse:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			_touch_seen()   # Godot's mouse arrives just before the touch it is made from
			if map != null and map.owns(_mouse_finger):
				_stale = true   # nothing it passes over lights up
				get_viewport().set_input_as_handled()
		elif reads_touch() and _made_by_windows(event as InputEventMouse):
			get_viewport().set_input_as_handled()
		else:
			finger = false


func _finger(event: InputEvent) -> void:
	_touch_seen()
	var id: int = event.index
	if event is InputEventScreenTouch and event.pressed:
		_down[id] = true
		if _mouse_finger == -1:
			_mouse_finger = id
		return
	if map != null and map.owns(id):
		if event is InputEventScreenDrag:
			map.move(id, event.position, _last_ms)
		else:
			map.lift(id, event.position, _last_ms)
		get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch:
		_down.erase(id)
		if _mouse_finger == id:
			_mouse_finger = -1
			_stale = true
		_tell()


func _process(_delta: float) -> void:
	if _stale:
		_stale = false
		_clear_hover()


## The mouse Godot makes from a finger stays where the finger was, and whatever is there would stay
## drawn as if a mouse were over it. Sent off the screen, it is over nothing.
func _clear_hover() -> void:
	var away := InputEventMouseMotion.new()
	away.device = InputEvent.DEVICE_ID_EMULATION
	away.position = Vector2(-9999, -9999)
	away.global_position = away.position
	_sending = true
	get_viewport().push_input(away, true)
	_sending = false


func _touch_seen() -> void:
	_last_ms = Time.get_ticks_msec()
	_touched = true
	finger = reads_touch()
	_update()   # told once the finger lifts


## A mouse event that belongs to a touch: made while a finger is down or just after. The release of
## a press ignored this way is ignored too, whenever it comes, and any other release goes through.
func _made_by_windows(event: InputEventMouse) -> bool:
	var button := (event as InputEventMouseButton).button_index if event is InputEventMouseButton else MOUSE_BUTTON_NONE
	if event is InputEventMouseButton and not event.is_pressed():
		return _ignored.erase(button)
	var near := not _down.is_empty() or Time.get_ticks_msec() - _last_ms < QUIET_MS
	if near and button != MOUSE_BUTTON_NONE:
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
