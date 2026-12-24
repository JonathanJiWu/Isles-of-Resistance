# Art Groundwork Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move the game's code-drawn look from teal-on-navy night to Airshow Optimism (cobalt, poster white, signal red, bright sunset light, iconic two-tone objects, prismatic trails, cassette-sleeve interface) so the new art can drop in, with no art files needed.

**Architecture:** One palette source (`Scripts/core/Palette.gd`) holds every role colour and the colour maths (contrast, readable variants, the prismatic ramp, liveries); everything else refers to it. The interface theme, fonts, map grade, sea, trails, procedural fallbacks and the art pipeline's text are then switched over task by task, each guarded by headless tests in `tests/run_tests.gd`.

**Tech Stack:** Godot 4.8 (GDScript, GL Compatibility), headless tests (`tests/run_tests.gd`), rendered tests under Xvfb (`tests/input_playtest.gd`, `tests/art_test.gd`), the art kit (`tools/art_kit.gd`), Python 3 with Pillow for the installer artwork.

**Spec:** `docs/superpowers/specs/2026-12-24-art-direction-design.md` (read it first; this plan implements its "1. Code groundwork").

## Global Constraints

- Role colours (exact): cobalt `#2A5BFF`, poster white `#F4EEDC`, signal red `#E8352E`, crimson `#9E1B2A`, night navy `#0B1430`, ultramarine `#1C2A9C`, medal gold `#F5C84C`, neon pink `#FF66BF`, amber `#FFB340`, teal `#4FD1C4` (intel and research), steel silver `#B9C6DB` (Hesperia), ramp `#E23A3A #F08A2B #F5D44A #4FCB8E #38B6E0 #6A5CE6`. Navigation lights stay `#FF4D4D` / `#66FF80`.
- Text contrast: body text at least 4.5:1 against its background; large headings at least 3:1; non-text marks (rings, borders, faction keys) at least 3:1 against night navy.
- Blue means only the player. Red on the map only as status (low health, alerts) or small real-convention point lights (aviation warning lights, navigation lights).
- Every role colour comes from `Palette.gd`; no role colour literal elsewhere, BBCode included.
- The grade is per element: no `CanvasModulate`, `WorldEnvironment` or post-process; supplied structure images are drawn unmodulated.
- Design language for everything drawn in code: two flat tones per surface lit from the upper left, a `#121B57` contour on objects only (never on terrain features), flat shadows `#0E1A6A` at 32 % offset down-right, the five-band stripe once on every player object, no window grids or fine detail.
- Fonts: SIL OFL only, from google/fonts commit `ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9`; fallback chain Barlow → Chakra Petch → Noto Sans Symbols 2.
- `application/config/version` in `project.godot` stays `1.4.0`.
- Content rules: no text, flags, insignia, real markings, real buildings or real people in art or art briefs; no white twelve-ray sun on blue.
- Tests are updated, never loosened. Every task ends with `tests/run_tests.gd` at 0 failures and `tests/check_scripts.gd` clean.
- Commits end with the two trailer lines `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` and `Claude-Session: https://claude.ai/code/session_01S9ahe4jbNij5TJsKopjcHh`.

**Commands** (`godot` is the Godot 4.8 editor binary):

- Scripts: `tests/run_checked.sh timeout 300 godot --headless --path . -s tests/check_scripts.gd`
- Unit tests: `tests/run_checked.sh timeout 900 godot --headless --path . -s tests/run_tests.gd` → last line `N checks, 0 failures`
- Playtest: `tests/run_checked.sh timeout 900 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 -s tests/input_playtest.gd -- --sandbox` → `N input checks, 0 failures`
- Art kit: `tests/run_checked.sh timeout 300 godot --headless --path . -s tools/art_kit.gd -- --check=res://Assets/art` → 0 errors
- Art test: `tests/run_checked.sh timeout 600 xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 -s tests/art_test.gd -- --sandbox` → 0 failures
- Screenshots: `xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 -s tests/screenshots.gd -- --sandbox` (writes PNGs; look at them)

## Review Focus

1. **A character with no glyph** (→ ← ◆ ▶ ▸ ◂ ★ ☆ ✓ ✗ ✔ in mission stars, buttons and logs) shows as a box once the fonts change. Pinned by `test_fonts` (Task 4): every non-ASCII character in `Scripts/**/*.gd` exists somewhere in the fallback chain.
2. **Unreadable text** after the theme change, especially cobalt text on navy and white text on red. Pinned by `test_theme_contrast` (Task 5) over every text/background pair the theme defines.
3. **Colour-blind players** losing friend versus foe. Pinned in `test_palette` (Task 1): cobalt and signal red stay far apart under simulated protanopia, deuteranopia and tritanopia.
4. **Mission dates** that are missing, ranges ("03:51 to 04:40") or malformed, giving the wrong darkness. Pinned in `test_sunset_grade` (Task 6).
5. **Supplied images tinted** by the new grade (a player's art no longer looks as painted). Pinned by `tests/art_test.gd`'s pixel samples (they must pass unchanged) and the existing grade-option test (`run_tests.gd` 1304–1305).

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

### Task 5: The interface theme

**Files:**
- Create: `Scripts/ui/StripeBand.gd`
- Modify: `Scripts/ui/UITheme.gd` (`init()` 18–113), `Scripts/ui/Modal.gd`, `Scripts/ui/HUD.gd` (24 literal boxes, primary button 353–355 and 673–679, end-turn states 356 and 660–666, ticker 168–189), `Scripts/ui/MainMenu.gd` (5 literal boxes, button 371–372, kicker 222, ticker 169–188, title 240–247), `Scripts/ui/StoryPanel.gd`, `Scripts/ui/CodexPanel.gd` (document view), `Scripts/ui/BriefingPanel.gd`, `Scripts/ui/DirectivePanel.gd` (`_tone` 86), the other panels with one literal box each
- Test: `tests/run_tests.gd` (new `test_theme_contrast()`)

**Interfaces:**
- Produces:
  - `class_name StripeBand extends Control`: `var colors: PackedColorArray = Palette.BAND`, `var band_height := 3.0`, `var progress := 0.0` (draws `progress` of its width); tweens `progress` to 1 over `0.35 / Settings.anim_speed` s, or sets it to 1 at once when `Settings.skip_animations`.
  - `UITheme.primary_button(b: Button) -> void`, `UITheme.alert_band() -> StyleBoxFlat` (`Palette.ALERT_FILL`), `UITheme.paper_box() -> StyleBoxFlat` (`Palette.PAPER`).
  - `const Palette.OUTLETS := {"CCB": SIGNAL_RED, "HNN": STEEL_SILVER, "LPB": COBALT, "STRAIT TALK": MEDAL_GOLD, "NULL": LIME, "AD": NEON_PINK}` (keys are the outlet tags the ticker prints).
  - `static func DirectivePanel.tone_prefix(line: String) -> String`: `"+ "` for good, `"− "` for bad, `"! "` for warning, `""` otherwise (same classification as `_tone`).

- [ ] **Step 1: Write `test_theme_contrast()`**: after `UITheme.init()`, contrast ≥ 4.5 for `TEXT`/`PANEL`, `TEXT_DIM`/`PANEL`, button text on the normal, hover and pressed button backgrounds (read the theme's styleboxes and font colours), `Palette.INK`/`Palette.PAPER`, `Palette.POSTER_WHITE`/`Palette.ALERT_FILL`; disabled button text ≥ 3.0; every outlet tag printed by the ticker (scan Lore's ticker items) has a key in `Palette.OUTLETS`; `DirectivePanel.tone_prefix` gives the three prefixes; a `StripeBand` added with `Settings.skip_animations = true` has `progress == 1.0` after one frame; with `Settings.skip_animations = true`, a HUD resource chip given a new value shows it at once.
- [ ] **Step 2: Run the unit tests and confirm the new checks fail.**
- [ ] **Step 3: Rebuild `UITheme.init()`**: panels night navy at 0.94 alpha with square corners; borders cobalt at 0.55 alpha; buttons `COBALT_FILL` with poster-white text, hover poster white with `COBALT_FILL` text, pressed darker, disabled navy with grey text; gold focus ring kept; sliders, progress bars, scrollbars, tooltips and separators in the palette.
- [ ] **Step 4: Move the literal boxes and copied button styles onto theme helpers; add a `StripeBand` along the top of every `Modal` panel and the HUD's top bar; end-turn button uses the alert and reward roles; ticker items take their outlet's colour; HUD resource chips count up to a new value over `0.3 / Settings.anim_speed` s (at once with `skip_animations`).**
- [ ] **Step 5: Title screen**: "ISLES OF" and "RESISTANCE" in `font_heading_italic`, poster white, a `StripeBand` under the title, no teal glow; the kicker line in `MEDAL_GOLD`.
- [ ] **Step 6: Documents**: story pages and Intel Archive documents on `paper_box()` inked in `Palette.INK`, role colours through `Palette.bb(..., true)`; briefings and directives stay navy with a cream header strip naming the sender; directive effect lines start with `tone_prefix()`.
- [ ] **Step 7: Run the unit tests, the script check and the playtest; take screenshots and look at the title, HUD, a dialog, a directive, a story page and the Intel Archive.**
- [ ] **Step 8: Commit** `Rebuild the interface as cassette sleeves`.

### Task 6: Sunset grade with the mission clock

**Files:**
- Modify: `Scripts/view/MapView.gd` (13–20 `setup`, 43–46 `night`, ungraded overlays 138–139, 166–167, 190–192, 216, 222–239, 269, 380–381, 397–417), `Scripts/Game.gd` (77)
- Test: `tests/run_tests.gd` (new `test_sunset_grade()`)

**Interfaces:**
- Produces (`MapView`): `static var depth := 0.0`; `static func depth_for_date(date: String) -> float`; `static func sunset(c: Color, p_tint: Color, p_depth: float) -> Color` (pure); `night(c)` returns `sunset(c, tint, depth)`; `setup(p_tiles, p_cells, p_env := {}, p_date := "")` sets `depth = depth_for_date(p_date)`.
- `depth_for_date` reads the first `H:MM` or `HH:MM` in the string; no valid time gives 0. Hours `h` (with minutes as a fraction): `h >= 21` or `h < 3` → 1.0; `19.5 <= h < 21` → `(h - 19.5) / 1.5`; `3 <= h < 4.5` → `1 - (h - 3) / 1.5`; otherwise 0.0.

- [ ] **Step 1: Write `test_sunset_grade()`**:

```gdscript
	check(MapView.depth_for_date("") == 0.0 and MapView.depth_for_date("Day 41") == 0.0, "no time means full sunset light")
	check(MapView.depth_for_date("Day 6 · 02:05") == 1.0 and MapView.depth_for_date("Day 13 · 23:00") == 1.0 and MapView.depth_for_date("Day 4 · 21:15") == 1.0, "night missions are deep")
	check(MapView.depth_for_date("Day 0 · 04:40") == 0.0 and MapView.depth_for_date("Day 2 · 06:10") == 0.0 and MapView.depth_for_date("Day 10 · 05:30") == 0.0, "dawn missions get full light")
	check(MapView.depth_for_date("Day 0 · 03:51 to 04:40") > 0.0, "a range uses its first time")
	check(MapView.depth_for_date("25:99") == 0.0 and MapView.depth_for_date("Day 1 · 7:3") == 0.0, "malformed times are ignored")
	check(absf(MapView.depth_for_date("20:15") - 0.5) < 0.01, "dusk deepens gradually")
```

plus, for every `Defs.TERRAIN` colour `c` (and `side`): `sunset(c, WHITE, 0)` keeps at least 90 % of the saturation of `c`; its luminance is at least 2× today's night grade of `c` (compute today's formula in the test: darkened 0.4, then 24 % toward `Color(0.04, 0.06, 0.16)`) and at most 1.05× the luminance of `c` itself; `sunset(c, WHITE, 1)` is between 0.8× and 1.1× of today's night grade; and `sunset(c, WHITE, 1)` is darker than `sunset(c, WHITE, 0)`.
- [ ] **Step 2: Run the unit tests and confirm the new checks fail.**
- [ ] **Step 3: Implement the three functions and the `setup` parameter; `Game.gd` passes `state.mission.get("date", "")`.** At depth 0 the grade warms and saturates (a touch toward peach on lit colours, toward cobalt in shadow); at depth 1 it reaches today's night darkness toward `Palette.NIGHT_NAVY`; the season tint stays a multiplier.
- [ ] **Step 4: Retune the ungraded overlays and lights**: the rim light becomes a warm afterglow (`#FF9E6B`) on upper-left edges that fades with `depth`; the lighthouse band becomes white and cobalt; coast glow, grid, labels, lamps and villages, and the searchlights, halos and beacons (`StructureNode.gd` 192–193, 245–248, 302–309; `AmbientLayer.gd` 127–130, 218–254; `Installations.gd` `glow()` and `perimeter()`) are adjusted until they read on the bluer ground in the screenshots.
- [ ] **Step 5: Run the unit tests (the grade-option test at 1304–1305 unchanged), the art test (pixel checks unchanged) and the playtest; screenshots of a Skirmish map and of missions 1 and 4.**
- [ ] **Step 6: Commit** `Grade the map to sunset light, darker for night missions`.

### Task 7: Sea, fog and screen covers

**Files:**
- Modify: `Shaders/ocean.gdshader` (4–5, 36–39), `Scripts/Game.gd` (83–95), `Scripts/ui/MainMenu.gd` (59–67, vignette 135–152), `Scripts/view/FogView.gd` (35, 47), `Scripts/autoload/Transition.gd` (12), `Scripts/ui/Modal.gd` (26), `Scripts/ui/StoryPanel.gd` (40), `project.godot` (18, 54), `tools/art_kit.gd` (`OCEAN_BG`), `tests/art_test.gd` (54–55)
- Test: `tests/art_test.gd`, `tests/run_tests.gd`

**Interfaces:**
- Consumes: `Palette.SEA_LIT`, `Palette.SEA_DEEP` (Task 1).
- Produces: `Palette.GLINT` `#FFB6D8`.

- [ ] **Step 1: Extend the tests**: in `art_test.gd`, the ocean material's `deep_color` is `Palette.SEA_DEEP` and `light_color` is `Palette.SEA_LIT`; in `run_tests.gd`, `ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")` equals `Palette.NIGHT_NAVY` and `Transition`, `Modal` and `StoryPanel` covers use it.
- [ ] **Step 2: Run both and confirm the new checks fail.**
- [ ] **Step 3: The shader's defaults and the code that creates it use the sea colours; crests become white swells and the reflections pink-gold glints (`GLINT`); fog, covers, the clear colour, the boot splash background and the menu vignette move to night navy; `OCEAN_BG` uses `SEA_DEEP`.**
- [ ] **Step 4: Run the unit tests, the art test and the playtest.**
- [ ] **Step 5: Commit** `Move the sea, fog and screen covers to the new palette`.

### Task 8: Prismatic trails and the player's shots

**Files:**
- Modify: `Scripts/view/Effects.gd` (beams 281–285, projectiles 246–280), `Scripts/view/UnitNode.gd`, `Scripts/view/AircraftNode.gd` (100–110), `Scripts/Game.gd` (laser 1389, cannon 1403)
- Test: `tests/run_tests.gd` (new `test_trails()`)

**Interfaces:**
- Consumes: `Palette.ramp_at()`.
- Produces: `static func Effects.trail_colors(n: int) -> PackedColorArray` (n ≥ 2 colours from `ramp_at(i / (n - 1))`); a prismatic beam in `Effects` (white core with ramp fringes) used for the player's laser and cannon; `UnitNode` keeps its last 18 positions while moving and draws them with `trail_colors` at low alpha; `AircraftNode` keeps its white contrail and adds a small `SIGNAL_RED` engine glow at the tail.

- [ ] **Step 1: Write `test_trails()`**: `trail_colors(6)` equals `Palette.RAMP`; `trail_colors(2)` is the ramp's two ends; a `UnitNode` moved across three positions has a trail of 3 points; with `Settings.reduce_flashing = true` the trail colours are the same as without (the ramp never flashes or cycles).
- [ ] **Step 2: Run the unit tests and confirm the new checks fail.**
- [ ] **Step 3: Implement the trail, beam and glow; the player's laser and cannon use the prismatic beam; enemy shots keep their colours.**
- [ ] **Step 4: Run the unit tests and the playtest; screenshots during a battle (player interceptors moving, a laser shot).**
- [ ] **Step 5: Commit** `Give the player's aircraft and shots prismatic trails`.

### Task 9: Procedural fallbacks and campaign liveries

**Files:**
- Modify: `Scripts/view/Installations.gd`, `Scripts/view/Icons.gd` (5–9, 99, 229–390), `Scripts/view/AircraftNode.gd`, `Scripts/view/UnitNode.gd`, `Scripts/view/CarrierNode.gd`, `Scripts/view/LandingNode.gd`, `Scripts/view/AmbientLayer.gd`, `Scripts/view/DecalLayer.gd`, `Scripts/core/Palette.gd`
- Test: `tests/run_tests.gd` (new `test_livery()`)

**Interfaces:**
- Produces: `static func Palette.livery(side: String, campaign: bool) -> Dictionary` with keys `"fill"` and `"accent"` (each a `[lit, shade]` pair from `TONES` or literal greys) and `"line"` (`OUTLINE`). Skirmish: player `{fill TONES.white, accent TONES.cobalt}`, enemy `{fill TONES.ivory, accent TONES.crimson}`, civil `{fill TONES.ivory, accent [#7FE3D6, #2FA99C]}`. Campaign (`Defs.real`): player and enemy `{fill [#A4ACB8, #808894], accent [#A4ACB8, #808894]}`, civil unchanged.

- [ ] **Step 1: Write `test_livery()`**: the Skirmish values above; in the campaign neither the player's nor the enemy's livery contains a cobalt, crimson or signal-red tone; every livery's `line` has contrast ≥ 3.0 against both tones of its `fill`.
- [ ] **Step 2: Run the unit tests and confirm it fails.**
- [ ] **Step 3: Implement `livery()` and redraw the procedural art in the design language**: aircraft, ships and the drone-boat swarm take their colours from `livery()` (campaign by `Defs.real`); every object gets two flat tones, the `OUTLINE` contour and a flat `SHADOW`; terrain features (trees, hills, mountains, fields) keep no contour; player sites become white with cobalt roofs and cobalt perimeter lights, with the five-band stripe once each (left out when `Defs.real`); towers lose window grids for lit floor bands; `RED_LIGHT` stays only on masts and towers.
- [ ] **Step 4: Run the unit tests (single-source test included), the art test and the playtest; screenshots of a Skirmish base and of mission 1.**
- [ ] **Step 5: Commit** `Recolour the procedural art; grey liveries in the campaign`.

### Task 10: Art briefs, kit prompts and the slot catalogue

**Files:**
- Modify: `Scripts/view/ArtSlots.gd` (`VIEWS` 18–20; briefs at 79, 90, 96, 100, 104, 123–139, 143, 148, 152, 177, 212, 213, 219–224; portrait looks 349–381; the 18 `real/` briefs), `tools/art_kit.gd` (`STYLE` 48, `FRAMING` 55 and 60, `FINISH` 66 and 68, accents 116–121, grade check 577–578, template labels 1109–1113, portrait reference 1427–1428)
- Regenerate: `docs/art/SLOTS.md`, `docs/art/slots.csv` (`godot --headless --path . -s tools/art_kit.gd -- --docs`)
- Test: `tests/run_tests.gd` (new `test_art_text()`; existing 1143–1161)

- [ ] **Step 1: Write `test_art_text()`**: `art_kit`'s `STYLE` mentions "sunset", "two flat tones" and "contour" and contains none of "moonlight", "at night", "teal", "miniature diorama"; no `ArtSlots` brief or view contains "#4FD1C4", "moonlight" or "graded to night"; the player interceptor's brief contains "#2A5BFF"; every `real/` brief contains no "stripe"; `docs/art/SLOTS.md` contains "#2A5BFF" and not "#4FD1C4".
- [ ] **Step 2: Run the unit tests and confirm it fails.**
- [ ] **Step 3: Rewrite the views, briefs and prompt text to the spec's Design language, Light, Vehicles, Platforms and Characters sections** (iconic flat art in two tones with a navy contour, sunset light from the upper left, flat cool shadows, white and cobalt for the player, ivory and crimson for the enemy, prismatic glass for the foundry, 80s airbrush portraits, `real/` equipment in its own colours under the same light); then regenerate SLOTS.md and slots.csv.
- [ ] **Step 4: Run the unit tests (1143–1161 included), the art kit check and a render** (`godot --path . -s tools/art_kit.gd -- --render` under Xvfb); look at two templates and the contact sheet.
- [ ] **Step 5: Commit** `Rewrite the art briefs and kit prompts for the new look`.

### Task 11: Guides and the world bible

**Files:**
- Modify: `docs/ART_GUIDE.md` (73–86, 123–128, 130–143, 145–154, category notes, 325–365, 376–378, 408), `docs/WORLD.md` (58), `docs/GAME_GUIDE.md` (83, 132), `CHANGELOG.md` (the Unreleased section)
- Test: `tests/run_tests.gd` (new `test_docs_palette()`)

- [ ] **Step 1: Write `test_docs_palette()`**: `ART_GUIDE.md` contains the hex of every role in `Palette` and of every `TONES` pair (case-insensitive), the phrases "sunset" and "two flat tones", and the flag-shape rule ("twelve rays"); it no longer contains "#4FD1C4" in its palette table nor "The game is set **at night**"; `WORLD.md` says Tessera's colours are cobalt and gold.
- [ ] **Step 2: Run the unit tests and confirm it fails.**
- [ ] **Step 3: Rewrite the sections from the spec**; the CHANGELOG's Unreleased section gains a "Look" heading summarising the new palette, fonts, blue-hour map, trails and interface.
- [ ] **Step 4: Run the unit tests.**
- [ ] **Step 5: Commit** `Update the art guide, world bible and player guide for the new look`.

### Task 12: Icon and installer artwork

**Files:**
- Modify: `icon.svg`, `installer/windows/make_assets.py` (20–27), regenerated `installer/windows/icon.ico` and the NSIS bitmaps it writes
- Test: `installer/windows/check_exe.py` via `installer/build_windows.sh`

- [ ] **Step 1: Recolour `icon.svg`** (navy → `#0B1430`, teal → `#2A5BFF`, gold → `#F5C84C`, red → `#E8352E`) and switch `make_assets.py` to the palette hex values and Barlow Condensed.
- [ ] **Step 2: Regenerate** with `python3 installer/windows/make_assets.py` and look at the icon and both bitmaps.
- [ ] **Step 3: Run `installer/build_windows.sh`** → it ends with both executables passing `check_exe.py` (icon images match `icon.ico`) and `SHA256SUMS` written.
- [ ] **Step 4: Commit** `Recolour the game icon and installer artwork`.

### Task 13: Whole-branch verification

- [ ] **Step 1: Run every command in the Commands list** → scripts clean, unit tests 0 failures, playtest 0 failures, art kit 0 errors, art test 0 failures.
- [ ] **Step 2: Take the full screenshot set** and review it against the spec's Interface, Light and Vehicles sections, then again through protanopia, deuteranopia and tritanopia filters (the `_cvd` matrices applied to each PNG); friend and foe must stay distinct. Fix what is off within the task that owns it.
- [ ] **Step 3: Push the branch; confirm the Tests workflow passes and a release dry run (Actions → Release, Dry run) passes on both Windows runners.**
- [ ] **Step 4: Report to the owner with screenshots.** Do not merge to `main` or change the version without the owner's word.
