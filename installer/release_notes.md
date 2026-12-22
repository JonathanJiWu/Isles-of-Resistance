*Version 1.4 makes saves and shared files safe, the game steadier, and every menu usable from the keyboard.*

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

## What's new in 1.4

- **Safe to share saves and art.** Saves, settings, campaign progress and the Hall of Fame are now stored as plain data that is checked before the game uses it. In 1.3.1, a doctored save or settings file passed around online could run code or load files on your PC; both ways that could happen are closed. Pictures in your art folder are size-checked before they are opened.
- **Saves that survive a crash.** Every save is written to a temporary file, checked, and only then swapped in, with the previous version kept as a backup. A damaged save now says so on the title screen instead of quietly disappearing.
- **Play from the keyboard.** The title screen and every menu and dialog work with <kbd>Tab</kbd> or the arrow keys, <kbd>Enter</kbd> and <kbd>Esc</kbd>, with a clear focus ring. <kbd>F11</kbd> or <kbd>Alt</kbd> + <kbd>Enter</kbd> switches fullscreen. <kbd>Space</kbd> closes a hint or raid alert before it ends your turn.
- **Reduce flashing.** A new setting leaves out explosion flashes and lightning, and hits tint gently instead of flashing bright.
- **Fixed:** Mission 6 could become unwinnable, or never end, when an earlier raid had destroyed a city its landing groups were sailing for. A quick double tap of <kbd>Space</kbd> could skip a turn on slower PCs. Eight Intel Archive entries could never be opened. Quitting during the very first launch froze for about 13 seconds. Demolish could be armed and confirmed by one double-click, and volume changed with the mouse wheel wasn't saved.
- **Smaller things:** messages stay on screen long enough to read, structures you can't afford are dimmed, missed bonus goals are marked, text contrast is higher, and the window can't be shrunk until panels overlap.
- **Tested on Windows.** Every release is now installed, played with a scripted mouse-and-keyboard run, and uninstalled on both Intel/AMD and ARM Windows before it is published.

Saves, campaign progress, the Hall of Fame and settings from 1.3 carry over; they are converted on first launch and the old files are left in place. If you go back to 1.3.1 later, progress made in 1.4 won't show there. Coming from 1.2? The [1.3 release](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/tag/v1.3.0) added the prologue, the calls from the cities and the epilogue.

## What's in the game

- **Two ways to play.** The Campaign teaches the game across six scripted missions, with a prologue and an epilogue about the people living through it. Skirmish opens everything at once on a new archipelago every time.
- **Adaptive enemy.** The attacker has its own fog of war, routes around your known defenses, and rebuilds each raid to counter your favorite weapons.
- **A war that escalates.** Gray zone, quarantine, blockade, missile strikes and assault. Each rung changes what the enemy sends and what it will hit, from decoy swarms and loitering munitions to ballistic salvos and landing groups.
- **Pressure off the battlefield.** An interceptor stockpile every missile shot draws down, a gas reserve that drains under blockade, undersea cables whose loss blinds your intelligence, and situations with real trade-offs.
- **Polish.** Skippable battle animations, procedural music and sound, autosave, a briefing for every mission, and a Hall of Fame for Skirmish.

Full details are in the [README](https://github.com/JonathanJiWu/Isles-of-Resistance#readme). The research behind both modes is in [docs/RESEARCH.md](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/RESEARCH.md), and Skirmish's world bible is in [docs/WORLD.md](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/WORLD.md).

Built with [Godot Engine](https://godotengine.org) 4.4.1. Third-party licenses are in `THIRD-PARTY-NOTICES.txt` next to the game.
