class_name MissionRules
extends RefCounted
## Runs a story-campaign mission on top of the normal simulation: start setup, scripted events,
## goal tracking, victory and defeat. Mission data lives in Missions.gd.


## Applies the mission's starting conditions to a freshly set-up game.
static func setup(st: GameState) -> void:
	var m: Dictionary = st.mission
	# Granted for what they unlock (structures, units, abilities). Research bonuses that apply at the
	# moment of research, such as Hardened Shelters' +25% capital and city HP, are deliberately not
	# applied: the missions are balanced without them, and the campaign never shows research text.
	for t in m.get("techs", []):
		st.techs[t] = true
	for s in m.get("start", []):
		var h := st.mission_cell(s["at"])
		if st.tiles.has(h) and st.structure_at(h).is_empty() and not st.is_water(h):
			st._add_structure(String(s["kind"]), h)
	if m.has("energy"):
		st.energy = int(m["energy"])
	if m.has("first_wave"):
		st.next_wave_turn = int(m["first_wave"])
	var known: Array = m.get("known", [])
	for s in st.structures.values():
		if known.has(s["kind"]):
			st.ai.reveal(s["id"])
	st.ai.baseline_known = st.ai.known.size()


## Fires the events scheduled for the current turn (called at the start of each player turn).
static func run_events(st: GameState) -> void:
	for ev in st.mission.get("events", []):
		if int(ev.get("turn", -1)) != st.turn:
			continue
		var story: Campaign = st.story
		if ev.has("beat"):
			var b: Dictionary = ev["beat"]
			story.beats.append({"speaker": b["speaker"], "text": b["text"], "title": b.get("title", "")})
		if ev.has("hint"):
			story.hints.append(ev["hint"])
		if ev.has("news"):
			story.news.push_front(ev["news"])
		if ev.has("comms"):
			st.comms_turns = maxi(st.comms_turns, int(ev["comms"]))
			st.compute_visibility()
		if ev.has("give"):
			var g: Dictionary = ev["give"]
			st.supplies += int(g.get("supplies", 0))
			st.interceptors = mini(Defs.INTERCEPTOR_CAP, st.interceptors + int(g.get("interceptors", 0)))
			st.energy += int(g.get("energy", 0))
		if ev.has("pressure"):
			story.add_pressure(st, int(ev["pressure"]))
		if ev.get("landings", false):
			story.launch_landings(st)
		if ev.has("situation") and story.pending == "":
			story._start_situation(st, String(ev["situation"]), String(ev.get("city", "")))


# --------------------------------------------------------------------------------------------
# Goals
# --------------------------------------------------------------------------------------------

## "done", "failed" or "" (still open) for one goal.
static func goal_status(st: GameState, g: Dictionary) -> String:
	match g.get("type", ""):
		"survive":
			if st.wave >= st.waves_total and _raids_over(st) and st.landings.is_empty():
				return "done"
		"kills":
			if _kills(st, g) >= int(g["count"]):
				return "done"
			if st.wave >= st.waves_total and _raids_over(st):
				return "failed"
		"protect":
			return "done" if not _protected(st, g).is_empty() else "failed"
		"sink_landings":
			if st.story.flags.has("beachhead"):
				return "failed"
			var sunk: int = st.story.sunk_landings.size() + st.story.withdrawn_landings.size()
			var need := int(g.get("count", 1))
			if st.story.landings_launched:
				# Only the groups that sailed can be sunk: if a target city fell first, fewer sail.
				need = mini(need, sunk + st.landings.size())
			if sunk >= need:
				return "done"
		"objective":
			var any := false
			for o in st.objectives:
				if o["kind"] != g["kind"]:
					continue
				any = true
				if o["status"] == "failed":
					return "failed"
				if o["status"] == "active":
					return ""
			return "done" if any else ""
		"lost_max":
			return "done" if st.stats["structures_lost"] + st.stats["cities_lost"] <= int(g["count"]) else "failed"
		"interceptors_min":
			return "done" if st.interceptors >= int(g["count"]) else ""
		"no_city_lost":
			return "done" if st.stats["cities_lost"] == 0 else "failed"
		"no_city_hits":
			return "done" if not st.story.flags.has("city_hit") else "failed"
		"no_blackout":
			return "done" if not st.brownout() else ""
		"bm_intercepts":
			return "done" if int(st.stats.get("bm_intercepted", 0)) >= int(g["count"]) else ""
	return ""


## Progress text such as "3/5", or "" when there is nothing to count.
static func goal_progress(st: GameState, g: Dictionary) -> String:
	match g.get("type", ""):
		"survive":
			return "wave %d/%d" % [st.wave, st.waves_total]
		"kills":
			return "%d/%d" % [mini(_kills(st, g), int(g["count"])), int(g["count"])]
		"sink_landings":
			return "%d/%d" % [mini(st.story.sunk_landings.size() + st.story.withdrawn_landings.size(), int(g.get("count", 1))), int(g.get("count", 1))]
		"interceptors_min":
			return "%d/%d" % [st.interceptors, int(g["count"])]
		"bm_intercepts":
			return "%d/%d" % [int(st.stats.get("bm_intercepted", 0)), int(g["count"])]
		"lost_max":
			return "%d lost" % (st.stats["structures_lost"] + st.stats["cities_lost"])
	return ""


## Nothing left that is still attacking: what remains is heading home, watching, or directing.
static func _raids_over(st: GameState) -> bool:
	for e in st.enemies.values():
		if e["state"] == "rtb":
			continue
		if Defs.ENEMIES[e["kind"]]["role"] in ["scout", "aew"]:
			continue
		return false
	return true


static func _kills(st: GameState, g: Dictionary) -> int:
	var n := 0
	for k in g.get("kinds", []):
		n += int(st.stats["kills"].get(k, 0))
	return n


static func _protected(st: GameState, g: Dictionary) -> Dictionary:
	for s in st.structures.values():
		if g.has("name") and s["name"] == g["name"]:
			return s
		if g.has("kind") and not g.has("name") and s["kind"] == g["kind"]:
			return s
	return {}


## Victory when every goal is done; defeat when one fails. Returns {"result", "reason"}.
static func evaluate(st: GameState) -> Dictionary:
	var goals: Array = st.mission.get("goals", [])
	var all_done := not goals.is_empty()
	for g in goals:
		var s := goal_status(st, g)
		if s == "failed":
			var t := String(g.get("text", "objective"))
			return {"result": "defeat", "reason": "Mission failed: %s." % (t.left(1).to_lower() + t.substr(1))}
		if s != "done":
			all_done = false
	# Protect goals only count once everything else is achieved, so keep checking them last.
	if all_done:
		return {"result": "victory", "reason": "Mission complete: %s." % st.mission.get("title", "")}
	return {"result": "", "reason": ""}


## The debrief's note from home: the mission's "home" speaker and the text that fits the outcome:
## "loss", or on a win "spared" when the note's own goal ("when") is met and "hit" when it is not.
## {city} becomes the first city hit in the mission.
static func home_note(st: GameState) -> Dictionary:
	var h: Dictionary = st.mission.get("home", {})
	if h.is_empty() or st.result == "":
		return {}
	var key := "loss"
	if st.result == "victory":
		key = "spared" if goal_status(st, h.get("when", {})) == "done" else "hit"
	var hit: Array = st.story.cities_hit
	var city: String = String(hit[0]) if not hit.is_empty() else "the north"
	return {"speaker": String(h["speaker"]), "key": key, "text": String(h.get(key, "")).replace("{city}", city)}


## Indexes of the bonus goals met in a won mission.
static func bonus_met(st: GameState) -> Array:
	var out: Array = []
	if st.result != "victory":
		return out
	var b: Array = st.mission.get("bonus", [])
	for i in b.size():
		if goal_status(st, b[i]) == "done":
			out.append(i)
	return out


## Stars for a finished mission: one for the win, one per bonus goal met.
static func stars(st: GameState) -> int:
	if st.result != "victory":
		return 0
	var n := 1
	for g in st.mission.get("bonus", []):
		if goal_status(st, g) == "done":
			n += 1
	return n
