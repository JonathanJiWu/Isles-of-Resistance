# Troubleshooting

Something not working? Most problems are covered here. If yours isn't, see [Reporting a bug](#reporting-a-bug).

## Installing

**"Windows protected your PC."** The game isn't code-signed yet, so SmartScreen warns about it. Click **More info**, then **Run anyway**. To check that your download is the real one, compare it with `SHA256SUMS.txt` on the [release page](https://github.com/JonathanJiWu/Isles-of-Resistance/releases/latest): in PowerShell, `Get-FileHash IslesOfResistance-Setup-x64.exe` should print the same value.

**Which installer?** Open **Settings → System → About** and look at **System type**: *x64-based processor* needs the x64 installer, *ARM-based processor* the ARM64 one. If you pick the wrong one, the installer tells you.

**"Error opening file for writing."** The game is still running. Close it, then click **Retry**.

**No administrator rights?** None are needed: the installer installs for your account only. The zip runs from any folder, a USB stick included.

## Starting the game

**It doesn't start, or the window stays black.** The game needs a graphics card with OpenGL 3.3 or Direct3D 11, which almost every PC from the last ten years has. Update your graphics driver (from Windows Update, or from Intel, AMD, NVIDIA or Qualcomm), then try again. If that doesn't help, the engine's log is in `%APPDATA%\Isles of Resistance\logs\godot.log`; please include it in a bug report.

**No music at first.** On its very first launch the game composes its music, which can take up to half a minute on a slower PC. The music starts when it's ready, and later launches load it from disk.

**The window is too small, or the text is.** Press <kbd>F11</kbd> or <kbd>Alt</kbd> + <kbd>Enter</kbd> for fullscreen, or turn on **Fullscreen** in **Settings**. The picture scales with the window, so a larger window means larger text.

**Large keys and "tap" everywhere, but you use a mouse.** Someone touched the screen, which turns touch controls on until the game closes. To keep them off, set **Settings → Touch controls** to **Off**. If a touch screen doesn't turn them on, set it to **On**.

**Flashes or shaking bother you.** In **Settings**, turn on **Reduce flashing** (no explosion flashes or lightning) and set **Screen shake** to **Off**. **Skip battle animations** turns the raid playback off altogether.

## Saves and progress

**Where are my saves?** In `%APPDATA%\Isles of Resistance` (paste that into File Explorer's address bar). [PRIVACY.md](PRIVACY.md) lists every file there. Updating the game keeps them.

**"The saved game can't be read."** The game in progress is damaged (for example, the PC lost power while it was being saved and no earlier copy survived) or was changed by hand. The game won't load it, so it can't cause trouble, and starting a new game replaces it. Your campaign progress, Hall of Fame and settings are separate files and aren't affected.

**Settings or progress came back reset.** If a settings, progress or score file is damaged, the game sets it aside as `<name>.unreadable` (in the same folder) and starts that part fresh, rather than loading it.

**Start over.** To play the campaign from the beginning, close the game and delete every file in that folder whose name starts with `campaign` (the game would otherwise recover your progress from its backup copy). To clear everything, delete the whole `%APPDATA%\Isles of Resistance` folder.

## Your own art

**My picture doesn't show up.** Press <kbd>F6</kbd> in the game to reload the art folder. Check that the file is named after its slot (for example `structures/radar.png`, inside the `art` folder) and is a PNG, WebP or JPEG. The game skips images over 8192 pixels on a side, over 32 megapixels or over 64 MB. The [art guide](ART_GUIDE.md) explains the names and sizes, and its checker lists what's wrong with each file.

## Uninstalling

Uninstall from **Settings → Apps → Isles of Resistance**. Your saves are kept unless you tick **Saved games, settings and your own art** on the uninstaller's second page. The zip version needs no uninstalling: delete its folder.

## Reporting a bug

Open an [issue](https://github.com/JonathanJiWu/Isles-of-Resistance/issues) with:

- the version (bottom left of the title screen), your Windows version, and whether your PC is x64 or ARM64;
- what you did, what you expected, and what happened instead;
- the log, `%APPDATA%\Isles of Resistance\logs\godot.log`, if the game misbehaved. It may contain file paths that include your Windows user name; remove them if you prefer.

For a security problem, please follow [SECURITY.md](../SECURITY.md) instead of opening a public issue with the details.
