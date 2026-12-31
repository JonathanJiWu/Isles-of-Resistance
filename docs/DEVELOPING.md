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
- **Engine:** [Godot 4.8](https://godotengine.org/) (GL Compatibility renderer, so it runs on modest GPUs and can export to the web)
- **Language:** GDScript
- **Game logic:** a deterministic, engine-independent simulation (`Scripts/core`) that emits event streams for the view layer to animate
- **Persistence:** local saves, settings, campaign progress and high scores in Godot's `user://` directory, as plain data (JSON and a values-only binary save), checked on load and written crash-safely (`Scripts/core/SafeFile.gd`, `SaveData.gd`). [SECURITY.md](../SECURITY.md) explains why
- **Testing:** a headless GDScript test suite with simulated full games and bot-played missions, plus rendered playtests that play the game with mouse and keyboard and by touch, the campaign screens included (`tests/`)
- **CI/CD:** GitHub Actions runs the test suite on every push (`.github/workflows/tests.yml`). A new version on `main` (or a pushed version tag) runs the tests again, builds the Windows x64 and ARM64 installers, runs the exported game data (.pck) through both playtests on Linux, installs and starts each build on Windows x64 and ARM64, and publishes a GitHub release (`.github/workflows/release.yml`). Both workflows check the Godot downloads against Godot's published SHA-512 checksums
- **Packaging:** Godot export presets for Windows x64 and ARM64 (`export_presets.cfg`), NSIS installers, and a build script that runs on Linux, macOS or Windows (`installer/`)
- **Art:** everything is drawn in code, and any picture can be replaced by an image file, slot by slot (see [Art](#art))

The `backend/` folder holds the original C++ server skeleton (WebSocket/REST/SQLite plan) from before the project switched to Godot. The game does not use it; it is kept as a starting point for future online features.

## Run from source
### Prerequisites
- [Godot Engine 4.8 or newer](https://godotengine.org/download) (the standard build, not .NET)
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
$ godot --headless --path . -s tests/run_tests.gd -- --only=orders,wording  # just these tests
```
Four more scripts drive the real, rendered game (they need a display, e.g. `xvfb-run` on a server):
```sh
$ godot --path . -s tests/input_playtest.gd -- --sandbox                # plays the game with real mouse/keyboard events
$ godot --path . -s tests/touch_playtest.gd -- --sandbox                # plays it by touch
$ godot --path . -s tests/art_test.gd -- --sandbox                      # installs test images and checks the game shows them
$ godot --path . -s tests/screenshots.gd -- --sandbox <output_dir>     # captures screenshots of the main screens
```
The two playtests take `--only=` with part names (`--only=skirmish`, `--only=map,orders`; the names are at the top of each script). The touch playtest also gives its window a tablet's shape for a while. On Windows, `tests/touch_windows.gd` plays a little with touches made by Windows itself (`tests/touch_inject.ps1`) rather than simulated ones; the Tests workflow runs it on x64 (its ARM64 machines stay at Windows' first-run screen, where no window gets touch messages). `touch_inject.ps1 probe` shows what a PC sends a plain window for a touch.

`--sandbox` keeps these runs away from your real save, settings, campaign progress and Hall of Fame.

A test that calls a script which doesn't compile prints `SCRIPT ERROR` and carries on, so a run can end with "0 failures" while whole sections were skipped. CI therefore runs every Godot command through `tests/run_checked.sh`, which also fails on any script error. Do the same locally:
```sh
$ tests/run_checked.sh godot --headless --path . -s tests/run_tests.gd
```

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
It needs Godot 4.8 with its export templates (**Editor → Manage Export Templates**), [NSIS 3](https://nsis.sourceforge.io/) (`makensis`; `apt install nsis` or `brew install makensis`), `zip` and Python 3. The script:
- exports both architectures (game executable plus `.pck`); Godot writes the game's icon and version information into each executable itself (export option `application/modify_resources`), and `installer/windows/check_exe.py` checks that it did;
- writes `THIRD-PARTY-NOTICES.txt` (Godot's license and components, Mesa, which Godot's Windows templates contain, and the font license) and stops if a section is missing;
- builds the installers and zips.

It stops early if the Godot version is wrong or the project doesn't import. To change Godot versions, update `GODOT_VERSION` in the script and both workflows, and the SHA-512 checksums in the workflows (from `SHA512-SUMS.txt` on Godot's release page).

The installer's artwork (`installer/windows/icon.ico`, `welcome.bmp`, `header.bmp`) is generated from `icon.svg` by `installer/windows/make_assets.py`.

### Code signing
Releases are unsigned until you set up signing, so Windows SmartScreen warns about them. The build signs whatever `SIGN_CMD` points at: a command that signs, in place, the executable whose path it gets as its last argument. Each game executable is signed after its icon and version are stamped and before it is packed into the installer and zip, and each installer after it is built; the checksums are taken afterwards. (The uninstaller is written by the installer on the player's PC and never downloaded, so SmartScreen doesn't check it.) The Windows smoke test fails a release whose signature doesn't verify.

1. **Get a code-signing certificate.** Since June 2023 a publicly trusted certificate's key must live on a hardware token or in a cloud signing service, so plan for one of: a certificate authority's cloud signing service, Microsoft's Trusted Signing (Artifact Signing), a hardware token, or, for open-source projects, the SignPath Foundation's free signing. An EV or long-established certificate builds SmartScreen reputation fastest.
2. **Pick a Linux signing tool** that works with it: [osslsigncode](https://github.com/mtrojnar/osslsigncode) (hardware tokens through PKCS#11) or [jsign](https://ebourg.github.io/jsign/) (several cloud key stores), or your provider's own command-line tool.
3. **Try it locally:** `SIGN_CMD="/path/to/your-sign-script" installer/build_windows.sh`, then check with `osslsigncode verify -in dist/IslesOfResistance-Setup-x64.exe`.
4. **Turn it on in CI:** add the tool to the release workflow's install step, put its credentials in repository secrets and pass them to the **Build installers and zips** step as environment variables, and set the repository variable `WINDOWS_SIGN_CMD` to the command. A dry run then shows `Valid` signatures in the Windows smoke test's log.

### Publishing a release
Set `application/config/version` in `project.godot`, rewrite `installer/release_notes.md` (it becomes the release page; `{VERSION}` is filled in), and get the change onto `main`, by pushing or by merging a pull request. That version is the only one to change: the title screen reads it, and the build stamps it into the executables. The **Release** workflow sees a version with no tag yet, tags that commit (`v1.0.1` for version 1.0.1) and publishes it. Pushes to `main` that leave the version alone publish nothing, so bump the version only when you mean to ship.

You can also push a matching tag yourself:
```sh
$ git tag v1.0.1
$ git push origin v1.0.1
```
Or open **Actions → Release → Run workflow**, pick the branch and enter the tag name; the tag is created at that commit. Each way, the **Release** workflow:
1. runs the test suite and the art checks;
2. builds both architectures and runs the exported game data (.pck) through the mouse-and-keyboard and touch playtests on Linux;
3. on Windows x64 and Windows ARM64 runners, checks each installer's signature (unsigned or valid), installs it silently, starts the game without and with a window and lets it quit, plays the installed game data with both playtests rendered by Windows, starts it from the zip, then uninstalls (`tests/windows_smoke.ps1`). Godot's export templates don't run command-line scripts (since 4.8), so the playtests run through the official Godot editor for Windows of the same version, checked against its published SHA-512;
4. only then publishes the GitHub release with every file attached, creating the tag at the tested commit.

A run that fails creates no tag, so fix the problem and push again (or use **Re-run failed jobs**). Release runs for the same branch queue one at a time, and the publish step refuses to replace a release whose tag points at a different commit. File names stay the same from release to release, so the download links in the [README](../README.md) always point to the newest version.

**Dry run.** To try the whole pipeline without publishing, open **Actions → Release → Run workflow**, pick a branch, tick **Dry run** and leave the tag empty. It builds and tests everything, keeps the installers as a run artifact (`windows-dist`, 14 days) and publishes nothing.

**Before you publish:** rewrite `installer/release_notes.md` and add the release to [CHANGELOG.md](../CHANGELOG.md); take out every "from the next version on" in the README and the guides; do a dry run if the build or installer changed; play the new build for a few minutes on Windows, and with your fingers on a touch screen if touch controls changed (the tests simulate touches, or have Windows make them; none of them is a hand).

**Dependabot** opens a grouped pull request each month for the pinned GitHub Actions (`.github/dependabot.yml`). The Tests workflow covers the actions it uses; for an update to actions only the release uses (`cache`, `download-artifact`), run a release dry run on the pull request's branch before merging.

### If a release goes wrong
- **Don't reuse a version number.** Players and the download links rely on each version being one build. Fix forward: change the version (1.4.0 to 1.4.1), fix, and publish.
- **To take a bad release out of circulation quickly,** edit it on GitHub and tick **Set as a pre-release** (or delete it). The README's download links follow GitHub's *latest* release, so they go back to the previous good version at once. Leave its tag in place, so the version number stays used.
- **Going back a version** keeps the player's files intact, but progress made in the newer version may not show up in the older one (1.3.1 and earlier read the old `.cfg` files, which newer versions leave untouched). Say so in the release notes if players are likely to go back.
- **A security fix** follows the same path; describe the impact in the release notes without step-by-step exploit details.

### Other platforms
Add presets for macOS, Linux or Web under **Project → Export**. For example:
```sh
$ godot --headless --path . --export-release "Linux" builds/IslesOfResistance.x86_64
```
The Web export is a static site that any static host can serve, such as AWS S3 + CloudFront.

## Art
Everything on screen is drawn in code. Image files add reference pictures, one slot at a time: put `structures/radar.png` (the radar station's photograph) into an art folder (on Windows `%APPDATA%\Isles of Resistance\art\`) and press <kbd>F6</kbd> in the game. Whatever has no file keeps what the game draws: the counter, the glyph, the emblem.

- **[docs/ART_GUIDE.md](ART_GUIDE.md)** sets out the look and the requirements (what the game draws itself, light, materials, palette, content rules, each kind of picture, naming) and the workflow, including image generators, a review checklist and a production plan.
- **[docs/art/SLOTS.md](art/SLOTS.md)** lists all 142 slots with their file names, sizes, where each shows, briefs and ready-made prompts; **[docs/art/slots.csv](art/slots.csv)** is the same as a production tracker.
- **The art kit** renders a template and a reference image for every slot, checks deliveries and shows the game with and without new pictures. Every CI run also uploads the rendered kit as the `art-kit` artifact.

```sh
$ godot --path . -s tools/art_kit.gd -- --render                   # templates, references, contact sheets (needs a display)
$ godot --headless --path . -s tools/art_kit.gd -- --check=<folder>  # check a delivery
$ godot --path . -s tools/art_kit.gd -- --compare=<folder>         # the game without and with the new pictures
```

## Project structure
```
Scenes/             Main.tscn (title screen) and Game.tscn
Scripts/
  core/             Defs (game data), Hex math, Pathfinder, MapGen and EnvGen (islands, towns, roads
                    and scenery), GameState (rules), EnemyAI, Lore (narrative content), Situations,
                    Campaign (the story engine: acts, directives, standings, broadcasts, endings),
                    Missions + MissionRules (the Defend Taiwan campaign), TaiwanMap, RealNames,
                    SafeFile (crash-safe, size-capped file I/O), SaveData (save format and checks),
                    TouchGestures (fingers on the map read as taps, drags, pinches and holds), Orders
                    (what an order at a hex would do), Wording (texts with a mouse and a touch side)
  view/             MapView (the relief board), FogView, Pieces and Glyphs (counters, tokens and
                    their glyphs), entity nodes, Effects (projected light), weather and shipping
                    layers, CameraRig, CanvasBatcher (batched static drawing), Icons (interface
                    glyphs and emblems), Art + ArtSlots (plug-in reference pictures, slot by slot)
  ui/               HUD, research tree, directives, cyber ops, intel archive, campaign, briefing and
                    debrief panels, the prologue and epilogue pages, Field Training, settings, pause
                    and game-over panels, modals, MainMenu and its WaferScene, the recognition card,
                    the player aid, the threat scope, the order bar and number pad (touch), theme and ConsoleStyle (the console's materials)
  autoload/         Settings, Audio (sound effects & music playback), MusicSynth (procedural composer),
                    Session (saves, high scores, campaign progress, stories read), Transition, Touch
                    (touch controls on or off, scrolling and explanations by finger)
  Game.gd           scene controller: input modes and battle playback
Shaders/            the printed sea
docs/CAMPAIGN.md    the Defend Taiwan campaign: design, learning curve, the people at home, sources,
                    boundaries
docs/WORLD.md       Skirmish world bible: setting, factions, characters, tone rules
docs/RESEARCH.md    the open-source research behind both modes; docs/research/ has the notes
docs/ROSTER_AUDIT.md the game's forces checked against that research, and what changed because of it
docs/ART_GUIDE.md   art requirements and workflow; docs/art/ has every slot's spec and prompts
Assets/art/         shipped plug-in art (empty until art is approved)
tools/art_kit.gd    art kit: templates, references, checker, comparison sheets, slot docs
Assets/fonts/       Barlow, Barlow Condensed, Chakra Petch, Noto Sans Symbols 2 (SIL Open Font License)
tests/              headless tests, test bot, rendered playtests and art test, screenshot automation,
                    run_checked.sh (fails a run on script errors), windows_smoke.ps1 (Windows install test)
installer/          Windows packaging: build script, NSIS installer, executable check, release notes
export_presets.cfg  Windows x64 and ARM64 export presets
backend/            legacy C++ server skeleton (unused by the game, left out of exports)
SECURITY.md         reporting security problems; what the game trusts and why
CHANGELOG.md        what changed in each release
docs/PRIVACY.md     what the game stores (everything stays on the player's PC)
docs/TROUBLESHOOTING.md  help for players: installing, starting, saves, art, bug reports
```

## Contributing
1. Fork the repository.
2. Create a new branch (`git checkout -b feature-branch`).
3. Commit your changes (`git commit -m 'Add new feature'`).
4. Push to the branch (`git push origin feature-branch`).
5. Open a Pull Request.

Please run the test suite before opening a pull request. Security problems go through [SECURITY.md](../SECURITY.md), not public issues.
