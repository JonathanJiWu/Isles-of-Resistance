# Art direction: Airshow Optimism (design)

Date: 2026-12-24. Status: waiting for the owner's approval.

## Intent

Isles of Resistance moves from its teal-on-navy night look to a bright, confident 80s–90s future: cobalt skies, poster white and signal red, prismatic light trails and cassette-era stripe graphics. The owner assembled the reference board (aviation with rainbow contrails, radar scopes and neon fog, red-white-blue sportswear, home-front posters, VHS and computer packaging) and described the mood as "very overly optimistic 90s, red, white and blue, some propaganda". The working name is **Airshow Optimism**: a crowd looking up at a display team on a clear evening, without naming a country.

Why now: every one of the 158 art slots is still procedural (`Assets/art` holds only a README), the art is going to be produced anyway, and the Godot 4.8 upgrade is waiting on `main` without a version bump. The new look and the engine upgrade ship together as one release.

## Decisions

Made by the owner:

- **Approach C, Layered** (see Approaches): a bright map, cassette-sleeve interface, propaganda only in the world's own media.
- **More optimism, colours that pop, iconic objects** (after the first mockups): objects are abstracted to their essence in one design language (see Design language), and the whole look is brighter and more saturated.
- **Tone:** a sincere, hopeful look. Satire appears only in in-world media (ads, news, recruiting posters) and only aimed up, at institutions, PR language and corporate absurdity, never at ordinary people or suffering (WORLD.md tone rule 4).

Proposed defaults, adopted unless the owner changes them:

- **Campaign (Defend Taiwan):** the same interface, light and palette. In-world media there is limited to civil-defence notices and plain news imagery; faction propaganda and satirical ads stay in Skirmish. Campaign `real/` aircraft and ships keep realistic low-visibility grey.
- **Time of day:** sunset hour, the sun on the horizon: bright, warm and saturated. It replaced blue hour after the owner asked for more optimism.
- **Enemy colour:** signal red. Red is never decoration on the map.
- **Tessera's colours:** cobalt and gold (WORLD.md currently says teal and gold).

Calls made while writing this spec, after a scan of the code and a review; the owner can overrule any:

- Blue means only the player: intel and research move to teal, Hesperia and its support to steel silver.
- Small red point lights that follow real conventions and status red (low health, alerts) stay; all other red leaves the map.
- Night missions get a darker version of the same palette, set by the time in the mission's date.
- Map labels and site signs use Barlow Condensed SemiBold.
- Cream paper is used only where no game information is colour-coded: the story pages and the Intel Archive's documents. Briefings and directives stay on navy panels.
- In the campaign, procedural aircraft and ships use a low-visibility grey livery; procedural structures keep the shared look without decorative stripes.
- The title background is sunset key art, not a poster.
- Until poster pictures exist (see Open question), in-world media styles the surfaces that exist today.

Open question for the owner: **poster pictures in Skirmish.** Nothing in Skirmish can show a picture today except the title background (mission art is campaign-only). Showing faction posters and satirical ads as pictures needs new poster slots, a place on screen for them (for example the Intel Archive and the wave report), and slogans in both modes. That adds art beyond the ~239 images and reverses the "no new slots" non-goal, so it waits for the owner's decision; the groundwork does not depend on it.

## Goals

1. The game reads as Airshow Optimism on every screen: map, interface, vehicles, sites, portraits and in-world media.
2. Colour carries meaning first: blue is the player, red is the attacker, white is information, gold is reward.
3. The map stays as readable as today at the sizes the game shows (sites 50–200 px tall, aircraft 25–90 px, icons 24–52 px, portraits 44–56 px).
4. A half-finished art set still looks whole: the procedural fallbacks are recoloured to the new palette, so any mix of supplied and procedural images matches.
5. The art guide, slot briefs and art kit describe the new style precisely enough that images from generators or different artists stay consistent across about 239 images.

## Non-goals

- No gameplay, balance or rules changes.
- No new art slots, sizes, anchors or camera changes.
- No new audio, music or localisation work.
- No change to which elements the game draws itself (labels, signs, health bars, rings, shadows, contrails, wakes).

## Anti-goals (failure even if everything technically works)

- The war looks cheerful, or the map looks like a toy.
- Friend and foe become harder to tell apart, for anyone, including colour-blind players.
- Propaganda that mocks ordinary people, victims or suffering, or any side's poster presented as the truth.
- Real flags, national insignia, unit markings, landmarks, brand logos or real people in any image.
- A release that mixes the old teal look and the new look.
- A HUD that competes with the map for attention.

## Constraints

- **Content rules** (docs/ART_GUIDE.md, docs/WORLD.md): no text in images; no flags, insignia or real markings; no identifiable real buildings; invented people only; grounded and serious, not gory; no faction simply good or evil; enemy art menacing through shape and red light, never caricature.
- **Avoid the flag shapes:** no stars-and-stripes arrangements, and no white sun with twelve rays on blue (the emblem on Taiwan's flag). Poster sunbursts are fine in other colours or with a different ray count and shape.
- **Fixed technical contract:** camera and projection, every slot's size and anchor, 4 px per unit, what the game draws, the art kit's checks (docs/ART_GUIDE.md "Requirements" sections).
- **Renderer:** GL Compatibility, which also runs through Direct3D's software renderer on machines without a graphics card; effects must stay cheap.
- **Fonts:** SIL Open Font License only, shipped with their licence text (as `Assets/fonts/OFL.txt` does now) and listed in THIRD-PARTY-NOTICES.
- **Releases:** the version in `project.godot` changes only when the owner says so; a version change on `main` publishes a release.
- **Tests:** every existing check stays green (script check, unit tests, the input playtest, the art kit check and the art test, the Windows smoke test). Tests are updated where they assert the old colours, never weakened.

## Approaches

| Approach | Map | Interface | Propaganda | Trade-off |
| --- | --- | --- | --- | --- |
| A. Poster Day | Daylight, flat screenprint, two or three inks, halftone | Poster paper everywhere | Everywhere, the map included | Most striking; loses the lights, signs and glow the game draws; damage and threats hard to read in flat ink; the largest code change |
| B. Blue Hour Airshow | Painterly airbrush, prismatic light on everything | Glossy chrome and gradients | Menus and documents | Closest to the board's photos; hardest to keep consistent across many images; rainbow everywhere stops meaning "the player" |
| **C. Layered (chosen)** | Sunset hour, flat iconic objects; prismatic light only on the player's trails and the foundry | Cassette-sleeve panels and stripe bands | Only the world's own media | Keeps the map readable and the story grounded; semi-flat art is the easiest to keep consistent; a moderate code change |

C was chosen because it puts each part of the board where it works best: the map gets the airshow light, the interface gets the stripes and data blocks, and the propaganda can be loud without making the war itself look cheerful.

## Design

### Pillars

1. **Look up.** The sky is cobalt and the mood is hopeful: an airshow crowd, not a bunker.
2. **Light is the hero.** Trails, glints and stripes carry the colour; surfaces stay simple. The prismatic light is Tessera's own: the island makes the world's chips, and a silicon wafer shines in these colours.
3. **Red, white and blue each have one job.** Blue is the player, red is the attacker, white is information.
4. **The posters promise; the story tells the truth.** The loudest optimism belongs to in-world media.
5. **Readable at a glance.** Bold silhouettes and clear light-dark contrast at the sizes the game shows.

### Design language

Every object is built the same way, so a radar, a jet and a skyline read as one family.

- **One kit of shapes:** circles, rounded boxes, triangles and capsules, with corners rounded to about a fifth of the short side.
- **Two flat tones per surface,** lit from the upper left. No gradients on objects; gradients belong to light, glows, the sky and the trails.
- **A crisp navy contour** (`#121B57`, 1.5 px at map scale) on objects: sites, vehicles and icons. Terrain features (trees, hills, mountains, fields) have no contour, so objects stand out from the land.
- **Flat shadows,** offset down and right, night navy at 32 %.
- **The five-band stripe** (red, orange, gold, white, cobalt) appears once on every player object: a wall, a fin, a hangar door.
- **Essence over detail:** no window grids, rivets or panel lines. A tower is a box with lit floor bands; a radar is a dome and a mast.
- **Iconic silhouettes:** every site and aircraft reads from its outline alone at its smallest size.

Object tones, taken from the 2026-12-24 mockups:

| Surface | Lit | Shade |
| --- | --- | --- |
| White: player sites and aircraft | `#FFFFFF` | `#C8D3F4` |
| Cobalt | `#4B7BFF` | `#2147DA` |
| Ivory: enemy aircraft and ships | `#FFF4DC` | `#E8CDA8` |
| Crimson: enemy accents | `#E0333F` | `#A8182C` |
| Gold: the capital | `#FFD95E` | `#EFA42A` |
| Pink: EW, the foundry, signs | `#FF7EC8` | `#E2449F` |
| Peach: roofs | `#FFD5B4` | `#F2A886` |
| Lavender: mountains | `#FBDCEE` | `#868DE8` |
| Plains, forest, hills | `#42BF94`, `#33AE86`, `#4BBC93` | `#37B189`, `#2BA27D`, `#41AF89` |
| Sand | `#F6CBAB` | `#EDBB9B` |

### Palette

Values were sampled from the reference board and tuned for the dark map. They may be fine-tuned once after the style test; the roles may not change.

| Role | Name | Hex | Replaces |
| --- | --- | --- | --- |
| The player: Tessera's sites, units, buttons, friendly UI accents | Cobalt | `#2A5BFF` (outlined in white on the map) | Teal `#4FD1C4` |
| Text, information, light panels, poster paper | Poster white | `#F4EEDC` | Pale blue-white text |
| The attackers, threats, alerts | Signal red | `#E8352E` | Red `#FF595E` |
| Enemy shading | Crimson | `#9E1B2A` | `#8C1C2B` |
| Map and panel ground | Night navy | `#0B1430` | Dark blue-grey panels |
| Blue-hour sky and sea | Ultramarine | `#1C2A9C` | Night navy and slate |
| The capital, rewards, scores, mission headings | Medal gold | `#F5C84C` | Gold `#FFD166` |
| Electronic warfare, the foundry, city signs | Neon pink | `#FF66BF` | Unchanged |
| Warning and work lights, fires | Amber | `#FFB340` | Unchanged |
| The player's trails and shots, the foundry, stripe bands | Prismatic ramp | `#E23A3A` `#F08A2B` `#F5D44A` `#4FCB8E` `#38B6E0` `#6A5CE6` | White contrails |
| Intel and research | Teal | `#4FD1C4` (kept on purpose) | Blue (`Defs.INTEL`) |
| Hesperia and its support (on-screen key colour) | Steel silver | `#B9C6DB` | Blue |

Rules:

- **Blue means the player and nothing else.** Intel and research move from blue to teal; Hesperia, its arms shipments and other "allies" chips move from blue to steel silver. Radar coverage drawn for the player stays cobalt.
- **Red is never decoration on the map.** No red surfaces, stripes or accents on the player's sites or scenery (the lighthouse's band becomes white and cobalt). Two kinds of red stay because they read as lights, not as a side: small point lights that follow real conventions (aviation warning lights on masts, port navigation lights on aircraft and ships), and status red (low health, alerts). Decorative red appears only inside multi-colour stripe bands and in in-world posters.
- The prismatic ramp is always seen whole (as bands or a gradient, or a white core with spectral fringes), never one hue alone.
- Body text meets WCAG AA contrast (4.5:1) against its panel; large headings at least 3:1.
- Friend and foe also differ by shape and ring, not colour alone.
- Navigation lights (`#FF4D4D` / `#66FF80`) stay as they are.
- Every role colour comes from one source in code; no role colour is typed as a literal anywhere else (including BBCode `[color]` tags).

### Faction and category colours (on-screen keys)

These drive emblems, portrait rims, panel borders and chips. In-world art may use a faction's full colour pair (see In-world media).

| Faction (Skirmish / campaign) | Key colour | In-world colours |
| --- | --- | --- |
| Tessera / Taiwan (the player) | Cobalt `#2A5BFF` | Cobalt and gold |
| Celestine Commonwealth / PRC (the attacker) | Signal red `#E8352E` | Crimson and ivory |
| Hesperian Federation / US | Steel silver `#B9C6DB` | Navy and white |
| Littoral Compact | Sea green, as now | Sea green |
| Japan (campaign), Harmony Grid | Pink, as now | As now |
| Civilians, TLW | Gold, as now | As now |
| Null Collective, Halberd Dynamics | Lime and grey, as now | As now |

### Light and time of day

- The map is at **sunset hour**: the sun sits on the western horizon, the light is bright, warm and saturated, and the strait is cobalt. It is the most hopeful hour that still has lights coming on.
- **Key light:** low, warm sunlight from the upper left (north-west), so cast shadows still fall to the lower right and the current templates hold.
- **Shadows:** flat and cool, night navy (`#0E1A6A`) at 32 %; never black, never blurred on objects.
- **Sea:** bright cobalt, `#3A6CFF` where the light falls, `#2449E8`, `#1932BE` in the deep, with white swells and pink-gold glints; shallows lighter.
- **Lights:** windows, beacons and the glow overlays still show, as accents rather than the main event.
- **Terrain tiles** are still painted in even daylight; the game's grade warms and saturates them instead of darkening them.
- **The grade stays per element**, as the night grade is now: no screen-wide tint, filter or post-process. Supplied structure images are drawn as painted, and the art test checks their pixels.
- **The clock still matters.** Many missions are set at night (02:05, 21:15, 23:00). Dusk, dawn and day missions get full sunset light; night missions a darker version of the same palette, so a briefing's time never contradicts the map.
- The menu background and mission art use the same light.

### Typography

| Role | Font | Notes |
| --- | --- | --- |
| Headings, buttons, the logo | Barlow Condensed, Bold and ExtraBold; italic where it should feel fast | Capitals with wide letter spacing |
| Body text, briefings, dialogue | Barlow, Regular and SemiBold | Sentence case |
| Numbers, the HUD, radar tags | Chakra Petch (already bundled) | Kept for continuity |
| Map labels and site signs | Barlow Condensed SemiBold | Narrow, so names collide less on a crowded map |

All three are SIL OFL. Exact sizes and spacing are left to the builder, within the readability rules above; the label and sign overlap tests must keep passing without loosening them.

Barlow lacks some symbols the game's text uses (→ ← ◆ ▶), and no bundled font has ▸ ◂ ★ ☆ ✓ ✗ ✔ today (they depend on the player's system fonts). Every font therefore falls back to Chakra Petch and then to Noto Sans Symbols 2 (SIL OFL), so every character in the game renders on every system.

### Interface

- **Panels** are cassette sleeves: night navy, square corners or one clipped corner, with a thin stripe band (red, orange, gold, white, cobalt) along the top or across a corner.
- **Buttons:** solid cobalt with poster-white capitals; on hover, white with cobalt text; disabled, navy with grey text. Keyboard focus stays a gold ring.
- **Data blocks:** small capital labels over large numbers, split by hairline rules.
- **Radar look:** the threat list and the map's rings, lines and tags take the vector style of an air-traffic scope, in cobalt and white with red for threats.
- **Alerts:** a signal-red band with white text. Nothing else in the interface is solid red.
- **Paper documents:** the story pages and the Intel Archive's documents sit on cream poster paper (`#F4EEDC`) inked in navy. Any role or faction colour shown on paper uses its paper ink: the same hue darkened until it reaches 4.5:1 on the paper, derived in code from the one palette source, never typed separately.
- **Briefings and directives** stay on navy panels, because their colours carry game information (effects marked good, bad or warning; the speaker's faction). They get a cream header strip naming the sender for the document feel, and effect lines keep a symbol (+, −, !) as well as their colour.
- **HUD:** the same components, kept dark and quiet over the map.
- **Motion:** stripes slide in and numbers count up; nothing bounces. Existing "skip animations" and animation-speed settings keep working.

### Vehicles (aircraft and ships)

- Display-team machines: clean, glossy silhouettes, large flat colour areas, a few crisp panel lines, one sharp highlight along the spine, soot only near engines. Plan view, nose or bow to the right, as now.
- **Player aircraft:** white with cobalt blocks and one thin prismatic cheat line. **Enemy aircraft and warships:** gunmetal and ivory with crimson blocks. **Civilian ships:** faded cream, teal and rust, dimmer and simpler than warships.
- **Drawn by the game:** the player's contrails and missile trails use the prismatic ramp; enemy trails are white smoke with a red engine glow; wakes as now.
- No roundels, numbers, flags or unit badges; colour blocks are shapes, never emblems.
- Campaign `real/` versions keep each real type's shape in realistic low-visibility grey, and so does the procedural drawing of aircraft and ships during the campaign (a grey livery from the palette source), so supplied and procedural vehicles match. Friend and foe still read from the game's rings, trails and lights.

### Platforms (sites and terrain)

- A world's-fair air base in sunset light: white concrete, cobalt panels, striped hangars, glowing glass, drawn in the design language.
- Military sites (radar, flak, SAM, airbase, missile battery, EW site): white radomes and dishes, cobalt roofs, ramp-coloured stripes on aprons and blast walls.
- Capital and cities: neon towers in light haze, lit tops and warm streets; never a real skyline.
- The foundry: iridescent glass halls, the brightest prismatic object on the map.
- Power station, cable landing, harbor: clean industrial shapes with colour-block bands.
- Damage and ruins: soot, fire, twisted steel, still lit; never casualties.
- Terrain: calm, slightly simplified ground (green ridges, terraced hills, pale beaches), low detail so sites stand out.
- Every site reads as itself at 50 px tall from silhouette alone; sign spots stay clear.
- Campaign: procedural structures keep this look without the decorative stripes. `real/` structure images show the real equipment's own colours (olive, concrete) under the same light, with cobalt lights as the only role colour.

### Characters (37 portraits)

- 80s airbrush advertising: smooth gradients, glossy highlights, a saturated rim light in the speaker's faction colour.
- Pilots and crews: colour-block flight jackets and helmets; mirrored visors reflecting sky, radar or a prismatic trail.
- Officials and executives: 90s tailoring with one colour-block accent in their faction's colours.
- Ordinary people: 90s casual wear in sun-faded colours, drawn with the same warmth as officials.
- At 44–56 px: big shapes, one rim light, one highlight. Fine airbrush detail only in large art.
- No flags or insignia on clothing or helmets. Invented people only.

### In-world media

| Voice (WORLD.md) | Look |
| --- | --- |
| Hesperia: HNN and Halberd Dynamics ads | Full Airshow Optimism in navy, white and red: jets, sunbursts, gloss, breathless cheer |
| Tessera: LPB and civil defence | Earnest public-information posters in cobalt, cream and gold: shelters, water, checking on neighbours |
| The Commonwealth: CCB | Calm, heroic and gentle in crimson and ivory: soft sunrise light, smiling crowds |
| Strait Talk, the Null Collective | Photocopied, hand-cut, off-register |

- **Where it shows today:** the news ticker (each outlet's items carry its own tag colour and type), the Intel Archive's documents (on paper, with each voice's letterhead treatment), the story pages, and the campaign's mission art (news photographs and civil-defence posters).
- **Any poster picture is painted wordless**; the game sets slogans in its own type, so each mode can change them. Poster pictures in Skirmish are the open question above.
- Campaign: civil-defence notices and plain news imagery only.

### World bible

- Tessera: teal and gold becomes **cobalt and gold** in WORLD.md; the campaign's Taiwan faction uses the same cobalt.
- Hesperia keeps navy and white in the world bible; its on-screen key colour is steel silver, because navy disappears on the night-navy interface.
- The player guide's "neon night look" (docs/GAME_GUIDE.md) is rewritten for the new look.

## What stays fixed

Camera and projection; all 158 slots' sizes, anchors and scale; what the game draws itself; every slot optional with procedural fallbacks; the content rules; readability checks (icons at 24 px, portraits at 44 px).

## Work breakdown

### 1. Code groundwork (needs no art)

From a scan of the codebase on 2026-12-24; line numbers are where things stood then and counts are approximate.

1. **One palette source.** Role colours are copied today: teal in 6 places (`Defs.gd:31`, `UITheme.gd:8`, `Lore.gd:7`, `Missions.gd:15`, `MainMenu.gd:245`, `tools/art_kit.gd:775`), gold in 7, red in 3. Pink has no constant and is typed at about 25 sites (Installations, UITheme, HUD, MainMenu, TutorialCoach, Game). 112 BBCode `[color=#…]` tags hold hex values (HUD 49, HowToPlayPanel 23, Game 17, DebriefPanel 12, others), and two are built at runtime (`HUD.gd:817`, `DirectivePanel.gd:65`). All role colours move to one source that every use refers to. Material colours in procedural drawing (concrete, asphalt, foliage, rust) stay local.
2. **Interface theme and fonts.** `UITheme.gd` (constants 5–10, `init()` 18–113 with about 25 literals) becomes the new theme: panels, stripe band, buttons, focus ring, sliders, tooltips, scrollbars, progress bars. The 43 `UITheme.box(Color(…))` calls with literal backgrounds (HUD 24, MainMenu 5, others) and the copied primary-button styles (`HUD.gd:353-355, 673-679`, `MainMenu.gd:371-372`) move onto theme styles; the end-turn button's red and gold states (`HUD.gd:356, 660-666`) follow the alert and reward roles. Fonts: add Barlow and Barlow Condensed under `Assets/fonts` with their licence; `UITheme.gd:21-26` loads them; the 86 `font_bold`/`font_semibold` uses in 22 files map onto the new roles; map labels (`MapView.gd:220`, `Installations.gd:241`, `StructureNode.gd:49, 101, 135`) use Barlow Condensed; Chakra Petch stays for numbers.
3. **Title screen.** `MainMenu.gd`: the text title (240–247: "RESISTANCE" in teal with a glow) takes the new logotype treatment; the pink kicker line (222) and the news ticker (169–188, and the HUD's at 168–189) take the theme; the live archipelago background (34–121) and its vignette shader (135–152) take the sunset grade.
4. **Map grade.** `MapView.gd` `night()` (43–46: darken by 0.4, then 24 % toward navy) becomes the sunset grade behind its 27 call sites, with a darkness parameter driven by the mission clock (mission times in `Missions.gd`). Overlays that are not graded today (coast glow 138–139, rim light 166–167, grid 216, labels 222–239, mainland lights 269, lamps 380–381, villages 397–417, lighthouse 190–192) are retuned to match. Season tints (`EnvGen.gd:16-22`) stay as a secondary tint. The plug-in tile path (99–102, art.json `"grade"`) keeps working.
5. **Sea.** `Shaders/ocean.gdshader`: the `deep_color`/`light_color` uniforms (navy defaults that code never sets) and the baked cyan crests and magenta/cyan reflections (36–39) move to ultramarine with pink glints. The shader is created in `Game.gd:83-95` and `MainMenu.gd:59-67`; `tools/art_kit.gd`'s `OCEAN_BG` copies the deep colour.
6. **Lights, fog and covers.** Searchlights, halos and the `_lights` overlay (`StructureNode.gd:192-193, 245-248, 302-309`), beacons, lighthouse beam and cloud shadows (`AmbientLayer.gd:127-130, 218-254`), and `Installations.gd` `glow()`/`perimeter()` are retuned for the bluer ground. Navy fog of war (`FogView.gd:35, 47`), screen covers (`Transition.gd:12`, `Modal.gd:26`, `StoryPanel.gd:40`), the clear colour and boot splash (`project.godot:18, 54`) move to night navy `#0B1430`.
7. **Trails and shots.** `AircraftNode.gd:100-105` (white contrail at alpha 0.12): player aircraft get prismatic trails, enemy aircraft white smoke with a red engine glow. `Game.gd` battle effects (1357–1455: flak 1383, laser cyan 1389, EW pink 1393–1394, cannon cyan 1403, enemy guns 1407/1433) and floating text (1473–1569): the player's shots use the ramp. `Effects.gd:121` (dust ring) follows the player colour. Wakes stay.
8. **Procedural fallbacks.** `Installations.gd` (about 197 literals: teal perimeter lights 398–790, `RED_LIGHT` 18 uses, pink, the gold dome 1069), `Icons.gd` (player fill 99, enemy constants 5–9, structure icons 229–390), `AmbientLayer.gd`, `LandingNode.gd`, `CarrierNode.gd`, `DecalLayer.gd` and the terrain in `MapView.gd`: role colours come from the palette source, player sites become white and cobalt, and red follows the red rule above.
9. **Faction and category colours.** `Lore.gd:6-15` and `Missions.gd:14-20` per the faction table (`Lore.faction()` 652–655 falls back to Missions); `UITheme.kind_color()` (162–174), `UITheme.person_emblem()` (189–198), `Defs.ESCALATION` (231–241), the HUD's resource chips (120–127), `DebriefPanel.gd:61`, `StructureNode.name_color` (80–85), and faction-coloured panel borders (`BriefingPanel.gd:15`, `DirectivePanel.gd:15`, `HUD.gd:1359`). Blue for intel and research (`Defs.INTEL`, `HUD.gd:121, 127`, `ResearchPanel.gd:24, 72`, `CyberOpsPanel.gd:19, 47`) becomes teal; Hesperian support becomes steel silver.
10. **Art pipeline text.** `ArtSlots.gd`: `VIEWS` (18–20: moonlight, tiles graded to night), briefs that name teal (96, 100, 104, 143, 148, 213) or night and moonlight (177, 212, 219–224), portrait looks (349–381) and rim colours (385–388). `tools/art_kit.gd`: `STYLE` (48), `FRAMING` (55, 60), `FINISH` (66, 68), accent strings (116–121), the grade check (577–578), template colours (775–782), the moonlight arrow and sign boxes on templates (1109–1113), the portrait reference (1427–1428). Then regenerate `docs/art/SLOTS.md` and `docs/art/slots.csv` with `--docs`.
11. **Docs.** `docs/ART_GUIDE.md`: what the game draws (73–86), Light (123–128), Palette (130–143), Content rules (145–154, adding the flag-shape rule), category notes, the image-generator style prefix (325–365), the review checklist (376–378), fonts (408). `docs/WORLD.md` line 58 (Tessera's colours). `docs/GAME_GUIDE.md` lines 83 and 132.
12. **Outside the game.** `icon.svg` (navy, teal, gold, red); the installer artwork (`installer/windows/make_assets.py`: navy, cyan, pink, Chakra Petch); `installer/windows/notices.gd` and THIRD-PARTY-NOTICES for the new fonts; the README and docs screenshots (14 in `docs/readme`, 5 in `docs/screenshots`, made by `tests/screenshots.gd`) once the look is final.
13. **Tests, updated and never loosened.** `tests/run_tests.gd` 1143–1161 (every slot's prompt, and the generated SLOTS.md and slots.csv match the catalogue), 1304–1305 (the grade option), 1724–1768 (label and sign overlap, which depend on font metrics). `tests/art_test.gd` 54–55 (ocean uniforms) and its pixel sampling (65–81), which relies on structures being drawn unmodulated. Nothing asserts the theme today; add checks that every palette role exists in the one source and that body-text styles meet the contrast rule.

### 2. Style test

Six images, judged together in the running game: `structures/radar`, `structures/flak`, `terrain/plains` (with variants), `aircraft/drone`, `ui/menu_background`, and one portrait. **Gate:** the owner settles the look in the game before any batch starts.

### 3. Production

- Priority 1: 28 slots, 88 images (with structure damage states).
- Priority 2: 114 slots, 132 images, in batches by category.
- Priority 3: 16 slots, 19 images, then the optional extras (facing variants, lights overlays, campaign versions).
- Every batch passes `tools/art_kit.gd --check` and is reviewed in the game before the next starts.
- Images are made outside the codebase, by the owner with image generators or by artists, following the updated art guide; this work supplies the guide, the briefs, the kit and the checks.

### 4. Release

The Godot 4.8 upgrade reaches `main` first without a version bump. The release that ships the new look is cut only when the owner says so, and it is the first version built on Godot 4.8.

## Verification

- All automated checks pass (script check, unit tests, input playtest, art kit check and art test, Windows smoke test on x64 and ARM64).
- Contrast of every text style against its panel measured and recorded (WCAG AA as above).
- Screenshots of the map, HUD, a dialog and the title screen reviewed with simulated protanopia, deuteranopia and tritanopia: friend and foe stay distinct.
- No teal from the old palette remains in code, briefs or docs, except where a civilian or terrain colour uses it on purpose.
- The owner reviews the style test in the game (gate) and the finished set before the release.

## Left to the builder

Exact font sizes, spacing and letter spacing; stripe-band geometry and where bands appear; the grade and sea-shader maths; trail rendering technique, within the cost limits of the renderer; how the theme code is structured; the order of code tasks; small hex adjustments after the style test that keep every role and contrast rule.
