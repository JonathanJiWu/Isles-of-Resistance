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
var _last_ms := -QUIET_MS    # when a finger last landed, moved or lifted
var _ignored := {}           # mouse buttons whose press was ignored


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


func _notification(what: int) -> void:
	# Fingers lifted while another window is in front are never reported.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_down.clear()
		if map != null:
			map.cancel()
		_tell()


## This node comes before every scene, so its _input runs after theirs, but before the interface and
## the map see the event.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_finger(event)
	elif event is InputEventMouse:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			_touch_seen()   # Godot's mouse arrives just before the touch it is made from
		elif reads_touch() and _made_by_windows(event as InputEventMouse):
			get_viewport().set_input_as_handled()
		else:
			finger = false


func _finger(event: InputEvent) -> void:
	_touch_seen()
	var id: int = event.index
	if event is InputEventScreenTouch and event.pressed:
		_down[id] = true
		return
	if map != null and map.owns(id):
		if event is InputEventScreenDrag:
			map.move(id, event.position, _last_ms)
		else:
			map.lift(id, event.position, _last_ms)
		get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch:
		_down.erase(id)
		_tell()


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


func _tell() -> void:
	if on != _told and _down.is_empty():
		_told = on
		changed.emit()
