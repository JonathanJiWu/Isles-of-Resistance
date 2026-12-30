extends SceneTree
## Headless test suite.  Run with:
##   godot --headless --path . -s tests/run_tests.gd
## Add "-- --balance" to also print a balance report across many simulated campaigns, or
## "-- --only=touch_gestures,wording" to run just those tests.

var failures := 0
var checks := 0


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			for n in arg.trim_prefix("--only=").split(","):
				call("test_" + n)
			_finish(t0)
			return
	test_hex_math()
	test_map_generation()
	test_construction_and_economy()
	test_units_and_combat()
	test_research()
	test_save_roundtrip()
	test_determinism()
	test_events_wellformed()
	test_adaptive_ai()
	test_lore_integrity()
	test_campaign_story()
	test_tension_systems()
	test_canvas_batcher()
	test_art_framework()
	test_art_limits()
	test_taiwan_map()
	test_label_layout()
	test_music_cache()
	test_safe_saves()
	test_intel_archive()
	test_story_campaign()
	test_civilian_story()
	test_palette()
	test_faction_colours()
	test_palette_single_source()
	test_fonts()
	test_glyphs()
	test_pieces()
	test_site_counters()
	test_saved_board()
	test_counter_numbers()
	test_tokens()
	test_token_cost()
	test_board()
	test_sheets()
	test_theme_contrast()
	test_reference_pictures()
	test_title()
	test_documents()
	test_guides()
	test_touch_gestures()
	test_wording()
	test_touch_wording()
	test_orders()
	test_full_campaigns()
	if OS.get_cmdline_user_args().has("--balance"):
		balance_report()
	if OS.get_cmdline_user_args().has("--missions"):
		mission_report()
	_finish(t0)


func _finish(t0: int) -> void:
	print("")
	print("%d checks, %d failures (%d ms)" % [checks, failures, Time.get_ticks_msec() - t0])
	quit(1 if failures > 0 or checks == 0 else 0)


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("  FAIL: ", msg)


func section(name: String) -> void:
	print("- ", name)


# --------------------------------------------------------------------------------------------

func test_hex_math() -> void:
	section("hex math")
	var a := Vector2i(0, 0)
	check(Hex.distance(a, Vector2i(3, -1)) == 3, "distance")
	check(Hex.neighbors(a).size() == 6, "six neighbours")
	for nb in Hex.neighbors(a):
		check(Hex.distance(a, nb) == 1, "neighbour distance 1")
	check(Hex.in_range(a, 2).size() == 19, "range 2 has 19 hexes")
	check(Hex.ring(a, 3).size() == 18, "ring 3 has 18 hexes")
	for h in [Vector2i(3, 5), Vector2i(-2, 7), Vector2i(10, 0)]:
		check(Hex.from_pixel(Hex.to_pixel(h)) == h, "pixel round trip %s" % h)
		check(Hex.from_pixel(Hex.to_pixel(h) + Vector2(10, -8)) == h, "pixel inside hex %s" % h)
	for col in 6:
		for row in 6:
			check(Hex.axial_to_offset(Hex.offset_to_axial(col, row)) == Vector2i(col, row), "offset round trip")
	var ln := Hex.line(Vector2i(0, 0), Vector2i(4, -2))
	check(ln.size() == 5 and ln[0] == Vector2i(0, 0) and ln[4] == Vector2i(4, -2), "line endpoints")
	for i in 6:
		var e := Hex.edge(Vector2.ZERO, i)
		var mid := (e[0] + e[1]) * 0.5
		var toward := Hex.to_pixel(Hex.DIRS[i]).normalized()
		check(mid.normalized().dot(toward) > 0.99, "edge %d faces its neighbour" % i)
	var path := Pathfinder.find(Vector2i(0, 0), Vector2i(5, 0), func(_h): return true, func(_h): return 1.0)
	check(path.size() == 5 and path[4] == Vector2i(5, 0), "A* straight path")


func test_map_generation() -> void:
	section("map generation")
	for sd in range(1, 41):
		var m := MapGen.generate(sd * 101, Defs.MAP_W, Defs.MAP_H, 4, 3)
		check(m["tiles"].size() == Defs.MAP_W * Defs.MAP_H, "full grid seed %d" % sd)
		check(m["cities"].size() == 4, "4 cities seed %d" % sd)
		check(m["carriers"].size() >= 2, "carriers placed seed %d" % sd)
		var cap: Vector2i = m["capital"]
		check(not Defs.TERRAIN[m["tiles"][cap]]["water"] and m["tiles"][cap] != "mountain", "capital on buildable land")
		for c in m["cities"]:
			check(not Defs.TERRAIN[m["tiles"][c["pos"]]]["water"], "city on land")
			check(Hex.distance(c["pos"], cap) >= 4, "city spaced from capital")
		for c in m["carriers"]:
			check(m["tiles"][c] == "deep", "carrier in deep water")
	var m1 := MapGen.generate(777, Defs.MAP_W, Defs.MAP_H, 4, 2)
	var m2 := MapGen.generate(777, Defs.MAP_W, Defs.MAP_H, 4, 2)
	check(m1["tiles"] == m2["tiles"] and m1["capital"] == m2["capital"], "map generation deterministic")


func test_construction_and_economy() -> void:
	section("construction & economy")
	var st := GameState.create(42, "veteran")
	check(st.turn == 1 and st.phase == "player", "starts on player turn 1")
	check(st.structures.has(st.capital_id), "capital exists")
	check(st.income() > 0 and st.rp_income() > 0, "positive income")
	var cap: Dictionary = st.capital()
	check(st.build_check("flak", cap["pos"]) == "Hex is occupied", "cannot build on capital")
	check(st.build_check("sam", cap["pos"]).begins_with("Requires"), "SAM locked by tech")
	var water := Hex.INVALID
	var spot := Hex.INVALID
	for h in st.explored:
		if st.is_water(h) and water == Hex.INVALID:
			water = h
		if spot == Hex.INVALID and st.build_check("flak", h) == "":
			spot = h
	check(st.build_check("flak", water) == "Must be built on land", "no building on water")
	check(spot != Hex.INVALID, "found a buildable hex")
	var before := st.supplies
	var s := st.build("flak", spot)
	check(not s.is_empty() and st.supplies == before - 30, "build deducts cost")
	check(st.build("flak", spot).is_empty(), "cannot double-build")
	var refund := st.demolish_refund(s)
	check(st.demolish(s["id"]) and st.supplies == before - 30 + refund, "demolish refunds")
	check(st.demolish_check(st.capital_id) != "", "capital cannot be demolished")
	cap["hp"] -= 40
	var cost := st.repair_cost(cap)
	var sup := st.supplies
	check(st.repair(st.capital_id) and cap["hp"] == cap["max_hp"] and st.supplies == sup - cost, "repair works")
	check(st.repair_check(st.capital_id) != "", "cannot repair twice")
	var mountain := Hex.INVALID
	for h in st.explored:
		if st.terrain(h) == "mountain" and st.structure_at(h).is_empty():
			mountain = h
	if mountain != Hex.INVALID:
		check(st.build_check("flak", mountain) != "", "flak not on mountain")
		check(st.build_check("radar", mountain) == "", "radar allowed on mountain")


func test_units_and_combat() -> void:
	section("units & combat")
	var st := GameState.create(7, "veteran")
	st.supplies = 1000
	var spot := Hex.INVALID
	for h in st.explored:
		if st.build_check("airbase", h) == "":
			spot = h
			break
	var ab := st.build("airbase", spot)
	check(not ab.is_empty(), "airbase built")
	var u := st.produce(ab["id"], "interceptor")
	check(not u.is_empty() and u["pos"] == ab["pos"], "interceptor deployed on airbase")
	check(st.unit_reachable(u).is_empty(), "fresh unit cannot move")
	st.produce(ab["id"], "interceptor")
	check(st.produce_check(ab["id"], "interceptor") != "", "squadron limit enforced")
	st.end_turn()
	if not st.units.has(u["id"]):
		return
	var reach := st.unit_reachable(u)
	check(not reach.is_empty(), "unit can move next turn")
	for h in reach:
		check(Hex.distance(h, u["pos"]) <= st.u_move(u), "reach within move")
		check(Hex.distance(h, ab["pos"]) <= 6, "reach within fuel range")
	# Spawn an enemy bomber next to the interceptor and attack it.
	st.compute_visibility()
	var e := st._add_enemy("bomber", u["pos"] + Vector2i(1, 0), "East")
	st.compute_visibility()
	check(st.unit_targets(u).has(e["id"]), "adjacent bomber is targetable")
	var events := st.unit_attack(u["id"], e["id"])
	check(not events.is_empty(), "attack produced events")
	var has_shot := false
	for ev in events:
		if ev["type"] == "shot":
			has_shot = true
	check(has_shot, "attack produced a shot event")
	check(st.unit_targets(u).is_empty(), "unit cannot attack twice")
	# Stealth detection.
	var far := Hex.INVALID
	for h in st.radar_cov:
		var close := false
		for s in st.structures.values():
			if Hex.distance(s["pos"], h) <= 1:
				close = true
		for uu in st.units.values():
			if Hex.distance(uu["pos"], h) <= 1:
				close = true
		if not close:
			far = h
			break
	if far != Hex.INVALID:
		var sb := st._add_enemy("stealth", far, "East")
		check(not st.enemy_detected(sb), "stealth invisible without phased array")
		st.techs["phased_array"] = true
		check(st.enemy_detected(sb), "phased array reveals stealth in radar coverage")


func test_research() -> void:
	section("research")
	var st := GameState.create(9, "recruit")
	check(st.tech_status("phased_array") == "locked", "tier 2 locked")
	st.rp = 0
	check(st.research_check("improved_radar") == "Not enough research points", "needs RP")
	st.rp = 500
	var cap: Dictionary = st.capital()
	var old_max: int = cap["max_hp"]
	check(st.research("hardened_shelters"), "research hardened shelters")
	check(cap["max_hp"] > old_max, "capital max HP increased")
	check(st.build_locked_reason("bunker") == "", "bunker unlocked")
	check(st.research("improved_radar") and st.tech_status("phased_array") == "available", "prereq unlocks")
	var radar := {}
	for s in st.structures.values():
		if s["kind"] == "radar":
			radar = s
	if not radar.is_empty():
		check(st.s_vision(radar) >= 6, "improved radar extends vision")


func test_save_roundtrip() -> void:
	section("save / load")
	var st := GameState.create(1234, "veteran")
	var bot := TestBot.new(5)
	for i in 7:
		bot.play_turn(st)
		st.end_turn()
		if st.result != "":
			break
	var data := st.to_dict()
	var bytes := var_to_bytes(data)
	var restored := GameState.from_dict(bytes_to_var(bytes))
	check(restored != null, "restored state")
	check(var_to_bytes(restored.to_dict()) == bytes, "save round trip is lossless")
	# Both copies must evolve identically.
	if st.result == "":
		bot = TestBot.new(9)
		var bot2 := TestBot.new(9)
		for i in 4:
			bot.play_turn(st)
			bot2.play_turn(restored)
			st.end_turn()
			restored.end_turn()
		check(var_to_bytes(st.to_dict()) == var_to_bytes(restored.to_dict()), "restored game continues identically")


func test_determinism() -> void:
	section("determinism")
	var a := _run_campaign(555, "veteran", 1.0, 12)
	var b := _run_campaign(555, "veteran", 1.0, 12)
	check(var_to_bytes(a.to_dict()) == var_to_bytes(b.to_dict()), "same seed and actions give same game")


func test_events_wellformed() -> void:
	section("event stream")
	var st := GameState.create(31337, "commander")
	var bot := TestBot.new(3)
	var known_types := ["phase", "beat_start", "beat_end", "move", "spawn", "volley_start", "volley_end", "shot",
		"attack", "damage", "destroyed", "exit", "log", "wave", "wave_cleared", "turn", "game_over", "strike", "recon", "intercept",
		"salvo", "ballistic", "salvo_warning", "sam_dry", "objective"]
	var depth_ok := true
	var types_ok := true
	for i in 30:
		bot.play_turn(st)
		var events := st.end_turn()
		var depth := 0
		for ev in events:
			if not known_types.has(ev["type"]):
				types_ok = false
				print("    unknown event type ", ev["type"])
			if ev["type"] == "volley_start" or ev["type"] == "beat_start":
				depth += 1
			elif ev["type"] == "volley_end" or ev["type"] == "beat_end":
				depth -= 1
			if depth < 0 or depth > 1:
				depth_ok = false
		if depth != 0:
			depth_ok = false
		if st.result != "":
			break
	check(types_ok, "all event types known")
	check(depth_ok, "volley/beat markers balanced and not nested")


func _build_known(st: GameState, kind: String, n: int) -> void:
	var placed := 0
	var cap: Dictionary = st.capital()
	for h in Hex.in_range(cap["pos"], 6):
		if placed >= n:
			break
		if st.build_check(kind, h) == "":
			var s := st.build(kind, h)
			st.ai.reveal(s["id"])
			placed += 1


func _avg_mix(st: GameState, samples: int) -> Dictionary:
	var mix := {}
	var total := 0
	for i in samples:
		var plan := st.ai.plan_wave(st, 4 + i % 8, true)
		for k in plan["units"]:
			mix[k] = mix.get(k, 0) + 1
			total += 1
	for k in mix:
		mix[k] = float(mix[k]) / total
	return mix


func test_adaptive_ai() -> void:
	section("adaptive enemy AI")
	var sam_heavy := GameState.create(808, "veteran")
	sam_heavy.supplies = 5000
	sam_heavy.techs["guided_missiles"] = true
	_build_known(sam_heavy, "sam", 5)
	var flak_heavy := GameState.create(808, "veteran")
	flak_heavy.supplies = 5000
	_build_known(flak_heavy, "flak", 6)
	sam_heavy.story.escalation = 2
	flak_heavy.story.escalation = 2
	var m_sam := _avg_mix(sam_heavy, 30)
	var m_flak := _avg_mix(flak_heavy, 30)
	var drain_sam: float = m_sam.get("decoy", 0.0) + m_sam.get("kitefang", 0.0) + m_sam.get("missile", 0.0)
	var drain_flak: float = m_flak.get("decoy", 0.0) + m_flak.get("kitefang", 0.0) + m_flak.get("missile", 0.0)
	check(drain_sam > drain_flak, "SAM-heavy defenses draw more decoys, anti-radiation drones and missiles (%.2f vs %.2f)" % [drain_sam, drain_flak])
	check(m_flak.get("bomber", 0.0) > m_sam.get("bomber", 0.0), "flak-heavy defenses draw more high bombers (%.2f vs %.2f)" % [m_flak.get("bomber", 0.0), m_sam.get("bomber", 0.0)])
	var real_plan: Dictionary = sam_heavy.ai.plan_wave(sam_heavy, 6)
	check(String(real_plan["doctrine"]).contains("decoys") and sam_heavy.ai.doctrine == real_plan["doctrine"], "doctrine explains the shift: " + String(real_plan["doctrine"]))
	var preview: Dictionary = flak_heavy.ai.plan_wave(flak_heavy, 7, true)
	var again: Dictionary = flak_heavy.ai.plan_wave(flak_heavy, 7, true)
	check(preview["units"] == again["units"] and flak_heavy.ai.last_sector == "", "wave previews are repeatable and leave the AI's memory untouched")

	# Forest camouflage: unseen from 2 hexes, spotted from 1.
	var st := GameState.create(4242, "veteran")
	st.supplies = 5000
	var forest := Hex.INVALID
	for h in st.explored:
		if st.terrain(h) == "forest" and st.build_check("lab", h) == "":
			forest = h
			break
	if forest != Hex.INVALID:
		var lab := st.build("lab", forest)
		var drone := st._add_enemy("drone", forest + Hex.DIRS[0] * 2, "East")
		st.ai.update_known(st)
		check(not st.ai.known.has(lab["id"]), "forest hides a lab from a drone 2 hexes away")
		drone["pos"] = forest + Hex.DIRS[0]
		st.ai.update_known(st)
		check(st.ai.known.has(lab["id"]), "drone spots the forest lab from an adjacent hex")

	# Decoys attract bombers like a real lab would; firing reveals a defense.
	var st2 := GameState.create(99, "veteran")
	st2.supplies = 5000
	st2.techs["deception"] = true
	var cap: Dictionary = st2.capital()
	var decoy := {}
	for h in Hex.in_range(cap["pos"], 4):
		if Hex.distance(h, cap["pos"]) >= 3 and st2.build_check("decoy", h) == "":
			decoy = st2.build("decoy", h)
			break
	if not decoy.is_empty():
		st2.ai.reveal(decoy["id"])
		var hits := 0
		for i in 20:
			var b := st2._add_enemy("bomber", decoy["pos"] + Hex.DIRS[1] * 3, "North")
			var t := st2.ai._pick_value_target(st2, b, {st2.capital_id: 2}, 1.0)
			if t.get("id", -1) == decoy["id"]:
				hits += 1
			st2.enemies.erase(b["id"])
		check(hits >= 5, "with the Capital already targeted, bombers divert to the decoy (%d/20)" % hits)


func test_lore_integrity() -> void:
	section("lore integrity")
	var valid_effects := ["ally", "resolve", "supplies", "rp", "budget", "leak_known", "reveal_next", "glass",
		"foundry_mult", "accuracy", "strike_lock", "no_new_types", "convoy", "convoy_set", "free_tech", "flags", "gamble"]
	for id in Lore.DIRECTIVE_ORDER:
		check(Lore.DIRECTIVES.has(id), "directive %s defined" % id)
		var d: Dictionary = Lore.DIRECTIVES[id]
		check(Lore.PEOPLE.has(d["speaker"]), "directive %s speaker exists" % id)
		var opts: Array = d["options"]
		check(opts.size() >= 2, "directive %s offers a choice" % id)
		var free_option := false
		for i in opts.size():
			var e: Dictionary = opts[i]["effects"]
			var all_e: Array = [e]
			if e.has("gamble"):
				all_e.append(e["gamble"]["success"])
				all_e.append(e["gamble"]["fail"])
			for ee in all_e:
				for k in ee:
					check(valid_effects.has(k), "directive %s option %d effect key %s is valid" % [id, i, k])
			if e.get("supplies", 0) >= 0 and e.get("rp", 0) >= 0:
				free_option = true
			check(Lore.DECISION_NEWS.has("%s:%d" % [id, i]), "news reaction for %s:%d" % [id, i])
		check(free_option, "directive %s always has an affordable option" % id)
	for a in Lore.ACTS:
		check(Lore.PEOPLE.has(a["speaker"]), "act speaker exists")
	for b in Lore.BEATS.values():
		check(Lore.PEOPLE.has(b["speaker"]), "beat speaker exists")
	for outlet in Lore.NEWS:
		check(Lore.NEWS[outlet].has("quiet") and Lore.NEWS[outlet].has("tag"), "outlet %s has a quiet pool" % outlet)
	var ids := {}
	for entry in Lore.CODEX:
		check(not ids.has(entry["id"]), "codex id %s unique" % entry["id"])
		ids[entry["id"]] = true
		var tag: String = entry["unlock"]
		var ok: bool = tag in ["start", "act0", "act1", "act2", "act3", "carrier_seen", "city_lost", "esc0", "esc1", "esc2", "esc3", "esc4"] or tag.begins_with("flag:") or tag.begins_with("kill:") or tag.begins_with("tech:")
		check(ok, "codex %s unlock tag %s is valid" % [entry["id"], tag])
	for key in Lore.ENDINGS:
		check(Lore.OUTLET_ENDINGS.has(key) and Lore.OUTLET_ENDINGS[key].size() == 3, "ending %s has three outlet takes" % key)
		for who in Lore.CODAS:
			check(Lore.CODAS[who].has(key), "coda %s for ending %s" % [who, key])


func test_campaign_story() -> void:
	section("campaign & story")
	for diff in Defs.DIFFICULTY_ORDER:
		var st0 := GameState.create(321, diff)
		var sched: Array = st0.story.schedule
		check(sched.size() == Lore.DIRECTIVE_ORDER.size(), "%s: every directive is scheduled" % diff)
		var prev := 0
		var ok := true
		for s in sched:
			if int(s[1]) < prev or int(s[1]) < 1 or int(s[1]) > st0.waves_total - 1:
				ok = false
			prev = int(s[1])
		check(ok, "%s: directive triggers are ordered and before the final wave" % diff)
	var st := GameState.create(321, "veteran")
	var f: Dictionary = st.structures.get(st.story.foundry_id, {})
	check(not f.is_empty() and f.get("foundry", false) and f["name"] == Lore.FOUNDRY_CITY, "Silica Point is the Foundry city")
	check(st.capital()["name"] == "Lumen", "the Capital is Lumen")
	check(st.story.act == 0 and not st.story.beats.is_empty(), "Act I opens with a briefing")
	check(st.story.news.size() >= 4, "opening broadcasts generated")
	check(st.story.codex.size() >= 8, "starting intel files unlocked")
	var base_income := st.income()
	st.story.resolve = 90
	check(st.income() > base_income, "high Resolve raises income")
	st.story.resolve = 10
	check(st.income() < base_income, "collapsing Resolve cuts income")
	st.story.resolve = 60
	# Glass Shield: the Foundry is spared until it cracks.
	var b := st._add_enemy("bomber", f["pos"] + Hex.DIRS[0] * 2, "East")
	var picks_intact := 0
	var crowd := {st.capital_id: 3}
	for i in 20:
		if st.ai._pick_value_target(st, b, crowd, 1.0).get("id", -1) == f["id"]:
			picks_intact += 1
	st.story.pending = "glass_shield"
	var sup := st.supplies
	check(st.choose_directive(0), "choosing a directive option succeeds")
	check(st.story.glass == "cracked" and st.has_tech("guided_missiles") and st.supplies == sup + 80, "Line 7 deal cracks the shield, grants SAMs and supplies")
	check(st.story.pending == "" and st.story.choices["glass_shield"] == 0, "directive recorded")
	var picks_cracked := 0
	for i in 20:
		if st.ai._pick_value_target(st, b, crowd, 1.0).get("id", -1) == f["id"]:
			picks_cracked += 1
	check(picks_intact == 0 and picks_cracked > 10, "bombers spare Silica Point until the shield cracks (%d -> %d of 20)" % [picks_intact, picks_cracked])
	st.enemies.erase(b["id"])
	# Budget modifiers and truces.
	st.story.pending = "palisade"
	st.choose_directive(0)
	check(absf(st.story.budget_mult() - 1.15) < 0.001, "show of force strengthens the next waves")
	st.story.pending = "back_channel"
	st.choose_directive(0)
	var ab := {}
	for h in st.explored:
		if st.build_check("airbase", h) == "":
			ab = st.build("airbase", h)
			break
	if not ab.is_empty():
		check(st.strike_check(ab["id"]).begins_with("Back-channel truce"), "back-channel truce blocks carrier strikes")
	check(not st.story.allow_new_types(), "back-channel deal pauses Needles and Inkwash")
	# Cyber operations.
	st.rp = 200
	for s in st.structures.values():
		st.ai.reveal(s["id"])
	var known_before: int = st.ai.known.size()
	check(st.run_op("null_pointer") and st.ai.known.size() < known_before, "Null Pointer makes the enemy forget sites")
	check(not st.run_op("null_pointer"), "operations have cooldowns")
	var nwt: int = st.next_wave_turn
	st.story.act = 1
	check(st.run_op("rollback") and st.next_wave_turn == nwt + 1, "Rollback delays the next wave")
	check(st.run_op("merge_conflict") and st.story.reveal_next > 0, "Merge Conflict reveals the next wave")
	check(st.run_op("rubber_duck"), "Rubber Duck runs")
	# Play on to see waves, intercepts and broadcasts flow, then check every ending renders.
	var bot := TestBot.new(11)
	var intercepts := 0
	var decided := 0
	while st.result == "" and st.turn < 60:
		var had := st.story.pending != ""
		bot.play_turn(st)
		if had and st.story.pending == "":
			decided += 1
		for ev in st.end_turn():
			if ev["type"] == "intercept":
				intercepts += 1
	check(intercepts > 5, "enemy chatter is intercepted during the campaign (%d)" % intercepts)
	check(decided >= 4, "the campaign presents directives (%d answered)" % decided)
	check(st.story.act >= 2, "the story reaches Act III (act %d)" % st.story.act)
	var end := st.story.ending(st)
	check(end["title"] != "" and end["outlets"].size() == 3 and end["codas"].size() == 3, "epilogue renders (%s)" % end["title"])
	for key in Lore.ENDINGS:
		var st2 := GameState.create(5, "recruit")
		match key:
			"defeat":
				st2.result = "defeat"
			"fleet":
				st2.result = "victory"
				st2.stats["carriers_sunk"] = st2.carriers.size()
				st2.carriers.clear()
			"talks":
				st2.result = "victory"
				st2.story.flags["posture_talks"] = true
			"independence":
				st2.result = "victory"
				st2.story.flags["posture_independence"] = true
			_:
				st2.result = "victory"
		check(st2.story.ending(st2)["key"] == key, "ending %s reachable" % key)


# --------------------------------------------------------------------------------------------

func _first_land(st: GameState, kind: String, near: Vector2i, max_r: int = 6) -> Vector2i:
	for r in range(1, max_r + 1):
		for h in Hex.ring(near, r):
			if st.tiles.has(h) and st.build_check(kind, h) == "" and st.unit_at(h).is_empty():
				return h
	return Hex.INVALID


func _first_water_next_to(st: GameState, h: Vector2i) -> Vector2i:
	for nb in Hex.neighbors(h):
		if st.tiles.has(nb) and st.is_water(nb) and st.unit_at(nb).is_empty():
			return nb
	return Hex.INVALID


func test_tension_systems() -> void:
	section("escalation, sustainment & tension")
	var c0 := checks
	# ---- Escalation ladder with hysteresis.
	var st := GameState.create(777, "regular")
	check(st.escalation() == 1 and st.story.pressure == 30, "campaign starts at Quarantine with pressure 30")
	st.story.add_pressure(st, 12)
	check(st.escalation() == 2, "pressure 42 reaches Blockade")
	st.story.add_pressure(st, -3)
	check(st.escalation() == 2, "hysteresis: pressure 39 stays at Blockade")
	st.story.add_pressure(st, -6)
	check(st.escalation() == 1, "pressure 33 steps back down to Quarantine")
	check(st.story.codex.has("quarantine"), "the starting rung's briefing is in the Intel Archive")

	# ---- Energy: drain rules, refills, blackouts, rebuilding.
	st = GameState.create(778, "regular")
	st.energy = 6
	check(st.energy_drain() == -1, "below Blockade the LNG reserve refills")
	st.story.add_pressure(st, 40)
	check(st.escalation() == 3, "pressure 70 reaches Strikes")
	st.turn = 4
	var even := st.energy_drain()
	st.turn = 5
	var odd := st.energy_drain()
	check(even == 1 and odd == 0, "under Blockade/Strikes the reserve loses a day every other turn (%d, %d)" % [even, odd])
	st.story.add_pressure(st, 20)
	check(st.escalation() == 4 and st.energy_drain() == 1, "at Assault the reserve drains every turn")
	check(not st.brownout(), "no blackouts while the grid and the reserve hold")
	var inc_ok := st.income()
	st.energy = 0
	check(st.brownout(), "an empty LNG reserve under blockade means rolling blackouts")
	check(st.income() < inc_ok, "blackouts cut income")
	st.energy = 8
	var ps := st.structure_of_kind("power")
	check(not ps.is_empty() and st.infra_names.get("power", "") == ps["name"], "a named power station exists")
	ps["hp"] = int(ps["max_hp"] / 2) - 1
	check(st.brownout(), "a power station below half strength browns out the grid")
	var ppos: Vector2i = ps["pos"]
	st._destroy_structure(ps, [])
	check(st.brownout_turns == 3 and st.brownout(), "losing the power station means three turns of blackouts")
	check(st.energy_drain() == 2, "without the station the reserve drains a day faster")
	st.supplies = 100
	check(st.rebuild_check(ppos) == "", "the power station can be rebuilt from its ruins")
	var rebuilt := st.rebuild(ppos)
	check(not rebuilt.is_empty() and rebuilt["hp"] * 2 <= rebuilt["max_hp"] and rebuilt["name"] == st.infra_names["power"], "rebuilt at half strength under its old name")
	check(st.supplies == 100 - int(Defs.REBUILD["power"]), "rebuilding costs %d supplies" % Defs.REBUILD["power"])
	check(st.rebuild_check(ppos) != "", "only one power station")
	var cs := st.structure_of_kind("cable")
	check(not cs.is_empty() and not st.comms_degraded(), "the cable landing keeps communications up")
	var conf_ok := st.intel_confidence()
	cs["hp"] = 1
	check(st.comms_degraded() and st.intel_confidence() <= conf_ok, "a broken cable landing degrades comms and intelligence")

	# ---- Interceptor stockpile and procurement.
	st = GameState.create(779, "regular")
	check(st.interceptors == int(Defs.DIFFICULTY["regular"]["interceptors"]), "starting stockpile from the difficulty table")
	st.supplies = 100
	var stock0 := st.interceptors
	check(st.procure_check() == "" and st.procure(), "an emergency interceptor order can be placed")
	check(st.interceptors == stock0 + Defs.PROCURE_AMOUNT and st.supplies == 100 - Defs.PROCURE_COST, "the order adds interceptors and costs supplies")
	check(st.procure_check() != "" and not st.procure(), "one emergency order per turn")
	st.interceptors = Defs.INTERCEPTOR_CAP
	st.procured_turn = -1
	check(st.procure_check() == "Stockpile full", "the stockpile has a cap")
	st.interceptors = 5
	var t0 := st.turn
	st.end_turn()
	if st.result == "" and st.turn == t0 + 1:
		check(st.interceptors >= 5 + st.interceptor_regen() - 4, "the Halberd line delivers interceptors every turn")
	# SAM shots spend interceptors, and dry SAMs fall silent.
	st = GameState.create(780, "regular")
	st.techs["guided_missiles"] = true
	st.supplies = 500
	var sam_pos := _first_land(st, "sam", st.capital()["pos"])
	var sam := st.build("sam", sam_pos)
	check(not sam.is_empty(), "built a SAM site for the stockpile test")
	if not sam.is_empty():
		var b := st._add_enemy("bomber", sam_pos + Hex.DIRS[0], "East")
		st.compute_visibility()
		var before := st.interceptors
		sam["shots_left"] = st.s_shots(sam)
		var ev: Array = []
		st._reaction_fire(ev)
		var sam_shots := ev.filter(func(x): return x["type"] == "shot" and x.get("src_id", -1) == sam["id"]).size()
		check(sam_shots >= 1 and st.interceptors == before - sam_shots, "each Longbow shot spends one interceptor")
		st.interceptors = 0
		sam["shots_left"] = st.s_shots(sam)
		if not st.enemies.has(b["id"]):
			st._add_enemy("bomber", sam_pos + Hex.DIRS[0], "East")
		var ev2: Array = []
		st._reaction_fire(ev2)
		check(ev2.filter(func(x): return x["type"] == "shot" and x.get("src_id", -1) == sam["id"]).is_empty(), "with no interceptors left the Longbows cannot fire")

	# ---- Shoot and scoot.
	st = GameState.create(781, "regular")
	st.techs["guided_missiles"] = true
	st.supplies = 500
	sam_pos = _first_land(st, "sam", st.capital()["pos"])
	sam = st.build("sam", sam_pos)
	if not sam.is_empty():
		st.ai.reveal(sam["id"])
		var sites := st.relocate_sites(sam["id"])
		check(not sites.is_empty() and st.relocate_check(sam["id"]) == "", "a SAM site has places to relocate to")
		var sup := st.supplies
		var dest: Vector2i = sites[0]
		check(st.relocate(sam["id"], dest), "relocation succeeds")
		check(sam["pos"] == dest and Hex.distance(dest, sam_pos) <= Defs.RELOCATE_RANGE, "the site moved within range")
		check(not st.ai.known.has(sam["id"]), "enemy planners lose track of a relocated site")
		check(sam["redeploying"] and sam["acted"] and st.supplies == sup - Defs.RELOCATE_COST, "relocation costs supplies and the site must set up again")
		check(st.relocate_check(sam["id"]) != "", "one move per turn")
		var quiet := st.enemies.is_empty()
		st.end_turn()
		if st.result == "" and quiet:
			check(sam.get("redeploying", false), "after a quiet night the site is still setting up for the next raid")
			var far: Vector2i = st.ai.sector_hexes(st, st.main_sector())[0]
			st._add_enemy("drone", far, st.main_sector())
			st.end_turn()
		if st.result == "":
			check(not sam.get("redeploying", true), "the site is ready again once a raid has passed")
	check(Defs.MOBILE.has("missile") and Defs.MOBILE.has("ewar") and not Defs.MOBILE.has("radar"), "only launchers and jammers are mobile")

	# ---- Ballistic salvos at the Strikes rung.
	st = GameState.create(782, "veteran")
	st.techs["guided_missiles"] = true
	st.supplies = 800
	var cap: Dictionary = st.capital()
	var ab_pos := _first_land(st, "airbase", cap["pos"])
	var ab := st.build("airbase", ab_pos)
	st.story.add_pressure(st, 45)
	check(st.escalation() == 3, "pressure 75 reaches Strikes")
	if not ab.is_empty():
		st.ai.known.clear()
		var ev3: Array = []
		st._ballistic_salvo(ev3)
		check(ev3.is_empty(), "salvos only go for sites the enemy knows about")
		st.ai.reveal(ab["id"])
		var hp0: int = ab["hp"]
		var stock := st.interceptors
		var ev4: Array = []
		st._ballistic_salvo(ev4)
		var balls := ev4.filter(func(x): return x["type"] == "ballistic")
		check(ev4.size() > 0 and ev4[0]["type"] == "salvo_warning" and balls.size() >= 1, "a salvo warns, then the missiles arrive")
		check(st.interceptors == stock and balls.all(func(x): return not x["intercepted"]), "without Hit-to-Kill nothing can stop them")
		check(not st.structures.has(ab["id"]) or ab["hp"] < hp0, "the runway takes the hit")
		# With Hit-to-Kill a nearby Longbow tries, at two interceptors a shot.
		var st2 := GameState.create(783, "veteran")
		st2.techs["guided_missiles"] = true
		st2.techs["hit_to_kill"] = true
		st2.supplies = 800
		var ab2 := st2.build("airbase", _first_land(st2, "airbase", st2.capital()["pos"]))
		var sam2 := st2.build("sam", _first_land(st2, "sam", ab2["pos"] if not ab2.is_empty() else st2.capital()["pos"], 2))
		if not ab2.is_empty() and not sam2.is_empty():
			st2.ai.known.clear()
			st2.ai.reveal(ab2["id"])
			st2.interceptors = 20
			var ev5: Array = []
			st2._ballistic_salvo(ev5)
			var tries := ev5.filter(func(x): return x["type"] == "ballistic" and x["by"] != Hex.INVALID).size()
			check(tries >= 1 and st2.interceptors == 20 - tries * Defs.BMD_COST, "Hit-to-Kill Longbows engage salvos at %d interceptors per try" % Defs.BMD_COST)

	# ---- A relocated site leaves its old coordinates on the enemy's list; decoys draw missiles.
	var st3 := GameState.create(785, "veteran")
	st3.techs["guided_missiles"] = true
	st3.techs["deception"] = true
	st3.techs["hardened_shelters"] = true
	st3.supplies = 900
	st3.story.add_pressure(st3, 45)
	var sam3 := st3.build("sam", _first_land(st3, "sam", st3.capital()["pos"]))
	if not sam3.is_empty():
		st3.ai.known.clear()
		st3.ai.reveal(sam3["id"])
		var old_pos: Vector2i = sam3["pos"]
		var spots := st3.relocate_sites(sam3["id"])
		if not spots.is_empty() and st3.relocate(sam3["id"], spots[0]):
			check(sam3.get("ghost_pos", Hex.INVALID) == old_pos, "a relocated site leaves its old coordinates on the enemy's list")
			var hp3: int = sam3["hp"]
			var ev6: Array = []
			st3._ballistic_salvo(ev6)
			var ghosts := ev6.filter(func(x): return x["type"] == "ballistic" and x.get("ghost", false))
			check(ghosts.size() == 1 and ghosts[0]["to"] == old_pos and not ghosts[0]["intercepted"], "the missile meant for it lands on the empty site")
			check(sam3["hp"] == hp3 and not sam3.has("ghost_pos"), "the moved site is untouched, and its old site draws only one missile")
			# Build on the old site after moving away, and the missile meant for the empty site finds it.
			var spots2 := st3.relocate_sites(sam3["id"])
			var back_pos: Vector2i = sam3["pos"]
			sam3["acted"] = false
			st3.ai.reveal(sam3["id"])
			if not spots2.is_empty() and st3.relocate(sam3["id"], spots2[0]):
				var filler: Dictionary = st3.build("flak", back_pos) if st3.build_check("flak", back_pos) == "" else {}
				if not filler.is_empty():
					var ev8: Array = []
					st3.ai.known.clear()
					st3._ballistic_salvo(ev8)
					var hits8 := ev8.filter(func(x): return x["type"] == "ballistic")
					check(hits8.size() == 1 and hits8[0]["tid"] == filler["id"] and not hits8[0].get("ghost", false), "a site built where a moved one stood takes the missile meant for the old coordinates")
	var lab3 := st3.build("bunker", _first_land(st3, "bunker", st3.capital()["pos"], 4))
	var dec3 := st3.build("decoy", _first_land(st3, "decoy", st3.capital()["pos"], 4))
	if not dec3.is_empty() and not lab3.is_empty():
		check(st3.ai.known.has(dec3["id"]), "enemy surveillance picks up a new decoy site")
		st3.ai.known.clear()
		st3.ai.reveal(dec3["id"])
		st3.ai.reveal(lab3["id"])
		var ev7: Array = []
		st3._ballistic_salvo(ev7)
		var hits7 := ev7.filter(func(x): return x["type"] == "ballistic")
		check(not hits7.is_empty() and hits7[0]["tid"] == dec3["id"], "a decoy draws the first missile of a salvo")
	# Lasers: full damage on drones, decoys and missiles at any height, weaker on big aircraft.
	var las: Dictionary = Defs.STRUCTURES["laser"]
	check(st3.weapon_damage(las, "high", "decoy") == int(las["dmg_low"]) and st3.weapon_damage(las, "high", "scout") == int(las["dmg_low"]), "lasers burn decoys and drones wherever they fly")
	check(st3.weapon_damage(las, "high", "strike") == int(las["dmg_high"]) and int(las["dmg_high"]) < int(las["dmg_low"]), "lasers are weaker against big aircraft")
	# Repelled or withdrawn: half the raid shot down and no city lost.
	st3.stats["wave_spawned"] = {7: 10}
	st3.stats["wave_kills"] = {7: 5}
	check(st3.wave_repelled(7), "a raid that loses half its aircraft is repelled")
	st3.stats["wave_kills"] = {7: 4}
	check(not st3.wave_repelled(7), "a raid that mostly survives withdraws")
	st3.stats["wave_kills"] = {7: 10}
	st3.stats["wave_cities"] = {7: 1}
	check(not st3.wave_repelled(7), "a raid that took a city was not repelled")

	# ---- Landing groups at Assault.
	st = GameState.create(784, "regular")
	st.story.add_pressure(st, 60)
	check(st.escalation() == 4, "pressure 90 reaches Assault")
	check(st.landings.size() == int(Defs.DIFFICULTY["regular"]["landings"]), "landing groups sail at Assault")
	var objs := st.story.active_objectives(st).filter(func(o): return o["kind"] == "stop_landing")
	check(objs.size() == st.landings.size(), "each landing group comes with an objective")
	if not st.landings.is_empty():
		var lg: Dictionary = st.landings.values()[0]
		check(st.structures.has(lg["target"]) and not lg["path"].is_empty(), "the landing group has a target city and a route")
		check(lg["path"].size() >= 8 and lg["path"].size() <= 30, "it starts a sensible distance out (%d hexes)" % lg["path"].size())
		var p0: int = lg["path"].size()
		var evm: Array = []
		st._move_landings(evm)
		check(lg["path"].size() == p0 - Defs.LANDING_SPEED, "landing groups sail %d hexes a turn" % Defs.LANDING_SPEED)
		check(st.landing_eta(lg) == int(ceil(float(lg["path"].size()) / Defs.LANDING_SPEED)), "ETA follows the route")
		var near := false
		for s in st.structures.values():
			if Hex.distance(s["pos"], lg["pos"]) <= Defs.LANDING_TRACK:
				near = true
		check(st.naval_visible(lg) == (near or st.visible_hexes.has(lg["pos"])), "coastal radars track landing groups near your sites")
		# A strike from an airbase that can see it.
		st.supplies = 500
		st.weather = "clear"
		var ab3_pos := _first_land(st, "airbase", st.structures[lg["target"]]["pos"])
		var ab3 := st._add_structure("airbase", ab3_pos) if ab3_pos != Hex.INVALID else {}
		lg["pos"] = lg["path"][maxi(0, lg["path"].size() - 3)]
		st.compute_visibility()
		if not ab3.is_empty() and st.strike_targets(ab3["id"]).has(lg["id"]):
			var lhp: int = lg["hp"]
			st.strike(ab3["id"], lg["id"])
			check(not st.landings.has(lg["id"]) or lg["hp"] < lhp, "air strikes hit landing groups")
		# Drone boats.
		st.techs["naval_aa"] = true
		st.techs["uncrewed_systems"] = true
		var hb_pos := Hex.INVALID
		for s in st.structures.values():
			if s["kind"] == "harbor":
				hb_pos = s["pos"]
		if hb_pos == Hex.INVALID:
			for h in st.explored:
				if st.build_check("harbor", h) == "":
					hb_pos = h
					break
			if hb_pos != Hex.INVALID:
				st.build("harbor", hb_pos)
		var hb := st.structure_at(hb_pos)
		if not hb.is_empty() and st.landings.has(lg["id"]):
			var boat := st.produce(hb["id"], "droneboat")
			check(not boat.is_empty(), "a harbor launches drone boats once Uncrewed Systems is researched")
			if not boat.is_empty():
				lg["pos"] = _first_water_next_to(st, boat["pos"])
				boat["moved"] = false
				boat["attacked"] = false
				st.compute_visibility()
				if lg["pos"] != Hex.INVALID and st.boat_targets(boat).has(lg["id"]):
					var lhp2: int = lg["hp"]
					st.boat_attack(boat["id"], lg["id"])
					check(not st.units.has(boat["id"]), "the drone boats are spent in the attack")
					check(not st.landings.has(lg["id"]) or lg["hp"] <= lhp2, "the attack can only hurt the landing group")
		# Victory waits for the invasion to be resolved.
		st.wave = st.waves_total
		st.enemies.clear()
		var evv: Array = []
		st._check_end(evv)
		check(st.result == "" or st.landings.is_empty(), "no victory while a landing group is at sea")
	# Arrival takes the town.
	st = GameState.create(785, "regular")
	st.story.add_pressure(st, 60)
	if not st.landings.is_empty():
		var lg2: Dictionary = st.landings.values()[0]
		var city_id: int = lg2["target"]
		lg2["path"] = []
		var eva: Array = []
		st._move_landings(eva)
		check(not st.landings.has(lg2["id"]) and not st.structures.has(city_id), "a landing group that reaches the beach takes the town")
		check(st.story.flags.has("beachhead"), "the beachhead is remembered")
		st.story.update_objectives(st)
		check(st.objectives.any(func(o): return o["kind"] == "stop_landing" and o["status"] == "failed"), "the stop-the-landing objective fails")
	# Stepping back down the ladder turns the fleets around.
	st = GameState.create(786, "regular")
	st.story.add_pressure(st, 60)
	var ids: Array = st.landings.keys()
	st.story.add_pressure(st, -20)
	check(st.escalation() == 3 and st.landings.is_empty(), "de-escalating below Assault turns the landing groups back")
	st.story.update_objectives(st)
	check(not ids.is_empty() and st.objectives.filter(func(o): return o["kind"] == "stop_landing").all(func(o): return o["status"] == "done"), "a turned-back landing counts as stopped")

	# ---- Weather.
	st = GameState.create(787, "regular")
	st.weather = "storm"
	var fake := {"kind": "interceptor", "home": -1}
	check(st.unit_grounded(fake) != "", "storms ground interceptors")
	st.next_wave_turn = st.turn
	var w0 := st.wave
	var nwt := st.next_wave_turn
	st.end_turn()
	check(st.wave == w0 and st.next_wave_turn == nwt + 1, "storms delay the raid by a turn")
	check(st.weather_laser_penalty() >= 0.0 and EnvGen.weather_fx("fog") != "", "weather effects are described")

	# ---- Forecasts and intelligence confidence.
	st = GameState.create(788, "regular")
	st.next_wave_turn = st.turn + 1
	var rs := st.rng.state
	st._update_forecast()
	check(st.rng.state == rs, "forecasting never touches the combat RNG")
	check(not st.forecast.is_empty() and st.forecast["eta"][0] <= st.forecast["eta"][1], "a forecast gives a window of turns")
	check(st.forecast["size"][0] <= st.forecast["size"][1] and Defs.SECTORS.has(st.forecast["sector"]), "and a size range and a sector")
	check(int(st.forecast["confidence"]) == st.intel_confidence(), "the forecast carries the current confidence")
	# A recon flight that raises confidence re-runs the forecast.
	var conf_before: int = st.forecast["confidence"]
	st.supplies = 100
	var rh := Hex.INVALID
	for h in Hex.in_range(st.capital()["pos"], 6):
		if st.recon_check(h) == "":
			rh = h
			break
	if rh != Hex.INVALID and conf_before < 2:
		st.recon_flight(rh)
		check(int(st.forecast["confidence"]) == st.intel_confidence() and st.intel_confidence() > conf_before, "recon flights sharpen the forecast")
	st.confidence_turns = 3
	st.techs["satellite_uplink"] = true
	st._update_forecast()
	check(st.intel_confidence() == 2 and st.forecast["eta"][0] == st.forecast["eta"][1], "high confidence pins down the timing")

	# ---- Situations: every option of every situation applies cleanly.
	var bad_text := 0
	var applied := 0
	for sid in Situations.SITUATIONS:
		var d: Dictionary = Situations.SITUATIONS[sid]
		check(Lore.PEOPLE.has(d["speaker"]), "situation %s has a known speaker" % sid)
		for i in d["options"].size():
			var s3 := GameState.create(790 + i, "regular")
			s3.supplies = 500
			s3.rp = 200
			var esc_lo: int = d.get("esc", [0, 4])[0]
			s3.story.add_pressure(s3, int(Defs.ESCALATION_THRESHOLDS[esc_lo - 1]) - s3.story.pressure if esc_lo > 0 else 0)
			s3.story._start_situation(s3, sid)
			if s3.story.fill_text(d["text"]).contains("{"):
				bad_text += 1
			var opt: Dictionary = d["options"][i]
			if s3.story.option_check(s3, opt["effects"], opt) != "":
				continue
			if s3.choose_directive(i):
				applied += 1
				check(s3.story.pending == "", "%s option %d resolves the situation" % [sid, i])
	check(bad_text == 0, "situation texts have no unfilled placeholders")
	check(applied >= 25, "situation options apply (%d)" % applied)

	# ---- Save and load keep the whole tension state.
	st = GameState.create(799, "veteran")
	st.techs["guided_missiles"] = true
	st.story.add_pressure(st, 60)
	st.interceptors = 13
	st.energy = 4
	st.brownout_turns = 2
	st._update_forecast()
	var data := st.to_dict()
	var bytes := var_to_bytes(data)
	var back := GameState.from_dict(bytes_to_var(bytes))
	check(back != null and var_to_bytes(back.to_dict()) == bytes, "tension state survives a save round trip")
	if back != null:
		check(back.landings.size() == st.landings.size() and back.interceptors == 13 and back.energy == 4 and back.escalation() == 4, "landings, stocks, gas and escalation restored")
		var b1 := TestBot.new(3)
		var b2 := TestBot.new(3)
		for i in 3:
			if st.result != "":
				break
			b1.play_turn(st)
			b2.play_turn(back)
			st.end_turn()
			back.end_turn()
		check(var_to_bytes(st.to_dict()) == var_to_bytes(back.to_dict()), "a restored late-war game continues identically")
	print("    %d checks" % (checks - c0))


func test_canvas_batcher() -> void:
	section("batched static drawing")
	var b := CanvasBatcher.new()
	b.draw_colored_polygon(Hex.corners(Vector2.ZERO, 10.0), Color.RED)
	check(b.vertex_count() == 12, "a hexagon becomes four triangles (%d vertices)" % b.vertex_count())
	b.draw_line(Vector2.ZERO, Vector2(10, 0), Color.WHITE, 2.0)
	check(b.vertex_count() == 18, "a thick line is one quad")
	b.draw_line(Vector2.ZERO, Vector2(10, 0), Color.WHITE, 2.0, true)
	check(b.vertex_count() == 36, "an antialiased line adds a feather on each side")
	# An antialiased line keeps the ink of its width, as Godot's own lines do: drawn wider (a one-unit
	# floor and a full feather outside it), the thin frames and glyph outlines of the small tokens
	# turned them white.
	for w in [0.8, 3.0]:
		var lb := CanvasBatcher.new()
		lb.draw_line(Vector2.ZERO, Vector2(40, 0), Color.WHITE, w, true)
		var ink := _ink(lb)
		check(absf(ink - 40.0 * w) <= 40.0 * w * 0.1, "an antialiased %.1f-unit line prints %.1f units² of ink (its width: %.0f)" % [w, ink, 40.0 * w])
	var zb := CanvasBatcher.new()
	zb.draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	zb.draw_line(Vector2.ZERO, Vector2(20, 0), Color.WHITE, 0.4, true)
	check(absf(_ink(zb) - 40.0 * 0.8) <= 3.2, "and keeps it when drawn scaled (%.1f units², want 32)" % _ink(zb))
	var before := b.vertex_count()
	b.draw_circle(Vector2(5, 5), 4.0, Color.BLUE)
	check(b.vertex_count() > before and (b.vertex_count() - before) % 3 == 0, "circles are triangle fans")
	before = b.vertex_count()
	b.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(1, 1)]), Color.RED)
	b.draw_colored_polygon(Hex.corners(Vector2.ZERO, 10.0), Color(1, 1, 1, 0))
	b.draw_line(Vector2.ONE, Vector2.ONE, Color.WHITE, 3.0)
	check(b.vertex_count() == before, "degenerate and invisible shapes add nothing")
	b.draw_set_transform(Vector2(100, 0), 0.0, Vector2(2, 2))
	b.draw_rect(Rect2(0, 0, 1, 1), Color.GREEN)
	var mesh := b.build()
	check(mesh != null and mesh.get_surface_count() == 1, "everything lands in one mesh surface")
	var verts: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(verts[verts.size() - 1].x >= 100.0 and verts[verts.size() - 2].x <= 102.01, "draw transforms are applied to recorded geometry")
	check(CanvasBatcher.new().build() == null, "an empty batch builds nothing")
	# The real static layers must draw only what the batcher supports: record a whole map.
	var st := GameState.create(4242, "veteran")
	var mv := MapView.new()
	mv.setup(st.tiles, st.cells, st.env)
	mv._c = CanvasBatcher.new()
	mv._paint()
	check(mv._c.vertex_count() > 10000, "the terrain records into the batch (%d vertices)" % mv._c.vertex_count())
	mv.free()
	var nb := CanvasBatcher.new()
	for s in st.structures.values():
		Pieces.counter(nb, Hex.to_pixel(s["pos"]), Pieces.HEX_W * Pieces.COUNTER, Pieces.material_for(s["kind"], s.get("foundry", false)), s["kind"], StructureNode.counter_numbers(s["kind"]))
	check(nb.vertex_count() > 1000, "the sites' counters record into the batch")


## The ink a batch prints: each triangle's area times its vertices' mean alpha (exact for the
## linear alpha the mesh interpolates), in the batch's own units.
static func _ink(b: CanvasBatcher) -> float:
	var total := 0.0
	for i in range(0, b._pts.size(), 3):
		var p0: Vector2 = b._pts[i]
		var p1: Vector2 = b._pts[i + 1]
		var p2: Vector2 = b._pts[i + 2]
		var area := absf((p1 - p0).cross(p2 - p0)) * 0.5
		total += area * (b._cols[i].a + b._cols[i + 1].a + b._cols[i + 2].a) / 3.0
	return total


# --------------------------------------------------------------------------------------------
# Plug-in art (Scripts/view/Art.gd, ArtSlots.gd, tools/art_kit.gd)
# --------------------------------------------------------------------------------------------

func test_art_framework() -> void:
	section("plug-in art: the slot catalogue")
	var seen := {}
	var dupes: Array = []
	var bad: Array = []
	var counts := {}
	for s in ArtSlots.all():
		if seen.has(s["id"]):
			dupes.append(s["id"])
		seen[s["id"]] = true
		counts[s["cat"]] = counts.get(s["cat"], 0) + 1
		var size: Vector2 = s["size"]
		var a: Vector2 = s["anchor"]
		if size.x <= 0 or size.y <= 0 or a.x < 0 or a.y < 0 or a.x > size.x or a.y > size.y or String(s["brief"]).strip_edges() == "":
			bad.append(s["id"])
	check(dupes.is_empty(), "slot ids are unique %s" % [dupes])
	check(bad.is_empty(), "every slot has a canvas, an anchor on it and a brief %s" % [bad])
	check(counts == {"structures": 20, "aircraft": 11, "ships": 11, "icons": 54, "portraits": 37, "ui": 1, "missions": 8} and ArtSlots.all().size() == 142,
		"the table takes 142 pictures %s" % [counts])
	check(not ArtSlots.has_slot("ui/logo") and not ArtSlots.CATEGORIES.has("terrain") and not ArtSlots.CATEGORIES.has("decals") and not ArtSlots.CATEGORIES.has("fx"),
		"the logo, terrain tiles, ground decals and effect strips are retired")
	var missing: Array = []
	var need: Array = ["structures/city_towers", "structures/city_oldtown", "structures/city_port", "structures/foundry",
		"structures/ruin", "ships/carrier", "ui/menu_background"]
	for k in Defs.STRUCTURES:
		need.append_array(["structures/" + k, "icons/structures/" + k])
	for k in Defs.ENEMIES:
		need.append_array(["aircraft/" + k, "icons/enemies/" + k])
	for k in Defs.UNITS:
		need.append_array(["aircraft/" + k if k == "interceptor" else "ships/" + k, "icons/units/" + k])
	for k in Lore.PEOPLE.keys() + Missions.PEOPLE.keys():
		need.append("portraits/" + k)
	for k in Missions.MISSIONS:
		need.append("missions/" + k)
	for role in LandingNode.SHIPS:
		need.append("ships/landing_" + role)
	for kind in AmbientLayer.BOATS:
		need.append("ships/ambient_" + kind)
	for n in need:
		if not ArtSlots.has_slot(n) and not missing.has(n):
			missing.append(n)
	check(missing.is_empty(), "everything the game shows a picture of has a slot; missing %s" % [missing])
	var views := {"structures": "photo", "aircraft": "card", "ships": "card", "icons": "glyph", "portraits": "portrait", "ui": "keyart", "missions": "keyart"}
	var wrong_view: Array = []
	var untinted: Array = []
	for s in ArtSlots.all():
		if s["view"] != views.get(s["cat"], ""):
			wrong_view.append(s["id"])
		if s["cat"] == "icons" and not s["tint"]:
			untinted.append(s["id"])
	check(wrong_view.is_empty(), "each kind of picture has its view %s" % [wrong_view])
	check(untinted.is_empty(), "every glyph is a mask the game colours %s" % [untinted])
	check(ArtSlots.VIEWS["photo"].contains("photograph") and ArtSlots.VIEWS["card"].contains("grey on cream") and ArtSlots.VIEWS["glyph"].contains("one colour")
		and ArtSlots.VIEWS["portrait"].contains("dossier"), "the views are a photograph, a technical drawing, a glyph and a dossier portrait")
	check(ArtSlots.pixels("structures/radar") == Vector2i(1024, 576) and ArtSlots.pixels("aircraft/bomber") == Vector2i(768, 432) and ArtSlots.pixels("ships/frigate") == Vector2i(768, 432),
		"site photographs are 1024 × 576 and recognition drawings 768 × 432")
	check(ArtSlots.spec("structures/radar")["states"].is_empty() and ArtSlots.spec("structures/radar")["extras"].is_empty() and not ArtSlots.spec("structures/harbor")["facing"],
		"photographs take no states, extras or facings")

	section("plug-in art: file names")
	var p := ArtSlots.parse("real/aircraft/bomber")
	check(p["slot"] == "aircraft/bomber" and p["real"] and p["error"] == "", "real/ marks the campaign version")
	p = ArtSlots.parse("structures/city_port")
	check(p["slot"] == "structures/city_port" and p["error"] == "", "slot names may contain underscores")
	check(ArtSlots.slot_of("icons/glyphs/supplies") == "icons/glyphs/supplies", "icon slots are found by their full path")
	for wrong in ["structures/radar_damaged", "structures/harbor_f1", "aircraft/gunship_anim", "structures/radar_2", "terrain/plains",
			"fx/explosion", "ui/logo", "structures/castle", "icons/structures/nothing"]:
		check(ArtSlots.parse(wrong)["error"] != "", "\"%s\" is rejected" % wrong)

	section("plug-in art: loading and fallbacks")
	# Per-process folders, so test runs started side by side can't delete each other's files.
	var dir := OS.get_user_data_dir().path_join("art_unit_test_%d" % OS.get_process_id())
	var dir2 := OS.get_user_data_dir().path_join("art_unit_test_2_%d" % OS.get_process_id())
	_rm_tree(dir)
	_rm_tree(dir2)
	_art_png(dir, "structures/harbor", Vector2i(1024, 576), Rect2i(0, 0, 1024, 576), Color.DARK_SLATE_GRAY)
	_art_png(dir, "structures/radar", Vector2i(1024, 576), Rect2i(0, 0, 1024, 576), Color.DIM_GRAY)
	_art_png(dir, "aircraft/bomber", Vector2i(768, 432), Rect2i(100, 120, 560, 180), Color.WHITE)
	_art_png(dir, "real/aircraft/bomber", Vector2i(768, 432), Rect2i(100, 120, 560, 180), Color.BLUE)
	_art_png(dir, "aircraft/Fighter.PNG", Vector2i(768, 432), Rect2i(100, 120, 560, 180), Color.WHITE)
	_art_png(dir, "icons/structures/flak", Vector2i(128, 128), Rect2i(16, 16, 96, 96), Color.WHITE)
	_art_png(dir, "icons/glyphs/supplies", Vector2i(128, 128), Rect2i(16, 16, 96, 96), Color.WHITE)
	_art_png(dir, "icons/glyphs/research", Vector2i(128, 128), Rect2i(16, 16, 96, 96), Color.WHITE)
	_art_png(dir, "portraits/haldane", Vector2i(256, 256), Rect2i(0, 0, 256, 256), Color.BROWN)
	_art_png(dir, "missions/live_fire", Vector2i(1280, 720), Rect2i(0, 0, 1280, 720), Color.NAVY_BLUE)
	_art_png(dir, "ui/menu_background", Vector2i(1920, 1080), Rect2i(0, 0, 1920, 1080), Color.MIDNIGHT_BLUE)
	_art_png(dir2, "aircraft/bomber", Vector2i(768, 432), Rect2i(100, 120, 560, 180), Color.PURPLE)
	_art_json(dir, {"icons/glyphs/research": {"tint": false}, "real/aircraft/bomber": {"tint": true}})
	var was_real := Defs.real
	Defs.real = false
	Art.extra_dirs = [dir]
	Art.standard_dirs = false
	Art.rescan()
	check(Art.file_count() == 11 and Art.folders() == [dir], "the folder's 11 images are found (%d)" % Art.file_count())
	check(Art.has("structures/harbor") and not Art.has("structures/sam"), "an installed slot has art; the others fall back")
	check(Art.has("aircraft/fighter"), "file names match whatever their case")
	var t := Art.tex("structures/harbor")
	check(t != null and t.get_width() == 1024 and t.get_height() == 576, "images load at their own size")
	check(Art.site_photo("harbor") == t and Art.card_key("enemy", "fighter") == "aircraft/fighter", "the selected-site panel and the recognition card find them")
	var b := CanvasBatcher.new()
	check(Art.draw(b, "icons/structures/flak", Vector2(100, 50)), "an installed image draws")
	var pts: PackedVector2Array = b._passthrough[0][2][0]
	check(pts[0].is_equal_approx(Vector2(84, 34)) and pts[2].is_equal_approx(Vector2(116, 66)), "it is placed by its anchor")
	b = CanvasBatcher.new()
	Art.draw(b, "icons/structures/flak", Vector2.ZERO, PI / 2)
	pts = b._passthrough[0][2][0]
	check(pts[0].is_equal_approx(Vector2(16, -16)), "and rotated about it")
	check(not Art.draw(b, "icons/structures/radar", Vector2.ZERO), "a slot without an image draws nothing (the caller draws its own)")
	# A supplied glyph's 24-unit box fills the size a glyph is drawn at, as the drawn glyphs do: its
	# 32-unit canvas prints 32/24 of that size.
	b = CanvasBatcher.new()
	Glyphs.draw(b, "structure", "flak", Vector2.ZERO, 24.0, Color.WHITE)
	pts = b._passthrough[0][2][0] if not b._passthrough.is_empty() else PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	check((pts[2] - pts[0]).is_equal_approx(Vector2(32, 32)), "a supplied glyph's box fills the glyph's size (canvas %s for size 24)" % (pts[2] - pts[0]))
	check(Art.icon_key("structure", "flak") == "icons/structures/flak" and Art.icon_key("structure", "radar") == "", "glyphs are found, or left to the drawn ones")
	check(Art.icon_tinted("icons/glyphs/supplies") and not Art.icon_tinted("icons/glyphs/research"), "glyphs are tinted unless art.json says not")
	check(not Art.path_of("aircraft/bomber").contains("/real/"), "Skirmish uses the shared image")
	Defs.real = true
	check(Art.path_of("aircraft/bomber").contains("/real/"), "the campaign prefers the real/ version")
	check(Art.meta("aircraft/bomber").get("tint", false) == true, "and its art.json entry")
	Defs.real = false
	check(not Art.meta("aircraft/bomber").has("tint"), "which Skirmish ignores")
	Art.extra_dirs = [dir2, dir]
	Art.rescan()
	check(Art.path_of("aircraft/bomber").begins_with(dir2), "the first folder searched wins")
	Art.enabled = false
	check(not Art.has("structures/harbor") and Art.site_photo("harbor") == null and Art.card_key("enemy", "bomber") == "" and Art.icon_key("structure", "flak") == "",
		"with art turned off everything falls back")
	Art.enabled = true
	Art.extra_dirs = []
	Art.rescan()
	check(not Art.has("structures/harbor"), "art taken away is gone after a rescan")
	Art.standard_dirs = true
	Art.rescan()
	Defs.real = was_real

	section("plug-in art: the art kit")
	var Kit = load("res://tools/art_kit.gd")
	check(Kit != null, "the art kit compiles")
	if Kit == null:
		return
	var empty: Array = []
	for s in ArtSlots.all():
		var pr: String = Kit.prompt(s)
		if pr.length() < 60 or Kit.negative(s) == "" or Kit.priority(s["id"]) < 1 or Kit.priority(s["id"]) > 3:
			empty.append(s["id"])
	check(empty.is_empty(), "every slot has a prompt, a negative prompt and a priority %s" % [empty])
	check(String(Kit.prompt(ArtSlots.spec("structures/radar"))).contains("photograph") and String(Kit.prompt(ArtSlots.spec("aircraft/bomber"))).contains("cream")
		and String(Kit.prompt(ArtSlots.spec("icons/glyphs/supplies"))).contains("one colour"), "each prompt starts from its view's style")
	check(String(Kit.prompt(ArtSlots.spec("aircraft/bomber"), true)).contains("H-6K"), "campaign prompts add the real-world look")
	check(Kit.ratio(ArtSlots.spec("structures/radar")) == "16:9" and Kit.ratio(ArtSlots.spec("aircraft/bomber")) == "16:9" and Kit.ratio(ArtSlots.spec("portraits/haldane")) == "1:1",
		"aspect ratios are reduced (%s)" % Kit.ratio(ArtSlots.spec("structures/radar")))
	var md := FileAccess.get_file_as_string("res://docs/art/SLOTS.md").replace("\r\n", "\n")
	var csv := FileAccess.get_file_as_string("res://docs/art/slots.csv").replace("\r\n", "\n")
	check(md == Kit.slots_md() and csv == Kit.slots_csv(),
		"docs/art/SLOTS.md and slots.csv match the catalogue (regenerate: godot --headless --path . -s tools/art_kit.gd -- --docs)")

	var chk := OS.get_user_data_dir().path_join("art_unit_check_%d" % OS.get_process_id())
	_rm_tree(chk)
	_art_png(chk, "structures/radar", Vector2i(1024, 576), Rect2i(0, 0, 1024, 576), Color.DIM_GRAY)
	_art_png(chk, "structures/flak", Vector2i(1024, 576), Rect2i(100, 0, 924, 576), Color.DIM_GRAY)
	_art_png(chk, "structures/sam", Vector2i(1000, 500), Rect2i(0, 0, 1000, 500), Color.DIM_GRAY)
	_art_png(chk, "aircraft/bomber", Vector2i(768, 432), Rect2i(100, 120, 560, 180), Color.GRAY)
	_art_png(chk, "aircraft/drone", Vector2i(768, 432), Rect2i(0, 0, 768, 432), Color.GRAY)
	_art_png(chk, "aircraft/kitefang", Vector2i(192, 108), Rect2i(20, 20, 150, 60), Color.GRAY)
	_art_png(chk, "aircraft/aew", Vector2i(576, 324), Rect2i(60, 60, 450, 200), Color.GRAY)
	var two := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	two.fill_rect(Rect2i(16, 16, 48, 96), Color.RED)
	two.fill_rect(Rect2i(64, 16, 48, 96), Color.BLUE)
	DirAccess.make_dir_recursive_absolute(chk.path_join("icons/glyphs"))
	two.save_png(chk.path_join("icons/glyphs/supplies.png"))
	_art_png(chk, "icons/glyphs/research", Vector2i(128, 128), Rect2i(16, 16, 96, 96), Color.WHITE)
	_art_png(chk, "structures/radar_damaged", Vector2i(1024, 576), Rect2i(0, 0, 1024, 576), Color.DIM_GRAY)
	_art_png(chk, "structures/castle", Vector2i(1024, 576), Rect2i(0, 0, 1024, 576), Color.DIM_GRAY)
	_art_png(chk, "terrain/plains", Vector2i(256, 288), Rect2i(0, 0, 256, 288), Color.YELLOW)
	var expect := {
		"structures/radar": "", "structures/flak": "warn:transparent", "structures/sam": "error:wrong shape",
		"aircraft/bomber": "", "aircraft/drone": "warn:opaque", "aircraft/kitefang": "error:too small", "aircraft/aew": "warn:low resolution",
		"icons/glyphs/supplies": "warn:one colour", "icons/glyphs/research": "",
		"structures/radar_damaged": "error:unknown suffix", "structures/castle": "error:no slot", "terrain/plains": "error:no slot",
	}
	for key in expect:
		var res: Array = Kit.check_file(chk.path_join(key + ".png"), key + ".png")
		var want: String = expect[key]
		if want == "":
			check(res.is_empty(), "the checker passes a correct %s (%s)" % [key, res])
			continue
		var level := want.get_slice(":", 0)
		var text := want.get_slice(":", 1)
		var hit := res.any(func(r): return r[0] == level and String(r[1]).contains(text))
		check(hit, "the checker reports \"%s\" for %s (%s)" % [text, key, res])
	# "tint": false shows an interface glyph or emblem in its own colours; a piece's glyph is always
	# printed in its ink, so it must still be one colour.
	DirAccess.make_dir_recursive_absolute(chk.path_join("icons/structures"))
	DirAccess.make_dir_recursive_absolute(chk.path_join("icons/emblems"))
	two.save_png(chk.path_join("icons/structures/radar.png"))
	two.save_png(chk.path_join("icons/emblems/plum.png"))
	var own := {"icons/structures/radar": {"tint": false}, "icons/emblems/plum": {"tint": false}}
	var piece_res: Array = Kit.check_file(chk.path_join("icons/structures/radar.png"), "icons/structures/radar.png", own)
	check(piece_res.any(func(r): return r[0] == "warn" and String(r[1]).contains("one colour")), "a piece's glyph must be one colour even with \"tint\": false (%s)" % [piece_res])
	var emblem_res: Array = Kit.check_file(chk.path_join("icons/emblems/plum.png"), "icons/emblems/plum.png", own)
	check(emblem_res.is_empty(), "an emblem with \"tint\": false may keep its own colours (%s)" % [emblem_res])
	_art_json(chk, {"icons/glyphs/supplies": {"tint": "yes", "sparkle": true}, "structures/nothing": {}})
	var meta := {}
	var mres: Array = Kit.check_meta(chk, meta)
	check(mres.size() == 3 and meta.has("icons/glyphs/supplies"), "the checker reads art.json and flags unknown slots, options and wrong types (%s)" % [mres])
	_art_json(chk, {"icons/structures/radar": {"tint": false}, "icons/emblems/plum": {"tint": false}})
	mres = Kit.check_meta(chk, {})
	check(mres.size() == 1 and String(mres[0][1]).contains("piece"), "the checker says \"tint\" does nothing for a piece's glyph (%s)" % [mres])
	_rm_tree(chk)
	_rm_tree(dir)
	_rm_tree(dir2)


## A test image: transparent, with `rect` filled in `col`.
static func _art_png(dir: String, key: String, size: Vector2i, rect: Rect2i, col: Color) -> void:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill_rect(rect, col)
	var path := dir.path_join(key if key.get_extension() != "" else key + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)


static func _art_json(dir: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join(Art.META_FILE), FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


static func _rm_tree(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub in DirAccess.get_directories_at(dir):
		_rm_tree(dir.path_join(sub))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func test_art_limits() -> void:
	section("plug-in art: size limits and art.json values")
	var t0 := 0
	var dir := OS.get_user_data_dir().path_join("art_unit_limits_%d" % OS.get_process_id())
	_rm_tree(dir)
	DirAccess.make_dir_recursive_absolute(dir.path_join("structures"))
	var rgba := Image.create(300, 200, false, Image.FORMAT_RGBA8)
	rgba.fill(Color(1, 0, 0, 0.5))
	var rgb := Image.create(300, 200, false, Image.FORMAT_RGB8)
	rgb.fill(Color.RED)
	rgba.save_png(dir.path_join("a.png"))
	rgba.save_webp(dir.path_join("lossless.webp"))
	rgba.save_webp(dir.path_join("lossy_alpha.webp"), true, 0.8)
	rgb.save_webp(dir.path_join("lossy.webp"), true, 0.8)
	rgb.save_jpg(dir.path_join("a.jpg"))
	# A JPEG with 120 KB of metadata before its frame header.
	var jpg := FileAccess.get_file_as_bytes(dir.path_join("a.jpg"))
	var meta := PackedByteArray([0xFF, 0xE1, 0xEA, 0x62])  # APP1, 60002 bytes long
	meta.resize(4 + 60000)
	var big := jpg.slice(0, 2) + meta + meta + jpg.slice(2)
	var f := FileAccess.open(dir.path_join("metadata.jpg"), FileAccess.WRITE)
	f.store_buffer(big)
	f.close()
	var sizes := {}
	for n in ["a.png", "lossless.webp", "lossy_alpha.webp", "lossy.webp", "a.jpg", "metadata.jpg"]:
		sizes[n] = Art.image_size(FileAccess.open(dir.path_join(n), FileAccess.READ))
	check(sizes.values().all(func(s): return s == Vector2i(300, 200)), "sizes are read from PNG, WebP and JPEG headers without decoding %s" % [sizes])
	var img := Image.load_from_file(dir.path_join("metadata.jpg"))
	check(img != null and img.get_size() == Vector2i(300, 200) and Art.too_big(dir.path_join("metadata.jpg")) == "", "a JPEG with a lot of metadata still loads")

	# A PNG that claims 20000 x 20000 pixels (1.6 GB decoded) is refused from its header alone.
	var bomb := PackedByteArray([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 13]) + "IHDR".to_ascii_buffer()
	bomb += PackedByteArray([0, 0, 0x4E, 0x20, 0, 0, 0x4E, 0x20, 8, 6, 0, 0, 0, 0, 0, 0, 0])
	f = FileAccess.open(dir.path_join("structures/harbor.png"), FileAccess.WRITE)
	f.store_buffer(bomb)
	f.close()
	check(Art.too_big(dir.path_join("structures/harbor.png")).contains("20000"), "an image larger than the limits is refused (%s)" % Art.too_big(dir.path_join("structures/harbor.png")))
	f = FileAccess.open(dir.path_join("not_an_image.png"), FileAccess.WRITE)
	f.store_string("<html>not a picture</html>")
	f.close()
	check(Art.too_big(dir.path_join("not_an_image.png")) != "", "so is a file that isn't a picture")
	# Godot picks the decoder by extension, and its JPEG decoder skips what the header check
	# mustn't misread: each of these would decode at 9000 px wide.
	var wide := Image.create(9000, 64, false, Image.FORMAT_RGB8)
	wide.fill(Color.GRAY)
	var wj := wide.save_jpg_to_buffer(0.5)
	var hid := PackedByteArray([0xFF, 0xD8, 0xFF, 0x00, wj.size() >> 8, wj.size() & 0xFF]) + wj.slice(2)
	hid += PackedByteArray([0xFF, 0xC0, 0x00, 0x11, 0x08, 0x00, 0x40, 0x00, 0x40, 0x03, 0x01, 0x22, 0x00, 0x02, 0x11, 0x01, 0x03, 0x11, 0x01])
	var poly := FileAccess.get_file_as_bytes(dir.path_join("a.png")).slice(0, 33) + wj  # a 300 x 200 PNG header, then the JPEG
	var flood := PackedByteArray([0xFF, 0xD8])
	var fills := PackedByteArray()
	fills.resize(4 << 20)
	fills.fill(0xFF)
	flood += fills
	for pair in [["hidden.jpg", hid], ["png_header.jpg", poly], ["fill_bytes.jpg", flood]]:
		f = FileAccess.open(dir.path_join(pair[0]), FileAccess.WRITE)
		f.store_buffer(pair[1])
		f.close()
	check(Art.too_big(dir.path_join("hidden.jpg")) != "", "a JPEG hiding its real frame header behind a stuffed byte is refused")
	check(Art.too_big(dir.path_join("png_header.jpg")) != "", "a .jpg that starts like a small PNG is refused (%s)" % Art.too_big(dir.path_join("png_header.jpg")))
	t0 = Time.get_ticks_msec()
	check(Art.too_big(dir.path_join("fill_bytes.jpg")) != "" and Time.get_ticks_msec() - t0 < 1000, "4 MB of fill bytes are refused quickly (%d ms)" % (Time.get_ticks_msec() - t0))
	Art.extra_dirs = [dir]
	Art.standard_dirs = false
	Art.rescan()
	check(Art.path_of("structures/harbor") != "" and Art.tex("structures/harbor") == null and Art.site_photo("harbor") == null,
		"the game skips it and shows the counter alone")
	Art.extra_dirs = []
	Art.standard_dirs = true
	Art.rescan()

	var opts := Art.clean_options({"fps": 12.0, "frames": 1e9, "mirror": false, "tint": false, "grade": 7, "bogus": 1.0, "smoke": {"a": 1}})
	check(opts == {"tint": false}, "art.json keeps only the options the game still reads %s" % [opts])
	check(Art.clean_options({"tint": "no"}).is_empty(), "and leaves out one of the wrong type")
	_rm_tree(dir)


func test_taiwan_map() -> void:
	section("taiwan map and a western threat")
	var c0 := checks
	var st := GameState.create(901, "regular", {"map": "taiwan"})
	check(st.width == TaiwanMap.W and st.height == TaiwanMap.H and st.threat_west, "the campaign map is Taiwan with the threat to the west")
	check(st.capital()["name"] == "Taipei", "Taipei is the capital")
	var names: Array = st.structures.values().filter(func(s): return s["kind"] == "city").map(func(s): return s["name"])
	for n in ["Keelung", "Taoyuan", "Hsinchu", "Taichung", "Tainan", "Kaohsiung", "Hualien", "Magong"]:
		check(names.has(n), "%s is on the map" % n)
	var foundry: Dictionary = st.structures.get(st.story.foundry_id, {})
	check(not foundry.is_empty() and foundry["name"] == "Hsinchu", "Hsinchu's chip fabs are the Foundry, under their own name")
	check(st.structure_of_kind("power")["name"] == TaiwanMap.POWER_NAME and st.structure_of_kind("cable")["name"] == TaiwanMap.CABLE_NAME, "infrastructure is generic")
	check(st.explored.size() == st.cells.size(), "the whole map is known from the start")
	# Geography: the island in the east, the mainland in the north-west, Penghu in between.
	var cap_col: int = Hex.axial_to_offset(st.capital()["pos"]).x
	var mainland := 0
	var west_of_capital := true
	for h in st.cells:
		if st.is_foreign(h):
			mainland += 1
			if Hex.axial_to_offset(h).x >= cap_col:
				west_of_capital = false
	check(mainland > 40 and west_of_capital, "the mainland lies west across the strait (%d hexes)" % mainland)
	var land := 0
	for h in st.cells:
		if st.is_land(h) and not st.is_foreign(h):
			land += 1
	check(land > 100, "Taiwan, Penghu, Kinmen and Matsu have %d land hexes" % land)
	var main_h := Hex.INVALID
	for h in st.cells:
		if st.is_foreign(h):
			main_h = h
			break
	st.supplies = 999
	check(st.build_check("flak", main_h) != "", "nothing can be built on the mainland")
	check(st.recon_check(main_h) != "", "recon flights stay out of mainland airspace")
	# Sectors are named for the real compass and sit on the west, north and south edges.
	check(st.sectors() == Defs.SECTORS_WEST and st.main_sector() == "West", "approach sectors face west")
	for sec in st.sectors():
		var hx: Array = st.ai.sector_hexes(st, sec)
		check(not hx.is_empty(), "sector %s has spawn points" % sec)
		var ok := true
		for h in hx:
			var o := Hex.axial_to_offset(h)
			if o.x > int(st.width * 0.68) or not (o.x == 0 or o.y == 0 or o.y == st.height - 1):
				ok = false
		check(ok, "sector %s spawns on the western, northern or southern edge" % sec)
	var east_edge := Hex.offset_to_axial(st.width - 1, st.height / 2)
	var west_edge := Hex.offset_to_axial(0, st.height / 2)
	check(st.ai.is_exit(st, west_edge) and not st.ai.is_exit(st, east_edge), "raiders go home to the west, not into the Pacific")
	# A real raid comes from the west.
	st.next_wave_turn = st.turn
	st.end_turn()
	var spawned: Array = st.enemies.values()
	var from_west := true
	for e in spawned:
		var o := Hex.axial_to_offset(e["pos"])
		if o.x > int(st.width * 0.75):
			from_west = false
	check(st.wave == 1 and not spawned.is_empty() and from_west, "the first raid crosses from the mainland side (%d aircraft)" % spawned.size())
	# Landing groups sail from the strait toward western beaches.
	var s2 := GameState.create(902, "regular", {"map": "taiwan"})
	s2.story.add_pressure(s2, 60)
	check(s2.escalation() == 4 and not s2.landings.is_empty(), "landing groups sail at Assault")
	for lg in s2.landings.values():
		var city: Dictionary = s2.structures.get(lg["target"], {})
		var spawn_col: int = Hex.axial_to_offset(lg["pos"]).x
		check(not city.is_empty() and spawn_col < Hex.axial_to_offset(city["pos"]).x, "%s sails east from the strait toward %s" % [lg["name"], lg["target_name"]])
		check(Hex.distance(lg["site"], city["pos"]) <= 2 and s2.is_water(lg["site"]), "its beach is next to %s" % lg["target_name"])
	# Facing: coastal installations on the west coast face the strait.
	var pw := s2.structure_of_kind("power")
	check(pw.get("facing", -1) in [2, 3, 4], "the west-coast power station faces the strait")
	# A bot can play the map for a while without errors.
	var s3 := GameState.create(903, "regular", {"map": "taiwan"})
	var bot := TestBot.new(903)
	for i in 18:
		if s3.result != "":
			break
		bot.play_turn(s3)
		s3.end_turn()
	check(s3.stats["kills_total"] > 0 and s3.wave >= 3, "a bot campaign on Taiwan runs (turn %d, wave %d, %d kills)" % [s3.turn, s3.wave, s3.stats["kills_total"]])
	var bytes := var_to_bytes(s3.to_dict())
	var back := GameState.from_dict(bytes_to_var(bytes))
	check(back != null and back.threat_west and back.mission.get("map", "") == "taiwan" and var_to_bytes(back.to_dict()) == bytes, "a Taiwan game saves and loads")
	print("    %d checks" % (checks - c0))


## The people at home: the prologue and epilogue pages, the city voices and each mission's note
## from home, and the rules that pick them.
func test_civilian_story() -> void:
	section("civilians: prologue, city voices, notes from home, epilogue")
	var c0 := checks
	var civil := ["clerk", "deckhand", "shopkeeper", "caregiver", "student"]
	for k in civil:
		check(Missions.PEOPLE.has(k) and Missions.PEOPLE[k]["faction"] == "civil", "%s is one of the civilians" % k)
	var texts: Array = []
	var clock := RegEx.create_from_string("^\\d\\d:\\d\\d$")
	for data in [Missions.PROLOGUE, Missions.EPILOGUE]:
		var pages: Array = data["pages"]
		check(pages.size() >= 6 and String(data["title"]) != "" and String(data["date"]) != "", "%s: a title, a date and %d pages" % [data["kicker"], pages.size()])
		for p in pages:
			check(clock.search(String(p["time"])) != null and String(p["place"]) != "", "%s: %s has a time and a place" % [data["kicker"], p["time"]])
			check(String(p["who"]) == "" or Missions.PEOPLE.has(p["who"]), "%s: %s follows someone the campaign knows" % [data["kicker"], p["time"]])
			check(String(p["text"]).length() >= 40, "%s: %s has its text" % [data["kicker"], p["time"]])
			texts.append(p["text"])
		for k in civil:
			check(pages.any(func(p): return p["who"] == k), "%s: %s is in it" % [data["kicker"], k])
	var pro: Array = Missions.PROLOGUE["pages"]
	var in_order := true
	for i in range(1, pro.size()):
		if String(pro[i]["time"]) <= String(pro[i - 1]["time"]):
			in_order = false
	check(in_order, "the prologue's pages run forward in time")
	check(String(Missions.MISSIONS["live_fire"]["date"]).ends_with(String(pro[pro.size() - 1]["time"])), "the prologue ends at the minute Mission 1 begins")
	check(String(pro[pro.size() - 1].get("note", "")).contains("invented"), "the prologue says its people are invented")
	# Every city on the Taiwan map has a voice, spoken by someone the campaign knows.
	var names: Array = [TaiwanMap.CAPITAL["name"]]
	for c in TaiwanMap.CITIES:
		names.append(c["name"])
	for n in names:
		var v: Dictionary = Missions.CITY_VOICES.get(n, {})
		check(not v.is_empty() and Missions.PEOPLE.has(v.get("speaker", "")) and String(v.get("text", "")).length() > 40, "%s has a voice" % n)
		texts.append(v.get("text", ""))
	check(Missions.CITY_VOICES.size() == names.size(), "every city voice belongs to a city on the map")
	# Every mission has a note from home for each outcome.
	for id in Missions.ORDER:
		var h: Dictionary = Missions.MISSIONS[id].get("home", {})
		check(Missions.PEOPLE.has(h.get("speaker", "")), "%s: the note from home has a speaker" % id)
		check(String(h.get("when", {}).get("type", "")) in ["no_city_hits", "no_city_lost", "no_blackout", "lost_max"], "%s: the note turns on a known goal" % id)
		for key in ["spared", "hit", "loss"]:
			check(String(h.get(key, "")).length() > 60, "%s: a %s note" % [id, key])
			texts.append(String(h.get(key, "")).replace("{city}", "Chiayi"))
		check(not String(h.get("spared", "")).contains("{") and not String(h.get("loss", "")).contains("{"), "%s: only the hit note names a city" % id)
		check(not String(h.get("hit", "")).contains("{city}") or h["when"]["type"] == "no_city_hits", "%s: {city} only where a city must have been hit" % id)
		for ev in Missions.MISSIONS[id].get("events", []):
			if ev.has("beat") and Missions.PEOPLE[ev["beat"]["speaker"]]["faction"] == "civil":
				texts.append(ev["beat"]["text"])
	# Plain text: nothing left to fill in, no brands or landmarks.
	var bad: Array = []
	for t in texts:
		for w in ["{", "}", "  ", "7-Eleven", "FamilyMart", "WeChat", "LINE ", "Uber", "Foodpanda", "Taipei 101", "Science Park", "Chiang Kai-shek", "Sun Moon Lake"]:
			if String(t).contains(w):
				bad.append("%s in \"%s\"" % [w, String(t).left(40)])
	check(bad.is_empty(), "the civilian texts are clean %s" % [bad])

	# A city's first hit in a mission brings its voice: once per city, CITY_VOICE_LIMIT a mission.
	var st := GameState.create(1101, "regular", Missions.config("live_fire"))
	var cities := {}
	for s in st.structures.values():
		if s["kind"] == "city":
			cities[s["name"]] = s
	var n0: int = st.story.beats.size()
	st._damage_structure(cities["Keelung"], 1, [])
	check(st.story.beats.size() == n0 + 1 and st.story.beats[-1]["speaker"] == "clerk" and st.story.beats[-1]["text"] == Missions.CITY_VOICES["Keelung"]["text"], "the first hit on Keelung brings Keelung's voice")
	st._damage_structure(cities["Keelung"], 1, [])
	check(st.story.beats.size() == n0 + 1, "a second hit on the same city does not repeat it")
	st._damage_structure(cities["Tainan"], 1, [])
	check(st.story.beats.size() == n0 + 2 and st.story.beats[-1]["speaker"] == "shopkeeper", "a second city speaks too")
	st._damage_structure(cities["Hualien"], 1, [])
	check(st.story.beats.size() == n0 + Missions.CITY_VOICE_LIMIT, "no more than %d city voices in a mission" % Missions.CITY_VOICE_LIMIT)
	check(st.story.cities_hit == ["Keelung", "Tainan", "Hualien"], "the cities hit are remembered in order")
	var back := GameState.from_dict(bytes_to_var(var_to_bytes(st.to_dict())))
	check(back.story.cities_hit == st.story.cities_hit and back.story.city_voices == Missions.CITY_VOICE_LIMIT, "a save keeps the cities hit and the voices heard")
	var st2 := GameState.create(1101, "regular", Missions.config("live_fire"))
	var yl: Dictionary = {}
	for s in st2.structures.values():
		if s.get("name", "") == "Yilan":
			yl = s
	var b0: int = st2.story.beats.size()
	st2._damage_structure(yl, int(yl["hp"]) + 50, [])
	check(st2.story.beats.size() == b0 + 1 and st2.story.beats[-1]["text"] == Missions.BEATS["first_city_lost"]["text"], "a city destroyed by its first hit gets the lost-city call, not its voice")
	var sk := GameState.create(2468, "regular")
	var skc: Dictionary = {}
	for s in sk.structures.values():
		if s["kind"] == "city":
			skc = s
			break
	var sb0: int = sk.story.beats.size()
	sk._damage_structure(skc, 1, [])
	check(sk.story.beats.size() == sb0 and sk.story.flags.has("city_hit"), "Skirmish cities have no campaign voices")

	# The note from home follows the outcome.
	var lf := GameState.create(1101, "regular", Missions.config("live_fire"))
	var home: Dictionary = Missions.MISSIONS["live_fire"]["home"]
	check(MissionRules.home_note(lf).is_empty(), "no note from home while the mission runs")
	lf.result = "victory"
	var hn := MissionRules.home_note(lf)
	check(hn.get("speaker", "") == "clerk" and hn.get("key", "") == "spared" and hn.get("text", "") == home["spared"], "a win with no city hit brings the quiet note")
	for s in lf.structures.values():
		if s.get("name", "") == "Taoyuan":
			lf._damage_structure(s, 1, [])
	hn = MissionRules.home_note(lf)
	check(hn.get("key", "") == "hit" and String(hn.get("text", "")).contains("Taoyuan") and not String(hn.get("text", "")).contains("{"), "a win with a city hit names the first city hit")
	lf.result = "defeat"
	check(MissionRules.home_note(lf).get("key", "") == "loss", "a loss brings the loss note")
	var co := GameState.create(1303, "regular", Missions.config("cut_off"))
	co.result = "victory"
	check(MissionRules.home_note(co).get("key", "") == "spared", "Cut Off with the lights on: the quiet note")
	co.brownout_turns = 3
	check(MissionRules.home_note(co).get("key", "") == "hit" and MissionRules.home_note(co)["speaker"] == "caregiver", "Cut Off with rolling blackouts: the battery run")
	print("    %d checks" % (checks - c0))


func test_intel_archive() -> void:
	print("Intel archive")
	var cats: Array = Lore.codex_categories(Lore.CODEX)
	var listed := 0
	for e in Lore.CODEX:
		if cats.has(e["cat"]):
			listed += 1
	check(listed == Lore.CODEX.size(), "every archive file is under a listed category (%d of %d)" % [listed, Lore.CODEX.size()])


func test_safe_saves() -> void:
	print("Saves, settings and untrusted files")
	var dir := "user://_test_files"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var p := dir + "/f.json"
	# Writes go through a temporary file and keep the previous version.
	check(SafeFile.write_json(p, {"v": 1}) and SafeFile.write_json(p, {"v": 2}), "two saves in a row succeed")
	check(int(SafeFile.read_json(p)["v"]) == 2 and int(SafeFile.read_json(p + ".bak")["v"]) == 1, "the new file is in place and the previous one is kept")
	check(not FileAccess.file_exists(p + ".tmp"), "no temporary file is left behind")
	# A file damaged mid-write: readers fall back to the last good copy.
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string("{\"v\": 3")
	f.close()
	var found = null
	for c in SafeFile.candidates(p):
		var v = SafeFile.read_json(c)
		if typeof(v) == TYPE_DICTIONARY:
			found = v
			break
	check(found != null and int(found["v"]) == 1, "a truncated file falls back to the previous copy")
	check(SafeFile.read_bytes(p + ".bak", 3).is_empty(), "a file over the size limit is not read")
	SafeFile.set_aside(p)
	check(not FileAccess.file_exists(p) and FileAccess.file_exists(p + ".unreadable"), "an unreadable file is put aside, not overwritten")
	# A crash between the two renames leaves the newest copy only in .tmp. The next save keeps it as
	# the backup instead of overwriting it.
	SafeFile.remove(p)
	for pair in [[p + ".tmp", "{\"v\": 5}"], [p + ".bak", "{\"v\": 4}"]]:
		f = FileAccess.open(pair[0], FileAccess.WRITE)
		f.store_string(pair[1])
		f.close()
	check(SafeFile.write_json(p, {"v": 6}) and int(SafeFile.read_json(p)["v"]) == 6 and int(SafeFile.read_json(p + ".bak")["v"]) == 5,
		"a save interrupted mid-swap becomes the backup of the next one")
	# A half-written leftover is not kept: the good backup stays.
	SafeFile.remove(p)
	for pair in [[p + ".tmp", "{\"v\": 5"], [p + ".bak", "{\"v\": 4}"]]:
		f = FileAccess.open(pair[0], FileAccess.WRITE)
		f.store_string(pair[1])
		f.close()
	check(SafeFile.write_json(p, {"v": 6}) and int(SafeFile.read_json(p)["v"]) == 6 and int(SafeFile.read_json(p + ".bak")["v"]) == 4,
		"a half-written leftover never pushes out the good backup")
	# Settings, progress and scores used to be ConfigFiles, whose syntax can build objects and run code.
	var lp := dir + "/legacy.cfg"
	f = FileAccess.open(lp, FileAccess.WRITE)
	f.store_string("[audio]\n\nmaster=Object(RefCounted,\"script\":null)\n")
	f.close()
	check(SafeFile.read_legacy_cfg(lp) == null, "an old settings file that constructs objects is refused unparsed")
	f = FileAccess.open(lp, FileAccess.WRITE)
	f.store_string("[audio]\n\nmaster=0.4\n")
	f.close()
	var cfg := SafeFile.read_legacy_cfg(lp)
	check(cfg != null and is_equal_approx(float(cfg.get_value("audio", "master")), 0.4), "a plain old settings file still migrates")
	for fn in DirAccess.get_files_at(ProjectSettings.globalize_path(dir)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + "/" + fn))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	# A save's text is shown as rich text: only plain formatting survives.
	check(SaveData.clean_markup("Report [img]user://x.tres[/img] ends") == "Report user://x.tres ends", "an [img] tag in save text is removed")
	check(SaveData.clean_markup("[url=C:/Windows/System32/calc.exe]source[/url]") == "source", "a link in save text is removed")
	check(SaveData.clean_markup("[font=user://f.tres]x[dropcap font=user://g.tres]y[/dropcap]") == "xy", "font tags in save text are removed")
	check(SaveData.clean_markup("[b]Hold[/b] the [color=#ff8a8a]line[/color] [i]now[/i]") == "[b]Hold[/b] the [color=#ff8a8a]line[/color] [i]now[/i]", "plain formatting is kept")
	check(not SaveData.clean_markup("[[b]img]user://x[/img]").contains("[img"), "a tag can't be smuggled through a nested bracket")
	check(SaveData.clean_markup("[color=user://x]y[/color]") == "y[/color]", "a formatting tag with a strange value is removed")
	var deep: Dictionary = SaveData.clean({"a": ["[img]p[/img]", {"b": "[url=x]y[/url]"}], "n": 3})
	check(deep["a"][0] == "p" and deep["a"][1]["b"] == "y" and deep["n"] == 3, "every string in a save is cleaned")
	var keyed: Dictionary = SaveData.clean({"composition": {"[img]user://evil.tres[/img]fighter": 3}})
	check(keyed["composition"].keys() == ["user://evil.tresfighter"], "markup in a dictionary key is removed too (%s)" % [keyed["composition"].keys()])
	var t0 := Time.get_ticks_msec()
	var brackets := SaveData.clean_markup("[".repeat(SaveData.MAX_TEXT))
	var ms_taken := Time.get_ticks_msec() - t0
	check(brackets == "[lb]".repeat(SaveData.MAX_TEXT) and ms_taken < 1000, "the longest text a save may hold cleans quickly, whatever it holds (%d ms)" % ms_taken)
	# Save structure and framing.
	var sk := GameState.create(4242, "veteran")
	var ms := GameState.create(1606, "regular", Missions.config("hold"))
	var b1 := TestBot.new(3)
	for t in 5:
		b1.play_turn(sk)
		sk.end_turn()
		b1.play_turn(ms)
		ms.end_turn()
	check(SaveData.problem(sk.to_dict()) == "" and SaveData.problem(ms.to_dict()) == "", "real saves pass the checks (%s)" % [SaveData.problem(sk.to_dict()) + SaveData.problem(ms.to_dict())])
	var bad := {
		"missing tiles": func(d): d.erase("tiles"),
		"a turn that is text": func(d): d["turn"] = "9",
		"an unknown difficulty": func(d): d["difficulty"] = "godmode",
		"an unknown mission": func(d): d["mission"] = {"id": "nope"},
		"a structure of no known kind": func(d): d["structures"].values()[0]["kind"] = "nuke",
		"a huge map": func(d): d["width"] = 100000,
		"another version": func(d): d["version"] = 99,
		# Text that isn't a String would reach rich-text labels without being cleaned.
		"a StringName as a name": func(d): d["structures"].values()[0]["name"] = StringName("[img]user://evil.tres[/img]"),
		"a NodePath": func(d): d["stats"]["x"] = NodePath("[img]user://evil.tres[/img]"),
		"a string array": func(d): d["stats"]["x"] = PackedStringArray(["[img]user://evil.tres[/img]"]),
		"a StringName key": func(d): d["last_wave_report"][StringName("[img]user://evil.tres[/img]")] = 1,
		"a colour": func(d): d["stats"]["x"] = Color.RED,
		"text 9000 characters long": func(d): d["messages"][0]["text"] = "[".repeat(9000),
		"200000 values": func(d): d["stats"]["x"] = range(200000),
		"lists nested 14 deep": func(d):
			var n = 1
			for i in 14:
				n = [n]
			d["stats"]["x"] = n,
	}
	for what in bad:
		var d: Dictionary = sk.to_dict().duplicate(true)
		bad[what].call(d)
		check(SaveData.problem(d) != "", "a save with %s is rejected" % what)
	var bytes := SaveData.encode(sk.to_dict())
	check(SaveData.decode(bytes) is Dictionary, "a save file decodes")
	var lie := bytes.duplicate()
	lie.encode_u32(0, 0xFFFFFFF0)
	check(SaveData.decode(lie) == null and SaveData.decode(bytes.slice(0, 6)) == null, "a save whose declared length is wrong is rejected before anything is allocated")
	# A save's mission (text, links) comes from the game's data, never from the file.
	var md: Dictionary = ms.to_dict().duplicate(true)
	md["mission"]["title"] = "Injected"
	md["mission"]["debrief_win"] = "[img]user://x.tres[/img]"
	var back := GameState.from_dict(md)
	check(back.mission["title"] == Missions.MISSIONS["hold"]["title"] and back.mission["debrief_win"] == Missions.MISSIONS["hold"]["debrief_win"], "a save's mission text is rebuilt from the game, not read from the file")
	check(GameState.from_dict(ms.to_dict()).mission == ms.mission and GameState.from_dict(sk.to_dict()).mission.is_empty(), "the rebuilt mission is the one the game started with")


func test_music_cache() -> void:
	print("Music cache")
	var audio_script = load("res://Scripts/autoload/Audio.gd")
	# A cue's length follows from its tempo, the same sum begin() does, so a cache can be checked.
	for t in audio_script.TRACKS:
		var s := MusicSynth.new(1)
		s.begin(MusicSynth.TEMPO[t][0], MusicSynth.TEMPO[t][1])
		check(s.loop_len == MusicSynth.loop_samples(t), "%s: the cache length the game expects matches the synthesizer (%d samples)" % [t, s.loop_len])
	# Quitting on the first launch stops a render instead of waiting for it.
	var synth := MusicSynth.new(7)
	var result := [null]
	var task := WorkerThreadPool.add_task(func(): result[0] = synth.render("theme"))
	OS.delay_msec(200)
	var t0 := Time.get_ticks_msec()
	synth.request_stop()
	WorkerThreadPool.wait_for_task_completion(task)
	var waited := Time.get_ticks_msec() - t0
	check(waited < 3000 and result[0] is PackedFloat32Array and (result[0] as PackedFloat32Array).is_empty(), "a render asked to stop gives up and returns nothing (%d ms)" % waited)
	# The cache file: written whole or not at all, and rejected unless it is exactly the right length.
	var dir := "user://_test_music"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path := dir + "/cue.pcm"
	var pcm := PackedByteArray()
	pcm.resize(4000)
	pcm.fill(7)
	check(audio_script.write_cue(path, pcm), "a cue is written")
	check(not FileAccess.file_exists(path + ".tmp"), "no temporary file is left behind")
	check(audio_script.read_cue(path, 4000) == pcm, "it reads back intact")
	check(audio_script.read_cue(path, 6000).is_empty(), "a cue of the wrong length is rejected, so it is rendered again")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(pcm.slice(0, 1500))
	f.close()
	check(audio_script.read_cue(path, 4000).is_empty(), "a truncated cue is rejected")
	check(audio_script.read_cue(dir + "/missing.pcm", 4000).is_empty(), "a missing cue reads as none")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))


func test_label_layout() -> void:
	print("Map name tags")
	# Keelung and the cable landing beside it share a row: the city keeps its name in place and the
	# cable landing's drops below it.
	var drops := StructureNode.layout_labels([
		{"id": 1, "pos": Hex.to_pixel(TaiwanMap.CABLE), "text": TaiwanMap.CABLE_NAME, "size": StructureNode.label_size("cable")},
		{"id": 2, "pos": Hex.to_pixel(Vector2i(18, 8)), "text": "Keelung", "size": StructureNode.label_size("city")}])
	check(is_zero_approx(drops[2]) and drops[1] > 0.0, "a city keeps its name in place and the cable landing beside it drops below (%s)" % str(drops))
	var far := StructureNode.layout_labels([
		{"id": 1, "pos": Vector2.ZERO, "text": "Alpha", "size": 12},
		{"id": 2, "pos": Vector2(400, 0), "text": "Beta", "size": 12}])
	check(is_zero_approx(far[1]) and is_zero_approx(far[2]), "names far apart stay where they are")
	var taiwan := GameState.create(901, "regular", {"map": "taiwan"})
	check(_tag_overlaps(taiwan, false) > 0, "without the layout, names overlap on the Taiwan map (so this test can see the problem)")
	var maps := [taiwan]
	for sd in [11, 4242, 777, 31337, 2024, 99, 5150]:
		maps.append(GameState.create(sd, "veteran"))
	var worst := 0
	for st in maps:
		worst = maxi(worst, _tag_overlaps(st, true))
	check(worst == 0, "no two structure names overlap on the Taiwan map or on %d generated maps" % (maps.size() - 1))
	# The capital's and the foundry's second line prints only where it clears every other counter
	# (the names sit above the pieces), and stays where there is room.
	var crossed: Array = []
	var shown := 0
	for st in maps:
		var nodes := _structure_nodes(st)
		StructureNode.layout_names(nodes)
		for n in nodes:
			if n.subtitle() == "" or not n.show_sub:
				continue
			shown += 1
			for o in nodes:
				if o != n and n.sub_rect().intersects(o.counter_rect()):
					crossed.append("%s over a %s" % [n.label, o.kind])
		for n in nodes:
			n.free()
	check(crossed.is_empty(), "a second line never prints across another counter %s" % [crossed])
	check(shown > 0, "a capital or foundry with room keeps its second line (%d shown)" % shown)


func _structure_nodes(st: GameState) -> Array:
	var out: Array = []
	for s in st.structures.values():
		var n := StructureNode.new()
		n.setup(s)
		n.position = MapView.top_center(st.tiles, s["pos"])
		out.append(n)
	return out


## How many pairs of structure names overlap on a map, laid out as the game does (or all on their
## usual line, without the layout).
func _tag_overlaps(st: GameState, use_layout: bool) -> int:
	var font := StructureNode.label_font()   # measured in the font the game draws names with
	var tags: Array = []
	for s in st.structures.values():
		var fs := StructureNode.label_size(s["kind"])
		if fs > 0 and String(s.get("name", "")) != "":
			tags.append({"id": s["id"], "pos": MapView.top_center(st.tiles, s["pos"]), "text": s["name"], "size": fs})
	var drops := StructureNode.layout_labels(tags) if use_layout else {}
	var rects: Array = []
	for t in tags:
		var w := StructureNode.label_width(font, String(t["text"]), int(t["size"]))
		rects.append(StructureNode.label_rect(t["pos"], w, int(t["size"]), float(drops.get(t["id"], 0.0))))
	var n := 0
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if rects[i].intersects(rects[j]):
				n += 1
	return n


func test_story_campaign() -> void:
	section("story campaign missions")
	var c0 := checks
	check(Missions.ORDER.size() == 6 and Missions.ORDER.all(func(id): return Missions.MISSIONS.has(id)), "six missions in order")
	# The raid alert names its speaker: the duty officer in the campaign, Captain Ardent in Skirmish.
	check(String(Missions.PEOPLE["duty"]["name"]).begins_with(Missions.WAVE_SPEAKER) and Missions.WAVE_LINES.all(func(l): return not String(l).contains("\"") and not String(l).contains(": ")),
		"campaign raid alert lines are plain speech, spoken by the duty officer")
	var skr := {"composition": {}}
	var sk_st := GameState.create(2468, "regular")
	sk_st.story.on_wave_launched(sk_st, skr)
	var mr := {"composition": {}}
	var m_st := GameState.create(int(Missions.MISSIONS["live_fire"]["seed"]), Missions.MISSIONS["live_fire"]["difficulty"], Missions.config("live_fire"))
	m_st.story.on_wave_launched(m_st, mr)
	check(skr.get("speaker", "") == "Capt. Ardent" and mr.get("speaker", "") == Missions.WAVE_SPEAKER and Missions.WAVE_LINES.has(mr.get("briefing", "")),
		"each mode's raid alert has its own speaker (%s / %s)" % [skr.get("speaker", ""), mr.get("speaker", "")])
	check(skr.get("kicker", "") == Lore.ACTS[int(skr["act"])]["title"] and mr.get("kicker", "") == "MISSION 1 · LIVE FIRE",
		"the raid alert's kicker is the act in Skirmish and the mission in the campaign (%s / %s)" % [skr.get("kicker", ""), mr.get("kicker", "")])
	var seen_tools := {}
	for i in Missions.ORDER.size():
		var id: String = Missions.ORDER[i]
		var m: Dictionary = Missions.MISSIONS[id]
		check(int(m["num"]) == i + 1 and m["briefing"].length() > 200 and m["summary"] != "", "%s: numbered, briefed and summarized" % id)
		check(Missions.PEOPLE.has(m["speaker"]), "%s: the briefing speaker exists" % id)
		check(not m["goals"].is_empty() and m["reality"].size() >= 2, "%s: goals and reality notes" % id)
		for r in m["reality"]:
			check(r["label"] in Missions.REALITY_COLORS and r["text"] != "" and r["source"] != "", "%s: every reality note is labeled and sourced" % id)
		for ev in m.get("events", []):
			if ev.has("beat"):
				check(Missions.PEOPLE.has(ev["beat"]["speaker"]), "%s: beat speaker %s exists" % [id, ev["beat"]["speaker"]])
			if ev.has("situation"):
				check(Missions.SITUATIONS.has(ev["situation"]), "%s: situation %s exists" % [id, ev["situation"]])
		# The learning curve: each mission adds tools on top of the last.
		var new_tools := 0
		for k in m["build"] + m["units"]:
			if not seen_tools.has(k):
				seen_tools[k] = true
				new_tools += 1
		check(new_tools >= 1 or id == "hold", "%s introduces new tools (%d)" % [id, new_tools])
		var cfg := Missions.config(id)
		var st := GameState.create(int(m["seed"]), m["difficulty"], cfg)
		check(Defs.real and st.threat_west and st.mission["id"] == id, "%s: runs on the Taiwan map with real names" % id)
		for kind in Defs.BUILD_ORDER:
			var allowed: bool = m["build"].has(kind)
			check((st.build_locked_reason(kind) == "") == allowed, "%s: %s is %s" % [id, kind, "available" if allowed else "locked"])
		for t in m.get("techs", []):
			check(st.has_tech(t), "%s: starts with %s" % [id, t])
		check(st.research_check("logistics") != "", "%s: no research in the campaign" % id)
		for s in m.get("start", []):
			var at: Array = s["at"]
			var h := TaiwanMap.cell(int(at[0]), int(at[1]))
			check(st.structure_at(h).get("kind", "") == s["kind"], "%s: starts with a %s" % [id, s["kind"]])
		var r: Array = m["escalation"]
		check(st.escalation() >= int(r[0]) and st.escalation() <= int(r[1]), "%s: escalation starts within its range" % id)
		check(st.waves_total == int(m["overrides"]["waves"]) and st.diff()["carriers"] == 0, "%s: its own raid count, no carriers" % id)
		var turn1_hint: bool = m.get("events", []).any(func(ev): return int(ev.get("turn", 0)) == 1 and ev.has("hint"))
		check(not turn1_hint or not st.story.hints.is_empty(), "%s: the opening hint is queued" % id)
		if m.get("events", []).any(func(ev): return int(ev.get("turn", 0)) == 1 and ev.get("landings", false)):
			check(st.landings.size() == int(m["overrides"]["landings"]), "%s: the amphibious groups sail at once" % id)
			if m.has("landing_targets"):
				var targets: Array = st.landings.values().map(func(lg): return lg["target_name"])
				check(targets.all(func(t): return m["landing_targets"].has(t)), "%s: they head for %s" % [id, ", ".join(m["landing_targets"])])
	check(Defs.structure_name("sam") == "Patriot Battery" and Defs.unit_name("interceptor") == "F-16V Fighters" and Defs.enemy_name("bomber") == "H-6K Bomber", "real-world names in the campaign")
	# Mission 6's landing groups sail on turn 5 for Taoyuan and Chiayi. A raid can destroy one of them first.
	var goal := {"type": "sink_landings", "count": 2}
	var m6 := GameState.create(1606, "regular", Missions.config("hold"))
	for s in m6.structures.values().duplicate():
		if s["kind"] == "city" and s["name"] == "Taoyuan":
			m6._destroy_structure(s, [])
	m6.story.launch_landings(m6)
	var m6_targets: Array = m6.landings.values().map(func(lg): return lg["target_name"])
	check(m6.landings.size() == 2 and not m6_targets.has("Taoyuan") and m6_targets.has("Chiayi"), "Mission 6: with Taoyuan already lost, two groups still sail (for %s)" % ", ".join(m6_targets))
	check(MissionRules.goal_status(m6, goal) == "", "and the goal stays open until they are dealt with")
	var m6b := GameState.create(1606, "regular", Missions.config("hold"))
	m6b.story.launch_landings(m6b)
	var ids: Array = m6b.landings.keys()
	m6b.landings.erase(ids[1])
	check(MissionRules.goal_status(m6b, goal) == "", "if only one group could sail, the goal isn't failed on the spot")
	m6b.story.sunk_landings[ids[0]] = true
	m6b.landings.erase(ids[0])
	check(MissionRules.goal_status(m6b, goal) == "done", "sinking the one that sailed completes it")
	var m6c := GameState.create(1606, "regular", Missions.config("hold"))
	for s in m6c.structures.values().duplicate():
		if s["kind"] == "city":
			m6c._destroy_structure(s, [])
	m6c.story.launch_landings(m6c)
	check(m6c.landings.is_empty() and MissionRules.goal_status(m6c, goal) == "done", "if no group can sail at all, the goal resolves instead of keeping the mission open forever")
	m6b.story.flags["beachhead"] = true
	check(MissionRules.goal_status(m6b, goal) == "failed", "a group that lands still fails it")
	for sid in Missions.SITUATIONS:
		check(Missions.PEOPLE.has(Missions.SITUATIONS[sid]["speaker"]), "campaign situation %s has a speaker" % sid)
	# Mission flow: the situation scheduled for turn 2 of Quarantine comes up and resolves.
	var q := GameState.create(1202, "regular", Missions.config("quarantine"))
	var qb := TestBot.new(5)
	qb.play_turn(q)
	q.end_turn()
	check(q.story.pending == "inspection" and q.story.pending_data()["speaker"] == "cgcmdr", "a scheduled situation comes up on its turn")
	check(q.choose_directive(0) and q.story.pending == "", "choosing resolves it")
	# Goals: a protect goal fails the mission when its site falls.
	var c := GameState.create(1303, "regular", Missions.config("cut_off"))
	var ps := c.structure_of_kind("power")
	c._destroy_structure(ps, [])
	c._check_end([])
	check(c.result == "defeat" and c.result_reason.contains("power station"), "losing the power station fails Cut Off")
	# Saves keep the mission.
	var sv := GameState.create(1404, "regular", Missions.config("missile_night"))
	var bytes := var_to_bytes(sv.to_dict())
	var back := GameState.from_dict(bytes_to_var(bytes))
	check(back != null and back.mission["id"] == "missile_night" and back.story.mission_mode and var_to_bytes(back.to_dict()) == bytes, "a mission saves and loads")
	# Every mission can be won by a reasonable commander.
	for id in Missions.ORDER:
		var won := false
		for sd in [1000, 1037, 1074]:
			var cfg2 := Missions.config(id)
			var g := GameState.create(sd, cfg2["difficulty"], cfg2)
			var b := TestBot.new(sd)
			while g.result == "" and g.turn < 40:
				b.play_turn(g)
				g.end_turn()
			if g.result == "victory":
				won = true
				check(MissionRules.stars(g) >= 1, "%s: a win earns stars" % id)
				break
		check(won, "%s can be won" % id)
	# Mission positions are [column, row] on the Taiwan map.
	check(q.mission_cell([17, 9]) == TaiwanMap.cell(17, 9) and q.mission_cell([17, 9]) != Vector2i(17, 9), "mission positions convert from map columns and rows")
	# Quarantine's KJ-500 works within reach of the Taichung air base.
	var qa := GameState.create(1202, "regular", Missions.config("quarantine"))
	var aew: Dictionary = qa._add_enemy("aew", qa.ai.sector_hexes(qa, qa.main_sector())[0], qa.main_sector())
	var orbit: Dictionary = qa.ai._pick_orbit(qa, aew)
	var od := Hex.distance(orbit["pos"], qa.mission_cell(Missions.MISSIONS["quarantine"]["aew_center"]))
	check(od >= 4 and od <= 7, "Quarantine's KJ-500 orbits within reach of the air base (%d hexes)" % od)
	check(Missions.MISSIONS["quarantine"]["bonus"].any(func(g): return g.get("kinds", []).has("aew")), "any KJ-500 kill earns Quarantine's bonus")
	# A fixed rung turns escalation into raid size; a technology already owned pays research.
	var fx: Dictionary = c.story.effective_effects(c, {"escalation": 6, "supplies": 15})
	check(not fx.has("escalation") and is_equal_approx(float(fx["budget"][0]), 1.12) and int(fx["budget"][1]) == 2 and fx["supplies"] == 15, "on a fixed rung, escalation makes the next raids bigger instead")
	check(c.story.effective_effects(c, {"escalation": -6})["budget"][0] < 1.0, "and de-escalation makes them smaller")
	var sk0 := GameState.create(5, "regular")
	check(sk0.story.effective_effects(sk0, {"escalation": 6}).has("escalation"), "in Skirmish escalation still moves the ladder")
	sk0.techs["guided_missiles"] = true
	var fx2: Dictionary = sk0.story.effective_effects(sk0, {"free_tech": "guided_missiles"})
	check(not fx2.has("free_tech") and int(fx2["rp"]) == int(Defs.TECHS["guided_missiles"]["cost"]), "a technology you already have is paid out in research")
	# The gas never runs out silently in a mission: the grid asks how to ration it first.
	var gas := GameState.create(1505, "regular", Missions.config("crossing"))
	check(gas.energy == int(Missions.MISSIONS["crossing"]["energy"]), "The Crossing starts with its gas reserve")
	gas.story.pending = ""
	gas.turn = 6
	gas.energy = 1
	gas.story._maybe_gas_choice(gas)
	check(gas.story.pending == "blackout", "a mission running out of gas brings the load-shedding decision")
	# The evacuation in The Crossing is for Tainan, on the landing route.
	var ev2c := GameState.create(1505, "regular", Missions.config("crossing"))
	ev2c.story.pending = ""
	ev2c.story._start_situation(ev2c, "evacuation", "Tainan")
	check(ev2c.story.situation_ctx.get("city", "") == "Tainan", "a scripted evacuation names its city")
	var sk := GameState.create(5, "regular")
	check(not Defs.real and Defs.structure_name("sam") == "Longbow SAM Site", "Skirmish keeps the fictional names")
	print("    %d checks" % (checks - c0))


func test_palette() -> void:
	section("palette")
	check(Palette.COBALT == Color("#2A5BFF") and Palette.POSTER_WHITE == Color("#F4EEDC") and Palette.SIGNAL_RED == Color("#E8352E"), "core colours match the spec")
	check(Palette.CRIMSON == Color("#9E1B2A") and Palette.NIGHT_NAVY == Color("#0B1430"), "shade and ground colours match the spec")
	check(Palette.MEDAL_GOLD == Color("#F5C84C") and Palette.NEON_PINK == Color("#FF66BF") and Palette.AMBER == Color("#FFB340"), "accents match the spec")
	check(Palette.TEAL == Color("#4FD1C4") and Palette.STEEL_SILVER == Color("#B9C6DB"), "intel teal and Hesperian silver match the spec")
	check(Palette.RAMP == [Color("#E23A3A"), Color("#F08A2B"), Color("#F5D44A"), Color("#4FCB8E"), Color("#38B6E0"), Color("#6A5CE6")], "the ramp has the six spec colours in order")
	# The table: the board's inks, the pieces' materials and the console's surfaces (spec, Command Table).
	var P: GDScript = load("res://Scripts/core/Palette.gd")
	var pc: Dictionary = P.get_script_constant_map()
	var want := {"SEA_NW": "#10204C", "SEA_SE": "#0A1636", "SHELF_OUTER": "#0F2152", "SHELF_INNER": "#152F68", "RIM_OUTER": "#3A58A2",
		"RIM_INNER": "#5174C4", "SOUNDING": "#8EA9F0", "SWELL": "#B6C6F2", "BONE": "#ECE6D6", "EARTH_EDGE": "#1E2A23", "SHADOW_INK": "#01030A",
		"COBALT_TILE": "#2450E6", "METAL_TOP": "#1C2544", "METAL_FOOT": "#10172D", "SEAM": "#060A17", "KEY_TOP": "#2E375A", "KEY_FOOT": "#1D243F",
		"KEY_COBALT_TOP": "#2F5CF0", "KEY_COBALT_FOOT": "#1E44D2", "LAMP_RED": "#CC281C", "PAPER_TOP": "#ECE5D2", "PAPER_FOOT": "#DDD4BD"}
	for k in want:
		check(pc.get(k) == Color(want[k]), "%s is %s" % [k, want[k]])
	var inks: Dictionary = pc.get("INKS", {})
	for k in {"beach": "#958B70", "plains": "#4C6B58", "forest": "#3F5E4C", "hills": "#646F5B", "mountain": "#797B73", "town": "#596161", "mainland": "#5E5A50"}.keys():
		check(inks.get(k) == Color({"beach": "#958B70", "plains": "#4C6B58", "forest": "#3F5E4C", "hills": "#646F5B", "mountain": "#797B73", "town": "#596161", "mainland": "#5E5A50"}[k]), "the %s ink matches the spec" % k)
	var mats: Dictionary = pc.get("MATERIALS", {})
	var faces := {"military": "#2450E6", "civil": "#ECE6D6", "capital": "#F5C84C", "foundry": "#C93A88", "friendly": "#2450E6", "hostile": "#D93228", "chit": "#FFB340", "back": "#7C8394"}
	for k in faces:
		var m: Dictionary = mats.get(k, {})
		check(m.get("face") == Color(faces[k]) and m.has("ink"), "the %s face is %s" % [k, faces[k]])
		if m.has("face") and m.has("ink"):
			check(Palette.contrast(m["ink"], m["face"]) >= 4.5, "a glyph reads on the %s face (%.2f:1)" % [k, Palette.contrast(m["ink"], m["face"])])
			check(P.has_method("edge_of") and P.call("edge_of", m["face"]) == (m["face"] as Color).darkened(0.5), "the %s edge is its face darkened by half" % k)
	check(pc.has("LAMP_RED") and Palette.contrast(Palette.POSTER_WHITE, pc.get("LAMP_RED", Color.WHITE)) >= 4.5, "lamp text reads on the lamp")
	for t in Defs.TERRAIN:
		var ink = pc.get("SEA_SE") if t == "deep" else (pc.get("SHELF_INNER") if t == "shallow" else inks.get(t))
		check(ink != null and Defs.TERRAIN[t]["color"] == ink, "the %s terrain is printed in its ink" % t)
		if not Defs.TERRAIN[t]["water"]:
			check(pc.has("EARTH_EDGE") and Defs.TERRAIN[t].get("side") == pc.get("EARTH_EDGE"), "the %s terrain's edge is the island's earth" % t)
	for name in ["TONES", "OUTLINE", "SHADOW", "SHADOW_ALPHA", "SEA_LIT", "SEA", "SEA_DEEP", "ULTRAMARINE"]:
		check(not pc.has(name), "the round-2 constant %s is gone" % name)
	check(Defs.PLAYER_COLOR == Palette.COBALT and Defs.ENEMY_COLOR == Palette.SIGNAL_RED and Defs.GOLD == Palette.MEDAL_GOLD and Defs.INTEL == Palette.TEAL, "Defs refers to the palette")
	check(absf(Palette.contrast(Color.WHITE, Color.BLACK) - 21.0) < 0.05, "contrast of white on black is 21")
	check(Palette.contrast(Palette.POSTER_WHITE, Palette.COBALT_FILL) >= 4.5 and Palette.contrast(Palette.POSTER_WHITE, Palette.ALERT_FILL) >= 4.5, "filled buttons and alert bands are readable")
	for c in [Palette.COBALT, Palette.SIGNAL_RED, Palette.TEAL, Palette.STEEL_SILVER, Palette.MEDAL_GOLD, Palette.NEON_PINK, Palette.AMBER, Palette.GOOD]:
		check(Palette.contrast(Palette.on_dark(c), Palette.NIGHT_NAVY) >= 4.5, "on_dark makes %s readable on navy" % c.to_html(false))
		check(Palette.contrast(Palette.on_paper(c), Palette.PAPER) >= 4.5, "on_paper makes %s readable on paper" % c.to_html(false))
		check(absf(wrapf(Palette.on_paper(c).h - c.h, -0.5, 0.5)) < 0.03 or c.s < 0.15, "on_paper keeps the hue of %s" % c.to_html(false))
	check(Palette.ramp_at(0.0) == Palette.RAMP[0] and Palette.ramp_at(1.0) == Palette.RAMP[5] and Palette.ramp_at(2.0) == Palette.RAMP[5], "the ramp's ends")
	check(Palette.bb(Palette.MEDAL_GOLD, "x") == "[color=#f5c84c]x[/color]", "bb() writes a colour tag")
	for kind in ["protan", "deutan", "tritan"]:
		var a := _cvd(Palette.COBALT, kind)
		var b := _cvd(Palette.SIGNAL_RED, kind)
		check(Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() >= 0.35, "player and attacker stay apart for %s vision" % kind)
		var fa := _cvd(mats.get("friendly", {}).get("face", Color.BLACK), kind)
		var fb := _cvd(mats.get("hostile", {}).get("face", Color.BLACK), kind)
		check(Vector3(fa.r - fb.r, fa.g - fb.g, fa.b - fb.b).length() >= 0.35, "friendly and hostile tiles stay apart for %s vision" % kind)


## Simulated colour vision deficiency (Machado, Oliveira and Fernandes 2009, severity 1.0), applied
## in linear RGB.
func test_faction_colours() -> void:
	section("faction colours")
	var pc: Dictionary = load("res://Scripts/core/Palette.gd").get_script_constant_map()
	var roles: Array = pc.values().filter(func(v): return v is Color)
	check(Lore.FACTIONS["tessera"]["color"] == Palette.COBALT and Missions.FACTIONS["roc"]["color"] == Palette.COBALT, "Tessera and Taiwan wear cobalt")
	check(Lore.FACTIONS["celestine"]["color"] == Palette.SIGNAL_RED and Missions.FACTIONS["prc"]["color"] == Palette.SIGNAL_RED, "the Commonwealth and the PRC wear signal red")
	check(Lore.FACTIONS["hesperia"]["color"] == Palette.STEEL_SILVER and Missions.FACTIONS["us"]["color"] == Palette.STEEL_SILVER, "Hesperia and the US wear steel silver")
	check(Missions.FACTIONS["civil"]["color"] == Palette.MEDAL_GOLD and Lore.FACTIONS["tlw"]["color"] == Palette.MEDAL_GOLD, "civilians and TLW wear gold")
	# The keys that stay as they are move into the palette unchanged; Japan shares the Harmony Grid's pink.
	check(pc.get("SEA_GREEN") == Color(0.45, 0.9, 0.6) and Lore.FACTIONS["littoral"]["color"] == pc.get("SEA_GREEN"), "the Littoral Compact keeps its sea green, now from the palette")
	check(pc.get("FACTION_PINK") == Color(1.0, 0.45, 0.75) and Lore.FACTIONS["harmony"]["color"] == pc.get("FACTION_PINK") and Missions.FACTIONS["japan"]["color"] == pc.get("FACTION_PINK"), "the Harmony Grid and Japan share one pink from the palette")
	check(pc.get("LIME") == Color(0.75, 1.0, 0.45) and Lore.FACTIONS["null"]["color"] == pc.get("LIME"), "the Null Collective keeps its lime, now from the palette")
	check(pc.get("HALBERD_GREY") == Color(0.7, 0.75, 0.85) and Lore.FACTIONS["halberd"]["color"] == pc.get("HALBERD_GREY"), "Halberd keeps its grey, now from the palette")
	var keys := ["tessera", "celestine", "hesperia", "littoral"]
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			check(Lore.FACTIONS[keys[i]]["color"] != Lore.FACTIONS[keys[j]]["color"], "%s and %s have different key colours" % [keys[i], keys[j]])
	for table in [Lore.FACTIONS, Missions.FACTIONS]:
		for fid in table:
			var c: Color = table[fid]["color"]
			check(roles.has(c), "the key colour of %s comes from the palette" % fid)
			check(Palette.contrast(c, Palette.NIGHT_NAVY) >= 3.0, "the key colour of %s reads on night navy (%.2f:1)" % [fid, Palette.contrast(c, Palette.NIGHT_NAVY)])
			check(c != Palette.COBALT or fid in ["tessera", "roc"], "only the player wears cobalt, not %s" % fid)
	check(Defs.INTEL == Palette.TEAL, "intel is teal")
	# Escalation rungs, message kinds, structure names and real-world labels take palette roles; none borrows the player's blue.
	for i in Defs.ESCALATION.size():
		var c: Color = Defs.ESCALATION[i]["color"]
		check(roles.has(c) and c != Palette.COBALT, "the %s rung takes a palette role other than cobalt" % Defs.ESCALATION[i]["name"])
		check(Palette.contrast(c, Palette.NIGHT_NAVY) >= 3.0, "the %s rung reads on night navy" % Defs.ESCALATION[i]["name"])
		for j in range(i + 1, Defs.ESCALATION.size()):
			check(c != Defs.ESCALATION[j]["color"], "escalation rungs %d and %d differ" % [i, j])
	for kind in ["good", "bad", "warn", "intel", "intercept"]:
		check(roles.has(UITheme.kind_color(kind)), "the %s message kind takes a palette role" % kind)
	var sn := StructureNode.new()
	for k in ["capital", "city", "radar"]:
		sn.kind = k
		check(roles.has(Color(sn.name_color(), 1.0)), "the name of a %s takes a palette role" % k)
	sn.free()
	var reality: Dictionary = load("res://Scripts/core/Missions.gd").get_script_constant_map().get("REALITY_COLORS", {})
	check(reality.size() == 4 and reality.get("Assessment") == Palette.TEAL and reality.values().all(func(v): return roles.has(v)), "real-world labels take palette roles, and assessments are intel teal")
	# No script keeps the old blues of intel, research, Hesperia, the interceptor stock or the gray zone, or a copy of the lime.
	var offenders: Array = []
	for path in _gd_sources("res://Scripts"):
		if path.get_file() == "Palette.gd":
			continue
		var src := FileAccess.get_file_as_string(path)
		for old in ["Color(0.6, 0.75, 1.0", "Color(0.55, 0.68, 1.0", "Color(0.7, 0.88, 1.0", "Color(0.55, 0.75, 1.0", "Color(0.75, 1.0, 0.45"]:
			if src.contains(old):
				offenders.append("%s: %s)" % [path.get_file(), old])
	check(offenders.is_empty(), "no script keeps an old blue or a copied faction colour: %s" % ", ".join(offenders))


func test_palette_single_source() -> void:
	section("one source for role colours")
	var banned := ["4fd1c4", "4fd1c5", "ff595e", "ffd166", "ff66bf", "ffb340", "2a5bff", "e8352e", "f5c84c", "f4eedc", "0b1430"]
	var paths := _gd_sources("res://Scripts")
	paths.append_array(_gd_sources("res://tools"))
	for path in paths:
		if path.get_file() == "Palette.gd":
			continue
		var src := FileAccess.get_file_as_string(path)
		var low := src.to_lower()
		var found: Array = []
		if src.contains("[color=#"):
			found.append("[color=#")
		for h in banned:
			if low.contains(h):
				found.append(h)
		if src.contains("Color(0.31, 0.82, 0.77"):
			found.append("Color(0.31, 0.82, 0.77")
		check(found.is_empty(), "%s takes its role colours from the palette (found %s)" % [path.trim_prefix("res://"), ", ".join(found)])
		# Texts held in constants name a role instead: [color={gold}], filled from Palette.tags().
		var named := RegEx.create_from_string("\\[color=\\{(\\w+)\\}\\]")
		for m in named.search_all(src):
			check(Palette.tags().has(m.get_string(1)), "%s names a palette role that exists: {%s}" % [path.get_file(), m.get_string(1)])
	var hx := Palette.hexes()
	var dark := Palette.tags()
	var paper := Palette.tags(true)
	check(hx.size() == Palette.NAMED.size() and dark.size() == Palette.NAMED.size() and paper.size() == Palette.NAMED.size(), "every named role has a hex and a readable tag colour")
	for k in Palette.NAMED:
		var q := Color(hx[k])
		var c: Color = Palette.NAMED[k]
		var off := maxf(absf(q.r - c.r), maxf(absf(q.g - c.g), absf(q.b - c.b)))
		check(String(hx[k]).length() == 7 and hx[k] == String(hx[k]).to_upper() and off <= 0.5 / 255.0 + 0.00001, "hexes() quotes %s to the nearest 8-bit value" % k)
		check(Palette.contrast(Color(dark[k]), Palette.NIGHT_NAVY) >= 4.5 and Palette.contrast(Color(paper[k]), Palette.PAPER) >= 4.5, "tags() gives %s readable on navy and on paper" % k)
	for s in ArtSlots.all():
		check(not String(s["brief"]).contains("{"), "%s: the brief's colour names are filled in" % s["id"])


func test_fonts() -> void:
	section("fonts")
	UITheme.init()
	var ui: Script = load("res://Scripts/ui/UITheme.gd")
	var fonts := {}
	for k in ["regular", "semibold", "bold", "heading", "heading_italic", "label", "numbers"]:
		fonts[k] = ui.get("font_" + k)
	for k in fonts:
		check(fonts[k] is Font, "the %s font is loaded" % k)
	check(fonts["regular"] is Font and String((fonts["regular"] as Font).get_font_name()).begins_with("Barlow"), "body text is set in Barlow")
	check(fonts["label"] is Font and String((fonts["label"] as Font).get_font_name()).contains("Condensed"), "map labels are set in Barlow Condensed")
	# Every character any script can show is in each main font or its fallbacks.
	var chars := {}
	for path in _gd_sources("res://Scripts"):
		for ch in FileAccess.get_file_as_string(path):
			if ch.unicode_at(0) > 127:
				chars[ch] = true
	for k in ["regular", "label", "heading"]:
		if not fonts[k] is Font:
			continue
		var missing: Array = []
		for ch in chars:
			if not (fonts[k] as Font).has_char(ch.unicode_at(0)):
				missing.append("%s (U+%04X)" % [ch, ch.unicode_at(0)])
		check(missing.is_empty(), "the %s font and its fallbacks have every character the scripts use (missing %s)" % [k, ", ".join(missing)])
	# The installer's notices name every typeface the game ships, with its licence.
	var out := ProjectSettings.globalize_path("user://test_notices.txt")
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://installer/windows/notices.gd", "--", out]
	for f in ["OFL.txt", "OFL-Barlow.txt", "OFL-NotoSansSymbols2.txt"]:
		args.append(ProjectSettings.globalize_path("res://Assets/fonts/" + f))
	OS.execute(OS.get_executable_path(), args)
	var notices := FileAccess.get_file_as_string(out)
	check(notices.contains("Chakra Petch") and notices.contains("Barlow") and notices.contains("Noto Sans Symbols 2") and notices.count("SIL OPEN FONT LICENSE") >= 3, "the notices name all three typefaces with their licences")
	DirAccess.remove_absolute(out)


func test_glyphs() -> void:
	section("glyphs")
	for mode in Glyphs.KINDS:
		for kind in Glyphs.KINDS[mode]:
			var b := CanvasBatcher.new()
			Glyphs.draw(b, mode, kind, Vector2(100, 100), 48.0, Color.WHITE)
			check(b.vertex_count() > 0, "the %s %s glyph draws something" % [mode, kind])
			check(Rect2(76, 76, 48, 48).grow(1.5).encloses(b.bounds()), "the %s %s glyph stays in its box (%s)" % [mode, kind, b.bounds()])
	check(Glyphs.has("structure", "flak") and not Glyphs.has("structure", "nope") and not Glyphs.has("nope", "flak"), "has() knows the kinds")
	for k in Defs.STRUCTURES:
		check(Glyphs.has("structure", k), "the %s site has a glyph" % k)
	for k in Defs.UNITS:
		check(Glyphs.has("unit", k), "the %s unit has a glyph" % k)
	for k in Defs.ENEMIES:
		check(Glyphs.has("enemy", k), "the %s enemy has a glyph" % k)
	check(CanvasBatcher.new().bounds() == Rect2(), "an empty batch has no bounds")
	# A supplied glyph replaces the drawn one.
	var dir := OS.get_user_data_dir().path_join("test_glyph_art")
	_rm_tree(dir)
	_art_png(dir, "icons/structures/flak", Vector2i(128, 128), Rect2i(16, 16, 96, 96), Color.WHITE)
	var keep_dirs: Array = Art.extra_dirs
	var keep_std := Art.standard_dirs
	Art.extra_dirs = [dir]
	Art.standard_dirs = false
	Art.rescan()
	check(Glyphs.art_key("structure", "flak") == "icons/structures/flak", "a supplied glyph is found")
	check(Glyphs.art_key("structure", "radar") == "", "a kind without a supplied glyph has none")
	_rm_tree(dir)
	Art.extra_dirs = keep_dirs
	Art.standard_dirs = keep_std
	Art.rescan()
	check(Glyphs.art_key("structure", "flak") == "", "once it is removed the drawn glyph returns")


func test_pieces() -> void:
	section("pieces")
	check(Pieces.COUNTER == 0.58 and Pieces.CAPITAL == 0.65 and Pieces.FOUNDRY == 0.6 and Pieces.DISC == 0.36, "site and unit sizes match the spec")
	check(Pieces.DIAMOND_LARGE == 0.43 and Pieces.DIAMOND_SMALL == 0.28 and Pieces.CIVIL == 0.25 and absf(Pieces.HEX_W - 58.89) < 0.01, "hostile and civilian sizes match the spec")
	check(absf(Pieces.edge(46.0) - 3.91) < 0.01 and Pieces.edge(10.0) == 1.2, "a tile's edge is 8.5 % of its span, at least 1.2")
	# The foundry's counter prints the foundry's glyph however its site is named (a city), so the
	# panel's tray and the board show the same piece.
	var fa := CanvasBatcher.new()
	var fb := CanvasBatcher.new()
	Pieces.counter(fa, Vector2(50, 50), 40.0, "foundry", "city", PackedStringArray(["80", "+11"]), 0.0, true)
	Pieces.counter(fb, Vector2(50, 50), 40.0, "foundry", "foundry", PackedStringArray(["80", "+11"]), 0.0, true)
	check(fa._pts == fb._pts, "the foundry's counter prints the foundry glyph, not the city's")
	for span in [12.0, 120.0]:
		var c := Vector2(200, 200)
		var b0 := CanvasBatcher.new()
		Pieces.tile(b0, Pieces.Shape.SQUARE, c, span, Palette.COBALT_TILE)
		var r0 := b0.bounds()
		check(r0.position.x >= c.x - span / 2 - 1 and r0.position.y >= c.y - span / 2 - 1, "nothing of a %d tile falls toward the lamp (%s)" % [span, r0])
		check(r0.end.x - (c.x + span / 2) <= span * 0.2 and r0.end.y - (c.y + span / 2) <= span * 0.3, "a %d tile's edge and shadow scale with it (%s)" % [span, r0])
		var b6 := CanvasBatcher.new()
		Pieces.tile(b6, Pieces.Shape.SQUARE, c, span, Palette.COBALT_TILE, 6.0)
		check(absf(b6.bounds().position.y - (r0.position.y - 6.0)) < 0.01, "a lifted %d tile rises 6" % span)
	check(Pieces.pip_count(30, 30) == 5 and Pieces.pip_count(29, 30) == 5 and Pieces.pip_count(1, 30) == 1 and Pieces.pip_count(0, 30) == 0, "health shows as up to five pips")
	check(Pieces.pip_color(18, 30) == Palette.BONE and Pieces.pip_color(17, 30) == Palette.AMBER and Pieces.pip_color(9, 30) == Palette.AMBER and Pieces.pip_color(8, 30) == Palette.SIGNAL_RED, "pips turn amber below 60 % and red below 30 %")
	var civil := ["city", "power", "cable", "harbor", "lab", "bunker"]
	for k in Defs.STRUCTURES:
		var want := "capital" if k == "capital" else ("civil" if civil.has(k) else "military")
		check(Pieces.material_for(k) == want, "the %s counter is %s" % [k, want])
	check(Pieces.material_for("city", true) == "foundry", "the foundry city is magenta")
	var g1 := Pieces.grain_texture()
	check(g1 != null and g1 == Pieces.grain_texture(), "the grain texture is made once")
	if g1 != null:
		var img := g1.get_image()
		var light := false
		var dark := false
		for y in img.get_height():
			for x in img.get_width():
				var px := img.get_pixel(x, y)
				if px.a > 0.0:
					light = light or px.r > 0.5
					dark = dark or px.r < 0.5
		check(light and dark, "the grain has light and dark specks")


func test_site_counters() -> void:
	section("site counters")
	check(StructureNode.counter_numbers("flak") == PackedStringArray(["40", "R1"]), "a flak counter reads 40 · R1 (%s)" % [StructureNode.counter_numbers("flak")])
	check(StructureNode.counter_numbers("radar") == PackedStringArray(["30", "R4"]), "a radar counter reads 30 · R4 (its vision)")
	check(StructureNode.counter_numbers("city") == PackedStringArray(["80", "+5"]), "a city counter reads 80 · +5 (its yield)")
	check(StructureNode.counter_numbers("capital") == PackedStringArray(["150", "+12"]), "the capital's counter reads 150 · +12")
	for k in Defs.STRUCTURES:
		var nums := StructureNode.counter_numbers(k)
		check(nums.size() == 2 and nums[0] != "" and nums[1] != "", "the %s counter has both numbers" % k)
	check(StructureNode.marker_for(10, 40, false, false) == "damaged", "a site below 60 % health is marked damaged")
	check(StructureNode.marker_for(10, 40, true, false) == "setup", "setting up outranks damage")
	check(StructureNode.marker_for(40, 40, true, true) == "empty", "running out of interceptors outranks everything")
	check(StructureNode.marker_for(40, 40, false, false) == "", "a healthy site carries no marker")
	check(StructureNode.LIFT == 6.0, "a selected counter lifts 6")
	var n := StructureNode.new()
	n.setup({"id": 1, "kind": "capital", "name": "Lumen", "hp": 150, "max_hp": 150, "pos": Vector2i(3, 3)})
	check(absf(n.span() - Pieces.HEX_W * 0.65) < 0.001, "the capital's counter is 0.65 of a hex wide")
	var props: Array = n.get_property_list().map(func(p): return String(p["name"]))
	check(not props.has("_signs") and not props.has("hidden_signs"), "sites carry no shop signs")
	n.free()
	var f := StructureNode.new()
	f.setup({"id": 2, "kind": "city", "name": "Silica Point", "hp": 80, "max_hp": 80, "pos": Vector2i(4, 4), "foundry": true})
	check(absf(f.span() - Pieces.HEX_W * 0.6) < 0.001, "the foundry's counter is 0.6 of a hex wide")
	f.free()


## A save from 1.4.0 with a ruin and a damaged site still builds the board and its counters.
## A counter prints its site's own figures, as the site's panel gives them: strength, then its yield
## or its reach with terrain and research counted.
func test_counter_numbers() -> void:
	section("counter numbers")
	var st := GameState.create(4242, "veteran")
	var foundry := {}
	var radar := {}
	for s in st.structures.values():
		if s.get("foundry", false):
			foundry = s
		elif s["kind"] == "radar" and radar.is_empty():
			radar = s
	check(not foundry.is_empty() and st.counter_numbers(foundry)[1] == "+%d" % (int(Defs.STRUCTURES["city"]["income"]) + st.story.foundry_income(st)),
		"the foundry prints its whole yield, as its panel does (%s)" % [st.counter_numbers(foundry) if not foundry.is_empty() else []])
	check(st.counter_numbers(st.capital())[0] == str(st.capital()["max_hp"]), "the strength is the site's own")
	if radar.is_empty():
		radar = st._add_structure("radar", _free_land(st))
	var before: String = st.counter_numbers(radar)[1]
	st.techs["improved_radar"] = true
	check(st.counter_numbers(radar)[1] == "R%d" % st.s_vision(radar) and st.counter_numbers(radar)[1] != before, "a radar's reach grows with research (%s, then %s)" % [before, st.counter_numbers(radar)[1]])
	var air := st._add_structure("airbase", _free_land(st))
	var battery := st._add_structure("missile", _free_land(st))
	var lab := st._add_structure("lab", _free_land(st))
	check(st.counter_numbers(air)[1] == "R%d" % Defs.AIR_STRIKE_RANGE and st.counter_numbers(battery)[1] == "R%d" % Defs.MISSILE_RANGE,
		"an airbase and a missile battery print how far they strike (%s, %s)" % [st.counter_numbers(air), st.counter_numbers(battery)])
	check(st.counter_numbers(lab)[1] == "+%d" % int(Defs.STRUCTURES["lab"]["rp"]), "a lab prints its research (%s)" % [st.counter_numbers(lab)])


## A land hex with nothing on it.
static func _free_land(st: GameState) -> Vector2i:
	for h in st.tiles:
		if st.is_land(h) and not Defs.TERRAIN[st.terrain(h)].get("foreign", false) and st.structure_at(h).is_empty():
			return h
	return Hex.INVALID


func test_saved_board() -> void:
	section("saved board")
	var st := GameState.create(901, "regular", {"map": "taiwan"})
	var victim: Dictionary = {}
	var hurt: Dictionary = {}
	for s in st.structures.values():
		if s["kind"] != "capital" and victim.is_empty():
			victim = s
		elif s["kind"] != "capital" and hurt.is_empty():
			hurt = s
	st.ruins[victim["pos"]] = victim["kind"]
	st.structures.erase(victim["id"])
	hurt["hp"] = int(hurt["max_hp"] * 0.4)
	var mv := MapView.new()
	mv.setup(st.tiles, st.cells, st.env)
	mv.set_ruins(st.ruins)
	mv._c = CanvasBatcher.new()
	mv._paint()
	check(mv._c.vertex_count() > 1000, "the board with a ruin still draws (%d vertices)" % mv._c.vertex_count())
	mv._c = null
	mv.free()
	var nodes := _structure_nodes(st)
	var damaged := 0
	for nd in nodes:
		var s: Dictionary = st.structures[nd.id]
		nd.marker = StructureNode.marker_for(s["hp"], s["max_hp"], s.get("redeploying", false), false)
		if nd.marker == "damaged":
			damaged += 1
	check(damaged == 1, "the damaged site carries its marker (%d)" % damaged)
	for nd in nodes:
		nd.free()


func test_tokens() -> void:
	section("tokens")
	var dr := AircraftNode.new()
	dr.setup({"id": 1, "kind": "drone", "hp": 10, "max_hp": 10})
	var bm := AircraftNode.new()
	bm.setup({"id": 2, "kind": "bomber", "hp": 48, "max_hp": 48})
	check(absf(dr.span() - Pieces.HEX_W * Pieces.DIAMOND_SMALL) < 0.001 and absf(bm.span() - Pieces.HEX_W * Pieces.DIAMOND_LARGE) < 0.001, "drones are small diamonds, bombers large")
	var ordered := true
	for k1 in Defs.ENEMIES:
		check(AircraftNode.leader_length(k1) > 0.0, "the %s leader has a length" % k1)
		for k2 in Defs.ENEMIES:
			if float(Defs.ENEMIES[k1]["speed"]) < float(Defs.ENEMIES[k2]["speed"]) and AircraftNode.leader_length(k1) >= AircraftNode.leader_length(k2):
				ordered = false
	check(ordered, "the faster aircraft has the longer speed leader")
	for i in 6:
		bm.fly_to(Vector2(30.0 * (i + 1), 0.0), 0.0)
	check(bm.history.size() == 5, "an aircraft keeps its last five positions (%d)" % bm.history.size())
	dr.free()
	bm.free()
	var fx := Effects.new()
	fx.mark_splash(Vector2(5, 5))
	for i in 100:
		fx._process(0.1)
	check(fx.marks().size() == 1, "a splash mark stays through the turn")
	fx.clear_marks()
	check(fx.marks().is_empty(), "clear_marks() removes it")
	fx.free()
	check(not ResourceLoader.exists("res://Scripts/view/DecalLayer.gd"), "the ground decals are gone")
	var cn := CarrierNode.new()
	cn.setup({"id": 1, "hp": 10, "max_hp": 10})
	var edge := Palette.edge_of(Palette.MATERIALS["hostile"]["face"])
	var seen := CanvasBatcher.new()
	cn.draw_into(seen)
	check(seen._cols.has(edge), "a carrier in sight is a hostile tile")
	cn.ghost = true
	cn.seen_ago = 2
	var ghost := CanvasBatcher.new()
	cn.draw_into(ghost)
	check(ghost.vertex_count() > 0 and not ghost._cols.has(edge) and not ghost._cols.has(edge.darkened(0.35)), "a carrier at its last-seen position is printed, not a tile")
	cn.free()


## Sixty hostile tokens at once stay cheap to draw. Each aircraft records its token once into its
## own mesh, so the budget guards the geometry the renderer draws every frame (about 800 vertices
## a token; a bomber's is about 760).
func test_token_cost() -> void:
	section("token cost")
	var b := CanvasBatcher.new()
	for i in 60:
		Pieces.token(b, Vector2(i * 40, 0), Pieces.HEX_W * Pieces.DIAMOND_LARGE, "hostile", "enemy", "bomber", PI)
	check(b.vertex_count() < 48000, "60 hostile tokens stay within the vertex budget (%d)" % b.vertex_count())


## The board: the lamp over it, dimmed by the mission's hour, and its printed layers.
func test_board() -> void:
	section("board")
	var consts: Dictionary = load("res://Scripts/view/MapView.gd").get_script_constant_map()
	check(consts.get("SOUNDINGS", []) == [1.9, 2.6] and consts.get("SHELF_EDGE", 0.0) == 2.0 and consts.get("ISLAND_EDGE", 0.0) == 5.0, "the soundings and the layers' edges are set")
	check(MapView.dark_for_date("") == 0.0 and MapView.dark_for_date("Day 41") == 0.0, "no time of day, no night")
	check(MapView.dark_for_date("Day 6 · 02:05") == 0.25 and MapView.dark_for_date("Day 13 · 23:00") == 0.25 and MapView.dark_for_date("Day 4 · 21:15") == 0.25, "full night dims the lamp by a quarter")
	check(MapView.dark_for_date("Day 0 · 04:40") == 0.0 and MapView.dark_for_date("Day 2 · 06:10") == 0.0, "dawn and morning are lit")
	check(MapView.dark_for_date("Day 0 · 03:51 to 04:40") > 0.0, "the first time in a range sets the hour")
	check(MapView.dark_for_date("25:99") == 0.0 and MapView.dark_for_date("Day 1 · 7:3") == 0.0, "an invalid time is no time")
	check(absf(MapView.dark_for_date("20:15") - 0.125) < 0.005, "dusk dims the lamp by degrees")
	var old_dark := MapView.dark
	var old_tint := MapView.tint
	MapView.tint = Color(1, 1, 1)
	MapView.dark = 0.0
	var same := MapView.lamp(Palette.SEA_SE) == Palette.SEA_SE
	for k in Palette.INKS:
		same = same and MapView.lamp(Palette.INKS[k]) == Palette.INKS[k]
	check(same, "by day the lamp prints every ink as it is")
	MapView.dark = 0.25
	var darker := true
	for k in Palette.INKS:
		darker = darker and Palette.luminance(MapView.lamp(Palette.INKS[k])) < Palette.luminance(Palette.INKS[k])
	check(darker, "at night every ink prints darker")
	check(Palette.contrast(Palette.BONE, MapView.lamp(Palette.SEA_SE)) >= 4.5, "bone names keep 4.5:1 on the sea at full night")
	# The board's printed names, measured as they are drawn (their ink and alpha through the lamp, on
	# their keyline), on every ground they can sit on, at full night and by day.
	var grounds: Array = [Palette.SEA_NW, Palette.SEA_SE, Palette.SHELF_OUTER, Palette.SHELF_INNER]
	grounds.append_array(Palette.INKS.values())
	var faint: Array = []
	for d in [0.25, 0.0]:
		MapView.dark = d
		for kind in ["sea", "mainland", "mainland_city", "island", "line"]:
			var style := MapView.label_style(kind)
			var worst := 99.0
			for g in grounds:
				var under := MapView.lamp(g)
				var key: Color = MapView.lamp(style["keyline"])
				var halo := under.lerp(Color(key, 1.0), key.a)
				var ink: Color = MapView.lamp(style["col"])
				worst = minf(worst, Palette.contrast(halo.lerp(Color(ink, 1.0), ink.a), halo))
			if worst < 4.5:
				faint.append("%s %.2f%s" % [kind, worst, " at night" if d > 0.0 else " by day"])
	check(faint.is_empty(), "the board's printed names read at 4.5:1, as drawn (%s)" % ", ".join(faint))
	var st := GameState.create(901, "regular", {"map": "taiwan"})
	var mv := MapView.new()
	mv.setup(st.tiles, st.cells, st.env)
	mv._c = CanvasBatcher.new()
	mv._paint()
	var textured := mv._c.texture != null
	for pt in mv._c._passthrough:
		textured = textured or not String(pt[1]).begins_with("draw_string")
	check(not textured, "the board draws no plug-in tiles")
	check(mv._c.vertex_count() > 2000, "the board is printed (%d vertices)" % mv._c.vertex_count())
	mv._c = null
	mv.free()
	MapView.dark = old_dark
	MapView.tint = old_tint


## The sheets over the board: smoked-glass fog, the weather printed on acetate, and the ambient
## layer's civilian traffic, lights and the raid forecast's estimate.
func test_sheets() -> void:
	section("sheets")
	var fog: Dictionary = load("res://Scripts/view/FogView.gd").get_script_constant_map()
	check(fog.get("UNSEEN", 0.0) > fog.get("REMEMBERED", 0.0) and fog.get("REMEMBERED", 0.0) > 0.0, "unseen hexes are fogged deeper than remembered ones")
	var want := {"clear": "", "overcast": "tint", "haze": "tint", "rain": "hatch", "fog": "stipple", "storm": "storm"}
	for w in EnvGen.WEATHER:
		check(want.has(w) and WeatherLayer.pattern(w) == want[w], "%s weather prints as %s" % [w, want.get(w, "?")])
	var amb := AmbientLayer.new()
	check(not amb.has_method("draw_boat"), "civilian traffic is drawn as tokens, not boats")
	amb.free()
	check(AmbientLayer.estimate_angle("south-east") == PI / 4 and AmbientLayer.estimate_angle("north") == -PI / 2 and AmbientLayer.estimate_angle("West") == PI, "an approach sector points the estimate")
	check(AmbientLayer.estimate_angle("unknown vector") == INF and AmbientLayer.estimate_angle("") == INF, "no sector, no estimate")
	var st := GameState.create(901, "regular", {"map": "taiwan"})
	var fogged: Array = []
	for s2 in st.structures.values():
		if not st.visible_hexes.has(s2["pos"]):
			fogged.append(s2["name"])
	check(fogged.is_empty(), "no piece of the player's sits under fog (%s)" % ", ".join(fogged))


## The console: text on every surface keeps its contrast against the surface's lightest point,
## buttons are keycaps, headings are never cobalt text, and chips count up unless animations are off.
func test_theme_contrast() -> void:
	section("console")
	UITheme.init()
	check(Palette.contrast(UITheme.TEXT, ConsoleStyle.lightest("module")) >= 4.5, "text reads on a module")
	check(Palette.contrast(UITheme.TEXT_DIM, ConsoleStyle.lightest("module")) >= 4.5, "dim text reads on a module (%.2f)" % Palette.contrast(UITheme.TEXT_DIM, ConsoleStyle.lightest("module")))
	check(Palette.contrast(UITheme.TEXT, ConsoleStyle.lightest("key")) >= 4.5, "a key's legend reads on it")
	check(Palette.contrast(Color.WHITE, ConsoleStyle.lightest("key_primary")) >= 4.5, "the primary key's white legend reads on cobalt (%.2f)" % Palette.contrast(Color.WHITE, ConsoleStyle.lightest("key_primary")))
	check(Palette.contrast(Palette.POSTER_WHITE, ConsoleStyle.lightest("lamp")) >= 4.5, "poster white reads on a lamp")
	check(Palette.contrast(Palette.INK, ConsoleStyle.lightest("paper")) >= 4.5, "ink reads on paper")
	check(Palette.contrast(UITheme.TEXT_OFF, ConsoleStyle.lightest("key")) >= 3.0, "a disabled key's legend still reads (%.2f)" % Palette.contrast(UITheme.TEXT_OFF, ConsoleStyle.lightest("key")))
	check(UITheme.theme.get_stylebox("normal", "Button") is ConsoleStyle, "buttons are keycaps")
	var accented: Array = []
	for path in _gd_sources("res://Scripts/ui"):
		if FileAccess.get_file_as_string(path).contains("UITheme.ACCENT, UITheme.font"):
			accented.append(path.get_file())
	check(accented.is_empty(), "no label is set in cobalt (%s)" % ", ".join(accented))
	var dim: Array = []
	for fs in [Lore.FACTIONS, Missions.FACTIONS]:
		for fid in fs:
			if Palette.contrast(UITheme.speaker_color(fs[fid]["color"]), ConsoleStyle.lightest("module")) < 4.5:
				dim.append(fid)
	check(dim.is_empty(), "every speaker's line reads on a module in their faction's colour (%s)" % ", ".join(dim))
	# Role-coloured text (Palette.bb and the {role} tags) sits on modules and readouts now, so it must
	# read at the lightest point of a module, not only on night navy.
	var module := ConsoleStyle.lightest("module")
	var faint: Array = []
	var tags := Palette.tags()
	for k in tags:
		if Palette.contrast(Color(tags[k]), module) < 4.5:
			faint.append("%s %.2f" % [k, Palette.contrast(Color(tags[k]), module)])
	for k in ["crimson", "enemy", "bad", "warn"]:
		var c: Color = {"crimson": Palette.CRIMSON, "enemy": Defs.ENEMY_COLOR, "bad": Defs.BAD, "warn": Defs.WARN}[k]
		var shown := Color(Palette.bb(c, "x").get_slice("#", 1).left(6))
		if Palette.contrast(shown, module) < 4.5:
			faint.append("%s %.2f" % [k, Palette.contrast(shown, module)])
	check(faint.is_empty(), "every role colour's text reads at 4.5:1 on a module (%s)" % ", ".join(faint))
	# Text on a key (a cost, a warning) is set on the lightest surface of the console.
	var key := ConsoleStyle.lightest("key")
	var on_keys: Array = []
	for c in [Defs.BAD, Palette.NEON_PINK, Defs.GOLD, Defs.ENEMY_COLOR]:
		if Palette.contrast(UITheme.on_key(c), key) < 4.5:
			on_keys.append("#" + c.to_html(false))
	check(on_keys.is_empty(), "a role colour on a key reads at 4.5:1 (%s)" % ", ".join(on_keys))
	# And no text takes a role colour straight: a raw status red reads at about 2.6:1 on the metal.
	var raw := RegEx.create_from_string('(font_color"|font_hover_color"|UITheme\\.label\\(|UITheme\\.heading\\(|draw_string\\().*(Defs\\.(ENEMY_COLOR|BAD|PLAYER_COLOR)|Palette\\.(SIGNAL_RED|CRIMSON|NEON_PINK|COBALT|ALERT_FILL|FACTION_PINK|TEAL)|UITheme\\.ACCENT|ed\\["color"\\])')
	var straight: Array = []
	var ui_paths := _gd_sources("res://Scripts/ui")
	ui_paths.append("res://Scripts/Game.gd")
	for path in ui_paths:
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var line: String = lines[i]
			if raw.search(line) != null and not (line.contains("on_dark(") or line.contains("on_paper(") or line.contains("on_key(")):
				straight.append("%s:%d" % [path.get_file(), i + 1])
	check(straight.is_empty(), "text in a role colour goes through on_dark, on_key or on_paper (%s)" % ", ".join(straight))
	# No teal from the old look stays in the code: teal is the intel colour, named Palette.TEAL.
	var literal := RegEx.create_from_string("Color\\(\\s*([0-9.]+)\\s*,\\s*([0-9.]+)\\s*,\\s*([0-9.]+)")
	var teals: Array = []
	var code := _gd_sources("res://Scripts/ui")
	code.append_array(_gd_sources("res://Scripts/view"))
	code.append("res://Scripts/Game.gd")
	for path in code:
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			for m in literal.search_all(lines[i]):
				var c := Color(float(m.get_string(1)), float(m.get_string(2)), float(m.get_string(3)))
				if c.s > 0.3 and c.h * 360.0 >= 160.0 and c.h * 360.0 <= 200.0:
					teals.append("%s:%d" % [path.get_file(), i + 1])
	check(teals.is_empty(), "no old-look teal is written into the code (%s)" % ", ".join(teals))
	# The HUD needs the autoloads, which this runner lacks: the input playtest checks a live chip.
	check(UITheme.count_time(true, 1.5) == 0.0, "with animations off a chip shows its new value at once")
	check(is_equal_approx(UITheme.count_time(false, 1.5), 0.2) and is_equal_approx(UITheme.count_time(false, 3.0), 0.1), "chips count up over 0.3 s at normal speed, faster when animations are faster")


## Reference pictures: a site's photograph and a recognition card's drawing when supplied, and when
## not (or when the file cannot be read) the counter and the glyph; the player aid; portraits as
## square prints.
func test_reference_pictures() -> void:
	section("reference pictures")
	var keep_dirs: Array = Art.extra_dirs
	var keep_std := Art.standard_dirs
	Art.extra_dirs = []
	Art.standard_dirs = false
	Art.rescan()
	check(Art.site_photo("radar") == null and Art.card_key("enemy", "bomber") == "", "with no art there is no photograph and no card drawing")
	var dir := OS.get_user_data_dir().path_join("test_reference_pictures")
	_rm_tree(dir)
	_art_png(dir, "structures/radar", Vector2i(1024, 576), Rect2i(0, 0, 1024, 576), Color.DARK_SLATE_GRAY)
	_art_png(dir, "aircraft/bomber", Vector2i(768, 432), Rect2i(100, 120, 560, 180), Color.WHITE)
	_art_png(dir, "portraits/haldane", Vector2i(256, 256), Rect2i(0, 0, 256, 256), Color.BROWN)
	_art_png(dir, "structures/city", Vector2i(1024, 576), Rect2i(0, 0, 1024, 576), Color.DIM_GRAY)
	_art_png(dir, "structures/city_oldtown", Vector2i(1024, 576), Rect2i(0, 0, 1024, 576), Color.SADDLE_BROWN)
	_art_png(dir, "structures/foundry", Vector2i(1024, 576), Rect2i(0, 0, 1024, 576), Color.MEDIUM_VIOLET_RED)
	_art_png(dir, "ships/landing_assault", Vector2i(768, 432), Rect2i(100, 120, 560, 180), Color.WHITE)
	var junk := PackedByteArray()
	for i in 600:
		junk.append((i * 73 + 41) % 256)
	var f := FileAccess.open(dir.path_join("structures/flak.png"), FileAccess.WRITE)
	f.store_buffer(junk)
	f.close()
	Art.extra_dirs = [dir]
	Art.rescan()
	check(Art.site_photo("radar") != null, "a supplied site photograph is found")
	check(Art.card_key("enemy", "bomber") == "aircraft/bomber", "a supplied recognition drawing is found")
	check(Art.card_key("ship", "carrier") == "" and Art.card_key("unit", "frigate") == "", "a kind without a drawing has none")
	check(Art.site_photo("flak") == null, "an unreadable photograph is no photograph")
	var towns := {}
	var coast := {}
	for n in ["Lumen", "Harrow", "Saltmere", "Keel", "Brackwater", "Ostend", "Vell", "Corran", "Tamsin", "Ridge", "Marrow", "Fen"]:
		towns[Art.city_style(n, -1)] = n
		coast[Art.city_style(n, 2)] = n
	check(not towns.has("port") and towns.has("oldtown") and towns.has("towers"), "inland cities vary between towers and the old quarter, never a port %s" % [towns.keys()])
	check(coast.has("port"), "a city on the coast may be a port town %s" % [coast.keys()])
	if towns.has("oldtown") and towns.has("towers"):
		check(Art.photo_for({"kind": "city", "name": towns["oldtown"], "facing": -1}) == Art.site_photo("city_oldtown"),
			"a city in the old-quarter style shows the old quarter's photograph")
		check(Art.photo_for({"kind": "city", "name": towns["towers"], "facing": -1}) == Art.site_photo("city") and Art.site_photo("city") != null,
			"a city whose style has no photograph shows the any-style city photograph")
	check(Art.photo_for({"kind": "city", "foundry": true, "name": "Fab"}) == Art.site_photo("foundry") and Art.site_photo("foundry") != null,
		"the foundry city shows the foundry's photograph")
	check(Art.photo_for({"kind": "radar", "name": "North Ridge Radar"}) == Art.site_photo("radar"), "any other site shows its kind's photograph")
	check(Art.card_key("ship", "landing") == "ships/landing_assault", "the landing group's card shows its assault ship")
	var b := CanvasBatcher.new()
	check(Art.draw_portrait(b, "portraits/haldane", Vector2(40, 40), 20.0, Palette.TEAL), "a portrait with a picture is drawn")
	var r := b.bounds()
	check(r.size.x > 0.0 and absf(r.size.x - r.size.y) <= 1.0, "a portrait is a square print (%s)" % r.size)
	_rm_tree(dir)
	Art.extra_dirs = keep_dirs
	Art.standard_dirs = keep_std
	Art.rescan()
	check(PlayerAid.ROWS.size() == 9, "the player aid reads nine kinds of mark")
	check(PlayerAid.shown(-1, "recruit", 0) and PlayerAid.shown(-1, "regular", 1) and not PlayerAid.shown(-1, "veteran", 0), "the aid shows itself on Recruit and in the first mission")
	check(not PlayerAid.shown(0, "recruit", 1) and PlayerAid.shown(1, "commander", 4), "once toggled, the player's choice holds")
	var card := RecognitionCard.new()
	card.setup("enemy", "bomber", "Monsoon Missile Bomber", "High altitude", [["Speed", "2 hexes / turn"]])
	var cb := CanvasBatcher.new()
	card.draw_picture(cb, Rect2(0, 0, 160, 90))
	check(card.picture == "" and cb.vertex_count() > 0 and cb._passthrough.is_empty(), "a card with no drawing shows the glyph")
	card.free()


## The title: the wafer at dusk, drawn in code where the approved concept put it; no logo image.
func test_title() -> void:
	section("title")
	var c: Dictionary = load("res://Scripts/ui/WaferScene.gd").get_script_constant_map()
	check(c.get("HORIZON", 0.0) == 0.648 and c.get("WAFER_C", Vector2.ZERO) == Vector2(0.703, 0.619) and c.get("WAFER_R", 0.0) == 0.294, "the wafer and the horizon sit where the concept put them")
	var logo: Array = []
	for path in _gd_sources("res://Scripts"):
		if FileAccess.get_file_as_string(path).contains("\"ui/logo\""):
			logo.append(path.get_file())
	check(logo.is_empty(), "nothing looks for a logo image (%s)" % ", ".join(logo))
	var b := CanvasBatcher.new()
	WaferScene.paint(b, Vector2(1920, 1080))
	check(b.vertex_count() > 500, "the wafer at dusk is drawn (%d vertices)" % b.vertex_count())


## Documents printed on paper: role colours that read on the paper, and effect lines that carry
## their tone as a sign as well as a colour. (DirectivePanel.tone_prefix delegates to Campaign; this
## runner cannot compile the dialogs, which need the autoloads.)
func test_documents() -> void:
	section("documents")
	check(Campaign.tone_prefix("Escalation +1") == "− " and Campaign.tone_prefix("-20 supplies") == "− ", "a harmful effect starts with a minus")
	check(Campaign.tone_prefix("New objective: hold Saltmere") == "! " and Campaign.tone_prefix("30% chance of a storm") == "! ", "an effect to watch starts with a bang")
	check(Campaign.tone_prefix("+10 Public Resolve") == "+ ", "a helpful effect starts with a plus")
	check(Campaign.tone_prefix("") == "" and Campaign.tone_prefix("   ") == "", "a blank line has no sign")
	check(Campaign.signed_line("+10 Public Resolve") == "+ 10 Public Resolve" and Campaign.signed_line("-6 Public Resolve") == "− 6 Public Resolve", "a number's own sign folds into the tone's")
	check(Campaign.signed_line("Next 2 Waves +15%") == "− Next 2 Waves +15%", "a harmful rise still reads as harm")
	for k in Palette.NAMED:
		var tag := Palette.bb(Palette.NAMED[k], "x", true)
		var col := Color("#" + tag.get_slice("#", 1).substr(0, 6))
		check(Palette.contrast(col, Palette.PAPER_FOOT) >= 4.5, "%s text reads on paper (%.2f)" % [k, Palette.contrast(col, Palette.PAPER_FOOT)])


## The guides and the icons outside the game follow the Command Table: the art guide gives the
## palette's role colours (and none of the old poster colours), the world bible gives Tessera's
## colours as cobalt and gold, and the game's icon is the wafer on night navy.
func test_guides() -> void:
	section("guides and icons")
	var guide := FileAccess.get_file_as_string("res://docs/ART_GUIDE.md").to_upper()
	var hx := Palette.hexes()
	var missing: Array = []
	for k in ["cobalt", "red", "gold", "pink", "amber", "teal", "silver", "white", "navy"]:
		if not guide.contains(String(hx[k])):
			missing.append("%s %s" % [k, hx[k]])
	check(guide != "" and missing.is_empty(), "the art guide gives the palette's role colours %s" % [missing])
	check(not guide.contains("#FF595E") and not guide.contains("#FFD166"), "the art guide names none of the old poster colours")
	var world := FileAccess.get_file_as_string("res://docs/WORLD.md")
	var at := world.find("### The Republic of Tessera")
	check(at >= 0 and world.substr(at, 300).contains("**Colors:** cobalt and gold"), "the world bible gives Tessera's colours as cobalt and gold")
	var icon := FileAccess.get_file_as_string("res://icon.svg").to_upper()
	check(icon.contains(String(hx["navy"])), "the game's icon stands on night navy")
	var old: Array = []
	for c in ["#4FD1C4", "#4FD1C5", "#FFD166", "#FF5A5F", "#0B1B2C", "#123C63"]:
		if icon.contains(c):
			old.append(c)
	check(icon != "" and old.is_empty(), "the game's icon has left the old teal, yellow and red behind %s" % [old])


## Fingers on the map, read as gestures: a tap, a drag, a pinch or a hold, and never two of them.
func test_touch_gestures() -> void:
	section("touch gestures")
	var log: Array = []
	var g := _gestures(log)
	g.press(0, Vector2(100, 100), 0)
	check(g.owns(0) and g.busy() and log.is_empty(), "a finger that lands does nothing yet")
	g.lift(0, Vector2(106, 104), 120)
	check(log == [["tapped", Vector2(100, 100)]], "a short touch is a tap where the finger landed (%s)" % [log])
	check(not g.busy() and not g.owns(0), "the finger is let go of when it lifts")
	log.clear()
	g.press(0, Vector2(100, 100), 50)
	g.lift(0, Vector2(100, 100), 50)
	check(log == [["tapped", Vector2(100, 100)]], "a press and lift in the same instant (a slow frame brings both) is a tap")

	# A drag starts at 12 units, from the landing point, so that point stays under the finger.
	log.clear()
	g.press(0, Vector2(100, 100), 0)
	g.move(0, Vector2(108, 100), 16)
	check(log.is_empty(), "a finger that wanders less than 12 units is not dragging")
	g.move(0, Vector2(130, 100), 32)
	g.move(0, Vector2(140, 105), 48)
	check(log == [["dragged", Vector2(100, 100), Vector2(130, 100)], ["dragged", Vector2(130, 100), Vector2(140, 105)]], "a drag starts from the landing point and goes on from there (%s)" % [log])
	g.tick(5000)
	check(log.size() == 2, "a drag never becomes a hold")
	g.lift(0, Vector2(140, 105), 5000)
	check(log.size() == 2, "a drag that rests before the lift neither taps nor glides (%s)" % [log.slice(2)])

	# A flick: lifted in full motion.
	log.clear()
	g.press(0, Vector2(200, 100), 0)
	for i in 10:
		g.move(0, Vector2(200 + 10 * (i + 1), 100), 10 * (i + 1))
	g.lift(0, Vector2(300, 100), 100)
	var last: Array = log[-1]
	check(last[0] == "flicked" and last[1].x > 800.0 and last[1].x < 1200.0 and absf(last[1].y) < 1.0, "a lift in motion flicks at about the finger's speed (%s)" % [last])
	log.clear()
	g.press(0, Vector2(200, 100), 0)
	g.move(0, Vector2(220, 100), 100)
	g.move(0, Vector2(225, 100), 200)
	g.lift(0, Vector2(225, 100), 200)
	check(log.all(func(e): return e[0] == "dragged"), "a slow drag does not glide (%s)" % [log])

	# A hold: 450 ms without moving. It follows the finger, and its lift is not a tap.
	log.clear()
	g.press(0, Vector2(300, 300), 1000)
	g.tick(1449)
	check(log.is_empty(), "no hold before 450 ms")
	g.tick(1450)
	g.tick(1500)
	check(log == [["held", Vector2(300, 300)]], "a hold after 450 ms, reported once (%s)" % [log])
	g.move(0, Vector2(360, 300), 1600)
	g.lift(0, Vector2(360, 300), 1700)
	check(log.slice(1) == [["held", Vector2(360, 300)], ["hold_ended", Vector2(360, 300), true]], "a hold follows the finger and ends with the lift, not with a tap (%s)" % [log.slice(1)])

	# A pinch.
	log.clear()
	g.press(0, Vector2(400, 300), 0)
	g.press(1, Vector2(500, 300), 20)
	g.move(0, Vector2(350, 300), 40)
	g.move(1, Vector2(550, 300), 60)
	var factor := 1.0
	for e in log:
		if e[0] == "pinched":
			factor *= e[3]
	check(log.size() == 2 and is_equal_approx(factor, 2.0), "fingers twice as far apart zoom by two (%s)" % [log])
	check(log[0][1] == Vector2(450, 300) and log[0][2] == Vector2(425, 300) and log[1][2] == Vector2(450, 300), "a pinch reports how the point between the fingers moves")
	log.clear()
	g.lift(0, Vector2(350, 300), 80)
	g.move(1, Vector2(560, 300), 100)
	check(log == [["dragged", Vector2(550, 300), Vector2(560, 300)]], "lifting one finger of a pinch leaves a drag with the other (%s)" % [log])
	log.clear()
	g.lift(1, Vector2(560, 300), 900)
	check(log.is_empty() and not g.busy(), "and its lift is not a tap (%s)" % [log])
	g.press(0, Vector2(400, 300), 0)
	g.press(1, Vector2(500, 300), 10)
	g.lift(1, Vector2(500, 300), 30)
	g.lift(0, Vector2(400, 300), 40)
	check(log.is_empty(), "two fingers that land and lift together tap nothing (%s)" % [log])

	# A second finger ends a hold, a third changes nothing, strangers are ignored.
	log.clear()
	g.press(0, Vector2(400, 300), 0)
	g.tick(450)
	g.press(1, Vector2(500, 300), 500)
	check(log == [["held", Vector2(400, 300)], ["hold_ended", Vector2(400, 300), false]], "a second finger ends a hold without a lift (%s)" % [log])
	log.clear()
	g.press(2, Vector2(700, 300), 510)
	g.move(2, Vector2(800, 300), 520)
	g.move(7, Vector2(800, 300), 520)
	g.lift(7, Vector2(800, 300), 530)
	check(log.is_empty() and not g.owns(2) and not g.owns(7) and g.owns(0) and g.owns(1), "a third finger and an unknown one do nothing (%s)" % [log])

	# Cancelling: a dialog opened over the map.
	g.cancel()
	g.move(0, Vector2(600, 300), 540)
	g.lift(0, Vector2(600, 300), 550)
	g.tick(9999)
	check(log.is_empty() and not g.busy() and not g.owns(0), "a cancelled gesture is over (%s)" % [log])
	g.press(0, Vector2(400, 300), 0)
	g.tick(450)
	log.clear()
	g.cancel()
	check(log == [["hold_ended", Vector2(400, 300), false]], "cancelling a hold ends it without a lift (%s)" % [log])
	log.clear()
	g.press(0, Vector2(100, 100), 0)
	g.lift(0, Vector2(100, 100), 50)
	check(log == [["tapped", Vector2(100, 100)]], "the next touch works (%s)" % [log])

	# A finger that lands on a map in motion only stops it, but may go on to drag it.
	log.clear()
	g.press(0, Vector2(100, 100), 0, true)
	g.lift(0, Vector2(100, 100), 50)
	check(log.is_empty() and not g.busy(), "a finger that caught the moving map taps nothing (%s)" % [log])
	g.press(0, Vector2(100, 100), 100, true)
	g.move(0, Vector2(130, 100), 120)
	check(log == [["dragged", Vector2(100, 100), Vector2(130, 100)]], "but it can drag on (%s)" % [log])
	g.cancel()
	log.clear()
	g.press(0, Vector2(100, 100), 200)
	g.lift(0, Vector2(100, 100), 250)
	check(log == [["tapped", Vector2(100, 100)]], "and the tap after it counts (%s)" % [log])

	# After a frame that hung, a whole flick arrives at once: its landing, its way and its lift.
	log.clear()
	g.press(0, Vector2(100, 100), 300)
	g.move(0, Vector2(340, 100), 300)
	g.lift(0, Vector2(340, 100), 300)
	check(log.size() == 2 and log[1][0] == "flicked" and log[1][1].x > 1000.0 and log[1][1].x <= 4000.0 and log[1][1].y == 0.0,
		"a flick that arrives in one instant glides on, but no faster than a finger flicks (%s)" % [log])


## Text that names a click or a key carries a touch version beside it.
func test_wording() -> void:
	section("wording")
	var s := "{Click|Tap} a hex{ (or press [b]1[/b])|} near {city}."
	check(Wording.pick(s, false) == "Click a hex (or press [b]1[/b]) near {city}.", "with a mouse: %s" % Wording.pick(s, false))
	check(Wording.pick(s, true) == "Tap a hex near {city}.", "by touch: %s" % Wording.pick(s, true))
	check(Wording.pick("{pink} and plain", true) == "{pink} and plain", "other braces are left alone")
	check(Wording.pick("{|Hold} and {a|b}{c|d}", true) == "Hold and bd" and Wording.pick("{|Hold} and {a|b}{c|d}", false) == " and ac", "several in a row, and an empty side")
	Wording.touch = true
	check(Wording.of(s) == Wording.pick(s, true), "with touch controls on, texts take the touch side")
	Wording.touch = false
	check(Wording.of(s) == Wording.pick(s, false), "and the mouse side with them off")


## While touch controls are on, no text in the game names a click, a hover or a key: every string in
## the code whose mouse side does carries a touch side too. The mouse side stays what it was.
func test_touch_wording() -> void:
	section("touch wording")
	var forbidden := RegEx.create_from_string("[Cc]lick|\\b[Hh]over|\\b[Mm]ouse\\b|\\b(?:SPACE|Space|Esc|Shift\\+|hold(?:ing)? Shift|Tab|WASD|F1|F11)\\b|\\[(?:[A-Z]|Esc|Space)\\]|\\[b\\](?:[A-Z0-9]|Tab|Space|SPACE|Esc)\\[/b\\]|press 1")
	var fillers := ["right mouse button", "mouse wheel"]   # go into the mouse side of the training's texts
	var left: Array = []
	var pairs := 0
	for path in _gd_sources("res://Scripts"):
		for literal in _strings(FileAccess.get_file_as_string(path)):
			var t := Wording.pick(literal, true)
			pairs += int(t != literal)
			# Names (of a sound, a style, a node) are one word, and no player reads them.
			if (t.contains(" ") or t.begins_with("[")) and not fillers.has(t) and forbidden.search(t) != null:
				left.append("%s: %s" % [path.get_file(), t.left(70).replace("\n", " ")])
	check(pairs >= 30, "texts carry a touch side (%d)" % pairs)
	check(left.is_empty(), "no touch side names a click or a key (%s)" % " | ".join(left))
	# What a mouse player reads in the campaign's first hints is as it was in 1.5.
	var before := {"live_fire": "Choose [b]35 mm AA Guns[/b] in CONSTRUCT (or press [b]1[/b]) and click a hex near the radar just south of Taipei. Guns on hills reach one hex farther. Then press [b]END TURN[/b].",
		"quarantine": "Click the [b]Air Base[/b] near Taichung and press [b]Train F-16V[/b]. Next turn, click the squadron to move it (highlighted hexes) or attack a ringed enemy; [b]Tab[/b] selects the next ready squadron."}
	for id in before:
		var hint := ""
		for ev in Missions.MISSIONS[id]["events"]:
			if hint == "" and ev.has("hint"):
				hint = ev["hint"]
		check(Wording.pick(hint, false) == before[id], "%s: the mouse's hint is unchanged (%s)" % [id, Wording.pick(hint, false).left(60)])
		check(Wording.pick(hint, true).contains("tap"), "%s: a finger's hint says tap (%s)" % [id, Wording.pick(hint, true).left(60)])


## The string literals of a script, without its comments.
static func _strings(code: String) -> PackedStringArray:
	var out := PackedStringArray()
	var i := 0
	while i < code.length():
		var c := code[i]
		if c == "#":
			i = code.find("\n", i)
			if i < 0:
				break
		elif c == "\"" or c == "'":
			var mark := c.repeat(3) if code.substr(i, 3) == c.repeat(3) else c
			var j := i + mark.length()
			while j < code.length() and code.substr(j, mark.length()) != mark:
				j += 2 if code[j] == "\\" else 1
			out.append(code.substr(i + mark.length(), j - i - mark.length()))
			i = j + mark.length()
			continue
		i += 1
	return out


## What an order aimed at a hex promises: the title, cost and reach the order bar shows by touch, or
## the reason it can't be given. The promise must match what the order then does.
func test_orders() -> void:
	section("orders")
	var st := GameState.create(4242, "recruit")
	st.supplies = 1000
	st.techs["guided_missiles"] = true
	st.techs["naval_aa"] = true
	var plain := Hex.INVALID
	var hill := Hex.INVALID
	var water := Hex.INVALID
	for h in st.explored:
		if st.is_water(h):
			water = h
		elif st.build_check("flak", h) == "":
			if st.terrain(h) == "hills":
				hill = h
			elif plain == Hex.INVALID:
				plain = h
	check(plain != Hex.INVALID and hill != Hex.INVALID and water != Hex.INVALID, "the test map has open ground, a hill and water in sight")
	var o := Orders.build(st, "flak", plain)
	check(o["ok"] and o["title"] == Defs.structure_name("flak") and o["verb"] == "Build here", "building says what and where (%s)" % [o])
	check(o["facts"] == "%d supplies · reaches %s" % [st.build_cost("flak"), Orders.hexes(Orders.reach(st, "flak", plain))], "its cost and its reach (%s)" % o["facts"])
	check(Orders.hexes(1) == "1 hex" and Orders.hexes(3) == "3 hexes", "one hex, three hexes")
	check(Orders.reach(st, "flak", hill) == Orders.reach(st, "flak", plain) + 1, "guns reach a hex farther from a hill")
	check(Orders.build(st, "radar", plain)["facts"] == "%d supplies · sees %s" % [st.build_cost("radar"), Orders.hexes(Orders.sight(st, "radar", plain))], "a radar says how far it sees")
	check(Orders.build(st, "lab", plain)["facts"] == "%d supplies" % st.build_cost("lab"), "a lab has only its cost to say")
	o = Orders.build(st, "flak", water)
	check(not o["ok"] and o["facts"] == st.build_check("flak", water) and o["facts"] != "", "at sea it says why not (%s)" % o["facts"])
	st.weather = "fog"
	var promised := [Orders.reach(st, "flak", hill), Orders.sight(st, "radar", plain)]
	var gun := st.build("flak", hill)
	var radar := st.build("radar", plain)
	check([st.s_range(gun), st.s_vision(radar)] == promised, "what is built reaches and sees what was promised, in fog too (%s)" % [promised])
	st.weather = "clear"
	# Recon.
	var cap: Vector2i = st.capital()["pos"]
	o = Orders.recon(st, cap)
	check(o["ok"] and o["verb"] == "Fly here" and o["facts"].begins_with("%d supplies" % Defs.RECON_COST), "a recon flight says what it costs (%s)" % o["facts"])
	var far := Hex.INVALID
	for h in st.tiles:
		if st.recon_check(h).begins_with("Out of range"):
			far = h
			break
	check(not Orders.recon(st, far)["ok"] and Orders.recon(st, far)["facts"] == st.recon_check(far), "and why it can't go too far")
	# Moving a battery.
	var site := Hex.INVALID
	for h in st.explored:
		if st.build_check("sam", h) == "":
			site = h
			break
	var sam := st.build("sam", site)
	var sites := st.relocate_sites(sam["id"])
	o = Orders.relocate(st, sam["id"], sites[0])
	check(o["ok"] and o["verb"] == "Move here" and o["title"].contains(Defs.structure_name("sam")) and o["facts"].begins_with("%d supplies" % Defs.RELOCATE_COST), "relocating names the site and its cost (%s)" % [o])
	check(not Orders.relocate(st, sam["id"], cap)["ok"] and Orders.relocate(st, sam["id"], cap)["facts"] == st.relocate_check(sam["id"], cap), "and why a hex won't do")
	# A strike. A carrier nobody has spotted must not be given away.
	var base := Hex.INVALID
	for h in st.explored:
		if st.build_check("airbase", h) == "":
			base = h
			break
	var ab := st.build("airbase", base)
	var c: Dictionary = st.carriers.values()[0]
	var hidden: Vector2i = c["pos"]
	check(not st.naval_visible(c) and Orders.strike(st, ab["id"], hidden)["facts"] == "No spotted carrier or landing group here", "an unseen carrier reads like empty sea")
	c["pos"] = water
	st.compute_visibility()
	o = Orders.strike(st, ab["id"], water)
	check(o["ok"] and o["verb"] == "Strike" and o["title"].contains(c.get("name", "carrier")) and o["facts"] == "%d supplies · %d/%d HP" % [st.strike_cost(ab), c["hp"], c["max_hp"]], "a strike names its target and its cost (%s)" % [o])
	check(Orders.naval_at(st, water) == c["id"] and Orders.naval_at(st, plain) == -1, "ships are found by their hex")
	# A squadron.
	var u := st.produce(ab["id"], "interceptor")
	u["new"] = false
	u["moved"] = false
	var reach := st.unit_reachable(u)
	var there: Vector2i = reach.keys()[0]
	o = Orders.unit(st, u, there, reach, [])
	check(o["ok"] and o["verb"] == "Move here" and o["title"] == Defs.unit_name("interceptor") and o["facts"] == "moves %s" % Orders.hexes(reach[there]), "a move says how far (%s)" % [o])
	var e := st._add_enemy("bomber", there, "East")
	e["hp"] = 20
	o = Orders.unit(st, u, there, reach, [e["id"]])
	check(o["ok"] and o["verb"] == "Attack" and o["title"] == "Attack " + Defs.enemy_name("bomber") and o["facts"] == "20/%d HP" % e["max_hp"], "an attack names the enemy, and comes before a move to the same hex (%s)" % [o])
	check(not reach.has(u["pos"]) and Orders.unit(st, u, u["pos"], reach, [e["id"]]) == {}, "any other hex is no order")
	check(Orders.ask_unit(u, reach, []) != Orders.ask_unit(u, {}, [1]) and Orders.ask_unit(u, {}, [1])["verb"] == "Attack", "a squadron that can only attack is asked only for a target")


## A gesture reader that writes what it reads to `log`: [signal, arguments...].
static func _gestures(log: Array) -> TouchGestures:
	var g := TouchGestures.new()
	g.tapped.connect(func(p): log.append(["tapped", p]))
	g.dragged.connect(func(a, b): log.append(["dragged", a, b]))
	g.pinched.connect(func(a, b, f): log.append(["pinched", a, b, f]))
	g.held.connect(func(p): log.append(["held", p]))
	g.hold_ended.connect(func(p, lifted): log.append(["hold_ended", p, lifted]))
	g.flicked.connect(func(v): log.append(["flicked", v]))
	return g


## Every .gd file under `dir`, recursively.
static func _gd_sources(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_gd_sources(dir.path_join(sub)))
	return out


static func _cvd(c: Color, kind: String) -> Color:
	var m: Array = {
		"protan": [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
		"deutan": [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]],
		"tritan": [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]],
	}[kind]
	var lin := c.srgb_to_linear()
	var v := [lin.r, lin.g, lin.b]
	var o := [0.0, 0.0, 0.0]
	for i in 3:
		o[i] = clampf(m[i][0] * v[0] + m[i][1] * v[1] + m[i][2] * v[2], 0.0, 1.0)
	return Color(o[0], o[1], o[2]).linear_to_srgb()


func test_full_campaigns() -> void:
	section("full campaigns")
	for diff in Defs.DIFFICULTY_ORDER:
		var st := _run_campaign(2024, diff, 1.0, 80)
		check(st.result != "", "%s campaign finished (turn %d)" % [diff, st.turn])
		print("    %-9s %-7s turn %2d  wave %2d/%d  score %5d  kills %3d  carriers sunk %d" % [diff, st.result, st.turn, st.wave, st.waves_total, st.score, st.stats["kills_total"], st.stats["carriers_sunk"]])
	var passive := _run_campaign(2024, "recruit", 0.0, 80)
	check(passive.result == "defeat", "a passive commander loses (got %s on turn %d)" % [passive.result, passive.turn])


func _run_campaign(sd: int, diff: String, skill: float, max_turns: int, strategy: String = "defend") -> GameState:
	var st := GameState.create(sd, diff)
	var bot := TestBot.new(sd, skill, strategy)
	while st.result == "" and st.turn < max_turns:
		bot.play_turn(st)
		st.end_turn()
	return st


## Bot results for every story-campaign mission ("-- --missions [--seeds=N]").
func mission_report() -> void:
	var n := 8
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			n = maxi(1, int(a.substr(8)))
	print("")
	print("Mission report (%d seeds per mission; normal = full bot, novice = builds every other turn, no air power)" % n)
	for id in Missions.ORDER:
		for skill in [1.0, 0.5]:
			var wins := 0
			var turns := 0
			var stars := 0
			var reasons := {}
			for i in n:
				var cfg := Missions.config(id)
				# The first run uses the seed the mission ships with: the game players actually get.
				var sd: int = int(cfg["seed"]) if i == 0 else 1000 + i * 37
				var st := GameState.create(sd, cfg["difficulty"], cfg)
				var bot := TestBot.new(sd, skill)
				while st.result == "" and st.turn < 40:
					bot.play_turn(st)
					st.end_turn()
				if st.result == "victory":
					wins += 1
				else:
					var why: String = st.result_reason if st.result != "" else "unfinished after 40 turns"
					reasons[why] = reasons.get(why, 0) + 1
				turns += st.turn
				stars += MissionRules.stars(st)
			print("  %-14s %-6s wins %5.1f%%  avg turns %4.1f  avg stars %.1f" % [id, "normal" if skill >= 1.0 else "novice", 100.0 * wins / n, float(turns) / n, float(stars) / n])
			for why in reasons:
				print("        %dx %s" % [reasons[why], why])


func balance_report() -> void:
	print("")
	var n := 24
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
		if a.begins_with("--seeds="):
			n = maxi(1, int(a.substr(8)))
	print("Balance report (%d seeds per row; normal = full bot, novice = half-hearted bot)" % n)
	for diff in Defs.DIFFICULTY_ORDER:
		if only != "" and diff != only:
			continue
		for skill in [1.0, 0.5]:
			var wins := 0
			var turns := 0
			var cities := 0
			var wave_dmg := {}
			var wave_runs := {}
			var lost_wave := 0
			for i in n:
				var st := _run_campaign(1000 + i * 37, diff, skill, 90)
				if st.result == "victory":
					wins += 1
				else:
					lost_wave += st.wave
				turns += st.turn
				cities += st.stats["cities_lost"]
				for w in range(1, st.wave + 1):
					wave_runs[w] = wave_runs.get(w, 0) + 1
					wave_dmg[w] = wave_dmg.get(w, 0) + st.stats["wave_damage"].get(w, 0)
			var curve: Array = []
			for w in range(1, Defs.DIFFICULTY[diff]["waves"] + 1):
				if wave_runs.has(w):
					curve.append(str(int(round(float(wave_dmg[w]) / wave_runs[w]))))
			var losses := n - wins
			print("  %-9s %-6s wins %5.1f%%  avg turn %4.1f  cities lost %.1f  avg wave reached on loss %s" % [diff, "normal" if skill >= 1.0 else "novice", 100.0 * wins / n, float(turns) / n, float(cities) / n, ("%.1f" % (float(lost_wave) / losses)) if losses > 0 else "-"])
			print("            damage per wave: " + " ".join(curve))
	for diff in Defs.DIFFICULTY_ORDER:
		if only != "" and diff != only:
			continue
		var passive_turns := 0
		for i in 6:
			passive_turns += _run_campaign(2000 + i, diff, 0.0, 90).turn
		print("  passive commander survives %.1f turns on %s" % [passive_turns / 6.0, diff])
