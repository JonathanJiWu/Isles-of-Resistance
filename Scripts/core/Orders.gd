class_name Orders
extends RefCounted
## What an order aimed at a hex of the map would do, for the order bar (touch controls): its title,
## its facts (cost, reach) and the word for its key, or the reason it can't be given. The board's
## range outlines use the same figures.
##
## Each order is {ok, title, facts, verb}; `facts` is the reason when `ok` is false. The ask_*
## functions give the same before a hex is aimed at, with what to tap first.


static func build(st: GameState, kind: String, h: Vector2i) -> Dictionary:
	var facts := "%d supplies" % st.build_cost(kind)
	if reach(st, kind, h) > 0:
		facts += " · reaches " + hexes(reach(st, kind, h))
	elif kind == "radar":
		facts += " · sees " + hexes(sight(st, kind, h))
	return _order(Defs.structure_name(kind), st.build_check(kind, h), facts, "Build here")


static func recon(st: GameState, h: Vector2i) -> Dictionary:
	return _order("Recon Flight", st.recon_check(h), "%d supplies · shows everything within %s until your next turn" % [Defs.RECON_COST, hexes(Defs.RECON_RADIUS)], "Fly here")


static func strike(st: GameState, sid: int, h: Vector2i) -> Dictionary:
	var t: Dictionary = st.naval_by_id(naval_at(st, h))
	if t.is_empty() or not st.naval_visible(t):
		return _order("Strike", "No spotted carrier or landing group here", "", "Strike")
	return _order("Strike %s" % t.get("name", Defs.CARRIER["name"]), st.strike_check(sid, t["id"]),
		"%d supplies · %d/%d HP" % [st.strike_cost(st.structures[sid]), t["hp"], t["max_hp"]], "Strike")


static func relocate(st: GameState, sid: int, h: Vector2i) -> Dictionary:
	return _order("Relocate " + Defs.structure_name(st.structures[sid]["kind"]), st.relocate_check(sid, h),
		"%d supplies · holds fire during the next raid" % Defs.RELOCATE_COST, "Move here")


## A unit's order at a hex it can reach or attack; {} anywhere else, where a tap selects instead.
static func unit(st: GameState, u: Dictionary, h: Vector2i, reachable: Dictionary, targets: Array) -> Dictionary:
	for id in targets:
		var t: Dictionary = st.enemies.get(id, st.naval_by_id(id))
		if not t.is_empty() and t["pos"] == h:
			var foe: String = Defs.enemy_name(t["kind"]) if st.enemies.has(id) else t.get("name", Defs.CARRIER["name"])
			return _order("Attack " + foe, "", "%d/%d HP" % [t["hp"], t["max_hp"]], "Attack")
	if reachable.has(h):
		return _order(Defs.unit_name(u["kind"]), "", "moves " + hexes(int(reachable[h])), "Move here")
	return {}


static func ask_build(st: GameState, kind: String) -> Dictionary:
	var shows: bool = Defs.STRUCTURES[kind].has("range") or kind == "radar"
	return _ask(Defs.structure_name(kind), "%d supplies · tap a hex to %s" % [st.build_cost(kind), "see its reach" if shows else "place it"], "Build here")


static func ask_recon(st: GameState) -> Dictionary:
	return _ask("Recon Flight", "%d supplies · tap an area within %s of %s or an %s" % [Defs.RECON_COST, hexes(Defs.RECON_RANGE), st.capital().get("name", "the capital"), Defs.structure_name("airbase")], "Fly here")


static func ask_strike(st: GameState, sid: int) -> Dictionary:
	return _ask("Strike", "%d supplies · tap a spotted carrier or landing group" % st.strike_cost(st.structures[sid]), "Strike")


static func ask_relocate(st: GameState, sid: int) -> Dictionary:
	return _ask("Relocate " + Defs.structure_name(st.structures[sid]["kind"]), "%d supplies · tap a highlighted hex" % Defs.RELOCATE_COST, "Move here")


static func ask_unit(u: Dictionary, reachable: Dictionary, targets: Array) -> Dictionary:
	var foe := "ringed ship" if u["kind"] == "droneboat" else "ringed enemy"
	var line := "Tap a highlighted hex to move, or a %s to attack" % foe
	if targets.is_empty():
		line = "Tap a highlighted hex to move"
	elif reachable.is_empty():
		line = "Tap a %s to attack" % foe
	return _ask(Defs.unit_name(u["kind"]), line, "Attack" if reachable.is_empty() else "Move here")


## How far a site of this kind would reach from a hex, and how far it would see (terrain, research
## and weather included).
static func reach(st: GameState, kind: String, h: Vector2i) -> int:
	return st.s_range({"kind": kind, "pos": h})


static func sight(st: GameState, kind: String, h: Vector2i) -> int:
	return st.s_vision({"kind": kind, "pos": h})


## The id of the carrier or landing group at a hex, seen or not, or -1.
static func naval_at(st: GameState, h: Vector2i) -> int:
	for t in st.naval_targets():
		if t["pos"] == h:
			return t["id"]
	return -1


static func hexes(n: int) -> String:
	return "1 hex" if n == 1 else "%d hexes" % n


static func _order(title: String, why: String, facts: String, verb: String) -> Dictionary:
	return {"ok": why == "", "title": title, "facts": facts if why == "" else why, "verb": verb}


static func _ask(title: String, line: String, verb: String) -> Dictionary:
	return {"ok": false, "title": title, "facts": line, "verb": verb}
