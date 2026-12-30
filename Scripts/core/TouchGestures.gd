class_name TouchGestures
extends RefCounted
## Reads fingers on the map as gestures: a tap, a drag, a pinch or a hold.
##
## A gesture starts undecided and becomes one of these once; it never goes back to being a tap. So
## a drag that happens to end where it began selects nothing, and two fingers never tap. The reader
## knows positions and times only, nothing of the game.

## How far a finger may wander and still be tapping or holding: about 2 mm on a 13-inch tablet.
const SLOP := 12.0
const HOLD_MS := 450
## A drag lifted slower than this (units a second) stops where it is; a faster one glides on.
const FLICK := 300.0
## The finger's speed is measured over its last moments, and is nothing if it rested before lifting.
const SPEED_MS := 120
const REST_MS := 100
## No flick counts as faster than this. After a frame that hung, a finger's landing, its way and its lift
## arrive together, and the map would shoot off to its edge.
const FASTEST := 4000.0
## A map or list still gliding faster than this is caught by the finger that lands on it: that touch
## only stops it. Slower, it looks at rest, and the touch counts.
const CATCH := 100.0
## Two fingers closer than this don't zoom any finer: the ratio of their distances would jump.
const MIN_SPREAD := 20.0

enum { NONE, PRESS, DRAG, HOLD, PINCH }

signal tapped(pos: Vector2)
## The finger moved the map from one point to another.
signal dragged(from: Vector2, to: Vector2)
## Two fingers: the point between them moved from one point to another, and they spread by `factor`.
signal pinched(from: Vector2, to: Vector2, factor: float)
## A hold started here, or slid here.
signal held(pos: Vector2)
## A hold ended: the finger lifted, or something else (a second finger, a dialog) ended it.
signal hold_ended(pos: Vector2, lifted: bool)
signal flicked(velocity: Vector2)

var _state := NONE
var _fingers := {}          # finger -> where it is now
var _start := Vector2.ZERO  # where the first finger landed
var _since := 0             # and when
var _caught := false        # it landed on a map in motion: its lift is not a tap
var _trail: Array = []      # [ms, position] of a dragging finger's last moments


## Whether this finger's gesture belongs to the map.
func owns(id: int) -> bool:
	return _fingers.has(id)


func busy() -> bool:
	return _state != NONE


func press(id: int, pos: Vector2, ms: int, caught := false) -> void:
	if _fingers.size() >= 2 or _fingers.has(id):
		return
	_fingers[id] = pos
	if _fingers.size() == 2:
		_end_hold(false)
		_state = PINCH
		return
	_state = PRESS
	_start = pos
	_since = ms
	_caught = caught


func move(id: int, pos: Vector2, ms: int) -> void:
	if not _fingers.has(id):
		return
	var was: Vector2 = _fingers[id]
	match _state:
		PRESS:
			if pos.distance_to(_start) >= SLOP:
				_state = DRAG
				_trail = [[_since, _start], [ms, pos]]
				_fingers[id] = pos
				dragged.emit(_start, pos)
			return
		DRAG:
			_trail.append([ms, pos])
			_fingers[id] = pos
			dragged.emit(was, pos)
		HOLD:
			_fingers[id] = pos
			held.emit(pos)
		PINCH:
			var from := _middle()
			var spread := _spread()
			_fingers[id] = pos
			pinched.emit(from, _middle(), _spread() / spread)


func lift(id: int, pos: Vector2, ms: int) -> void:
	if not _fingers.has(id):
		return
	match _state:
		PRESS:
			_reset()
			if not _caught:
				tapped.emit(_start)
		DRAG:
			var v := speed(_trail, ms)
			_reset()
			if v.length() >= FLICK:
				flicked.emit(v)
		HOLD:
			_fingers[id] = pos
			_end_hold(true)
			_reset()
		PINCH:
			# The other finger goes on dragging.
			_fingers.erase(id)
			_state = DRAG
			_trail = []


## Call every frame: starts a hold once the finger has rested long enough.
func tick(ms: int) -> void:
	if _state == PRESS and ms - _since >= HOLD_MS:
		_state = HOLD
		held.emit(_start)


## Ends the gesture where it is, and lets go of its fingers.
func cancel() -> void:
	_end_hold(false)
	_reset()


func _reset() -> void:
	_state = NONE
	_fingers = {}
	_trail = []


func _end_hold(lifted: bool) -> void:
	if _state != HOLD:
		return
	_state = NONE
	hold_ended.emit(_fingers.values()[0], lifted)


func _middle() -> Vector2:
	var p: Array = _fingers.values()
	return (p[0] + p[1]) * 0.5


func _spread() -> float:
	var p: Array = _fingers.values()
	return maxf(p[0].distance_to(p[1]), MIN_SPREAD)


## How fast a finger was moving when it lifted at `ms`, from where it was in its last moments: a trail
## of [ms, position], beginning with its landing.
static func speed(trail: Array, ms: int) -> Vector2:
	while trail.size() > 2 and ms - int(trail[0][0]) > SPEED_MS:
		trail.pop_front()
	if trail.size() < 2 or ms - int(trail[-1][0]) > REST_MS:
		return Vector2.ZERO
	var way: Vector2 = trail[-1][1] - trail[0][1]
	return (way / (maxi(int(trail[-1][0]) - int(trail[0][0]), 1) / 1000.0)).limit_length(FASTEST)
