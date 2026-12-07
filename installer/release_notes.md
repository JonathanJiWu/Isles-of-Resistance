*Version 1.2 adds a campaign: the defense of Taiwan, in six short missions that teach the game one system at a time.*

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

## What's new in 1.2

- **Campaign: Defend Taiwan.** Six short missions tell the story of the first two weeks of a war that starts tomorrow, on a hand-built map of Taiwan with the strait and the Fujian coast to the west. Drone incursions over the north coast, a coast guard "quarantine", cut cables and a gas squeeze, a night of ballistic missiles, an amphibious crossing, and the fight to hold the island.
- **Learn as you play.** Each mission adds a few tools, threats or decisions, and the interface shows only what you have learned so far. A briefing opens every mission, hints and radio calls explain each mechanic when it first matters, and a debrief awards up to three stars. Missions unlock in order and can be replayed for a better result.
- **Real places, invented people.** Taiwan, the PRC and PLA, the United States and Japan appear by name, with real cities and weapon types such as Patriot, F-16V, Harpoon, H-6K and J-20. Every character is invented, and no real leader appears or real base is targeted.
- **The real world, labeled.** Each debrief ends with short notes from open sources, marked Fact, Assessment or Contested, with links. The campaign is fiction grounded in research, not a forecast. Design, sources and boundaries are in [docs/CAMPAIGN.md](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/CAMPAIGN.md).
- **Skirmish.** The full sandbox from 1.1, formerly "New Campaign", is unchanged: random archipelagos, research, cyber ops, carriers, four difficulty levels and the Hall of Fame.
- **Your own art.** Any picture in the game can be replaced by an image file, one at a time: put files in `%APPDATA%\Isles of Resistance\art` and press F6 in the game to see them. The [art guide](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/ART_GUIDE.md) lists every image with its size and a brief.
- **Smoother play.** Space or Enter skips a raid's playback or ends your turn, and a double press no longer skips a turn. Turn banners sum up each raid, the camera follows action off screen, and screen shake can be turned down or off. Moving a site leaves the enemy aiming at its old coordinates, decoys draw missiles, the intel panel tracks bonus goals, and stars earned in different runs add up. Skirmish's four difficulty levels are re-tuned around the new rules, keeping the same even ramp.
- **Fixed:** the electronic warfare site has its own building and masts instead of a bare pad.

Skirmish saves from 1.1 continue in 1.2, and your Hall of Fame and settings carry over.

## What's in the game

- **Two ways to play.** The Campaign teaches the game across six scripted missions. Skirmish opens everything at once on a new archipelago every time.
- **Adaptive enemy.** The attacker has its own fog of war, routes around your known defenses, and rebuilds each raid to counter your favorite weapons.
- **A war that escalates.** Gray zone, quarantine, blockade, missile strikes and assault. Each rung changes what the enemy sends and what it will hit, from decoy swarms and loitering munitions to ballistic salvos and landing groups.
- **Pressure off the battlefield.** An interceptor stockpile every missile shot draws down, a gas reserve that drains under blockade, undersea cables whose loss blinds your intelligence, and situations with real trade-offs.
- **Polish.** Skippable battle animations, procedural music and sound, autosave, a briefing for every mission, and a Hall of Fame for Skirmish.

Full details are in the [README](https://github.com/JonathanJiWu/Isles-of-Resistance#readme). The research behind both modes is in [docs/RESEARCH.md](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/RESEARCH.md), and Skirmish's world bible is in [docs/WORLD.md](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/WORLD.md).

Built with [Godot Engine](https://godotengine.org) 4.4.1. Third-party licenses are in `THIRD-PARTY-NOTICES.txt` next to the game.
