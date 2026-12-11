# Isles of Resistance

![Battle over the archipelago](docs/screenshots/battle.png)

## Download
**Play on Windows:** grab the installer for your PC from the [latest release](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/latest).

| Your PC | Installer (recommended) | No-install zip |
|---|---|---|
| **Windows 10 or 11, Intel or AMD** (most PCs) | **[IslesOfResistance-Setup-x64.exe](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/latest/download/IslesOfResistance-Setup-x64.exe)** | [IslesOfResistance-Windows-x64.zip](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/latest/download/IslesOfResistance-Windows-x64.zip) |
| **Windows on ARM** (Snapdragon-powered laptops and tablets, such as many Copilot+ PCs) | **[IslesOfResistance-Setup-ARM64.exe](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/latest/download/IslesOfResistance-Setup-ARM64.exe)** | [IslesOfResistance-Windows-ARM64.zip](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/latest/download/IslesOfResistance-Windows-ARM64.zip) |

- **Which one?** Open **Settings → System → About** and check **System type**: *x64-based processor* means x64, *ARM-based processor* means ARM64. The x64 installer warns you if it's started on an ARM PC, and the ARM64 installer refuses to install on an x64 PC.
- **The installer** sets the game up for your account only (no administrator prompt), adds Start menu and desktop shortcuts, and registers an uninstaller under **Settings → Apps**. The zip runs from any folder with no installation.
- **"Windows protected your PC"?** The builds aren't code-signed yet, so SmartScreen warns about new downloads. Click **More info → Run anyway**. Each release includes `SHA256SUMS.txt` so you can verify the files with `Get-FileHash` in PowerShell.
- **Saves, campaign progress, Hall of Fame and settings** live in `%APPDATA%\Isles of Resistance` and survive updates. To update, run the newer installer over the old one.
- **Requirements:** 64-bit Windows 10 or 11 and a GPU with OpenGL 3.3 or Direct3D 11. The game falls back to Direct3D 11 automatically when OpenGL isn't available, as on many ARM laptops.

On macOS or Linux, [run it from source](#installation--setup) with Godot.

## Overview
"Isles of Resistance" is a single-player turn-based air-defense game on a hex map. You place defenses, fly squadrons and make hard calls while an adaptive AI attacks; battles play out as real-time animations. It has two modes:
- **Campaign: Defend Taiwan.** Six short missions tell the story of the first two weeks of a war that starts tomorrow, with a prologue and an epilogue about the civilians living through it. They use real places and weapon types, and every character is invented. Each mission adds a few new tools, so it is the best place to start.
- **Skirmish.** The full sandbox in a fictional archipelago, with research, cyber operations, carriers, four difficulty levels and a Hall of Fame.

## Campaign: Defend Taiwan
The campaign is fought on a hand-built map of Taiwan, with the strait and the Fujian coast to the west. It runs from the first drone incursions over the north coast, through a coast guard "quarantine", the cutting of cables and gas, and a night of ballistic missiles, to an amphibious crossing and the fight to hold the island.

| # | Mission | You learn |
|---|---|---|
| 1 | Live Fire | 35 mm guns and radar against drones; altitude |
| 2 | Quarantine | F-16V squadrons against J-16s; your first decisions, public resolve and allied support |
| 3 | Cut Off | Patriot batteries and the interceptor stockpile; protecting the LNG power station; decoys and cruise missiles |
| 4 | Missile Night | Ballistic missiles go for every site the enemy knows: relocate launchers, build shelters and decoys, jam |
| 5 | The Crossing | Recon flights, Harpoon batteries, air strikes and strike boats against amphibious groups |
| 6 | Hold the Island | Everything at once, plus lasers, corvettes and allied convoys |

The war also happens to people who never see the map. A prologue follows six of them, all invented, through the hour before the first mission: a deckhand off Keelung, a night clerk, a radio host, a breakfast-shop owner in Tainan whose mother lives in Fujian, a caregiver and the eighty-eight-year-old she looks after, and a high school student. When a city is hit, someone who lives there calls in. Every debrief ends with a note from home, and winning the last mission opens an epilogue forty days on.

Each mission opens with a briefing (the situation, the new tools, the objectives), teaches with hints and radio calls as it goes, and ends with a debrief that awards up to three stars: one for the win and one for each bonus goal, which the intel panel tracks during play. A star stays earned once a winning run has met its goal, and each mission card lists which goals are left. The debrief closes with short notes on the real world, each labeled **Fact**, **Assessment** or **Contested** and sourced. The campaign is fiction grounded in open-source analysis, not a forecast. It stays at the level of roles and capabilities, names no real leaders and targets no real bases. Design, sources and boundaries are in **[docs/CAMPAIGN.md](docs/CAMPAIGN.md)**.

| | |
|---|---|
| ![The campaign's mission list](docs/screenshots/campaign.png) | ![A mission briefing](docs/screenshots/briefing.png) |
| ![Mission 1: the first hint over northern Taiwan](docs/screenshots/mission.png) | ![Mission 5: amphibious groups crossing the strait](docs/screenshots/crossing.png) |
| ![The prologue: 04:11 in Tainan](docs/screenshots/prologue.png) | ![A debrief: the note from home, then the real world](docs/screenshots/debrief.png) |

## Skirmish
The Celestine Commonwealth is climbing an escalation ladder, from gray-zone pressure through quarantine, blockade and missile strikes to an amphibious assault. Its raids mix reconnaissance drones, decoy swarms, loitering munitions, fighters, jammers, early-warning planes, missile bombers, cruise and ballistic missiles and stealth fighters. Build air defenses, protect the gas and the cables, ration your interceptors, run reconnaissance, research new weapons, and decide when to strike back at the carriers and landing fleets. Keep your Capital standing until every wave is repelled, or sink the whole fleet to end the war early. Between waves, the war's politics, and its emergencies, come to your desk.

### Setting
*A neon-lit, near-future ocean. The old order is buffering.*

The **Republic of Tessera** is a crowded, argumentative island democracy that makes nearly every advanced chip on Earth at Fab 18 in **Silica Point**. Across the Lantern Strait, the rising **Celestine Commonwealth** has climbed out of a century of humiliation and calls the islands a lost province awaiting "Recompletion". Its Steering Council has just declared a *Peace Enforcement Quarantine*. Far to the west, the **Hesperian Federation** has kept the peace, and its own pre-eminence, for eighty years under an *Ambiguity Doctrine*. It keeps Task Force Palisade "visible but not present", and it would quite like that chip factory relocated somewhere with its postal codes.

Everyone else is navigating the weather:
- the **Littoral Compact**, which trades with one side, drills with the other and insures everybody;
- **TLW**, whose CEO preaches the *Glass Shield* (nobody bombs the factory the whole world depends on);
- **Harmony Grid**, offering "Free 7G for the Island Province";
- **Halberd Dynamics**, selling lasers with a subscription firing key;
- the **Null Collective**, who leak everyone's secrets equally, in lowercase;
- and **Auntie Sol**, whose pirate radio show speaks for everyone nobody asked.

The setting draws on contemporary themes (contested sovereignty, maritime chokepoints, semiconductor supply chains, export controls, deterrence, cyber and information war) without retelling real events. No faction is simply good or evil. Commonwealth pilots are people with families, Hesperian officials have their own agenda, and Tesserans argue loudly with each other. The full world bible, covering factions, characters, history, hardware and tone rules, is in **[docs/WORLD.md](docs/WORLD.md)**.

## Features
- **A campaign that teaches.** Six missions on a map of Taiwan, each introducing a few tools, threats or decisions. The interface shows only what you have learned, and each mission has a briefing, scripted hints and radio calls, a debrief with stars, and sourced real-world notes. A prologue, calls from cities as they are hit, a note from home in each debrief and an epilogue follow the civilians living through it. See [Campaign](#campaign-defend-taiwan).
- **Turn-based strategy.** You and the AI alternate turns. On your turn you build, research, fly your squadrons and launch operations. In the enemy phase, aircraft fly toward their targets while your defenses fire automatically.
- **Hex-based map with meaningful terrain.** Every skirmish generates a new archipelago from a seed; the campaign uses a hand-built map of Taiwan.
  - Hills give weapons +1 range.
  - Forests camouflage structures.
  - Mountains host long-range radar and force low-flying aircraft to detour.
  - Harbors must touch the coast.
  - Corvettes and drone boats sail the open water.
- **Fog of war.** You only see what your structures and units can see. Extend it with Radar Stations, Lantern-class corvettes, once-per-turn Recon Flights, and recon research (Improved Radar, Coastwatchers, Phased Array, Satellite Uplink). Phased Array is also what reveals stealth fighters.
- **Resource management.** Supplies come from your Capital, Cities and Harbors, and research points from your Capital, Labs and the Silica Point foundry. Spend them across construction, units, repairs, research and counterattacks. Losing a city cuts your income.
- **Adaptive enemy AI.** The enemy has its own fog of war: it only knows what its aircraft have seen, plus any defense that fired at them.
  - It routes around known air defenses and remembers where it took losses.
  - It plans by warhead: a bomber's two cruise missiles count as two attacks, so a raid spreads over several targets instead of piling onto one.
  - It shifts its approach vector between waves.
  - It re-balances each wave against your favorite weapons: decoy swarms and low munitions against SAM networks, standoff missile bombers over flak belts, anti-radiation drones against radars, fighter escorts once interceptors appear.
  - Every wave comes with an HQ Intelligence report describing how the enemy is adapting.
- **An escalation ladder.** Gray Zone, Quarantine, Blockade, Strikes, Assault. Raids and your own boldest choices push pressure up; restraint and diplomacy bring it down. Each rung changes what the enemy sends and what it will hit: decoys and loitering munitions, then jammers, cruise missiles and attacks on power and ports, then ballistic salvos against known bases, and finally landing groups racing for the beaches on a clock.
- **Sustainment and uncertainty.** A national interceptor stockpile that every SAM shot draws down; an LNG reserve that drains under blockade, with rolling blackouts that darken lasers and jammers; a cable landing whose loss degrades intelligence; raid forecasts with a confidence level that widens or sharpens what you know; and shoot-and-scoot launchers that vanish from the enemy's target lists when they move: the next ballistic missile meant for one craters the empty site, and decoy sites draw missiles of their own.
- **Situations.** Thirteen dynamic dilemmas (a tanker stopped for "inspection", an anchor dragged across the cables, an enemy pilot pulled from the sea, an evacuation under fire, a typhoon, a pause offer) with explicit trade-offs in supplies, gas, morale, alliances, intelligence and escalation. Some set timed objectives.
- **Weather and seasons.** Every map has a theater and a season with its own weather: fog shortens vision, rain and haze degrade lasers, storms ground aircraft on both sides.
- **A story that plays.** A skirmish runs in four acts: *Quarantine*, *The Glass Shield*, *The Long Night* and *Terms*.
  - **Directives.** Eight political dilemmas from admirals, ministers, CEOs, hackers and back channels. Each option has explicit consequences, such as supplies, research, enemy wave strength and what the enemy knows, and each shapes the ending.
  - **Public Resolve** changes your income. **Hesperian Commitment** brings arms shipments after each repelled wave.
  - **The Glass Shield** keeps Silica Point off enemy target lists until some decision cracks it.
  - **Cyber Ops** spend research on hacks such as *Null Pointer*, *Rubber Duck*, *Merge Conflict* and *Rollback*.
  - **A live news ticker** shows Commonwealth state media, Hesperian cable news, Lumen public radio, pirate radio and advertisers telling the same war differently.
  - **Intercepted pilot chatter** plays during battles, and the **Intel Archive** collects dossiers and contradictory documents.
  - **Epilogues** depend on how the war ended and what you traded to end it.
- **Research system.** An 18-technology tree unlocks Longbow SAM Sites, Shelter Networks, Decoy Sites, Lantern-class corvettes, Missile Batteries, Lumen Lasers, Cicada EW Stations, hit-to-kill interceptors and drone boats, plus many upgrades.
- **Counterattacks.** Find the carriers hiding in the eastern sea, then hit them with Air Strikes from Airbases or Cruise Missiles from Missile Batteries. Every carrier sunk shrinks future waves. Landing groups can be hit the same way, and by drone boats from your harbors.
- **Installations you can read at a glance.** Radar dishes turn, SAM launchers sit in revetments, the airbase has a runway, hangars and a tower, harbors have cranes and ships, the power station vents steam, and damage shows as scorched, broken structures.
- **A living archipelago.** Roads and bridges, villages and rice paddies, lighthouses, wind farms, fish farms, a temple; shipping lanes whose traffic thins out as the blockade tightens; weather (rain, storms, fog banks, haze) and craters and scorch marks that build up where the war has been.
- **Field Training.** A one-minute interactive tutorial at the start of your first skirmish covers the situation, the camera, building, coverage and the objective. It can be skipped, and replayed from the main menu or Settings.
- **Real-time battle animations.** Flak bursts, SAM trails, laser beams, dogfights, falling bombs, explosions and screen shake play out during the enemy phase. Skip them at any time with <kbd>Space</kbd>, speed them up, or turn them off in Settings. The camera follows the action when it happens off-screen, a banner sums up each raid (aircraft downed, hits taken, sites lost), and screen shake can be set to Off, Gentle or Full.
- **Neon night look.** Night-graded terrain, glowing coastlines, flickering city signage, searchlights over Lumen and Silica Point, and blinking navigation lights.
- **Grounded in research.** Forces, escalation and pressures are modeled on open-source analysis of the Taiwan Strait at the level of roles and capabilities: by name in the campaign, fictionalized in Skirmish. See [docs/RESEARCH.md](docs/RESEARCH.md) and the force audit in [docs/ROSTER_AUDIT.md](docs/ROSTER_AUDIT.md).
- **Polish.** Animated title screen, four skirmish difficulty levels with an even ramp, autosave and Continue, a Hall of Fame, tutorial hints, an in-game How to Play guide, and settings for audio, animation speed, camera follow, screen shake and display.
- **Music and sound.** Three procedurally composed music cues (title theme, a calm planning track and a driving battle track that crossfades in during the enemy phase) plus synthesized sound effects. The music is rendered on background threads on first launch and cached.
- **No external assets.** All art is procedural vector drawing and every sound is synthesized in code. The only bundled asset is the [Chakra Petch](https://fonts.google.com/specimen/Chakra+Petch) font (SIL OFL).

| | |
|---|---|
| ![Title screen](docs/screenshots/menu.png) | ![A directive](docs/screenshots/directive.png) |
| ![A situation lands on the desk](docs/screenshots/situation.png) | ![Ballistic missiles inbound while a landing group sails](docs/screenshots/assault.png) |
| ![Intel Archive](docs/screenshots/intel.png) | ![Epilogue](docs/screenshots/epilogue.png) |
| ![Research tree](docs/screenshots/research.png) | ![Carrier strike](docs/screenshots/strike.png) |

## How to Play
New to the game? Start with the **Campaign**: it introduces the steps below one mission at a time. They describe a skirmish, where everything is available from the start (in the campaign, structures and weapons use their real-world names).

1. **Build.** Pick a structure in the **CONSTRUCT** panel (or press <kbd>1</kbd>–<kbd>0</kbd> and <kbd>-</kbd>) and click a hex. Hover a button to see its stats, and hold <kbd>Shift</kbd> to place several.
2. **Mind the altitude, and the price.** Flak shreds *low* flyers (loitering munitions, helicopters, cruise missiles) but barely scratches *high* aircraft. SAM Sites are the opposite, but every shot spends an interceptor, and decoys are built to make you waste them. Lasers burn drones, decoys and cruise missiles at any height, and EW Stations jam drones; both work at short range. Radar coverage adds accuracy to every weapon firing into it.
3. **Research** (<kbd>R</kbd>). Guided Missiles (SAM Sites) is a strong first pick.
4. **Read the intel.** Red dashed lines show where spotted aircraft are heading. The HQ Intelligence panel tells you how the enemy is adapting.
5. **Fly interceptors.** Airbases train squadrons. Move them next to an enemy and attack, or leave them idle to patrol. Idle squadrons engage anything that comes within 2 hexes.
6. **Strike back.** Fly a Recon Flight over the eastern sea, then hit spotted carriers, and later landing groups, from an Airbase (range 10) or a Missile Battery (range 12).
7. **Keep the island running.** Watch the interceptor stock and the escalation chip at the top, and the forecast, objectives, gas and comms in the intel panel. Move SAM sites and launchers the enemy has spotted (a moved site sits out the next raid; a missile battery fires once a turn, so fire first, then move), protect the power station and cable landing, and rebuild them if they fall.
8. **Decide.** Answer directives and situations when they arrive. Check the ticker, the intercepts and the Intel Archive (<kbd>I</kbd>), and use Cyber Ops (<kbd>O</kbd>) when research allows.
9. Press <kbd>Space</kbd> or <kbd>Enter</kbd> to end your turn.

**Win** by surviving every wave (and seeing off any landing fleet at sea) or by sinking every carrier. **Lose** if your Capital falls.

### Difficulty
Skirmish has four levels. Campaign missions have fixed, hand-tuned difficulty.

| Level | Waves | Carriers | Starting supplies | Notes |
|---|---|---|---|---|
| Recruit | 8 | 2 | 150 | Light raids. Recommended for your first skirmish. |
| Regular | 10 | 2 | 130 | A fair fight once you know your flak from your SAMs. |
| Veteran | 10 | 2 | 100 | Heavier waves that punish one-dimensional defenses. |
| Commander | 12 | 3 | 100 | The enemy commits everything, and two landing fleets sail at Assault. Score x1.5. |

Every wave is larger than the last, and new weapons arrive with the escalation ladder (decoys and loitering munitions at Quarantine, jammers and cruise missiles at Blockade, ballistic salvos at Strikes, landing groups at Assault), phased in over several waves rather than all at once. Escalation climbs faster on harder levels, and the interceptor stockpile starts smaller. The levels were tuned with simulated games so each one is a similar step up from the previous one (`tests/run_tests.gd -- --balance` prints the numbers).

### Controls
| Action | Input |
|---|---|
| Select / build / order | Left click |
| Keep building | <kbd>Shift</kbd> + click |
| Cancel | Right click or <kbd>Esc</kbd> |
| Pan | <kbd>W</kbd><kbd>A</kbd><kbd>S</kbd><kbd>D</kbd>, arrow keys, right/middle drag |
| Zoom | Mouse wheel, <kbd>Q</kbd>/<kbd>E</kbd> |
| Quick build | <kbd>1</kbd>–<kbd>0</kbd>, <kbd>-</kbd> |
| Research tree (Skirmish) | <kbd>R</kbd> |
| Intel Archive (Skirmish) | <kbd>I</kbd> |
| Cyber Ops (Skirmish) | <kbd>O</kbd> |
| How to Play (Skirmish) / mission briefing (Campaign) | <kbd>F1</kbd> |
| Defense coverage overlay | <kbd>V</kbd> |
| Next ready unit | <kbd>Tab</kbd> |
| Center on Capital | <kbd>H</kbd> |
| Toggle grid | <kbd>G</kbd> |
| End turn / skip animations / continue a radio call | <kbd>Space</kbd> or <kbd>Enter</kbd> |
| Prologue and epilogue: next page / back | <kbd>→</kbd>, <kbd>Space</kbd> or <kbd>Enter</kbd> / <kbd>←</kbd> |
| Menu | <kbd>Esc</kbd> |

## Technology Stack
- **Engine:** [Godot 4.4](https://godotengine.org/) (GL Compatibility renderer, so it runs on modest GPUs and can export to the web)
- **Language:** GDScript
- **Game logic:** a deterministic, engine-independent simulation (`Scripts/core`) that emits event streams for the view layer to animate
- **Persistence:** local saves, settings and high scores in Godot's `user://` directory
- **Testing:** a headless GDScript test suite with simulated full games and bot-played missions, plus a rendered mouse-and-keyboard playtest that also drives the campaign screens (`tests/`)
- **CI/CD:** GitHub Actions runs the test suite on every push (`.github/workflows/tests.yml`). A new version on `main` (or a pushed version tag) runs the tests again, builds the Windows x64 and ARM64 installers, plays the exported game, and publishes a GitHub release (`.github/workflows/release.yml`)
- **Packaging:** Godot export presets for Windows x64 and ARM64 (`export_presets.cfg`), NSIS installers, and a build script that runs on Linux, macOS or Windows (`installer/`)
- **Art:** everything is drawn in code, and any picture can be replaced by an image file, slot by slot (see [Artwork](#artwork))

The `backend/` folder holds the original C++ server skeleton (WebSocket/REST/SQLite plan) from before the project switched to Godot. The game does not use it; it is kept as a starting point for future online features.

## Installation & Setup
To just play on Windows, use the [installers above](#download). To run or modify the game from source:

### Prerequisites
- [Godot Engine 4.4 or newer](https://godotengine.org/download) (the standard build, not .NET)
- Git

### Clone the Repository
```sh
$ git clone https://github.com/JonathanJiWu/isles-of-resistance.git
$ cd isles-of-resistance
```

### Run the Game
Open the project in the Godot editor (**Import → `project.godot`**) and press <kbd>F5</kbd>, or run it directly:
```sh
$ godot --path .
```
The first launch imports assets, which takes a few seconds.

### Run the Tests
```sh
$ godot --headless --path . --import                   # first time only
$ godot --headless --path . -s tests/check_scripts.gd  # compile every script
$ godot --headless --path . -s tests/run_tests.gd      # unit tests + simulated games
$ godot --headless --path . -s tests/run_tests.gd -- --balance   # adds a skirmish balance report
$ godot --headless --path . -s tests/run_tests.gd -- --missions  # adds a campaign mission report
```
Three more scripts drive the real, rendered game (they need a display, e.g. `xvfb-run` on a server):
```sh
$ godot --path . -s tests/input_playtest.gd -- --sandbox                # plays the game with real mouse/keyboard events
$ godot --path . -s tests/art_test.gd -- --sandbox                      # installs test images and checks the game shows them
$ godot --path . -s tests/screenshots.gd -- --sandbox <output_dir>     # captures screenshots of the main screens
```
`--sandbox` keeps these runs away from your real save, settings, campaign progress and Hall of Fame.

## Building & Releasing
### Windows installers
`export_presets.cfg` defines two presets, **Windows x64** and **Windows ARM64**. `installer/build_windows.sh` builds everything a release needs into `dist/`:

| File | What it is |
|---|---|
| `IslesOfResistance-Setup-x64.exe` | NSIS installer for Intel/AMD 64-bit Windows |
| `IslesOfResistance-Setup-ARM64.exe` | NSIS installer for Windows on ARM |
| `IslesOfResistance-Windows-x64.zip`, `IslesOfResistance-Windows-ARM64.zip` | no-install zips |
| `SHA256SUMS.txt` | checksums of all of the above |

```sh
$ GODOT=/path/to/godot installer/build_windows.sh          # version from project.godot
```
It needs Godot 4.4.1 with its export templates (**Editor → Manage Export Templates**), [NSIS 3](https://nsis.sourceforge.io/) (`makensis`; `apt install nsis` or `brew install makensis`), Node.js 18+, `zip` and Python 3. The script:
- exports both architectures (game executable plus `.pck`);
- stamps the game icon and version information into each executable with [resedit](https://github.com/jet2jet/resedit-js), which is pure JavaScript, so Wine and rcedit aren't needed;
- writes `THIRD-PARTY-NOTICES.txt` (Godot's license and components, and the font license);
- builds the installers and zips.

The installer's artwork (`installer/windows/icon.ico`, `welcome.bmp`, `header.bmp`) is generated from `icon.svg` by `installer/windows/make_assets.py`.

### Publishing a release
Set `application/config/version` in `project.godot` and get the change onto `main`, by pushing or by merging a pull request. The **Release** workflow sees a version with no tag yet, tags that commit (`v1.0.1` for version 1.0.1) and publishes it. Pushes to `main` that leave the version alone publish nothing, so bump the version only when you mean to ship.

You can also push a matching tag yourself:
```sh
$ git tag v1.0.1
$ git push origin v1.0.1
```
Or open **Actions → Release → Run workflow**, pick the branch and enter the tag name; the tag is created at that commit. Each way, the **Release** workflow runs the test suite, builds both architectures, plays the exported game with the mouse-and-keyboard playtest, and publishes the GitHub release with every file attached. If a build fails after the tag was made, use **Re-run failed jobs** on that run, or run the workflow by hand with the same tag. File names stay the same from release to release, so the download links at the top of this README always point to the newest version.

### Other platforms
Add presets for macOS, Linux or Web under **Project → Export**. For example:
```sh
$ godot --headless --path . --export-release "Linux" builds/IslesOfResistance.x86_64
```
The Web export is a static site that any static host can serve, such as AWS S3 + CloudFront.

## Artwork
Everything on screen is drawn in code, and any picture can be replaced by an image file, one slot at a time: put `structures/radar.png` into an art folder (on Windows `%APPDATA%\Isles of Resistance\art\`) and press <kbd>F6</kbd> in the game. Whatever has no file keeps its procedural drawing.

- **[docs/ART_GUIDE.md](docs/ART_GUIDE.md)** sets out the requirements (scale, camera, light, palette, naming, content rules, what the game draws on top) and the workflow, including image generators, a review checklist and a production plan.
- **[docs/art/SLOTS.md](docs/art/SLOTS.md)** lists all 158 slots with their file names, sizes, anchors, briefs and ready-made prompts; **[docs/art/slots.csv](docs/art/slots.csv)** is the same as a production tracker.
- **The art kit** renders a template and a reference image for every slot, checks deliveries and shows new art next to the old. Every CI run also uploads the rendered kit as the `art-kit` artifact.

```sh
$ godot --path . -s tools/art_kit.gd -- --render                   # templates, references, contact sheets (needs a display)
$ godot --headless --path . -s tools/art_kit.gd -- --check=<folder>  # check a delivery
$ godot --path . -s tools/art_kit.gd -- --compare=<folder>         # procedural and new art side by side
```

## Project Structure
```
Scenes/             Main.tscn (title screen) and Game.tscn
Scripts/
  core/             Defs (game data), Hex math, Pathfinder, MapGen and EnvGen (islands, towns, roads
                    and scenery), GameState (rules), EnemyAI, Lore (narrative content), Situations,
                    Campaign (the story engine: acts, directives, standings, broadcasts, endings),
                    Missions + MissionRules (the Defend Taiwan campaign), TaiwanMap, RealNames
  view/             MapView, FogView, entity nodes, Installations (the structures' drawings), Effects
                    (particles/projectiles), weather, shipping and battle-scar layers, CameraRig,
                    CanvasBatcher (batched static drawing), Icons (vector art),
                    Art + ArtSlots (plug-in image files that replace the vector art, slot by slot)
  ui/               HUD, research tree, directives, cyber ops, intel archive, campaign, briefing and
                    debrief panels, the prologue and epilogue pages, Field Training, settings, pause
                    and game-over panels, modals, MainMenu, theme
  autoload/         Settings, Audio (sound effects & music playback), MusicSynth (procedural composer),
                    Session (saves, high scores, campaign progress, stories read), Transition
  Game.gd           scene controller: input modes and battle playback
Shaders/            animated ocean
docs/CAMPAIGN.md    the Defend Taiwan campaign: design, learning curve, the people at home, sources,
                    boundaries
docs/WORLD.md       Skirmish world bible: setting, factions, characters, tone rules
docs/RESEARCH.md    the open-source research behind both modes; docs/research/ has the notes
docs/ROSTER_AUDIT.md the game's forces checked against that research, and what changed because of it
docs/ART_GUIDE.md   art requirements and workflow; docs/art/ has every slot's spec and prompts
Assets/art/         shipped plug-in art (empty until art is approved)
tools/art_kit.gd    art kit: templates, references, checker, comparison sheets, slot docs
Assets/fonts/       Chakra Petch (SIL Open Font License)
tests/              headless tests, test bot, rendered playtest and art test, screenshot automation
installer/          Windows packaging: build script, NSIS installer, icon/version stamping, release notes
export_presets.cfg  Windows x64 and ARM64 export presets
backend/            legacy C++ server skeleton (unused by the game)
```

## Contributing
1. Fork the repository.
2. Create a new branch (`git checkout -b feature-branch`).
3. Commit your changes (`git commit -m 'Add new feature'`).
4. Push to the branch (`git push origin feature-branch`).
5. Open a Pull Request.

Please run the test suite before opening a pull request.

## License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details. The Chakra Petch font is licensed under the SIL Open Font License; see [Assets/fonts/OFL.txt](Assets/fonts/OFL.txt).

## Contact
For any inquiries, reach out via email or open an issue on GitHub.
