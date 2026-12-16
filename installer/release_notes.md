*Version 1.3.1 keeps the names on the map readable. Version 1.3 added the civilian side of the campaign: six people who live through the war you are fighting, from its first hour to forty days on.*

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

## What's new in 1.3.1

- **Names on the map stay readable.** Names of neighboring places no longer run into each other: on the campaign map, Keelung and the North-east Cable Landing used to read "KeNorth-east Cable Landing". A shop sign that would cover a name is left out, and names are drawn above the buildings, so Taipei and Taoyuan show in full. The same goes for Skirmish maps and the title screen.

Saves, campaign progress, the Hall of Fame and settings from 1.3 and 1.2 carry over.

## What's new in 1.3

- **Prologue: Before Dawn.** Seven short pages before Mission 1 follow six people through the war's first hour, from 03:51 to 04:40: a deckhand on a Keelung night boat, a convenience store clerk asked to stay open, an overnight radio host, a breakfast shop owner whose mother calls from Fujian to say it is only an exercise, a live-in caregiver getting the woman in her care down the stairs, and a student whose brother leaves for his reserve unit. It ends in the operations center, where Mission 1 begins.
- **Calls from the cities.** The first time a city is hit in a mission, someone who lives there comes on the radio. There are at most two a mission, so they stay rare.
- **On the island.** Every debrief ends with a note from that mission's civilian, and it depends on how the mission went for them: spared, a win that still cost them something, or a loss.
- **Epilogue: Forty Days.** Win the last mission to see the same people forty days on.
- **Radio and news.** New radio calls in Missions 2 to 4, and news lines about schools, water limits, prescriptions, trains, hotlines for migrant workers, and families on both sides of the strait.
- **Invented people, real cities.** Like everyone in the campaign, these six are invented. The cities they live in are the real ones on your map, and no landmark, brand or real person is named. How they were written is in [the people at home](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/CAMPAIGN.md#the-people-at-home).
- **Your own art.** The prologue and the epilogue each have a picture you can replace, like every other image in the game. The [art guide](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/ART_GUIDE.md) has the briefs.
- **Fixed:** the battle screen's panels, buttons and text use the game's own font and style instead of the engine's plain defaults. Campaign raid alerts name the mission instead of a Skirmish chapter. When a raid's approach is unknown, the campaign's intel panel no longer suggests research that only exists in Skirmish.

Saves from 1.2 continue in 1.3: campaign progress, a mission or Skirmish game in progress, the Hall of Fame and settings all carry over. Already past Mission 1? **Prologue** on the mission list opens it, and once you have won the last mission, so does **Epilogue**. Coming from 1.1? The [1.2 release](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/tag/v1.2.0) added the campaign itself.

## What's in the game

- **Two ways to play.** The Campaign teaches the game across six scripted missions, with a prologue and an epilogue about the people living through it. Skirmish opens everything at once on a new archipelago every time.
- **Adaptive enemy.** The attacker has its own fog of war, routes around your known defenses, and rebuilds each raid to counter your favorite weapons.
- **A war that escalates.** Gray zone, quarantine, blockade, missile strikes and assault. Each rung changes what the enemy sends and what it will hit, from decoy swarms and loitering munitions to ballistic salvos and landing groups.
- **Pressure off the battlefield.** An interceptor stockpile every missile shot draws down, a gas reserve that drains under blockade, undersea cables whose loss blinds your intelligence, and situations with real trade-offs.
- **Polish.** Skippable battle animations, procedural music and sound, autosave, a briefing for every mission, and a Hall of Fame for Skirmish.

Full details are in the [README](https://github.com/JonathanJiWu/Isles-of-Resistance#readme). The research behind both modes is in [docs/RESEARCH.md](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/RESEARCH.md), and Skirmish's world bible is in [docs/WORLD.md](https://github.com/JonathanJiWu/Isles-of-Resistance/blob/v{VERSION}/docs/WORLD.md).

Built with [Godot Engine](https://godotengine.org) 4.4.1. Third-party licenses are in `THIRD-PARTY-NOTICES.txt` next to the game.
