# Touch Controls Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Play the whole game with fingers alone on a Windows tablet or 2-in-1, without changing mouse and keyboard play.

**Architecture:** A pure gesture reader (`TouchGestures`) turns fingers on the map into taps, drags, pinches and holds; the game acts on them directly and ignores the mouse events Godot makes from the same touches. A small autoload (`Touch`) knows whether touch controls are on, scrolls lists and explains keys on a hold. Order facts, wording and sizes each live in one helper that the mouse and touch paths share.

**Tech Stack:** Godot 4.8, GDScript, GL Compatibility. No new dependencies.

**Spec:** `docs/superpowers/specs/2026-12-30-touch-controls-design.md`

## Global Constraints

- `tests/input_playtest.gd` passes with no change to its checks.
- With touch controls off (Settings, or the screen never touched), every screen looks and reads as it does now, except that the log no longer covers the Intel Archive key.
- Touch sizes: 44 units minimum. Slop 12 units. Hold 450 ms. Mouse events Godot did not make are ignored while a finger is down and for 400 ms after.
- `touch_controls`: -1 automatic (default), 0 off, 1 on. Anything else in the settings file counts as -1.
- The unit runner has no autoloads: logic worth a unit test goes in a class that uses none.
- Text in a role colour goes through `Palette.on_dark`, `UITheme.on_key` or `Palette.on_paper`.
- Every push goes to `ccr-5604af7c-jkmkk6` only. No version change.
- Rendered tests run under Xvfb with `--sandbox` and take `--only=<flow,flow>` to run part.

## Review Focus

- **A finger that starts on the map and ends on a panel** (or the reverse): the map must not stay stuck to the finger, and the panel's key must not be pressed. Task 3.
- **A dialog that opens while a finger is on the map** (a directive after a raid): the gesture ends; the next touch works. Task 3.
- **Mouse and finger in quick turns on a 2-in-1:** a click 0.5 s after a touch works; the right click Windows makes from a hold does not cancel the order. Task 2.
- **The first touch lands on a key while the console is still in its mouse sizes:** that key is pressed, not the one that slides under the finger. Task 5.
- **An aimed order that stops being valid before it is confirmed** (supplies spent meanwhile, the target gone): nothing happens except the reason being shown. Task 4.

---

### Task 1: The gesture reader

**Files:** Create `Scripts/core/TouchGestures.gd`. Test: `tests/run_tests.gd`.

**Interfaces:**
- Produces: `class_name TouchGestures extends RefCounted`; `const SLOP := 12.0`, `const HOLD_MS := 450`, `const FLICK := 300.0`; signals `tapped(pos: Vector2)`, `dragged(from: Vector2, to: Vector2)`, `pinched(from: Vector2, to: Vector2, factor: float)`, `held(pos: Vector2)` (when a hold starts and each time it slides), `hold_ended(pos: Vector2, lifted: bool)`, `flicked(velocity: Vector2)`; methods `press(id: int, pos: Vector2, ms: int)`, `move(id, pos, ms)`, `lift(id, pos, ms)`, `tick(ms: int)`, `cancel()`, `owns(id: int) -> bool`, `busy() -> bool`.

- [ ] **Step 1: Write the failing test** `test_touch_gestures()`, called after `test_guides()`. A helper `_gestures(log)` makes a reader whose signals append `[name, args...]` to `log`.

```gdscript
# tap: where the finger landed, even if it rolled a little
g.press(0, Vector2(100, 100), 0); g.lift(0, Vector2(106, 104), 120)
check(log == [["tapped", Vector2(100, 100)]], "a short touch is a tap where the finger landed")
# press and lift in the same instant (a slow frame delivers both at once): still a tap
# drag: nothing until 12 units, then from the landing point, so that point stays under the finger
g.press(0, Vector2(100, 100), 0); g.move(0, Vector2(108, 100), 16); check(log.is_empty(), ...)
g.move(0, Vector2(130, 100), 32); check(log == [["dragged", Vector2(100, 100), Vector2(130, 100)]], ...)
g.move(0, Vector2(140, 105), 48); check(log[1] == ["dragged", Vector2(130, 100), Vector2(140, 105)], ...)
# lifting after a rest does not glide; lifting in full motion does, at about its own speed
g.lift(0, Vector2(140, 105), 400); check(no "flicked", no "tapped")
#   100 units in 100 ms, lifted at once: flicked with velocity.x between 800 and 1200
# hold: tick(449) nothing, tick(450) held; a slide follows; a lift ends it, and is not a tap
check(log == [["held", P], ["held", Q], ["hold_ended", Q, true]], ...)
# a drag never becomes a hold: tick(5000) after a drag started adds nothing
# pinch: fingers at x 400 and 500 move to 350 and 550: factors multiply to 2.0, centre stays 450
# lifting one finger leaves a drag with the other, and the last lift is no tap
# a second finger during a hold ends it with lifted == false, then pinches
# a third finger is not owned and changes nothing; a move or lift of an unknown finger is ignored
# cancel(): busy() is false, owns() is false, and later moves and lifts of those fingers do nothing;
#   cancelling a hold emits hold_ended(pos, false)
```

- [ ] **Step 2: Run it.** `tests/run_checked.sh timeout 900 $G --headless --path . -s tests/run_tests.gd` Expected: a parse error, `TouchGestures` not declared.
- [ ] **Step 3: Implement.** One undecided state ("press") that becomes drag, hold or pinch, and never goes back to a tap. Speed: over the samples of the last 100 ms, and zero when the newest is older than 60 ms at the lift.
- [ ] **Step 4: Run it.** Expected: 0 failures.
- [ ] **Step 5: Commit** "Read fingers on the map as taps, drags, pinches and holds".

### Task 2: The switch, and what counts as a mouse

**Files:** Create `Scripts/autoload/Touch.gd`, `Scripts/core/Wording.gd`, `tests/touch_playtest.gd`. Modify `project.godot` (autoload `Touch` after `Settings`), `Scripts/autoload/Settings.gd`, `Scripts/ui/SettingsPanel.gd`. Test: `tests/run_tests.gd`, `tests/touch_playtest.gd`.

**Interfaces:**
- Consumes: `TouchGestures` (Task 1).
- Produces:
  - `Settings.touch_controls: int`.
  - `Touch` autoload: `signal changed` (touch controls went on or off; emitted once no finger is down), `var on: bool`, `var finger: bool` (the pointer used last was a finger), `var map: TouchGestures` (whoever shows a map sets it, and clears it when leaving), `func reads_touch() -> bool` (`Settings.touch_controls != 0`). Its `_input` feeds moves and lifts of fingers `map` owns to `map`, and marks them handled.
  - `Wording`: `static var touch := false`; `static func of(text: String) -> String`; `static func pick(text: String, as_touch: bool) -> String`. `{mouse text|touch text}` becomes one side; braces without a bar are left alone.
  - `tests/touch_playtest.gd`: helpers `tap(pos)` (press and lift in one frame), `touch(i, pos, down)`, `slide(i, from, to, steps := 8)`, `pinch(center, r0, r1)`, `hold(pos, sec)`, `real_click(pos, button)`; `--only=`; the same `check`, `find_button`, `center_of` and window helpers as the input playtest.

- [ ] **Step 1: Failing unit test** `test_wording()`:

```gdscript
var s := "{Click|Tap} a hex{ (or press [b]1[/b])|} near {city}."
check(Wording.pick(s, false) == "Click a hex (or press [b]1[/b]) near {city}.", ...)
check(Wording.pick(s, true) == "Tap a hex near {city}.", ...)
check(Wording.pick("no braces", true) == "no braces" and Wording.pick("{pink}", true) == "{pink}", ...)
```

- [ ] **Step 2: Failing playtest flow** `title`:

```gdscript
check(not Touch.on, "touch controls start off")
real_click(...)             # the mouse opens Settings and closes it
check(not Touch.on and not Touch.finger, "the mouse alone leaves them off")
await tap(center_of(find_button(scene, "Settings")))
check(scene._modal is SettingsPanel and Touch.on and Touch.finger, "a tap opens Settings and turns touch controls on")
# the right click Windows makes as a hold ends arrives as a real mouse event: ignored
await touch(0, p, true); await real_click(p, MOUSE_BUTTON_RIGHT) while down, and again 0.1 s after the lift
check(right clicks seen by a spy node's _unhandled_input == 0, ...)
await wait(0.5); await real_click(...)
check(the click worked and not Touch.finger and Touch.on, "half a second later the mouse works, and the console keeps its touch size")
# Settings: the choice "Off" turns them off and touches act as a mouse; "On" turns them on; "Automatic" follows the screen
# a settings file with "touch_controls": 7, "x" or 0.5 loads as -1; 0 and 1 load as saved
```

- [ ] **Step 3: Run both.** Unit: `Wording` not declared. Playtest: `tests/run_checked.sh timeout 300 xvfb-run -a -s "-screen 0 1600x1100x24" $G --path . --resolution 1600x900 --rendering-driver opengl3 -s tests/touch_playtest.gd -- --sandbox` fails, `Touch` missing.
- [ ] **Step 4: Implement.** `Touch._input` sees every event before the console and the map do. A touch, or a mouse event whose device is `InputEvent.DEVICE_ID_EMULATION`, sets `finger`; any other mouse event is ignored inside the 400 ms window, else clears `finger`. A press ignored there has its release ignored too. The Settings row "Touch controls" is a drop-down: Automatic, On, Off.
- [ ] **Step 5: Run both, then the input playtest.** Expected: 0 failures each.
- [ ] **Step 6: Commit** "Turn touch controls on from the first touch, with a setting".

### Task 3: The map by finger

**Files:** Modify `Scripts/view/CameraRig.gd`, `Scripts/Game.gd`, `Scripts/ui/HUD.gd` (tooltip place). Test: `tests/run_tests.gd`, `tests/touch_playtest.gd`.

**Interfaces:**
- Consumes: `TouchGestures` signals, `Touch.map`, `Touch.finger`, `Touch.reads_touch()`.
- Produces: `CameraRig.world_at(screen: Vector2) -> Vector2`, `drag(from, to)`, `pinch(from, to, factor)`, `flick(velocity)`, `step_zoom(factor)` (eased, around the middle of the view); `HUD.set_tooltip(bb: String, at := Vector2.INF)` (`at` puts it above that point); `Game._hex_at(world: Vector2, reach := 18.0) -> Vector2i` (was `_hex_under_mouse`), `Game._on_tap(pos: Vector2)`.

- [ ] **Step 1: Failing unit test** `test_touch_camera()`: with bounds of ±5000 and zoom 1, `drag((100,100),(160,140))` moves the position by (-60,-40), and at zoom 0.5 by twice that; after `pinch(from, to, f)`, `world_at(to)` equals the earlier `world_at(from)` within 0.01, for f = 1.3 and for f = 10 (zoom stops at `MAX_ZOOM`); after `flick((1000,0))`, 0.1 s moves it left, 3 s later it is still, and a `drag` stops a glide at once.
- [ ] **Step 2: Failing playtest flow** `map` (a Recruit skirmish, seed 4242):

```gdscript
# one finger moves the map: the world point under it is the same before and after, and nothing is selected
# a tap on the capital selects it; the tap acts when the finger lifts, not when it lands
# pinch: target zoom grows about threefold until MAX_ZOOM, and the point between the fingers stays put
# hold: tooltip visible, above the finger, naming the hex; selection unchanged; gone after the lift
# drag from the map onto the Coverage key and lift there: coverage unchanged, and no key looks hovered
# press on the Coverage key, drag onto the map, lift: the map did not move and coverage is unchanged
# a dialog opens under a dragging finger: the camera stops; after closing it, the next drag works
# edge panning on, a tap 4 units from the edge: the camera does not drift in the next 0.5 s
# touch controls Off: a tap still selects (as a mouse), a finger drag does not move the map
```

- [ ] **Step 3: Run both.** Expected: missing methods; the drag, pinch and hold checks fail.
- [ ] **Step 4: Implement.** `Game` owns a `TouchGestures`, hands it to `Touch.map`, gives it touches that reach `_unhandled_input`, and ticks it each frame. Mouse events made from touches do nothing on the map while `Touch.reads_touch()`. `_process` leaves `hover` alone while `Touch.finger`. A tooltip shows for a finger only during a hold. Finger pick radius for aircraft: `maxf(18, 26 / zoom)`. Opening a dialog cancels the gesture.
- [ ] **Step 5: Run both, then the input playtest.** Expected: 0 failures each.
- [ ] **Step 6: Commit** "Move, zoom and inspect the map by finger".

### Task 4: Tap to look, tap again to confirm

**Files:** Create `Scripts/core/Orders.gd`, `Scripts/ui/OrderBar.gd`. Modify `Scripts/Game.gd`, `Scripts/ui/HUD.gd`. Test: `tests/run_tests.gd`, `tests/touch_playtest.gd`.

**Interfaces:**
- Produces:
  - `Orders` (static): `build(st, kind, h)`, `recon(st, h)`, `strike(st, sid, h)`, `relocate(st, sid, h)`, `unit(st, u, h, reach: Dictionary, targets: Array)`, each a Dictionary `{"ok": bool, "title": String, "facts": String, "verb": String}`; `facts` is the reason when `ok` is false; `unit` returns `{}` for a hex that is neither in reach nor a target. Also `naval_at(st, h) -> int`, `reach(st, kind, h) -> int` and `sight(st, kind, h) -> int`, which `Game._draw_low` uses for its outlines.
  - `OrderBar extends PanelContainer`: signals `confirmed`, `cancelled`; `ask(title: String, line: String, building: bool)`, `offer(order: Dictionary, building: bool)`, `clear()`; `var keep: bool`.
  - `HUD.order_bar: OrderBar`; `Game.aim: Vector2i`; `Game.confirm_order()`.

- [ ] **Step 1: Failing unit test** `test_orders()` on seed 4242, Recruit:

```gdscript
var o := Orders.build(st, "flak", spot)
check(o["ok"] and o["title"] == Defs.structure_name("flak") and o["verb"] == "Build here", ...)
check(o["facts"] == "%d supplies · reaches %d hexes" % [st.build_cost("flak"), Orders.reach(st, "flak", spot)], ...)
check(Orders.reach(st, "flak", hill) == Orders.reach(st, "flak", plain) + 1, "hills add a hex")
# radar: "sees N hexes"; lab: the cost alone
# on water: not ok, facts == st.build_check("flak", water)
# recon out of range: not ok, facts == st.recon_check(far)
# strike on an empty hex: not ok, facts "No spotted carrier or landing group here"
# relocate to a bad site: not ok, facts == st.relocate_check(sid, bad)
# unit: a reachable hex "Move here"; a target "Attack" with the enemy's name and HP; elsewhere {}
```

- [ ] **Step 2: Failing playtest flow** `orders`:

```gdscript
# Flak key, then a tap on a free hex: nothing built, the bar offers "Build here", hover == that hex
# a second tap on it builds; build mode ends; the bar goes
# the bar's button builds too; a tap on another hex moves the aim instead of building
# a tap on water: the bar says why, its button is off, and a second tap builds nothing
# Keep building: two batteries in a row, still in build mode; Cancel ends it
# supplies set to 0 after aiming: the second tap builds nothing and the bar gives the reason
# a drag and a pinch while aiming keep the aim; a hold that slides and lifts aims at the last hex
# recon: two taps fly it. relocate: two taps move the battery. strike with two targets: two taps strike
# a squadron: the bar shows for it, one tap on a highlighted hex moves nothing, the second moves it;
#   attack likewise; a tap on plain sea deselects it; Cancel deselects it
# a real mouse click still builds at once with touch controls on
```

- [ ] **Step 3: Run both.** Expected: `Orders` missing; every two-tap check fails (one tap builds).
- [ ] **Step 4: Implement.** `_on_tap` asks for the order at the hex. No order: do what a click does. An order at a new hex: aim there. The same hex again, and `ok`: `_on_left_click(aim)`. One function sets the bar from `mode`, `aim` and the state, called wherever those change. Shift and `order_bar.keep` mean the same thing. The bar sits at the top centre of the map, 84 units down, between the side panels.
- [ ] **Step 5: Run both, then the input playtest.** Expected: 0 failures each.
- [ ] **Step 6: Commit** "Give orders by touch in two taps, with an order bar".

### Task 5: The console at touch size

**Files:** Modify `Scripts/ui/UITheme.gd`, `Scripts/ui/HUD.gd`, `Scripts/autoload/Touch.gd`. Test: `tests/touch_playtest.gd`.

**Interfaces:**
- Produces: `UITheme.TOUCH_KEY := 44.0`, `static var UITheme.touch := false`, `static func UITheme.fit(root: Node)` (gives every button, slider and text field under `root` its touch or mouse height, remembering the mouse one); `UITheme.button()` honours it. `HUD.apply_touch()`; signals `capital_pressed`, `next_unit_pressed`, `zoom_pressed(factor: float)`.

- [ ] **Step 1: Failing playtest flow** `console`, at 1600×900 and again at 1600×1067:

```gdscript
# started with the mouse: the first touch ever lands on Coverage: coverage toggles, and only then does the console grow
# every visible key in the console is at least 44 tall, and the map keys 44 wide
# none of these overlap: left column, log, player aid, order bar, map keys, info panel, threats, END TURN
# (also with touch controls off: the left column and the log)
# no visible text on the console holds "[R]", "[V]", "[O]", "[I]", "[Esc]", "Space" or "SPACE"; no quick-build digits
# zoom in and out change the zoom; the capital key centres it; next unit selects a squadron with orders left
# Off in Settings: row heights and texts are exactly those recorded before the first touch
```

- [ ] **Step 2: Run it.** Expected: size, overlap and text checks fail.
- [ ] **Step 3: Implement.** One `_layout()` places the log: under the left column if at least 120 units are left there, else beside it with the player aid after it. It runs when the column, the window or the mode changes.
- [ ] **Step 4: Run it, then the input playtest.** Look at screenshots at both sizes. Expected: 0 failures each.
- [ ] **Step 5: Commit** "Size the console for fingers".

### Task 6: Scrolling, explanations and dialogs

**Files:** Create `Scripts/ui/NumberPad.gd`. Modify `Scripts/autoload/Touch.gd`, `Scripts/ui/Modal.gd`, `DirectivePanel.gd`, `StoryPanel.gd`, `MainMenu.gd`, `SettingsPanel.gd`. Test: `tests/touch_playtest.gd`.

**Interfaces:**
- Consumes: `UITheme.fit`, `Touch.on`.
- Produces: `NumberPad extends Modal`, `_init(value: String, max_len: int)`, `signal done(value: String)`.

- [ ] **Step 1: Failing playtest flow** `panels`:

```gdscript
# How to Play: a finger dragged up 200 units from the middle of the text scrolls it at least 180
# Intel Archive: the same drag starting on an entry scrolls the list and opens nothing; a tap opens the entry
# a flick keeps scrolling after the lift, then stops; the next touch stops it at once
# hold Radar Station 0.6 s: its explanation is on screen above the finger; lifting does not start building
# hold a locked key: the explanation includes "LOCKED"; tap a gauge: explained at once; the next touch clears it
# after any lift: root.gui_get_hovered_control() == null
# every dialog in turn (Settings, How to Play, Research, Cyber Ops, Intel, Pause, directive, briefing, campaign, debrief):
#   fits the screen, keys at least 44 tall, and opens and closes by touch alone
# a directive: "Decide later" closes it with the decision still pending; the story pages turn with Next and Back
# a debrief: a swipe across a source link opens nothing (meta_clicked count 0), a tap on it does
# seed: a tap opens the pad; 4, 2, 4, 2, done gives "4242"; delete, random and cancel work; 9 digits at most
```

- [ ] **Step 2: Run it.** Expected: scrolls stay at 0, no explanation, no pad.
- [ ] **Step 3: Implement.** On a press over the console, `Touch` finds the scroll area around the touched control (a text that scrolls itself is left to Godot). To take a finger away from a control: `NOTIFICATION_SCROLL_BEGIN` to it, a release far off-screen, then ignore the rest of that finger's mouse events. (A release off-screen alone still presses the button.) After the last lift, an off-screen motion clears the hover. The explanation is looked up like Godot's tooltip: the first non-empty one from the control up, stopping at one that stops the mouse.
- [ ] **Step 4: Run it, then the input playtest.** Expected: 0 failures each.
- [ ] **Step 5: Commit** "Scroll, explain and use every dialog by finger".

### Task 7: Say "tap"

**Files:** Modify every script with a text that names a click or a key: `HUD`, `TutorialCoach`, `BriefingPanel`, `HowToPlayPanel`, `CodexPanel`, `ResearchPanel`, `CyberOpsPanel`, `StoryPanel`, `DirectivePanel`, `Missions`, `Game`. Test: `tests/run_tests.gd`, `tests/touch_playtest.gd`.

- [ ] **Step 1: Failing unit test** `test_touch_wording()`: for every string literal in `Scripts/` that is a sentence or ends in a bracketed key, take the touch side; none may match `click`, `hover`, `mouse`, `Space`, `Esc`, `Shift`, `WASD`, `press [b]X[/b]` with a one-letter or named key, or `[X]`. Names of sounds, signals and style states don't count. And the mouse side of each hint in `Missions` equals the text before this task (kept in the test).
- [ ] **Step 2: Failing playtest:** `visible_text(root)` on the title, the console, each dialog, a hint, a wave alert and each training step holds none of those words.
- [ ] **Step 3: Run both.** Expected: the texts listed by the search in the spec's "Wording" section fail.
- [ ] **Step 4: Implement** with `{mouse|touch}` in place and `Wording.of` where text is shown. How to Play's CONTROLS lists the gestures while touch controls are on.
- [ ] **Step 5: Run both, then the input playtest.** Expected: 0 failures each.
- [ ] **Step 6: Commit** "Say tap, and leave out key names, while touch controls are on".

### Task 8: A whole game by touch, on every push and on Windows

**Files:** Modify `tests/touch_playtest.gd`, `.github/workflows/tests.yml`, `.github/workflows/release.yml`, `tests/windows_smoke.ps1`. Create `tests/touch_inject.ps1`, `tests/touch_windows.gd`.

- [ ] **Step 1: Flows** `training` (all five steps of Field Training by touch, ending turn 1), `turn` (END TURN, skip, a wave alert dismissed by a tap, a radio call continued, a directive decided) and `mission` (Mission 1 from the campaign list: prologue pages, briefing, build, end the turn, debrief). No mouse or key event anywhere in these flows. Run: a gap found here is fixed test-first in the task's file that owns it.
- [ ] **Step 2: CI.** `tests.yml` runs the touch playtest as its own job, so the runs share no time; `release.yml` plays the exported game with it too; `windows_smoke.ps1` takes several playtests and runs each.
- [ ] **Step 3: Real Windows touches.** `touch_inject.ps1` calls `InitializeTouchInjection` and `InjectTouchInput` for a tap, drag, pinch and hold at screen points; `touch_windows.gd` starts a skirmish, asks for each gesture and checks its effect: a tap selects the capital once, a drag moves the map without selecting, a pinch zooms, a hold explains and its lift does not cancel an aimed order. A job in `tests.yml` runs it on Windows x64 and ARM64. If the runners refuse injected touches, remove the job and say so in the ledger and the final message.
- [ ] **Step 4: Push, and read the runs.** Expected: every job green.
- [ ] **Step 5: Commit** "Play the game by touch in the tests, on Windows too".

### Task 9: Guides

**Files:** Modify `README.md` (Controls, "You need"), `docs/GAME_GUIDE.md` (Controls), `docs/DEVELOPING.md` (tests, structure), `docs/TROUBLESHOOTING.md` (turning touch controls on or off), `CHANGELOG.md` (Unreleased: touch controls; the log and Intel Archive fix). Create one picture of the console at touch size for the game guide, captured by `tests/screenshots.gd`.

- [ ] **Step 1: Write them.** Check every gesture and setting named against the game, and every link.
- [ ] **Step 2: Run** the unit tests (`test_guides`) and look at the picture. Expected: 0 failures.
- [ ] **Step 3: Commit** "Guides for touch controls".

## After the last task

- [ ] All suites once more: unit tests, script check, input playtest, touch playtest, art test, art kit check. Expected: 0 failures each.
- [ ] A release dry run on the branch (`dry_run=true`), so the exported game is played by touch on Windows x64 and ARM64. It publishes nothing. Expected: success, publish skipped.
