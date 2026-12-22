# Developing Isles of Resistance

How to run the game from source, test it, build the Windows installers, publish a release, and find your way around the code. For what the game is and how to play it, see the [README](../README.md) and the [game guide](GAME_GUIDE.md).

- [Technology](#technology)
- [Run from source](#run-from-source)
- [Tests](#tests)
- [Building and releasing](#building-and-releasing)
- [Art](#art)
- [Project structure](#project-structure)
- [Contributing](#contributing)

## Technology
- **Engine:** [Godot 4.4](https://godotengine.org/) (GL Compatibility renderer, so it runs on modest GPUs and can export to the web)
- **Language:** GDScript
- **Game logic:** a deterministic, engine-independent simulation (`Scripts/core`) that emits event streams for the view layer to animate
- **Persistence:** local saves, settings and high scores in Godot's `user://` directory
- **Testing:** a headless GDScript test suite with simulated full games and bot-played missions, plus a rendered mouse-and-keyboard playtest that also drives the campaign screens (`tests/`)
- **CI/CD:** GitHub Actions runs the test suite on every push (`.github/workflows/tests.yml`). A new version on `main` (or a pushed version tag) runs the tests again, builds the Windows x64 and ARM64 installers, runs the exported game data (.pck) through the mouse-and-keyboard playtest on Linux, and publishes a GitHub release (`.github/workflows/release.yml`)
- **Packaging:** Godot export presets for Windows x64 and ARM64 (`export_presets.cfg`), NSIS installers, and a build script that runs on Linux, macOS or Windows (`installer/`)
- **Art:** everything is drawn in code, and any picture can be replaced by an image file, slot by slot (see [Art](#art))

The `backend/` folder holds the original C++ server skeleton (WebSocket/REST/SQLite plan) from before the project switched to Godot. The game does not use it; it is kept as a starting point for future online features.

## Run from source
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

## Tests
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

## Building and releasing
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
Set `application/config/version` in `project.godot`, rewrite `installer/release_notes.md` (it becomes the release page; `{VERSION}` is filled in), and get the change onto `main`, by pushing or by merging a pull request. That version is the only one to change: the title screen reads it, and the build stamps it into the executables. The **Release** workflow sees a version with no tag yet, tags that commit (`v1.0.1` for version 1.0.1) and publishes it. Pushes to `main` that leave the version alone publish nothing, so bump the version only when you mean to ship.

You can also push a matching tag yourself:
```sh
$ git tag v1.0.1
$ git push origin v1.0.1
```
Or open **Actions → Release → Run workflow**, pick the branch and enter the tag name; the tag is created at that commit. Each way, the **Release** workflow runs the test suite, builds both architectures, runs the exported game data (.pck) through the mouse-and-keyboard playtest on Linux (the Windows .exe itself isn't started), and publishes the GitHub release with every file attached. If a build fails after the tag was made, use **Re-run failed jobs** on that run, or run the workflow by hand with the same tag. File names stay the same from release to release, so the download links in the [README](../README.md) always point to the newest version.

### Other platforms
Add presets for macOS, Linux or Web under **Project → Export**. For example:
```sh
$ godot --headless --path . --export-release "Linux" builds/IslesOfResistance.x86_64
```
The Web export is a static site that any static host can serve, such as AWS S3 + CloudFront.

## Art
Everything on screen is drawn in code, and any picture can be replaced by an image file, one slot at a time: put `structures/radar.png` into an art folder (on Windows `%APPDATA%\Isles of Resistance\art\`) and press <kbd>F6</kbd> in the game. Whatever has no file keeps its procedural drawing.

- **[docs/ART_GUIDE.md](ART_GUIDE.md)** sets out the requirements (scale, camera, light, palette, naming, content rules, what the game draws on top) and the workflow, including image generators, a review checklist and a production plan.
- **[docs/art/SLOTS.md](art/SLOTS.md)** lists all 158 slots with their file names, sizes, anchors, briefs and ready-made prompts; **[docs/art/slots.csv](art/slots.csv)** is the same as a production tracker.
- **The art kit** renders a template and a reference image for every slot, checks deliveries and shows new art next to the old. Every CI run also uploads the rendered kit as the `art-kit` artifact.

```sh
$ godot --path . -s tools/art_kit.gd -- --render                   # templates, references, contact sheets (needs a display)
$ godot --headless --path . -s tools/art_kit.gd -- --check=<folder>  # check a delivery
$ godot --path . -s tools/art_kit.gd -- --compare=<folder>         # procedural and new art side by side
```

## Project structure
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
