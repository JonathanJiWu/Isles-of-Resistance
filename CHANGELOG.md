# Changelog

What changed in each release of Isles of Resistance. The [release pages](https://github.com/JonathanJiWu/Isles-of-Resistance/releases) have the downloads and the full notes.

## Unreleased

### Touch screens
- The whole game can be played by touch, on a Windows tablet or a 2-in-1 laptop with no keyboard attached. Drag to move the map, pinch to zoom, and hold a finger on anything to see what hovering shows.
- By touch an order takes two taps: the first shows its reach on the map and, on a new order bar, what it would do or why it can't be given; the second does it. The bar also has Keep building and Cancel.
- Touch controls turn on the first time the screen is touched: larger keys, keys on the map for zoom, the capital and the next unit, lists and texts that scroll by finger, a number pad for the map seed, and texts that say "tap" instead of naming keys. **Settings → Touch controls** can force them on or off. Playing with mouse and keyboard hasn't changed.

### Fixed
- On a 16:9 screen the campaign's mission list outgrew the screen as missions were won: after five of them the last mission's Play key was almost out of view. The list now scrolls, and opens at the next mission to play.
- On a 16:9 screen the title's Quit key ran off the bottom when there was a saved game.
- Demolishing a site while choosing where to move it, or what it should strike, left that order open: clicks on the map did nothing until it was cancelled.
- On a 16:9 screen the message log covered the bottom of the Intel Archive key.
- Clicking the player aid selected, or built on, the hex hidden under it.
- The outline shown when placing a radar ignored fog and blackouts, and promised a hex more than the radar then saw.

## 1.5.0 (2026-12-24)

### The look
- A new look, the Command Table: a serious board war game laid out on a command table. The map is a relief board printed in muted inks, with shelves and soundings in the sea, raised hills and mountains, and map symbols for forests, towns and landmarks. Sites are laminated counters, and units, aircraft and ships are tokens, each printed with one glyph for its kind; the build keys, panels, recognition cards and player aid use the same glyphs. Health shows as pips, a site's state as a small chit, and a destroyed site flips to its grey back.
- The fighting is drawn as projected light over the board: your shots and trails in the spectrum of a silicon wafer, the enemy's in red. Weather is laid over the board as printed acetate, and the fog of war as smoked glass.
- The interface is a console of machined metal modules, keycaps, readouts and lamps. Story pages and the Intel Archive are printed paper, briefings and directives carry a letterhead naming the sender, and a printed player aid explains the pieces and marks (shown on Recruit and in the first mission, and on the AID key).
- The title screen shows a silicon wafer setting over the strait at dusk. The game's icon and the installer's artwork use the wafer too.
- Your own art now means reference pictures: a photograph of the selected site, a recognition drawing on the card of an inspected aircraft or ship, glyphs for the pieces, portraits, the title picture and mission pictures (142 slots; see the [art guide](docs/ART_GUIDE.md)). Terrain tiles, the sea texture, ground marks, effect strips, the logo and pictures of sites, aircraft and ships drawn on the map are no longer used, so art made for them needs remaking: a structure picture is now a photograph shown in a panel, and an aircraft or ship picture a drawing on a card.

### Engine
- The game now runs on Godot 4.8. The 4.4 series it was built on is no longer maintained, so engine fixes now reach the game again. The Windows packages are 1 to 4 MB larger.
- Godot 4.8's own Alt + Enter fullscreen shortcut is switched off, so it can't toggle twice alongside the game's (which also handles F11 and remembers the choice).
- Menus and dialogs take Tab and the arrow keys before Godot's own focus handling, which in 4.8 would otherwise move the focus to a control behind an open dialog.
- The Windows build lets Godot write the game's icon and version details into the executable and checks the result; Node.js is no longer needed to build.

## 1.4.0 (2026-12-23)

### Safety and reliability
- Saves, settings, campaign progress and the Hall of Fame are now stored as plain data that can't construct objects or run code, and every value is checked before use. A doctored save or settings file passed around online could previously run code or load files through the game. Progress from 1.3.1 and earlier carries over.
- Files are written crash-safely (written, read back, then swapped in, with a backup kept), so closing the game or losing power mid-save no longer risks losing a save.
- A damaged save no longer opens a broken game: the title screen says it can't be read, and a new game replaces it.
- Images in your own art folder are size-checked before they're decoded, and `art.json` values of the wrong type are ignored.
- Quitting while the music is still being composed on first launch now closes at once (it could take over ten seconds), and the music files are checked when loaded.
- Debrief links open only `https://` pages.
- A save interrupted twice in a row (two crashes) keeps the newer copy as its backup instead of losing it.
- Quitting no longer leaves audio objects behind (a warning in the engine's log).

### Fixed
- Mission 6 could become unwinnable, or never end, when an earlier raid had destroyed a city its landing groups sail for. Landings now head for another surviving city, and the goal counts the groups that actually sailed.
- A double press of Space at the start of a turn could skip the next turn on slower PCs.
- Pressing Space to close a raid alert or hint ended the turn; it now closes what's on screen first.
- Alt + Enter and other key combinations no longer trigger hotkeys.
- Some Intel Archive entries (briefings and perspectives) could never be opened.
- A double-click on Demolish armed and confirmed it in one go.
- Volume changes made with the mouse wheel weren't saved.
- Relocated sites slide into place, sinking landing groups fade out, a destroyed site's name disappears with it, and a music track can no longer go missing for a session.

### Added
- The title screen and every menu and dialog work from the keyboard: <kbd>Tab</kbd> or the arrow keys to move, <kbd>Enter</kbd> to press, <kbd>Esc</kbd> to close, with a clear focus ring. A dialog that opens by itself waits for <kbd>Tab</kbd> or an arrow key, so pressing <kbd>Space</kbd> to skip a raid never chooses anything in it.
- **Reduce flashing** setting: no explosion flashes or lightning, and hits tint gently instead of flashing.
- <kbd>F11</kbd> or <kbd>Alt</kbd> + <kbd>Enter</kbd> toggle fullscreen anywhere.
- Messages stay on screen long enough to read, unaffordable structures are dimmed, and missed bonus goals are marked.

### Build and release
- Every release is installed, played with the scripted mouse-and-keyboard playtest, and uninstalled on Windows x64 and ARM64 before it's published, and the Godot engine and export templates are checked against their published checksums.
- Code signing is ready to switch on: the build signs the game and installers with whatever signing command is configured (see the developer guide).
- GitHub Actions are pinned to exact commits, with monthly Dependabot updates.
- The license notices now include Mesa, which Godot's Windows builds contain.
- The uninstaller's option to delete saved data now says it deletes your own art too.

## 1.3.1 (2026-12-16)
- Names on the map stay readable: neighbouring names no longer run into each other, and a shop sign that would cover a name is left out.

## 1.3.0 (2026-12-16)
- **Prologue: Before Dawn.** Six invented people live through the war's first hour, before Mission 1.
- **Calls from the cities.** The first time a city is hit in a mission, someone who lives there comes on the radio (at most twice a mission).
- **Notes from home** in every debrief, depending on how the mission went, and an **Epilogue: Forty Days** after the last mission.
- New radio calls and news lines about life on the island.
- The prologue and epilogue pictures can be replaced with your own art.
- Fixed: the battle screen uses the game's own font and style throughout; campaign raid alerts name the mission.

## 1.2.0 (2026-12-09)
- **Campaign: Defend Taiwan.** Six short missions on a hand-built map of Taiwan that teach the game one system at a time, with briefings, hints, radio calls and debriefs with up to three stars.
- Real places and weapon types, invented people; each debrief ends with sourced notes labeled Fact, Assessment or Contested.
- The 1.1 sandbox becomes **Skirmish**.
- **Your own art:** any picture in the game can be replaced by an image file (<kbd>F6</kbd> reloads them).
- Smoother play: Space skips a raid or ends the turn, turn banners sum up each raid, the camera follows the action, and screen shake can be turned down.

## 1.1.0 (2026-11-20)
- **A war that escalates** through five rungs, from gray zone to assault, each changing what the enemy sends.
- Pressure off the battlefield: an interceptor stockpile, a gas reserve, undersea cables and situations with trade-offs.
- New tools (shoot-and-scoot launchers, EW stations, drone boats and more) and new enemy aircraft.
- A living archipelago, **Field Training**, and much faster map drawing.
- Saves from 1.0 can't be continued; the Hall of Fame and settings carry over.

## 1.0.0 (2026-11-17)
- First release: a turn-based air defense campaign on a generated hex archipelago against an adaptive AI, with four acts, political directives, research, cyber ops, procedural music, four difficulty levels, autosave and a Hall of Fame. Windows x64 and ARM64 installers and zips.
