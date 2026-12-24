extends SceneTree
## The art kit: turns the slot catalogue (Scripts/view/ArtSlots.gd) into what an artist needs and
## checks what comes back. The conventions are in docs/ART_GUIDE.md.
##
##   godot --headless --path . -s tools/art_kit.gd -- --docs
##       Writes docs/art/SLOTS.md (every slot: file name, size, brief and ready-made prompts) and
##       docs/art/slots.csv (the same as a production tracker).
##   godot --path . -s tools/art_kit.gd -- --render[=<folder>] [--only=<prefix>]
##       Templates (each view's frame, margins and notes at the right size), references (what the
##       game shows in each slot's place today) and contact sheets. Default folder: art_kit/ in
##       the project. Needs a display; on a Linux server run it under xvfb-run.
##   godot --headless --path . -s tools/art_kit.gd -- --check[=<folder>] [--strict] [--report=<file>]
##       Checks a folder of art: names, shapes, sizes, transparency, one-colour glyphs and art.json.
##       Without a folder it checks the folders the game loads. Exits with 1 on errors (with
##       --strict, on warnings).
##   godot --path . -s tools/art_kit.gd -- --compare=<folder> [--out=<folder>]
##       Sheets of each slot as the game shows it without and with the art in <folder>.

const USAGE := """Art kit for Isles of Resistance (see docs/ART_GUIDE.md)
  --docs[=<folder>]            write SLOTS.md and slots.csv (default docs/art)
  --render[=<folder>]          templates, references and sheets (default art_kit; needs a display)
  --only=<prefix>              with --render: only slots starting with this, e.g. structures/ or aircraft/bomber
  --check[=<folder>]           check a folder of art (default: the folders the game loads)
  --strict                     with --check: fail on warnings too
  --report=<file>              with --check: also write the report to a file
  --compare=<folder>           the game without and with the art in <folder> (needs a display)
  --out=<folder>               with --compare: where to write the sheets (default art_kit/compare)"""

const DOCS_DIR := "res://docs/art"
const KIT_DIR := "res://art_kit"

# --------------------------------------------------------------------------------------------
# Production order and prompts
# --------------------------------------------------------------------------------------------

## Production order: 1 = what every player sees first, 2 = the core cast, 3 = finishing touches
## (and the glyphs, which are optional: the game draws them all).
const PRIORITY := {"structures": 1, "aircraft": 1, "ui": 1, "ships": 2, "portraits": 2, "missions": 3, "icons": 3}
const PRIORITY_SLOTS := {
	"structures/lab": 3, "structures/decoy": 2, "structures/ewar": 2, "structures/laser": 2, "structures/bunker": 2,
	"structures/missile": 2, "structures/ruin": 3, "structures/city_towers": 2, "structures/city_oldtown": 2, "structures/city_port": 2,
	"aircraft/decoy": 2, "aircraft/jammer": 2, "aircraft/aew": 2, "aircraft/stealth": 2, "aircraft/gunship": 2,
	"ships/landing_ship": 3, "ships/landing_escort": 3, "ships/ambient_container": 3, "ships/ambient_tanker": 3,
	"ships/ambient_cutter": 3, "ships/ambient_ferry": 3, "ships/ambient_fishing": 3,
}

## The look each view's prompt starts from (see ArtSlots.VIEWS).
const STYLES := {
	"photo": "Documentary photograph, as a reconnaissance or press photographer would take it: realistic, natural daylight or dusk light, real materials and weather, a 35 mm lens at eye level or a low oblique from a few hundred metres off.",
	"card": "Technical recognition drawing, grey on cream: fine grey line work and flat grey tone on a plain cream ground, like a page of an aircraft or ship recognition manual. Precise, calm, no colour.",
	"glyph": "A flat glyph in one colour: bold, simple shapes, strokes about a twelfth of the canvas wide, white on black, no shading, no gradients.",
	"portrait": "Dossier portrait in painted realism with documentary restraint: head and shoulders, a plain background, soft key light from the upper left, a subtle rim light, film grain, no glamour, as clipped into an intelligence file.",
	"keyart": "Key art for a serious strategy game, a painterly digital illustration with cinematic light.",
}


## A view's style, with the palette's colours filled in.
static func style(view: String) -> String:
	return String(STYLES.get(view, "")).format(Palette.hexes())


## What each category's prompt says about the frame.
const FRAMING := {
	"structures": "The whole site in frame, 16:9, the horizon low; one site, nothing else of interest.",
	"aircraft": "One view (plan or side, as described), centred: a plan view nose up, a side view facing right; the whole aircraft with a clear margin of cream all round.",
	"ships": "One side view, centred, bow to the right, the whole hull with a clear margin of cream all round.",
	"icons": "Centred on the square canvas with a small margin, readable at 16 pixels.",
	"portraits": "Head and shoulders in a square frame, the face slightly above the middle (the game prints it as a square print).",
	"ui": "16:9; keep the left half darker and calm: the title and the menu sit there.",
	"missions": "16:9; keep the main action in the middle horizontal third (the briefing banner shows a strip across the middle).",
}

## What each category's prompt says last: the background and what to leave out.
const FINISH := {
	"structures": "No people posing, no text on signs, no identifiable real building.",
	"aircraft": "No markings, no numbers, no roundels; the edges of the canvas left clear.",
	"ships": "No markings, no hull numbers, no flags; the edges of the canvas left clear.",
	"icons": "A pure white shape on a plain black background.",
	"portraits": "An invented person: not the likeness of any real individual.",
	"ui": "No identifiable real landmarks.",
	"missions": "No identifiable real buildings.",
}

const NEGATIVE := "text, letters, numbers, logo, watermark, signature, flag, national insignia, roundel, brand name, border, frame, cropped, blurry, low contrast, washed out, oversaturated, lens flare"
const NEGATIVE_EXTRA := {
	"structures": "illustration, painting, cartoon, 3D render, game art, isometric, top-down, people posing",
	"aircraft": "colour, photograph, perspective, shading gradients, background scene, clouds, ground",
	"ships": "colour, photograph, perspective, water, waves, wake, background scene",
	"icons": "photo, texture, colour, gradient, shading, 3D, background scene, perspective, clutter",
	"portraits": "real person, celebrity, likeness of a real politician, caricature, distorted face, extra fingers",
	"ui": "real landmarks, real coastline",
	"missions": "real landmarks, identifiable real buildings",
}


static func priority(slot: String) -> int:
	if PRIORITY_SLOTS.has(slot):
		return PRIORITY_SLOTS[slot]
	return int(PRIORITY.get(String(ArtSlots.spec(slot).get("cat", "")), 3))


## A ready-made prompt for an image generator. `real` adds the campaign look (for real/ files).
static func prompt(s: Dictionary, real := false) -> String:
	var cat: String = s["cat"]
	var subject: String = s["brief"]
	if real and String(s["real"]) != "":
		subject += " Real-world look for the campaign: " + String(s["real"])
	var parts: Array = [style(String(s["view"])), String(FRAMING.get(cat, "")), subject]
	var finish: String = FINISH.get(cat, "")
	if finish != "":
		parts.append(finish)
	return " ".join(parts).strip_edges()


static func negative(s: Dictionary) -> String:
	var extra: String = NEGATIVE_EXTRA.get(String(s["cat"]), "")
	return NEGATIVE + (", " + extra if extra != "" else "")


## The canvas aspect as a ratio for generators that take one ("6:7").
static func ratio(s: Dictionary) -> String:
	var w := roundi(s["size"].x)
	var h := roundi(s["size"].y)
	var a := w
	var b := h
	while b != 0:
		var t := b
		b = a % b
		a = t
	return "%d:%d" % [w / a, h / a]


# --------------------------------------------------------------------------------------------
# Entry point
# --------------------------------------------------------------------------------------------

var _vp: SubViewport
var _font: Font


func _init() -> void:
	await process_frame
	UITheme.init()
	_font = UITheme.font_bold
	var args := _args()
	var code := 0
	if args.is_empty() or args.has("help"):
		print(USAGE)
	if args.has("docs"):
		code = maxi(code, _docs(_dir(args["docs"], DOCS_DIR)))
	if args.has("check"):
		code = maxi(code, _check(String(args["check"]), args.has("strict"), String(args.get("report", ""))))
	if args.has("render"):
		code = maxi(code, await _render(_dir(args["render"], KIT_DIR), String(args.get("only", ""))))
	if args.has("compare"):
		code = maxi(code, await _compare(String(args["compare"]), _dir(String(args.get("out", "")), KIT_DIR.path_join("compare"))))
	quit(code)


func _args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if not s.begins_with("--"):
			continue
		var i := s.find("=")
		if i < 0:
			out[s.substr(2)] = ""
		else:
			out[s.substr(2, i - 2)] = s.substr(i + 1)
	return out


static func _dir(value, fallback: String) -> String:
	var s := String(value)
	return fallback if s == "" else s


## Keeps the editor from importing the kit's own output when it lands inside the project.
static func _ignore_in_editor(dir: String) -> void:
	var abs_dir := ProjectSettings.globalize_path(dir)
	if abs_dir.begins_with(ProjectSettings.globalize_path("res://")) and not FileAccess.file_exists(abs_dir.path_join(".gdignore")):
		_write(abs_dir.path_join(".gdignore"), "")


static func _write(path: String, text: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		printerr("Cannot write ", path)
		return false
	f.store_string(text)
	f.close()
	return true


static func _px(s: Dictionary) -> String:
	var p := ArtSlots.pixels(s["id"])
	return "%d × %d" % [p.x, p.y]


# --------------------------------------------------------------------------------------------
# --docs
# --------------------------------------------------------------------------------------------

func _docs(dir: String) -> int:
	var ok := _write(dir.path_join("SLOTS.md"), slots_md()) and _write(dir.path_join("slots.csv"), slots_csv())
	print("Wrote %s/SLOTS.md and slots.csv: %d slots." % [ProjectSettings.globalize_path(dir), ArtSlots.all().size()])
	return 0 if ok else 1


static func _cat_slots(cat: String) -> Array:
	var out: Array = []
	for s in ArtSlots.all():
		if s["cat"] == cat:
			out.append(s)
	return out


static func slots_md() -> String:
	var L: Array = []
	L.append("# Art slots")
	L.append("")
	L.append("<!-- Generated by tools/art_kit.gd from Scripts/view/ArtSlots.gd. Do not edit by hand: change the catalogue, then run  godot --headless --path . -s tools/art_kit.gd -- --docs  -->")
	L.append("")
	L.append("Every reference picture the table can take from an image file: site photographs, recognition drawings, glyphs, portraits, the title's key art and mission pictures. The board and its pieces are drawn by the game, and whatever has no picture falls back (the counter, the glyph, the emblem). [ART_GUIDE.md](../ART_GUIDE.md) explains the conventions (views, palette, naming, delivery); this list gives each slot's file name, size and brief, with a ready-made prompt for image generators and the category's negative prompt. [slots.csv](slots.csv) holds the same data as a spreadsheet for tracking production.")
	L.append("")
	L.append("Sizes are the recommended ones: an image from half to twice that size with the same aspect ratio is fine (key art up to four times), and the art kit refuses one smaller than half. Priority 1 is what every player sees first.")
	L.append("")
	L.append("| Category | Slots | Image size (px) | Priority | Folder |")
	L.append("|---|---:|---|---|---|")
	for cat in ArtSlots.CATEGORIES:
		var list := _cat_slots(cat)
		if list.is_empty():
			continue
		var sizes := {}
		var pr := {}
		for s in list:
			sizes[_px(s)] = true
			pr[priority(s["id"])] = true
		var sz: Array = sizes.keys()
		var size_text: String = sz[0] if sz.size() == 1 else "varies"
		var prs: Array = pr.keys()
		prs.sort()
		var pr_text: Array = []
		for x in prs:
			pr_text.append(str(x))
		L.append("| [%s](#%s) | %d | %s | %s | `%s/` |" % [ArtSlots.CATEGORIES[cat]["title"], String(ArtSlots.CATEGORIES[cat]["title"]).to_lower().replace(" ", "-"),
			list.size(), size_text, ", ".join(pr_text), cat])
	L.append("")
	L.append("**Style prefixes** (the start of every prompt, by view):")
	for v in STYLES:
		L.append("")
		L.append("- `%s`: %s" % [v, style(v)])
	for cat in ArtSlots.CATEGORIES:
		var list := _cat_slots(cat)
		if list.is_empty():
			continue
		var c: Dictionary = ArtSlots.CATEGORIES[cat]
		L.append("")
		L.append("## %s" % c["title"])
		L.append("")
		var first: Dictionary = list[0]
		if c.has("size"):
			if int(first["ppu"]) == 1:
				L.append("Canvas **%s px**." % _px(first))
			else:
				L.append("Canvas %d × %d world units at %d px per unit: **%s px**." % [int(first["size"].x), int(first["size"].y), int(first["ppu"]), _px(first)])
		else:
			L.append("Canvas listed with each slot.")
		L.append("")
		L.append("- **View:** %s" % ArtSlots.VIEWS[c["view"]])
		L.append("- **In the game:** %s" % c["shown"])
		match cat:
			"structures":
				L.append("- **Opaque:** a photograph fills its frame (no transparency), 16:9.")
			"aircraft", "ships":
				L.append("- **Transparent:** make the cream transparent before delivery (colour to alpha), with the edges of the canvas clear; the card prints its own cream under the drawing.")
			"icons":
				L.append("- **One colour:** flat white on transparent, the edges smoothed with transparency rather than grey (a generator's white on black becomes white on transparent by using its brightness as alpha); the game prints it in the piece's ink.")
			"portraits":
				L.append("- **Print:** the game prints the square as a print with a thin bone border and a hairline in the faction colour.")
		L.append("- **Negative prompt:** `%s`" % negative(first))
		for s in list:
			L.append("")
			_slot_md(L, s, negative(first))
	L.append("")
	return "\n".join(L)


static func _slot_md(L: Array, s: Dictionary, cat_negative: String) -> void:
	var title := String(s["name"])
	L.append("### %s · `%s`" % [title, s["id"]])
	L.append("")
	var facts: Array = ["Priority %d" % priority(s["id"])]
	if String(s["real_name"]) != "":
		facts.append("campaign name: %s" % s["real_name"])
	facts.append("aspect %s" % ratio(s))
	L.append("File `%s.png`, **%s px**. %s." % [s["id"], _px(s), ", ".join(facts)])
	if String(s["shown"]) != String(ArtSlots.CATEGORIES[s["cat"]].get("shown", "")):
		L.append("")
		L.append("**In the game:** %s" % s["shown"])
	L.append("")
	L.append(String(s["brief"]))
	var has_real := String(s["real"]) != ""
	if has_real:
		L.append("")
		L.append("**Campaign version** (`real/%s.png`, optional): %s" % [s["id"], s["real"]])
	L.append("")
	L.append("<details><summary>Prompt</summary>")
	L.append("")
	L.append("```text")
	L.append(prompt(s))
	L.append("```")
	if has_real:
		L.append("")
		L.append("Campaign version:")
		L.append("")
		L.append("```text")
		L.append(prompt(s, true))
		L.append("```")
	if negative(s) != cat_negative:
		L.append("")
		L.append("Negative prompt:")
		L.append("")
		L.append("```text")
		L.append(negative(s))
		L.append("```")
	L.append("")
	L.append("</details>")


static func _csv(v) -> String:
	var s := str(v)
	if s.contains(",") or s.contains("\"") or s.contains("\n"):
		return "\"" + s.replace("\"", "\"\"") + "\""
	return s


static func slots_csv() -> String:
	var rows: Array = []
	rows.append(["slot", "category", "view", "name", "campaign_name", "file", "width_px", "height_px", "aspect", "priority",
		"in_game", "status", "artist", "notes", "brief", "campaign_brief", "prompt", "campaign_prompt", "negative_prompt"])
	for s in ArtSlots.all():
		var p := ArtSlots.pixels(s["id"])
		var has_real := String(s["real"]) != ""
		rows.append([s["id"], s["cat"], s["view"], s["name"], s["real_name"], String(s["id"]) + ".png", p.x, p.y, ratio(s),
			priority(s["id"]), s["shown"], "todo", "", "", s["brief"], s["real"], prompt(s), prompt(s, true) if has_real else "", negative(s)])
	var out: Array = []
	for r in rows:
		var cells: Array = []
		for v in r:
			cells.append(_csv(v))
		out.append(",".join(cells))
	return "\n".join(out) + "\n"


# --------------------------------------------------------------------------------------------
# --check
# --------------------------------------------------------------------------------------------

## Options art.json understands, with the JSON type each takes (the game's own list).
const OPTIONS := Art.OPTIONS
## Glyph slots printed on the board's pieces: always in the piece's ink, whatever art.json says.
const PIECE_GLYPHS := ["structure", "unit", "aircraft", "carrier"]
## Working files that look like art but the game cannot load.
const WORKING := ["psd", "psb", "kra", "xcf", "tif", "tiff", "tga", "bmp", "gif", "svg", "exr", "ora", "afphoto", "clip"]


func _check(dir: String, strict: bool, report: String) -> int:
	var dirs: Array = [dir] if dir != "" else [Art.USER_DIR, Art.RES_DIR]
	var lines: Array = []
	var errors := 0
	var warnings := 0
	var count := 0
	var covered := {}
	for d in dirs:
		var abs_dir := ProjectSettings.globalize_path(d)
		if not DirAccess.dir_exists_absolute(d):
			lines.append("%s: no such folder" % abs_dir)
			if dir != "":
				errors += 1
			continue
		lines.append("Checking %s" % abs_dir)
		var meta := {}
		var res := check_meta(d, meta)
		for r in res:
			lines.append("  %-5s art.json: %s" % [String(r[0]).to_upper(), r[1]])
			if r[0] == "error":
				errors += 1
			else:
				warnings += 1
		var files: Array = []
		_list(d, "", files)
		var seen := {}
		for rel in files:
			var ext := String(rel).get_extension().to_lower()
			if WORKING.has(ext):
				lines.append("  WARN  %s: the game cannot load .%s files; export a PNG (or WebP/JPEG)" % [rel, ext])
				warnings += 1
				continue
			if not Art.EXTS.has(ext):
				continue
			count += 1
			var key := String(rel).get_basename().to_lower()
			var out := check_file(d.path_join(rel), String(rel), meta)
			if seen.has(key):
				out.append(["warn", "%s is also supplied as %s; the game uses whichever it finds first" % [key, seen[key]]])
			seen[key] = rel
			var p := ArtSlots.parse(key)
			var failed := out.any(func(r): return r[0] == "error")
			if not failed and not p["real"]:
				covered[p["slot"]] = true
			if out.is_empty():
				var img := Image.load_from_file(d.path_join(rel))
				lines.append("  OK    %s  %d × %d" % [rel, img.get_width() if img else 0, img.get_height() if img else 0])
			for r in out:
				lines.append("  %-5s %s: %s" % [String(r[0]).to_upper(), rel, r[1]])
				if r[0] == "error":
					errors += 1
				else:
					warnings += 1
	lines.append("")
	lines.append("Coverage (real/ versions not counted):")
	for cat in ArtSlots.CATEGORIES:
		var ids := ArtSlots.ids(cat)
		if ids.is_empty():
			continue
		var n := 0
		for i in ids:
			if covered.has(i):
				n += 1
		lines.append("  %-12s %3d / %d" % [cat, n, ids.size()])
	lines.append("")
	lines.append("%d image%s: %d error%s, %d warning%s." % [count, "" if count == 1 else "s", errors, "" if errors == 1 else "s",
		warnings, "" if warnings == 1 else "s"])
	var text := "\n".join(lines)
	print(text)
	if report != "":
		_write(report, text + "\n")
	return 1 if errors > 0 or (strict and warnings > 0) else 0


static func _list(root: String, rel: String, out: Array) -> void:
	var d := DirAccess.open(root if rel == "" else root.path_join(rel))
	if d == null:
		return
	d.include_hidden = false
	for sub in d.get_directories():
		_list(root, sub if rel == "" else rel.path_join(sub), out)
	for f in d.get_files():
		if f.ends_with(".import") or f.ends_with(".uid") or f.ends_with(".remap") or f == Art.META_FILE:
			continue
		out.append(f if rel == "" else rel.path_join(f))


## Problems in a folder's art.json: [[level, text]]. Fills `meta` with its entries.
static func check_meta(dir: String, meta: Dictionary) -> Array:
	var out: Array = []
	var p := dir.path_join(Art.META_FILE)
	if not FileAccess.file_exists(p):
		return out
	var j = JSON.parse_string(FileAccess.get_file_as_string(p))
	if not (j is Dictionary):
		out.append(["error", "not a JSON object of {\"slot\": {options}}"])
		return out
	for k in j:
		var key := String(k).to_lower()
		var pk := ArtSlots.parse(key)
		if pk["error"] != "":
			out.append(["warn", "\"%s\": %s" % [k, pk["error"]]])
		if not (j[k] is Dictionary):
			out.append(["error", "\"%s\" should hold an object of options" % k])
			continue
		meta[key] = j[k]
		for opt in j[k]:
			if not OPTIONS.has(opt):
				out.append(["warn", "\"%s\": unknown option \"%s\" (known: %s)" % [k, opt, ", ".join(OPTIONS.keys())]])
			elif typeof(j[k][opt]) != OPTIONS[opt]:
				out.append(["warn", "\"%s\": \"%s\" should be a %s" % [k, opt, {TYPE_FLOAT: "number", TYPE_BOOL: "true or false", TYPE_STRING: "string"}[OPTIONS[opt]]]])
			elif opt == "tint" and pk["error"] == "" and String(ArtSlots.spec(pk["slot"]).get("mode", "")) in PIECE_GLYPHS:
				out.append(["warn", "\"%s\": \"tint\" does nothing for a piece's glyph: the game prints it in the piece's ink" % k])
	return out


## Problems with one image: [[level ("error" | "warn"), text]]. `rel` is its path in the art
## folder ("structures/radar.png"); `meta` is that folder's art.json.
static func check_file(path: String, rel: String, meta := {}) -> Array:
	var out: Array = []
	var key := rel.get_basename()
	if key != key.to_lower():
		out.append(["warn", "use lower-case file names (the game matches them case-insensitively, but other tools may not)"])
		key = key.to_lower()
	var p := ArtSlots.parse(key)
	if p["error"] != "":
		out.append(["error", p["error"]])
		return out
	var s := ArtSlots.spec(p["slot"])
	var why := Art.too_big(path)
	if why != "":
		out.append(["error", "the game won't load it: " + why])
		return out
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		out.append(["error", "cannot read the image"])
		return out
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var opts: Dictionary = {}
	for k in [p["slot"], key.trim_prefix("real/"), key]:
		if meta.has(k):
			opts.merge(meta[k], true)
	var view: String = s["view"]
	var w := img.get_width()
	var h := img.get_height()
	var size: Vector2 = s["size"]
	var rec := ArtSlots.pixels(p["slot"])
	# Shape: a photograph within 2 %, everything else within a pixel or two.
	var want_h := w * size.y / size.x
	if absf(h - want_h) > (h * 0.02 if view == "photo" else maxf(1.5, h * 0.01)):
		out.append(["error", "wrong shape: the canvas is %s, so a %d px wide image should be %d px tall (recommended %d × %d)" % [
			ratio(s), w, roundi(want_h), rec.x, rec.y]])
		return out
	# Size, against the recommended one.
	var scale := float(w) / rec.x
	if scale < 0.5:
		out.append(["error", "too small: at least %d × %d px (recommended %d × %d)" % [ceili(rec.x * 0.5), ceili(rec.y * 0.5), rec.x, rec.y]])
	elif scale < 0.99:
		out.append(["warn", "low resolution: %d × %d px; recommended %d × %d, or it will look soft" % [w, h, rec.x, rec.y]])
	elif scale > (4.0 if view == "keyart" else 2.0) + 0.01:
		var most := 4 if view == "keyart" else 2
		out.append(["warn", "very large: %d × %d px is plenty" % [rec.x * most, rec.y * most]])
	# What each view is printed on.
	var alpha := img.detect_alpha() != Image.ALPHA_NONE
	match view:
		"photo":
			if alpha:
				out.append(["warn", "%d%% of the photograph is transparent: the panel prints it whole, so keep the background in (a photograph is opaque)" % maxi(1, roundi(_transparent(img) * 100.0))])
		"card":
			if not alpha:
				out.append(["warn", "the drawing is opaque: leave the background transparent so it sits on the card's cream"])
			elif _edge_opacity(img) > 0.05:
				out.append(["warn", "%d%% of the canvas edge is opaque: is the background left in, or is the subject cut off?" % roundi(_edge_opacity(img) * 100.0)])
		"glyph":
			if not alpha:
				out.append(["error", "no transparency: a glyph is white on transparent (see the guide)"])
			elif _edge_opacity(img) > 0.05:
				out.append(["warn", "%d%% of the canvas edge is opaque: keep the glyph inside its 24-unit box" % roundi(_edge_opacity(img) * 100.0)])
			if alpha and (s["mode"] in PIECE_GLYPHS or bool(opts.get("tint", s["tint"]))) and _off_white(img) > 0.05:
				out.append(["warn", "the game prints a glyph in one colour: paint it flat white on transparent, or set \"tint\": false in art.json"])
	var bytes := FileAccess.get_file_as_bytes(path).size()
	if bytes > 8 * 1024 * 1024:
		out.append(["warn", "%.1f MB: export with compression or a smaller size" % (bytes / 1048576.0)])
	return out


## Share of the canvas edge that is opaque.
static func _edge_opacity(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var n := 0
	var opaque := 0
	var step := maxi(1, h / 256)
	for x in [0, w - 1]:
		for y in range(0, h, step):
			n += 1
			if img.get_pixel(x, y).a > 0.5:
				opaque += 1
	step = maxi(1, w / 512)
	for y in [0, h - 1]:
		for x in range(0, w, step):
			n += 1
			if img.get_pixel(x, y).a > 0.5:
				opaque += 1
	return float(opaque) / maxi(1, n)


## Share of the image that is not fully opaque, sampled.
static func _transparent(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var step := maxi(1, int(sqrt(float(w * h) / 16384.0)))
	var n := 0
	var clear := 0
	for y in range(0, h, step):
		for x in range(0, w, step):
			n += 1
			if img.get_pixel(x, y).a < 0.99:
				clear += 1
	return float(clear) / maxi(1, n)


## Share of the opaque pixels that are not white: colours, or greys that would print as a
## second, darker ink.
static func _off_white(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var step := maxi(1, int(sqrt(float(w * h) / 4096.0)))
	var n := 0
	var off := 0
	for y in range(0, h, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				n += 1
				if c.s > 0.2 or c.v < 0.8:
					off += 1
	return float(off) / maxi(1, n)


# --------------------------------------------------------------------------------------------
# Rendering
# --------------------------------------------------------------------------------------------

class Painter extends Node2D:
	var fn: Callable

	func _draw() -> void:
		if fn.is_valid():
			fn.call(self)


const GUIDE := Color(Palette.TEAL, 0.95)
const GUIDE_FILL := Color(Palette.TEAL, 0.1)
const ANCHOR := Palette.SIGNAL_RED
const NOTE := Color(Palette.MEDAL_GOLD, 0.95)
const GRID := Color(0.6, 0.7, 0.8, 0.14)
const SHADE := Color(0.0, 0.0, 0.0, 0.45)
const SHEET_BG := Color(0.035, 0.06, 0.1, 1.0)


func _needs_display() -> bool:
	if DisplayServer.get_name() == "headless":
		printerr("Rendering needs a display: run without --headless (on a Linux server: xvfb-run -a godot ...).")
		return false
	return true


func _open_viewport() -> void:
	if _vp != null:
		return
	_vp = SubViewport.new()
	_vp.disable_3d = true
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_vp.size = Vector2i(64, 64)
	root.add_child(_vp)


## Draws `fn(canvas_item)` (and `children`) into an image of `px` pixels.
func _capture(px: Vector2i, fn: Callable, children: Array = [], transparent := true) -> Image:
	_vp.size = px
	_vp.transparent_bg = transparent
	var p := Painter.new()
	p.fn = fn
	_vp.add_child(p)
	for c in children:
		p.add_child(c)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := _grab()
	_vp.remove_child(p)
	p.free()
	return img


func _grab() -> Image:
	var img := _vp.get_texture().get_image()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	if _vp.transparent_bg:
		unpremultiply(img)
	return img


## A transparent viewport holds colours multiplied by alpha; PNG wants them straight.
static func unpremultiply(img: Image) -> void:
	var data := img.get_data()
	for i in range(3, data.size(), 4):
		var a := data[i]
		if a == 0 or a == 255:
			continue
		var f := 255.0 / a
		data[i - 3] = mini(255, int(data[i - 3] * f + 0.5))
		data[i - 2] = mini(255, int(data[i - 2] * f + 0.5))
		data[i - 1] = mini(255, int(data[i - 1] * f + 0.5))
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)


static func _save(img: Image, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)


func _render(out: String, only: String) -> int:
	if not _needs_display():
		return 1
	_open_viewport()
	_ignore_in_editor(out)
	var was := Art.enabled
	Art.enabled = false
	var t0 := Time.get_ticks_msec()
	var sheets := {}
	var n_tpl := 0
	var n_ref := 0
	for s in ArtSlots.all():
		if only != "" and not String(s["id"]).begins_with(only):
			continue
		var px := ArtSlots.pixels(s["id"])
		var spec: Dictionary = s
		var tpl := await _capture(px, func(ci: CanvasItem) -> void: _template(ci, spec, px))
		_save(tpl, out.path_join("templates").path_join(s["id"] + ".png"))
		n_tpl += 1
		var refs: Array = await _references(s)
		for r in refs:
			_save(r[1], out.path_join("reference").path_join(s["id"] + String(r[0]) + ".png"))
			n_ref += 1
			if not sheets.has(s["cat"]):
				sheets[s["cat"]] = []
			sheets[s["cat"]].append([String(s["id"]).get_file() + String(r[0]), r[1]])
	for cat in sheets:
		var img: Image = await _sheet(ArtSlots.CATEGORIES[cat]["title"] + " · what the game shows today (reference)", sheets[cat])
		_save(img, out.path_join("sheets").path_join(cat + ".png"))
	_write(out.path_join("README.txt"), _kit_readme())
	if only == "":
		_write(out.path_join("SLOTS.md"), slots_md().replace("](../ART_GUIDE.md)", "](ART_GUIDE.md)"))
		_write(out.path_join("slots.csv"), slots_csv())
		var guide := FileAccess.get_file_as_string("res://docs/ART_GUIDE.md")
		if guide != "":
			_write(out.path_join("ART_GUIDE.md"), guide.replace("](art/SLOTS.md)", "](SLOTS.md)").replace("](art/slots.csv)", "](slots.csv)"))
	Art.enabled = was
	print("Art kit: %d templates, %d reference images and %d sheets in %s (%.1f s)." % [n_tpl, n_ref, sheets.size(),
		ProjectSettings.globalize_path(out), (Time.get_ticks_msec() - t0) / 1000.0])
	return 0


static func _kit_readme() -> String:
	return """Isles of Resistance art kit
===========================

ART_GUIDE.md   how plug-in art works: the views, palette, naming, delivery
SLOTS.md       every slot: file name, size, brief and prompts
slots.csv      the same as a spreadsheet for tracking production
templates/     one PNG per slot at the recommended size: the frame, margins and notes for
               its view. Put it on a layer above your picture; hide it before exporting.
reference/     what the game shows in the slot's place today, at the same size: the
               site's counter, the card's glyph, the drawn glyph, the drawn title scene.
sheets/        all references of a category on one page.

Deliver files named like the templates (e.g. structures/radar.png) into the game's art
folder (user://art, on Windows %APPDATA%\\Isles of Resistance\\art) and press F6 in a game
to reload. Photographs are opaque; recognition drawings and glyphs have transparent
backgrounds. Check a folder before handing it over:
  godot --headless --path <project> -s tools/art_kit.gd -- --check=<folder>
"""


# --------------------------------------------------------------------------------------------
# Templates
# --------------------------------------------------------------------------------------------

## A label with a dark outline; `right` puts its end at `pos` instead of its start.
func _text(ci: CanvasItem, pos: Vector2, text: String, fs: int, col := NOTE, right := false) -> void:
	if right:
		pos.x -= _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ci.draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, fs / 4), Color(0, 0, 0, 0.85))
	ci.draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func _dashed(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, width := 2.0, dash := 8.0) -> void:
	var n := maxi(1, int(a.distance_to(b) / dash))
	for i in range(0, n, 2):
		ci.draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(mini(i + 1, n)) / n), col, width)


static func _dashed_rect(ci: CanvasItem, r: Rect2, col: Color, width := 2.0, dash := 10.0) -> void:
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		_dashed(ci, c[i], c[(i + 1) % 4], col, width, dash)


static func _arrow(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, width := 3.0) -> void:
	ci.draw_line(a, b, col, width, true)
	var d := (b - a).normalized()
	var hs := maxf(8.0, width * 3.5)
	ci.draw_colored_polygon(PackedVector2Array([b + d * hs * 0.4, b - d * hs + d.orthogonal() * hs * 0.6, b - d * hs - d.orthogonal() * hs * 0.6]), col)


func _template(ci: CanvasItem, s: Dictionary, px: Vector2i) -> void:
	var size := Vector2(px)
	var fs := clampi(int(size.x / 26.0), 11, 30)
	match String(s["view"]):
		"photo":
			_tpl_photo(ci, size, fs)
		"card":
			_tpl_card(ci, s, size, fs)
		"glyph":
			_tpl_glyph(ci, s, size, fs)
		"portrait":
			_tpl_portrait(ci, size, fs)
		"keyart":
			_tpl_keyart(ci, s, size, fs)
	ci.draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(0.7, 0.75, 0.8, 0.9), false, 2.0)


## A site photograph: thirds, the margin the panel's print may crop, and the notes.
func _tpl_photo(ci: CanvasItem, size: Vector2, fs: int) -> void:
	for k in [1, 2]:
		ci.draw_line(Vector2(size.x * k / 3.0, 0), Vector2(size.x * k / 3.0, size.y), GRID, 1.0)
		ci.draw_line(Vector2(0, size.y * k / 3.0), Vector2(size.x, size.y * k / 3.0), GRID, 1.0)
	var safe := Rect2(size * 0.06, size * 0.88)
	_dashed_rect(ci, safe, GUIDE, 2.0, 12.0)
	_text(ci, safe.position + Vector2(10, fs + 8), "documentary photograph · 16:9 · opaque", fs)
	_text(ci, safe.position + Vector2(10, fs * 2.3 + 8), "daylight or dusk, no people posing, no text", fs)
	_text(ci, Vector2(safe.position.x + 10, safe.end.y - 12), "the whole site inside the line: the panel's print may crop the edges", fs, GUIDE)


## A recognition drawing: the clear margin, the centre lines, which way it faces, and the notes.
func _tpl_card(ci: CanvasItem, s: Dictionary, size: Vector2, fs: int) -> void:
	var clear := Rect2(size * 0.08, size * 0.84)
	_dashed_rect(ci, clear, GUIDE, 2.0, 12.0)
	var c := size * 0.5
	_dashed(ci, Vector2(c.x, clear.position.y), Vector2(c.x, clear.end.y), Color(GUIDE, 0.45), 1.5, 10.0)
	_dashed(ci, Vector2(clear.position.x, c.y), Vector2(clear.end.x, c.y), Color(GUIDE, 0.45), 1.5, 10.0)
	var plan := String(s["brief"]).contains("plan view")
	if plan:
		_arrow(ci, c + Vector2(0, size.y * 0.12), c - Vector2(0, size.y * 0.12), NOTE, 3.0)
		_text(ci, c + Vector2(12, -size.y * 0.12 + fs * 0.4), "nose", fs)
	else:
		_arrow(ci, c - Vector2(size.x * 0.1, 0), c + Vector2(size.x * 0.1, 0), NOTE, 3.0)
		_text(ci, c + Vector2(size.x * 0.1 + 14, fs * 0.4), "nose" if s["cat"] == "aircraft" else "bow", fs)
	_text(ci, clear.position + Vector2(10, fs + 8), "grey on cream · %s · deliver on transparent" % ("plan view, nose up" if plan else "side view, facing right"), fs)
	_text(ci, Vector2(clear.position.x + 10, clear.end.y - 12), "the whole subject inside the line; the card prints its own cream", fs, GUIDE)


## A glyph: the 24-unit box on its 32-unit canvas, and the notes.
func _tpl_glyph(ci: CanvasItem, s: Dictionary, size: Vector2, fs: int) -> void:
	var ppu: float = size.x / s["size"].x
	var c := size * 0.5
	var box := Rect2(c - Vector2(12, 12) * ppu, Vector2(24, 24) * ppu)
	ci.draw_rect(box, GUIDE_FILL)
	ci.draw_rect(box, GUIDE, false, 2.0)
	ci.draw_line(c - Vector2(ppu * 2.0, 0), c + Vector2(ppu * 2.0, 0), ANCHOR, 1.5)
	ci.draw_line(c - Vector2(0, ppu * 2.0), c + Vector2(0, ppu * 2.0), ANCHOR, 1.5)
	if s["mode"] in ["unit", "aircraft", "carrier"]:
		_arrow(ci, Vector2(box.end.x + ppu * 2.0, c.y + ppu * 4.0), Vector2(box.end.x + ppu * 2.0, c.y - ppu * 4.0), NOTE, 2.0)
	_text(ci, Vector2(4, 4 + fs), "24-unit box", fs, GUIDE)
	_text(ci, Vector2(4, size.y - 6), "white, one colour" if s["tint"] else "full colour", fs)


## A portrait: the square print's border (shaded), the eye line and the head.
func _tpl_portrait(ci: CanvasItem, size: Vector2, fs: int) -> void:
	# Art.draw_portrait's border is 8 % of the print's half-width.
	var b := size.x * 0.5 * 0.08
	ci.draw_rect(Rect2(0, 0, size.x, b), SHADE)
	ci.draw_rect(Rect2(0, size.y - b, size.x, b), SHADE)
	ci.draw_rect(Rect2(0, b, b, size.y - b * 2.0), SHADE)
	ci.draw_rect(Rect2(size.x - b, b, b, size.y - b * 2.0), SHADE)
	ci.draw_rect(Rect2(Vector2(b, b), size - Vector2(b, b) * 2.0), GUIDE, false, 2.0)
	var head := PackedVector2Array()
	for k in 49:
		var a := TAU * k / 48.0
		head.append(Vector2(size.x * (0.5 + 0.17 * cos(a)), size.y * (0.4 + 0.22 * sin(a))))
	for k in 48:
		if k % 2 == 0:
			ci.draw_line(head[k], head[k + 1], Color(GUIDE, 0.6), 1.5)
	_dashed(ci, Vector2(size.x * 0.25, size.y * 0.38), Vector2(size.x * 0.75, size.y * 0.38), NOTE, 2.0, 10.0)
	_text(ci, Vector2(size.x * 0.25, size.y * 0.38 - 6), "eyes", fs)
	_text(ci, Vector2(b + 6, b + 6 + fs), "printed square; border shaded", fs)


## Key art: the calm half behind the title, or the band the briefing banner crops.
func _tpl_keyart(ci: CanvasItem, s: Dictionary, size: Vector2, fs: int) -> void:
	if s["cat"] == "ui":
		ci.draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * 0.55, size.y)), SHADE)
		_text(ci, Vector2(size.x * 0.035, size.y * 0.12), "Title, story text and menu: keep this half calm and dark", fs * 2)
		_text(ci, Vector2(size.x * 0.035, size.y * 0.12 + fs * 3), "The image is scaled to cover the window and cropped to fit (16:9 shown)", fs)
		return
	# The briefing banner (848 × 150 on screen) crops a band across the middle.
	var band := size.x * 150.0 / 848.0
	var top := (size.y - band) * 0.5
	ci.draw_rect(Rect2(0, 0, size.x, top), SHADE)
	ci.draw_rect(Rect2(0, top + band, size.x, size.y - top - band), SHADE)
	ci.draw_rect(Rect2(2, top, size.x - 4, band), GUIDE, false, 3.0)
	_text(ci, Vector2(16, top + fs + 10), "briefing banner: only this band", fs)
	_text(ci, Vector2(16, size.y - 16), "campaign list thumbnail: the whole image", fs)


# --------------------------------------------------------------------------------------------
# References: what the game shows in a slot's place today, at the slot's size
# --------------------------------------------------------------------------------------------

## [[suffix, Image]] for a slot ([] where the game draws nothing in its place).
func _references(s: Dictionary) -> Array:
	var px := ArtSlots.pixels(s["id"])
	var size := Vector2(px)
	match String(s["view"]):
		"photo":
			return [["", await _capture(px, func(ci: CanvasItem) -> void: site_fallback(ci, s, size), [], false)]]
		"card":
			var cs := card_glyph(s)
			return [["", await _capture(px, func(ci: CanvasItem) -> void: card_fallback(ci, String(cs[0]), String(cs[1]), size), [], false)]]
		"glyph":
			return [["", await _capture(px, Callable(), [_glyph_node(s, px)])]]
		"keyart":
			if s["id"] == "ui/menu_background":
				return [["", await _capture(px, func(ci: CanvasItem) -> void: WaferScene.paint(ci, size), [], false)]]
	return []


## The selected-site panel without a photograph: the site's counter (for the ruins, a destroyed
## site's grey back) on the console's metal.
static func site_fallback(ci, s: Dictionary, size: Vector2) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, size), Palette.METAL_FOOT)
	var key: String = s["key"]
	var span := size.y * 0.5
	var c := size * 0.5
	if key == "ruin":
		Pieces.back(ci, c, span, "flak")
		return
	var foundry := key == "foundry"
	var kind := "city" if foundry or key.begins_with("city") else key
	Pieces.counter(ci, c + Vector2(0, span * 0.08), span, Pieces.material_for(kind, foundry), "foundry" if foundry else kind,
		StructureNode.counter_numbers(kind), span * 0.12, foundry)


## The card's mode and glyph kind for a recognition-drawing slot (see Art.card_key).
static func card_glyph(s: Dictionary) -> Array:
	var key: String = s["key"]
	if s["cat"] == "aircraft":
		return ["unit", key] if key == "interceptor" else ["enemy", key]
	if key.begins_with("landing_"):
		return ["ship", "landing"]
	if key.begins_with("ambient_"):
		return ["ship", "civil"]
	return ["ship", key] if key == "carrier" else ["unit", key]


## A recognition card's picture as the game prints it: the card's ground and its drawing, or the
## glyph large when there is none (RecognitionCard.draw_picture).
static func card_fallback(ci, mode: String, kind: String, size: Vector2) -> void:
	var r := Rect2(Vector2.ZERO, size)
	ci.draw_rect(r, Palette.PAPER_FOOT.darkened(0.06))
	var card := RecognitionCard.new()
	card.mode = mode
	card.kind = kind
	card.picture = Art.card_key(mode, kind)
	card.draw_picture(ci, r)
	card.free()


## The glyph a slot replaces, as an interface icon draws it: white when the game tints it.
static func _glyph_node(s: Dictionary, px: Vector2i) -> Node2D:
	var holder := Node2D.new()
	holder.scale = Vector2.ONE * (float(px.x) / s["size"].x)
	var ir := IconRect.new(String(s["key"]).get_file(), s["mode"], 32.0, 1.0)
	ir.size = Vector2(32, 32)
	if s["tint"]:
		ir.color = Color.WHITE
	holder.add_child(ir)
	return holder


## A contact sheet: every image of a category on one page with its name.
func _sheet(title: String, items: Array) -> Image:
	var cell := Vector2(176, 176)
	var widest := 1.0
	for it in items:
		var img: Image = it[1]
		widest = maxf(widest, float(img.get_width()) / img.get_height())
	if widest > 1.5:
		cell = Vector2(256, 144)
	var cols := clampi(int(1400.0 / (cell.x + 16)), 1, items.size())
	var rows := ceili(float(items.size()) / cols)
	var size := Vector2i(int(cols * (cell.x + 16) + 16), int(64 + rows * (cell.y + 34)))
	var texs: Array = []
	for it in items:
		texs.append(ImageTexture.create_from_image(it[1]))
	var font := _font
	var fn := func(ci: CanvasItem) -> void:
		ci.draw_rect(Rect2(Vector2.ZERO, Vector2(size)), SHEET_BG)
		ci.draw_string(font, Vector2(16, 40), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.9, 0.94, 0.97))
		for i in items.size():
			var o := Vector2(16 + (i % cols) * (cell.x + 16), 64 + (i / cols) * (cell.y + 34))
			var t: Texture2D = texs[i]
			var k := minf(2.0, minf(cell.x / t.get_width(), cell.y / t.get_height()))
			var sz := Vector2(t.get_width(), t.get_height()) * k
			ci.draw_rect(Rect2(o, cell), Color(1, 1, 1, 0.04))
			ci.draw_texture_rect(t, Rect2(o + (cell - sz) * 0.5, sz), false)
			ci.draw_string(font, o + Vector2(0, cell.y + 20), String(items[i][0]), HORIZONTAL_ALIGNMENT_LEFT, cell.x, 14, Color(0.6, 0.68, 0.77))
	return await _capture(size, fn, [], false)


# --------------------------------------------------------------------------------------------
# --compare
# --------------------------------------------------------------------------------------------

func _compare(dir: String, out: String) -> int:
	if not _needs_display():
		return 1
	if not DirAccess.dir_exists_absolute(dir):
		printerr("No such folder: ", dir)
		return 1
	_open_viewport()
	var files: Array = []
	_list(dir, "", files)
	var keys: Array = []
	for rel in files:
		if not Art.EXTS.has(String(rel).get_extension().to_lower()):
			continue
		var key := String(rel).get_basename().to_lower()
		if ArtSlots.parse(key)["error"] == "" and not keys.has(key):
			keys.append(key)
	keys.sort()
	if keys.is_empty():
		printerr("No art found in ", dir)
		return 1
	_ignore_in_editor(out)
	var was_dirs := Art.extra_dirs.duplicate()
	var was_real := Defs.real
	Art.extra_dirs = [dir]
	Art.standard_dirs = false
	var sheets := {}
	for key in keys:
		var p := ArtSlots.parse(key)
		var s := ArtSlots.spec(p["slot"])
		Defs.real = p["real"]
		Art.rescan()
		var pair: Array = []
		for use_art in [false, true]:
			Art.enabled = use_art
			pair.append(await _in_game(s, key))
		Art.enabled = true
		if not sheets.has(s["cat"]):
			sheets[s["cat"]] = []
		sheets[s["cat"]].append([key + " · without", pair[0]])
		sheets[s["cat"]].append([key + " · with", pair[1]])
	for cat in sheets:
		var img: Image = await _sheet(ArtSlots.CATEGORIES[cat]["title"] + " · the game without and with the new art", sheets[cat])
		_save(img, out.path_join(cat + ".png"))
	Defs.real = was_real
	Art.extra_dirs = was_dirs
	Art.standard_dirs = true
	Art.rescan()
	print("Compared %d images; sheets in %s" % [keys.size(), ProjectSettings.globalize_path(out)])
	return 0


## How the game shows the slot of `key` (Art.enabled decides whether the new art is used), at
## the slot's recommended size.
func _in_game(s: Dictionary, key: String) -> Image:
	var px := ArtSlots.pixels(s["id"])
	var size := Vector2(px)
	var t := Art.tex(key) if Art.enabled else null
	match String(s["view"]):
		"photo":
			var fn := func(ci: CanvasItem) -> void:
				if t != null:
					ci.draw_texture_rect(t, Rect2(Vector2.ZERO, size), false)
				else:
					site_fallback(ci, s, size)
			return await _capture(px, fn, [], false)
		"card":
			var cs := card_glyph(s)
			var fn := func(ci: CanvasItem) -> void:
				ci.draw_rect(Rect2(Vector2.ZERO, size), Palette.PAPER_FOOT.darkened(0.06))
				if t != null:
					ci.draw_texture_rect(t, Rect2(Vector2.ZERO, size), false)
				else:
					card_fallback(ci, String(cs[0]), String(cs[1]), size)
			return await _capture(px, fn, [], false)
		"glyph":
			var bg := func(ci: CanvasItem) -> void: ci.draw_rect(Rect2(Vector2.ZERO, size), Palette.METAL_FOOT)
			return await _capture(px, bg, [_glyph_node(s, px)], false)
		"portrait":
			var a := size * 0.5
			var fn := func(ci: CanvasItem) -> void:
				ci.draw_rect(Rect2(Vector2.ZERO, size), Palette.METAL_FOOT)
				if t == null or not Art.draw_portrait(ci, key, a, size.x * 0.5 - 4.0, Defs.PLAYER_COLOR, 1.0):
					Icons.emblem(ci, "lantern", a, size.x / 48.0, Defs.PLAYER_COLOR)
			return await _capture(px, fn, [], false)
	# Key art: the picture itself, or the drawn title scene in its place.
	var fn := func(ci: CanvasItem) -> void:
		if t != null:
			ci.draw_texture_rect(t, Rect2(Vector2.ZERO, size), false)
		elif s["id"] == "ui/menu_background":
			WaferScene.paint(ci, size)
		else:
			ci.draw_rect(Rect2(Vector2.ZERO, size), Palette.METAL_FOOT)
	return await _capture(px, fn, [], false)
