# Art Groundwork Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the Command Table look in code (a layered relief board, laminated pieces with one glyph per kind, events as projected light, a machined console, printed documents and player aid, the wafer title) so the game is complete with no art files and the reference pictures can drop in.

**Architecture:** One palette source (`Scripts/core/Palette.gd`) holds every role colour, board ink and material. A glyph set (`Scripts/view/Glyphs.gd`) and a tile renderer (`Scripts/view/Pieces.gd`) draw every piece on the board and every icon in the interface, so the two stay identical. The map nodes, the board, the sheets over it, the console (`Scripts/ui/ConsoleStyle.gd` behind `UITheme`), the documents, the title and the art pipeline are then switched over task by task, each guarded by headless tests in `tests/run_tests.gd` and the rendered checks.

**Tech Stack:** Godot 4.8 (GDScript, GL Compatibility), headless tests (`tests/run_tests.gd`), rendered tests under Xvfb (`tests/input_playtest.gd`, `tests/art_test.gd`, `tests/screenshots.gd`), the art kit (`tools/art_kit.gd`), Python 3 with Pillow for the installer artwork.

**Spec:** `docs/superpowers/specs/2026-12-24-art-direction-design.md` (read it first, with the reference images beside it; this plan implements its Work breakdown, Code work). Tasks 1–4 were written for an earlier direction and are complete: their palette roles, faction colours, single colour source and fonts carry over unchanged. Tasks 5–18 replace the earlier Tasks 5–13.

## Global Constraints

- Role colours (exact): cobalt `#2A5BFF` (tile face `#2450E6`), poster white `#F4EEDC`, signal red `#E8352E`, crimson `#9E1B2A`, night navy `#0B1430`, medal gold `#F5C84C`, neon pink `#FF66BF`, amber `#FFB340`, teal `#4FD1C4`, steel silver `#B9C6DB`, ramp `#E23A3A #F08A2B #F5D44A #4FCB8E #38B6E0 #6A5CE6`.
- Board inks (exact): sea `#10204C` (north-west) to `#0A1636` (south-east); shelves `#0F2152` and `#152F68`, rims `#3A58A2` and `#5174C4`; beach `#958B70`, plains `#4C6B58`, forest `#3F5E4C`, hills `#646F5B`, mountains `#797B73`, towns `#596161`; coastline `#ECE6D6`; island edge `#1E2A23`; shadows `#01030A`.
- One lamp from the north-west for everything: highlights on upper-left edges, the edge visible on the south side, shadows down and to the right. Projected light ignores the lamp.
- Pieces: edge = face darkened by half, 8.5 % of the span; grain at most 25 %; bevel from white (about 60 %) at the top-left to black (about 34 %) at the bottom-right; a contact shadow (about 60 %) and a soft shadow (about 40 %).
- Shapes: square = site, disc = your unit, diamond = hostile, small bone square = civilian traffic. A known enemy at a stale position, or an estimate, is printed, never a tile.
- Sizes, as fractions of the hex width (59 units): counter 0.58, capital 0.65, foundry 0.6, disc 0.36, large diamond 0.43, small diamond 0.28, civilian 0.25.
- Contrast: a glyph at least 4.5:1 on its face; body text at least 4.5:1 against the lightest point of its background's texture; large headings 3:1; non-text marks 3:1 against night navy.
- Blue means only the player; red only for the attacker, status and conventional point lights. Every colour comes from `Palette.gd` (`test_palette_single_source` stays green).
- Renderer: GL Compatibility, also through the Direct3D software renderer. No per-pixel effect over the whole screen; textures are small tiling images; the board stays one batched mesh, redrawn only when the map changes.
- `application/config/version` in `project.godot` stays `1.4.0`.
- Content rules: no text, flags, insignia, real markings, real buildings or real people in art or briefs; no white twelve-ray sun on blue.
- Tests are updated, never loosened; a check goes only with the feature it checks. Every task ends with `tests/run_tests.gd` at 0 failures and `tests/check_scripts.gd` clean; tasks that change drawing also run the playtest and the art test.
- Commits end with the two trailer lines `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01S9ahe4jbNij5TJsKopjcHh`.

**Commands** (`godot` is the Godot 4.8 editor binary; a new `class_name` needs `godot --headless --path . --import` before the tests see it):

- Scripts: `tests/run_checked.sh timeout 300 godot --headless --path . -s tests/check_scripts.gd`
- Unit tests: `tests/run_checked.sh timeout 900 godot --headless --path . -s tests/run_tests.gd` → last line `N checks, 0 failures`
- Playtest: `tests/run_checked.sh timeout 900 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s tests/input_playtest.gd -- --sandbox` → `N input checks, 0 failures`
- Art kit: `tests/run_checked.sh timeout 300 godot --headless --path . -s tools/art_kit.gd -- --check=res://Assets/art` → 0 errors
- Art test: `tests/run_checked.sh timeout 600 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s tests/art_test.gd -- --sandbox` → 0 failures
- Screenshots: `xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s tests/screenshots.gd -- --sandbox <scratch folder>` (look at them; never write into `docs/` until Task 18)

## Review Focus

1. **Camera zoom at its extremes:** pieces, glyphs and hairlines stay crisp, and edges and shadows scale with the piece, never wider than it. Pinned by `test_pieces` (Task 7) at spans 12 and 120.
2. **Partial or broken art sets:** some site photographs or recognition cards missing, a supplied glyph without `art.json`, an unreadable file; each falls back (the counter in the tray, the glyph on the card, the drawn glyph) without errors. Pinned by `test_reference_pictures` (Task 13) and the art test's fallback checks (Task 16).
3. **A late wave with many aircraft:** 60 hostile tokens with leaders and history dots stay smooth on the software renderer. Pinned by `test_token_cost` (Task 9): 60 tokens recorded into one `CanvasBatcher` stay under 36,000 vertices.
4. **Saves from 1.4.0** with ruins, damaged sites and last-seen carriers load and show flipped counters, pips and dashed outlines. Pinned by `test_saved_board` (Task 8) and the last-seen carrier check in `test_tokens` (Task 9).
5. **Night missions with fog and weather:** names and pieces stay readable under the darkest lamp. Pinned in `test_board` (Task 10): bone names against the lamp-darkened sea at full night keep 4.5:1, and in `test_sheets` (Task 11): no piece of the player's ever sits under fog.

---

### Task 1: The palette source

**Files:**
- Create: `Scripts/core/Palette.gd`
- Modify: `Scripts/core/Defs.gd` (lines 31–37)
- Test: `tests/run_tests.gd` (new `test_palette()`, called from `_init()`)

**Interfaces:**
- Produces (`class_name Palette`):
  - Role constants (`Color`): `COBALT`, `COBALT_FILL` `#1F48D8` (filled controls under poster-white text), `POSTER_WHITE`, `SIGNAL_RED`, `ALERT_FILL` `#C8231F` (filled alert bands under poster-white text), `CRIMSON`, `NIGHT_NAVY`, `ULTRAMARINE`, `MEDAL_GOLD`, `NEON_PINK`, `AMBER`, `TEAL`, `STEEL_SILVER`, `TEXT := POSTER_WHITE`, `TEXT_DIM` `#A9B3C9`, `PAPER := POSTER_WHITE`, `INK := NIGHT_NAVY`, `GOOD` (today's `Defs.GOOD` value).
  - `const RAMP: PackedColorArray` (the six ramp colours in order) and `const BAND: PackedColorArray = [SIGNAL_RED, RAMP[1], MEDAL_GOLD, POSTER_WHITE, COBALT]` (written out as literals).
  - Design language: `OUTLINE` `#121B57`, `SHADOW` `#0E1A6A`, `const SHADOW_ALPHA := 0.32`, and `const TONES := {"white": [#FFFFFF, #C8D3F4], "cobalt": [#4B7BFF, #2147DA], "ivory": [#FFF4DC, #E8CDA8], "crimson": [#E0333F, #A8182C], "gold": [#FFD95E, #EFA42A], "pink": [#FF7EC8, #E2449F], "peach": [#FFD5B4, #F2A886], "lavender": [#FBDCEE, #868DE8], "plains": [#42BF94, #37B189], "forest": [#33AE86, #2BA27D], "hills": [#4BBC93, #41AF89], "sand": [#F6CBAB, #EDBB9B]}` (lit, shade; the spec's Design language table).
  - Sea: `SEA_LIT` `#3A6CFF`, `SEA` `#2449E8`, `SEA_DEEP` `#1932BE`.
  - `static func luminance(c: Color) -> float` (WCAG relative luminance of an sRGB colour).
  - `static func contrast(a: Color, b: Color) -> float` (WCAG ratio, 1..21).
  - `static func on_dark(c: Color, bg: Color = NIGHT_NAVY) -> Color`: `c` lightened toward white in small steps until `contrast(result, bg) >= 4.5`; `c` itself when it already passes.
  - `static func on_paper(c: Color) -> Color`: `c` darkened toward black in small steps until `contrast(result, PAPER) >= 4.5`.
  - `static func ramp_at(t: float) -> Color`: piecewise-linear across `RAMP`, `t` clamped to 0..1.
  - `static func bb(c: Color, text: String, paper := false) -> String`: `"[color=#%s]%s[/color]"` using `on_paper(c)` or `on_dark(c)` and `to_html(false)`.
- `Defs.gd` keeps its names as aliases: `PLAYER_COLOR := Palette.COBALT`, `ENEMY_COLOR := Palette.SIGNAL_RED`, `GOLD := Palette.MEDAL_GOLD`, `WARN := Palette.AMBER`, `BAD := Palette.SIGNAL_RED`, `INTEL := Palette.TEAL`, `GOOD := Palette.GOOD`.

- [ ] **Step 1: Write `test_palette()`**

```gdscript
func test_palette() -> void:
	section("palette")
	check(Palette.COBALT == Color("#2A5BFF") and Palette.POSTER_WHITE == Color("#F4EEDC") and Palette.SIGNAL_RED == Color("#E8352E"), "core colours match the spec")
	check(Palette.CRIMSON == Color("#9E1B2A") and Palette.NIGHT_NAVY == Color("#0B1430") and Palette.ULTRAMARINE == Color("#1C2A9C"), "shade and ground colours match the spec")
	check(Palette.MEDAL_GOLD == Color("#F5C84C") and Palette.NEON_PINK == Color("#FF66BF") and Palette.AMBER == Color("#FFB340"), "accents match the spec")
	check(Palette.TEAL == Color("#4FD1C4") and Palette.STEEL_SILVER == Color("#B9C6DB"), "intel teal and Hesperian silver match the spec")
	check(Palette.OUTLINE == Color("#121B57") and Palette.SHADOW == Color("#0E1A6A") and is_equal_approx(Palette.SHADOW_ALPHA, 0.32), "the contour and shadow match the spec")
	check(Palette.TONES["white"] == [Color("#FFFFFF"), Color("#C8D3F4")] and Palette.TONES["ivory"] == [Color("#FFF4DC"), Color("#E8CDA8")] and Palette.TONES.size() == 12, "object tones match the spec")
	for k in Palette.TONES:
		check(Palette.luminance(Palette.TONES[k][0]) > Palette.luminance(Palette.TONES[k][1]), "the lit tone of %s is lighter than its shade" % k)
	check(Palette.SEA_LIT == Color("#3A6CFF") and Palette.SEA == Color("#2449E8") and Palette.SEA_DEEP == Color("#1932BE"), "sea colours match the spec")
	check(Palette.RAMP == PackedColorArray([Color("#E23A3A"), Color("#F08A2B"), Color("#F5D44A"), Color("#4FCB8E"), Color("#38B6E0"), Color("#6A5CE6")]), "the ramp has the six spec colours in order")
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
```

`_cvd(c: Color, kind: String) -> Color` is a test helper in `run_tests.gd`: convert to linear RGB, apply the Machado et al. (2009) severity-1.0 matrix for the kind, convert back to sRGB, clamp.

- [ ] **Step 2: Run the unit tests and confirm `test_palette` fails** ("Palette" is not declared).
- [ ] **Step 3: Create `Palette.gd` and point `Defs.gd`'s constants at it**, per the Interfaces block.
- [ ] **Step 4: Run the unit tests and the script check.** Expected: `0 failures` (other tests that compared the old colours, if any, are updated to the palette names, not deleted).
- [ ] **Step 5: Commit** `Add the palette source for the new look`.

### Task 2: Faction and category colours

**Files:**
- Modify: `Scripts/core/Lore.gd` (6–15), `Scripts/core/Missions.gd` (14–20), `Scripts/ui/UITheme.gd` (`kind_color` 162–174, `person_emblem` 189–198), `Scripts/core/Defs.gd` (`ESCALATION` 231–241), `Scripts/ui/HUD.gd` (resource chips 120–127), `Scripts/ui/DebriefPanel.gd` (61), `Scripts/view/StructureNode.gd` (`name_color` 80–85), `Scripts/ui/ResearchPanel.gd`, `Scripts/ui/CyberOpsPanel.gd`
- Test: `tests/run_tests.gd` (new `test_faction_colours()`)

**Interfaces:**
- Consumes: Task 1's constants.
- Produces: `Palette.SEA_GREEN`, `Palette.FACTION_PINK`, `Palette.LIME`, `Palette.HALBERD_GREY` (today's values for the Littoral Compact, Japan/Harmony Grid, the Null Collective and Halberd, moved from Lore/Missions unchanged).

- [ ] **Step 1: Write `test_faction_colours()`**: Tessera and Taiwan (`roc`) are `Palette.COBALT`; the Commonwealth and the PRC `Palette.SIGNAL_RED`; Hesperia and the US `Palette.STEEL_SILVER`; civilians and TLW `Palette.MEDAL_GOLD`; the key colours of Tessera, the Commonwealth, Hesperia and the Littoral Compact are pairwise different; every faction key has `Palette.contrast(key, Palette.NIGHT_NAVY) >= 3.0`; no faction other than Tessera/Taiwan uses `Palette.COBALT`; `Defs.INTEL` is teal.
- [ ] **Step 2: Run the unit tests and confirm the new checks fail.**
- [ ] **Step 3: Switch every faction and category map to palette constants.** Intel and research uses that hold blue literals become `Palette.TEAL`; Hesperian support ("allies") chips become `Palette.STEEL_SILVER`; escalation rungs and name colours use the nearest role.
- [ ] **Step 4: Run the unit tests and the script check** → 0 failures.
- [ ] **Step 5: Commit** `Give each faction its new key colour; blue now means only the player`.

### Task 3: One source for every role colour

**Files:**
- Modify: the files holding copies (`UITheme.gd` 5–10 and 33, `MainMenu.gd` 245, `StoryPanel.gd` 10, `Lore.gd` 56, `Missions.gd` 19, `tools/art_kit.gd` 775–782), the ~25 neon-pink sites (Installations, UITheme, HUD, MainMenu, TutorialCoach, Game), amber outside `Installations.AMBER` (`Effects.gd` 258, `Icons.gd` 162, `HUD.gd` 125, `Game.gd` 1357), and the 112 BBCode tags (HUD 49, HowToPlayPanel 23, Game 17, DebriefPanel 12, TutorialCoach 5, GameOverPanel 5, CodexPanel 1; runtime `to_html` at `HUD.gd` 817 and `DirectivePanel.gd` 65)
- Test: `tests/run_tests.gd` (new `test_palette_single_source()`)

**Interfaces:**
- Consumes: `Palette.bb()`, role constants.

- [ ] **Step 1: Write `test_palette_single_source()`**: read every `.gd` under `res://Scripts` and `res://tools` except `Palette.gd`; fail with the file name for any `"[color=#"`, any of the hex strings `4fd1c4 4fd1c5 ff595e ffd166 ff66bf ffb340 2a5bff e8352e f5c84c f4eedc 0b1430` (case-insensitive), and `Color(0.31, 0.82, 0.77`.
- [ ] **Step 2: Run the unit tests and confirm it fails**, listing the files.
- [ ] **Step 3: Replace each copy with the palette.** BBCode becomes `Palette.bb(role, text)`; map today's tag colours to roles: `#9fb0c2` → `TEXT_DIM`, `#4fd1c5` → `COBALT`, `#ffd166` → `MEDAL_GOLD`, `#ff8fc7` → `NEON_PINK`, `#ff6b6b` → `SIGNAL_RED`, others to the nearest role. Material colours in procedural drawing stay local.
- [ ] **Step 4: Run the unit tests, the script check and the playtest** → 0 failures each.
- [ ] **Step 5: Commit** `Take every role colour from the palette`.

### Task 4: Fonts and the glyph fallback chain

**Files:**
- Create: `Assets/fonts/Barlow-Regular.ttf`, `Barlow-SemiBold.ttf`, `BarlowCondensed-SemiBold.ttf`, `BarlowCondensed-Bold.ttf`, `BarlowCondensed-ExtraBold.ttf`, `BarlowCondensed-ExtraBoldItalic.ttf`, `NotoSansSymbols2-Regular.ttf`, `OFL-Barlow.txt`, `OFL-NotoSansSymbols2.txt`, and their `.import` files
- Modify: `Scripts/ui/UITheme.gd` (11–27), `Scripts/view/MapView.gd` (220), `Scripts/view/Installations.gd` (241), `Scripts/view/StructureNode.gd` (49, 101, 135), `installer/windows/notices.gd` (16, 50), `installer/build_windows.sh` (65 and the notices check)
- Test: `tests/run_tests.gd` (new `test_fonts()`)

**Interfaces:**
- Produces (`UITheme` static vars, all `Font`): `font_regular` = Barlow Regular (also `theme.default_font`), `font_semibold` = Barlow SemiBold, `font_bold` = Barlow Condensed Bold, `font_heading` = Barlow Condensed ExtraBold, `font_heading_italic` = Barlow Condensed ExtraBold Italic, `font_label` = Barlow Condensed SemiBold (map labels and signs), `font_numbers` = Chakra Petch SemiBold. Every one has `fallbacks = [Chakra Petch Regular, Noto Sans Symbols 2]` (Chakra Petch fonts: `[Noto Sans Symbols 2]`).

- [ ] **Step 1: Write `test_fonts()`**: `UITheme.init()`; all seven font vars non-null; collect every non-ASCII character in `res://Scripts/**/*.gd`; for each, `font_regular`, `font_label` and `font_heading` (each with its fallbacks) contain it via `has_char()`; `installer/windows/notices.gd`'s output text (run it to a temp file) contains "Barlow" and "Noto Sans Symbols 2".
- [ ] **Step 2: Run the unit tests and confirm `test_fonts` fails.**
- [ ] **Step 3: Download the fonts and licences** from `https://raw.githubusercontent.com/google/fonts/ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9/ofl/<family>/<file>` (`barlow/`, `barlowcondensed/`, `notosanssymbols2/`; each family's `OFL.txt` becomes `OFL-<Family>.txt`), run `godot --headless --path . --import`, and give each new `.import` the same options as `ChakraPetch-Bold.ttf.import` (antialiasing 1, hinting 1, subpixel positioning 4, no mipmaps).
- [ ] **Step 4: Load the fonts in `UITheme.init()` with their fallbacks; map labels and signs use `font_label`; HUD numbers and timers use `font_numbers`; `notices.gd` lists all three typefaces with their licences and `build_windows.sh` passes both new licence files and checks for them.**
- [ ] **Step 5: Run the unit tests (the label and sign overlap tests at 1724–1768 must pass unchanged), the script check and the playtest.**
- [ ] **Step 6: Commit** `Switch the interface to Barlow, with symbol fallbacks`.

### Task 5: The palette for the table

**Files:**
- Modify: `Scripts/core/Palette.gd`, `Scripts/core/Defs.gd` (`TERRAIN` colours)
- Test: `tests/run_tests.gd` (`test_palette`)

**Interfaces:**
- Produces (`Palette`), exact values: `SEA_NW #10204C`, `SEA_SE #0A1636`, `SHELF_OUTER #0F2152`, `SHELF_INNER #152F68`, `RIM_OUTER #3A58A2`, `RIM_INNER #5174C4`, `SOUNDING #8EA9F0`, `SWELL #B6C6F2`, `BONE #ECE6D6`, `EARTH_EDGE #1E2A23`, `SHADOW_INK #01030A`, `COBALT_TILE #2450E6`; `INKS := {"beach": #958B70, "plains": #4C6B58, "forest": #3F5E4C, "hills": #646F5B, "mountain": #797B73, "town": #596161, "mainland": #5E5A50}`; `MATERIALS := {"military": {"face": COBALT_TILE, "ink": WHITE}, "civil": {"face": BONE, "ink": INK}, "capital": {"face": MEDAL_GOLD, "ink": INK}, "foundry": {"face": #C93A88, "ink": WHITE}, "friendly": {"face": COBALT_TILE, "ink": WHITE}, "hostile": {"face": #D93228, "ink": WHITE}, "chit": {"face": AMBER, "ink": INK}, "back": {"face": #7C8394, "ink": #161B28}}`; console: `METAL_TOP #1C2544`, `METAL_FOOT #10172D`, `SEAM #060A17`, `KEY_TOP #2E375A`, `KEY_FOOT #1D243F`, `KEY_COBALT_TOP #2F5CF0`, `KEY_COBALT_FOOT #1E44D2`, `LAMP_RED #CC281C`, `PAPER_TOP #ECE5D2`, `PAPER_FOOT #DDD4BD`; `static func edge_of(face: Color) -> Color` returning `face.darkened(0.5)`.
- The hostile face is signal red deepened (`#D93228`) because a white glyph on `#E8352E` reaches only 4.2:1; the lamp core is `#CC281C` so poster-white lamp text reaches 4.5:1. The role colours themselves do not change.
- Removes `TONES`, `OUTLINE`, `SHADOW`, `SHADOW_ALPHA`, `SEA_LIT`, `SEA`, `SEA_DEEP` and `ULTRAMARINE` (round 2; nothing outside the palette test uses them).
- `Defs.TERRAIN`: `deep` colour `SEA_SE`, `shallow` `SHELF_INNER`; each land terrain's colour is its `INKS` entry (`hills`, `mountain`, `mainland` by name) and its `side` is `EARTH_EDGE`.

- [ ] **Step 1: Rewrite `test_palette`'s round-2 checks** (the `TONES`, `OUTLINE`/`SHADOW` and `SEA_*` lines, and `ULTRAMARINE` in the shade check) as checks of every new constant's exact value above; then: for each `MATERIALS` entry `Palette.contrast(m["ink"], m["face"]) >= 4.5`; `Palette.edge_of(c) == c.darkened(0.5)` for each face; `Palette.contrast(POSTER_WHITE, LAMP_RED) >= 4.5`; for every key `t` of `Defs.TERRAIN` its colour is the palette's ink (`SEA_SE`, `SHELF_INNER` or `INKS[...]`); and the existing colour-blind check extended to `MATERIALS.friendly.face` against `MATERIALS.hostile.face` (distance at least 0.35 under all three simulations).
- [ ] **Step 2: Run the unit tests and confirm the new checks fail.**
- [ ] **Step 3: Implement the constants, `edge_of` and the `Defs.TERRAIN` colours; delete the round-2 constants.**
- [ ] **Step 4: Run the unit tests and the script check** → 0 failures, 0 broken.
- [ ] **Step 5: Commit** `Give the palette the table's inks and materials`.

### Task 6: One glyph for every kind

**Files:**
- Create: `Scripts/view/Glyphs.gd`
- Modify: `Scripts/view/CanvasBatcher.gd`, `Scripts/ui/IconRect.gd`
- Test: `tests/run_tests.gd` (new `test_glyphs()`)

**Interfaces:**
- Produces: `class_name Glyphs extends RefCounted`; `const KINDS := {"structure": ["capital", "city", "foundry", "power", "cable", "flak", "radar", "harbor", "lab", "airbase", "sam", "bunker", "decoy", "missile", "laser", "ewar"], "unit": ["interceptor", "frigate", "droneboat", "recon", "strike"], "enemy": ["drone", "decoy", "kitefang", "fighter", "jammer", "aew", "bomber", "missile", "stealth", "gunship"], "ship": ["carrier", "landing", "civil"], "marker": ["damaged", "setup", "empty", "unknown"]}`; `const ART_MODE := {"structure": "structure", "unit": "unit", "enemy": "aircraft", "ship": "carrier"}`; `static func has(mode: String, kind: String) -> bool`; `static func art_key(mode: String, kind: String) -> String` (`Art.icon_key(ART_MODE[mode], kind)`, or `""`); `static func draw(ci, mode: String, kind: String, c: Vector2, size: float, col: Color, rot := 0.0) -> void`, where `size` is the side of the 24-unit design box in pixels, strokes are `size / 12` wide with round caps, and a supplied glyph (`art_key` not empty) replaces the drawing, tinted `col`.
- Produces (`CanvasBatcher`): `func bounds() -> Rect2`, the box around every recorded vertex (`Rect2()` when none).
- The drawings follow the reference image `board-v4.jpg` and its glyphs (radar dish, twin flak barrels with a burst, SAM, airbase plane over a dashed runway, capitol, chip, bolt, anchor, EW mast with zigzags, flask, jet, bomber, drone, missile, ship, "?"); the rest in the same family: city (three towers), cable (a wave meeting a plug), bunker (an arch), decoy (a dashed site outline), laser (an emitter and beam), frigate, droneboat (a small hull and wake), recon (a lens), strike (a downward arrow), kitefang (a small swept wing), fighter, jammer (a jet with zigzags), aew (a jet with a disc), stealth (a flying wing), gunship (a rotor cross), carrier (a flat-top), landing (a ship with a ramp), civil (a freighter); markers "!" (damaged), a spanner (setup), an empty tube (empty), "?" (unknown). Glyphs point up at `rot = 0`.

- [ ] **Step 1: Write `test_glyphs()`**: for every mode and kind in `KINDS`, recording `Glyphs.draw(b, mode, kind, Vector2(100, 100), 48.0, Color.WHITE)` into a fresh `CanvasBatcher` gives `b.vertex_count() > 0` and `Rect2(76, 76, 48, 48).grow(1.5).encloses(b.bounds())`; `Glyphs.has("structure", "flak")` and not `Glyphs.has("structure", "nope")`; every key of `Defs.STRUCTURES` and `Defs.UNITS` and `Defs.ENEMIES` has a glyph in its mode; with a temporary art folder holding `icons/structures/flak.png`, `Glyphs.art_key("structure", "flak") == "icons/structures/flak"`, and `""` once the folder is removed (restore `Art` afterwards, as the art tests do).
- [ ] **Step 2: Run the unit tests and confirm `test_glyphs` fails** (after `--import` for the new class).
- [ ] **Step 3: Implement `Glyphs` and `CanvasBatcher.bounds()`.**
- [ ] **Step 4: `IconRect` modes `structure`, `unit`, `aircraft` and `carrier` draw `Glyphs.draw` in their colour** (mode `aircraft` and `carrier` map to glyph modes `enemy` and `ship`); `glyph`, `emblem` and `portrait` stay.
- [ ] **Step 5: Run the unit tests, the script check and the playtest** → 0 failures.
- [ ] **Step 6: Commit** `Draw one glyph for every kind`.

### Task 7: The tile renderer

**Files:**
- Create: `Scripts/view/Pieces.gd`
- Modify: `Scripts/ui/IconRect.gd`
- Test: `tests/run_tests.gd` (new `test_pieces()`)

**Interfaces:**
- Consumes: `Palette.MATERIALS`, `Palette.edge_of`, `Palette.SHADOW_INK`, `Palette.RAMP`, `Glyphs.draw`.
- Produces: `class_name Pieces extends RefCounted`; `enum Shape { SQUARE, DISC, DIAMOND }`; `const HEX_W := 58.89`; `const COUNTER := 0.58`, `CAPITAL := 0.65`, `FOUNDRY := 0.6`, `DISC := 0.36`, `DIAMOND_LARGE := 0.43`, `DIAMOND_SMALL := 0.28`, `CIVIL := 0.25`; `static func edge(span: float) -> float` = `maxf(1.2, span * 0.085)`; `static func tile(ci, shape: int, c: Vector2, span: float, face: Color, lift := 0.0) -> void`; `static func counter(ci, c: Vector2, span: float, material: String, kind: String, numbers := PackedStringArray(), lift := 0.0, foil := false) -> void`; `static func token(ci, c: Vector2, span: float, side: String, mode: String, kind: String, heading := 0.0, lift := 0.0) -> void` (`side`: `"friendly"` disc, `"hostile"` diamond, `"civil"` small square; the glyph turns to `heading + PI / 2`); `static func chit(ci, c: Vector2, span: float, marker: String) -> void`; `static func back(ci, c: Vector2, span: float, kind: String) -> void` (the destroyed side: `MATERIALS.back` with the glyph struck through); `static func outline(ci, shape: int, c: Vector2, span: float, col: Color) -> void` (a printed dashed outline, no tile); `static func pip_count(hp: int, max_hp: int) -> int` = `clampi(ceili(5.0 * hp / maxf(1, max_hp)), 0, 5)`; `static func pip_color(hp: int, max_hp: int) -> Color` (`BONE` at 0.6 of full health or more, `AMBER` from 0.3, `SIGNAL_RED` below); `static func pips(ci, c: Vector2, hp: int, max_hp: int, scale := 1.0) -> void`; `static func legend(ci, mode: String, kind: String, c: Vector2, span: float) -> void` (a printed face and glyph with no tile, for keys, panels and the player aid); `static func material_for(kind: String, foundry := false) -> String` (`"foundry"` when `foundry`, `"capital"` for the capital, `"civil"` for city, power, cable, harbor, lab and bunker, otherwise `"military"`); `static func grain_texture() -> Texture2D` (128 × 128, seeded, cached; each texel white or black with alpha proportional to its noise).
- How a tile is drawn (spec, Pieces): soft shadow as three stacked translucent copies falling right by `span * 0.04 + lift * 0.9` and down by `edge + span * 0.05 + lift * 1.5`, about 40 % in total; a contact shadow (about 60 %) only at `lift == 0`; the edge band in `edge_of(face)`, darker at its foot; the face with vertex colours lit 13 % at the top-left and shaded 12 % at the bottom-right; `grain_texture()` at 24 %; the bevel as per-edge lines, white at about 60 % on the top and left edges and black at about 34 % on the bottom and right. A counter adds a printed frame inset by 7 % of the span (white 38 % on dark faces, ink 30 % on light), the glyph with print relief (a one-unit copy below and right, dark under a light glyph and light under a dark one), and the numbers band pressed in (dark top lip, light lower lip) in Chakra Petch; `foil` adds a strip of the ramp along the top edge.

- [ ] **Step 1: Write `test_pieces()`**: the size constants equal the values above; `absf(Pieces.edge(46.0) - 3.91) < 0.01` and `Pieces.edge(10.0) == 1.2`; for spans 12 and 120, a square tile recorded at `c = (200, 200)` with `lift = 0` has `bounds().position.x >= c.x - span / 2 - 1` and `bounds().position.y >= c.y - span / 2 - 1` (nothing falls toward the lamp), `bounds().end.x - (c.x + span / 2) <= span * 0.2` and `bounds().end.y - (c.y + span / 2) <= span * 0.3` (shadows scale with the piece); the same tile with `lift = 6` has its bounds' top 6 higher; `pip_count(30, 30) == 5`, `pip_count(29, 30) == 5`, `pip_count(1, 30) == 1`, `pip_count(0, 30) == 0`; `pip_color(18, 30) == Palette.BONE`, `pip_color(17, 30) == Palette.AMBER`, `pip_color(9, 30) == Palette.AMBER`, `pip_color(8, 30) == Palette.SIGNAL_RED`; `material_for` for every key of `Defs.STRUCTURES` gives the mapping above, and `material_for("city", true) == "foundry"`; `grain_texture()` returns the same object twice and its image holds both white and black texels with alpha above zero.
- [ ] **Step 2: Run the unit tests and confirm `test_pieces` fails.**
- [ ] **Step 3: Implement `Pieces`.**
- [ ] **Step 4: `IconRect` modes `structure`, `unit`, `aircraft` and `carrier` draw `Pieces.legend`** (structure faces use `material_for`; units the friendly face; enemies and ships the hostile face).
- [ ] **Step 5: Run the unit tests, the script check and the playtest** → 0 failures.
- [ ] **Step 6: Commit** `Draw every piece as a laminated tile`.

### Task 8: Sites as counters

**Files:**
- Modify: `Scripts/view/StructureNode.gd`, `Scripts/view/MapView.gd` (pass 5, ruins), `Scripts/Game.gd` (`_select`, `refresh`), `Scripts/core/Lore.gd` (remove `SIGNS`, `SIGNS_REAL`, `SIGN_COLORS`)
- Test: `tests/run_tests.gd` (`test_label_layout`, new `test_site_counters()` and `test_saved_board()`), `tests/art_test.gd`

**Interfaces:**
- Consumes: `Pieces.counter`, `Pieces.pips`, `Pieces.chit`, `Pieces.back`, `Pieces.material_for`.
- Produces (`StructureNode`): `var selected := false` (its setter redraws; a selected counter lifts 6 px inside white corner brackets); `var marker := ""` (`""`, `"damaged"`, `"setup"` or `"empty"`); `static func counter_numbers(kind: String) -> PackedStringArray` (left `str(hp)` from `Defs.STRUCTURES`; right `"+%d" % income` when income is above 0, else `"R%d" % range` when the kind has a range, else `"R%d" % vision`); `static func marker_for(hp: int, max_hp: int, setting_up: bool, out_of_interceptors: bool) -> String` (priority `"empty"`, then `"setup"`, then `"damaged"` below 0.6 of full health, else `""`); `func span() -> float` (`Pieces.HEX_W` times `COUNTER`, `CAPITAL` or `FOUNDRY`).
- Removed from `StructureNode`: `_signs`, `hidden_signs`, `sign_rect`, `_draw_sign`, `_draw_searchlights`, `_art` and `refresh_art`'s map images, every `Installations` call. The counter is drawn into the cached `_base` layer; per-frame drawing keeps the lifted copy when selected, the pips, the chit, the red targeting arcs, the cobalt order-ready mark and the name.
- `Game._select` sets `selected` on the node of the chosen hex and clears the previous one; `refresh` sets each node's `marker` from the state (a relocated site's setup turn; the interceptor stock for SAM sites and missile batteries).
- MapView's ruins pass draws `Pieces.back(c, Pieces.HEX_W * Pieces.COUNTER, kind)`.
- Names stay printed under the counters at `LABEL_Y` with their collision-free layout; the capital's and the foundry's names get a second line saying what they are ("CAPITAL · OBJECTIVE", "FOUNDRY · GLASS SHIELD" in Skirmish; the real wording in the campaign), and the capital sits in a dashed gold ring.

- [ ] **Step 1: Write `test_site_counters()`**: `counter_numbers("flak") == PackedStringArray(["40", "R1"])`, `("radar") == ["30", "R4"]`, `("city") == ["80", "+5"]`, `("capital") == ["150", "+12"]`; `marker_for(10, 40, false, false) == "damaged"`, `(10, 40, true, false) == "setup"`, `(40, 40, true, true) == "empty"`, `(40, 40, false, false) == ""`; a `StructureNode` set up from the capital's dictionary has `span() == Pieces.HEX_W * 0.65` and no `_signs` property. Write `test_saved_board()`: a `GameState` for the Taiwan map with one structure destroyed into `ruins` and another damaged; `MapView.setup` plus `set_ruins`, then `_paint` into a `CanvasBatcher` set as its `_c`, records more than 1,000 vertices and prints no errors; a `StructureNode` for the damaged site has `marker == "damaged"` after `marker_for`.
- [ ] **Step 2: In `test_label_layout`, remove the two shop-sign checks and `_covered_names`**: the board has no shop signs, so their checks go with them (the spec allows this). The name-overlap checks stay as they are.
- [ ] **Step 3: Run the unit tests and confirm the new checks fail.**
- [ ] **Step 4: Implement the counter drawing, the removals, the selection lift, the markers and the ruins pass.**
- [ ] **Step 5: Update `tests/art_test.gd`'s capital checks**: the capital is a gold counter on the map with or without art (at least 3 of the pixel samples on its face within 0.15 of `MEDAL_GOLD`; pieces are not graded by the lamp), and no supplied image is drawn on the map (the site photograph moves to the panel in Task 13).
- [ ] **Step 6: Run the unit tests, the script check, the playtest and the art test; take Skirmish screenshots and look at the counters.**
- [ ] **Step 7: Commit** `Show every site as a counter on the board`.

### Task 9: Tokens, and the fighting as light

**Files:**
- Modify: `Scripts/view/AircraftNode.gd`, `Scripts/view/UnitNode.gd`, `Scripts/view/CarrierNode.gd`, `Scripts/view/LandingNode.gd`, `Scripts/view/Effects.gd`, `Scripts/Game.gd` (battle effects, `decals`, `end_turn`)
- Delete: `Scripts/view/DecalLayer.gd` and its `.uid`
- Test: `tests/run_tests.gd` (new `test_tokens()` and `test_token_cost()`)

**Interfaces:**
- Consumes: `Pieces.token`, `Pieces.outline`, `Pieces.pips`, `Glyphs.draw`.
- Produces (`AircraftNode`): `const SMALL := ["drone", "decoy", "kitefang", "missile"]`; `func span() -> float` (`HEX_W` times `DIAMOND_SMALL` for `SMALL`, otherwise `DIAMOND_LARGE`); `static func leader_length(kind: String) -> float` = `8.0 + 6.0 * Defs.ENEMIES[kind]["speed"]`; `var history: Array` (at most 5 earlier positions, one per completed move). The contrail, the aircraft drawings, the shadow and the navigation lights go; a hovered token gets a projected ring; damage shows as small pips.
- Produces (`UnitNode`): friendly discs (interceptor `jet`, frigate and droneboat their own glyphs); `var trail: Array` (at most 18 positions while moving) drawn as six hairlines in `Palette.RAMP`, fading behind the unit; spent units stay dimmed.
- `CarrierNode` and `LandingNode`: a visible one is a large hostile diamond (glyph `carrier` or `landing`); one shown at its last-seen position is `Pieces.outline(DIAMOND, ..., Palette.SIGNAL_RED)` with its glyph and the existing "last seen" line.
- Produces (`Effects`): `func burst(p: Vector2, size: float, col: Color) -> void` (projected rings and short spark lines; replaces the particle explosions in `explosion`, `demolition` and `airburst`); `func mark_splash(p: Vector2) -> void` (a white circled cross that stays until `clear_marks()`); `func clear_marks() -> void`. The player's projectiles draw ramp hairlines, the enemy's red lines; `beam` is a white core with spectral fringes; `dust` is removed. `Game.end_turn` calls `effects.clear_marks()`; every `decals.` call goes.
- Projected overlays in `Game.gd`: the enemy's intent lines become dashed red, interceptor-to-target pairings dashed white, and the coverage and range outlines (about lines 1660–1715) take the scope style: dotted outlines with tick marks, cobalt for the player.

- [ ] **Step 1: Write `test_tokens()`**: `AircraftNode` spans (a drone small, a bomber large); `leader_length(k) > 0` for every enemy kind, and for any two kinds the faster has the longer leader; after six `fly_to` moves an aircraft's `history.size() == 5`; `Effects.mark_splash` leaves a mark that survives `_process` for 10 simulated seconds and `clear_marks()` removes it; `ResourceLoader.exists("res://Scripts/view/DecalLayer.gd") == false`; a `CarrierNode` shown at its last-seen position records no hostile face colour (only the dashed outline, glyph and text). Write `test_token_cost()`: 60 hostile tokens (`Pieces.token` with the bomber glyph) recorded into one `CanvasBatcher` give `vertex_count() < 36000`.
- [ ] **Step 2: Run the unit tests and confirm the new checks fail.**
- [ ] **Step 3: Implement the tokens, the trails, the history, the projected effects; remove the decals.**
- [ ] **Step 4: Run the unit tests, the script check, the playtest and the art test; take screenshots of a raid and a carrier strike and look at them.**
- [ ] **Step 5: Commit** `Show aircraft and ships as tokens, and the fighting as light`.

### Task 10: The board

**Files:**
- Modify: `Scripts/view/MapView.gd`, `Shaders/ocean.gdshader`, `Scripts/Game.gd` (ocean set-up 83–95, `map_view.setup`, `reload_art`), `Scripts/ui/MainMenu.gd` (its ocean, until Task 14 replaces it)
- Test: `tests/run_tests.gd` (new `test_board()`), `tests/art_test.gd`

**Interfaces:**
- Produces (`MapView`): `static var dark := 0.0`; `static func dark_for_date(date: String) -> float` = 0.25 times the night depth of the first valid `H:MM` or `HH:MM` in the string (no valid time gives 0; with `h` the hour plus minutes as a fraction: `h >= 21` or `h < 3` gives depth 1; `19.5 <= h < 21` gives `(h - 19.5) / 1.5`; `3 <= h < 4.5` gives `1 - (h - 3) / 1.5`; otherwise 0); `static func lamp(c: Color) -> Color` (the season tint multiplied, then darkened by `dark` and moved `dark * 0.3` toward `NIGHT_NAVY`), replacing `night()` at every call site (it grades the board's printing only: pieces, the console and projected light keep their colours at every hour, so the pieces read the same by day and night); `setup(p_tiles, p_cells, p_env := {}, p_date := "")` sets `dark`; `const SOUNDINGS := [1.9, 2.6]` (distances of the dotted soundings from the coast, in hex sizes); `const SHELF_EDGE := 2.0` and `ISLAND_EDGE := 5.0` (units).
- The board, bottom to top (spec, The board): soundings; the two shelves (shallow hexes as raised sheets with lit rims, a 2-unit south edge and a soft shadow); the island (land with a 5-unit south edge in `EARTH_EDGE`, a bone coastline about 2 units wide and its shadow on the shallows); high ground (the existing `elev` walls in the ink darkened by half); printed inks with a ±3.5 % variation per hex; cartographic symbols instead of painted scenery (forest crowns with a lit edge, hill arcs with a lit side, mountains as hatched peaks, villages as bone squares, towns as roof blocks); shaded relief on hills and mountains (vertex colours lighter to the north-west); roads `#D9D0B4` at 62 %; the grid (ink 22 % on land, 7 % at sea); four-digit hex numbers in Chakra Petch (42 % on land, 22 % at sea); names in letterspaced Barlow Condensed; the median line as a bone dashed line; the lighthouse, masts, temple, wind and fish farms as printed symbols; the ruins as flipped counters (Task 8); at night (`dark > 0`) town and village lamps glow as small warm points. Plug-in terrain tiles are no longer drawn.
- Ocean shader uniforms: `ink_nw`, `ink_se`, `swell_color`, `swell_strength` (0.07), `dark`; engraved swell lines (thin sine bands with a gentle wobble) and broad low-frequency variation; still, or drifting no faster than `0.02` per second; no texture uniform. `Game.gd` and `MainMenu.gd` set them from the palette and no longer call `Art.apply_ocean`.

- [ ] **Step 1: Write `test_board()`**: `dark_for_date("") == 0.0`, `("Day 41") == 0.0`, `("Day 6 · 02:05") == 0.25`, `("Day 13 · 23:00") == 0.25`, `("Day 4 · 21:15") == 0.25`, `("Day 0 · 04:40") == 0.0`, `("Day 2 · 06:10") == 0.0`, `("Day 0 · 03:51 to 04:40") > 0.0`, `("25:99") == 0.0`, `("Day 1 · 7:3") == 0.0`, `absf(dark_for_date("20:15") - 0.125) < 0.005`; with a white tint and `dark = 0`, `lamp(c) == c` for every ink; with `dark = 0.25`, `lamp(c)` is darker than `c` and `Palette.contrast(Palette.BONE, MapView.lamp(Palette.SEA_SE)) >= 4.5`; `_paint` into a `CanvasBatcher` for the Taiwan map records no texture (no plug-in tiles) and more than 2,000 vertices. Restore `dark` and the tint afterwards.
- [ ] **Step 2: Run the unit tests and confirm `test_board` fails.**
- [ ] **Step 3: Implement `dark_for_date`, `lamp`, the `setup` parameter (`Game.gd` passes `state.mission.get("date", "")`) and the layered board.**
- [ ] **Step 4: Rewrite the ocean shader and its set-up.**
- [ ] **Step 5: Update `tests/art_test.gd`**: the terrain-tile and ocean-texture checks become "plains hexes show the plains ink" (at least half the sampled plains hexes within 0.08 of `MapView.lamp(Palette.INKS["plains"])`) and "the sea shader uses the palette's inks" (`ink_nw == Palette.SEA_NW`).
- [ ] **Step 6: Run the unit tests, the script check, the playtest and the art test; take screenshots of a Skirmish map and of missions 1 (dawn) and 4 (night) and look at them.**
- [ ] **Step 7: Commit** `Build the board in printed layers`.

### Task 11: Sheets over the board

**Files:**
- Modify: `Scripts/view/FogView.gd`, `Scripts/view/WeatherLayer.gd`, `Scripts/view/AmbientLayer.gd`
- Test: `tests/run_tests.gd` (new `test_sheets()`)

**Interfaces:**
- Produces (`FogView`): `const UNSEEN := 0.62` and `const REMEMBERED := 0.34` (the alpha of night navy over hexes never seen, and seen before but not now), with `Pieces.grain_texture()` at 10 % over the fog: smoked glass.
- Produces (`WeatherLayer`): `static func pattern(weather: String) -> String`: `"hatch"` for rain, `"storm"` for storm, `"stipple"` for fog, `"tint"` for haze and overcast, `""` for clear; the patterns are printed acetate drawn only inside the visible rect (fine diagonal bone hatching at 10 %, heavier for storms; bone stipple at 8 %; a flat `#9DB0E6` tint at 6 %).
- Produces (`AmbientLayer`): `func set_estimate(sector: String) -> void` and `static func estimate_angle(sector: String) -> float` (`"east"` 0, `"south-east"` PI/4, `"south"` PI/2, `"south-west"` 3PI/4, `"west"` PI, `"north-west"` -3PI/4, `"north"` -PI/2, `"north-east"` -PI/4, anything else `INF` for none): the raid forecast's likely approach printed in teal at the board's edge as a dashed arc with an arrow and a "?"; `Game` calls it whenever the forecast changes.
- `AmbientLayer`: civilian traffic as `Pieces.token(..., "civil", "ship", "civil")`; the lighthouse as a printed symbol whose beam shows only when `MapView.dark > 0`; wind farms as printed symbols; cloud shadows removed; `draw_boat` and every `Installations` call removed.

- [ ] **Step 1: Write `test_sheets()`**: `FogView.UNSEEN > FogView.REMEMBERED` and `REMEMBERED > 0`; `pattern()` for every weather key in `EnvGen.WEATHER` matches the mapping above; `not AmbientLayer.new().has_method("draw_boat")`; `estimate_angle("south-east") == PI / 4`, `estimate_angle("north") == -PI / 2`, `estimate_angle("unknown vector") == INF`; for a new Taiwan-map game, every structure's hex is in `state.visible_hexes` (what the game passes to `FogView.update_fog`), so no piece of the player's sits under fog (pieces read by hue, frame and shadow, not by brightness against the board, so they must never be dimmed).
- [ ] **Step 2: Run the unit tests and confirm `test_sheets` fails.**
- [ ] **Step 3: Implement the fog, weather and ambient changes.**
- [ ] **Step 4: Run the unit tests, the script check and the playtest; take screenshots in rain, fog and at night and look at them.**
- [ ] **Step 5: Commit** `Lay the fog and the weather over the board as sheets`.

### Task 12: The console

**Files:**
- Create: `Scripts/ui/ConsoleStyle.gd`, `Scripts/ui/ThreatScope.gd`
- Modify: `Scripts/ui/UITheme.gd`, `Scripts/ui/HUD.gd`, `Scripts/ui/MainMenu.gd` (panels and buttons only), `Scripts/ui/Modal.gd`, and the panels holding a literal box (`BriefingPanel`, `DirectivePanel`, `DebriefPanel`, `GameOverPanel`, `ResearchPanel`, `CyberOpsPanel`, `CampaignPanel`, `TutorialCoach`, `StoryPanel`, `CodexPanel`)
- Test: `tests/run_tests.gd` (new `test_theme_contrast()`)

**Interfaces:**
- Produces: `class_name ConsoleStyle extends StyleBox` with `var kind := "module"` (`"module"`, `"rail"`, `"readout"`, `"key"`, `"key_primary"`, `"lamp"`, `"paper"`, `"slot"`), `var state := "normal"` (`"normal"`, `"hover"`, `"pressed"`, `"disabled"`), `var screws := false`, `var inlay := false`; it draws in `_draw(to_canvas_item: RID, rect: Rect2)` through `RenderingServer` (spec, Materials: gradients, the lit top lip, the seam, the thickness, the drop shadow, grain from `Pieces.grain_texture()`, screws, the stripe inlay; keys with a 4 px wall and 3 px travel when pressed; the lamp a radial glow around `LAMP_RED`); `static func lightest(kind: String) -> Color` (the lightest colour its surface reaches, texture included).
- Produces (`UITheme`): `static func module_box(screws := true) -> ConsoleStyle`, `readout_box()`, `lamp_box()`, `paper_box()`, `slot_box()`, `static func key_style(primary: bool, state: String) -> ConsoleStyle`, `static func style_key(b: Button, primary := false) -> void` (the four states, focus ring kept gold), `static func heading(text: String, size: int) -> Label` (poster white, Barlow Condensed, letterspaced capitals).
- Produces: `class_name ThreatScope extends Control` with `func set_contacts(st: GameState) -> void` (a round scope behind glass in a machined bezel: the island, range rings, and the known hostiles by bearing as small red diamonds).
- The HUD keeps its layout and every control the playtest uses; it changes surface: the top bar becomes the rail (a nameplate with the wafer drawn by code, readouts as labels over recessed windows, the end-turn button a primary key with "SPACE" printed small on its cap); build buttons become keycaps (`Pieces.legend`, an engraved hotkey, the cost in gold, an LED lit on the active one); panels become modules; the intel module gains a `ThreatScope` and shows the count of enemies airborne but not spotted with a teal "?"; the ticker sits in a slot with a red LIVE lamp; the wave alert is an annunciator lamp; headings are poster white (no `UITheme.label` call passes `UITheme.ACCENT` as a text colour); chips count up over `0.3 / Settings.anim_speed` s, or at once with `Settings.skip_animations`; at night (`MapView.dark > 0`) readouts and key legends are backlit with a faint glow.

- [ ] **Step 1: Write `test_theme_contrast()`**: after `UITheme.init()`: `Palette.contrast(UITheme.TEXT, ConsoleStyle.lightest("module")) >= 4.5` and the same for `TEXT_DIM`, for `TEXT` on `"key"`, for white on `"key_primary"`, for `POSTER_WHITE` on `"lamp"`, for `INK` on `"paper"`; disabled key text at least 3.0 on `"key"`; the theme's `Button` `normal` style is a `ConsoleStyle`; no file under `res://Scripts/ui` contains `UITheme.ACCENT, UITheme.font` (an accent-coloured text label); with `Settings.skip_animations = true` a HUD chip given a new value shows it at once.
- [ ] **Step 2: Run the unit tests and confirm `test_theme_contrast` fails.**
- [ ] **Step 3: Implement `ConsoleStyle`, the `UITheme` helpers and the theme defaults.**
- [ ] **Step 4: Move the HUD, the menu's panels and buttons, `Modal` and the panels onto the helpers; add `ThreatScope`.**
- [ ] **Step 5: Run the unit tests, the script check and the playtest; take screenshots of the HUD, a dialog and the build keys and look at them.**
- [ ] **Step 6: Commit** `Build the interface as a machined console`.

### Task 13: Reference pictures, the player aid and portraits

**Files:**
- Create: `Scripts/ui/RecognitionCard.gd`, `Scripts/ui/PlayerAid.gd`
- Modify: `Scripts/view/Art.gd` (`draw_portrait`, new lookups), `Scripts/ui/HUD.gd` (`_show_structure`, `_show_unit`, `_show_enemy`, `_show_landing`, `_show_carrier`), `Scripts/ui/IconRect.gd` (portrait), `Scripts/autoload/Settings.gd` (`show_aid`)
- Test: `tests/run_tests.gd` (new `test_reference_pictures()`), `tests/art_test.gd`

**Interfaces:**
- Produces (`Art`): `static func site_photo(kind: String) -> Texture2D` (`structures/<kind>`, `null` when missing); `static func card_key(mode: String, kind: String) -> String` (`"aircraft/<kind>"` for mode `"enemy"`, `"ships/<kind>"` for `"ship"`, `""` when missing); `draw_portrait` draws a square print (a thin bone border, a soft shadow, the faction colour as a hairline inside the border) instead of a ringed circle.
- Produces: `class_name RecognitionCard extends Control` with `func setup(mode: String, kind: String, name: String, role: String, numbers: Array) -> void` (a cream card: the drawing, or the glyph large when there is none, with the name, role and numbers set by the game); `class_name PlayerAid extends Control` with `const ROWS := [["military", "Military site: cobalt tile, white glyph"], ["civil", "Civil site: bone tile"], ["capital", "Objective: gold tile (the capital)"], ["foundry", "The foundry: magenta, foil edge"], ["friendly", "Your units: cobalt disc"], ["hostile", "Hostile: red diamond, line = heading"], ["stale", "Last seen: printed outline, not a tile"], ["estimate", "Estimate: printed in teal"], ["marker", "Marker on a site: its state"]]` (each row a real miniature drawn with `Pieces`, and its line).
- The selected-site panel shows the counter lifted in a recessed tray and, when `site_photo` exists, the photograph as a print under the header; inspecting a token or unit shows its `RecognitionCard`. In the campaign both lookups use a `real/` version when one exists, as `Art` does for other slots. The player aid sits on the console's lower left; `Settings.show_aid` (saved) defaults to true on Recruit and in the campaign's first mission, and the HUD toggles it with a key labelled AID.

- [ ] **Step 1: Write `test_reference_pictures()`**: with no art, `Art.site_photo("radar") == null` and `Art.card_key("enemy", "bomber") == ""`; with a temporary folder holding `structures/radar.png` and `aircraft/bomber.png`, `site_photo` returns a texture and `card_key` returns `"aircraft/bomber"`; an unreadable `structures/flak.png` (random bytes) gives `null` without errors; `PlayerAid.ROWS.size() == 9`; a `RecognitionCard` set up with no drawing records the glyph; `Art.draw_portrait` into a `CanvasBatcher` records a square (bounds' width equals height within 1).
- [ ] **Step 2: Run the unit tests and confirm `test_reference_pictures` fails.**
- [ ] **Step 3: Implement the lookups, the card, the player aid, the panel changes and the print portraits.**
- [ ] **Step 4: Add to `tests/art_test.gd`**: selecting the capital shows its photograph in the HUD (the `structures/capital` texture is found under the HUD), and after the art is removed the tray shows the counter and nothing breaks.
- [ ] **Step 5: Run the unit tests, the script check, the playtest and the art test; take screenshots of a selected site with and without a photograph, an inspected bomber and the player aid.**
- [ ] **Step 6: Commit** `Show site photographs, recognition cards and the player aid`.

### Task 14: The title screen

**Files:**
- Create: `Scripts/ui/WaferScene.gd`
- Modify: `Scripts/ui/MainMenu.gd` (`_build_background` 34–121, `_add_shade`, `_spawn_flyer`, title 240–247, kicker 222)
- Test: `tests/run_tests.gd` (new `test_title()`), `tests/art_test.gd`

**Interfaces:**
- Produces: `class_name WaferScene extends Control` with `const HORIZON := 0.648`, `const WAFER_C := Vector2(0.703, 0.619)` and `const WAFER_R := 0.294` (fractions of the control's height for the radius and the horizon, of its size for the centre), from the approved concept `title-v3.jpg`: the dusk sky from `#060B22` at the top to `#DDA07A` at the horizon; a still sea with the wafer's reflection; the wafer (a notch at the bottom, a die grid of `0.024 * height`, a thin-film rim in the ramp at low saturation, a specular highlight); island silhouettes (a radar dome with a red light, the lighthouse, towers, the foundry's prism roof); a four-jet formation drawing one spectral line; grain.
- `MainMenu`: the background is `ui/menu_background` when supplied, otherwise a `WaferScene`; the live archipelago, its ships and flyers and the vignette shader go; "ISLES OF" (Barlow Condensed SemiBold, letterspaced) over "RESISTANCE" (Barlow Condensed ExtraBold), poster white, no glow; the kicker in `MEDAL_GOLD`; menu buttons through `UITheme.style_key`; no `ui/logo` lookup.

- [ ] **Step 1: Write `test_title()`**: the three constants equal the values above; no file under `res://Scripts` contains `"ui/logo"`; a `WaferScene` of size 1920 × 1080 records its drawing into a `CanvasBatcher` (call its draw helper) with more than 500 vertices.
- [ ] **Step 2: Run the unit tests and confirm `test_title` fails.**
- [ ] **Step 3: Implement `WaferScene` and the menu changes.**
- [ ] **Step 4: In `tests/art_test.gd`, remove the logo check** (the slot is retired with the logo); the background check stays.
- [ ] **Step 5: Run the unit tests, the script check, the playtest and the art test; take a title screenshot and compare it with `title-v3.jpg`.**
- [ ] **Step 6: Commit** `Set the title on the wafer at dusk`.

### Task 15: Documents

**Files:**
- Modify: `Scripts/ui/StoryPanel.gd`, `Scripts/ui/CodexPanel.gd` (document view), `Scripts/ui/BriefingPanel.gd`, `Scripts/ui/DirectivePanel.gd` (`_tone` 86)
- Test: `tests/run_tests.gd` (new `test_documents()`)

**Interfaces:**
- Produces: `static func DirectivePanel.tone_prefix(line: String) -> String` (`"+ "` for good, `"− "` for bad, `"! "` for warning, `""` otherwise; the same classification as `_tone`).
- Story pages and the Intel Archive's documents sit on `UITheme.paper_box()` inked in `Palette.INK`, with role colours through `Palette.bb(..., true)`; briefings and directives stay dark modules with a cream header strip (26 px, `paper_box`) naming the sender; effect lines start with `tone_prefix`.

- [ ] **Step 1: Write `test_documents()`**: `tone_prefix` gives the three prefixes for lines that `_tone` marks good, bad and warning, and `""` for a neutral line; for every key of `Palette.NAMED`, the colour in `Palette.bb(Palette.NAMED[k], "x", true)` reads at 4.5:1 on `Palette.PAPER_FOOT`.
- [ ] **Step 2: Run the unit tests and confirm `test_documents` fails.**
- [ ] **Step 3: Implement the paper views, the header strips and the prefixes.**
- [ ] **Step 4: Run the unit tests, the script check and the playtest; take screenshots of a story page, the Intel Archive, a briefing and a directive.**
- [ ] **Step 5: Commit** `Print the documents on paper`.

### Task 16: The art pipeline

**Files:**
- Modify: `Scripts/view/ArtSlots.gd`, `Scripts/view/Art.gd`, `Scripts/view/Icons.gd`, `tools/art_kit.gd`, `docs/art/SLOTS.md`, `docs/art/slots.csv` (regenerated)
- Delete: `Scripts/view/Installations.gd` and its `.uid`
- Test: `tests/run_tests.gd` (the art blocks, about lines 960–1190), `tests/art_test.gd`

**Interfaces:**
- Produces (`ArtSlots.CATEGORIES`): `"structures"`: view `"photo"`, size `Vector2(1024, 576)`, opaque, no states or extras, shown "in the selected-site panel as a print"; `"aircraft"` and `"ships"`: view `"card"`, size `Vector2(768, 432)`, transparent, shown "on the recognition card"; `"icons"`: every slot tinted, shown "on the board's pieces and on every key, panel and card"; `"portraits"`: dossier photographs; `"ui"`: `menu_background` only; `"missions"` unchanged. `"terrain"`, `"decals"`, `"fx"` and `ui/logo` are removed. Totals: structures 20, aircraft 11, ships 11, icons 54, portraits 37, ui 1, missions 8: 142 slots.
- Briefs rewritten for each view (documentary photograph of the site; technical drawing, grey on cream; dossier portrait; one-colour glyph), keeping the `{role}` placeholders filled from `Palette.hexes()`.
- `tools/art_kit.gd`: the style prefix per view, templates per view, and checks (a photograph is opaque and 16:9 within 2 %; a card drawing has transparent edges; a glyph is one colour); no `Installations` references; `--docs` regenerates the slot list.
- `Art.gd` loses `terrain_atlas`, `hex_uvs`, `apply_ocean`, `draw_ruin`, `structure`, `structure_image` and their helpers; `Icons.gd` keeps only `ui_glyph` and `emblem`.

- [ ] **Step 1: Update the art blocks of `tests/run_tests.gd` to the new catalogue**: the per-category counts above; the parsing rules for photograph, card and glyph names; the art kit's errors and warnings for the new formats (an opaque card warns, a photograph with transparency warns, a two-colour glyph warns); the generated `SLOTS.md` and `slots.csv` match the catalogue. Remove the checks of terrain atlases, ruins and the procedural structure references (their features are gone).
- [ ] **Step 2: Run the unit tests and confirm the updated checks fail.**
- [ ] **Step 3: Implement the catalogue, briefs, kit and the removals; regenerate the docs with `--docs`.**
- [ ] **Step 4: Bring `tests/art_test.gd` to its final set**: the menu background; the capital's photograph in the panel; a recognition card for an inspected bomber; the prologue and a mission picture; a portrait as a print; a supplied flak glyph on both the flak build key and the board's flak counter; and, after the art is removed, every fallback.
- [ ] **Step 5: Run every command in the Commands list** → all at 0.
- [ ] **Step 6: Commit** `Narrow the art pipeline to the pictures the table needs`.

### Task 17: Guides, the world bible and the icons outside the game

**Files:**
- Modify: `docs/ART_GUIDE.md` (rewritten), `docs/WORLD.md` (Tessera's colours), `docs/GAME_GUIDE.md` (the look), `icon.svg`, `installer/windows/make_assets.py` and the assets it writes
- Test: `tests/run_tests.gd` (new `test_guides()`)

**Interfaces:**
- `docs/ART_GUIDE.md` covers the look, what the game draws itself, light, materials, the palette, the content rules (with the flag shapes), each category's requirements (photograph, card, glyph, portrait, mission picture, title), the style prefixes, the review checklist and the fonts.
- `icon.svg`: the wafer emblem (die grid, thin-film rim, notch) on night navy. `make_assets.py`: night navy, the wafer, Barlow Condensed.

- [ ] **Step 1: Write `test_guides()`**: `docs/ART_GUIDE.md` contains each of `Palette.hexes()` for cobalt, red, gold, pink, amber, teal, silver, white and navy, and neither `#FF595E` nor `#FFD166`; `docs/WORLD.md` names Tessera's colours as cobalt and gold; `icon.svg` contains no `#4FD1C4`.
- [ ] **Step 2: Run the unit tests and confirm `test_guides` fails.**
- [ ] **Step 3: Rewrite the guides, the icon and the installer artwork; run `make_assets.py` and look at its output.**
- [ ] **Step 4: Run the unit tests and the script check** → 0.
- [ ] **Step 5: Commit** `Rewrite the guides and the game's icon for the Command Table`.

### Task 18: Whole-branch verification

- [ ] **Step 1: Run every command in the Commands list** → scripts clean, unit tests 0 failures, playtest 0 failures, art kit 0 errors, art test 0 failures.
- [ ] **Step 2: Take the full screenshot set** into a scratch folder and review it against the spec's Light, Materials, The board, Pieces, The console and Title screen sections; then through protanopia, deuteranopia and tritanopia (the `_cvd` matrices applied to each PNG): friend and foe stay distinct.
- [ ] **Step 3: Across the room:** a screenshot of a busy turn viewed at half size; name every piece's kind and side, and fix any that cannot be named in the task that owns it.
- [ ] **Step 4: Record the measured contrast of every text style** in the ledger.
- [ ] **Step 5: Regenerate the README and docs screenshots** (`tests/screenshots.gd`) and look at each one.
- [ ] **Step 6: Push the branch; confirm the Tests workflow passes and a release dry run passes on both Windows runners.**
- [ ] **Step 7: Report to the owner with screenshots.** Do not merge to `main` or change the version without the owner's word.
