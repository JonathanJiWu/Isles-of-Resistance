class_name ArtSlots
extends RefCounted
## The catalogue of art slots: every picture the game can take from an image file instead of
## drawing it procedurally. Each slot has a canvas (in world units), an anchor, the states and
## extras it accepts, and the brief an artist works from. Art.gd loads the files; the art kit
## (tools/art_kit.gd) turns this catalogue into templates, reference renders, a checker and
## docs/art/SLOTS.md. See docs/ART_GUIDE.md.
##
## World units: 1 unit is 1 screen pixel at 100% zoom on the 1600×900 reference screen. The
## camera zooms from 0.55× to 1.9× and the window scales with the screen, so images are made at
## `ppu` pixels per unit (4 by default: a 96×112 canvas is a 384×448 image).

const PPU_MIN := 2.0
const PPU_MAX := 8.0

## The view each category is drawn in. Prompts and the guide build on these.
const VIEWS := {
	"oblique": "Top-down oblique (3/4) view: the ground is seen from straight above and not foreshortened; walls, towers and masts rise straight up the image; the south faces of buildings (the walls facing the viewer) are visible. Moonlight from the upper left; shadows fall to the lower right.",
	"top": "Plan view from directly above, nose or bow pointing right (east), centered on the canvas, straight and level. Moonlight from the upper left.",
	"tile": "Ground seen from directly above, filling a pointy-top hexagon. Even, soft light with no strong cast shadows; daylight colours (the game grades tiles to night).",
	"decal": "Ground mark seen from directly above, soft edges fading to transparent.",
	"fx": "An animation as a horizontal strip of square frames, left to right, centered in each frame.",
	"icon": "Flat UI icon, centered on a square canvas, readable at 24 pixels.",
	"portrait": "Head-and-shoulders portrait on a square canvas; the game crops it to a circle.",
	"keyart": "Illustration at the stated aspect ratio; the game crops to fit.",
}

## Category defaults. `size` and `anchor` are in world units (UI categories: pixels).
const CATEGORIES := {
	"structures": {"title": "Structures", "size": Vector2(96, 112), "anchor": Vector2(48, 72), "ppu": 4, "view": "oblique",
		"states": ["damaged", "critical", "ruin"], "extras": ["anim", "lights"],
		"shown": "On the map, centered on its hex (a hex is 59 × 68 units). About 50–200 pixels tall on screen."},
	"aircraft": {"title": "Aircraft", "size": Vector2(48, 48), "anchor": Vector2(24, 24), "ppu": 4, "view": "top",
		"states": [], "extras": ["anim"],
		"shown": "On the map, rotated to the heading; also as UI icons, nose up. About 25–90 pixels across on screen."},
	"ships": {"title": "Ships", "ppu": 4, "view": "top", "states": [], "extras": [],
		"shown": "On the map, rotated to the heading; also as UI icons."},
	"terrain": {"title": "Terrain tiles", "size": Vector2(64, 72), "anchor": Vector2(32, 36), "ppu": 4, "view": "tile",
		"states": [], "extras": [], "variants": 4,
		"shown": "Every hex of that terrain. The game maps the hexagon (corner radius 34.5 units, centered) onto the tile; pixels outside it are not shown."},
	"decals": {"title": "Ground decals", "ppu": 4, "view": "decal", "states": [], "extras": [],
		"shown": "Marks left on the map by the fighting, scaled to the size of the blast."},
	"fx": {"title": "Effects", "ppu": 2, "view": "fx", "states": [], "extras": [], "strip": true,
		"shown": "Played once where something explodes, scaled to the size of the blast."},
	"icons": {"title": "UI icons", "size": Vector2(32, 32), "anchor": Vector2(16, 16), "ppu": 4, "view": "icon",
		"states": [], "extras": [],
		"shown": "Build bar, info panel, briefings, threat list: 24–52 pixels at 1600×900."},
	"portraits": {"title": "Portraits", "size": Vector2(64, 64), "anchor": Vector2(32, 32), "ppu": 4, "view": "portrait",
		"states": [], "extras": [],
		"shown": "Radio calls, briefings, decisions and the Intel Archive, in a circle 44–56 pixels across with a ring in the faction colour."},
	"ui": {"title": "Menus", "ppu": 1, "view": "keyart", "states": [], "extras": [],
		"shown": "The title screen."},
	"missions": {"title": "Mission art", "size": Vector2(1280, 720), "anchor": Vector2(640, 360), "ppu": 1, "view": "keyart",
		"states": [], "extras": [],
		"shown": "The top of the mission briefing (cropped to a wide banner) and a thumbnail in the campaign list; the prologue and epilogue pictures head their pages."},
}

## What the damage states show, unless a slot says otherwise. Made from the intact image (same
## layout, framing and light), e.g. by painting over it or with image-to-image generation.
const DAMAGE := {
	"damaged": "The same site, same layout and framing, after a strike: scorched ground, a broken roof or two, small fires, smoke, debris. Still clearly working.",
	"critical": "The same site, same layout and framing, badly hit: parts collapsed, large fires, thick smoke, wreckage. Barely holding on.",
	"ruin": "What is left of the site after it is destroyed: a scorched footprint, low rubble and twisted steel where the buildings stood, a few dying fires. Low and flat, nothing tall.",
}

## Structures whose layout points at the water (east in the image). The game mirrors the art
## for sites whose water lies to the west, unless a facing variant (_f0 ... _f5) is supplied.
const FACING := ["flak", "sam", "harbor", "missile", "power", "cable", "city_port"]

## Hex directions for facing variants (_f0 ... _f5): where the nearest water lies.
const FACING_NAMES := ["east", "north-east", "north-west", "west", "south-west", "south-east"]

# --------------------------------------------------------------------------------------------
# Slots. "name" is filled from the game's own tables where one exists. "brief" describes the
# shared art (used in both modes); "real" describes the campaign look, for an optional
# real/ version of the file.
# --------------------------------------------------------------------------------------------

const STRUCTURES := [
	{"id": "capital", "brief": "The seat of government in a dense downtown block: a low civic hall with a gold-roofed central pavilion or dome on a plaza, two or three office towers behind it, lit windows, street lights along the avenues. The grandest site on the map, with gold (#FFD166) accent lights.",
		"damage": "Damaged: fires in a few windows, a scorched plaza, one tower broken. Critical: towers collapsed, rubble and fires.",
		"real": "Taipei: a generic composite of a dense East Asian capital, with glass towers, a civic hall with a traditional hip roof and a broad boulevard. No identifiable real building."},
	{"id": "city", "name": "City (any style)", "brief": "A city district on a street grid: a mix of residential towers and lower blocks, lit windows, street lights and a couple of neon signs. Used for every city that has no style-specific image below.",
		"real": "A Taiwanese city: dense mid-rise blocks with metal window grilles and rooftop additions, arcaded shophouse fronts, neon shop signs without legible text. Generic, no identifiable building."},
	{"id": "city_towers", "name": "City: modern towers", "brief": "A modern district: four to six residential and office towers of varied heights in glass and concrete, lit windows, rooftop water tanks, a street grid with traffic lights.",
		"real": "Taiwanese high-rise apartments and office towers; generic."},
	{"id": "city_oldtown", "name": "City: old quarter", "brief": "An old quarter: a temple with a sweeping curved tile roof and red columns, rows of two- and three-storey shophouses with arcaded fronts, one taller modern block, lanterns strung across a lane.",
		"real": "A Taiwanese old street: an ornate temple roof with dragon ridge decorations, arcaded shophouses (ting-a-kha) and red lanterns. Generic, no identifiable temple."},
	{"id": "city_port", "name": "City: port town", "brief": "A port town on the waterfront: concrete quays with two container cranes and stacked containers on the water side (right of the image), warehouses and a few towers inland, harbor lights.",
		"real": "A Taiwanese port city waterfront: gantry cranes, container stacks without company names, fishing boats in a basin."},
	{"id": "foundry", "name": "Chip foundry", "brief": "A semiconductor fab campus: two long, windowless white cleanroom buildings with rows of rooftop air handlers and exhaust stacks, a glass office block, chillers and a gas yard, a soft magenta (#FF66BF) glow at night. Reads as high-tech and precious. In Skirmish this is TLW Fab 18 (Tessera Lithographic Works).",
		"real": "Hsinchu Science Park: a generic fab campus. No company names or logos."},
	{"id": "power", "brief": "A gas-fired power station on the coast: a turbine hall, two tall stacks with red aviation lights, two white LNG storage tanks and a jetty reaching toward the water (right of the image). Amber security lights.",
		"real": "West Coast LNG Power Station: a generic combined-cycle gas plant with an LNG receiving terminal."},
	{"id": "cable", "brief": "A cable landing station: a small fenced, windowless equipment building, a relay mast, and a cable trench or beach manhole running into the surf on the water side (right of the image). Deliberately unremarkable; amber lights.",
		"real": "North-east Cable Landing: Taiwan's landing stations are plain buildings near beaches. Keep it generic."},
	{"id": "flak", "brief": "Two sandbagged circular gun pits, each with a twin-barrelled anti-aircraft gun angled up toward the water side (right), a fire-control radar trailer and an ammunition bunker on a gravel pad. Teal (#4FD1C4) perimeter lights.",
		"real": "Twin 35 mm towed anti-aircraft guns of the GDF type with a Skyguard-type fire-control radar unit, in army green."},
	{"id": "radar", "brief": "A tall steel lattice tower carrying a rectangular rotating antenna (the tallest element of the site), a white radome on a concrete plinth, an operations hut with green-lit windows, and a hexagonal chain-link fence. Optional _anim: the antenna turning, 8–16 frames of one rotation. Optional _lights: the red aviation beacon on the tower.",
		"real": "An air-defense radar site: a radome and a rotating long-range array. Generic, not a specific site."},
	{"id": "sam", "brief": "An air-defense missile battery: three truck or trailer launchers with boxy canister packs raised to about 40° toward the water side (right), a flat phased-array radar panel on a truck tilted up, a command van and a generator under camouflage nets, on gravel. Teal perimeter lights.",
		"real": "Patriot battery: M903-type launcher trailers with four large canisters or 12–16 small PAC-3 MSE canisters, the AN/MPQ-65 radar's flat face, olive-drab vehicles."},
	{"id": "airbase", "brief": "A dark asphalt runway crossing the hex diagonally from lower left to upper right (about 30°) with white centreline dashes and threshold bars, a taxiway, two hardened aircraft shelters (low concrete arches), a control tower with a lit cab and one parked fighter. White and green runway edge lights.",
		"real": "A generic Taiwanese air base: hardened shelters and an F-16V on the apron. No real base layout."},
	{"id": "harbor", "brief": "A naval pier on the water side (right of the image): a concrete quay with a crane, a moored patrol corvette, fuel tanks and a warehouse, teal lights along the quay.",
		"real": "Naval Port: a generic navy pier with a twin-hulled Tuo Chiang-class corvette moored."},
	{"id": "lab", "brief": "A compact research campus (Skirmish only): a glass-fronted laboratory with a satellite dish on the roof, a domed test chamber, cyan-lit windows and a small car park.",
		"real": ""},
	{"id": "bunker", "brief": "Civil-defense shelter entrances: two or three low concrete portals with heavy blast doors set into a grassy earth berm, ventilation shafts with grilles and a lit sign panel. Reads as hardened, with people inside.",
		"real": "Civil Defense Shelters: Taiwan marks public shelters with yellow signs. Use a plain yellow sign panel without text."},
	{"id": "decoy", "brief": "A fake air-defense site: inflatable or plywood dummies of two launchers and a radar under nets, laid out a little too neatly, with a small generator and a blower for the inflatables. At a glance it passes for a missile battery; up close, seams and a sagging corner give it away.",
		"real": "Decoy Site: the same idea with dummies of Patriot launchers."},
	{"id": "missile", "brief": "A coastal anti-ship missile battery on a bluff: two trucks each carrying a box of four missile canisters angled toward the sea (right of the image), a radar mast and a command truck under camouflage nets.",
		"real": "Harpoon Coastal Defense System: trucks with four Harpoon canisters each."},
	{"id": "laser", "brief": "A high-energy laser turret on a squat, container-sized base: a large lensed beam director on a rotating mount, a power generator and a cooling unit with fans, and a cyan glow at the lens. Optional _lights: the lens glow.",
		"real": "Laser Counter-Drone: a truck- or container-mounted laser; generic."},
	{"id": "ewar", "brief": "An electronic-warfare station: two trucks with telescoping masts carrying flat panel antennas, a generator and cable runs, small magenta emitter lights. Optional _lights: the emitters.",
		"real": "EW Jammer: generic truck-mounted jammers with mast antennas."},
	{"id": "ruin", "name": "Ruins (any structure)", "states": [], "extras": [], "brief": "What is left of a destroyed installation: a scorched oval of ground, scattered concrete slabs and twisted steel, a few small fires dying out. Low and flat, nothing tall. Used for any structure without its own _ruin image.",
		"real": ""},
]

const AIRCRAFT := [
	{"id": "drone", "brief": "A slow, high-flying surveillance drone: a slender fuselage with a bulbous sensor nose, very long thin wings and a twin tail, no cockpit. Grey with red (#FF595E) accents on the wingtips.",
		"real": "WZ-7 Soaring Dragon: its distinctive joined wings forming a diamond in plan view, twin vertical tails, a rear engine intake on top."},
	{"id": "decoy", "brief": "A cheap jet decoy built from a retired fighter: small, swept wings, a nose intake, crude repainting with red accents. It should look like a fighter that has seen better days.",
		"real": "A J-6 converted into a drone: the MiG-19-type swept wing, side-by-side twin engines in the tail, a nose intake."},
	{"id": "kitefang", "brief": "A small loitering munition: a blunt delta wing, short fuselage, vertical fins at the wingtips and a pusher propeller at the rear. Dark red-grey. Optional: no lights needed; the game adds a blinking seeker light.",
		"real": "ASN-301: a delta-wing loitering munition with wingtip fins and a rear propeller."},
	{"id": "fighter", "brief": "A heavy twin-engine strike fighter: long nose, large swept wings, twin tails, engines set wide apart, missiles on the wing pylons. Grey camouflage with red accents.",
		"real": "J-16: the Flanker-family planform with a long nose, twin fins and wide-set engines, in grey low-visibility camouflage."},
	{"id": "jammer", "brief": "The same heavy fighter airframe converted for electronic warfare: large jamming pods on the wingtips and under the fuselage, no cannon. Red accents.",
		"real": "J-16D: wingtip jamming pods and extra pods under the fuselage and intakes."},
	{"id": "aew", "brief": "An airborne early-warning plane: a four-engine turboprop transport with a large flat disc radome above the fuselage. Grey with red accents.",
		"real": "KJ-500: the Y-9 airframe with a fixed (non-rotating) radar dome on top."},
	{"id": "bomber", "brief": "A large twin-jet missile bomber: long swept wings, engines at the wing roots, a glazed or solid nose, cruise missiles on underwing pylons. Old and slow-looking; grey with red accents.",
		"real": "H-6K: the Tu-16-lineage bomber with a solid radar nose, engines at the wing roots and six underwing pylons."},
	{"id": "missile", "brief": "A slim cruise missile: a cylindrical body with a pointed nose, small pop-out wings and tail fins. Light grey with a red nose band. Leave the tail clear: the game draws the exhaust flame behind it.",
		"real": "A land-attack cruise missile of the CJ-10 class; generic."},
	{"id": "stealth", "brief": "A dark, faceted stealth fighter: a long fuselage, canards, a delta wing and canted twin tails, every edge aligned, matte charcoal with a faint red edge glow. It must read as hard to see.",
		"real": "J-20: long fuselage, canards, delta wing and canted twin tails."},
	{"id": "gunship", "brief": "An attack helicopter from above: a narrow tandem-seat fuselage, stub wings with rocket pods, a long tail boom with a tail rotor. Leave the main rotor out: the game spins a rotor blur over it, unless you supply gunship_anim with the rotor (4–8 frames).",
		"real": "Z-10: narrow tandem fuselage, stub wings with rocket and missile pods."},
	{"id": "interceptor", "name": "Player interceptor squadron", "brief": "The player's lightweight interceptor: a single engine and single tail, cropped delta or trapezoid wings, a bubble canopy and missiles on the wingtips. Light grey with teal (#4FD1C4) accents. Also used for the plane parked at airbases and the strike flights.",
		"real": "F-16V: the F-16 planform (single fin, cropped delta wing, belly intake) in Taiwan's grey camouflage, without roundels."},
]

const SHIPS := [
	{"id": "frigate", "size": Vector2(48, 24), "anchor": Vector2(24, 12), "brief": "A small, fast missile corvette: an angular stealthy superstructure, a gun on the bow, missile canisters amidships, a helicopter spot aft and teal deck markings.",
		"real": "Tuo Chiang-class corvette: a twin-hulled catamaran with a broad angular superstructure and slanted missile launchers."},
	{"id": "droneboat", "name": "Drone boat (one hull)", "size": Vector2(16, 8), "anchor": Vector2(8, 4), "brief": "One small uncrewed explosive boat: a narrow speedboat hull, a low deck housing and an antenna mast, an orange warhead marking at the bow. The game draws three of them in a vee with bow waves.",
		"real": "An uncrewed surface vessel built in a fishing-boat yard; generic."},
	{"id": "carrier", "name": "Enemy aircraft carrier", "size": Vector2(64, 32), "anchor": Vector2(32, 16), "brief": "An aircraft carrier: a ski-jump bow (pointing right), deck markings and a few parked aircraft, the island superstructure on the starboard side (the lower edge of the image). Red accent lights.",
		"real": "A PLA Navy carrier of the Shandong type: ski-jump bow, island on the starboard side."},
	{"id": "landing_assault", "name": "Assault ship", "size": Vector2(40, 12), "anchor": Vector2(20, 6), "brief": "The flagship of a landing group: a big-deck amphibious assault ship with a full-length flat flight deck, helicopter spots and the island on the starboard side.",
		"real": "Type 075 landing helicopter dock."},
	{"id": "landing_ship", "name": "Landing ship", "size": Vector2(24, 8), "anchor": Vector2(12, 4), "brief": "A landing ship with a forward superstructure and a helicopter deck aft, or a civilian roll-on/roll-off ferry pressed into service. Two of these sail with each group.",
		"real": "Type 071 landing platform dock, or a requisitioned ro-ro ferry (no company livery)."},
	{"id": "landing_escort", "name": "Escort destroyer", "size": Vector2(20, 8), "anchor": Vector2(10, 4), "brief": "A destroyer escort: a sharp bow, a forward gun and vertical launch cells, a superstructure with flat radar panels and a helicopter pad aft.",
		"real": "Type 052D destroyer."},
	{"id": "ambient_container", "name": "Container ship", "size": Vector2(32, 8), "anchor": Vector2(16, 4), "brief": "A merchant container ship: colourful container stacks, the bridge aft. Background traffic; no company names.", "real": ""},
	{"id": "ambient_tanker", "name": "Tanker", "size": Vector2(32, 8), "anchor": Vector2(16, 4), "brief": "An LNG or oil tanker: LNG spheres or a pipe deck, the bridge aft. Background traffic.", "real": ""},
	{"id": "ambient_cutter", "name": "Coast guard cutter", "size": Vector2(20, 6), "anchor": Vector2(10, 3), "brief": "A white coast guard cutter with a diagonal hull stripe and no readable markings.", "real": ""},
	{"id": "ambient_ferry", "name": "Ferry", "size": Vector2(16, 6), "anchor": Vector2(8, 3), "brief": "An inter-island passenger ferry: white, with rows of windows.", "real": ""},
	{"id": "ambient_fishing", "name": "Fishing boat", "size": Vector2(12, 4), "anchor": Vector2(6, 2), "brief": "A small fishing boat with a wheelhouse and squid-fishing lamps.", "real": ""},
]

const TERRAIN := [
	{"id": "deep", "name": "Deep water", "brief": "Overlay for open-sea hexes over the animated ocean: dark blue with a faint swell, 35–50% opacity so the sea shows through.", "real": ""},
	{"id": "shallow", "name": "Shallows", "brief": "Overlay for coastal water: turquoise over sand with ripples and the odd rock, 50–65% opacity.", "real": ""},
	{"id": "beach", "name": "Beach", "brief": "Sand with a wet edge, tide lines and pebbles.", "real": ""},
	{"id": "plains", "name": "Grassland", "brief": "Grass and small fields in varied greens, field boundaries, a footpath.", "real": "Taiwan's western plain: rice paddies and fields."},
	{"id": "forest", "name": "Forest", "brief": "A dense subtropical canopy from above in varied greens with a few clearings.", "real": ""},
	{"id": "hills", "name": "Hills", "brief": "Rolling hills with terraced plantations and scrub.", "real": "Tea terraces on Taiwan's hills."},
	{"id": "mountain", "name": "Mountains", "brief": "High rocky ground: ridges, scree and patches of cloud forest.", "real": "The Central Range."},
	{"id": "mainland", "name": "Mainland (foreign coast)", "brief": "The far shore across the strait, which the player cannot use: dark, built up, desaturated, with scattered lights. It must look clearly different from the playable land.", "real": "Fujian's coast."},
	{"id": "ocean", "name": "Open sea (seamless)", "size": Vector2(256, 256), "anchor": Vector2(128, 128), "variants": 1,
		"brief": "A seamless, tileable texture of the open sea at night under all the hexes: dark navy with a long swell and faint highlights, no foam lines or objects that would repeat visibly. It drifts slowly; the game adds moving wave crests and neon glints on top. Unlike the hex tiles it is shown as painted, without grading.", "real": ""},
]

const DECALS := [
	{"id": "scorch", "size": Vector2(40, 28), "anchor": Vector2(20, 14), "brief": "A blackened burn mark: an irregular oval with soft edges and a few darker specks, semi-transparent."},
	{"id": "crater", "size": Vector2(12, 12), "anchor": Vector2(6, 6), "brief": "A small bomb crater: a dark pit with a lighter raised rim and spattered soil."},
]

const FX := [
	{"id": "explosion", "size": Vector2(96, 96), "anchor": Vector2(48, 48), "duration": 0.6, "brief": "A fireball: a white-hot flash, an expanding orange ball that rolls into dark smoke, sparks. 8–16 frames. The game still adds flying debris and sparks."},
	{"id": "demolition", "size": Vector2(160, 160), "anchor": Vector2(80, 80), "duration": 1.2, "brief": "An installation blowing up: a big flash, a shockwave ring on the ground and a tall rolling fireball turning into a smoke column. 12–24 frames."},
	{"id": "airburst", "size": Vector2(32, 32), "anchor": Vector2(16, 16), "duration": 0.5, "brief": "A flak shell bursting in the air: a quick orange flash and a small black puff that lingers. 6–10 frames."},
	{"id": "splash", "size": Vector2(48, 48), "anchor": Vector2(24, 24), "duration": 0.6, "brief": "A miss landing in the sea: a white column of spray and a spreading ring of foam. 8–12 frames."},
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
	{"id": "menu_background", "name": "Title screen background", "size": Vector2(1920, 1080), "anchor": Vector2(960, 540), "brief": "Key art behind the title menu: a moonlit archipelago at night seen from high above at a slant, a lit capital on the coast, searchlights and radar sweeps, distant contrails over a dark sea. Keep the left half darker and calm: the title, story text and menu sit there. The fictional world (the Lantern Strait), not a real coastline. 16:9; 3840×2160 is welcome."},
	{"id": "logo", "name": "Title logo", "size": Vector2(1200, 360), "anchor": Vector2(600, 180), "brief": "The ISLES OF RESISTANCE logotype on a transparent background: bold geometric letters in the spirit of the game's font (Chakra Petch), white with RESISTANCE in teal (#4FD1C4) and a faint neon glow. It replaces the two lines of title text."},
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
		"real_name": real_name, "brief": String(e.get("brief", "")), "real": String(e.get("real", "")),
		"size": e.get("size", c.get("size", Vector2(32, 32))), "anchor": e.get("anchor", c.get("anchor", Vector2(16, 16))),
		"ppu": float(e.get("ppu", c.get("ppu", 4))), "view": c["view"], "shown": String(c.get("shown", "")),
		"states": e.get("states", c.get("states", [])), "extras": e.get("extras", c.get("extras", [])),
		"variants": int(e.get("variants", c.get("variants", 1))), "strip": bool(c.get("strip", false)),
		"duration": float(e.get("duration", 0.6)), "tint": bool(e.get("tint", false)),
		"facing": cat == "structures" and FACING.has(String(e["id"])), "mode": String(e.get("mode", "")),
		"person": String(e.get("person", "")), "damage": String(e.get("damage", ""))}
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
	for e in TERRAIN:
		_add("terrain", e)
	for e in DECALS:
		_add("decals", e)
	for e in FX:
		_add("fx", e)
	# UI icons: structures, units, enemies (full colour), glyphs and emblems (white masks the
	# game tints).
	for k in Defs.STRUCTURES:
		var real: String = RealNames.STRUCTURES.get(k, {}).get("name", "")
		_add("icons", {"id": "structures/" + k, "mode": "structure", "brief": "Icon for the %s in the build bar and info panel: the installation itself, simplified, in the same three-quarter view as on the map." % Defs.STRUCTURES[k]["name"]},
			Defs.STRUCTURES[k]["name"], real if real != Defs.STRUCTURES[k]["name"] else "")
	for k in Defs.UNITS:
		var real: String = RealNames.UNITS.get(k, {}).get("name", "")
		_add("icons", {"id": "units/" + k, "mode": "unit", "brief": "Icon for %s in the info panel and briefings, nose or bow pointing to the upper right." % Defs.UNITS[k]["name"]},
			Defs.UNITS[k]["name"], real if real != Defs.UNITS[k]["name"] else "")
	for k in Defs.ENEMIES:
		var real: String = RealNames.ENEMIES.get(k, {}).get("name", "")
		_add("icons", {"id": "enemies/" + k, "mode": "aircraft", "brief": "Icon for the %s in the threat list and info panel, nose up." % Defs.ENEMIES[k]["name"]},
			Defs.ENEMIES[k]["name"], real if real != Defs.ENEMIES[k]["name"] else "")
	_add("icons", {"id": "enemies/carrier", "mode": "carrier", "brief": "Icon for the enemy carrier group."}, "Carrier")
	for k in ICON_GLYPHS:
		_add("icons", {"id": "glyphs/" + k, "mode": "glyph", "tint": true, "brief": ICON_GLYPHS[k]}, "Glyph: " + k)
	for k in ICON_EMBLEMS:
		_add("icons", {"id": "emblems/" + k, "mode": "emblem", "tint": true, "brief": ICON_EMBLEMS[k]}, "Emblem: " + k)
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
	"mara": "Night-shift process engineer in a white cleanroom suit with the hood down, safety glasses pushed up, a tired half-smile in magenta cleanroom light.",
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
	"radio": "Overnight community-radio host in their sixties: a cardigan, headphones, a studio microphone, warm late-night studio light.",
	"fisher": "Fishing-boat captain in their fifties: sun-darkened skin, a cap and a rain jacket, wheelhouse lights.",
	"engineer": "Chip process engineer in their early thirties: a cleanroom suit with the hood down, safety glasses, magenta light.",
	"liaison": "US liaison officer in their late thirties: an operational camouflage uniform without unit patches, a headset, focused.",
	"jsdf": "Japanese naval liaison officer in their forties in a working uniform without unit insignia, measured.",
	"plapilot": "A fighter pilot seen in the cockpit with the visor down and the oxygen mask on: the face stays hidden; we only know the callsign.",
	"clerk": "Convenience-store night clerk in her late twenties: a plain store polo with no logo under a cardigan, hair in a low ponytail, tired eyes, bright shelf lights behind.",
	"deckhand": "Indonesian fishing-boat deckhand in his thirties: a faded rain jacket and a knit cap, rope-worn hands, green deck-lamp light on the water behind.",
	"shopkeeper": "Breakfast-shop owner in her early forties: an apron over a sweater, sleeves pushed up, flour on her forearms, steam from a griddle behind. Calm and guarded.",
	"caregiver": "Indonesian live-in caregiver in her thirties: a headscarf and a cardigan, house keys on a lanyard, a small oxygen battery pack in one hand, warm stairwell light.",
	"student": "High-school student of sixteen in a plain track jacket with no crest, sitting on a hallway floor at night, her face lit by the phone in her hand.",
}


static func _portrait_brief(id: String, p: Dictionary, f: Dictionary) -> String:
	var col: Color = f.get("color", Defs.PLAYER_COLOR)
	return "%s (%s, %s). %s Rim light in the faction colour #%s." % [p["name"], p["title"], f.get("name", ""),
		PORTRAIT_LOOKS.get(id, ""), col.to_html(false).to_upper()]


# --------------------------------------------------------------------------------------------
# File names
# --------------------------------------------------------------------------------------------

## The slot a file key belongs to: "structures/harbor_f3_damaged" -> "structures/harbor".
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
## Returns {"slot", "real", "facing" (-1 if none), "state" ("" | damaged | critical | ruin |
## anim | lights), "variant" (1 = the plain file), "error" ("" when valid)}.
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
