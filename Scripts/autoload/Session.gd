extends Node
## Cross-scene session data: how the next game should start, save games and high scores.

## Tests pass "-- --sandbox" so they never touch the player's real save or Hall of Fame.
var _prefix := "user://sandbox_" if OS.get_cmdline_user_args().has("--sandbox") else "user://"
var SAVE_PATH := _prefix + "savegame.dat"
var SCORES_PATH := _prefix + "highscores.json"
var CAMPAIGN_PATH := _prefix + "campaign.json"
## The same data as ConfigFiles, from version 1.3 and older: migrated once, never written again.
var LEGACY_SCORES := _prefix + "highscores.cfg"
var LEGACY_CAMPAIGN := _prefix + "campaign.cfg"
const MAX_SCORES := 8

var pending := {"mode": "new", "seed": 0, "difficulty": "veteran"}
## Set when a mission's debrief sends the player back to the campaign: the main menu then opens
## the mission list straight away.
var open_campaign := false


func start_new(seed_value: int, difficulty: String, tutorial: bool = false) -> void:
	pending = {"mode": "new", "seed": seed_value, "difficulty": difficulty, "tutorial": tutorial}
	Transition.go("res://Scenes/Game.tscn")


## Starts a story-campaign mission (see Missions.gd) on its fixed map and seed.
func start_mission(id: String) -> void:
	var m := Missions.config(id)
	if m.is_empty():
		return
	pending = {"mode": "new", "seed": int(m["seed"]), "difficulty": String(m.get("difficulty", "regular")), "mission": m}
	Transition.go("res://Scenes/Game.tscn")


func continue_game() -> void:
	pending = {"mode": "load"}
	Transition.go("res://Scenes/Game.tscn")


func to_menu() -> void:
	Transition.go("res://Scenes/Main.tscn")


## True when there is a saved game, readable or not (see save_unreadable).
func has_save() -> bool:
	return SafeFile.any_exists(SAVE_PATH)


## True when a saved game exists but none of its copies can be read.
func save_unreadable() -> bool:
	return has_save() and load_game() == null


## Saves the game; false if it could not be written (the previous save is then kept).
func save_game(st: GameState) -> bool:
	if st == null or st.result != "":
		return false
	return SafeFile.write_bytes(SAVE_PATH, SaveData.encode(st.to_dict()), func(b: PackedByteArray) -> bool:
		return SaveData.decode(b) != null)


## The saved game, from the newest copy that reads back sound; null if none does.
func load_game() -> GameState:
	for path in SafeFile.candidates(SAVE_PATH):
		var st := _read_save(path)
		if st != null:
			return st
	return null


## One save file, decoded without objects, checked (SaveData.problem) and with its text cleaned
## of markup (SaveData.clean) before GameState is built from it.
func _read_save(path: String) -> GameState:
	var d = SaveData.decode(SafeFile.read_bytes(path, SafeFile.MAX_SAVE))
	if d == null or SaveData.problem(d) != "":
		return null
	return GameState.from_dict(SaveData.clean(d))


func save_summary() -> Dictionary:
	var was_real: bool = Defs.real
	var st := load_game()
	Defs.real = was_real   # loading flips the naming layer; a peek at the save must not
	if st == null:
		return {}
	return {"turn": st.turn, "wave": st.wave, "waves_total": st.waves_total,
		"difficulty": Defs.DIFFICULTY[st.difficulty]["name"], "score": st.score,
		"mission": int(st.mission.get("num", 0)), "mission_title": String(st.mission.get("title", ""))}


func delete_save() -> void:
	SafeFile.remove(SAVE_PATH)


## The Hall of Fame, best first. Entries that don't look like scores are dropped.
func highscores() -> Array:
	var raw = _read_json(SCORES_PATH)
	if raw == null:
		var cfg := SafeFile.read_legacy_cfg(LEGACY_SCORES)
		raw = {"scores": cfg.get_value("scores", "list", [])} if cfg != null else {}
	var list: Array = []
	var scores = raw.get("scores", []) if typeof(raw) == TYPE_DICTIONARY else []
	if typeof(scores) != TYPE_ARRAY:
		return []
	for e in scores:
		var clean := _clean_score(e)
		if not clean.is_empty():
			list.append(clean)
	list.sort_custom(func(a, b): return a["score"] > b["score"])
	return list.slice(0, MAX_SCORES)


static func _clean_score(e) -> Dictionary:
	if typeof(e) != TYPE_DICTIONARY:
		return {}
	for k in ["score", "turn", "seed"]:
		if not (typeof(e.get(k)) in [TYPE_INT, TYPE_FLOAT]):
			return {}
	if not ["victory", "defeat"].has(e.get("result")) or not Defs.DIFFICULTY.has(e.get("difficulty")):
		return {}
	var waves := String(e.get("waves", ""))
	var date := String(e.get("date", ""))
	if not RegEx.create_from_string("^[0-9]{1,3}/[0-9]{1,3}$").search(waves) or not RegEx.create_from_string("^[0-9-]{0,10}$").search(date):
		return {}
	return {"score": int(e["score"]), "result": e["result"], "difficulty": e["difficulty"], "turn": int(e["turn"]),
		"waves": waves, "date": date, "seed": int(e["seed"])}


## Records a finished campaign. Returns its rank (0-based) or -1 if it did not place.
func add_score(st: GameState) -> int:
	if st.score <= 0:
		return -1
	var list := highscores()
	var entry := {
		"score": st.score, "result": st.result, "difficulty": st.difficulty, "turn": st.turn,
		"waves": "%d/%d" % [st.wave, st.waves_total], "date": Time.get_date_string_from_system(), "seed": st.seed_value,
	}
	list.append(entry)
	list.sort_custom(func(a, b): return a["score"] > b["score"])
	var rank := list.find(entry)
	if list.size() > MAX_SCORES:
		list.resize(MAX_SCORES)
	if rank >= MAX_SCORES:
		rank = -1
	SafeFile.write_json(SCORES_PATH, {"scores": list})
	return rank


## JSON from the newest sound copy of a file. A file that exists but can't be read is put aside
## (SafeFile.set_aside) so the next write starts fresh without destroying it.
func _read_json(path: String) -> Variant:
	for p in SafeFile.candidates(path):
		var v = SafeFile.read_json(p)
		if typeof(v) == TYPE_DICTIONARY:
			return v
	SafeFile.set_aside(path)
	return null


# --------------------------------------------------------------------------------------------
# Story campaign progress
# --------------------------------------------------------------------------------------------

## {mission id: {"done": bool, "stars": int, "score": int, "attempts": int, "bonus": [int]}}
func campaign_progress() -> Dictionary:
	return _campaign_data()["missions"]


## The campaign file, checked: {"missions": {...}, "story_seen": [...]}. A 1.3 campaign.cfg is
## read once (safely) when there is no campaign.json yet.
func _campaign_data() -> Dictionary:
	var raw = _read_json(CAMPAIGN_PATH)
	if raw == null:
		var cfg := SafeFile.read_legacy_cfg(LEGACY_CAMPAIGN)
		raw = {"missions": cfg.get_value("campaign", "missions", {}), "story_seen": cfg.get_value("story", "seen", [])} if cfg != null else {}
	var out := {"missions": {}, "story_seen": []}
	var missions = raw.get("missions", {})
	if typeof(missions) == TYPE_DICTIONARY:
		for id in missions:
			var r = missions[id]
			if not Missions.ORDER.has(id) or typeof(r) != TYPE_DICTIONARY:
				continue
			var bonus: Array = []
			for b in (r.get("bonus", []) if typeof(r.get("bonus", [])) == TYPE_ARRAY else []):
				if typeof(b) in [TYPE_INT, TYPE_FLOAT] and int(b) >= 0 and int(b) < 8 and not bonus.has(int(b)):
					bonus.append(int(b))
			bonus.sort()
			out["missions"][id] = {"done": r.get("done", false) == true, "stars": clampi(_int(r.get("stars")), 0, 3),
				"score": maxi(_int(r.get("score")), 0), "attempts": maxi(_int(r.get("attempts")), 0), "bonus": bonus}
	var seen = raw.get("story_seen", [])
	if typeof(seen) == TYPE_ARRAY:
		for k in seen:
			if k in ["prologue", "epilogue"] and not out["story_seen"].has(k):
				out["story_seen"].append(k)
	return out


static func _int(v) -> int:
	return int(v) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else 0


## Records a finished mission, keeping the best stars and score. False if it could not be saved.
func record_mission(id: String, won: bool, stars: int, score: int, bonus: Array = []) -> bool:
	var data := _campaign_data()
	var all: Dictionary = data["missions"]
	var rec: Dictionary = all.get(id, {"done": false, "stars": 0, "score": 0, "attempts": 0})
	rec["attempts"] = int(rec.get("attempts", 0)) + 1
	if won:
		rec["done"] = true
		rec["stars"] = maxi(int(rec.get("stars", 0)), stars)
		rec["score"] = maxi(int(rec.get("score", 0)), score)
		# Every bonus goal met in any winning run, so the mission card can say which are left.
		var met: Array = rec.get("bonus", []).duplicate()
		for i in bonus:
			if not met.has(int(i)):
				met.append(int(i))
		met.sort()
		rec["bonus"] = met
		# A star stays earned: bonus goals met in different winning runs all count.
		rec["stars"] = maxi(int(rec["stars"]), 1 + met.size())
	all[id] = rec
	return SafeFile.write_json(CAMPAIGN_PATH, data)


## Whether the player has been shown a story page set ("prologue", "epilogue").
func story_seen(key: String) -> bool:
	return _campaign_data()["story_seen"].has(key)


func mark_story_seen(key: String) -> void:
	var data := _campaign_data()
	if data["story_seen"].has(key):
		return
	data["story_seen"].append(key)
	SafeFile.write_json(CAMPAIGN_PATH, data)


## True once the last mission has been won.
func campaign_complete() -> bool:
	return bool(campaign_progress().get(Missions.ORDER[Missions.ORDER.size() - 1], {}).get("done", false))


## The first mission is always open; each later one opens when the one before it is complete.
func mission_unlocked(id: String) -> bool:
	var i := Missions.ORDER.find(id)
	if i < 0:
		return false
	if i == 0:
		return true
	return bool(campaign_progress().get(Missions.ORDER[i - 1], {}).get("done", false))


## Forgets all campaign progress, including a 1.3 campaign.cfg that would otherwise be migrated.
func reset_campaign() -> void:
	SafeFile.remove(CAMPAIGN_PATH)
	if FileAccess.file_exists(LEGACY_CAMPAIGN):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_CAMPAIGN))
