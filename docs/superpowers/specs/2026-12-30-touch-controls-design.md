# Touch controls (design)

Date: 2026-12-30. Status: approved by the owner ("go ahead"), including tap-twice orders.

## Intent

The whole game can be played with fingers alone: the title screen, field training, both modes, every order on the map, every dialog. No mouse and no keyboard attached. The game ships on Windows for x64 and ARM64, and its download page already names Snapdragon tablets and 2-in-1 laptops, so those are the devices this is for.

Today, buttons, drop-downs and sliders respond to a finger, because Godot turns touches into mouse events. The rest does not work: in build mode a finger builds the moment it lands; dragging selects a hex instead of moving the map; pinching does nothing; cancelling, placing several, the next unit and the capital need a key or the right mouse button; long dialogs do not scroll; hover explanations never appear; and the side panel's buttons are about 6 mm tall on a 13-inch tablet, where Microsoft recommends 7.5 mm.

## Decisions

Made by the owner:

1. **Tap to look, tap again to confirm.** An order on the map (build, recon, strike, relocate, move, attack) takes two taps: the first shows what would happen, the second does it. Selecting something takes one tap.
2. **Mouse and keyboard play stays as it is,** and so does the look.

Calls made in this design; the owner can overrule any:

- **Windows only.** A phone or iPad version (exports, stores, small screens) is a separate project.
- **Automatic, and it stays on.** Touch controls turn on the first time the screen is touched and stay on until the game closes. Someone who alternates between a finger and a touchpad does not see the console change size each time. Settings has **Touch controls: Automatic / On / Off**. Off makes the screen act as a mouse, exactly as before this change.
- **What a pointer does follows the pointer; what the console looks like follows the setting.** With touch controls on, a real mouse click still gives an order at once, and hovering still shows its explanations.
- **Wording follows touch controls.** While they are on, the game says "tap" and leaves out key names. While they are off, nothing changes.
- **One order bar, at the top of the map,** rather than buttons beside the hex: it never covers the target or its range, and Cancel is always in the same place.

## Approaches considered

- **A. A touch layer beside the mouse (chosen).** The map reads touches itself, the console and dialogs get a small shared helper for scrolling and hold-to-explain, and sizes and wording switch with one setting. The mouse path is untouched, so the existing playtest keeps proving it.
- **B. Translate gestures into mouse events** (a drag becomes a right-button drag, a hold becomes a right click). Least code, but orders would still happen without a look first, hover would stay unreachable, and every later mouse change could break touch.
- **C. A separate touch interface.** The best fit for phones, and twice the interface to maintain. Not needed for screens of 10 inches and up.

## The map

| Finger | Does |
|---|---|
| Tap | Selects. While an order is being aimed: the first tap aims at the hex, a second tap on it (or the order bar's button) gives the order |
| Drag with one finger | Moves the map; the point under the finger stays under it. A flick glides to a stop |
| Two fingers | Zoom around the point between them, and move with it |
| Hold (0.45 s without moving) | Shows what hovering shows, above the finger, and follows the finger as it slides. Lifting ends it without giving an order; while an order is being aimed, lifting aims at that hex |

- A tap happens when the finger lifts within 12 units of where it landed (about 2 mm on a 13-inch tablet) and before it becomes a hold. A second finger turns the gesture into a pinch for good; lifting one of the two leaves a one-finger drag, never a tap.
- A gesture that starts on the map belongs to the map until it ends, even when it passes over a panel. One that starts on a panel never moves the map.
- Aircraft are easier to hit by finger: the pick radius grows as the map zooms out, up to the edge of a hex. An order that goes to a hex (building, scouting, striking, relocating) leaves them out, because they fly over ground that is free.
- A finger that lands on a map still gliding stops it, and does nothing else unless it goes on to drag. The same goes for a gliding list.
- Edge-of-screen panning ignores fingers.
- Dialogs, and the enemy phase, treat touches the way they treat the mouse: a dialog blocks the map; during the enemy phase the map moves and zooms but gives no orders. A dialog that opens mid-gesture ends the gesture.

## The order bar

Shown under the news ticker, centred over the map, while touch controls are on and an order is being chosen:

```
Flak Battery                                 [ Build here ] [ Keep building ] [ Cancel ]
30 supplies · reaches 2 hexes
```

- Before the first tap, the second line says what to do ("Tap a hex to see its reach") and the main button is off.
- After the first tap it states the facts for that hex, or in red why it can't be done; then the main button is off.
- **Keep building** is a switch, shown only while building. It does what holding Shift does: build mode stays on while supplies last.
- **Cancel** does what right click does: ends the order, or clears a selected unit.
- The board shows the same preview as hovering: range, vision, recon area, highlighted hexes.
- A selected unit that can still move or attack counts as an order being chosen.

## Map buttons

With touch controls on, four keys stand at the map's right edge: zoom in, zoom out, capital, next unit. They replace <kbd>E</kbd>, <kbd>Q</kbd>, <kbd>H</kbd> and <kbd>Tab</kbd>, and zoom does not depend on two fingers.

## The console and dialogs

- **Sizes.** With touch controls on, every key, switch, slider and list row is at least 44 units tall (7.5 mm on a 13-inch tablet that shows the game full screen). That includes keys made while a dialog is open.
- **The left column** grows with its rows. The message log sits below it when there is room for it, and beside it when there is not. This also fixes a flaw in 1.5: on a 16:9 screen the log covers the bottom edge of the Intel Archive key.
- **Scrolling.** Every scrolling list or text follows a finger dragged on it, wherever the finger lands in it, and glides on after a flick. A drag that scrolls never presses what it started on.
- **Hold to explain.** Holding a finger on anything with a hover explanation shows it above the finger, and lifting then does not press it. Works on switched-off keys too (their explanation says why). The gauges along the top aren't buttons, so a tap is enough. The explanation stays long enough to read; the next touch, click or key clears it, and so does switching to another program.
- **Dialogs with only a key for something** get a button: a directive gets **Decide later**. The story pages drop their line of key names; Back, Next and Skip are already there.
- **Map seed.** Godot can open an on-screen keyboard on Android, iOS and the Web only, so tapping the seed opens a small number pad (digits, delete, random, done).
- **After a finger lifts,** nothing stays drawn as hovered.

## Wording

Text that names a mouse action or a key carries both versions in place: `{click|tap}`, `{ (or press [b]1[/b])|}`. One helper picks the side. A test reads every such text and fails if the touch side still names a key or a click.

## Windows details

- Godot already ignores the left-click Windows makes from a touch. Windows also turns press-and-hold into a right click, which would cancel an order as a hold ends. While a finger is down, and for 0.4 s after, mouse events that Godot did not make itself are ignored.
- Windows also puts its pointer where the finger was, and reports it there again up to a second later. A mouse counts as used only once it has left that spot.
- Godot's own touch scrolling only works where it reports a touch screen, which it never does on Windows, so the game scrolls its lists itself. Texts that scroll on their own already work.

## Goals

1. Field training, a skirmish and a campaign mission can be played start to finish with touch events alone.
2. No order is given by a single tap on the map, by a drag, or by a pinch.
3. No text on screen names a key or a click while touch controls are on.
4. Nothing a player must press is smaller than 44 units while they are on.
5. The mouse-and-keyboard playtest passes unchanged.

## Non-goals

- Phone or tablet apps, small-screen layouts, controllers.
- Gameplay, balance, saves: none of them change. The new setting is one more value in the settings file.
- Handwriting, pen gestures: a pen already works as a mouse.
- A version bump or a release.

## Anti-goals (failure even if everything technically works)

- Fighting the map: a pan that starts a build, a pinch that selects, a tap that needs three tries.
- A console that changes size while someone is using it.
- Touch rules that leak into mouse play.

## How it is checked

- **Unit tests** for the gesture reader, the order facts, the wording and the setting.
- **A touch playtest** that plays the title screen, field training, the first mission and a whole recruit skirmish with touch events only, the last two from the first turn to the result, and checks sizes, overlaps and wording on each screen, at 16:9 and 3:2. It runs with the other tests on every push, and on Windows x64 and ARM64 in the release checks.
- **Real Windows touches:** Windows injects touches at the system level, which exercises the path from Windows to Godot that simulated events skip. This runs on x64 on every push. GitHub's ARM64 machines stay at Windows' first-run screen, where no window gets touch messages, so on ARM64 that path is untested.
- **Not covered:** a person's finger on a real screen. Someone should try that before a release.

## Left to the builder

Class and file names, the number pad's layout, the glide's feel, where exactly the log sits, and the wording of each line within the rules above.

## Settled while building

Calls made while the plan was carried out. The owner can overrule any of these too.

**Fingers**
- The console changes size only once every finger is off the screen, so no key moves from under one.
- Another program coming to the front ends the gesture under way, because Windows doesn't report the fingers lifting there.
- Two quick taps on a hex give the order without a pause between them.
- A finger catches a gliding map or list above 100 units a second. Slower than that it looks at rest, and the tap counts.
- No flick counts as faster than 4000 units a second, which glides 800 units. After a frame that hung, a whole flick arrives in one instant, and the map would otherwise shoot off to its edge.
- A mouse moved less than 12 units from where the finger last was goes unnoticed until it moves on.
- A key held with a second finger is pressed, not explained: Godot makes a mouse of the first finger only.

**Explanations**
- They stay 2 to 9 seconds after the finger lifts, by length.
- A very slow tap on a key that has an explanation explains it instead of pressing it. A key without one is still pressed.

**The console**
- Keys are at least 44 units wide as well as tall. That is about 5 mm on an upright 13-inch tablet and 6 mm on a 10.5-inch one; larger keys would not fit a view 900 units high.
- Cancel on a selected squadron lets go of the squadron as well as its orders.
- In Settings the rows stand two abreast at touch size.
- During field training the message log and the player aid are put away where the training panel would cover them.
- The zoom keys don't repeat while held, because a hold explains them.
- Air Strike with a single target in range fires at one tap of its key, as it does at one click.
- The number pad takes no typing. Clicking the seed with the mouse does.
- Follow the action moves the camera back after a raid even if a finger moved the map, as it does with the mouse.

**Changes the mouse gets too**
- The outline shown when placing a radar allows for fog and blackouts, as the radar does.
- The player aid stops clicks, the wheel and drags that start on it. They reached the map hidden under it.
- Demolishing a site ends the order it was chosen for.
- The campaign's mission list scrolls once it is taller than the screen, and opens at the next mission to play. With a saved game the title moves up and closer together.

**Left as it is**
- A dialog or a hint that is already open when touch controls turn on keeps its mouse wording, and a directive then has no Decide later key; a tap outside it still closes it.
- A hold that slides onto a panel and lifts there aims at the hex hidden under the panel. No order is given.
- Turning touch controls off in the middle of an order leaves the aimed hex outlined until the next order.
- Late in a game the threats panel overlaps the info panel by up to 100 units, and intercept captions cover part of the player aid. Both are the same in 1.5.
- How a flick slows down is written twice, for the map and for lists.
