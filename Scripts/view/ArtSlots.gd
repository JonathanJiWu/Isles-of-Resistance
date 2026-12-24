class_name ArtSlots
extends RefCounted
## The catalogue of art slots: the reference pictures the table takes from image files. The board
## and its pieces are drawn in code; pictures appear where a person would pick something up and
## look closer: a photograph of the selected site, the drawing on a recognition card, the glyph
## printed on a piece or key, a dossier portrait, the title's key art and the mission pictures.
## Each slot has a canvas, an anchor and the brief an artist works from. Art.gd loads the files;
## the art kit (tools/art_kit.gd) turns this catalogue into templates, a checker and
## docs/art/SLOTS.md. See docs/ART_GUIDE.md.
##
## Sizes: photographs, card drawings and key art are in pixels (ppu 1); glyphs and portraits in
## world units at `ppu` pixels per unit (a 32-unit glyph is 128 pixels at 4).

## The view each category is made in. Prompts and the guide build on these.
const VIEWS := {
	"photo": "A documentary photograph of the site in its landscape, as a reconnaissance or press photographer would take it: eye level or a low oblique from a few hundred metres off, in daylight or at dusk, real materials and weather, no people posing, wordless. 16:9, the whole site in frame.",
	"card": "A technical recognition drawing, grey on cream: a clean side or plan view in fine grey line and flat grey tone on a plain cream ground, like a page of an aircraft or ship recognition manual. One view, centred, the subject alone, the edges of the canvas left clear; delivered on transparent, as the card prints its own cream.",
	"glyph": "A flat glyph in one colour, white on transparent: bold simple shapes with strokes about 2 units wide in a 24-unit box, centred on the square canvas and readable at 16 pixels. The game prints it in the piece's ink.",
	"portrait": "A dossier portrait in painted realism with documentary restraint: head and shoulders on a square canvas, a plain background, soft key light from the upper left (north-west), a subtle rim light in the speaker's faction colour, film grain, no glamour, as clipped into an intelligence file. The game prints it as a square print with a thin border.",
	"keyart": "An illustration at the stated aspect ratio; the game crops to fit.",
}

## Category defaults. `size` and `anchor` are in pixels for photographs, cards and key art, in
## world units for glyphs and portraits.
const CATEGORIES := {
	"structures": {"title": "Site photographs", "size": Vector2(1024, 576), "anchor": Vector2(512, 288), "ppu": 1, "view": "photo",
		"states": [], "extras": [], "opaque": true,
		"shown": "In the selected-site panel as a print, under the site's name."},
	"aircraft": {"title": "Aircraft recognition drawings", "size": Vector2(768, 432), "anchor": Vector2(384, 216), "ppu": 1, "view": "card",
		"states": [], "extras": [],
		"shown": "On the recognition card when an aircraft is inspected."},
	"ships": {"title": "Ship recognition drawings", "size": Vector2(768, 432), "anchor": Vector2(384, 216), "ppu": 1, "view": "card",
		"states": [], "extras": [],
		"shown": "On the recognition card when a ship or boat is inspected."},
	"icons": {"title": "Glyphs", "size": Vector2(32, 32), "anchor": Vector2(16, 16), "ppu": 4, "view": "glyph",
		"states": [], "extras": [],
		"shown": "On the board's pieces and on every key, panel and card, in the piece's ink."},
	"portraits": {"title": "Portraits", "size": Vector2(64, 64), "anchor": Vector2(32, 32), "ppu": 4, "view": "portrait",
		"states": [], "extras": [],
		"shown": "Radio calls, briefings, decisions and the Intel Archive, as a square print 44–56 pixels across with a hairline in the faction colour."},
	"ui": {"title": "Menus", "ppu": 1, "view": "keyart", "states": [], "extras": [],
		"shown": "The title screen, in place of the drawn wafer at dusk."},
	"missions": {"title": "Mission art", "size": Vector2(1280, 720), "anchor": Vector2(640, 360), "ppu": 1, "view": "keyart",
		"states": [], "extras": [],
		"shown": "The top of the mission briefing (cropped to a wide banner) and a thumbnail in the campaign list; the prologue and epilogue pictures head their pages."},
}

# --------------------------------------------------------------------------------------------
# Slots. "name" is filled from the game's own tables where one exists. "brief" describes the
# shared picture (used in both modes); "real" describes the campaign look, for an optional
# real/ version of the file.
# --------------------------------------------------------------------------------------------

const STRUCTURES := [
	{"id": "capital", "brief": "The seat of government in a dense downtown block at dusk: a low civic hall with a gold-roofed central pavilion on a plaza, office towers behind it with lit windows, street lights along the avenues. Gold ({gold}) light on the roof.",
		"real": "Taipei: a generic composite of a dense East Asian capital, with glass towers, a civic hall with a traditional hip roof and a broad boulevard. No identifiable real building."},
	{"id": "city", "shown": "In the selected-site panel for every city whose own style has no photograph.", "name": "City (any style)", "brief": "A city district at dusk from a nearby rooftop: residential towers and lower blocks on a street grid, lit windows, street lights, a couple of neon signs without legible text. Used for every city.",
		"real": "A Taiwanese city: dense mid-rise blocks with metal window grilles and rooftop additions, arcaded shophouse fronts, neon shop signs without legible text. Generic, no identifiable building."},
	{"id": "city_towers", "shown": "In the selected-site panel for the cities in this style (a city's style is fixed by its name); without it they show the any-style city photograph.", "name": "City: modern towers", "brief": "A modern district: four to six residential and office towers of varied heights in glass and concrete, lit windows, rooftop water tanks, traffic lights on the grid below.",
		"real": "Taiwanese high-rise apartments and office towers; generic."},
	{"id": "city_oldtown", "shown": "In the selected-site panel for the cities in this style (a city's style is fixed by its name); without it they show the any-style city photograph.", "name": "City: old quarter", "brief": "An old quarter: a temple with a sweeping curved tile roof and red columns, rows of two- and three-storey shophouses with arcaded fronts, lanterns strung across a lane.",
		"real": "A Taiwanese old street: an ornate temple roof with dragon ridge decorations, arcaded shophouses (ting-a-kha) and red lanterns. Generic, no identifiable temple."},
	{"id": "city_port", "shown": "In the selected-site panel for the coastal cities in this style (a city's style is fixed by its name); without it they show the any-style city photograph.", "name": "City: port town", "brief": "A port town from the water: concrete quays with two container cranes and stacked containers, warehouses and a few towers inland, harbour lights on the water.",
		"real": "A Taiwanese port city waterfront: gantry cranes, container stacks without company names, fishing boats in a basin."},
	{"id": "foundry", "shown": "In the selected-site panel for the foundry city; without it, the city photograph.", "name": "Chip foundry", "brief": "A semiconductor fab campus at dusk: long windowless white cleanroom buildings with rows of rooftop air handlers and exhaust stacks, a glass office block, chillers and a gas yard, a soft magenta ({pink}) glow from the windows of the office. Precious and quiet. In Skirmish this is TLW Fab 18 (Tessera Lithographic Works).",
		"real": "Hsinchu Science Park: a generic fab campus. No company names or logos."},
	{"id": "power", "brief": "A gas-fired power station on the coast at dusk: a turbine hall, two tall stacks with red aviation lights, two white LNG storage tanks and a jetty reaching into the water, amber security lights.",
		"real": "West Coast LNG Power Station: a generic combined-cycle gas plant with an LNG receiving terminal."},
	{"id": "cable", "brief": "A cable landing station by a beach: a small fenced, windowless equipment building, a relay mast and a manhole cover where the cable runs into the surf. Deliberately unremarkable; amber lights.",
		"real": "North-east Cable Landing: Taiwan's landing stations are plain buildings near beaches. Keep it generic."},
	{"id": "flak", "brief": "Two sandbagged gun pits, each with a twin-barrelled anti-aircraft gun angled up toward the sea, a fire-control radar trailer and an ammunition bunker on a gravel pad, under a dusk sky.",
		"real": "Twin 35 mm towed anti-aircraft guns of the GDF type with a Skyguard-type fire-control radar unit, in army green."},
	{"id": "radar", "brief": "An air-defence radar site on a ridge: a steel lattice tower with a rectangular antenna, a white radome on a concrete plinth, an operations hut with lit windows, a chain-link fence, a red beacon on the tower.",
		"real": "An air-defense radar site: a radome and a rotating long-range array. Generic, not a specific site."},
	{"id": "sam", "brief": "An air-defence missile battery in a field: three launcher trucks with boxy canister packs raised toward the sea, a flat phased-array radar panel on a truck, a command van and a generator under camouflage nets.",
		"real": "Patriot battery: M903-type launcher trailers with four large canisters or 12–16 small PAC-3 MSE canisters, the AN/MPQ-65 radar's flat face, olive-drab vehicles."},
	{"id": "airbase", "brief": "An air base at dusk from the end of the runway: hardened aircraft shelters (low concrete arches), a control tower with a lit cab, one fighter on the apron, white and green runway edge lights.",
		"real": "A generic Taiwanese air base: hardened shelters and an F-16V on the apron. No real base layout."},
	{"id": "harbor", "brief": "A naval pier: a concrete quay with a crane, a moored patrol corvette, fuel tanks and a warehouse, lights along the quay reflected in still water.",
		"real": "Naval Port: a generic navy pier with a twin-hulled Tuo Chiang-class corvette moored."},
	{"id": "lab", "brief": "A compact research campus (Skirmish only): a glass-fronted laboratory with a satellite dish on the roof, a domed test chamber and lit windows.",
		"real": ""},
	{"id": "bunker", "brief": "Civil-defence shelter entrances: low concrete portals with heavy blast doors set into a grassy earth berm, ventilation shafts with grilles, a plain sign panel without text. People are inside.",
		"real": "Civil Defense Shelters: Taiwan marks public shelters with yellow signs. Use a plain yellow sign panel without text."},
	{"id": "decoy", "brief": "A fake air-defence site: inflatable dummies of two launchers and a radar under nets, laid out a little too neatly, with a small blower for the inflatables; up close a seam and a sagging corner give it away.",
		"real": "Decoy Site: the same idea with dummies of Patriot launchers."},
	{"id": "missile", "brief": "A coastal anti-ship missile battery on a bluff: two trucks each carrying a box of four missile canisters angled toward the sea, a radar mast and a command truck under camouflage nets.",
		"real": "Harpoon Coastal Defense System: trucks with four Harpoon canisters each."},
	{"id": "laser", "brief": "A high-energy laser on a squat, container-sized base: a large lensed beam director on a rotating mount, a generator and a cooling unit, a faint cyan glow at the lens.",
		"real": "Laser Counter-Drone: a truck- or container-mounted laser; generic."},
	{"id": "ewar", "brief": "An electronic-warfare station: two trucks with telescoping masts carrying flat panel antennas, a generator and cable runs, small emitter lights.",
		"real": "EW Jammer: generic truck-mounted jammers with mast antennas."},
	{"id": "ruin", "shown": "In the panel when a hex with ruins is selected.", "name": "Ruins (any site)", "brief": "What is left of a destroyed installation the morning after: a scorched footprint, low rubble and twisted steel where the buildings stood, a few dying fires and smoke.",
		"real": ""},
]

const AIRCRAFT := [
	{"id": "drone", "brief": "A high-flying surveillance drone in plan view: a slender fuselage with a bulbous sensor nose, very long thin wings and a twin tail, no cockpit.",
		"real": "WZ-7 Soaring Dragon: its distinctive joined wings forming a diamond in plan view, twin vertical tails, a rear engine intake on top."},
	{"id": "decoy", "brief": "A jet decoy built from a retired fighter, in plan view: small, swept wings, a nose intake, crude modifications.",
		"real": "A J-6 converted into a drone: the MiG-19-type swept wing, side-by-side twin engines in the tail, a nose intake."},
	{"id": "kitefang", "brief": "A small loitering munition in plan view: a blunt delta wing, short fuselage, vertical fins at the wingtips and a pusher propeller at the rear.",
		"real": "ASN-301: a delta-wing loitering munition with wingtip fins and a rear propeller."},
	{"id": "fighter", "brief": "A heavy twin-engine strike fighter in plan view: long nose, large swept wings, twin tails, engines set wide apart, missiles on the wing pylons.",
		"real": "J-16: the Flanker-family planform with a long nose, twin fins and wide-set engines."},
	{"id": "jammer", "brief": "The same heavy fighter converted for electronic warfare, in plan view: large jamming pods on the wingtips and under the fuselage.",
		"real": "J-16D: wingtip jamming pods and extra pods under the fuselage and intakes."},
	{"id": "aew", "brief": "An airborne early-warning plane in side view: a four-engine turboprop transport with a large flat disc radome above the fuselage.",
		"real": "KJ-500: the Y-9 airframe with a fixed (non-rotating) radar dome on top."},
	{"id": "bomber", "brief": "A large twin-jet missile bomber in plan view: long swept wings, engines at the wing roots, a solid nose, cruise missiles on underwing pylons. Old and slow-looking.",
		"real": "H-6K: the Tu-16-lineage bomber with a solid radar nose, engines at the wing roots and six underwing pylons."},
	{"id": "missile", "brief": "A cruise missile in side view: a cylindrical body with a pointed nose, small pop-out wings and tail fins.",
		"real": "A land-attack cruise missile of the CJ-10 class; generic."},
	{"id": "stealth", "brief": "A faceted stealth fighter in plan view: a long fuselage, canards, a delta wing and canted twin tails, every edge aligned.",
		"real": "J-20: long fuselage, canards, delta wing and canted twin tails."},
	{"id": "gunship", "brief": "An attack helicopter in side view: a narrow tandem-seat fuselage, stub wings with rocket pods, a long tail boom with a tail rotor, the main rotor drawn as a thin line.",
		"real": "Z-10: narrow tandem fuselage, stub wings with rocket and missile pods."},
	{"id": "interceptor", "name": "Player interceptor squadron", "brief": "The player's lightweight interceptor in plan view: a single engine and single tail, cropped delta wings, a bubble canopy and missiles on the wingtips.",
		"real": "F-16V: the F-16 planform (single fin, cropped delta wing, belly intake), without roundels."},
]

const SHIPS := [
	{"id": "frigate", "brief": "A small, fast missile corvette in side view: an angular stealthy superstructure, a gun on the bow, missile canisters amidships, a helicopter spot aft.",
		"real": "Tuo Chiang-class corvette: a twin-hulled catamaran with a broad angular superstructure and slanted missile launchers."},
	{"id": "droneboat", "name": "Drone boat", "brief": "A small uncrewed explosive boat in side view: a narrow speedboat hull, a low deck housing and an antenna mast.",
		"real": "An uncrewed surface vessel built in a fishing-boat yard; generic."},
	{"id": "carrier", "name": "Enemy aircraft carrier", "brief": "An aircraft carrier in side view: a ski-jump bow, a few parked aircraft on deck and the island superstructure.",
		"real": "A PLA Navy carrier of the Shandong type: ski-jump bow, island on the starboard side."},
	{"id": "landing_assault", "shown": "On the recognition card of an enemy landing group.", "name": "Assault ship", "brief": "The flagship of a landing group in side view: a big-deck amphibious assault ship with a full-length flat flight deck and the island.",
		"real": "Type 075 landing helicopter dock."},
	{"id": "landing_ship", "shown": "Not shown yet: a landing group's card shows its assault ship.", "name": "Landing ship", "brief": "A landing ship in side view with a forward superstructure and a helicopter deck aft, or a roll-on/roll-off ferry pressed into service.",
		"real": "Type 071 landing platform dock, or a requisitioned ro-ro ferry (no company livery)."},
	{"id": "landing_escort", "shown": "Not shown yet: a landing group's card shows its assault ship.", "name": "Escort destroyer", "brief": "A destroyer escort in side view: a sharp bow, a forward gun and vertical launch cells, a superstructure with flat radar panels and a helicopter pad aft.",
		"real": "Type 052D destroyer."},
	{"id": "ambient_container", "shown": "Not shown yet: civilian boats are scenery and can't be inspected.", "name": "Container ship", "brief": "A merchant container ship in side view: container stacks and the bridge aft. No company names.", "real": ""},
	{"id": "ambient_tanker", "shown": "Not shown yet: civilian boats are scenery and can't be inspected.", "name": "Tanker", "brief": "An LNG tanker in side view: the domed tanks and the bridge aft.", "real": ""},
	{"id": "ambient_cutter", "shown": "Not shown yet: civilian boats are scenery and can't be inspected.", "name": "Coast guard cutter", "brief": "A coast guard cutter in side view, with a diagonal hull stripe and no readable markings.", "real": ""},
	{"id": "ambient_ferry", "shown": "Not shown yet: civilian boats are scenery and can't be inspected.", "name": "Ferry", "brief": "An inter-island passenger ferry in side view, with rows of windows.", "real": ""},
	{"id": "ambient_fishing", "shown": "Not shown yet: civilian boats are scenery and can't be inspected.", "name": "Fishing boat", "brief": "A small fishing boat in side view with a wheelhouse and a row of squid-fishing lamps.", "real": ""},
]

const ICON_GLYPHS := {
	"supplies": "Supply crates (the build currency).", "research": "An atom or circuit (research points).",
	"turn": "A clock face (the turn counter).", "wave": "Three aircraft in formation (incoming raids).",
	"score": "A star (score).", "lock": "A padlock (locked).", "recon": "A crosshair or scope (recon flights).",
	"strike": "A jet diving (air strikes).", "repair": "A wrench (repairs).",
	"resolve": "A lantern (public resolve).", "ally": "A compass rose (allied support).",
	"intel": "A folder of papers (intelligence).", "stock": "Two interceptor missiles (interceptor stock).",
	"alert": "A warning triangle (alerts, ballistic missiles).", "landing": "Landing craft in a line (amphibious groups).",
	"cyber": "A terminal prompt (cyber operations).",
}

const ICON_EMBLEMS := {
	"plum": "A five-petal plum blossom (Taiwan, campaign).", "sun": "A sun disc with a ring (Japan, campaign).",
	"lantern": "A paper lantern (Tessera; civilians in the campaign).", "star": "A star over a wave (the Celestine Commonwealth; the PRC in the campaign).",
	"compass": "A four-point compass rose (the Hesperian Federation; the US in the campaign).", "rings": "Three linked rings (the Littoral Compact).",
	"wafer": "A silicon wafer of chip dies (TLW).", "grid": "A grid with a centre node (Harmony Grid).",
	"null": "A slashed circle (the Null Collective).",
}

const UI := [
	{"id": "menu_background", "name": "Title screen background", "size": Vector2(1920, 1080), "anchor": Vector2(960, 540), "brief": "Key art behind the title menu: the drawn title's scene painted: a dusk sky over a still sea, a silicon wafer rising behind an island's silhouette like a moon, a radar dome, a lighthouse and a city skyline on the island, a formation of four jets drawing one rainbow line. Keep the left half darker and calm: the title, story text and menu sit there. The fictional world (the Lantern Strait). 16:9; 3840×2160 is welcome."},
]

const MISSIONS := [
	{"id": "live_fire", "brief": "Before dawn over Taiwan's north coast: anti-aircraft tracer arcs rise from a hilltop battery toward small drone silhouettes, a radar dome on a ridge, the lights of a coastal city below. Tense and quiet: the first shots."},
	{"id": "quarantine", "brief": "Dawn at sea off a Taiwanese port: grey China Coast Guard cutters shadow an LNG carrier while a Taiwanese coast guard ship keeps pace, and two fighter jets streak overhead."},
	{"id": "cut_off", "brief": "Night: a city with half its lights out, the stacks of a gas power station, an empty LNG berth, a cable repair ship far out at sea, faint missile trails on the horizon."},
	{"id": "missile_night", "brief": "Ballistic missile trails falling through clouds and interceptors climbing to meet them, an air base with hardened shelters below, flashes on the horizon. A generic base, not a real one."},
	{"id": "crossing", "brief": "The Taiwan Strait at dawn from a coastal bluff: anti-ship missile trucks in the foreground, a line of amphibious ships and ferries on the horizon, helicopters low over the water."},
	{"id": "hold", "brief": "Night over the whole island from very high up: the lights of the coastal cities, scattered fires, interceptor trails and ships in the strait, the first light of dawn far to the east. Resolve, not despair."},
	{"id": "prologue", "name": "Prologue: Before Dawn", "brief": "Before dawn in a Taiwanese harbor town, seen from across an empty street: a lit convenience store on the corner, scooters parked outside, wet asphalt, and far out at sea the dark shapes of night fishing boats with their lamps switched off. Ordinary, quiet, about to change. A generic street with no real landmark and no brand names or logos."},
	{"id": "epilogue", "name": "Epilogue: Forty Days", "brief": "The small hours forty days later: night fishing boats strung out along a coast under rows of green lamps, the lights of a town behind them, a lone scooter on the harbor road, tape still crossed on a shop window. Calm and a little worn. A generic place with no real landmark."},
]

static var _all: Array = []
static var _by_id := {}
static var _slot_cache := {}


## Every slot, with its category defaults filled in.
static func all() -> Array:
	if _all.is_empty():
		_build()
	return _all


static func spec(slot: String) -> Dictionary:
	if _all.is_empty():
		_build()
	return _by_id.get(slot, {})


static func has_slot(slot: String) -> bool:
	return not spec(slot).is_empty()


## Ids of the slots in one category, in catalogue order.
static func ids(cat: String) -> Array:
	var out: Array = []
	for s in all():
		if s["cat"] == cat:
			out.append(s["id"])
	return out


static func _add(cat: String, e: Dictionary, name := "", real_name := "") -> void:
	var c: Dictionary = CATEGORIES[cat]
	var s := {"id": cat + "/" + String(e["id"]), "key": String(e["id"]), "cat": cat,
		"name": String(e.get("name", name if name != "" else String(e["id"]).capitalize())),
		"real_name": real_name, "brief": String(e.get("brief", "")).format(Palette.hexes()), "real": String(e.get("real", "")),
		"size": e.get("size", c.get("size", Vector2(32, 32))), "anchor": e.get("anchor", c.get("anchor", Vector2(16, 16))),
		"ppu": float(e.get("ppu", c.get("ppu", 4))), "view": c["view"], "shown": String(e.get("shown", c.get("shown", ""))),
		"states": e.get("states", c.get("states", [])), "extras": e.get("extras", c.get("extras", [])),
		"variants": int(e.get("variants", c.get("variants", 1))), "tint": bool(e.get("tint", cat == "icons")),
		"facing": false, "opaque": bool(c.get("opaque", false)), "mode": String(e.get("mode", "")),
		"person": String(e.get("person", ""))}
	_all.append(s)
	_by_id[s["id"]] = s


static func _build() -> void:
	_all.clear()
	_by_id.clear()
	for e in STRUCTURES:
		var k: String = e["id"]
		var fic := ""
		var real := ""
		if Defs.STRUCTURES.has(k):
			fic = Defs.STRUCTURES[k]["name"]
			real = RealNames.STRUCTURES.get(k, {}).get("name", "")
		_add("structures", e, fic, real if real != fic else "")
	for e in AIRCRAFT:
		var k: String = e["id"]
		var fic := ""
		var real := ""
		if k == "interceptor":
			fic = Defs.UNITS[k]["name"]
			real = RealNames.UNITS.get(k, {}).get("name", "")
		elif Defs.ENEMIES.has(k):
			fic = Defs.ENEMIES[k]["name"]
			real = RealNames.ENEMIES.get(k, {}).get("name", "")
		_add("aircraft", e, fic, real if real != fic else "")
	for e in SHIPS:
		var k: String = e["id"]
		var fic := ""
		var real := ""
		if Defs.UNITS.has(k):
			fic = Defs.UNITS[k]["name"]
			real = RealNames.UNITS.get(k, {}).get("name", "")
		_add("ships", e, fic, real if real != fic else "")
	# Glyphs, every one a white mask the game prints in the piece's ink: the sites, your units,
	# the enemy's aircraft and carriers, and the interface's glyphs and emblems.
	for k in Defs.STRUCTURES:
		var real: String = RealNames.STRUCTURES.get(k, {}).get("name", "")
		_add("icons", {"id": "structures/" + k, "mode": "structure", "brief": "The glyph for the %s, printed on its counter and its build key: the installation reduced to one or two bold shapes." % Defs.STRUCTURES[k]["name"]},
			Defs.STRUCTURES[k]["name"], real if real != Defs.STRUCTURES[k]["name"] else "")
	for k in Defs.UNITS:
		var real: String = RealNames.UNITS.get(k, {}).get("name", "")
		_add("icons", {"id": "units/" + k, "mode": "unit", "brief": "The glyph for %s, printed on its disc, nose or bow pointing up (the game turns it to the heading)." % Defs.UNITS[k]["name"]},
			Defs.UNITS[k]["name"], real if real != Defs.UNITS[k]["name"] else "")
	for k in Defs.ENEMIES:
		var real: String = RealNames.ENEMIES.get(k, {}).get("name", "")
		_add("icons", {"id": "enemies/" + k, "mode": "aircraft", "brief": "The glyph for the %s, printed on its red diamond, nose up (the game turns it to the heading)." % Defs.ENEMIES[k]["name"]},
			Defs.ENEMIES[k]["name"], real if real != Defs.ENEMIES[k]["name"] else "")
	_add("icons", {"id": "enemies/carrier", "mode": "carrier", "brief": "The glyph for the enemy carrier group, printed on its large diamond."}, "Carrier")
	for k in ICON_GLYPHS:
		_add("icons", {"id": "glyphs/" + k, "mode": "glyph", "brief": ICON_GLYPHS[k]}, "Glyph: " + k)
	for k in ICON_EMBLEMS:
		_add("icons", {"id": "emblems/" + k, "mode": "emblem", "brief": ICON_EMBLEMS[k]}, "Emblem: " + k)
	# Portraits: everyone who speaks in either mode.
	for k in Lore.PEOPLE:
		var p: Dictionary = Lore.PEOPLE[k]
		_add("portraits", {"id": k, "person": k, "brief": _portrait_brief(k, p, Lore.FACTIONS.get(p["faction"], {}))}, "%s, %s" % [p["name"], p["title"]])
	for k in Missions.PEOPLE:
		var p: Dictionary = Missions.PEOPLE[k]
		_add("portraits", {"id": k, "person": k, "brief": _portrait_brief(k, p, Missions.FACTIONS.get(p["faction"], {}))}, "%s, %s" % [p["name"], p["title"]])
	for e in UI:
		_add("ui", e)
	for e in MISSIONS:
		var m: Dictionary = Missions.MISSIONS.get(e["id"], {})
		_add("missions", e, e["name"] if e.has("name") else "Mission %d: %s" % [int(m.get("num", 0)), m.get("title", e["id"])])


## Look notes for each portrait. Everyone is invented: no real person's likeness.
const PORTRAIT_LOOKS := {
	"ardent": "Mid-forties air-defense officer, short greying hair, sleeves rolled on a dark uniform shirt, a headset round his neck and a paper coffee cup in reach. Dry, competent, running on no sleep.",
	"tamsin": "Coast guard commander in a navy foul-weather jacket with the collar up, hair tied back, sea spray, a steady gaze.",
	"solenne": "President in her early fifties, a former process engineer: a practical short haircut, reading glasses pushed up, a plain dark suit with a small lantern pin. Composed, under strain.",
	"haldane": "Chip-company chief executive in her late fifties: a silver bob, a sharp charcoal jacket, a small wafer-shaped gold pin. Confident and guarded.",
	"mara": "Night-shift process engineer in a white cleanroom suit with the hood down, safety glasses pushed up, a tired half-smile, magenta cleanroom light in the background.",
	"sol": "Fishmonger and pirate-radio host in their sixties: a round, laughing face, an apron over a floral shirt, big headphones and a microphone, market lights behind.",
	"kai": "Young protest organizer: messy hair, a hoodie with a paper-lantern pin, determined.",
	"marrane": "Veteran politician in their sixties, heavy-set, in a three-piece suit, wearing a measured half-smile.",
	"morai": "Elderly head of government in an immaculate grey high-collared suit with a small red pin. Still, patient, unreadable.",
	"kost": "Senior marshal in their fifties: stern, in a dark military uniform with red piping and invented insignia.",
	"varo": "Trade official in their forties: rimless glasses, an open-collar shirt under a suit, a wry look.",
	"sorei": "Bomber pilot in his late twenties, in a flight suit with the oxygen mask hanging loose and the helmet under his arm. Uncertain eyes.",
	"haskar": "Tech executive in a minimalist black turtleneck with a glowing earpiece and a smile that doesn't reach the eyes.",
	"ashdale": "Head of state in an election year: a campaign-ready smile, a tan suit, a blue tie, a podium edge in frame.",
	"whitlow": "Admiral in their fifties in a navy uniform with invented insignia and a white cap, binoculars on a strap, patient and wry.",
	"marchetti": "Trade official in their late forties: sleek, pearl earrings, holding a tablet with a chart. Brisk.",
	"halvorsen": "Veteran senator with white hair and a regional string tie: folksy and calculating.",
	"pryce": "Defense-company chief executive: an expensive suit, a glossy grin, a model missile on the desk behind.",
	"kemalu": "Diplomat in their fifties with a colourful patterned scarf and wire glasses. Calm.",
	"segfault": "Not a face: a hooded figure whose face is a glitching green terminal screen.",
	"duty": "Air force colonel in their forties at the air-defense operations center: a headset, operations screens reflected in their glasses, calm under pressure.",
	"cgcmdr": "Coast guard captain in their late forties: a dark blue jacket and cap, salt-weathered, on a ship's bridge at dawn.",
	"pilot": "F-16V squadron leader in their late thirties: flight suit and G-suit harness, helmet under the arm, a confident half-smile, flight-line lights behind.",
	"nsc": "Senior national-security official in their late fifties: a dark suit and tired eyes in a government office at night.",
	"mayor": "Deputy mayor in their early fifties wearing an emergency-management vest over a jacket, in a crisis room. Determined.",
	"grid": "Power-grid dispatcher in their early forties at a control console in front of a wall-sized grid display, short sleeves, a mug of tea.",
	"radio": "Overnight community-radio host in their sixties: a cardigan, headphones, a studio microphone, the warm lamps of a late-night studio behind.",
	"fisher": "Fishing-boat captain in their fifties: sun-darkened skin, a cap and a rain jacket, wheelhouse lights.",
	"engineer": "Chip process engineer in their early thirties: a cleanroom suit with the hood down, safety glasses, magenta cleanroom light in the background.",
	"liaison": "US liaison officer in their late thirties: an operational camouflage uniform without unit patches, a headset, focused.",
	"jsdf": "Japanese naval liaison officer in their forties in a working uniform without unit insignia, measured.",
	"plapilot": "A fighter pilot seen in the cockpit with the visor down and the oxygen mask on: the face stays hidden; we only know the callsign.",
	"clerk": "Convenience-store night clerk in her late twenties: a plain store polo with no logo under a cardigan, hair in a low ponytail, tired eyes, bright shelf lights behind.",
	"deckhand": "Indonesian fishing-boat deckhand in his thirties: a faded rain jacket and a knit cap, rope-worn hands, green deck-lamp light on the water behind.",
	"shopkeeper": "Breakfast-shop owner in her early forties: an apron over a sweater, sleeves pushed up, flour on her forearms, steam from a griddle behind. Calm and guarded.",
	"caregiver": "Indonesian live-in caregiver in her thirties: a headscarf and a cardigan, house keys on a lanyard, a small oxygen battery pack in one hand, warm stairwell light.",
	"student": "High-school student of sixteen in a plain track jacket with no crest, sitting on a hallway floor at night, her phone in her hand.",
}


static func _portrait_brief(id: String, p: Dictionary, f: Dictionary) -> String:
	var col: Color = f.get("color", Defs.PLAYER_COLOR)
	return "A dossier portrait of %s (%s, %s). %s A subtle rim light in the faction colour #%s." % [p["name"], p["title"], f.get("name", ""),
		PORTRAIT_LOOKS.get(id, ""), col.to_html(false).to_upper()]


# --------------------------------------------------------------------------------------------
# File names
# --------------------------------------------------------------------------------------------

## The slot a file key belongs to: "structures/city_port" -> "structures/city_port",
## "structures/harbor_damaged" -> "structures/harbor" (which parse() then rejects).
## A leading "real/" is ignored. Returns "" for a key that matches no slot.
static func slot_of(key: String) -> String:
	if _slot_cache.has(key):
		return _slot_cache[key]
	var k := key.trim_prefix("real/")
	var out := ""
	while true:
		if has_slot(k):
			out = k
			break
		var i := k.rfind("_")
		if i <= k.rfind("/"):
			break
		k = k.left(i)
	_slot_cache[key] = out
	return out


## Splits a file key into slot, facing, state and variant, and says whether the slot accepts it.
## Returns {"slot", "real", "facing" (-1 if none), "state" (one of the slot's states or extras, or
## ""), "variant" (1 = the plain file), "error" ("" when valid)}. No slot takes a facing, state or
## variant now (they belonged to the retired board sprites), so any suffix is an error.
static func parse(key: String) -> Dictionary:
	var out := {"slot": "", "real": key.begins_with("real/"), "facing": -1, "state": "", "variant": 1, "error": ""}
	var slot := slot_of(key)
	if slot == "":
		out["error"] = "no slot is called that (see docs/art/SLOTS.md)"
		return out
	out["slot"] = slot
	var s := spec(slot)
	var rest := key.trim_prefix("real/").substr(slot.length())
	var parts := rest.split("_", false)
	var i := 0
	if i < parts.size() and parts[i].length() == 2 and parts[i].begins_with("f") and parts[i][1].is_valid_int():
		if not s["facing"]:
			out["error"] = "this slot has no facing variants"
			return out
		out["facing"] = int(parts[i][1])
		if out["facing"] > 5:
			out["error"] = "facing must be f0 to f5"
			return out
		i += 1
	if i < parts.size() and (s["states"].has(parts[i]) or s["extras"].has(parts[i])):
		out["state"] = parts[i]
		i += 1
	if i < parts.size() and parts[i].is_valid_int() and s["variants"] > 1:
		out["variant"] = int(parts[i])
		if out["variant"] < 2 or out["variant"] > s["variants"]:
			out["error"] = "variants are numbered 2 to %d" % s["variants"]
			return out
		i += 1
	if i < parts.size():
		out["error"] = "unknown suffix \"_%s\" (allowed: %s)" % ["_".join(parts.slice(i)), allowed_suffixes(slot)]
	return out


## A readable list of the suffixes a slot accepts.
static func allowed_suffixes(slot: String) -> String:
	var s := spec(slot)
	var out: Array = []
	if s.get("facing", false):
		out.append("_f0…_f5")
	for st in s.get("states", []):
		out.append("_" + st)
	for ex in s.get("extras", []):
		out.append("_" + ex)
	if s.get("variants", 1) > 1:
		out.append("_2…_%d" % s["variants"])
	return "none" if out.is_empty() else ", ".join(out)


## Image size in pixels for a slot at its recommended scale (strips: one frame).
static func pixels(slot: String) -> Vector2i:
	var s := spec(slot)
	var v: Vector2 = s["size"] * s["ppu"]
	return Vector2i(roundi(v.x), roundi(v.y))
