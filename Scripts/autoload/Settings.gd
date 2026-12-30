extends Node
## Persistent user settings (audio, animation speed, display) and global theme setup.

signal changed

var PATH := "user://sandbox_settings.json" if OS.get_cmdline_user_args().has("--sandbox") else "user://settings.json"
## The settings file of version 1.3 and older: read once (safely) if there is no settings.json yet.
var LEGACY_PATH := "user://sandbox_settings.cfg" if OS.get_cmdline_user_args().has("--sandbox") else "user://settings.cfg"
const SPEEDS := [1.0, 1.5, 2.5, 4.0]

var master_volume := 0.85
var music_volume := 0.65
var sfx_volume := 0.85
var anim_speed := 1.5
var skip_animations := false
var fullscreen := false
var edge_pan := false
var show_grid := true
var show_intents := true
var tutorial_hints := true
var tutorial_done := false       # the one-minute field training has been completed or skipped
var screen_shake := 1.0          # 0 off, 0.5 gentle, 1 full
var follow_action := true        # the camera glides to attacks off screen during the enemy phase
var reduce_flashing := false     # no explosion flashes or lightning; hits tint gently instead of flashing
var show_aid := -1               # the player aid: -1 until chosen (shown on Recruit and in Mission 1), 0 hidden, 1 shown
var touch_controls := -1         # -1 on from the first touch (see Touch), 0 off: a finger acts as a mouse, 1 on


func _ready() -> void:
	# Alt+Enter and F11 toggle fullscreen everywhere, the pause menu included.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Smaller than this, the map and the side panels crowd each other. Above it the picture scales.
	get_window().min_size = Vector2i(1024, 576)
	UITheme.init()
	get_tree().root.theme = UITheme.theme
	_ensure_buses()
	load_settings()
	apply()


func _ensure_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	# A limiter on the master bus keeps stacked explosions and music from clipping.
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.8
		limiter.pre_gain_db = 0.0
		AudioServer.add_bus_effect(0, limiter)


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(music_volume, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(sfx_volume, 0.0001)))
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and not (want == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(want)
	Effects.reduce_flashing = reduce_flashing
	changed.emit()


## Someone who already has a campaign save or a Hall of Fame entry (from an earlier version)
## is not sent through Field Training automatically; it stays available in the main menu.
func _returning_player() -> bool:
	if OS.get_cmdline_user_args().has("--sandbox"):
		return false
	for f in ["savegame.dat", "highscores.json", "highscores.cfg"]:
		if FileAccess.file_exists("user://" + f):
			return true
	return false


## Volumes are 0-1; the rest are switches, except the animation speed, the screen shake, the player
## aid and the touch controls, which take only the values the game offers.
const VOLUMES := ["master_volume", "music_volume", "sfx_volume"]
const SWITCHES := ["skip_animations", "fullscreen", "edge_pan", "show_grid", "show_intents", "tutorial_hints", "tutorial_done", "follow_action", "reduce_flashing"]
const SHAKES := [0.0, 0.5, 1.0]


func save_settings() -> bool:
	var d := {"anim_speed": anim_speed, "screen_shake": screen_shake, "show_aid": show_aid, "touch_controls": touch_controls}
	for k in VOLUMES + SWITCHES:
		d[k] = get(k)
	return SafeFile.write_json(PATH, d)


func load_settings() -> void:
	var d = _read_saved()
	if d == null:
		tutorial_done = _returning_player()
		return
	for k in VOLUMES:
		if typeof(d.get(k)) in [TYPE_INT, TYPE_FLOAT]:
			set(k, clampf(float(d[k]), 0.0, 1.0))
	for k in SWITCHES:
		if typeof(d.get(k)) == TYPE_BOOL:
			set(k, d[k])
	# A settings file from 1.0 has no tutorial key: that player already knows the game.
	if not d.has("tutorial_done"):
		tutorial_done = true
	if typeof(d.get("anim_speed")) in [TYPE_INT, TYPE_FLOAT] and SPEEDS.has(float(d["anim_speed"])):
		anim_speed = float(d["anim_speed"])
	if typeof(d.get("screen_shake")) in [TYPE_INT, TYPE_FLOAT] and SHAKES.has(float(d["screen_shake"])):
		screen_shake = float(d["screen_shake"])
	for k in ["show_aid", "touch_controls"]:
		if typeof(d.get(k)) in [TYPE_INT, TYPE_FLOAT] and [-1.0, 0.0, 1.0].has(float(d[k])):
			set(k, int(d[k]))


## The saved settings as a flat dictionary, from settings.json (or a copy a crash left), or from a
## 1.3 settings.cfg read safely (SafeFile.read_legacy_cfg); null when there are none.
func _read_saved() -> Variant:
	for p in SafeFile.candidates(PATH):
		var v = SafeFile.read_json(p)
		if typeof(v) == TYPE_DICTIONARY:
			return v
	SafeFile.set_aside(PATH)
	var cfg := SafeFile.read_legacy_cfg(LEGACY_PATH)
	if cfg == null:
		return null
	var keys := {"master_volume": ["audio", "master"], "music_volume": ["audio", "music"], "sfx_volume": ["audio", "sfx"],
		"anim_speed": ["game", "anim_speed"], "skip_animations": ["game", "skip_animations"], "edge_pan": ["game", "edge_pan"],
		"show_grid": ["game", "show_grid"], "show_intents": ["game", "show_intents"], "tutorial_hints": ["game", "tutorial_hints"],
		"tutorial_done": ["game", "tutorial_done"], "screen_shake": ["game", "screen_shake"],
		"follow_action": ["game", "follow_action"], "fullscreen": ["display", "fullscreen"]}
	var d := {}
	for k in keys:
		if cfg.has_section_key(keys[k][0], keys[k][1]):
			d[k] = cfg.get_value(keys[k][0], keys[k][1])
	return d


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and (k.keycode == KEY_F11 or (k.alt_pressed and k.keycode in [KEY_ENTER, KEY_KP_ENTER])):
		set_and_save("fullscreen", not fullscreen)
		get_viewport().set_input_as_handled()


func set_and_save(key: String, value) -> void:
	set(key, value)
	save_settings()
	apply()
