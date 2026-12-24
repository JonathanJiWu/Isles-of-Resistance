# Art guide

Isles of Resistance looks like a serious board war game laid out on a command table: a relief board of the strait, physical pieces whose glyphs say what each thing does, and a machined console around it. **The game draws all of that itself**, and it is complete without a single image file.

Image files add **reference pictures**: the things a player picks up and looks at more closely. These are a photograph of the selected site, a recognition drawing when an aircraft or ship is inspected, the glyphs printed on pieces and keys, dossier portraits of the people who speak, the title's key art and the mission pictures. Each picture is a **slot**. Drop `structures/radar.png` into an art folder and the radar station's panel shows it. Every slot without a file falls back to what the game draws, so pictures can arrive one at a time, and a missing or broken file never breaks the game.

This guide covers the look the pictures belong to, what each kind of picture must follow, and how to make them, including with image generators. Two generated documents hold the per-slot details:

- **[art/SLOTS.md](art/SLOTS.md)**: all 142 slots, each with its file name, pixel size, priority, where it shows in the game, its brief and ready-made prompts.
- **[art/slots.csv](art/slots.csv)**: the same data as a spreadsheet for tracking production. Its `status`, `artist` and `notes` columns are left empty for you.

The **art kit** (`tools/art_kit.gd`) renders a template and a reference for every slot, checks delivered files, and shows the game with and without the new pictures. See [The art kit](#the-art-kit).

## Contents

1. [The look](#the-look)
2. [What the game draws itself](#what-the-game-draws-itself)
3. [Quick start](#quick-start)
4. [How the game uses pictures](#how-the-game-uses-pictures)
5. [Light](#light)
6. [Materials](#materials)
7. [Palette](#palette)
8. [Content rules](#content-rules)
9. [Requirements by kind of picture](#requirements-by-kind-of-picture)
10. [File names and formats](#file-names-and-formats)
11. [Options in art.json](#options-in-artjson)
12. [The art kit](#the-art-kit)
13. [Making pictures with image generators](#making-pictures-with-image-generators)
14. [Review checklist](#review-checklist)
15. [Production plan](#production-plan)
16. [Fonts](#fonts)
17. [Rights and provenance](#rights-and-provenance)
18. [For developers](#for-developers)

## The look

The war is studied, not celebrated. Everything on the table is restrained, precise and made of something.

- **A serious table.** Muted inks, precise type, nothing cute. The war never looks cheerful.
- **Read it from across the room.** Shape says what a piece is (a square is a site, a disc is one of your units, a diamond is hostile). Colour says whose it is, the glyph says what it does, and the numbers say how strong it is and how far it reaches.
- **Everything is made of something:** printed stock, laminated tiles, machined metal, glass, lamps, all lit by one lamp.
- **Flat colour, real depth.** Depth comes from edges, layers and shadows, never from gradients over information.
- **The wafer.** Tessera makes the world's chips. The spectrum on a silicon wafer is the player's signature: their trails, the foundry's foil strip, the nameplate and the title.
- **Beginners are welcome.** A printed player aid sits on the console and explains the pieces and marks.

The pictures share that restraint. Site photographs are documentary, recognition drawings are technical, and portraits are dossier prints. None of them is a poster or an advertisement. Satire belongs only to the in-world media (the news ticker, the documents) and is aimed at institutions, never at ordinary people or suffering (see [WORLD.md](WORLD.md)).

## What the game draws itself

| On the table | What the game draws | Pictures that join it |
|---|---|---|
| The board | The relief layers, the sea's ink and soundings, the land's inks and symbols, roads, the grid and hex numbers, names, the lamp | None |
| Sites | A counter: a laminated square in its material with its glyph, a numbers band, health pips and a marker chit; a destroyed site flips to its grey back | A site photograph in the selected-site panel; a glyph |
| Units, aircraft, ships | A token (a cobalt disc for yours, a red diamond for hostiles, a small bone square for civilians) with its glyph turned to its heading, speed leaders and trails | A recognition drawing on the card shown when it is inspected; a glyph |
| The fighting | Projected light: lines, rings, reticles and bursts | None |
| Weather and fog | Acetate sheets and smoked glass laid over the board | None |
| The console, documents, player aid | Machined modules, keycaps, lamps, readouts, printed paper | Glyphs on keys and the aid, emblems, portraits on calls, briefings and the Intel Archive |
| The title screen | The wafer setting over the strait at dusk, and the title lettering | Key art behind the lettering (`ui/menu_background`) |
| Missions | The briefing, the prologue and epilogue pages | A mission picture at the top of each |

So **do not put text, numbers, borders, frames, health bars or shadows under the subject into a picture**. The game adds names, numbers, borders and frames around every picture, and they would double up.

## Quick start

1. **Get the kit.** Download the `art-kit` artifact from the latest run of the **Tests** workflow on GitHub (Actions tab), or render it yourself (see [The art kit](#the-art-kit)). It holds `templates/`, `reference/`, `sheets/`, this guide, `SLOTS.md` and `slots.csv`.
2. **Pick a slot** in `SLOTS.md`, starting with priority 1, and read its brief.
3. **Open its template** (`templates/structures/radar.png`) on a layer above your work. It shows the frame, the margins and notes for its kind of picture. The reference (`reference/structures/radar.png`) shows what the game puts in that place today, at the same size.
4. **Make the picture** (see [Making pictures with image generators](#making-pictures-with-image-generators)), and hide the template.
5. **Export it** named after the slot: `structures/radar.png`. Photographs are opaque. Recognition drawings and glyphs have transparent backgrounds.
6. **Put it in your art folder** (create it if needed):

   | System | Folder |
   |---|---|
   | Windows | `%APPDATA%\Isles of Resistance\art\` |
   | macOS | `~/Library/Application Support/Isles of Resistance/art/` |
   | Linux | `~/.local/share/Isles of Resistance/art/` |

   Keep the category subfolders: `art/structures/radar.png`.
7. **See it in the game.** Start or load a game and press <kbd>F6</kbd> to reload the art (the game shows how many files it found), then select the site or inspect the token. <kbd>F6</kbd> on the title screen reloads it too.
8. **Check it** with the art kit (`--check`) and fix every error before handing it over.

## How the game uses pictures

### Slots and keys

A slot is named `<category>/<name>`, for example `structures/radar`, `aircraft/bomber` or `icons/glyphs/supplies`. A file's **key** is its path inside the art folder without the extension, so `structures/radar.png` supplies the key `structures/radar`. Each slot takes one file, plus an optional campaign version (below).

### Where the game looks

The game searches these folders in order and uses the first file it finds for each key:

1. Folders given on the command line with `--art-dir=<folder>` (repeatable), for example `godot --path . -- --art-dir=D:\art\drop3`. Use this to try a delivery without copying it anywhere.
2. Your art folder (`user://art`, see the table above).
3. `Assets/art/` in the project: the art that ships with the game.

So a file in your art folder overrides the shipped one, and an empty art folder changes nothing.

### Campaign versions (`real/`)

Skirmish is set in a fictional world; the Defend Taiwan campaign uses real places and equipment. A slot whose entry in `SLOTS.md` has a **Campaign version** line (35 of them) can take a second picture for the campaign. Put it in a `real/` subfolder of the same art folder, mirroring the normal path (`real/aircraft/bomber.png`). During the campaign the game looks for the `real/` file first and falls back to the shared one; Skirmish never uses `real/` files. Campaign versions show the real equipment: photographs of the real sites' kit and recognition drawings of the real types, in low-visibility grey, still without markings.

### Where each picture shows, and its fallback

| Picture | Where it shows | Without it |
|---|---|---|
| Site photograph | The selected-site panel, as a print under the site's name; the ruins' photograph when a hex with ruins is selected | The panel shows the site's counter in its tray |
| City styles | Each city has a style fixed by its name: modern towers or the old quarter, or a port town on the coast | The any-style city photograph |
| The foundry | The foundry city's panel | The city photograph |
| Recognition drawing | The card shown when an aircraft, ship or landing group is inspected (a landing group shows its assault ship) | The card prints the token's glyph large |
| Glyph | Every piece of its kind on the board, and every key, panel, card and the player aid | The glyph the game draws |
| Portrait | Radio calls, briefings, decisions and the Intel Archive | The speaker's faction emblem |
| Title key art | Behind the title lettering and menu | The drawn wafer at dusk |
| Mission picture | The top of the briefing, the campaign list, the prologue and epilogue pages | The page without a picture |

Seven ship slots are not shown in the game yet: `ships/landing_ship` and `ships/landing_escort` (a landing group's card shows its assault ship), and the five `ships/ambient_*` boats (civilian traffic is scenery and cannot be inspected). `SLOTS.md` marks them, and they are last in the production order.

A file that cannot be loaded is skipped with a warning in the log, and its slot falls back.

### Reloading

<kbd>F6</kbd> in a game rescans the art folders and redraws the pieces, keys and cards. A panel or briefing that is already open shows the new picture when it reopens. On the title screen <kbd>F6</kbd> rescans and rebuilds the screen. Removing a file and pressing <kbd>F6</kbd> brings the fallback back.

## Light

- **The table has one lamp, above it to the north-west**, at every hour. Every piece is lit the same way: highlights on its upper-left edges, its edge visible on its south side, its shadow falling soft and cool to the lower right in near-black navy (`#01030A`). Night missions dim the lamp a little; projected light ignores it.
- **Site photographs** are taken in natural light, by day or at dusk, never at night.
- **Recognition drawings** have no light at all: flat grey tone and fine line work, with no cast shadows and no shading gradients.
- **Portraits** have a soft key light from the upper left (north-west) and a subtle rim light in the speaker's faction colour, the same lamp as the table.
- **Key art and mission pictures** carry their own light, as their briefs describe; the title is at dusk.

## Materials

Pictures sit among these materials, as prints and cards set on the console:

| Material | Where | How it looks |
|---|---|---|
| Printed stock | The board's surfaces, the player aid, documents | Matte, with fine grain and short fibres |
| Laminated tile | Counters, tokens, marker chits | A printed face on a tile: an edge at half the face's brightness, a thin bevel, a contact shadow and a soft one |
| Machined metal | Console modules, the rail, trays | Brushed graphite with a lit top lip, a dark seam, screws in the corners |
| Glass | Readouts, the threat scope | A recessed window with a faint diagonal reflection |
| Keycaps | Build keys, buttons, the end-turn key | Graphite keys that travel when pressed; the primary action is a cobalt key |
| Lamps | Alerts, LEDs, LIVE | Backlit diffusers: with projected light, the only things that glow |
| Foil | The foundry's strip, the wafer | The prismatic ramp under a sheen |
| Prints and cards | Site photographs, recognition drawings, portraits | A photograph is a print with a bone border and a soft shadow; a drawing is printed on a cream card; a portrait is a square dossier print with a hairline in the faction colour |

## Palette

Colour carries meaning on the table, so saturated colour in a picture should only appear where it means the same thing.

| Role | Hex | Meaning |
|---|---|---|
| Cobalt | `#2A5BFF` (tile face `#2450E6`) | The player, and nothing else: keys, selection, rings, the player's pieces |
| Poster white | `#F4EEDC` | Text and information, headings |
| Signal red | `#E8352E` | The attackers, threats and alerts |
| Night navy | `#0B1430` | Panels and screen covers |
| Medal gold | `#F5C84C` | The capital, rewards, costs, mission headings |
| Neon pink | `#FF66BF` (foundry face `#C93A88`) | Electronic warfare, the chip foundry |
| Amber | `#FFB340` | Warnings, damage, marker chits |
| Teal | `#4FD1C4` | Intelligence, research, unconfirmed contacts |
| Steel silver | `#B9C6DB` | Hesperia and its support |
| Prismatic ramp | `#E23A3A` `#F08A2B` `#F5D44A` `#4FCB8E` `#38B6E0` `#6A5CE6` | The player's trails, the foundry's foil, the wafer: always seen whole |

The board is printed in muted inks: the sea from `#10204C` in the north-west to `#0A1636` in the south-east, shelves `#0F2152` and `#152F68` with rims `#3A58A2` and `#5174C4`, beach `#958B70`, plains `#4C6B58`, forest `#3F5E4C`, hills `#646F5B`, mountains `#797B73`, towns `#596161`, a bone coastline `#ECE6D6` and the island's dark earth edge `#1E2A23`. The paper of the player aid and documents runs from `#ECE5D2` to `#DDD4BD`.

What this means for pictures:

- **Photographs** keep the real colours of real places, muted and natural, with no colour grading toward teal or neon. A site's own accent lights may echo the palette where the brief says so (the capital's gold roof, the foundry's magenta glow).
- **Recognition drawings** are grey on cream, with no other colour.
- **Glyphs** are one colour: white. The game prints them in the piece's ink.
- **Portraits** use natural skin and clothing colours, with only the rim light in the faction colour (given in each brief).
- Every role colour in the game comes from one source, `Scripts/core/Palette.gd`. These hex values are its role colours, and the briefs fill theirs in from it.

## Content rules

These apply to every picture, in both modes:

- **No text** of any kind: no lettering, numbers, signage, hull numbers, logos or brand names. The game sets its own names and numbers, which differ between Skirmish and the campaign.
- **No flags, national insignia, roundels, unit badges or real markings**, also on campaign aircraft and ships and on clothing in portraits. A campaign version may follow a real type's shape (the planform of an F-16 or an H-6), never its markings.
- **Avoid the flag shapes**, even as decoration: no stars-and-stripes arrangements, and no white sun with twelve rays on blue (the emblem on Taiwan's flag).
- **No identifiable real buildings or landmarks.** Campaign pictures show generic composites ("a dense East Asian capital"), not a real skyline, base or facility.
- **Portraits are invented people.** Never the likeness of a real person: no politicians, officers, celebrities or caricatures.
- **Tone:** grounded and serious, not gory. Damage shows smoke and wreckage, never casualties.
- **No faction is simply good or evil** (see [WORLD.md](WORLD.md)). Enemy subjects are shown plainly, never as caricatures.

## Requirements by kind of picture

Each slot's exact size and brief are in [art/SLOTS.md](art/SLOTS.md). Sizes are the recommended ones: half to twice that size, with the same aspect ratio, is fine (key art up to four times); the art kit refuses a picture smaller than half.

| Kind | Folder | Slots | Image (px) | Aspect | Background | Shown at |
|---|---|---:|---|---|---|---|
| Site photographs | `structures/` | 20 | 1024 × 576 | 16:9 | Opaque | A print about 280 px wide |
| Aircraft recognition drawings | `aircraft/` | 11 | 768 × 432 | 16:9 | Transparent | 252 × 142 px on the card |
| Ship recognition drawings | `ships/` | 11 | 768 × 432 | 16:9 | Transparent | 252 × 142 px on the card |
| Glyphs | `icons/` | 54 | 128 × 128 | 1:1 | Transparent | About 10 px on a distant piece to 110 px on a card |
| Portraits | `portraits/` | 37 | 256 × 256 | 1:1 | Any | A 44–56 px print |
| Title key art | `ui/` | 1 | 1920 × 1080 | 16:9 | Opaque | Full screen |
| Mission pictures | `missions/` | 8 | 1280 × 720 | 16:9 | Opaque | An 848 × 150 banner, a 112 × 63 thumbnail; 772 × 170 on the prologue and epilogue |

### Site photographs

- **A documentary photograph** of the site in its landscape, as a reconnaissance or press photographer would take it: eye level or a low oblique from a few hundred metres away, in daylight or at dusk, real materials and weather, no people posing, wordless.
- **16:9, opaque, the whole site in frame.** The panel prints it about 280 px wide and may crop a few pixels off the top and bottom, so keep the site whole and central (the template marks a safe line).
- **One picture per site.** Damage is shown on the board (pips, marker chits, a flipped counter), so there are no damaged versions.
- **Cities** have the any-style `structures/city` and three styles (`city_towers`, `city_oldtown`, `city_port`). A city's style is fixed by its name; a port town only appears on the coast. `structures/foundry` is the chip fabrication park, and `structures/ruin` is what is left of any destroyed site.

### Recognition drawings

- **A technical drawing, grey on cream**, like a page of an aircraft or ship recognition manual: fine grey line work and flat grey tone, one view, the subject alone, centred, with the edges of the canvas clear.
- **Facing:** a plan view points nose up; a side view faces right. Each brief says which view to use.
- **Deliver on transparent.** Make the cream transparent before delivery (colour to alpha); the card prints its own cream under the drawing, so they always match.
- The card sets the type's name, role and numbers itself. Leave out labels, scales and dimension lines.

### Glyphs

- **One flat colour, white on transparent**, in a 24-unit box centred on the 32-unit canvas (96 px of the 128): bold, simple shapes with strokes about 2 units (8 px) wide and round ends, readable at 16 px.
- Smooth the edges with transparency, not grey: grey pixels print as a second, darker ink. A generator's white on black becomes white on transparent if you use its brightness as the alpha and set the colour to white.
- Unit, aircraft and carrier glyphs point **up**; the game turns them to the heading.
- **Glyphs are optional.** The game draws every glyph itself, and a supplied glyph replaces it everywhere its kind appears: on the board's pieces, keys, panels, cards and the player aid. Interface glyphs (supplies, research, turn and the rest) and faction emblems work the same way. `"tint": false` in art.json shows an interface glyph or emblem in its own colours instead; the glyph of a site, unit or aircraft is always printed in its piece's ink.

### Portraits

- **A dossier portrait in painted realism with documentary restraint:** head and shoulders on a square canvas, a plain or softly blurred background, soft key light from the upper left, a subtle rim light in the speaker's faction colour (given in each brief), film grain, no glamour.
- The game prints the square as a small print (44–56 px) with a thin bone border and a hairline in the faction colour. Keep the face slightly above the middle, with the eyes about 38% from the top (the template marks the line), and use strong value contrast so it reads that small.
- Invented people only. No flags or insignia on clothing; uniforms carry invented insignia or none.

### Title key art

- **`ui/menu_background`, 1920 × 1080** (3840 × 2160 is welcome): the title's scene painted, a silicon wafer setting like a sun behind the island at dusk. It replaces the drawn wafer behind the title lettering.
- The game scales it to cover the window, crops what does not fit, and darkens the left side, where the title, story text and menu sit. Keep the left half calm and dark.
- No lettering: the game sets the title itself.

### Mission pictures

- **1280 × 720 (16:9).** The briefing shows a wide banner (848 × 150 on screen) cut from the **middle band** of the picture, about 1280 × 226 px around the centre line; the campaign list shows the whole picture as a 112 × 63 thumbnail. Keep the action in the middle third.
- Illustrations of the campaign's situations at the level of a news photograph: no real buildings, no identifiable real bases, no real people.
- `missions/prologue` and `missions/epilogue` head the campaign's two story pages as a 772 × 170 banner cut from the middle band. They show ordinary places at night (a street corner, a harbour), not weapons: keep them quiet, generic and free of brand names.

## File names and formats

```text
<category>/<slot>.<ext>
real/<category>/<slot>.<ext>       campaign version (optional)
```

Examples: `structures/radar.png`, `structures/city_port.jpg`, `icons/glyphs/supplies.png`, `real/aircraft/bomber.png`. A slot takes no suffixes (no damage states, facings, variants or animation strips), and the checker rejects any. Use lower-case names (the game matches them case-insensitively, but other tools may not).

**Formats:** PNG (8-bit RGBA, sRGB, straight alpha), WebP, or JPEG for opaque pictures (site photographs, portraits, the title key art, mission pictures). Recognition drawings and glyphs need PNG or WebP for their transparency. Keep working files (`.psd`, `.kra`, `.xcf`, `.tif`…) out of the art folder; the checker warns about them. Files above 8 MB get a warning. The game skips (and the checker reports as an error) any image over 8192 px on a side, over 32 megapixels or over 64 MB, so a broken file can't make it run out of memory.

## Options in art.json

Each art folder may hold an `art.json` (up to 1 MB) with options per slot. A key can be a slot (`icons/emblems/plum`) or a campaign key (`real/icons/emblems/plum`, used only in the campaign). A folder searched earlier overrides a later one.

```json
{
  "icons/emblems/plum": { "tint": false }
}
```

| Option | For | Default | Effect |
|---|---|---|---|
| `tint` | Interface glyphs and emblems | `true` | Print the glyph in the game's colour, as a mask. `false` shows it in its own colours. The glyphs of sites, units and aircraft are always printed in their piece's ink, so the checker warns that `tint` does nothing for them. |

An option with the wrong type of value is ignored, and the checker reports unknown options.

## The art kit

`tools/art_kit.gd` runs with the Godot 4.8 editor binary (the same one that runs the game from source). Run it from the project folder:

```sh
# Templates, references and contact sheets into art_kit/ (needs a display; on a server use xvfb-run)
godot --path . -s tools/art_kit.gd -- --render
godot --path . -s tools/art_kit.gd -- --render --only=structures/     # one category or slot

# Check a delivery: names, shapes, sizes, transparency, one-colour glyphs, art.json
godot --headless --path . -s tools/art_kit.gd -- --check=D:/art/drop3
godot --headless --path . -s tools/art_kit.gd -- --check                 # the folders the game loads
godot --headless --path . -s tools/art_kit.gd -- --check=D:/art/drop3 --strict --report=report.txt

# The game without and with the new pictures, side by side
godot --path . -s tools/art_kit.gd -- --compare=D:/art/drop3 --out=D:/art/drop3_compare

# Regenerate docs/art/SLOTS.md and slots.csv after changing the catalogue
godot --headless --path . -s tools/art_kit.gd -- --docs
```

| Output | What it is |
|---|---|
| `templates/<slot>.png` | The canvas at the recommended size with its kind's guides: a photograph's thirds and safe line, a drawing's clear margin, centre lines and facing arrow, a glyph's 24-unit box, a portrait's border and eye line, the title's calm half, a mission picture's banner band. Use it as a guide layer; never export it. |
| `reference/<slot>.png` | What the game shows in the slot's place today, at the same size: the site's counter (for the ruins, a destroyed site's grey back), the card's glyph print, the drawn glyph, the drawn title scene. |
| `sheets/<category>.png` | Every reference of a category on one page. |
| `--check` report | One line per file: OK, WARN or ERROR, then coverage per category. Exit code 1 on errors (and on warnings with `--strict`). |
| `--compare` sheets | Per category, each slot as the game shows it without and with the new picture. |

The checker's **errors** (the game would show it wrongly, or not at all): a name that matches no slot or has a suffix, a wrong aspect ratio, a picture smaller than half the recommended size, a glyph without transparency, an unreadable file or one over the size limits. Its **warnings** (it works, but probably looks wrong): low or excessive resolution, a photograph with transparent parts, an opaque recognition drawing or one with an opaque edge (background left in, or the subject cut off), a glyph with an opaque edge or in more than one colour, upper-case names, duplicates, working files, files over 8 MB, unknown art.json options.

## Making pictures with image generators

Every slot in `SLOTS.md` comes with a ready-made **prompt** (and, for slots with a campaign version, a campaign prompt) and a **negative prompt**. They are built from four parts, so they work in any generator and can be changed in one place (`tools/art_kit.gd`):

1. **Style prefix**, one per kind of picture:

   | Kind | Style prefix |
   |---|---|
   | Site photographs | Documentary photograph, as a reconnaissance or press photographer would take it: realistic, natural daylight or dusk light, real materials and weather, a 35 mm lens at eye level or a low oblique from a few hundred metres off. |
   | Recognition drawings | Technical recognition drawing, grey on cream: fine grey line work and flat grey tone on a plain cream ground, like a page of an aircraft or ship recognition manual. Precise, calm, no colour. |
   | Glyphs | A flat glyph in one colour: bold, simple shapes, strokes about a twelfth of the canvas wide, white on black, no shading, no gradients. |
   | Portraits | Dossier portrait in painted realism with documentary restraint: head and shoulders, a plain background, soft key light from the upper left, a subtle rim light, film grain, no glamour, as clipped into an intelligence file. |
   | Title and mission pictures | Key art for a serious strategy game, a painterly digital illustration with cinematic light. |

2. **Framing** for the category: the frame and the view (for a site photograph: the whole site in frame, 16:9, the horizon low).
3. **Subject**: the slot's brief (plus the campaign look for `real/` versions).
4. **Finish** for the category: what to leave out (no markings, no text on signs, an invented person).

The negative prompt rules out text, flags, insignia, logos, frames, blur and each kind's typical failures (illustration and game-art looks for photographs; colour, perspective and backgrounds for drawings). For a generator without negative prompts, add "no text, no flags, no insignia, no logos" to the prompt.

### The workflow

1. **Generate large, in the slot's aspect** (16:9 for photographs, drawings, the title and mission pictures; 1:1 for glyphs and portraits). Generate at 1024 px or more on the long side, and make several candidates per slot.
2. **Choose for readability.** Look at each candidate at the size the game shows it (a photograph about 280 px wide, a portrait at 50 px). Reject anything with text-like marks, flags or insignia, a real landmark, the wrong light, or a subject that does not read.
3. **Finish it for its kind.**
   - **Photographs:** crop to exactly 16:9 with the whole site inside the safe line. Nothing to cut out.
   - **Recognition drawings:** make the cream transparent (colour to alpha, or select the cream and delete it, then remove any fringe), centre the subject with clear margins, plan views nose up and side views facing right. Drawings that come out uneven are worth tracing as vectors.
   - **Glyphs:** generate large and simple, then redraw or vector-trace them in the 24-unit box; use the brightness as alpha and set the colour to white. Check them at 16 px.
   - **Portraits:** crop square with the eyes near the template's line; check that the face does not resemble any real person.
   - **Title and mission pictures:** check the calm left half (title) or the middle band (missions), and look for accidental landmarks, flags and text.
4. **Size and export.** Downscale to the recommended size with a good filter (Lanczos); if the output is too small, upscale it with an upscaling model first. Export as described in [File names and formats](#file-names-and-formats).
5. **Check and look.** Run `--check`, fix every error, then see it in the game with <kbd>F6</kbd> and with `--compare`.

### Consistency across a set

- **Do the style test first:** the title key art, one portrait, one mission picture, one site photograph and one recognition drawing. Review them together in the game, and settle the look (adjusting the style prefixes if needed) before making anything else.
- Keep the same model, settings and style reference (an approved picture, or a style adapter or model trained on approved pictures) for a whole category.
- Review whole categories with the contact sheets (`--compare`), not single pictures: the light, grain and colour should match across a category, and the drawings should share one line weight and one grey.

## Review checklist

For each picture before it is accepted:

- [ ] The name matches a slot and `--check` reports no errors.
- [ ] Exact aspect ratio; the recommended size, or at least half of it.
- [ ] Photographs opaque; recognition drawings and glyphs transparent, with no halo, no leftover background and nothing cut off at the edge.
- [ ] The view is right for its kind: a documentary photograph in daylight or at dusk; a grey-on-cream drawing with no colour, a plan view nose up or a side view facing right; a one-colour white glyph; a painted dossier portrait lit from the upper left with the faction-colour rim.
- [ ] Reads at the size the game shows it.
- [ ] Saturated colour only where it means something (see [Palette](#palette)).
- [ ] No text, flags, flag shapes, insignia, logos, real landmarks or real people.
- [ ] Seen in the game (<kbd>F6</kbd>) in Skirmish and, for slots with a campaign version, in the campaign.
- [ ] Its provenance is recorded (see [Rights and provenance](#rights-and-provenance)).

## Production plan

**Scope.** 142 slots. The set the table needs is **88 pictures**: the title key art, 37 portraits, 8 mission pictures, 20 site photographs and 22 recognition drawings. Today the game shows 81 of them: seven of the drawings have no place yet (see [above](#where-each-picture-shows-and-its-fallback)), so make those last. Campaign versions (up to 35) are optional on top, where the real equipment differs. The 54 glyphs and emblems are optional too: the game draws them all.

| Priority | Slots | What |
|---|---:|---|
| 1 | 17 | What every player sees first: the title key art; the capital, the city, the foundry, the power station, cable landing, flak battery, radar, SAM site, airbase and harbor; the drone, Kitefang, fighter, bomber, cruise missile and the player's interceptor. |
| 2 | 54 | The core cast: the other site photographs and aircraft, the warships, the landing group's assault ship and all 37 portraits. |
| 3 | 71 | Finishing touches: the research lab, the ruins, the eight mission pictures, the ships not shown yet, and the optional glyphs and emblems. |

**Suggested milestones:**

1. **The style test** (see [Consistency across a set](#consistency-across-a-set)). The owner settles the look in the game before any batch.
2. **Priority 1.**
3. **Priority 2**, in batches by category (site photographs; recognition drawings; portraits).
4. **Priority 3**, then the campaign versions.

Track progress in `slots.csv`: it has `in_game`, `status`, `artist` and `notes` columns and opens in any spreadsheet. The checker's coverage section counts the pictures per category.

## Fonts

The game sets all its own text, so pictures never need lettering. It uses four typefaces under the SIL Open Font License, in `Assets/fonts/` with their licence texts:

- **Barlow** for body text,
- **Barlow Condensed** for headings, buttons, map labels and the title lettering,
- **Chakra Petch** for numbers and readouts,
- **Noto Sans Symbols 2** as a fallback for symbols.

## Rights and provenance

- Deliver only work you made or have the right to license to the project. Everything shipped with the game falls under the project's license, so say so if a file needs a different one.
- **Image generators:** use only tools whose terms allow commercial use of the output. Do not use other artists' work, screenshots of other games, or photographs you do not have rights to as init images, style references or training data. The kit's templates and references are the project's own and safe to use.
- **Record the provenance** of every file in `slots.csv` (`notes`): the artist, the tool and model if generated, the source of any stock material, and its license.

## For developers

- **Shipping art.** Approved files go into `Assets/art/`, in the same layout as an art folder, with its `art.json` if needed. Godot imports them with mipmaps (the project default), and the export presets include them and `Assets/art/*.json`; the art kit and docs stay out of the builds. CI checks `Assets/art/` with `--check` and fails on errors.
- **The code.** `Scripts/view/ArtSlots.gd` is the catalogue (views, canvases, briefs, where each picture shows); `Scripts/view/Art.gd` loads files, resolves names and draws pictures. The places that show a picture ask for it (`Art.photo_for`, `Art.card_key`, `Art.icon_key`, `Art.draw_portrait`, `Art.tex`) and fall back to what the game draws when there is none. `Art.enabled = false` turns all art off.
- **Adding a slot.** Add it to the right table in `ArtSlots.gd` with a brief, show it where it belongs with a fallback, then run `--docs` to regenerate `SLOTS.md` and `slots.csv`. The test suite fails while they are out of date.
- **Tests.** `tests/run_tests.gd` covers the catalogue, file names, loading, fallbacks, options and the checker. `tests/art_test.gd` (rendered) installs test pictures and checks each where the table shows it: the title key art, a site photograph and the ruins in the panel, a bomber's recognition card, a glyph on the flak build key and on the board's flak counter, the prologue, a mission picture and a portrait. It then takes the pictures away, as <kbd>F6</kbd> would, and checks every fallback.
