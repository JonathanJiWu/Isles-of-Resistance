<p align="center">
  <img src="docs/readme/banner.png" alt="Isles of Resistance: defend an island from the air, one turn at a time" width="100%">
</p>

<p align="center">
  <a href="https://github.com/JonathanJiWu/Isles-of-Resistance/releases/latest/download/IslesOfResistance-Setup-x64.exe"><img src="docs/readme/download-windows.png" alt="Download for Windows" width="300"></a>
  &nbsp;
  <a href="https://github.com/JonathanJiWu/Isles-of-Resistance/releases/latest/download/IslesOfResistance-Setup-ARM64.exe"><img src="docs/readme/download-arm.png" alt="Download for Windows on ARM" width="300"></a>
</p>

<p align="center">
  Free &nbsp;·&nbsp; Single player &nbsp;·&nbsp; Windows 10 and 11 &nbsp;·&nbsp; <a href="#mac-and-linux">Mac and Linux from source</a>
</p>

<p align="center">
  <img src="docs/readme/raid.gif" alt="Missile Night over northern Taiwan: ballistic missiles streak in and the Patriot batteries intercept them" width="100%">
</p>

## What kind of game is it?

A strategy game played in turns. An island is under attack from the air, and you are in charge of defending it.

On your turn you build guns, radars and missile batteries, send up fighters, and decide how to spend what little you have. Then you end your turn and watch the enemy's raid fly in against everything you built. The enemy learns as it goes: it remembers where it lost planes, flies around your strongest defenses, and changes each raid to beat the weapons you rely on most.

There are two ways to play: a six-mission **campaign** set in Taiwan that teaches you as you go, and an open **skirmish** mode on made-up islands.

## How it plays

<table>
<tr>
<td width="56%"><img src="docs/readme/build.png" alt="Placing a Patriot battery near Hsinchu, with the area your defenses cover outlined"></td>
<td>
<h3>1. Build</h3>
Pick a defense and place it on the map. Guns are best against planes flying low, missiles against those flying high, and radar helps everything aim. Press <kbd>V</kbd> to see what your defenses cover.
</td>
</tr>
<tr>
<td width="56%"><img src="docs/readme/raid.png" alt="A Patriot battery near Hsinchu fires at a ballistic missile, after another was intercepted over Taipei"></td>
<td>
<h3>2. Watch the raid</h3>
End your turn and the enemy flies in. Your defenses fire on their own, so you see every hit and miss. Afterwards a summary shows what you shot down and what you lost.
</td>
</tr>
<tr>
<td width="56%"><img src="docs/readme/decide.png" alt="A decision card with two options, each showing its costs"></td>
<td>
<h3>3. Make the call</h3>
Between raids, problems land on your desk: a tanker stopped at sea, an undersea cable cut, an offer to pause the fighting. Every option shows its price up front, and none of them is free.
</td>
</tr>
</table>

## Campaign: Defend Taiwan

Six short missions on a map of Taiwan, from the first drone flights over the north coast to a landing fleet crossing the strait. Each mission adds a few new things to learn, so this is the place to start.

<p align="center">
  <img src="docs/readme/campaign-map.png" alt="Mission 5 on the map of Taiwan: an alert warns of incoming aircraft as the landing groups cross the strait" width="100%">
</p>

| | Mission | What you learn |
|:-:|---|---|
| 1 | **Live Fire** | Guns and radar against drones |
| 2 | **Quarantine** | Fighter jets, and your first big decisions |
| 3 | **Cut Off** | Patriot missiles, which run out, and keeping the power on |
| 4 | **Missile Night** | Surviving missile strikes: move your launchers, build shelters and decoys |
| 5 | **The Crossing** | Scouting, and stopping the landing fleet before it reaches the beach |
| 6 | **Hold the Island** | Everything at once, plus lasers and warships |

Every mission starts with a briefing and ends with up to three stars.

### The people at home

The war also happens to people who never see your map. A short prologue follows six of them through its first hour: a deckhand on a night boat, a store clerk on the night shift, a radio host, a breakfast shop owner whose mother lives across the strait, a caregiver, and a high school student. The first time a city is hit, someone who lives there calls in. Every debrief includes a note from one of them, and winning the last mission shows where they are forty days later.

<table>
<tr>
<td width="50%"><img src="docs/readme/prologue-page.png" alt="A prologue page: 04:11 in Tainan"></td>
<td width="50%"><img src="docs/readme/debrief-card.png" alt="A mission debrief, ending with a note from home"></td>
</tr>
<tr>
<td align="center"><sub>The prologue: 04:11 in Tainan</sub></td>
<td align="center"><sub>Every debrief has a note from home</sub></td>
</tr>
</table>

**Real places, invented people.** The cities and weapons are real. Every person is made up, and no real leader appears. The campaign is fiction built on public research, not a prediction. [How it was made](docs/CAMPAIGN.md).

## Skirmish

A made-up island nation, the Republic of Tessera, makes nearly all of the world's advanced computer chips, and its powerful neighbor has just declared a "quarantine" around it. Every game is a new island chain. Hold out until every raid is beaten, or find and sink the enemy's aircraft carriers to end the war early. Along the way you research new weapons, launch cyber attacks, keep the power on and the public behind you, and choose from four difficulty levels.

<table>
<tr>
<td width="50%"><img src="docs/readme/skirmish-strike.png" alt="Hunting an enemy aircraft carrier"></td>
<td width="50%"><img src="docs/readme/skirmish-assault.png" alt="Late in the war: a raid crosses the islands, and destroyed sites have flipped to their grey backs"></td>
</tr>
<tr>
<td align="center"><sub>Hunting an enemy carrier</sub></td>
<td align="center"><sub>Late in the war: wave 8 of 10</sub></td>
</tr>
<tr>
<td width="50%"><img src="docs/readme/skirmish-research.png" alt="The research screen"></td>
<td width="50%"><img src="docs/readme/skirmish-victory.png" alt="A victory screen and its epilogue"></td>
</tr>
<tr>
<td align="center"><sub>New weapons to research</sub></td>
<td align="center"><sub>How it ends depends on what you traded to get there</sub></td>
</tr>
</table>

The world and its people are described in [docs/WORLD.md](docs/WORLD.md).

## Install

1. **Download the installer:** [Windows](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/latest/download/IslesOfResistance-Setup-x64.exe) for most PCs, or [Windows on ARM](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/latest/download/IslesOfResistance-Setup-ARM64.exe) for Snapdragon laptops and tablets. Not sure which? Open **Settings → System → About** and look at **System type**.
2. **Run it.** Windows may say it "protected your PC", because the game isn't signed yet. Click **More info**, then **Run anyway**.
3. **Play.** Start with the Campaign: it teaches you as you go.

- **Rather not install?** Every [release](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/latest) also has a zip that runs from any folder.
- **Updating** keeps your saves, campaign progress and settings. Just run the newer installer.
- **You need** 64-bit Windows 10 or 11 and about 150 MB of space. It runs on most PCs from the last ten years, including ARM laptops. You play with a mouse and keyboard; from the next version on, a touch screen will do too.

### Mac and Linux

There is no ready-made download yet, but you can play from the source: install the free [Godot engine](https://godotengine.org/download) (version 4.8 or newer), [download this project](https://github.com/JonathanJiWu/Isles-of-Resistance/archive/refs/heads/main.zip), open `project.godot` in Godot and press <kbd>F5</kbd>. More in [docs/DEVELOPING.md](docs/DEVELOPING.md#run-from-source).

## Controls

| To | Press |
|---|---|
| Select, build or give orders | Left click |
| Cancel | Right click or <kbd>Esc</kbd> |
| Move around the map | <kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd>, the arrow keys, or drag with the right mouse button |
| Zoom | Mouse wheel |
| See what your defenses cover | <kbd>V</kbd> |
| End your turn, or skip the raid | <kbd>Space</kbd> or <kbd>Enter</kbd> |
| Help, or the mission briefing | <kbd>F1</kbd> |
| Use menus without a mouse | <kbd>Tab</kbd> or the arrow keys, then <kbd>Enter</kbd> |
| Menu | <kbd>Esc</kbd> |

**On a touch screen** (from the next version on; 1.5.0 needs a mouse), the game switches to touch controls the first time you touch it:

| To | Do |
|---|---|
| Select | Tap |
| Build or give an order | Tap a hex to see what would happen there, then tap it again to do it |
| Move around the map | Drag |
| Zoom | Pinch with two fingers |
| See what something is, or what a key does | Hold a finger on it |

Every control is listed in the [game guide](docs/GAME_GUIDE.md#controls).

## Use your own art

The game draws everything itself, and you can add your own pictures: photographs of your sites, recognition drawings of the aircraft and ships, portraits of the people who call in, glyphs for the pieces, and pictures for the title and the missions. Put image files in `%APPDATA%\Isles of Resistance\art` and press <kbd>F6</kbd> in the game. The [art guide](docs/ART_GUIDE.md) lists every picture with its size and what it should show.

## More

- **[Game guide](docs/GAME_GUIDE.md):** every rule, control and difficulty level, in detail.
- **[The campaign](docs/CAMPAIGN.md):** how it was made, its sources, and the limits it keeps.
- **[The research](docs/RESEARCH.md)** behind both modes.
- **[Troubleshooting](docs/TROUBLESHOOTING.md):** if the game won't install or start, or a save won't load.
- **[Privacy](docs/PRIVACY.md):** the game is offline and collects nothing; this lists what it keeps on your PC.
- **[What's new](CHANGELOG.md)** in each version.
- **[For developers](docs/DEVELOPING.md):** running from source, tests, building and releasing.

## License

Free and open source under the [MIT License](LICENSE). The fonts are under the SIL Open Font License: Barlow and Barlow Condensed ([license](Assets/fonts/OFL-Barlow.txt)), Chakra Petch ([license](Assets/fonts/OFL.txt)) and Noto Sans Symbols 2 ([license](Assets/fonts/OFL-NotoSansSymbols2.txt)). Everything else, including the art, music and sound, is made by the game's own code.

Questions or bugs? [Open an issue](https://github.com/JonathanJiWu/Isles-of-Resistance/issues). Found a security problem? See [SECURITY.md](SECURITY.md).
