*Version 1.5 gives the game a new look, the Command Table: a serious board war game laid out on a command table. It also moves to Godot 4.8.*

**Isles of Resistance** is a turn-based air defense game on a hex map. Defend an island against an adaptive AI air and missile campaign: place guns, radars and missile batteries, fly squadrons, ration interceptors and make hard calls. Play the **Campaign** in the Taiwan Strait, or the open **Skirmish** sandbox in a fictional archipelago.

## Download

| Your PC | Installer (recommended) | No-install zip |
|---|---|---|
| **Windows 10 or 11, Intel or AMD** (most PCs) | **[IslesOfResistance-Setup-x64.exe](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/download/v{VERSION}/IslesOfResistance-Setup-x64.exe)** | [IslesOfResistance-Windows-x64.zip](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/download/v{VERSION}/IslesOfResistance-Windows-x64.zip) |
| **Windows on ARM** (Snapdragon-powered laptops and tablets, such as many Copilot+ PCs) | **[IslesOfResistance-Setup-ARM64.exe](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/download/v{VERSION}/IslesOfResistance-Setup-ARM64.exe)** | [IslesOfResistance-Windows-ARM64.zip](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/download/v{VERSION}/IslesOfResistance-Windows-ARM64.zip) |

**Which one do I need?** Open **Settings → System → About** and look at **System type**. *x64-based processor* means x64; *ARM-based processor* means ARM64.

- **The installer** sets the game up for your account only, so no administrator prompt appears. It adds Start menu and desktop shortcuts. Uninstall it from **Settings → Apps**.
- **The zip** needs no installation: extract it anywhere and run `IslesOfResistance.exe`.
- **"Windows protected your PC"?** The game isn't code-signed yet, so SmartScreen warns about new downloads. Click **More info → Run anyway**. You can compare each file against `SHA256SUMS.txt` with `Get-FileHash <file>` in PowerShell.
- **Saves, campaign progress, Hall of Fame and settings** are kept in `%APPDATA%\Isles of Resistance` and survive updates. To update, run the newer installer over the old one.

**Requirements:** 64-bit Windows 10 or 11, and a graphics card with OpenGL 3.3 or Direct3D 11. The game falls back to Direct3D 11 automatically when OpenGL isn't available, as on many ARM laptops. About 150 MB of free disk space.

## What's new in 1.5

- **A relief board of the strait.** The map is printed in muted inks on a layered board: shelves and soundings in the sea, raised hills and mountains, and map symbols for forests, villages, towns, roads and landmarks. Names are printed on the board and stay readable at night.
- **Pieces you can read from across the room.** Every site is a laminated counter. Its colour says military (cobalt), civil (bone), the capital (gold) or the foundry (magenta), its glyph says what it does, and its numbers band gives its strength and its reach or yield, the same figures as its panel. Your units are cobalt discs and hostile aircraft and ships red diamonds, their glyphs turned to their heading. Health shows as pips, a site's state as a small amber chit, and a destroyed site flips to its grey back.
- **One glyph for each kind of thing,** the same on the board, the build keys, the panels, the recognition cards and the player aid.
- **The fighting as light.** Your shots and trails are drawn in the spectrum of a silicon wafer, the enemy's in red, with a white circled cross where an aircraft came down. Weather is laid over the board as printed acetate, and the fog of war as smoked glass.
- **A console, documents and a player aid.** The interface is a console of machined metal modules, keycaps, readouts and lamps. Story pages and the Intel Archive are printed on paper, and briefings and decisions carry a letterhead naming the sender. A printed player aid explains the pieces and marks; it shows itself on Recruit and in the first mission, and the **AID** key brings it back.
- **A new title screen:** a silicon wafer setting over the strait at dusk. The game's icon and the installer use the wafer too.
- **Readable everywhere.** Every text style is checked for contrast against its panel, warnings included, and the map's names keep theirs at night.
- **Your own art is now reference pictures:** a photograph of the selected site, a recognition drawing on the card of an inspected aircraft or ship, glyphs for the pieces, portraits, the title picture and mission pictures. The game draws the board and every piece itself, so terrain tiles, the sea texture, ground marks, effect strips and pictures drawn on the map are no longer used, and art made for 1.4 needs remaking. The [art guide](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/ART_GUIDE.md) lists every picture.
- **Godot 4.8.** The game now runs on Godot 4.8, which is still maintained, so engine fixes reach the game again. The downloads are 1 to 4 MB larger.

Saves, campaign progress, the Hall of Fame and settings from 1.4 carry over unchanged, and those from 1.3 are converted on first launch as before.

## What's in the game

- **Two ways to play.** The Campaign teaches the game across six scripted missions, with a prologue and an epilogue about the people living through it. Skirmish opens everything at once on a new archipelago every time.
- **Adaptive enemy.** The attacker has its own fog of war, routes around your known defenses, and rebuilds each raid to counter your favorite weapons.
- **A war that escalates.** Gray zone, quarantine, blockade, missile strikes and assault. Each rung changes what the enemy sends and what it will hit, from decoy swarms and loitering munitions to ballistic salvos and landing groups.
- **Pressure off the battlefield.** An interceptor stockpile every missile shot draws down, a gas reserve that drains under blockade, undersea cables whose loss blinds your intelligence, and situations with real trade-offs.
- **Polish.** Skippable battle animations, procedural music and sound, autosave, a briefing for every mission, and a Hall of Fame for Skirmish.

Full details are in the [README](https://github.com/JonathanJiWu/Isles-of-Resistance#readme). The research behind both modes is in [docs/RESEARCH.md](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/RESEARCH.md), and Skirmish's world bible is in [docs/WORLD.md](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/WORLD.md).

Built with [Godot Engine](https://godotengine.org) 4.8. Third-party licenses are in `THIRD-PARTY-NOTICES.txt` next to the game.
