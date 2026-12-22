# Art guide

The game draws all of its art in code. Every picture it draws is a **slot**, and an image file can take over any slot: drop `structures/radar.png` into an art folder and the radar station uses it, while everything without a file keeps its procedural drawing. Art can therefore arrive one file at a time, and a missing or broken file never breaks the game.

This guide covers what every image has to follow (scale, view, light, palette, naming, what the game adds on top) and how to make the images, including with image generators. Two generated documents hold the per-slot details:

- **[art/SLOTS.md](art/SLOTS.md)**: all 158 slots, each with its file name, pixel size, anchor, priority, brief, optional extra files and ready-made prompts.
- **[art/slots.csv](art/slots.csv)**: the same data as a spreadsheet for tracking production (status, artist and notes columns are left empty for you).

The **art kit** (`tools/art_kit.gd`) renders a template and a reference image for every slot, checks delivered files, and puts new art side by side with the procedural art. See [The art kit](#the-art-kit).

## Contents

1. [Quick start](#quick-start)
2. [How the game uses art](#how-the-game-uses-art)
3. [Requirements for every image](#requirements-for-every-image)
4. [Requirements by category](#requirements-by-category)
5. [File names and formats](#file-names-and-formats)
6. [Options in art.json](#options-in-artjson)
7. [The art kit](#the-art-kit)
8. [Making art with image generators](#making-art-with-image-generators)
9. [Review checklist](#review-checklist)
10. [Production plan](#production-plan)
11. [Rights and provenance](#rights-and-provenance)
12. [For developers](#for-developers)

## Quick start

1. **Get the kit.** Download the `art-kit` artifact from the latest run of the **Tests** workflow on GitHub (Actions tab), or render it yourself (see [The art kit](#the-art-kit)). It holds `templates/`, `reference/`, `sheets/`, this guide, `SLOTS.md` and `slots.csv`.
2. **Pick a slot** in `SLOTS.md`, starting with priority 1. Read its brief.
3. **Open its template** (`templates/structures/radar.png`) on a layer above your work. It shows the canvas, the anchor, the footprint and notes. The reference (`reference/structures/radar.png`) shows the current procedural art at the same size and position: keep its footprint and scale, and improve everything else.
4. **Paint or generate** the image (see [Making art with image generators](#making-art-with-image-generators)), cut it out, and hide the template.
5. **Export a PNG** named after the slot, with transparency where the category needs it: `structures/radar.png`.
6. **Put it in your art folder** (create it if needed):

   | System | Folder |
   |---|---|
   | Windows | `%APPDATA%\Isles of Resistance\art\` |
   | macOS | `~/Library/Application Support/Isles of Resistance/art/` |
   | Linux | `~/.local/share/Isles of Resistance/art/` |

   Keep the category subfolders: `art/structures/radar.png`.
7. **See it in the game.** Start or load a game and press <kbd>F6</kbd> to reload art from disk (the game shows how many files it found). <kbd>F6</kbd> on the title screen reloads it too.
8. **Check it** with the art kit (`--check`) and fix every error before handing it over.

## How the game uses art

### Slots and keys

A slot is named `<category>/<name>`, for example `structures/radar`, `aircraft/bomber` or `icons/glyphs/supplies`. A file's **key** is its path inside the art folder without the extension: `structures/radar.png` supplies the key `structures/radar`. Extra files for the same slot add suffixes to the key (`structures/radar_damaged`), described in [File names and formats](#file-names-and-formats).

### Where the game looks

The game searches these folders in order and uses the first file it finds for each key:

1. Folders given on the command line with `--art-dir=<folder>` (repeatable), for example `godot --path . -- --art-dir=D:\art\drop3`. Use this to try a delivery without copying it anywhere.
2. Your art folder (`user://art`, see the table above).
3. `Assets/art/` in the project: the art that ships with the game.

So a file in your art folder overrides the shipped one, and an empty art folder changes nothing.

### Campaign versions (`real/`)

Skirmish is set in a fictional world; the Defend Taiwan campaign uses real places and equipment. A slot whose brief has a **Campaign version** line in `SLOTS.md` (39 of them) can take a second image for the campaign: put it in a `real/` subfolder of the same art folder, mirroring the normal path (`real/aircraft/bomber.png`). During the campaign the game looks for the `real/` file first and falls back to the shared one; Skirmish never uses `real/` files. Every slot works with the shared image alone.

### Fallbacks

- No file for a slot: the game draws it procedurally, as now.
- An extra file is missing (no `_damaged` image, no facing variant): the game uses the next best image, as described per category below.
- A file that cannot be loaded is skipped with a warning in the log, and the slot falls back.
- UI icons fall back to the procedural icon, which itself uses the map sprite if there is one.

### What the game still draws

Images replace the drawing of the subject only. The game keeps drawing everything that moves, changes or carries information, on top of or around the image:

| Over | The game adds |
|---|---|
| Structures | Name signs on the capital, cities and the foundry; name labels, health bars, selection and hover rings, the "ready" marker; smoke when damaged; scorch marks when damaged and no damage image is supplied; searchlights at the capital and the foundry. |
| Aircraft | The ground shadow (made from the same image), blinking navigation lights at the wingtips, a white strobe, contrails, the missile's exhaust flame, the gunship's rotor blur (unless an `_anim` strip is supplied), the stealth fighter's red haze. |
| Ships | Wakes behind the landing groups and civilian ships, the drone-boat swarm (several copies of one hull), bobbing. |
| Terrain | The raised sides of land hexes, coastlines and foam, roads, bridges, villages, farms, landmarks and the hex grid. |
| Effects | Flying debris, sparks and the screen shake. |
| UI | Every text, frame and ring; the colour of masks (glyphs and emblems). |

So **do not paint text, health bars, selection marks, wakes or shadows under aircraft**: they would double up.

### Reloading

<kbd>F6</kbd> in a game rescans the art folders and redraws the map, structures, aircraft, ships, icons and portraits. A panel that is already open (a mission briefing) shows the new picture when it reopens. On the title screen <kbd>F6</kbd> rescans and rebuilds the screen. Removing a file and pressing <kbd>F6</kbd> brings the procedural drawing back.

## Requirements for every image

### Scale and resolution

- The game measures the map in **world units**: one unit is one screen pixel at 100% zoom on the 1600 × 900 reference screen. The camera zooms from 0.55× to 1.9×, and the window scales with the screen.
- Map art is made at **4 pixels per unit**: a structure's 96 × 112 unit canvas is a 384 × 448 px image. That is close to one image pixel per screen pixel at full zoom on a 4K screen. Effects are made at 2 px per unit (they move fast and are many frames). Menus and mission art are in plain pixels.
- Any scale from 2 to 8 px per unit is accepted, as long as the **aspect ratio is exact**: the game stretches the image over the slot's canvas. The checker flags a wrong shape as an error.
- The game generates mipmaps, so images shrink cleanly when zoomed out. Design for the smallest size the slot is shown at (listed per category): a site must still read at 50 px tall, an icon at 24 px.

### Canvas and anchor

Every slot has a **canvas** (its full image area, in units) and an **anchor** (the point the game places on the map, in units from the top-left corner). `SLOTS.md` gives both in units and pixels, and the templates mark the anchor with a red cross. The anchor is:

- the centre of the hex for structures and terrain tiles,
- the centre of the airframe or hull for aircraft and ships (they rotate around it),
- the centre of the blast for effects and decals,
- the centre for icons and portraits.

Keep the subject's position relative to the anchor as in the reference image. Moving a building off its anchor moves it off its hex.

### Camera and projection

| Category | View |
|---|---|
| Structures | **Top-down oblique (three-quarter) view**: the ground plan seen from straight above and not foreshortened; walls, towers and masts rise straight up the image; the south faces (the walls facing the viewer) are visible. Orthographic: no perspective, no vanishing points, vertical edges vertical and parallel. |
| Aircraft, ships | **Plan view** from directly above, straight and level, **nose or bow pointing right** (east). The game rotates the image to the heading. |
| Terrain, decals | Straight down, no horizon. |
| Effects | The same high top-down camera; the effect faces the viewer. |
| Icons | Structure icons in the map's three-quarter view; aircraft and ships from above (the game turns them nose-up or to the upper right). Glyphs and emblems flat. |
| Portraits, menus, missions | Illustrations with their own camera. |

### Light and time of day

- The game is set **at night**. Map art is lit by **cool moonlight from the upper left** (north-west), with small warm and coloured lights (windows, beacons, screens).
- **Cast shadows fall to the lower right**, soft and semi-transparent (black at 30–45%). The game's own drawings offset a shadow by about (2 + 0.42 h, 1 + 0.2 h) units for something h units tall: a 30-unit mast throws its shadow about 15 units right and 7 down. Paint structure shadows into the image, on the ground of the plot.
- **Aircraft and ships have no shadow** in the image. The game draws the aircraft shadow on the ground from the image itself.
- **Terrain tiles are the exception**: paint them in even, soft **daylight** with no cast shadows. The game darkens them to night so they match the procedural map (art.json `"grade": "none"` turns that off for tiles painted at night).

### Palette

The map is dark navy and slate, so colour carries meaning. Keep saturated colour for these:

| Colour | Hex | Meaning |
|---|---|---|
| Teal | `#4FD1C4` | The defenders: the player's sites, units, UI accents. |
| Red | `#FF595E` | The attackers: enemy aircraft, ships and threats. Darker enemy red `#8C1C2B`. |
| Gold | `#FFD166` | The capital, rewards, scores, mission headings. |
| Neon pink | `#FF66BF` | Electronic warfare, the chip foundry, city signs. |
| Amber | `#FFB340` | Warning and work lights, fires. |
| Navigation red / green | `#FF4D4D` / `#66FF80` | Port and starboard lights, which the game draws on aircraft. |

Everything else stays muted: concrete, asphalt, olive, rust, navy. The sea and the night grade make the whole map dark navy and slate blue, so a site needs its lights and a clear silhouette to stand out. Mid-grey cut-out backgrounds (`#808080`) are only for generating and must not survive into the file.

### Content rules

These apply to every image, in both modes:

- **No text** of any kind: no lettering, numbers, signage, hull numbers, logos or brand names. The game draws its own labels and signs, which differ between Skirmish and the campaign.
- **No flags, national insignia, roundels, unit badges or real markings**, also on campaign aircraft and ships. A campaign version may follow a real type's shape (the planform of an F-16 or an H-6), never its markings.
- **No identifiable real buildings or landmarks.** Campaign art shows generic composites ("a dense East Asian capital"), not a real skyline, base or facility.
- **Portraits are invented people.** Never the likeness of a real person: no politicians, officers, celebrities or caricatures.
- **Tone:** grounded and serious, not gory. Damage shows burning roofs and wreckage, never casualties.
- **No faction is simply good or evil** (see [WORLD.md](WORLD.md)). Enemy art is menacing through shape and red light, not through caricature.

## Requirements by category

Sizes are at the recommended scale. Each slot's exact size, anchor and brief are in [art/SLOTS.md](art/SLOTS.md).

| Category | Folder | Slots | Canvas (units) | Image (px) | Anchor (px) | Background | Shown at |
|---|---|---:|---|---|---|---|---|
| Structures | `structures/` | 20 | 96 × 112 | 384 × 448 | (192, 288), hex centre | Transparent | 50–200 px tall |
| Aircraft | `aircraft/` | 11 | 48 × 48 | 192 × 192 | Centre | Transparent | 25–90 px across |
| Ships | `ships/` | 11 | 12 × 4 to 64 × 32 | 48 × 16 to 256 × 128 | Centre | Transparent | 7–120 px long |
| Terrain tiles | `terrain/` | 9 | 64 × 72 (ocean 256 × 256) | 256 × 288 (ocean 1024 × 1024) | Centre | Opaque (water: partly) | 35–130 px per hex |
| Decals | `decals/` | 2 | 40 × 28, 12 × 12 | 160 × 112, 48 × 48 | Centre | Transparent | Scaled to the blast |
| Effects | `fx/` | 4 | 32–160 per frame | 64–320 per frame, in a strip | Centre | Transparent | Scaled to the blast |
| UI icons | `icons/` | 54 | 32 × 32 | 128 × 128 | Centre | Transparent | 24–52 px |
| Portraits | `portraits/` | 37 | 64 × 64 | 256 × 256 | Centre | Any (cropped to a circle) | 44–56 px circle |
| Menus | `ui/` | 2 | — | 1920 × 1080, 1200 × 360 | — | Opaque; logo transparent | Full screen; 150 px tall |
| Mission art | `missions/` | 8 | — | 1280 × 720 | — | Opaque | 848 × 150 banner, 112 × 63 thumbnail; 772 × 170 on the prologue and epilogue |

### Structures

- **The plot.** Each site stands on one pointy-top hexagon, 59 units wide and 68 tall (236 × 272 px) around the anchor. Keep the site's ground pad inside it; the template outlines the hexagon and its neighbours. Tall parts rise above the plot and may overlap the hexes behind (up to the top of the canvas, 72 units above the anchor). Shadows may spill to the lower right.
- **Height.** Most sites rise about 22 units (88 px) above the anchor; the capital about 61, the radar station 49, the power station 46, cities 39, the cable landing and the foundry 37, and the EW site 32 units. The template marks the current height; stay near it so the skyline keeps its rhythm. The game measures how far your image reaches above the anchor to place the "ready" marker.
- **Signs.** The capital, cities and the foundry carry neon name signs that the game draws at fixed points, marked as boxes on their templates. Leave those spots free of important detail. With `"signs": false` in art.json the game leaves them out.
- **Damage.** Sites show three states: intact (health 60% and up), damaged (30–60%) and critical (below 30%). Without damage images the game draws scorch marks and smoke over the intact image. With `_damaged` and `_critical` images it uses them instead (still adding smoke unless `"smoke": false`); a missing `_critical` falls back to `_damaged`. Make the damage states from the finished intact image so nothing shifts between them: same layout, framing and light.
- **Ruins.** When a site is destroyed, its hex shows `structures/<name>_ruin`, or the generic `structures/ruin`, or the procedural rubble. Ruins are low and flat: scorched ground, rubble, twisted steel.
- **Lights overlay** (`_lights`, optional): the windows, beacons and screens on their own, on black or transparent. The game adds it on top with additive blending and pulses it gently (between 60% and 100% every 2 seconds, or every `"pulse"` seconds), so a site glows and breathes. Keep the same canvas and alignment as the base image.
- **Animation** (`_anim`, optional): a looping strip of frames with only the moving parts (a turning radar antenna) on transparency, drawn over the base image at 8 frames per second (or `"fps"`). Each frame has the full canvas size.
- **Facing (coastal sites).** Seven sites point at the water: flak, SAM, harbor, missile battery, power station, cable landing and the port city. Paint them with the **water to the east** (right). The game mirrors the image for sites whose water lies to the west. Mirroring also flips the moonlight, so for the best result supply facing variants: `_f0` east, `_f1` north-east, `_f2` north-west, `_f3` west, `_f4` south-west, `_f5` south-east (the direction of the nearest water). A variant is used as is; any facing without one uses the mirrored or plain image. At minimum, a `_f3` west version is worth making for the harbor and the port city. `"mirror": false` stops the mirroring.
- **Cities.** A city has one of three styles (towers, old town, port). `city_towers`, `city_oldtown` and `city_port` each replace their style; the generic `city` image stands in for any style without its own. The foundry (the chip fabrication park) uses `foundry`, or `city` without it.

### Aircraft

- Canvas 48 × 48 units (192 × 192 px), anchor at the centre, **nose to the right**, plan view.
- The image **rotates** with the heading: keep everything inside the inscribed circle (marked on the template). Size the airframe like the reference: a bomber spans about 30 units, a fighter 18, a decoy 16. Enemy aircraft are drawn at 1× and the player's interceptor at 1.15×.
- **Navigation lights.** The game blinks a red light on the upper wingtip and a green one on the lower, at fixed points per type, marked on the template and listed in `SLOTS.md` (for example the bomber's wingtips are 60 px either side of the centre line, 16 px behind the centre). Put the wingtips there and paint no bright lights of your own.
- **Leave out:** shadows, contrails, motion blur, the missile's flame (leave its tail clear) and the gunship's main rotor (the game spins one; or supply `gunship_anim`, a strip of rotor frames on transparency).
- In the threat list and info panel the map image doubles as the icon (turned nose-up) unless an `icons/enemies/<name>` icon exists.

### Ships

- Canvas per ship (from 12 × 4 units for a fishing boat to 64 × 32 for the carrier), anchor at the centre, **bow to the right**, plan view, rotated to the heading.
- No water, wake, foam or shadow: the image is the hull alone (the game adds wakes where it needs them).
- `ships/droneboat` is a single small hull; the game draws a swarm of several.
- `ships/landing_*` are the amphibious group (one assault ship, two landing ships, one escort); `ships/ambient_*` are the civilian traffic that sails past in the background (keep them dimmer and less detailed than warships).

### Terrain tiles

- Canvas 64 × 72 units (256 × 288 px), anchor at the centre. The game cuts a **pointy-top hexagon** with a corner radius of 34.5 units (138 px) out of the tile, centred; the template shades everything outside it. Paint the whole rectangle anyway, continuing the texture past the hexagon, so filtering never shows an edge.
- **Every hex is drawn separately** and neighbours meet edge to edge, so the tile's edges must be calm: no strong feature, line or colour shift near the border, and the same average colour and density all over.
- **Variants:** up to four per terrain (`plains.png`, `plains_2.png`, `plains_3.png`, `plains_4.png`). The game picks one per hex. Make them clearly the same ground with different details, so no repeating pattern shows and no hex stands out.
- **Daylight colours, no cast shadows** (the game grades to night). Land hexes are raised by their elevation; the game draws their sides, coastline, foam and the grid.
- **Decorations.** On a textured hex the game stops drawing its procedural decorations (trees on forests, mounds and terraces on hills, peaks on mountains, grass tufts and hedges on plains, pebbles and tide lines on beaches, lights on the mainland), so the tile must contain them; roads, villages, farms and landmarks are still drawn on top. Mountains lose their raised peaks this way: paint the relief into the tile with soft shading from the upper left (no cast shadows), or set `"decor": true` to keep the procedural decorations on top of the tile.
- **Water overlays:** `terrain/deep` and `terrain/shallow` lie over the animated sea, so they are semi-transparent: 35–50% opacity for deep water, 50–65% for shallows.
- **The sea:** `terrain/ocean` is a seamless texture 256 units square (1024 × 1024 px) that tiles across all water and drifts slowly. Its opposite edges must continue into each other. The sea shader blends it in (`"mix"`, 1.0 by default) and adds its own moving crests and glints, so keep it calm, dark and free of anything that would repeat visibly.
- **The mainland** (`terrain/mainland`) is the far shore of the campaign map, which the player cannot use: dark, built-up, desaturated, with scattered lights, so it never looks like playable land.

### Decals

- Marks the fighting leaves on the ground: `scorch` (40 × 28 units) and `crater` (12 × 12 units). The game scales them to the size of each blast, mirrors them at random and fades old ones, so keep them generic and soft-edged, semi-transparent, with no ground texture around them.

### Effects

- A **horizontal strip of square frames**, left to right, each frame the slot's canvas at 2 px per unit: the explosion is 96 units (192 px per frame), so 8 frames make a 1536 × 192 px strip.
- Played **once**, over the slot's duration (0.5–1.2 s, listed in `SLOTS.md`) or at `"fps"`; scaled to the blast and mirrored at random. Centre the effect on the anchor in every frame.
- Transparent background with straight (not premultiplied) alpha. Fire and flashes generated on black convert well (luminance to alpha), but dark smoke does not: render smoke with alpha from a VFX tool (EmberGen, Houdini, Blender) or paint it.
- The game still throws its own debris and sparks over the strip.

### UI icons

- 32 × 32 units (128 × 128 px) on transparency, the subject inside the central circle (28 units across, marked on the template). Shown at 24–52 px: bold silhouettes, a dark outline, little interior detail. Check them at 24 px.
- **Full-colour icons** (`icons/structures/*`, `icons/units/*`, `icons/enemies/*`): the build bar, info panel and threat list show them as they are (dimmed when unaffordable).
- **Masks** (`icons/glyphs/*`, `icons/emblems/*`): white shapes, with greys for inner detail, on transparency. The game colours them (resource colours, faction colours). `"tint": false` shows them in their own colours instead.

### Portraits

- 256 × 256 px, **cropped to a circle** with a ring in the faction colour drawn by the game. Keep the face in the middle of the circle with the eyes about 42% from the top (marked on the template).
- They appear small (44–56 px) in radio calls, briefings, decisions and the Intel Archive, so use strong value contrast, a simple dark background and a clear silhouette. A portrait replaces the speaker's faction emblem.
- Each brief gives the character, their look and the faction's rim-light colour. Invented people only.

### Menus

- **Title background** (`ui/menu_background`, 1920 × 1080): replaces the animated archipelago behind the title menu. The game scales it to cover the window and crops what does not fit, so keep the subject away from the edges, and darkens the edges and the left side a little. The title, story text and menu sit on the **left half**: keep it calm and dark.
- **Logo** (`ui/logo`, 1200 × 360, transparent): replaces the text title, shown 150 px tall. Stay inside the safe area marked on the template.

### Mission art

- 1280 × 720 (16:9). The **briefing** shows a wide banner (848 × 150 on screen) cut from the **middle band** of the image, about 1280 × 226 px around the centre line; the **campaign list** shows the whole picture as a 112 × 63 thumbnail. Keep the action in the middle third.
- These are illustrations of the campaign's situations at the level of a news photograph or a poster: no real buildings, no identifiable real bases, no real people.
- `missions/prologue` and `missions/epilogue` head the campaign's two story pages as a 772 × 170 banner cut from the middle band. They are about ordinary places at night (a street corner, a harbor), not about weapons: keep them quiet, generic and free of brand names.

## File names and formats

```text
<category>/<slot>[_f<0-5>][_<state>][_<n>].<ext>
real/<category>/<slot>...          campaign version (optional)
```

| Part | Values | Used by |
|---|---|---|
| `_f0` … `_f5` | Facing: the direction of the nearest water (east, north-east, north-west, west, south-west, south-east) | The seven coastal structures |
| `_damaged`, `_critical`, `_ruin` | Damage states | Structures |
| `_anim` | A looping strip of frames | Structures, aircraft |
| `_lights` | An additive glow layer | Structures |
| `_2` … `_4` | Variants | Terrain tiles (except the ocean) |

The parts come in this order: `structures/harbor_f3_damaged.png`, `structures/city_port_f1_lights.png`, `terrain/plains_3.png`, `real/aircraft/bomber.png`. Use lower-case names (the game matches them case-insensitively, but other tools may not). `SLOTS.md` lists the extra files each slot takes, and the checker rejects any other suffix.

**Formats:** PNG (preferred; 8-bit RGBA, sRGB, straight alpha), WebP, or JPEG for opaque images only (terrain tiles, the ocean, the title background, mission art, portraits). Keep working files (`.psd`, `.kra`, `.xcf`, `.tif`…) out of the art folder; the checker warns about them. Files above 8 MB get a warning. The game skips (and the checker reports as an error) any image over 8192 px on a side, over 32 megapixels or over 64 MB, so a broken file can't make it run out of memory. An `art.json` file can be up to 1 MB; an option with the wrong type of value is ignored, and numbers are kept to a sensible range (for example `fps` 0.1–120, `frames` 1–256, `mix` 0–1).

## Options in art.json

Each art folder may hold an `art.json` with options per slot or per file. A key can be a slot (`structures/harbor`), a file key (`structures/harbor_f3`), or a campaign key (`real/aircraft/bomber`, used only in the campaign). Options for a file override those for its slot, and a folder searched earlier overrides a later one.

```json
{
  "structures/radar": { "pulse": 1.2 },
  "structures/harbor": { "mirror": false },
  "aircraft/gunship_anim": { "fps": 24 },
  "fx/explosion": { "duration": 0.8 },
  "terrain/plains": { "grade": "none", "decor": true },
  "terrain/ocean": { "mix": 0.7 },
  "icons/emblems/plum": { "tint": false }
}
```

| Option | For | Default | Effect |
|---|---|---|---|
| `fps` | Strips (`_anim`, effects) | 8 for loops; effects use `duration` | Frames per second. For an effect it sets the length (frames ÷ fps). |
| `frames` | Strips | Width ÷ frame width | The number of frames, if the strip has spacing or odd frames. |
| `duration` | Effects | Per slot (0.5–1.2 s) | How long the effect plays. |
| `mirror` | Coastal structures | `true` | Mirror the image for sites facing west. |
| `signs` | Structures | `true` | Draw the game's neon name signs. |
| `smoke` | Structures | `true` | Draw the game's smoke when damaged. |
| `pulse` | Structures with `_lights` | 2.0 | Seconds per pulse of the lights overlay. |
| `grade` | Terrain tiles | `"night"` | `"none"`: show the tile's own colours instead of grading it to night. |
| `decor` | Terrain tiles | `false` | Keep the procedural decorations (trees, peaks, terraces, grass tufts) on textured hexes. |
| `mix` | `terrain/ocean` | 1.0 | How strongly the texture replaces the procedural sea (0–1). |
| `tint` | Icons | `true` for glyphs and emblems | Colour the icon as a mask. |

## The art kit

`tools/art_kit.gd` runs with the Godot 4.4 editor binary (the same one that runs the game from source). Run it from the project folder:

```sh
# Templates, references and contact sheets into art_kit/ (needs a display; on a server use xvfb-run)
godot --path . -s tools/art_kit.gd -- --render
godot --path . -s tools/art_kit.gd -- --render --only=structures/     # one category or slot

# Check a delivery: names, shapes, sizes, transparency, strips, tiling, art.json
godot --headless --path . -s tools/art_kit.gd -- --check=D:/art/drop3
godot --headless --path . -s tools/art_kit.gd -- --check                 # the folders the game loads
godot --headless --path . -s tools/art_kit.gd -- --check=D:/art/drop3 --strict --report=report.txt

# Side by side: the procedural art and the new art, drawn the way the game draws them
godot --path . -s tools/art_kit.gd -- --compare=D:/art/drop3 --out=D:/art/drop3_compare

# Regenerate docs/art/SLOTS.md and slots.csv after changing the catalogue
godot --headless --path . -s tools/art_kit.gd -- --docs
```

| Output | What it is |
|---|---|
| `templates/<slot>.png` | The canvas at the recommended size: grid (8 units), anchor, footprint or hexagon, height, sign boxes, nose arrow, wingtips, safe areas, crop bands. Use it as a guide layer; never export it. |
| `reference/<slot>.png` | The current procedural art at the same size and anchor (structures also `_damaged`, `_critical` and `_ruin`). Use it for footprint, scale and as a structure guide for image-to-image generation. |
| `sheets/<category>.png` | Every reference of a category on one page. |
| `--check` report | One line per file: OK, WARN or ERROR, then coverage per category. Exit code 1 on errors (and on warnings with `--strict`). |
| `--compare` sheets | Per category, each new image next to the procedural one, in game conditions (night grade, the hex, rotation, mirroring). |

The checker's **errors** (the game would misplace or not show the image): a name that matches no slot or uses a wrong suffix, a wrong aspect ratio, an image smaller than 1 px per unit, a cut-out category without transparency, an unreadable file. Its **warnings** (it works but probably looks wrong): low or excessive resolution, an opaque canvas edge (background left in or subject cut off), transparent holes in a land tile, opaque water overlays, an ocean that does not tile, a coloured mask, a one-frame strip, a strip that does not divide into whole frames, upper-case names, duplicates, working files, unknown art.json options.

## Making art with image generators

Every slot in `SLOTS.md` comes with a ready-made **prompt** (and, for campaign slots, a campaign prompt) and a **negative prompt**. They are built from four parts, so they work in any generator and can be changed in one place:

1. **Style prefix** (all map art and portraits): the game's look, stylized realism like a detailed miniature diorama, matte, cool blue-grey shadows, teal `#4FD1C4` and red `#FF595E` accent lights.
2. **Framing** for the category: the camera and the frame (for structures: orthographic top-down three-quarter view, a single site on its hexagonal plot, nothing cut off).
3. **Subject**: the slot's brief (plus the campaign look for `real/` versions).
4. **Finish** for the category: the light and the background (structures: moonlight from the upper left, isolated on flat mid-grey).

The negative prompt rules out text, flags, insignia, logos, frames, blur and the category's typical failures (perspective and horizons for structures, side views and shadows for aircraft). For a generator without negative prompts, add "no text, no flags, no insignia, no logos" to the prompt.

### The workflow

1. **Generate large, in the slot's aspect.** Use the ratio in `SLOTS.md` (structures 6:7, aircraft 1:1, terrain 8:9, mission art 16:9). Generate at 1024 px or more on the long side; where only squares are offered, generate square with the subject smaller and crop. Make several candidates per slot.
2. **Keep the layout with structure guidance.** For structures, aircraft and ships, the strongest method is to start from the kit's **reference image**: use it as the init image for image-to-image (strength 0.55–0.75) or as a control image (edges, line art or depth). The result then keeps the footprint, the height and the camera, which pure text prompts rarely get right.
3. **Choose for readability, not detail.** Look at each candidate at 25% size. Reject anything with perspective (converging verticals), a wrong light direction, text-like marks, flags or insignia, or a silhouette that does not read.
4. **Cut it out.**
   - Structures, aircraft, ships and icons are generated on flat mid-grey: remove the background with a background-removal tool or a colour key, then clean the edge (defringe; no grey halo).
   - Decals are generated on white: turn darkness into opacity (a multiply-style conversion).
   - Effects and masks are generated on black (masks as white on black): turn brightness into opacity.
5. **Fit it to the template.** Scale and move it so the footprint, anchor and height match the reference; aircraft nose right, inside the circle, wingtips on the markers; structures on their plot.
6. **Restore the shadow** (structures). Background removal deletes the generated cast shadow. Paint a soft one onto the ground to the lower right (black, 30–45% opacity, blurred), as long as the site is tall.
7. **Split out the lights** (optional). Copy the windows, beacons and screens to a layer on black and export it as `_lights`; dim them a little in the base image.
8. **Make the states from the finished image.** For `_damaged`, `_critical` and `_ruin`, use the intact image as the init image at 40–60% strength with the state prompts in `SLOTS.md`, or paint over it. Overlay the result on the intact image to check that nothing moved.
9. **Size and export.** Downscale to the exact pixel size with a good filter (Lanczos). If the generator's output is too small, upscale it with an upscaling model first, then downscale. Export 8-bit RGBA PNG, sRGB, straight alpha.
10. **Check and look.** Run `--check`, fix every error, then see it in the game with <kbd>F6</kbd> at the closest and farthest zoom, and with `--compare`.

### Category notes

- **Terrain tiles** generate as plain square textures: crop the 8:9 tile from a larger texture, blur or clone out any feature near the edges, and keep the variants as crops from the same texture so they match. Check them together in the game: a patch of plains should read as one field, not a quilt.
- **The ocean** must tile. Use a generator's tiling mode, or offset the image by half its size and repair the seams; the checker measures the seams.
- **Effects** rarely come out of image generators as usable frame sequences. Use a VFX tool, a stock effect licensed for games, or hand-painted frames. A generator is still useful for a single key frame to set the look.
- **Icons:** generate large and simple, then redraw or vector-trace them; at 24 px only the silhouette survives.
- **Portraits:** generate the character from the brief, then check that it does not resemble any real person. Keep the background dark and simple, and the rim light in the given faction colour.
- **Mission art** can be generated at 16:9 directly. Check it for accidental real landmarks, flags and text.

### Consistency across a set

- Fix the style first: make one structure, one aircraft, one terrain tile and the title background, review them in the game together, and adjust the style prefix if needed before scaling up.
- Keep the same model, settings and style reference (an approved image, or a style adapter or model trained on approved art) for a whole category.
- Review whole categories with the contact sheets (`--render` for the references, `--compare` for the new art), not single images: the scale, light and saturation should match across a category and between categories.

## Review checklist

For each image before it is accepted:

- [ ] The name matches a slot and `--check` reports no errors.
- [ ] Exact aspect ratio; recommended size (or at least 2 px per unit).
- [ ] Transparent where the category needs it; no halo, no leftover background, nothing cut off at the edge.
- [ ] The footprint, anchor and height match the template and the reference; aircraft and ships nose or bow right, inside the circle.
- [ ] Orthographic view: no vanishing points; vertical edges vertical (structures).
- [ ] Moonlight from the upper left; shadows to the lower right (structures only; none on aircraft and ships; terrain in even daylight).
- [ ] Reads at the smallest size the slot is shown at.
- [ ] Saturated colour only where it means something (teal, red, gold, pink, amber).
- [ ] No text, flags, insignia, logos, real landmarks or real people.
- [ ] The damage states line up with the intact image; the lights layer lines up with the base.
- [ ] Terrain: edges calm, variants match, the ocean tiles; water overlays semi-transparent.
- [ ] Seen in the game (<kbd>F6</kbd>) at both ends of the zoom, in Skirmish and, for slots with a campaign version, in the campaign.
- [ ] Its provenance is recorded (see below).

## Production plan

**Scope.** 158 slots; a complete set, with every structure in its three damage states plus ruin and four variants of each land and water tile, is about 239 images. Facing variants, lights overlays, animation strips and the 39 campaign versions are optional on top.

| Priority | Slots | Images | What |
|---|---:|---:|---|
| 1 | 28 | 88 | What every player sees first: the capital, the city and its three styles, the foundry, the power station, cable landing, flak battery, radar, SAM site, airbase and harbor; the drone, Kitefang, fighter, bomber, cruise missile and the player's interceptor; seven land and water tiles; the title background and logo. |
| 2 | 114 | 132 | The core cast: the remaining structures and the generic ruin, the other aircraft, all warships and the amphibious group, the ocean and mainland, all effects, all 54 UI icons and 37 portraits. |
| 3 | 16 | 19 | Finishing touches: the research lab, civilian traffic, decals, the six mission illustrations and the pictures for the campaign's prologue and epilogue. |

**Suggested milestones:**

1. **Style test**: `structures/radar`, `structures/flak`, `terrain/plains` (with variants), `aircraft/drone`, `ui/menu_background`. Review them together in the game and settle the style before anything else.
2. **Priority 1**, including damage states for the structures.
3. **Priority 2** in batches by category (aircraft and ships; terrain and effects; icons; portraits).
4. **Priority 3**, facing variants for the coastal sites, lights overlays, then the campaign versions.

Track progress in `slots.csv`: it has `status`, `artist` and `notes` columns and opens in any spreadsheet. The checker's coverage section counts the plain images per category.

## Rights and provenance

- Deliver only work you made or have the right to license to the project. Everything shipped with the game falls under the project's license, so say so if a file needs a different one.
- **Image generators:** use only tools whose terms allow commercial use of the output. Do not use other artists' work, screenshots of other games or photos you do not have rights to as init images, style references or training data. The kit's reference images are the project's own and safe to use.
- **Fonts:** the logo may use Chakra Petch, the game's font (SIL Open Font License, in `Assets/fonts/`). Other fonts need a license that allows use in a logo.
- **Record the provenance** of every file in `slots.csv` (`notes`): the artist, the tool and model if generated, the source of any stock material, and its license.

## For developers

- **Shipping art.** Approved files go into `Assets/art/`, in the same layout as an art folder, with its `art.json` if needed. Godot imports them with mipmaps (project default), and the export presets include them and `Assets/art/*.json`; the art kit and docs stay out of the builds. CI checks `Assets/art/` with `--check` and fails on errors.
- **The code.** `Scripts/view/ArtSlots.gd` is the catalogue (canvases, anchors, states, briefs); `Scripts/view/Art.gd` loads files, resolves names, draws images and builds the terrain atlas (terrain stays a single draw call). Each place that draws a slot calls `Art.draw(...)` (or `Art.structure`, `Art.tex`, `Art.icon_key`) and falls back to its procedural drawing when that returns nothing. `Art.enabled = false` turns all art off.
- **Adding a slot.** Add it to the right table in `ArtSlots.gd` with a brief, call `Art.draw` with a procedural fallback where it is drawn, then run `--docs` to regenerate `SLOTS.md` and `slots.csv`. The test suite fails while they are out of date.
- **Tests.** `tests/run_tests.gd` covers the catalogue, file names, loading, placement, fallbacks, options and the checker; `tests/art_test.gd` (rendered) installs test images and checks that the menu, map, sea, icons, a briefing and a portrait show them, and that <kbd>F6</kbd> brings the procedural art back.
