# Security

## Reporting a problem

If you find a security problem in Isles of Resistance (in the game, its installer or its build and release pipeline), please don't post the details publicly. If the repository's **Security** tab has a **Report a vulnerability** button, use it: only the maintainer sees the report. Otherwise open an [issue](https://github.com/JonathanJiWu/Isles-of-Resistance/issues) that only says you have a security report, and a private way to send it will be arranged. Include the version (shown on the title screen), your Windows version and processor type, and the steps to reproduce.

Only the newest release gets fixes. A fix ships as a new release; the download links in the README always point to the newest one.

## What the game can and can't reach

Isles of Resistance is an offline, single-player game. It has no accounts, no online features, no telemetry and no automatic updates, and it never connects to the internet by itself. The only time it opens anything outside itself is when you click a source link in a campaign debrief: links that start with `https://` open in your web browser, and nothing else is opened.

It reads and writes files only in its own folder, `%APPDATA%\Isles of Resistance` (what's there is listed in [docs/PRIVACY.md](docs/PRIVACY.md)). Those files are the places someone could try to slip something in, for example a doctored save or art pack passed around online, so the game treats everything it reads there as untrusted:

- **Saves, settings, campaign progress and the Hall of Fame** are stored as plain data (JSON, and a binary save that can only hold values), never as anything that can construct objects or run code. A save may only contain the kinds of values the game writes, within size limits; every value is checked for its type and range before it's used, and all text, including dictionary keys, is cleaned of any formatting tag that could load a file. A settings, progress or score file that fails the checks is set aside as `.unreadable` instead of being loaded, and a saved game that fails them can't be continued (the title screen says so).
- **Older settings and progress files** (`.cfg`, from version 1.3.1 and earlier) are read once to carry your progress over. One that contains object or resource constructors is ignored.
- **Writes are crash-safe:** each file is written to a temporary file, read back, and only then swapped in, with the previous version kept as `.bak`.
- **Your own art** (`art` folder) is checked before it's decoded: images over 8192 pixels on a side, 32 megapixels or 64 MB are skipped, and `art.json` options must have the right type.

## Installing safely

- Download the game only from this repository's [Releases](https://github.com/JonathanJiWu/Isles-of-Resistance/releases) page. Each release lists SHA-256 checksums in `SHA256SUMS.txt`; compare with `Get-FileHash <file>` in PowerShell.
- The installer installs for your account only and never asks for administrator rights.
- The game and installer aren't code-signed yet, so Windows SmartScreen warns about them ("Windows protected your PC").

## How releases are built

Releases are built only by the GitHub Actions workflow in `.github/workflows/release.yml`, from a tested commit on `main`. The Godot engine and export templates it downloads are checked against the SHA-512 checksums Godot publishes. Every build runs the full test suite, a scripted mouse-and-keyboard playtest of the exported game, and an install, start and uninstall on Windows x64 and ARM64 before anything is published. Only the final publishing step can write to the repository.

## Limits

No software is free of security problems, and this game is no exception. It is built on the [Godot Engine](https://godotengine.org) 4.4.1, whose image decoders, font rendering and other components are maintained by the Godot project; problems in those belong to Godot (see Godot's own security policy) and are fixed here by moving to a fixed Godot release.
