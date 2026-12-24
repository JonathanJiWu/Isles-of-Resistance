class_name Palette
## The one source of the game's colours (the "Airshow Optimism" look). Every role colour lives here,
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
const ULTRAMARINE := Color("#1C2A9C")    # deep sky, the sea on night missions
const MEDAL_GOLD := Color("#F5C84C")     # the capital, rewards, scores, mission headings
const NEON_PINK := Color("#FF66BF")      # electronic warfare, the foundry, city signs
const AMBER := Color("#FFB340")          # warning and work lights, fires
const TEAL := Color("#4FD1C4")           # intel and research
const STEEL_SILVER := Color("#B9C6DB")   # Hesperia and its support
const GOOD := Color(0.49, 0.89, 0.53)    # gains, things going right
const TEXT := POSTER_WHITE
const TEXT_DIM := Color("#A9B3C9")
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

# --- The design language: two flat tones per surface, a navy contour on objects, flat shadows ---
const OUTLINE := Color("#121B57")
const SHADOW := Color("#0E1A6A")
const SHADOW_ALPHA := 0.32
## Object tones as [lit, shade], lit from the upper left.
const TONES := {
	"white": [Color("#FFFFFF"), Color("#C8D3F4")],
	"cobalt": [Color("#4B7BFF"), Color("#2147DA")],
	"ivory": [Color("#FFF4DC"), Color("#E8CDA8")],
	"crimson": [Color("#E0333F"), Color("#A8182C")],
	"gold": [Color("#FFD95E"), Color("#EFA42A")],
	"pink": [Color("#FF7EC8"), Color("#E2449F")],
	"peach": [Color("#FFD5B4"), Color("#F2A886")],
	"lavender": [Color("#FBDCEE"), Color("#868DE8")],
	"plains": [Color("#42BF94"), Color("#37B189")],
	"forest": [Color("#33AE86"), Color("#2BA27D")],
	"hills": [Color("#4BBC93"), Color("#41AF89")],
	"sand": [Color("#F6CBAB"), Color("#EDBB9B")],
}

# --- The sea in sunset light ---
const SEA_LIT := Color("#3A6CFF")
const SEA := Color("#2449E8")
const SEA_DEEP := Color("#1932BE")


## WCAG relative luminance of an sRGB colour.
static func luminance(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


## WCAG contrast ratio between two colours, 1 to 21.
static func contrast(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## The colour itself when it reads on bg at 4.5:1, else the least lightened version that does.
static func on_dark(c: Color, bg: Color = NIGHT_NAVY) -> Color:
	if contrast(c, bg) >= 4.5:
		return c
	for i in range(1, 51):
		var x := c.lerp(Color(1, 1, 1, c.a), i / 50.0)
		if contrast(x, bg) >= 4.5:
			return x
	return Color(1, 1, 1, c.a)


## The colour itself when it reads on poster paper at 4.5:1, else the least darkened version that does.
static func on_paper(c: Color) -> Color:
	if contrast(c, PAPER) >= 4.5:
		return c
	for i in range(1, 51):
		var x := c.lerp(Color(0, 0, 0, c.a), i / 50.0)
		if contrast(x, PAPER) >= 4.5:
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
