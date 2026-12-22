class_name SaveData
extends RefCounted
## Checks a saved game before it is trusted. The save is decoded without objects, but saves get
## shared, and their text ends up in rich-text labels: a tag such as [img] or [font] makes Godot
## load a file (and a resource file can carry a script), and a link in a debrief is opened by the
## system. So a save must have the structure GameState.from_dict expects, and every string in it is
## stripped of all markup except plain formatting.

## Formatting the game's own text uses. Any other tag in square brackets is removed.
const SAFE_TAGS := ["b", "i", "u", "s", "color", "center", "font_size", "lb", "rb"]

## Fields from_dict reads unconditionally, with their types.
const REQUIRED := {
	"seed": TYPE_INT, "difficulty": TYPE_STRING, "width": TYPE_INT, "height": TYPE_INT,
	"tiles": TYPE_DICTIONARY, "cells": TYPE_ARRAY, "structures": TYPE_DICTIONARY, "units": TYPE_DICTIONARY,
	"enemies": TYPE_DICTIONARY, "carriers": TYPE_DICTIONARY, "ruins": TYPE_DICTIONARY, "techs": TYPE_DICTIONARY,
	"supplies": TYPE_INT, "rp": TYPE_INT, "turn": TYPE_INT, "wave": TYPE_INT, "waves_total": TYPE_INT,
	"next_wave_turn": TYPE_INT, "phase": TYPE_STRING, "result": TYPE_STRING, "result_reason": TYPE_STRING,
	"explored": TYPE_DICTIONARY, "recon": TYPE_ARRAY, "recon_used_turn": TYPE_INT, "stats": TYPE_DICTIONARY,
	"score": TYPE_INT, "messages": TYPE_ARRAY, "rng_seed": TYPE_INT, "rng_state": TYPE_INT, "next_id": TYPE_INT,
	"waves_cleared": TYPE_DICTIONARY, "last_wave_report": TYPE_DICTIONARY, "capital_id": TYPE_INT,
	"ai": TYPE_DICTIONARY, "story": TYPE_DICTIONARY,
}
## Fields older saves may lack (from_dict has defaults); when present they must have these types.
const OPTIONAL := {
	"threat_west": TYPE_BOOL, "mission": TYPE_DICTIONARY, "env": TYPE_DICTIONARY, "weather": TYPE_STRING,
	"weather_seed": TYPE_INT, "weather_state": TYPE_INT, "interceptors": TYPE_INT, "landings": TYPE_DICTIONARY,
	"objectives": TYPE_ARRAY, "forecast": TYPE_DICTIONARY, "energy": TYPE_INT, "brownout_turns": TYPE_INT,
	"comms_turns": TYPE_INT, "confidence_turns": TYPE_INT, "repairs_used": TYPE_INT, "procured_turn": TYPE_INT,
	"landings_spawned": TYPE_BOOL, "intel_seed": TYPE_INT, "intel_state": TYPE_INT, "forced_weather": TYPE_STRING,
	"infra_names": TYPE_DICTIONARY,
}
const PHASES := ["player", "enemy", "over"]
const RESULTS := ["", "victory", "defeat"]
const MAX_ENTRIES := 5000      # tiles, structures, enemies, messages... (a map is 24 x 16 = 384 hexes)

static var _tag := RegEx.create_from_string("^\\[(/?)([A-Za-z_]+)([^\\[\\]]*)\\]")
static var _tag_value := RegEx.create_from_string("^=(#[0-9A-Fa-f]{3,8}|[A-Za-z_]+|[0-9]{1,3})$")


## A save file's bytes: the layout FileAccess.store_var writes (a 32-bit length, then the encoded
## value), so saves stay readable by older versions.
static func encode(d: Dictionary) -> PackedByteArray:
	var payload := var_to_bytes(d)
	var data := PackedByteArray()
	data.resize(4)
	data.encode_u32(0, payload.size())
	data.append_array(payload)
	return data


## The dictionary in a save file's bytes, decoded without objects, or null. The declared length
## must match the file, so a tiny file can't make the game allocate gigabytes first (get_var does).
static func decode(data: PackedByteArray) -> Variant:
	if data.size() < 8 or data.decode_u32(0) != data.size() - 4:
		return null
	var d = bytes_to_var(data.slice(4))
	return d if typeof(d) == TYPE_DICTIONARY else null


## Text with only plain formatting tags left: other tags are dropped, and a "[" that does not open
## an allowed tag is escaped, so nothing in the result can load a file or carry a link.
static func clean_markup(s: String) -> String:
	if not s.contains("["):
		return s
	var out := ""
	var i := 0
	while i < s.length():
		var c := s[i]
		if c != "[":
			out += c
			i += 1
			continue
		var m := _tag.search(s.substr(i))
		if m == null:
			out += "[lb]"
			i += 1
			continue
		var name := m.get_string(2).to_lower()
		var arg := m.get_string(3)
		if SAFE_TAGS.has(name) and (arg == "" or _tag_value.search(arg) != null):
			out += m.get_string()
		i += m.get_end()
	return out


## The same value with clean_markup applied to every string in it.
static func clean(v):
	match typeof(v):
		TYPE_STRING:
			return clean_markup(v)
		TYPE_ARRAY:
			var a: Array = []
			for x in v:
				a.append(clean(x))
			return a
		TYPE_DICTIONARY:
			var d := {}
			for k in v:
				d[k] = clean(v[k])
			return d
	return v


## "" when a decoded save looks sound, otherwise what is wrong with it.
static func problem(d: Dictionary) -> String:
	if int(d.get("version", 0)) != GameState.SAVE_VERSION:
		return "made by an incompatible version"
	for k in REQUIRED:
		if not d.has(k):
			return "missing %s" % k
		if typeof(d[k]) != REQUIRED[k]:
			return "%s has the wrong type" % k
	for k in OPTIONAL:
		if d.has(k) and typeof(d[k]) != OPTIONAL[k]:
			return "%s has the wrong type" % k
	if not Defs.DIFFICULTY.has(d["difficulty"]):
		return "unknown difficulty"
	if not PHASES.has(d["phase"]) or not RESULTS.has(d["result"]):
		return "unknown phase or result"
	if d["width"] < 1 or d["width"] > 64 or d["height"] < 1 or d["height"] > 64 or d["turn"] < 1 or d["turn"] > 10000:
		return "map size or turn out of range"
	var mission: Dictionary = d.get("mission", {})
	var mid = mission.get("id", "")
	if typeof(mid) != TYPE_STRING or (mid != "" and not Missions.MISSIONS.has(mid)):
		return "unknown mission"
	for k in ["tiles", "cells", "structures", "units", "enemies", "messages", "explored", "ruins"]:
		if d[k].size() > MAX_ENTRIES:
			return "%s is too large" % k
	for h in d["tiles"]:
		if typeof(h) != TYPE_VECTOR2I or not Defs.TERRAIN.has(d["tiles"][h]):
			return "bad terrain"
	for h in d["cells"]:
		if typeof(h) != TYPE_VECTOR2I:
			return "bad map cell"
	for pair in [["structures", Defs.STRUCTURES], ["units", Defs.UNITS], ["enemies", Defs.ENEMIES]]:
		for e in d[pair[0]].values():
			if typeof(e) != TYPE_DICTIONARY or not pair[1].has(e.get("kind", "")) or typeof(e.get("pos")) != TYPE_VECTOR2I or typeof(e.get("hp")) != TYPE_INT:
				return "bad entry in %s" % pair[0]
	for m in d["messages"]:
		if typeof(m) != TYPE_DICTIONARY or typeof(m.get("text")) != TYPE_STRING:
			return "bad log entry"
	return ""
