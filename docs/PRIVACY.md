# Privacy

**Isles of Resistance collects nothing.** It has no accounts, no ads, no analytics or telemetry, and no online features. It never connects to the internet by itself, and nothing you do in it is sent anywhere.

## What it keeps on your PC

Everything the game saves stays in one folder: `%APPDATA%\Isles of Resistance` (paste that into File Explorer's address bar to open it).

| File | What it holds |
|---|---|
| `settings.json` | Your settings: volumes, animation speed, display and tutorial switches |
| `campaign.json` | Campaign progress: missions won, stars, and which story pages you've read |
| `highscores.json` | The Skirmish Hall of Fame: score, result, difficulty, turn, waves, date and map seed (no names) |
| `savegame.dat` | The game in progress, for Continue |
| `*.bak`, `*.tmp` | The previous version of a file, and a file being written; they let the game recover if it was closed mid-save |
| `*.unreadable` | A settings, progress or score file the game couldn't read, set aside instead of loaded |
| `music_v4_*.pcm` | The game's music, composed on first launch and kept so later launches start faster |
| `logs\godot.log` | The engine's log of the last few launches (warnings and errors), which can help with bug reports. It may contain file paths that include your Windows user name |
| `art\` | Pictures you added yourself to replace the game's art, if any |
| `settings.cfg`, `campaign.cfg`, `highscores.cfg` | Files from version 1.3.1 and earlier, read once to carry your progress over |

None of these files leave your PC unless you send them to someone yourself.

## Links

The only thing the game ever opens outside itself is a web page, and only when you click a source link in a campaign debrief (links that start with `https://`). The installer's last page also has a link to the project page. Opening a page is up to your web browser and the site you visit.

## Removing your data

- **Uninstalling** from **Settings → Apps** removes the game. On the uninstaller's second page, tick **Saved games, settings and your own art** to delete the folder above too.
- Or delete `%APPDATA%\Isles of Resistance` yourself at any time. The game starts fresh the next time.
- The zip version keeps its data in the same folder.
