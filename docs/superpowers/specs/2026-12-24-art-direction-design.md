# Art direction: the Command Table (design)

Date: 2026-12-24. Status: approved by the owner (the v4 mockups, then reference pictures for the map art). One open question remains, and nothing in the groundwork depends on it.

## Intent

Isles of Resistance looks like a serious, study-level board war game laid out on a command table: a relief board of the strait built in layers, physical pieces whose glyphs say what each thing does, and a machined console around it. It is mature and technical, readable from across a room, and still welcoming to a beginner. Colour stays flat and carries the meaning; depth and material come from the objects themselves: printed stock, laminated tiles, brushed metal, glass and lamps. The title screen is a single conceptual image in the manner of the classic album-cover studios: a silicon wafer setting like a sun over the strait.

Why now: every one of the 158 art slots is still procedural (`Assets/art` holds only a README), the old teal night look is being replaced anyway, and the Godot 4.8 upgrade waits on `main` without a version bump. The new look and the engine upgrade ship together as one release.

## Decisions

Made by the owner, in order (later decisions replace earlier ones where they conflict):

1. **A sincere look; satire only in in-world media,** aimed up at institutions, PR language and corporate absurdity, never at ordinary people or suffering (WORLD.md tone rule 4). Still in force.
2. *(Replaced by 3)* A bright "Airshow Optimism" map with cassette-sleeve panels, then brighter iconic objects.
3. **A serious board war game** (after the second mockups were "too juvenile"): polished and mature, every icon neatly capturing what an object does, readable on a big board from afar, still interesting for a beginner; conceptual imagery in the spirit of the classic album-cover studios.
4. **Keep the wafer and the identical icons** (after the third mockups): the title's silicon wafer setting like a sun, and one icon system shared by everything.
5. **Make every item tactile** (after the third mockups): material and depth while staying flat, modular rather than flat; texture and dimension on the board, the ocean and the interface.
6. **"Go with this direction"** (the fourth mockups, 2026-12-24): this document.
7. **Reference pictures for the map art** (2026-12-24). Counters and tokens on the map; the illustrations become pictures a player looks at (see Reference pictures). Damage marks, explosion images and the game's own illustrated drawings are retired.

Calls made while writing this spec; the owner can overrule any:

- **Pieces are physical; events are light; the land is print.** Sites, units and markers are tiles that rest on the board. Everything that happens this turn (shots, trails, reticles, ranges, track history, alerts on the board) is projected light. Terrain, names and the hex grid are printed on the board's layers.
- **Confirmed is a tile; unconfirmed is printed.** A known enemy at a stale position (a carrier or landing group last seen some turns ago) is printed as a dashed outline of its piece, in red with its glyph and "last seen N turns ago". Intelligence estimates (the raid forecast's likely approach) are printed in teal. No new detection rules: the "suspected stealth contact" in the mockup was illustrative, and the threat module's count of unspotted enemies keeps its teal "?".
- **The key is a printed player-aid card** set on the console, the one cream object on screen, so a beginner finds it. It can become a dark console module instead.
- **One lamp, every hour.** The table is lit from the north-west at every mission time. Night missions dim the lamp a little and light the console's backlights and the board's printed lights; the clock on the console gives the time.
- **Destroyed sites flip.** A destroyed site's counter turns to its grey back with the glyph struck through, as on a real board, instead of drawing ruins.
- **Portraits are dossier photographs:** painted realism, soft north-west light, film grain, shown as a print in a frame.
- **The title menu uses the console's keys and plates;** the title image is the approved wafer concept.
- **Icons are glyph slots.** The 54 icon slots stay: a supplied glyph (one colour, tinted by the game) replaces the drawn one everywhere its kind appears, on the board's pieces as well as the keys, panels and player aid, so the icons stay identical. Faction emblems and interface glyphs stay as one-colour slots.
- **The board and the title type are drawn by the game.** The 8 terrain tiles, the ocean texture and `ui/logo` (an image of lettering) are retired; the art test's checks of them give way to checks of the drawn board and title.
- **Text may sit on the console's metal and keycaps.** Their texture is subtle, and text contrast is measured against the lightest point of the texture (the dim text colour reads at about 6:1 there).
- **Weather and fog are sheets laid over the board:** fog of war is smoked glass over the unseen hexes; rain, fog, haze and storms are printed acetate overlays.
- Carried over and still valid: blue means only the player (intel and research are teal, Hesperia and its support steel silver); status red (low health, alerts) and conventional point lights are the only red besides the attacker; map labels use Barlow Condensed SemiBold; cream paper only where no game information is colour-coded, plus the player aid; Tessera's colours are cobalt and gold; enemy colour is signal red.

Open question for the owner:

- **Poster pictures in Skirmish** (carried over). Faction posters and satirical ads as pictures need new slots, a place on screen (for example the Intel Archive and the wave report) and slogans in both modes. Waits for the owner; nothing in the groundwork depends on it.

## Goals

1. Every screen reads as the Command Table: board, pieces, console, documents and the title.
2. Readable from across the room: each piece's kind and side can be named at play size from its shape, colour and glyph, including by colour-blind players.
3. A beginner can read the board from the player aid, without the manual.
4. Colour carries meaning first: blue is the player, red is the attacker, white is information, gold is reward.
5. Material without clutter: every object gets the same physical treatment (grain, edge, bevel, shadow), and flat colour stays the main signal.
6. Cheap to draw: the board, pieces and console stay within what GL Compatibility and the Direct3D software renderer handle smoothly.

## Non-goals

- No gameplay, balance or rules changes. Markers show states the game already has.
- No new audio, music or localisation work.
- No change to the camera, the projection or the hex map's geometry.

## Anti-goals (failure even if everything technically works)

- The board looks like a toy or a family game: bright plastic, cartoon shapes, cute pieces.
- Skeuomorphic kitsch: fake wood, leather, rivets everywhere, heavy gloss, lens flares, texture that fights the information.
- Pieces that cannot be told apart at a glance, friend and foe confused, or meaning carried by colour alone.
- The war looks cheerful.
- Propaganda that mocks ordinary people, victims or suffering, or any side's poster presented as the truth.
- Real flags, national insignia, unit markings, landmarks, brand logos or real people in any image.
- A release that mixes the old night look and the new look.
- A console that competes with the board for attention.

## Constraints

- **Content rules** (docs/ART_GUIDE.md, docs/WORLD.md): no text in images; no flags, insignia or real markings; no identifiable real buildings; invented people only; grounded and serious, not gory; no faction simply good or evil.
- **Avoid the flag shapes:** no stars-and-stripes arrangements, and no white sun with twelve rays on blue (the emblem on Taiwan's flag).
- **Renderer:** GL Compatibility, which also runs through Direct3D's software renderer on machines without a graphics card. Textures are small tiling images, drawn once per layer; no per-pixel effects over the whole screen.
- **Fonts:** SIL Open Font License only, shipped with their licence text and listed in THIRD-PARTY-NOTICES (done: Barlow, Barlow Condensed, Chakra Petch, Noto Sans Symbols 2).
- **Releases:** the version in `project.godot` changes only when the owner says so; a version change on `main` publishes a release.
- **Tests:** every existing check stays green (script check, unit tests, the input playtest, the art kit check and the art test, the Windows smoke test). Tests are updated where they assert the old look, never weakened. A check goes away only with the feature it checks (for example shop signs, which the board no longer draws).

## Approaches

Four rounds of mockups, each judged by the owner:

| Round | Look | Outcome |
| --- | --- | --- |
| 1. Airshow Optimism | Sunset map, painted objects, cassette-sleeve interface, prismatic trails | Asked for more optimism, more pop, more iconic objects |
| 2. Iconic pop | Bright flat objects with a navy contour, saturated sunset palette | "Too juvenile" |
| 3. Board war game | A flat printed board, counters with glyphs, aircraft as NATO-style tokens, a key for beginners; the wafer title | Kept the wafer and the identical icons; asked for texture and depth |
| **4. Command Table (chosen)** | Round 3 made physical: layered relief board, laminated pieces, machined console, printed player aid | "Go with this direction" |

Round 4 keeps everything that made round 3 readable (the symbol language, the muted board, the colour roles) and adds the material that makes it feel like real equipment, without returning to painted, glossy or bright looks.

## Design

### Pillars

1. **A serious table.** The war is studied, not celebrated: muted inks, precise type, nothing cute.
2. **Read it from across the room.** Shape says what a piece is (square: a site; disc: your unit; diamond: a hostile), colour says whose it is, the glyph says what it does, the numbers say how strong and how far.
3. **Everything is made of something.** Printed stock, laminated tile, machined metal, glass, lamps; one light for all of it.
4. **Flat colour, real depth.** Depth comes from edges, layers and shadows, never from gradients over information.
5. **The wafer.** Tessera makes the world's chips. The spectrum of light on a silicon wafer is the player's signature: their trails, the foundry's foil, the nameplate and the title.
6. **Beginners are welcome.** The player aid sits on the table; nothing needs the manual to read.

### Light

- **One lamp above the table, from the north-west.** Every object is lit the same way: highlights on its upper-left edges, its edge visible on its south side (the view is tilted a few degrees from the south), its shadow falling down and to the right.
- **Shadows are soft and cool:** a tight contact shadow where a piece touches the board and a softer one falling away, in near-black navy (`#01030A`), never pure black.
- **Projected light** (events) is unaffected by the lamp and stays bright at night.
- **Night missions** dim the lamp by about a quarter and cool it slightly; the console's backlights and the board's printed lights (town lamps, the lighthouse) glow. The mission clock on the console gives the time.

### Materials

| Material | Where | Treatment |
| --- | --- | --- |
| Printed stock | The board's surfaces, the player aid, documents | Fine grain (overlay about 10 % on the board, 50 % on paper) and short fibres (about 34 %) |
| Laminated tile | Counters, tokens, marker chits | See Pieces |
| Machined metal | Console modules, the rail, trays | Brushed graphite (`#1C2544` at the top to `#10172D` at the foot) under brushed-and-grain texture at about 26 %; a lit top lip (white 14 %), a dark seam (`#060A17`), a visible 5 px thickness and a soft drop shadow; hex-socket screws in the corners; engraved grooves between sections |
| Glass | Readouts, the threat scope | A recessed window: inner shadow, a 1 px light lower lip, a faint diagonal reflection (white 7.5 %) |
| Keycaps | Build keys, buttons, the end-turn key | A top face (`#2E375A` to `#1D243F`, grain 12 %), a 4 px wall, 3 px of travel; the primary action is a cobalt key |
| Lamps | Alerts, LEDs, LIVE | A backlit diffuser with a soft glow; with projected light, the only things that glow |
| Foil | The foundry's strip, the wafer | The prismatic ramp under a sheen |

Materials never cost legibility: a glyph keeps 4.5:1 contrast against its face, grain on pieces stays at or under 25 %, and text on any textured surface (metal, keycaps, paper) meets its contrast rule against the lightest point of the texture.

### The board

- **Layers, bottom to top:** deep sea; two shelves (shallows); the island; hills one step higher; mountains two steps. Each layer shows an edge on its south side (shelves 2.5 px, the island 7 px in a dark earth `#1E2A23`, hills 3 px, mountains 6 px, at the reference zoom) and casts a soft shadow to the south-east.
- **The sea** is navy ink (`#10204C` in the north-west to `#0A1636` in the south-east) with an engraved swell (fine wave lines, about 7 %) in the deep, dotted soundings that follow the coast at two distances, and broad low-frequency variation in the ink. Shelves are `#0F2152` and `#152F68` with lit rims (`#3A58A2`, `#5174C4`). The sea is still or very slow; no animated foam.
- **The land** is printed in muted inks: beach `#958B70`, plains `#4C6B58`, forest `#3F5E4C`, hills `#646F5B`, mountains `#797B73`, towns `#596161`, with a small random variation per hex. A bone coastline (`#ECE6D6`, about 2.6 px) rims the island.
- **Cartographic symbols** instead of painted terrain: forests as rows of small round crowns with a lit edge; hills as arcs with a lit side; mountains as hatched peaks with a shaded face; villages as small bone squares; towns as roof blocks; shaded relief (lit north-west, shaded south-east) on high ground.
- **Printed on top:** rivers, roads, the hex grid, four-digit hex numbers, region and sea names in letterspaced Barlow Condensed, the Lantern Line.

### Pieces

Every piece is the same object: a printed face on a laminated tile.

- **Face:** the affiliation colour, lit 13 % toward the top-left and shaded 12 % toward the bottom-right, under grain at about 24 %; a printed frame line inset by about 7 % of the side (white 38 % on dark faces, ink 30 % on light ones).
- **Edge:** the face colour darkened by half, about 8.5 % of the piece's span thick (4 px on a 46 px counter), darkening further at its foot, with a hairline of reflected light along the bottom.
- **Bevel:** a thin line on the face edge running from white (about 60 %) at the top-left to black (about 34 %) at the bottom-right.
- **Shadows:** contact (about 60 %, very tight) and soft (about 40 %, falling to the lower right).
- **Printed glyph:** stands a hair proud of the face; a light glyph gets a faint dark lower edge, a dark glyph a faint light one.

| Piece | Shape and face | Glyph | Notes |
| --- | --- | --- | --- |
| Military site (radar, flak, SAM, missile battery, airbase, EW, laser, decoy) | Square, cobalt `#2450E6` | White | Numbers band: strength left, reach right (R and hexes) |
| Civil site (city, power, harbor, lab, cable landing, shelter network) | Square, bone `#ECE6D6` | Ink | Numbers band: strength left, yield right (+ per turn) |
| The capital (objective) | Larger square, gold `#F5C84C` | Ink | In a dashed gold ring on the board |
| The foundry | Square, magenta `#C93A88` | White | A foil strip along its top edge |
| Your units and flights | Disc, cobalt, white inner ring | White, turned to the heading | Interceptors, frigates, drone boats, recon flights, strikes |
| Hostile aircraft and missiles | Diamond (the NATO hostile frame), signal red, white inner frame | White, turned to the heading | Drones and missiles smaller |
| Hostile ships (carriers, landing groups) | Larger diamond | Ship glyph | |
| Civilian traffic | Small bone square | Ink | |
| Known enemy, position stale | Printed dashed outline of its piece, red | Its glyph | "last seen N turns ago"; never a tile |
| Intelligence estimate | Printed teal (an approach sector, a "?") | | The forecast; never a tile |
| Marker chit | Small amber square stacked on a piece's upper-right corner | Ink | One state at a time, most urgent first: damaged, setting up, out of interceptors |

- **Sizes** scale with the hex (reference: a hex 80 px wide): counters about 0.58 of the hex width (46 px), the capital 0.65, the foundry 0.6; discs about 0.36 across; large diamonds 0.43 corner to corner, small 0.28; civilian traffic 0.25.
- **The numbers band** is pressed into the face (a dark top lip, a light lower lip) and set in Chakra Petch.
- **Health** shows as five pips in a groove under the piece: bone when healthy, amber when damaged, red when critical.
- **Selection** lifts the piece 6 px, so its shadow falls further and softer, inside white corner brackets.
- **Destroyed** sites flip to a grey back with the glyph struck through.
- **Names** are printed on the board under each site (Barlow Condensed SemiBold, bone with a navy keyline); the capital and the foundry carry a second line saying what they are.

### Glyphs

One family of drawn symbols in a 24-unit box, one colour each, strokes of about 2 units with round caps, readable at 16 px. Every kind the board shows has one: the 15 site kinds and the foundry, the player's three units and two flights, the ten enemy aircraft types, carriers, landing groups, civilian ships, the unknown ("?") and the marker states. The build bar, the info panel, the threat list, the briefings and the player aid use exactly the same glyphs as the board (the owner's "identical icons").

### On the board: projected light

- **Your aircraft** leave spectral trails: six hairlines in the prismatic ramp, fading behind them.
- **Hostile tracks** show a speed leader (heading and speed) and a trail of history dots; hostile fire is red line work.
- **Shots and bursts** are brief lines, rings and reticles: a SAM engagement is a white line with spectral fringes and a reticle on the target; a downed aircraft leaves a white circled cross for the turn.
- **Ranges and coverage** are drawn in the scope style: dotted rings with tick marks in cobalt for the player, red for threats.
- **Pairing lines** (who is engaging whom) are dashed white.

### Palette

The role colours from the groundwork stay; the round-2 object tones, contour and sea are replaced by the board's inks and the pieces' materials.

| Role | Hex | Notes |
| --- | --- | --- |
| The player: keys, selection, rings, discs | Cobalt `#2A5BFF`; tile face `#2450E6`; filled keys `#1F48D8` to `#3D6BFF` | Cobalt text is drawn lightened until it reads at 4.5:1 |
| Text, information, the player aid and documents | Poster white `#F4EEDC` | Headings are poster white, not cobalt |
| The attackers, threats, alerts | Signal red `#E8352E`; alert lamp `#E1301F` core | |
| Panels and screen covers | Night navy `#0B1430`; console graphite (see Materials) | |
| The capital, rewards, costs, mission headings | Medal gold `#F5C84C` | |
| Electronic warfare, the foundry | Neon pink `#FF66BF`; foundry face `#C93A88` | |
| Warnings, damage, marker chits | Amber `#FFB340` | |
| Intel, research, unconfirmed contacts | Teal `#4FD1C4` | |
| Hesperia and its support | Steel silver `#B9C6DB` | |
| The player's trails, the foundry's foil, the wafer | Prismatic ramp `#E23A3A` `#F08A2B` `#F5D44A` `#4FCB8E` `#38B6E0` `#6A5CE6` | Always seen whole |
| The board | Sea, shelves, land inks and coastline as in The board | |
| Civil and objective faces | Bone `#ECE6D6`, gold as above | |

Rules (unchanged from the groundwork): blue means the player and nothing else; red is never decoration; the ramp is always seen whole; body text meets WCAG AA (4.5:1) against its background and large headings 3:1; friend and foe differ by shape as well as colour; every role colour comes from the one palette source (`Scripts/core/Palette.gd`), never typed elsewhere.

### Faction and category colours (on-screen keys)

Done in the groundwork (Task 2) and unchanged:

| Faction (Skirmish / campaign) | Key colour |
| --- | --- |
| Tessera / Taiwan (the player) | Cobalt `#2A5BFF` |
| Celestine Commonwealth / PRC (the attacker) | Signal red `#E8352E` |
| Hesperian Federation / US | Steel silver `#B9C6DB` |
| Littoral Compact | Sea green |
| Japan (campaign), Harmony Grid | Pink |
| Civilians, TLW | Gold |
| Null Collective, Halberd Dynamics | Lime, grey |

### Typography

Done in the groundwork (Task 4): Barlow for body text, Barlow Condensed for headings, buttons, map labels and signs, Chakra Petch for numbers and readouts, with Chakra Petch and Noto Sans Symbols 2 as fallbacks so every character renders on every system. Headings and labels on the console are capitals with wide letter spacing; silkscreened labels sit above recessed readouts.

### The console (interface)

- **Modules** of machined metal with corner screws and a small inlay of the five-band stripe (red, orange, gold, white, cobalt) at the top-left; sections are split by engraved grooves.
- **The rail** across the top: a nameplate with the wafer emblem, the readouts (wave, funds, research, public resolve, allied support, phase), each a silkscreened label over a recessed window, and the end-turn key (cobalt, with its shortcut printed small on the cap).
- **Threats:** a round scope behind glass in a machined bezel, the count in a small red readout, and rows with miniature tokens and their ETA in small windows.
- **The selected site:** the piece lifted into a recessed tray, its data in three readouts, effects as lines that keep a symbol (+, −, !) as well as their colour, a primary cobalt key and secondary graphite keys.
- **The build tray:** keycaps with the counter face and glyph printed on top, an engraved hotkey number, the cost in gold; an LED above the key in use; unavailable keys dimmed.
- **Alerts** are annunciator lamps. Nothing else on the console is solid red.
- **The news ticker** sits in a recessed slot; LIVE is a red lamp; each outlet's tag keeps its colour.
- **Dialogs** are modules of the same metal; their headings are poster white.
- **Motion:** keys travel, lamps fade on, numbers count up; nothing bounces. The existing "skip animations" and animation-speed settings keep working.

### Documents and the player aid

- **The player aid** is a laminated cream card (`#ECE5D2` to `#DDD4BD`) printed in navy ink, showing every piece with one line each; its pieces are real miniatures with their shadows.
- **Story pages and the Intel Archive** are printed stock, inked in navy; role and faction colours on paper use their paper ink (the same hue darkened to 4.5:1, from the palette source).
- **Briefings and directives** stay on dark modules, because their colours carry game information; they get a cream header strip naming the sender.

### Title screen

The approved round-3 concept: a dark dusk sky over a still sea, a large silicon wafer (notch, die grid, thin-film colours, a bright rim) setting like a sun, which also reads as the island's Glass Shield; island silhouettes (a radar dome, the lighthouse, towers, the foundry's prism roof); a small formation of four jets drawing one spectral line, reflected in the water; film grain. Restrained type ("ISLES OF" letterspaced over "RESISTANCE" in Barlow Condensed). The menu uses the console's plates and keys. The picture is a plug-in image (`ui/menu_background`) with a simpler fallback the game draws itself: the wafer, horizon, sea and formation.

### Portraits

Thirty-seven invented people, shown as dossier photographs: painted realism with documentary restraint, soft key light from the north-west, a subtle rim in the speaker's faction colour, film grain, no glamour. The game frames them as prints (a thin border and a soft shadow) at 44–56 px. No flags or insignia on clothing.

### In-world media

The voices are unchanged (owner's decision 1), now as printed matter:

| Voice (WORLD.md) | Print |
| --- | --- |
| Hesperia: HNN and Halberd Dynamics ads | Glossy ad stock: jets, sunbursts, breathless cheer |
| Tessera: LPB and civil defence | Earnest offset posters in cobalt, cream and gold |
| The Commonwealth: CCB | Calm, heroic, gentle, in crimson and ivory |
| Strait Talk, the Null Collective | Photocopied, hand-cut, off-register |

They show today in the ticker, the Intel Archive's documents, the story pages and the campaign's mission art. Picture posters wait for the open question. In the campaign: civil-defence notices and plain news imagery only.

### Reference pictures

The illustrations a player can look at, chosen by the owner (decision 7):

- **Site photographs** (the 20 structure slots): a documentary photograph of the site in its landscape, in daylight or at dusk, wordless, shown as a print in the selected-site panel under its header. One image per site; the damage states and the light and animation extras are retired (damage shows on the board as pips, markers and flipped counters).
- **Recognition cards** (the 11 aircraft and 11 ship slots): a technical drawing of the type, grey on cream like a recognition manual, shown on a printed card when a token is inspected, with the type's name, role and key numbers set by the game.
- **Missing pictures fall back to the piece:** the panel's tray already shows the counter, and a card without a drawing shows the token's glyph large. The game's own illustrated drawings (`Installations.gd`, and the aircraft and ship drawings in `Icons.gd`, `LandingNode.gd` and `CarrierNode.gd`) are retired.
- **Retired:** the 2 ground-decal and 4 effect slots; their work is done by markers, flipped counters and projected bursts.
- In the campaign, the `real/` versions show the real equipment: photographs of the real sites' equipment and recognition cards of the real types, in low-visibility grey.

### Campaign (Defend Taiwan)

The same table, console and pieces. Real aircraft and ship types are named in tags, panels and the player aid; their tokens use the category glyph. In-world media is limited as above.

### World bible

Tessera's colours become cobalt and gold in WORLD.md; the player guide's description of the look (docs/GAME_GUIDE.md) is rewritten.

## What stays fixed

The camera, projection and hex geometry; the rules; the content rules; every plug-in slot optional with a fallback the game draws; portraits readable at 44 px; the keyboard, mouse and accessibility behaviour of the interface.

## Work breakdown

### Done in the groundwork (2026-12-24, on the development branch)

1. One palette source (`Scripts/core/Palette.gd`) with contrast helpers.
2. Faction and category colours; blue only for the player.
3. Every role colour taken from the palette, including BBCode tags (`Palette.bb`, `Palette.tags`, `Palette.hexes`).
4. Barlow fonts with symbol fallbacks; the installer's notices list all three typefaces.

### Code work

1. **The palette for the table.** `Palette.gd` loses the round-2 constants (`TONES`, `OUTLINE`, `SHADOW`, `SHADOW_ALPHA`, `SEA_*`) and gains the board's inks, the sea and shelves, the piece materials and the shadow colour; their tests change with them.
2. **The console.** `UITheme.gd` becomes machined modules, recessed readouts, keycaps, LEDs, lamps and the player-aid card; the HUD, the title menu, `Modal.gd` and the panels move onto its helpers; headings become poster white; a contrast test covers every text style.
3. **The board.** `MapView.gd` draws the layered board (sea, soundings, shelves, the island's edge and shadow, raised high ground, printed inks, cartographic symbols, grid, hex numbers, relief, grain); the night grade (`night()`) becomes the lamp, dimmed by the mission clock; season tints stay as a secondary tint.
4. **The sea.** `Shaders/ocean.gdshader` becomes the printed sea (navy ink, engraved swell, still or very slow); `tools/art_kit.gd`'s ocean colour follows.
5. **Pieces.** A shared tile renderer; `StructureNode.gd` draws counters (glyph, numbers band, pips, marker chits, lift, flip); `UnitNode.gd`, `AircraftNode.gd`, `CarrierNode.gd` and `LandingNode.gd` draw tokens with leaders and history dots; names keep their collision-free layout below the counters. The illustrated drawings these replace (`Installations.gd`, the vehicle drawings in `Icons.gd`, `LandingNode.gd` and `CarrierNode.gd`, the shop signs) are retired.
6. **Reference pictures.** The selected-site panel shows the site photograph (or the counter in its tray when there is none); inspecting a token shows its recognition card (or its glyph large).
7. **Glyphs.** One vector glyph set for every kind, drawn by the game; `Icons.gd`'s build-bar and panel icons switch to it.
8. **Events as light.** `Effects.gd`, the trails in `AircraftNode.gd` and the battle effects in `Game.gd` become projected line work; `DecalLayer.gd`'s ground marks give way to markers and flipped counters.
9. **Sheets over the board.** `FogView.gd` (smoked glass), `WeatherLayer.gd` (acetate overlays) and `AmbientLayer.gd` (printed lighthouse and lamps, civilian tokens).
10. **The title screen.** `MainMenu.gd`: the wafer image or its drawn fallback, the restrained logotype, the menu on plates and keys.
11. **Documents.** Story pages, the Intel Archive, briefings and directives, portraits framed as prints.
12. **The art pipeline:** the slot catalogue and briefs in `ArtSlots.gd` (structure slots become site photographs, aircraft and ship slots recognition cards; icon slots become glyph slots that reach the pieces; the decal and effect slots, terrain tiles, the ocean texture and `ui/logo` retired), the style prefix, templates and checks in `tools/art_kit.gd`, the art test's checks (`tests/art_test.gd`: the plains tile, ocean texture and logo checks give way to checks of the drawn board and title; the flak icon check becomes a glyph check on a piece), and the generated `docs/art/SLOTS.md` and `slots.csv`.
13. **Docs:** `docs/ART_GUIDE.md` rewritten for this direction; `docs/WORLD.md` (Tessera's colours); `docs/GAME_GUIDE.md` (the look).
14. **Outside the game:** `icon.svg` (the wafer emblem), the installer artwork (`installer/windows/make_assets.py`), README and docs screenshots once the look is final.
15. **Tests, updated and never loosened:** piece shape by affiliation, a glyph for every kind, glyph contrast on every face, text contrast on every style, the name-layout tests on the new board, the art test's pixel checks.

### Style test

Judged in the running game before any batch: the title image, one portrait, one mission picture, one site photograph and one recognition card. **Gate:** the owner settles the look in the game first.

### Production

Made outside the codebase by the owner with image generators or by artists, following the rewritten art guide. The title image, 37 portraits, 8 mission pictures, 20 site photographs and 22 recognition cards: 88 images, plus campaign versions of the reference pictures where the real equipment differs. Supplied glyphs and emblems are optional: the game draws them all. Every batch passes `tools/art_kit.gd --check` and is reviewed in the game.

### Release

The release that ships the new look is cut only when the owner says so; it is the first version built on Godot 4.8.

## Verification

- All automated checks pass (script check, unit tests, input playtest, art kit check and art test, Windows smoke test on x64 and ARM64).
- **Across the room:** a screenshot of a busy turn viewed at half size; every piece's kind and side can be named.
- Screenshots of the board, the console, a dialog and the title viewed with simulated protanopia, deuteranopia and tritanopia: friend and foe stay distinct.
- Contrast of every text style against its background measured and recorded.
- No teal from the old look remains in code, briefs or docs except as the intel colour.
- The owner reviews the style test in the game (gate) and the finished set before the release.

## Left to the builder

Exact sizes within the proportions above; which statistic each counter's numbers show; the full marker set; the grade, sea and shadow maths; how textures, shadows and pieces are batched for speed; the glyph drawings within the family rules; the console's exact layout; small hex adjustments that keep every role and contrast rule.

## Reference images

The approved mockups, in `docs/superpowers/specs/2026-12-24-art-direction/`: `board-v4.jpg` (a turn in play), `materials-v4.jpg` (close-ups of the pieces, board, console and keys) and `title-v3.jpg` (the title concept).
