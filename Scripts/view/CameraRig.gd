class_name CameraRig
extends Camera2D
## Pan (keys, drag, screen edge, finger) and zoom (wheel, keys, two fingers) camera with bounds and
## screen shake.

const MIN_ZOOM := 0.55
const MAX_ZOOM := 1.9
## A flicked map slows by this rate a second, and has stopped below this many units a second.
const GLIDE_DRAG := 5.0
const GLIDE_STOP := 24.0

var bounds := Rect2(0, 0, 1000, 1000)
var target_zoom := 1.0
var keyboard_enabled := true
var edge_pan := false
var last_drag_distance := 0.0
var _dragging := false
var _drag_button := 0
var _shake := 0.0
var _glide_target := Vector2.ZERO
var _gliding := false
## The world point that stays under the cursor while the zoom eases to target_zoom (wheel, keys).
var _zoom_anchor := Vector2.ZERO
var _anchored := false
## How fast a flicked map still moves, in units of the screen a second.
var _glide := Vector2.ZERO


func _ready() -> void:
	zoom = Vector2(target_zoom, target_zoom)


## Returns true if the event was consumed by the camera.
func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var factor := 1.12 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12
			_zoom_at(factor, get_global_mouse_position())
			return true
		if mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_dragging = true
				_drag_button = mb.button_index
				last_drag_distance = 0.0
			elif mb.button_index == _drag_button:
				_dragging = false
			return mb.button_index == MOUSE_BUTTON_MIDDLE
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		last_drag_distance += mm.relative.length()
		if last_drag_distance > 5.0:
			position -= mm.relative / zoom.x
			_gliding = false
			_anchored = false
			_clamp()
		return true
	elif event is InputEventMagnifyGesture:
		_zoom_at((event as InputEventMagnifyGesture).factor, get_global_mouse_position())
		return true
	elif event is InputEventPanGesture:
		position += (event as InputEventPanGesture).delta * 12.0 / zoom.x
		_clamp()
		return true
	return false


## The point of the map drawn at a point of the screen.
func world_at(screen: Vector2) -> Vector2:
	return position + (screen - get_viewport_rect().size * 0.5) / zoom.x


## Whether a flicked map is still visibly moving.
func gliding() -> bool:
	return _glide.length() > TouchGestures.CATCH


## Stops whatever still moves the view by itself: a glide, a slide to a place, an easing zoom.
func stop() -> void:
	_gliding = false
	_anchored = false
	_glide = Vector2.ZERO
	target_zoom = zoom.x


## A finger moved from one point of the screen to another: what it touched goes with it.
func drag(from: Vector2, to: Vector2) -> void:
	stop()
	position -= (to - from) / zoom.x
	_clamp()


## Two fingers spread by `factor` while the point between them moved: that point of the map stays
## between them.
func pinch(from: Vector2, to: Vector2, factor: float) -> void:
	stop()
	var under := world_at(from)
	target_zoom = clampf(zoom.x * factor, MIN_ZOOM, MAX_ZOOM)
	zoom = Vector2(target_zoom, target_zoom)
	position = under - (to - get_viewport_rect().size * 0.5) / zoom.x
	_clamp()


## A finger lifted in motion: the map glides on, slowing down.
func flick(velocity: Vector2) -> void:
	_glide = velocity


## Zooms around the middle of the view (the map keys).
func step_zoom(factor: float) -> void:
	_zoom_at(factor, position)


func _zoom_at(factor: float, world_point: Vector2) -> void:
	var old := target_zoom
	target_zoom = clampf(target_zoom * factor, MIN_ZOOM, MAX_ZOOM)
	if is_equal_approx(old, target_zoom):
		return
	# _process eases the zoom and keeps this point under the cursor as it does.
	_zoom_anchor = world_point
	_anchored = true
	_gliding = false
	_glide = Vector2.ZERO


func center_on(p: Vector2, instant: bool = false) -> void:
	_anchored = false
	_glide = Vector2.ZERO
	if instant:
		position = p
		_gliding = false
		_clamp()
	else:
		_glide_target = p
		_gliding = true


func shake(amount: float) -> void:
	_shake = minf(_shake + amount, 9.0)


## Whether a world point is on screen and not hidden under the HUD panels.
func sees(world_p: Vector2, margin: float = 0.0) -> bool:
	var vp := get_viewport_rect().size
	var screen := (world_p - global_position) * zoom + vp * 0.5
	var clear := Rect2(Vector2(270, 84), vp - Vector2(610, 274)).grow(margin)
	return clear.has_point(screen)


func _process(delta: float) -> void:
	var move := Vector2.ZERO
	if keyboard_enabled and not _focus_blocked():
		# Physical keys, so WASD sits in the same place on AZERTY and other layouts.
		if Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A):
			move.x -= 1
		if Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D):
			move.x += 1
		if Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W):
			move.y -= 1
		if Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S):
			move.y += 1
		if Input.is_physical_key_pressed(KEY_Q):
			_zoom_at(1.0 - delta * 1.5, global_position)
		if Input.is_physical_key_pressed(KEY_E):
			_zoom_at(1.0 + delta * 1.5, global_position)
	if edge_pan and keyboard_enabled and DisplayServer.window_is_focused():
		var vp := get_viewport()
		var m := vp.get_mouse_position()
		var size := vp.get_visible_rect().size
		if Rect2(Vector2.ZERO, size).has_point(m):
			if m.x < 8:
				move.x -= 1
			elif m.x > size.x - 8:
				move.x += 1
			if m.y < 8:
				move.y -= 1
			elif m.y > size.y - 8:
				move.y += 1
	if move != Vector2.ZERO:
		position += move.normalized() * 720.0 * delta / zoom.x
		_gliding = false
		_glide = Vector2.ZERO
		_clamp()
	if _glide != Vector2.ZERO:
		position -= _glide * delta / zoom.x
		_glide *= exp(-GLIDE_DRAG * delta)
		if _glide.length() < GLIDE_STOP:
			_glide = Vector2.ZERO
		_clamp()
	if _gliding:
		position = position.lerp(_glide_target, minf(1.0, delta * 6.0))
		if position.distance_to(_glide_target) < 1.0:
			_gliding = false
		_clamp()
	var z := lerpf(zoom.x, target_zoom, minf(1.0, delta * 12.0))
	if _anchored:
		position = _zoom_anchor + (position - _zoom_anchor) * (zoom.x / z)
		_clamp()
		if is_equal_approx(z, target_zoom):
			_anchored = false
	zoom = Vector2(z, z)
	if _shake > 0.0:
		# Smooth noise rather than a new random offset every frame: a jolt, not a jitter.
		var t := Time.get_ticks_msec() / 1000.0
		offset = Vector2(sin(t * 47.0) + 0.5 * sin(t * 83.0 + 1.3), cos(t * 41.0) + 0.5 * sin(t * 71.0 + 2.1)) * _shake * 0.66
		_shake = move_toward(_shake, 0.0, delta * 24.0)
	else:
		offset = Vector2.ZERO


## The arrow keys and WASD belong to a text field with the focus, or to a menu or dialog being
## used from the keyboard (KeyNav).
func _focus_blocked() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit or KeyNav.handles(f)


func _clamp() -> void:
	position.x = clampf(position.x, bounds.position.x, bounds.end.x)
	position.y = clampf(position.y, bounds.position.y, bounds.end.y)
