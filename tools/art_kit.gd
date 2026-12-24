extends SceneTree
## The art kit: turns the slot catalogue (Scripts/view/ArtSlots.gd) into what an artist needs and
## checks what comes back. The conventions are in docs/ART_GUIDE.md.
##
##   godot --headless --path . -s tools/art_kit.gd -- --docs
##       Writes docs/art/SLOTS.md (every slot: file name, size, anchor, brief and ready-made
##       prompts) and docs/art/slots.csv (the same as a production tracker).
##   godot --path . -s tools/art_kit.gd -- --render[=<folder>] [--only=<prefix>]
##       Templates (guides at the right size, with the anchor and footprint), reference renders of
##       the current procedural art, and contact sheets. Default folder: art_kit/ in the project.
##       Needs a display; on a Linux server run it under xvfb-run.
##   godot --headless --path . -s tools/art_kit.gd -- --check[=<folder>] [--strict] [--report=<file>]
##       Checks a folder of art: names, sizes, transparency, strips and art.json. Without a folder
##       it checks the folders the game loads. Exits with 1 on errors (with --strict, on warnings).
##   godot --path . -s tools/art_kit.gd -- --compare=<folder> [--out=<folder>]
##       Sheets of the procedural art next to the art in <folder>, drawn the way the game draws it.

const USAGE := """Art kit for Isles of Resistance (see docs/ART_GUIDE.md)
  --docs[=<folder>]            write SLOTS.md and slots.csv (default docs/art)
  --render[=<folder>]          templates, references and sheets (default art_kit; needs a display)
  --only=<prefix>              with --render: only slots starting with this, e.g. structures/ or aircraft/bomber
  --check[=<folder>]           check a folder of art (default: the folders the game loads)
  --strict                     with --check: fail on warnings too
  --report=<file>              with --check: also write the report to a file
  --compare=<folder>           procedural art next to the art in <folder> (needs a display)
  --out=<folder>               with --compare: where to write the sheets (default art_kit/compare)"""

const DOCS_DIR := "res://docs/art"
const KIT_DIR := "res://art_kit"

# --------------------------------------------------------------------------------------------
# Production order and prompts
# --------------------------------------------------------------------------------------------

## Production order: 1 = what every player sees first, 2 = the core cast, 3 = finishing touches.
const PRIORITY := {"structures": 1, "terrain": 1, "aircraft": 1, "ui": 1, "ships": 2, "fx": 2, "icons": 2,
	"portraits": 2, "decals": 3, "missions": 3}
const PRIORITY_SLOTS := {
	"structures/lab": 3, "structures/decoy": 2, "structures/ewar": 2, "structures/laser": 2, "structures/bunker": 2,
	"structures/missile": 2, "structures/ruin": 2,
	"aircraft/decoy": 2, "aircraft/jammer": 2, "aircraft/aew": 2, "aircraft/stealth": 2, "aircraft/gunship": 2,
	"terrain/ocean": 2, "terrain/mainland": 2,
	"ships/ambient_container": 3, "ships/ambient_tanker": 3, "ships/ambient_cutter": 3, "ships/ambient_ferry": 3,
	"ships/ambient_fishing": 3,
}

## The look every prompt starts from.
const STYLE := "Game art for a strategy game about defending an island at night. Stylized realism with clean, readable shapes and crisp silhouettes, like a finely detailed miniature diorama: matte materials, cool blue-grey shadows, small glowing accent lights (teal {teal} for the defenders, red {red} for the attackers). Subtle painterly texture, no photographic noise."

## The style prefix with the palette's colours filled in.
static func style() -> String:
	return STYLE.format(Palette.hexes())


## What each category's prompt says about the camera and the frame.
const FRAMING := {
	"structures": "Orthographic top-down three-quarter view, as in classic top-down strategy games: the ground seen from high above, roofs and the front (south-facing) walls visible, vertical edges perfectly vertical and parallel, no perspective. A single site, centered: it stands on its own irregular pad of ground on a hexagonal plot (pointed at the top and bottom) in the lower part of the image, and its tall parts rise toward the top. The whole site is visible, nothing is cut off.",
	"aircraft": "Plan view from directly above, as a game sprite: flying straight and level with the nose pointing right, centered, the whole aircraft visible with a small margin.",
	"ships": "Plan view from directly above, as a game sprite: the bow pointing right, centered, the whole hull visible with a small margin.",
	"terrain": "Top-down ground texture for a strategy game map, seen from directly above, evenly lit by soft daylight with no cast shadows (the game darkens it to night).",
	"decals": "Top-down game decal, a mark on the ground seen from directly above, centered, soft edges fading out.",
	"fx": "Game visual effect, one key frame seen from a high top-down game camera, centered.",
	"icons": "Game UI icon, centered with a small margin, a bold simplified shape with a dark outline, readable at 24 pixels, lit from the upper left.",
	"portraits": "Character portrait for a strategy game's dialogue window, painterly realism in a graphic-novel style. Head and shoulders in a square frame, the face centered slightly above the middle (the game crops it to a circle), dramatic low-key lighting, dark softly blurred background.",
	"ui": "Key art for a strategy game's title screen, painterly digital illustration, cinematic night lighting with neon accents in teal, red and gold.",
	"missions": "Mission key art for a strategy game, painterly digital illustration, cinematic lighting, 16:9.",
}

## What each category's prompt says last: the background and what to leave out.
const FINISH := {
	"structures": "Night: soft moonlight from the upper left, shadows falling to the lower right, small glowing lights. Isolated on a plain flat mid-grey background, nothing around the plot.",
	"aircraft": "Matte military finish with panel lines, no bright lights. Isolated on a plain flat mid-grey background: no ground, no shadow, no contrails, no motion blur.",
	"ships": "Night: deck lights, a red navigation light on the upper side and a green one on the lower. Isolated on a plain flat mid-grey background: no water, no wake, no shadow.",
	"terrain": "Even detail across the whole image with no focal object, no horizon, no border.",
	"decals": "On a plain white background, nothing else.",
	"fx": "On a plain black background, nothing else in the frame.",
	"icons": "On a plain flat mid-grey background.",
	"portraits": "An invented person: not the likeness of any real individual.",
	"ui": "",
	"missions": "Keep the main action in the middle horizontal third (the briefing banner shows a strip across the middle). No identifiable real buildings.",
}

const NEGATIVE := "text, letters, numbers, logo, watermark, signature, flag, national insignia, roundel, brand name, border, frame, cropped, blurry, low contrast, washed out, oversaturated, photographic noise, lens flare"
const NEGATIVE_EXTRA := {
	"structures": "perspective, vanishing point, isometric angle, horizon, sky, surrounding landscape, other buildings, people",
	"aircraft": "perspective, side view, tilted, ground, water, cast shadow, contrails, clouds",
	"ships": "perspective, side view, tilted, water, waves, wake, cast shadow",
	"terrain": "objects, buildings, horizon, sky, vignette, strong shadows, perspective",
	"decals": "ground texture, grass, buildings, perspective",
	"fx": "ground, buildings, aircraft, perspective",
	"icons": "photo, texture, background scene, perspective, clutter",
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
	var framing: String = FRAMING.get(cat, "")
	var finish: String = FINISH.get(cat, "")
	match cat:
		"terrain":
			if s["key"] == "ocean":
				framing = "Seamless tileable texture, seen from directly above, the left and right edges and the top and bottom edges continuing into each other."
				finish = "No objects, no foam lines, nothing that repeats visibly."
		"icons":
			if s["tint"]:
				framing = "Flat monochrome UI glyph, centered with a small margin, bold and simple, readable at 16 pixels."
				finish = "A pure white shape on a plain black background, no shading, no gradients."
			elif s["mode"] == "structure":
				subject += " Teal (%s) accents." % Palette.hexes()["teal"]
			elif s["mode"] == "unit":
				subject += " Seen from above, teal (%s) accents." % Palette.hexes()["teal"]
			else:
				subject += " Seen from directly above, red (%s) accents." % Palette.hexes()["red"]
		"ui":
			if s["key"] == "logo":
				return "Game logo on a transparent background: %s Clean vector look, crisp edges, no background, no scene." % subject
	var parts: Array = []
	if cat in ["structures", "aircraft", "ships", "decals", "fx", "portraits"]:
		parts.append(style())
	parts.append(framing)
	parts.append(subject)
	if finish != "":
		parts.append(finish)
	return " ".join(parts).strip_edges()


## The prompt for a structure's damage state ("damaged", "critical", "ruin"), to use with the
## intact image as the starting point.
static func state_prompt(s: Dictionary, state: String) -> String:
	var text: String = ArtSlots.DAMAGE[state]
	var own: String = s.get("damage", "")
	if own != "" and state != "ruin":
		text += " " + own
	return "%s %s Keep the camera, the plot and the light exactly as in the intact image. Isolated on a plain flat mid-grey background." % [style(), text]


## Where the game blinks an aircraft's navigation lights: half the wingspan in units (0: none;
## the stealth fighter shows none).
static func wingspan(s: Dictionary) -> float:
	if s["cat"] != "aircraft" or s["key"] == "stealth":
		return 0.0
	return float(AircraftNode.WINGSPAN.get(String(s["key"]), 0.0))


static func negative(s: Dictionary) -> String:
	if s["id"] == "ui/logo":
		return "watermark, signature, flag, background scene, blurry, distorted letters, misspelled words, extra words"
	var extra: String = NEGATIVE_EXTRA.get(String(s["cat"]), "")
	if s["tint"]:
		extra += ", colour, gradient, shading, 3D"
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


static func _anchor_px(s: Dictionary) -> Vector2i:
	var a: Vector2 = s["anchor"] * s["ppu"]
	return Vector2i(roundi(a.x), roundi(a.y))


# --------------------------------------------------------------------------------------------
# --docs
# --------------------------------------------------------------------------------------------

func _docs(dir: String) -> int:
	var ok := _write(dir.path_join("SLOTS.md"), slots_md()) and _write(dir.path_join("slots.csv"), slots_csv())
	print("Wrote %s/SLOTS.md and slots.csv: %d slots." % [ProjectSettings.globalize_path(dir), ArtSlots.all().size()])
	return 0 if ok else 1


## The optional files a slot takes besides its plain image, as a sentence.
static func _optional(s: Dictionary) -> String:
	var key: String = s["key"]
	var parts: Array = []
	for st in s["states"]:
		parts.append("`%s_%s`" % [key, st])
	if s["extras"].has("anim"):
		parts.append("`%s_anim` (a looping strip of frames)" % key)
	if s["extras"].has("lights"):
		parts.append("`%s_lights` (an additive glow layer)" % key)
	if s["facing"]:
		parts.append("`%s_f0` … `%s_f5` (one per direction of the water; otherwise the game mirrors the image for water to the west)" % [key, key])
	if s["variants"] > 1:
		parts.append("`%s_2` … `%s_%d` (variations, picked per hex)" % [key, key, s["variants"]])
	return ", ".join(parts)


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
	L.append("Every picture the game can take from an image file instead of drawing it itself. [ART_GUIDE.md](../ART_GUIDE.md) explains the conventions (projection, light, palette, anchors, naming, delivery); this list gives each slot's file name, size, anchor and brief, with a ready-made prompt for image generators and the category's negative prompt. [slots.csv](slots.csv) holds the same data as a spreadsheet for tracking production.")
	L.append("")
	L.append("Sizes are at the recommended scale. Any scale from %d to %d pixels per world unit works as long as the aspect ratio matches; the anchor scales with it. Priority 1 is what every player sees first." % [int(ArtSlots.PPU_MIN), int(ArtSlots.PPU_MAX)])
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
	L.append("**Style prefix** (the start of every prompt for map art and portraits):")
	L.append("")
	L.append("```text")
	L.append(style())
	L.append("```")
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
			if cat in ["ui", "missions"]:
				L.append("Canvas **%s px**." % _px(first))
			else:
				var a := _anchor_px(first)
				L.append("Canvas %d × %d world units at %d px per unit: **%s px**, anchor (%d, %d) units = **(%d, %d) px**." % [
					int(first["size"].x), int(first["size"].y), int(first["ppu"]), _px(first), int(first["anchor"].x), int(first["anchor"].y), a.x, a.y])
		else:
			L.append("Canvas and anchor vary by slot (listed with each one), at %d px per unit." % int(first["ppu"]))
		L.append("")
		L.append("- **View:** %s" % ArtSlots.VIEWS[c["view"]])
		L.append("- **In the game:** %s" % c["shown"])
		match cat:
			"structures":
				L.append("- **Anchor:** the centre of the hex the site stands on. The hexagon is 59 × 68 units (236 × 272 px); tall parts rise above it and may overlap the hexes behind.")
				L.append("- **Optional files:** `_damaged` and `_critical` (otherwise the game draws scorch marks and smoke on the plain image), `_ruin` (what is left), `_anim` (a looping strip, e.g. a turning antenna), `_lights` (an additive glow layer that pulses). Coastal sites also take facing variants.")
				L.append("- **Damage states:** start from the finished intact image (paint over it, or image-to-image at 40–60% strength) so the layout stays put. The prompts, for every structure:")
				for st in ["damaged", "critical", "ruin"]:
					L.append("")
					L.append("  `_%s`:" % st)
					L.append("")
					L.append("  ```text")
					L.append("  " + state_prompt({}, st))
					L.append("  ```")
			"terrain":
				L.append("- **Mapping:** the hexagon (corner radius 34.5 units, centered) is cut out of the tile; pixels outside it are not shown. Up to %d variations per terrain (`_2` … `_%d`) break up repetition." % [c.get("variants", 1), c.get("variants", 1)])
			"fx":
				L.append("- **Strip:** frames side by side, left to right, each frame the size given. The game plays the strip once over the effect's duration (or at `fps` from art.json).")
			"icons":
				L.append("- **Masks:** glyphs and emblems are white on transparent; the game colours them. Everything else is in full colour.")
			"portraits":
				L.append("- **Crop:** the game crops the square to the circle that fits inside it and draws a ring in the faction colour.")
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
	var own_canvas: bool = not ArtSlots.CATEGORIES[s["cat"]].has("size") or s["id"] == "terrain/ocean"
	if own_canvas and not s["cat"] in ["ui", "missions"]:
		var a := _anchor_px(s)
		facts.append("canvas %d × %d units, anchor (%d, %d) px" % [int(s["size"].x), int(s["size"].y), a.x, a.y])
	facts.append("aspect %s" % ratio(s))
	L.append("File `%s.png`, **%s px**%s. %s." % [s["id"], _px(s), " per frame" if s["strip"] else "", ", ".join(facts)])
	var opt := _optional(s)
	if opt != "":
		L.append("Optional: %s." % opt)
	L.append("")
	L.append(String(s["brief"]))
	if s["tint"]:
		L.append("")
		L.append("Mask: white (greys for detail) on transparent; the game colours it.")
	var span := wingspan(s)
	if span > 0.0:
		L.append("")
		L.append("Wingtips %d units (%d px) either side of the centre line and %d px behind the centre: the game blinks the navigation lights there (red above, green below), so paint none." % [
			int(span), roundi(span * s["ppu"]), roundi(4.0 * s["ppu"])])
	if String(s.get("damage", "")) != "":
		L.append("")
		L.append(String(s["damage"]))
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
	rows.append(["slot", "category", "name", "campaign_name", "file", "width_px", "height_px", "anchor_x_px", "anchor_y_px",
		"aspect", "per_frame", "optional_files", "priority", "status", "artist", "notes", "brief", "campaign_brief", "prompt",
		"campaign_prompt", "negative_prompt"])
	for s in ArtSlots.all():
		var p := ArtSlots.pixels(s["id"])
		var a := _anchor_px(s)
		var has_real := String(s["real"]) != ""
		rows.append([s["id"], s["cat"], s["name"], s["real_name"], String(s["id"]) + ".png", p.x, p.y, a.x, a.y, ratio(s),
			"yes" if s["strip"] else "", _optional(s).replace("`", ""), priority(s["id"]), "todo", "", "", s["brief"], s["real"],
			prompt(s), prompt(s, true) if has_real else "", negative(s)])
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
## Categories whose images must be cut out (transparent around the subject).
const CUTOUT := ["structures", "aircraft", "ships", "decals", "fx", "icons"]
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
			if not failed and not p["real"] and p["state"] == "" and p["facing"] < 0 and p["variant"] == 1:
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
	lines.append("Coverage (plain images):")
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
			elif opt == "grade" and not ["night", "none"].has(j[k][opt]):
				out.append(["warn", "\"%s\": \"grade\" is \"night\" or \"none\"" % k])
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
	var w := img.get_width()
	var h := img.get_height()
	var size: Vector2 = s["size"]
	var rec := ArtSlots.pixels(p["slot"])
	# Strips: frames side by side.
	var strip: bool = s["strip"] or p["state"] == "anim"
	var frames := 1
	if strip:
		frames = maxi(1, int(opts["frames"])) if opts.has("frames") else maxi(1, roundi((float(w) / h) / (size.x / size.y)))
		if w % frames != 0:
			out.append(["warn", "%d px is not a whole number of %d frames" % [w, frames]])
		if frames < 2:
			out.append(["warn", "only one frame: put the frames side by side, left to right, each %d × %d px" % [rec.x, rec.y]])
	var fw := float(w) / frames
	var want_h := fw * size.y / size.x
	if absf(h - want_h) > maxf(1.5, h * 0.01):
		out.append(["error", "wrong shape: the canvas is %s (%d:%d units), so a %d px wide %s should be %d px tall (recommended %d × %d)" % [
			ratio(s), int(size.x), int(size.y), roundi(fw), "frame" if strip else "image", roundi(want_h), rec.x, rec.y]])
		return out
	var ppu := float(h) / size.y
	if s["cat"] in ["ui", "missions"]:
		if ppu < 0.5:
			out.append(["error", "too small: at least %d × %d px" % [rec.x / 2, rec.y / 2]])
		elif ppu < 0.99:
			out.append(["warn", "smaller than the recommended %d × %d px: it will look soft on large screens" % [rec.x, rec.y]])
		elif ppu > 4.0:
			out.append(["warn", "very large; %d × %d px is plenty" % [rec.x * 2, rec.y * 2]])
	elif ppu < 1.0:
		out.append(["error", "too small: %.1f px per unit; at least %d (recommended %d × %d px)" % [ppu, int(ArtSlots.PPU_MIN), rec.x, rec.y]])
	elif ppu < ArtSlots.PPU_MIN - 0.01:
		out.append(["warn", "low resolution: %.1f px per unit; recommended %d × %d px" % [ppu, rec.x, rec.y]])
	elif ppu > ArtSlots.PPU_MAX + 0.01:
		out.append(["warn", "very large: %.1f px per unit; %d × %d px is enough" % [ppu, rec.x, rec.y]])
	# Transparency.
	var alpha := img.detect_alpha() != Image.ALPHA_NONE
	var slot: String = p["slot"]
	var overlay := slot in ["terrain/deep", "terrain/shallow"]
	if CUTOUT.has(s["cat"]) or slot == "ui/logo":
		if not alpha and p["state"] != "lights":
			out.append(["error", "no transparency: cut the subject out of its background (see the guide)"])
		elif alpha:
			var edge := _edge_opacity(img, frames)
			if edge > 0.05:
				out.append(["warn", "%d%% of the canvas edge is opaque: is the background left in, or is the subject cut off?" % roundi(edge * 100.0)])
	elif overlay and not alpha:
		out.append(["warn", "the water tiles are overlays on the animated sea: give them 35–65% opacity"])
	elif s["cat"] == "terrain" and not overlay and slot != "terrain/ocean" and alpha:
		var holes := _hex_holes(img)
		if holes > 0.02:
			out.append(["warn", "%d%% of the hexagon is transparent: the sea will show through" % roundi(holes * 100.0)])
	if slot == "terrain/ocean":
		var seam := _seam(img)
		if seam > 0.0:
			out.append(["warn", "the edges do not wrap (difference %.2f): it must tile seamlessly" % seam])
	# Masks the game colours.
	if s["cat"] == "icons" and bool(opts.get("tint", s["tint"])):
		var sat := _saturation(img)
		if sat > 0.2:
			out.append(["warn", "the game colours this icon: paint it white (greys for shading) on transparent, or set \"tint\": false in art.json"])
	var bytes := FileAccess.get_file_as_bytes(path).size()
	if bytes > 8 * 1024 * 1024:
		out.append(["warn", "%.1f MB: export with compression or a smaller size" % (bytes / 1048576.0)])
	return out


## Share of the canvas edge (and of frame borders in a strip) that is opaque.
static func _edge_opacity(img: Image, frames: int) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var cols: Array = [0, w - 1]
	var fw := w / maxi(1, frames)
	for k in range(1, frames):
		cols.append(k * fw - 1)
		cols.append(k * fw)
	var n := 0
	var opaque := 0
	var step := maxi(1, h / 256)
	for x in cols:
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


## Share of the hexagon (as the map cuts it from a terrain tile) that is transparent.
static func _hex_holes(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var sp := ArtSlots.spec("terrain/plains")
	var scale: float = h / sp["size"].y
	var c: Vector2 = sp["anchor"] * scale
	var r := 33.0 * scale
	var n := 0
	var holes := 0
	var step := maxi(1, h / 96)
	for y in range(0, h, step):
		for x in range(0, w, step):
			var d := Vector2(x, y) - c
			# Pointy-top hexagon of corner radius r.
			if absf(d.x) > r * 0.866 or absf(d.y) + absf(d.x) * 0.57735 > r:
				continue
			n += 1
			if img.get_pixel(x, y).a < 0.95:
				holes += 1
	return float(holes) / maxi(1, n)


## How badly a texture's opposite edges disagree, beyond its own pixel-to-pixel variation
## (0 when it wraps well).
static func _seam(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var across := 0.0
	var inside := 0.0
	for y in h:
		across += _cdiff(img.get_pixel(0, y), img.get_pixel(w - 1, y))
		inside += _cdiff(img.get_pixel(w / 2, y), img.get_pixel(w / 2 - 1, y))
	for x in w:
		across += _cdiff(img.get_pixel(x, 0), img.get_pixel(x, h - 1))
		inside += _cdiff(img.get_pixel(x, h / 2), img.get_pixel(x, h / 2 - 1))
	across /= float(w + h)
	inside /= float(w + h)
	var excess := across - maxf(0.04, inside * 2.5)
	return across if excess > 0.0 else 0.0


static func _cdiff(a: Color, b: Color) -> float:
	return (absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)) / 3.0


## Mean saturation of the opaque pixels.
static func _saturation(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var step := maxi(1, int(sqrt(float(w * h) / 4096.0)))
	var n := 0
	var total := 0.0
	for y in range(0, h, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				n += 1
				total += c.s
	return total / maxi(1, n)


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
const OCEAN_BG := Color(0.012, 0.035, 0.08, 1.0)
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
		var img: Image = await _sheet(ArtSlots.CATEGORIES[cat]["title"] + " · current procedural art (reference)", sheets[cat])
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

ART_GUIDE.md   how plug-in art works: projection, light, palette, naming, delivery
SLOTS.md       every slot: file name, size, anchor, brief and prompts
slots.csv      the same as a spreadsheet for tracking production
templates/     one PNG per slot at the recommended size: canvas, anchor, footprint and
               notes. Put it on a layer above your painting; hide it before exporting.
reference/     the game's current procedural art for each slot, at the same size and
               anchor (structures also _damaged, _critical and _ruin). Match the
               footprint and scale; improve everything else.
sheets/        all references of a category on one page.

Deliver PNGs with transparency, named like the templates (e.g. structures/radar.png),
into the game's art folder (user://art, on Windows %APPDATA%\\Isles of Resistance\\art)
and press F6 in a game to reload. Check a folder before handing it over:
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


static func _arrow(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, width := 3.0) -> void:
	ci.draw_line(a, b, col, width, true)
	var d := (b - a).normalized()
	var hs := maxf(8.0, width * 3.5)
	ci.draw_colored_polygon(PackedVector2Array([b + d * hs * 0.4, b - d * hs + d.orthogonal() * hs * 0.6, b - d * hs - d.orthogonal() * hs * 0.6]), col)


static func _hex(center: Vector2, r: float) -> PackedVector2Array:
	return Hex.corners(center, r)


## Darkens everything outside a pointy-top hexagon (two simple polygons, split down the middle).
static func _shade_outside_hex(ci: CanvasItem, px: Vector2, c: Vector2, r: float, col: Color) -> void:
	var dx := r * 0.8660254
	ci.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(c.x, 0), Vector2(c.x, c.y - r), Vector2(c.x - dx, c.y - r * 0.5),
		Vector2(c.x - dx, c.y + r * 0.5), Vector2(c.x, c.y + r), Vector2(c.x, px.y), Vector2(0, px.y)]), col)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(c.x, 0), Vector2(px.x, 0), Vector2(px.x, px.y), Vector2(c.x, px.y),
		Vector2(c.x, c.y + r), Vector2(c.x + dx, c.y + r * 0.5), Vector2(c.x + dx, c.y - r * 0.5), Vector2(c.x, c.y - r)]), col)


## Darkens everything outside a circle (two simple polygons, split down the middle).
static func _shade_outside_circle(ci: CanvasItem, px: Vector2, c: Vector2, r: float, col: Color) -> void:
	var left := PackedVector2Array([Vector2(0, 0), Vector2(c.x, 0)])
	var right := PackedVector2Array([Vector2(px.x, 0), Vector2(px.x, px.y), Vector2(c.x, px.y)])
	for k in 33:
		var a := -PI * 0.5 - PI * k / 32.0
		left.append(c + Vector2(cos(a), sin(a)) * r)
	left.append_array(PackedVector2Array([Vector2(c.x, px.y), Vector2(0, px.y)]))
	for k in 33:
		var a := PI * 0.5 - PI * k / 32.0
		right.append(c + Vector2(cos(a), sin(a)) * r)
	right.append(Vector2(c.x, 0))
	ci.draw_colored_polygon(left, col)
	ci.draw_colored_polygon(right, col)


func _template(ci: CanvasItem, s: Dictionary, px: Vector2i) -> void:
	var size := Vector2(px)
	var ppu: float = size.x / s["size"].x
	var a: Vector2 = s["anchor"] * ppu
	var fs := clampi(int(size.x / 26.0), 11, 30)
	var cat: String = s["cat"]
	var key: String = s["key"]
	# A light grid every 8 units shows the scale.
	if not cat in ["ui", "missions"]:
		var step := 8.0 * ppu
		var x := fmod(a.x, step)
		while x < size.x:
			ci.draw_line(Vector2(x, 0), Vector2(x, size.y), GRID, 1.0)
			x += step
		var y := fmod(a.y, step)
		while y < size.y:
			ci.draw_line(Vector2(0, y), Vector2(size.x, y), GRID, 1.0)
			y += step
	match cat:
		"structures":
			_tpl_structure(ci, s, size, ppu, a, fs)
		"aircraft", "ships":
			var r: float = minf(s["size"].x, s["size"].y) * 0.5 * ppu
			if cat == "aircraft":
				for k in 48:
					if k % 2 == 0:
						ci.draw_arc(a, r - 2.0, TAU * k / 48.0, TAU * (k + 1) / 48.0, 4, GUIDE, 2.0, true)
				_text(ci, Vector2(6, size.y - 8), "stay inside the circle: it rotates", fs, GUIDE)
				var span := wingspan(s)
				if span > 0.0:
					for side in [-1.0, 1.0]:
						var p := a + Vector2(-4.0, span * side) * ppu
						ci.draw_arc(p, ppu * 2.0, 0, TAU, 24, Color(1.0, 0.35, 0.35) if side < 0.0 else Color(0.4, 1.0, 0.5), 2.0, true)
					_text(ci, a + Vector2(-4.0, -span) * ppu + Vector2(ppu * 3.0, fs * 0.4), "wingtip (nav light)", fs)
			_arrow(ci, a + Vector2(r * 0.35, 0), a + Vector2(r * 0.85, 0), NOTE, 3.0)
			_text(ci, a + Vector2(r * 0.35, -10), "nose" if cat == "aircraft" else "bow", fs)
		"terrain":
			if key == "ocean":
				_text(ci, Vector2(12, 12 + fs), "seamless: the left and right edges, and the top and", fs)
				_text(ci, Vector2(12, 12 + fs * 2.3), "bottom edges, must continue into each other", fs)
				_dashed(ci, Vector2(size.x * 0.5, 0), Vector2(size.x * 0.5, size.y), Color(GRID, 0.4), 2.0, 16.0)
				_dashed(ci, Vector2(0, size.y * 0.5), Vector2(size.x, size.y * 0.5), Color(GRID, 0.4), 2.0, 16.0)
			else:
				var r := 34.5 * ppu
				_shade_outside_hex(ci, size, a, r, SHADE)
				var pts := _hex(a, r)
				pts.append(pts[0])
				ci.draw_polyline(pts, GUIDE, 2.0, true)
				_text(ci, Vector2(6, 6 + fs), "only the hexagon is shown", fs)
				var note := "35–65% opacity overlay" if key in ["deep", "shallow"] else "daylight colours: the game grades to night"
				_text(ci, Vector2(6, size.y - 8), note, fs)
		"decals":
			var r: Vector2 = s["size"] * ppu * 0.42
			var pts := PackedVector2Array()
			for k in 49:
				pts.append(a + Vector2(cos(TAU * k / 48.0) * r.x, sin(TAU * k / 48.0) * r.y))
			ci.draw_polyline(pts, GUIDE, 2.0, true)
			_text(ci, Vector2(4, 4 + fs), "soft edges, transparent", fs)
		"fx":
			ci.draw_arc(a, size.x * 0.25, 0, TAU, 48, GUIDE, 2.0, true)
			_text(ci, Vector2(6, 6 + fs), "one frame: %d × %d px" % [px.x, px.y], fs)
			_text(ci, Vector2(6, size.y - 8), "strip: frames side by side →", fs)
		"icons":
			ci.draw_arc(a, 14.0 * ppu, 0, TAU, 48, GUIDE, 2.0, true)
			_text(ci, Vector2(4, 4 + fs), "keep inside the circle", fs)
			_text(ci, Vector2(4, size.y - 6), "white on transparent" if s["tint"] else "full colour, transparent", fs)
		"portraits":
			var r := size.x * 0.5 - 0.5
			_shade_outside_circle(ci, size, a, r, SHADE)
			ci.draw_arc(a, r - 3.0, 0, TAU, 64, GUIDE, 4.0, true)
			_dashed(ci, Vector2(size.x * 0.25, size.y * 0.42), Vector2(size.x * 0.75, size.y * 0.42), NOTE, 2.0, 10.0)
			_text(ci, Vector2(size.x * 0.25, size.y * 0.42 - 6), "eyes", fs)
			_text(ci, Vector2(6, 6 + fs), "cropped to the circle", fs)
		"ui":
			if key == "menu_background":
				ci.draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * 0.55, size.y)), SHADE)
				_text(ci, Vector2(size.x * 0.035, size.y * 0.12), "Title, story text and menu: keep this half calm and dark", fs * 2)
				_text(ci, Vector2(size.x * 0.035, size.y * 0.12 + fs * 3), "The image is scaled to cover the window and cropped to fit (16:9 shown)", fs)
			else:
				var m := size * 0.05
				ci.draw_rect(Rect2(m, size - m * 2.0), GUIDE, false, 3.0)
				_text(ci, m + Vector2(8, fs + 8), "safe area · transparent background · shown 150 px tall", fs)
		"missions":
			# The briefing banner (848 × 150 on screen) crops a band across the middle.
			var band := size.x * 150.0 / 848.0
			var top := (size.y - band) * 0.5
			ci.draw_rect(Rect2(0, 0, size.x, top), SHADE)
			ci.draw_rect(Rect2(0, top + band, size.x, size.y - top - band), SHADE)
			ci.draw_rect(Rect2(2, top, size.x - 4, band), GUIDE, false, 3.0)
			_text(ci, Vector2(16, top + fs + 10), "briefing banner: only this band", fs)
			_text(ci, Vector2(16, size.y - 16), "campaign list thumbnail: the whole image", fs)
	ci.draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(0.7, 0.75, 0.8, 0.9), false, 2.0)
	if not cat in ["ui", "missions", "portraits"] and not (cat == "terrain" and key == "ocean"):
		var r := maxf(5.0, ppu * 1.5)
		ci.draw_line(a - Vector2(r * 2.5, 0), a + Vector2(r * 2.5, 0), ANCHOR, 2.0)
		ci.draw_line(a - Vector2(0, r * 2.5), a + Vector2(0, r * 2.5), ANCHOR, 2.0)
		ci.draw_arc(a, r, 0, TAU, 24, ANCHOR, 2.0, true)


func _tpl_structure(ci: CanvasItem, s: Dictionary, size: Vector2, ppu: float, a: Vector2, fs: int) -> void:
	var key: String = s["key"]
	var r := Hex.SIZE * ppu
	# The hexes around it, which tall parts overlap.
	for d in Hex.DIRS:
		var c := a + Hex.to_pixel(d) * ppu
		var pts := _hex(c, r)
		pts.append(pts[0])
		ci.draw_polyline(pts, Color(GUIDE, 0.25), 1.0, true)
	ci.draw_colored_polygon(_hex(a, r), GUIDE_FILL)
	var pts := _hex(a, r)
	pts.append(pts[0])
	ci.draw_polyline(pts, GUIDE, 2.0, true)
	_text(ci, a + Vector2(-r * 0.62, r * 0.72), "hex 59 × 68 units", fs, GUIDE)
	# A ruler of height above the hex centre.
	var x := 10.0
	ci.draw_line(Vector2(x, a.y), Vector2(x, 0), NOTE, 2.0)
	var u := 10
	while a.y - u * ppu > fs:
		var y := a.y - u * ppu
		ci.draw_line(Vector2(x, y), Vector2(x + 8, y), NOTE, 2.0)
		_text(ci, Vector2(x + 11, y + fs * 0.35), str(u), int(fs * 0.8))
		u += 10
	if key != "ruin":
		var kind := "city" if key.begins_with("city") else key
		var h: float = Installations.top_extent(kind, key == "foundry") * StructureNode.ART_SCALE * ppu
		_dashed(ci, Vector2(x, a.y - h), Vector2(size.x - 4, a.y - h), NOTE, 2.0, 10.0)
		_text(ci, Vector2(size.x - 4, a.y - h - 5), "current height %d" % roundi(h / ppu), int(fs * 0.85), NOTE, true)
	else:
		_text(ci, Vector2(x + 30, fs + 6), "keep it low and flat", fs)
	# What the game draws on top: HP bar and name below, neon signs on cities.
	var bar := Rect2(a + Vector2(-15, 24.5) * ppu, Vector2(30, 3) * ppu)
	ci.draw_rect(bar, Color(NOTE, 0.25))
	ci.draw_rect(bar, NOTE, false, 1.0)
	_text(ci, bar.position + Vector2(bar.size.x + 6, bar.size.y), "HP bar, name", int(fs * 0.8))
	var signs: Array = []
	if key == "capital":
		signs = [Vector2(-27, -40), Vector2(20, -24)]
	elif key == "foundry":
		signs = [Vector2(-14, -27), Vector2(26, -6)]
	elif key.begins_with("city"):
		signs = [Vector2(-25, -30), Vector2(27, -7)]
	for p in signs:
		var rr := Rect2(a + (p - Vector2(13, 4)) * ppu, Vector2(26, 8) * ppu)
		ci.draw_rect(rr, Color(Palette.NEON_PINK, 0.9), false, 2.0)
		_text(ci, rr.position + Vector2(4, rr.size.y - 6), "sign", int(fs * 0.8), Palette.NEON_PINK)
	# Light and water.
	_arrow(ci, Vector2(size.x - 70, 14), Vector2(size.x - 40, 40), NOTE, 3.0)
	_text(ci, Vector2(size.x - 6, 14 + fs), "moonlight", int(fs * 0.8), NOTE, true)
	if s["facing"]:
		_arrow(ci, Vector2(size.x - 64, a.y - r * 0.25), Vector2(size.x - 8, a.y - r * 0.25), GUIDE, 4.0)
		_text(ci, Vector2(size.x - 6, a.y - r * 0.25 - 12), "water", fs, GUIDE, true)


# --------------------------------------------------------------------------------------------
# References: the current procedural art at the slot's size and anchor
# --------------------------------------------------------------------------------------------

## What the procedural art of a structure slot is drawn from.
static func structure_info(key: String, stage := 0) -> Dictionary:
	var info := {"kind": key, "facing": -1, "axis": 0.5236, "seed": 4242, "foundry": false, "stage": stage}
	if key == "foundry":
		info["kind"] = "city"
		info["foundry"] = true
	elif key.begins_with("city"):
		info["kind"] = "city"
		info["style"] = "towers" if key == "city" else key.substr(5)
	if ArtSlots.FACING.has(key):
		info["facing"] = 0
	return info


## [[suffix, Image]] for a slot ([] where the game has nothing comparable).
func _references(s: Dictionary) -> Array:
	var px := ArtSlots.pixels(s["id"])
	var ppu: float = float(px.x) / s["size"].x
	var a: Vector2 = s["anchor"] * ppu
	var key: String = s["key"]
	var out: Array = []
	match s["cat"]:
		"structures":
			if key == "ruin":
				out.append(["", await _capture(px, _ruin_fn("flak", a, ppu))])
			else:
				for st in 3:
					var info := structure_info(key, st)
					var fn := func(ci: CanvasItem) -> void:
						ci.draw_set_transform(a, 0.0, Vector2.ONE * ppu * StructureNode.ART_SCALE)
						Installations.draw_base(ci, info)
						Installations.draw_live(ci, info, 1.3)
					out.append([["", "_damaged", "_critical"][st], await _capture(px, fn)])
				out.append(["_ruin", await _capture(px, _ruin_fn(String(structure_info(key)["kind"]), a, ppu))])
		"aircraft":
			var fn := func(ci: CanvasItem) -> void:
				ci.draw_set_transform(a, 0.0, Vector2.ONE * ppu)
				Icons.aircraft(ci, key, Vector2.ZERO, 0.0, 1.0, 0.3, key != "interceptor", 1.0)
			out.append(["", await _capture(px, fn)])
		"ships":
			var fn := func(ci: CanvasItem) -> void:
				ci.draw_set_transform(a, 0.0, Vector2.ONE * ppu)
				ship(ci, key, 0.0)
			out.append(["", await _capture(px, fn)])
		"terrain":
			if key != "ocean":
				var mv := terrain_patch(key)
				mv.scale = Vector2.ONE * ppu
				mv.position = a - MapView.top_center(mv.tiles, Vector2i.ZERO) * ppu
				var bg := func(ci: CanvasItem) -> void: ci.draw_rect(Rect2(Vector2.ZERO, Vector2(px)), OCEAN_BG)
				out.append(["", await _capture(px, bg, [mv])])
		"decals":
			var dl := DecalLayer.new()
			dl.position = a
			dl.scale = Vector2.ONE * ppu
			if key == "scorch":
				dl.add_scorch(Vector2.ZERO, 14.0)
			else:
				dl.add_crater(Vector2.ZERO, 4.0)
			out.append(["", await _capture(px, Callable(), [dl])])
		"fx":
			out.append(["", await _fx_strip(s, px, a, ppu)])
		"icons":
			var holder := Node2D.new()
			holder.scale = Vector2.ONE * ppu
			var ir := IconRect.new(key.get_file(), s["mode"], 32.0, 1.0)
			ir.size = Vector2(32, 32)
			if s["tint"]:
				ir.color = Color.WHITE
			holder.add_child(ir)
			out.append(["", await _capture(px, Callable(), [holder])])
	return out


func _ruin_fn(kind: String, a: Vector2, ppu: float) -> Callable:
	return func(ci: CanvasItem) -> void:
		ci.draw_set_transform(a, 0.0, Vector2.ONE * ppu)
		Installations.ruin(ci, kind, Vector2.ZERO, 77)


## One ship of a "ships" slot, centered on the origin, bow along `rot`.
static func ship(ci: CanvasItem, key: String, rot: float) -> void:
	match key:
		"frigate":
			Icons.frigate(ci, Vector2.ZERO, rot, 1.0)
		"carrier":
			Icons.carrier(ci, Vector2.ZERO, rot, 1.0)
		"droneboat":
			Icons.droneboat_hull(ci, Vector2.ZERO, rot, 1.0)
		_:
			if key.begins_with("landing_"):
				LandingNode.draw_ship(ci, Vector2.ZERO, rot, key.substr(8))
			elif key.begins_with("ambient_"):
				AmbientLayer.draw_boat(ci, Vector2.ZERO, rot, key.substr(8))


## A small map of one terrain (two rings of hexes) whose centre hex is at the origin.
static func terrain_patch(terrain: String) -> MapView:
	var tiles := {}
	var cells: Array = Hex.in_range(Vector2i.ZERO, 2)
	cells.sort_custom(func(p, q): return p.y < q.y or (p.y == q.y and p.x < q.x))
	for h in cells:
		tiles[h] = terrain
	var mv := MapView.new()
	mv.show_grid = false
	mv.setup(tiles, cells, {})
	return mv


## The procedural effect, frame by frame, as a strip.
func _fx_strip(s: Dictionary, px: Vector2i, a: Vector2, ppu: float) -> Image:
	var n := 8 if s["duration"] <= 0.6 else 12
	var fx := Effects.new()
	fx.position = a
	fx.scale = Vector2.ONE * ppu
	_vp.size = px
	_vp.transparent_bg = true
	var p := Painter.new()
	_vp.add_child(p)
	p.add_child(fx)
	fx.set_process(false)
	match s["key"]:
		"explosion":
			fx.explosion(Vector2.ZERO, 1.0)
		"demolition":
			fx.demolition(Vector2.ZERO, 1.0)
		"airburst":
			fx.airburst(Vector2.ZERO)
		"splash":
			fx.splash(Vector2.ZERO)
	var strip := Image.create(px.x * n, px.y, false, Image.FORMAT_RGBA8)
	var dt: float = s["duration"] / n
	for i in n:
		fx._process(dt * (0.25 if i == 0 else 1.0))
		fx.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		strip.blit_rect(_grab(), Rect2i(Vector2i.ZERO, px), Vector2i(i * px.x, 0))
	_vp.remove_child(p)
	p.free()
	return strip


## A contact sheet: every image of a category on one page with its name.
func _sheet(title: String, items: Array) -> Image:
	var cell := Vector2(176, 176)
	var widest := 1.0
	for it in items:
		var img: Image = it[1]
		widest = maxf(widest, float(img.get_width()) / img.get_height())
	if widest > 2.5:
		cell = Vector2(352, 120)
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
	Art.rescan()
	var sheets := {}
	for key in keys:
		var p := ArtSlots.parse(key)
		var s := ArtSlots.spec(p["slot"])
		Defs.real = p["real"]
		Art.rescan()
		var pair: Array = []
		for use_art in [false, true]:
			Art.enabled = use_art
			pair.append(await _in_game(s, key, p))
		Art.enabled = true
		if not sheets.has(s["cat"]):
			sheets[s["cat"]] = []
		sheets[s["cat"]].append([key + " · procedural", pair[0]])
		sheets[s["cat"]].append([key + " · new", pair[1]])
	for cat in sheets:
		var img: Image = await _sheet(ArtSlots.CATEGORIES[cat]["title"] + " · procedural and new", sheets[cat])
		_save(img, out.path_join(cat + ".png"))
	Defs.real = was_real
	Art.extra_dirs = was_dirs
	Art.standard_dirs = true
	Art.rescan()
	print("Compared %d images; sheets in %s" % [keys.size(), ProjectSettings.globalize_path(out)])
	return 0


## How the game shows `key` (with Art.enabled deciding art or procedural), on a dark
## background, at the slot's recommended size.
func _in_game(s: Dictionary, key: String, p: Dictionary) -> Image:
	var px := ArtSlots.pixels(s["id"])
	var ppu: float = float(px.x) / s["size"].x
	var a: Vector2 = s["anchor"] * ppu
	var bg := func(ci: CanvasItem) -> void: ci.draw_rect(Rect2(Vector2.ZERO, Vector2(px)), OCEAN_BG)
	match s["cat"]:
		"structures":
			var k: String = s["key"]
			if k == "ruin" or p["state"] == "ruin":
				var kind := "flak" if k == "ruin" else String(structure_info(k)["kind"])
				var fn := func(ci: CanvasItem) -> void:
					bg.call(ci)
					if not Art.draw(ci, "structures/%s_ruin" % k, a, 0.0, ppu) and not Art.draw(ci, "structures/ruin", a, 0.0, ppu):
						_ruin_fn(kind, a, ppu).call(ci)
				return await _capture(px, fn, [], false)
			var node := StructureNode.new()
			var info := structure_info(k)
			var hp: int = {"damaged": 5, "critical": 2}.get(p["state"], 10)
			var facing: int = p["facing"] if p["facing"] >= 0 else int(info["facing"])
			node.setup({"id": 1, "kind": info["kind"], "name": "", "hp": hp, "max_hp": 10, "foundry": info["foundry"], "facing": facing, "pos": Vector2i(3, 4)})
			if info.has("style"):
				node.info["style"] = info["style"]
				node.refresh_art()
			node.position = a
			node.scale = Vector2.ONE * ppu
			return await _capture(px, bg, [node], false)
		"aircraft":
			var fn := func(ci: CanvasItem) -> void:
				bg.call(ci)
				ci.draw_set_transform(a, 0.0, Vector2.ONE * ppu)
				Icons.shadow(ci, s["key"], Vector2(4, 6), -0.4, 1.0)
				Icons.aircraft(ci, s["key"], Vector2.ZERO, -0.4, 1.0, 0.3, s["key"] != "interceptor", 1.0)
			return await _capture(px, fn, [], false)
		"ships":
			var fn := func(ci: CanvasItem) -> void:
				bg.call(ci)
				ci.draw_set_transform(a, 0.0, Vector2.ONE * ppu)
				ship(ci, s["key"], -0.3)
			return await _capture(px, fn, [], false)
		"terrain":
			if s["key"] == "ocean":
				var t := Art.tex(key) if Art.enabled else null
				var fn := func(ci: CanvasItem) -> void:
					bg.call(ci)
					if t != null:
						ci.draw_texture_rect(t, Rect2(Vector2.ZERO, Vector2(px)), false)
				return await _capture(px, fn, [], false)
			var mv := terrain_patch(s["key"])
			mv.scale = Vector2.ONE * ppu
			mv.position = a - MapView.top_center(mv.tiles, Vector2i.ZERO) * ppu
			return await _capture(px, bg, [mv], false)
		"decals":
			var dl := DecalLayer.new()
			dl.position = a
			dl.scale = Vector2.ONE * ppu
			if s["key"] == "scorch":
				dl.add_scorch(Vector2.ZERO, 14.0)
			else:
				dl.add_crater(Vector2.ZERO, 4.0)
			return await _capture(px, bg, [dl], false)
		"fx":
			return await _fx_strip(s, px, a, ppu)
		"icons":
			var holder := Node2D.new()
			holder.scale = Vector2.ONE * ppu
			var ir := IconRect.new(String(s["key"]).get_file(), s["mode"], 32.0, 1.0)
			ir.size = Vector2(32, 32)
			holder.add_child(ir)
			return await _capture(px, bg, [holder], false)
		"portraits":
			var t := Art.tex(key) if Art.enabled else null
			var fn := func(ci: CanvasItem) -> void:
				bg.call(ci)
				if t == null or not Art.draw_portrait(ci, key, a, px.x * 0.5 - 4.0, Defs.PLAYER_COLOR, 1.0):
					Icons.emblem(ci, "lantern", a, ppu * 1.5, Defs.PLAYER_COLOR)
			return await _capture(px, fn, [], false)
	# Menus and mission art: the picture itself.
	var t := Art.tex(key) if Art.enabled else null
	var fn := func(ci: CanvasItem) -> void:
		bg.call(ci)
		if t != null:
			ci.draw_texture_rect(t, Rect2(Vector2.ZERO, Vector2(px)), false)
	return await _capture(px, fn, [], false)
