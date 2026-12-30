class_name Wording
extends RefCounted
## Text that names a click or a key carries its touch version beside it: "{Click|Tap} a hex{ (or
## press [b]1[/b])|}". `of` picks the side for how the game is being played. Braces without a bar
## (a color or city name to fill in) are left alone.

## Whether touch controls are on (set by Touch).
static var touch := false
static var _pair: RegEx


static func of(text: String) -> String:
	return pick(text, touch)


static func pick(text: String, as_touch: bool) -> String:
	if not text.contains("|"):
		return text
	if _pair == null:
		_pair = RegEx.create_from_string("\\{([^{}|]*)\\|([^{}|]*)\\}")
	return _pair.sub(text, "$2" if as_touch else "$1", true)
