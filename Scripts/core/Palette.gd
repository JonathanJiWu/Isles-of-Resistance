class_name Palette
## The one source of the game's colours (the "Command Table" look). Every role colour lives here,
## with the colour maths the interface and the art pipeline share; everything else refers to these
## names. See docs/superpowers/specs/2026-12-24-art-direction-design.md.

# --- Roles: each colour has one job ---
const COBALT := Color("#2A5BFF")         # the player: Tessera's sites, units, buttons, friendly accents
const COBALT_FILL := Color("#1F48D8")    # filled controls under poster-white text
const POSTER_WHITE := Color("#F4EEDC")   # text, information, poster paper
const SIGNAL_RED := Color("#E8352E")     # the attackers, threats, alerts
const ALERT_FILL := Color("#C8231F")     # filled alert bands under poster-white text
const CRIMSON := Color("#9E1B2A")        # enemy shading
const NIGHT_NAVY := Color("#0B1430")     # panels, screen covers, the night grade
const MEDAL_GOLD := Color("#F5C84C")     # the capital, rewards, scores, mission headings
const NEON_PINK := Color("#FF66BF")      # electronic warfare, the foundry, city signs
const AMBER := Color("#FFB340")          # warning and work lights, fires
const TEAL := Color("#4FD1C4")           # intel and research
const STEEL_SILVER := Color("#B9C6DB")   # Hesperia and its support
const GOOD := Color(0.49, 0.89, 0.53)    # gains, things going right
const TEXT := POSTER_WHITE
const TEXT_DIM := Color("#A9B3C9")
const TEXT_OFF := Color("#9098AB")       # a disabled key's legend: 3:1 on the key
const PAPER := POSTER_WHITE
const INK := NIGHT_NAVY

# --- Keys of the other factions, kept as they were (the on-screen key of each faction is in Lore and Missions) ---
const SEA_GREEN := Color(0.45, 0.9, 0.6)       # the Littoral Compact
const FACTION_PINK := Color(1.0, 0.45, 0.75)   # the Harmony Grid, and Japan in the campaign
const LIME := Color(0.75, 1.0, 0.45)           # the Null Collective and cyber operations
const HALBERD_GREY := Color(0.7, 0.75, 0.85)   # Halberd Dynamics

## Roles by the names texts use for them (see tags() and hexes()).
const NAMED := {"cobalt": COBALT, "red": SIGNAL_RED, "gold": MEDAL_GOLD, "pink": NEON_PINK, "amber": AMBER, "teal": TEAL,
	"silver": STEEL_SILVER, "good": GOOD, "white": POSTER_WHITE, "navy": NIGHT_NAVY, "text": TEXT, "dim": TEXT_DIM}

## The prismatic ramp ("wafer light"): the player's trails and shots, the foundry. Always seen whole.
const RAMP := [Color("#E23A3A"), Color("#F08A2B"), Color("#F5D44A"), Color("#4FCB8E"), Color("#38B6E0"), Color("#6A5CE6")]
## The interface's stripe band and the signature on every player object: red, orange, gold, white, cobalt.
const BAND := [Color("#E8352E"), Color("#F08A2B"), Color("#F5C84C"), Color("#F4EEDC"), Color("#2A5BFF")]

# --- The board: a relief model printed in muted inks, lit by one lamp from the north-west ---
const SEA_NW := Color("#10204C")         # the sea's ink in the north-west...
const SEA_SE := Color("#0A1636")         # ...and in the south-east, the deep
const SHELF_OUTER := Color("#0F2152")    # the outer shelf
const SHELF_INNER := Color("#152F68")    # the inner shelf, the shallows
const RIM_OUTER := Color("#3A58A2")      # the shelves' lit rims
const RIM_INNER := Color("#5174C4")
const SOUNDING := Color("#8EA9F0")       # dotted soundings
const SWELL := Color("#B6C6F2")          # the engraved swell
const BONE := Color("#ECE6D6")           # the coastline, names, civil faces
const EARTH_EDGE := Color("#1E2A23")     # the island's edge
const SHADOW_INK := Color("#01030A")     # every shadow on the table
const ROAD := Color("#D9D0B4")           # roads, printed at 62 %
const ACETATE := Color("#9DB0E6")        # haze and overcast: a tinted sheet over the board
const INKS := {
	"beach": Color("#958B70"), "plains": Color("#4C6B58"), "forest": Color("#3F5E4C"), "hills": Color("#646F5B"),
	"mountain": Color("#797B73"), "town": Color("#596161"), "mainland": Color("#5E5A50"),
}

# --- The title: the wafer at dusk ---
const DUSK_TOP := Color("#060B22")       # the sky at the top of the screen
const DUSK_GLOW := Color("#DDA07A")      # ...and at the horizon
## The dusk sky from the top of the screen down to the horizon: [fraction of the way down, colour].
const DUSK_SKY := [[0.0, DUSK_TOP], [0.3, Color("#0D1539")], [0.52, Color("#171E4A")], [0.66, Color("#252855")],
	[0.76, Color("#3D355E")], [0.85, Color("#584266")], [0.92, Color("#8C616A")], [0.97, Color("#B98172")], [1.0, DUSK_GLOW]]
const DUSK_SEA := [Color("#1A1E4D"), Color("#050A1E")]   # the still sea at the horizon and at the foot of the screen
const DUSK_LAND := Color("#070D1D")                      # the island's silhouette
## The wafer's thin film, in bands from its left edge to its right: teal, steel blue, blue, violet,
## mauve, grey and teal again.
const WAFER_FILM := [Color("#6F7F80"), Color("#5F8A96"), Color("#5E89A6"), Color("#6383AE"), Color("#7178AA"),
	Color("#7E6E95"), Color("#82718A"), Color("#807C86"), Color("#637F87"), Color("#4F7D8D")]

# --- The pieces: a printed face on a laminated tile ---
const COBALT_TILE := Color("#2450E6")    # the player's tiles: deep enough for a white glyph
## Each material's face and the ink printed on it. The hostile face is signal red deepened so a white
## glyph reads at 4.5:1; "back" is the grey side of a destroyed site's counter.
const MATERIALS := {
	"military": {"face": COBALT_TILE, "ink": Color.WHITE},
	"civil": {"face": BONE, "ink": INK},
	"capital": {"face": MEDAL_GOLD, "ink": INK},
	"foundry": {"face": Color("#C93A88"), "ink": Color.WHITE},
	"friendly": {"face": COBALT_TILE, "ink": Color.WHITE},
	"hostile": {"face": Color("#D93228"), "ink": Color.WHITE},
	"chit": {"face": AMBER, "ink": INK},
	"back": {"face": Color("#7C8394"), "ink": Color("#161B28")},
}

# --- The console: machined metal, keycaps, lamps and printed paper ---
const METAL_TOP := Color("#1C2544")
const METAL_FOOT := Color("#10172D")
const SEAM := Color("#060A17")
const KEY_TOP := Color("#2E375A")
const KEY_FOOT := Color("#1D243F")
const KEY_COBALT_TOP := Color("#2F5CF0")
const KEY_COBALT_FOOT := Color("#1E44D2")
const LAMP_RED := Color("#CC281C")       # an annunciator's core, dark enough for poster-white text
const PAPER_TOP := Color("#ECE5D2")
const PAPER_FOOT := Color("#DDD4BD")
## The lightest point of a console module (its brushed metal at the brightest, as
## ConsoleStyle.lightest("module") gives it), rounded up: text on the console is measured against it.
const CONSOLE_LIGHT := Color("#343C58")


## A tile's edge: its face colour darkened by half.
static func edge_of(face: Color) -> Color:
	return face.darkened(0.5)


## WCAG relative luminance of an sRGB colour.
static func luminance(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


## WCAG contrast ratio between two colours, 1 to 21.
static func contrast(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## The colour itself when it reads on bg at 4.5:1, else the least lightened version that does. By
## default bg is the console's lightest point, so the text also reads on the darker readouts and on
## night navy.
static func on_dark(c: Color, bg: Color = CONSOLE_LIGHT) -> Color:
	if contrast(c, bg) >= 4.5:
		return c
	for i in range(1, 51):
		var x := c.lerp(Color(1, 1, 1, c.a), i / 50.0)
		if contrast(x, bg) >= 4.5:
			return x
	return Color(1, 1, 1, c.a)


## The colour itself when it reads on paper at 4.5:1, else the least darkened version that does:
## measured against the printed paper's darker end (PAPER_FOOT), so it reads across the sheet.
static func on_paper(c: Color, bg: Color = PAPER_FOOT) -> Color:
	if contrast(c, bg) >= 4.5:
		return c
	for i in range(1, 51):
		var x := c.lerp(Color(0, 0, 0, c.a), i / 50.0)
		if contrast(x, bg) >= 4.5:
			return x
	return Color(0, 0, 0, c.a)


## A colour along the prismatic ramp, t from 0 (red) to 1 (violet).
static func ramp_at(t: float) -> Color:
	var f := clampf(t, 0.0, 1.0) * (RAMP.size() - 1)
	var i := int(floor(f))
	if i >= RAMP.size() - 1:
		return RAMP[RAMP.size() - 1]
	var w := f - i
	return RAMP[i] if w == 0.0 else RAMP[i].lerp(RAMP[i + 1], w)


## Role colours by name, as "#rrggbb" readable on the dark panels (or on paper when paper is true), for
## BBCode held in constants: write [color={gold}]...[/color] there and show text.format(Palette.tags()).
static func tags(paper := false) -> Dictionary:
	var out := {}
	for k in NAMED:
		out[k] = "#" + (on_paper(NAMED[k]) if paper else on_dark(NAMED[k])).to_html(false)
	return out


## Role colours by name as "#RRGGBB", exactly, for text that quotes them (art briefs and prompts write
## "teal ({teal})" and fill it with text.format(Palette.hexes())).
static func hexes() -> Dictionary:
	var out := {}
	for k in NAMED:
		out[k] = "#" + NAMED[k].to_html(false).to_upper()
	return out


## A BBCode colour tag around text, readable on the dark panels (or on paper when paper is true).
static func bb(c: Color, text: String, paper := false) -> String:
	var col := on_paper(c) if paper else on_dark(c)
	return "[color=#%s]%s[/color]" % [col.to_html(false), text]
