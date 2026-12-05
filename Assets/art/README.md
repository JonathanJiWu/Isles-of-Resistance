# Shipped art

Image files in this folder replace the game's procedural drawings, slot by slot, and ship with the game. Anything without a file is drawn in code, so the folder can fill up one approved file at a time.

Layout: one subfolder per category, each file named after its slot (`structures/radar.png`, `aircraft/bomber.png`, `terrain/plains_2.png`), campaign versions under `real/` (`real/aircraft/bomber.png`), and per-slot options in `art.json`.

- How it works and what every image needs: [docs/ART_GUIDE.md](../../docs/ART_GUIDE.md)
- Every slot with its size, anchor, brief and prompts: [docs/art/SLOTS.md](../../docs/art/SLOTS.md)
- Check this folder (CI does on every push): `godot --headless --path . -s tools/art_kit.gd -- --check=res://Assets/art`

To try art without changing the project, put it in your own art folder (on Windows `%APPDATA%\Isles of Resistance\art\`) or start the game with `-- --art-dir=<folder>`, then press F6.
