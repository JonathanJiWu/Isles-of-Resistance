class_name KeyNav
extends RefCounted
## Keyboard use of the title screen and every dialog.
##
## Buttons don't take focus from the mouse: in a mission, Space ends the turn and must never press
## a button that happened to be clicked last. So a menu or dialog turns keyboard focus on only when
## the player presses Tab or an arrow key in it. Enter or Space then presses the focused control,
## and Esc still closes a dialog. Space or Enter on their own never focus anything, so pressing
## Space to skip a raid can't choose something in a dialog that opens meanwhile. Nor can an arrow
## key held to pan the map (its repeats don't count) or pressed just as the dialog appeared.

## How long a dialog ignores Tab and the arrow keys after it opens: a key pressed that soon was
## meant for the map, not for a dialog the player hasn't seen yet.
const GRACE_MS := 300

## Controls made reachable by keyboard, with the focus mode each had before, so the next menu or
## dialog can hand them back (and Tab can't wander behind a dialog).
static var _enabled := {}


## Whether `event` is a press of Tab, Shift+Tab or an arrow key, repeats of a held key included.
static func is_nav_key(event: InputEvent) -> bool:
	if not (event is InputEventKey) or not event.is_pressed():
		return false
	for action in ["ui_focus_next", "ui_focus_prev", "ui_up", "ui_down", "ui_left", "ui_right"]:
		if event.is_action_pressed(action, true):
			return true
	return false


## Whether `event` starts keyboard use: Tab, Shift+Tab or an arrow key, freshly pressed (not the
## repeats of a key held down).
static func starts(event: InputEvent) -> bool:
	return is_nav_key(event) and not event.is_echo()


## Makes the controls under `root` reachable by keyboard and focuses `first`, or else the first
## enabled one in reading order. False if there is nothing to focus.
static func begin(root: Control, first: Control = null) -> bool:
	var targets: Array = []
	_collect(root, targets)
	if targets.is_empty():
		return false
	for c in _enabled.keys():
		if not is_instance_valid(c):
			_enabled.erase(c)
		elif not targets.has(c):
			c.focus_mode = _enabled[c]
			_enabled.erase(c)
	for c in targets:
		if not _enabled.has(c):
			_enabled[c] = c.focus_mode
		c.focus_mode = Control.FOCUS_ALL
	var f: Control = first if first != null and targets.has(first) else null
	if f == null:
		for c in targets:
			if not (c is BaseButton and c.disabled):
				f = c
				break
	(f if f != null else targets[0]).grab_focus()
	return true


## Whether `c` is a control keyboard use made focusable (and so has the arrow keys while focused).
static func handles(c: Control) -> bool:
	return c != null and _enabled.has(c)


## Lets go of the keyboard focus if it is on `root` or anything under it, so a dialog that is
## closing can't be pressed again from the keyboard.
static func release_within(root: Control) -> void:
	var f := root.get_viewport().gui_get_focus_owner() if root.is_inside_tree() else null
	if f != null and (f == root or root.is_ancestor_of(f)):
		f.release_focus()


## The controls a player can use, in reading order: buttons (check boxes and drop-downs too, and
## disabled ones, which may become available while the dialog is open), sliders, text fields, and
## texts long enough to scroll.
static func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if not (c is Control) or not (c as Control).visible:
			continue
		var ctl := c as Control
		if ctl is ScrollContainer:
			(ctl as ScrollContainer).follow_focus = true
		var usable := ctl is BaseButton or ctl is Slider or ctl is LineEdit
		if ctl is RichTextLabel:
			var rtl := ctl as RichTextLabel
			if rtl.scroll_active and rtl.get_v_scroll_bar().visible:
				usable = true   # scrolls itself with the arrow keys
			elif _scroller(rtl) != null:
				usable = true
				if not rtl.has_meta("keynav_scroll"):
					rtl.set_meta("keynav_scroll", true)
					rtl.gui_input.connect(_scroll_key.bind(rtl))
		if usable and ctl.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			out.append(ctl)
		_collect(ctl, out)


## The scroll area a text sits in, if the text is taller than the area; null otherwise.
static func _scroller(c: Control) -> ScrollContainer:
	var p := c.get_parent()
	while p != null and not (p is ScrollContainer):
		if p is Modal:
			return null
		p = p.get_parent()
	var sc := p as ScrollContainer
	return sc if sc != null and sc.get_v_scroll_bar().visible else null


## Up, Down, Page Up and Page Down scroll a focused text in its scroll area. At either end the key
## is left alone, so the focus can move on.
static func _scroll_key(event: InputEvent, text: RichTextLabel) -> void:
	var sc := _scroller(text)
	if sc == null or not event.is_pressed():
		return
	var step := 0.0
	if event.is_action("ui_down"):
		step = 48.0
	elif event.is_action("ui_up"):
		step = -48.0
	elif event.is_action("ui_page_down"):
		step = sc.size.y * 0.9
	elif event.is_action("ui_page_up"):
		step = -sc.size.y * 0.9
	if step == 0.0:
		return
	var before := sc.scroll_vertical
	sc.scroll_vertical = int(before + step)
	if sc.scroll_vertical != before:
		text.accept_event()
