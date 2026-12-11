extends Node
## Cross-scene session data: how the next game should start, save games and high scores.

## Tests pass "-- --sandbox" so they never touch the player's real save or Hall of Fame.
var SAVE_PATH := "user://sandbox_savegame.dat" if OS.get_cmdline_user_args().has("--sandbox") else "user://savegame.dat"
var SCORES_PATH := "user://sandbox_highscores.cfg" if OS.get_cmdline_user_args().has("--sandbox") else "user://highscores.cfg"
var CAMPAIGN_PATH := "user://sandbox_campaign.cfg" if OS.get_cmdline_user_args().has("--sandbox") else "user://campaign.cfg"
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


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game(st: GameState) -> bool:
	if st == null or st.result != "":
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(st.to_dict())
	f.close()
	return true


func load_game() -> GameState:
	if not has_save():
		return null
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return null
	var d = f.get_var(false)
	f.close()
	if typeof(d) != TYPE_DICTIONARY:
		return null
	return GameState.from_dict(d)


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
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func highscores() -> Array:
	var cfg := ConfigFile.new()
	if cfg.load(SCORES_PATH) != OK:
		return []
	return cfg.get_value("scores", "list", [])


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
	var cfg := ConfigFile.new()
	cfg.set_value("scores", "list", list)
	cfg.save(SCORES_PATH)
	return rank


# --------------------------------------------------------------------------------------------
# Story campaign progress
# --------------------------------------------------------------------------------------------

## {mission id: {"done": bool, "stars": int, "score": int, "attempts": int}}
func campaign_progress() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(CAMPAIGN_PATH) != OK:
		return {}
	var d = cfg.get_value("campaign", "missions", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}


## Records a finished mission, keeping the best stars and score.
func record_mission(id: String, won: bool, stars: int, score: int, bonus: Array = []) -> void:
	var cfg := _campaign_cfg()
	var all := campaign_progress()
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
	cfg.set_value("campaign", "missions", all)
	cfg.save(CAMPAIGN_PATH)


## The campaign file as it is on disk (missions and story pages read), or an empty one.
func _campaign_cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	if cfg.load(CAMPAIGN_PATH) != OK:
		cfg = ConfigFile.new()
	return cfg


## Whether the player has been shown a story page set ("prologue", "epilogue").
func story_seen(key: String) -> bool:
	var seen = _campaign_cfg().get_value("story", "seen", [])
	return typeof(seen) == TYPE_ARRAY and seen.has(key)


func mark_story_seen(key: String) -> void:
	if story_seen(key):
		return
	var cfg := _campaign_cfg()
	var seen = cfg.get_value("story", "seen", [])
	if typeof(seen) != TYPE_ARRAY:
		seen = []
	seen.append(key)
	cfg.set_value("story", "seen", seen)
	cfg.save(CAMPAIGN_PATH)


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


func reset_campaign() -> void:
	if FileAccess.file_exists(CAMPAIGN_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMPAIGN_PATH))
