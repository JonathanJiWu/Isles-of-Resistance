class_name Art
extends RefCounted
## Plug-in artwork: image files that replace the game's procedural drawings, slot by slot.
## Whatever has no image keeps its procedural drawing, so art can arrive one file at a time.
## The slots (canvas, anchor, states) are in ArtSlots; the conventions are in docs/ART_GUIDE.md.
##
## Folders, searched in this order (the first file found wins):
##   1. --art-dir=<folder> on the command line (repeatable), then `extra_dirs` (tests, tools)
##   2. user://art (on Windows: %APPDATA%\Isles of Resistance\art)
##   3. res://Assets/art (shipped with the game)
## During the campaign (Defs.real), each folder's real/ subfolder is searched before the folder
## itself, so the campaign can show an F-16V where Skirmish shows the fictional Kestrel.
## A file is named after its slot plus optional suffixes: structures/harbor_f3_damaged.png.
## Each folder may hold an art.json with per-slot options (see the guide).

const RES_DIR := "res://Assets/art"
const USER_DIR := "user://art"
const EXTS := ["png", "webp", "jpg", "jpeg"]
const META_FILE := "art.json"
## Terrain tiles are packed into one atlas at this size (4 pixels per unit) so the map stays a
## single draw call.
const TILE := Vector2i(256, 288)
const TILE_PAD := 8

static var enabled := true
static var extra_dirs: Array = []
## Whether user://art and res://Assets/art are searched after the folders above. Tests and the
## art kit's --compare turn it off to see only the folders they name.
static var standard_dirs := true
static var revision := 0

static var _scanned := false
static var _roots: Array = []          # [{"dir": String, "files": {key: path}}], highest priority first
static var _resolved := {}             # "<mode>|key" -> path ("" when missing)
static var _tex := {}                  # path -> Texture2D (null when it failed to load)
static var _img := {}                  # path -> Image
static var _meta := {}                 # key -> options from art.json files
static var _meta_cache := {}           # "<mode>|key" -> merged options
static var _frames := {}               # path -> frame count
static var _tops := {}                 # path -> top extent in world units
static var _atlases := {}              # mode -> terrain atlas


## Forgets everything loaded, so files added or changed on disk are picked up.
static func rescan() -> void:
	_scanned = false
	_roots.clear()
	_resolved.clear()
	_tex.clear()
	_img.clear()
	_meta.clear()
	_meta_cache.clear()
	_frames.clear()
	_tops.clear()
	_atlases.clear()
	revision += 1


## The folders searched, highest priority first, as absolute paths.
static func folders() -> Array:
	_ensure()
	var out: Array = []
	for r in _roots:
		out.append(ProjectSettings.globalize_path(r["dir"]))
	return out


## Number of image files found in all folders.
static func file_count() -> int:
	_ensure()
	var n := 0
	for r in _roots:
		n += (r["files"] as Dictionary).size()
	return n


static func _ensure() -> void:
	if _scanned:
		return
	_scanned = true
	var dirs: Array = []
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--art-dir=") and s.length() > 10 and not dirs.has(s.substr(10)):
			dirs.append(s.substr(10))
	for d in extra_dirs:
		if not dirs.has(d):
			dirs.append(d)
	if standard_dirs:
		dirs.append(USER_DIR)
		dirs.append(RES_DIR)
	for d in dirs:
		var files := {}
		_scan(d, "", files)
		_roots.append({"dir": d, "files": files})
	# Options: read the lowest-priority folder first so higher ones override it, key by key.
	for i in range(_roots.size() - 1, -1, -1):
		var p := String(_roots[i]["dir"]).path_join(META_FILE)
		if not FileAccess.file_exists(p):
			continue
		var j = JSON.parse_string(FileAccess.get_file_as_string(p))
		if not (j is Dictionary):
			push_warning("Art: %s is not a JSON object" % p)
			continue
		for k in j:
			if j[k] is Dictionary:
				var key := String(k).to_lower()
				var cur: Dictionary = _meta.get(key, {})
				cur.merge(j[k], true)
				_meta[key] = cur


static func _scan(root: String, rel: String, files: Dictionary) -> void:
	var path := root if rel == "" else root.path_join(rel)
	var d := DirAccess.open(path)
	if d == null:
		return
	d.include_hidden = false
	for sub in d.get_directories():
		_scan(root, sub if rel == "" else rel.path_join(sub), files)
	for f in d.get_files():
		var name := f
		# Exported games list imported images by their .import/.remap stubs.
		if name.ends_with(".import") or name.ends_with(".remap"):
			name = name.get_basename()
		if not EXTS.has(name.get_extension().to_lower()):
			continue
		var key := (name.get_basename() if rel == "" else rel.path_join(name.get_basename())).to_lower()
		if not files.has(key):
			files[key] = path.path_join(name)


# --------------------------------------------------------------------------------------------
# Lookup
# --------------------------------------------------------------------------------------------

## The file that supplies `key` ("aircraft/bomber", "structures/radar_damaged"), or "".
static func path_of(key: String) -> String:
	if not enabled:
		return ""
	_ensure()
	var ck := ("1|" if Defs.real else "0|") + key
	if _resolved.has(ck):
		return _resolved[ck]
	var out := ""
	for r in _roots:
		var files: Dictionary = r["files"]
		if Defs.real and files.has("real/" + key):
			out = files["real/" + key]
			break
		if files.has(key):
			out = files[key]
			break
	_resolved[ck] = out
	return out


static func has(key: String) -> bool:
	return tex(key) != null


static func tex(key: String) -> Texture2D:
	var p := path_of(key)
	if p == "":
		return null
	if not _tex.has(p):
		_tex[p] = _load(p)
	return _tex[p]


static func _load(p: String) -> Texture2D:
	if p.begins_with("res://") and ResourceLoader.exists(p):
		var r = ResourceLoader.load(p)
		if r is Texture2D:
			return r
	var img := Image.load_from_file(p)
	if img == null or img.is_empty():
		push_warning("Art: could not load " + p)
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	_img[p] = img
	var mip := img.duplicate() as Image
	mip.generate_mipmaps()
	return ImageTexture.create_from_image(mip)


## The pixels of `key` (for measuring and packing), or null if unavailable.
static func image(key: String) -> Image:
	var p := path_of(key)
	if p == "":
		return null
	var t := tex(key)
	if _img.has(p):
		return _img[p]
	if t == null:
		return null
	var img := t.get_image()
	if img != null and img.is_compressed():
		img = img.duplicate()
		img.decompress()
	if img != null and not img.is_empty():
		img.clear_mipmaps()
		_img[p] = img
	return img


## Options for `key` from art.json: the slot's entry, then the file's own, then (during the
## campaign) their real/ entries.
static func meta(key: String) -> Dictionary:
	_ensure()
	var ck := ("1|" if Defs.real else "0|") + key
	if _meta_cache.has(ck):
		return _meta_cache[ck]
	var out := {}
	var slot := ArtSlots.slot_of(key)
	var keys: Array = [slot, key]
	if Defs.real:
		keys.append_array(["real/" + slot, "real/" + key])
	for k in keys:
		if k != "" and _meta.has(k):
			out.merge(_meta[k], true)
	_meta_cache[ck] = out
	return out


## Frames in a strip: art.json "frames", else the image's width over the slot's aspect.
static func frames(key: String) -> int:
	var p := path_of(key)
	if p == "":
		return 1
	if _frames.has(p):
		return _frames[p]
	var n := 1
	var m := meta(key)
	var t := tex(key)
	var s := ArtSlots.spec(ArtSlots.slot_of(key))
	if m.has("frames"):
		n = maxi(1, int(m["frames"]))
	elif t != null and not s.is_empty():
		var aspect: float = s["size"].x / s["size"].y
		n = maxi(1, roundi((float(t.get_width()) / maxf(1.0, t.get_height())) / aspect))
	_frames[p] = n
	return n


## The frame of a looping strip at time `t` (art.json "fps", 8 by default).
static func anim_frame(key: String, t: float) -> int:
	return int(floor(t * float(meta(key).get("fps", 8.0)))) % frames(key)


## How far the opaque part of `key` reaches above its anchor, in world units (0 if unknown).
static func top(key: String) -> float:
	var p := path_of(key)
	if p == "":
		return 0.0
	if _tops.has(p):
		return _tops[p]
	var out := 0.0
	var img := image(key)
	var s := ArtSlots.spec(ArtSlots.slot_of(key))
	if img != null and not s.is_empty():
		var used := img.get_used_rect()
		var ppu: float = img.get_width() / (s["size"].x * frames(key))
		if used.size.y > 0 and ppu > 0.0:
			out = s["anchor"].y - used.position.y / ppu
	_tops[p] = out
	return out


# --------------------------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------------------------

## Draws `key` with its slot's anchor at `pos`, rotated by `rot` and scaled by `s` (1 = the
## slot's canvas in world units). `flip` mirrors it about the anchor; strips draw `frame`.
## `ci` is a CanvasItem or a CanvasBatcher. Returns false, drawing nothing, without an image.
static func draw(ci, key: String, pos: Vector2, rot := 0.0, s := 1.0, mod := Color.WHITE, flip := false, frame := 0) -> bool:
	var t := tex(key)
	if t == null:
		return false
	var sp := ArtSlots.spec(ArtSlots.slot_of(key))
	if sp.is_empty():
		return false
	var n := frames(key)
	var u0 := float(posmod(frame, n)) / n
	var u1 := u0 + 1.0 / n
	var size: Vector2 = sp["size"]
	var anchor: Vector2 = sp["anchor"]
	var cs := cos(rot)
	var sn := sin(rot)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var corners := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	var tex_uv := [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1)]
	var order := [0, 1, 2, 3] if not flip else [1, 0, 3, 2]
	for i in order:
		var p: Vector2 = (corners[i] - anchor) * s
		if flip:
			p.x = -p.x
		pts.append(pos + Vector2(p.x * cs - p.y * sn, p.x * sn + p.y * cs))
		uvs.append(tex_uv[i])
	ci.draw_colored_polygon(pts, mod, uvs, t)
	return true


## A portrait cropped to a circle of radius `r` with a ring in `ring`.
static func draw_portrait(ci: CanvasItem, key: String, c: Vector2, r: float, ring: Color, alpha := 1.0) -> bool:
	var t := tex(key)
	if t == null:
		return false
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for k in 48:
		var d := Vector2.RIGHT.rotated(TAU * k / 48.0)
		pts.append(c + d * r)
		uvs.append(Vector2(0.5, 0.5) + d * 0.5)
	ci.draw_colored_polygon(pts, Color(1, 1, 1, alpha), uvs, t)
	ci.draw_arc(c, r, 0, TAU, 48, ring, 2.0, true)
	return true


## A UI icon for an IconRect mode and kind ("structure", "radar"), or "" if none is installed.
static func icon_key(mode: String, kind: String) -> String:
	var folder: String = {"structure": "structures", "unit": "units", "aircraft": "enemies", "carrier": "enemies",
		"glyph": "glyphs", "emblem": "emblems"}.get(mode, "")
	if folder == "" or not enabled:
		return ""
	var k := "icons/%s/%s" % [folder, kind]
	return k if has(k) else ""


## Whether an icon is a mask the game colours (glyphs and emblems unless art.json says not).
static func icon_tinted(key: String) -> bool:
	return bool(meta(key).get("tint", ArtSlots.spec(ArtSlots.slot_of(key)).get("tint", false)))


# --------------------------------------------------------------------------------------------
# Structures
# --------------------------------------------------------------------------------------------

## The images for a structure, or {} to draw it procedurally. Picks the style (cities), the
## facing variant or a mirrored copy (coastal sites), the animation and lights overlays.
static func structure(kind: String, info: Dictionary) -> Dictionary:
	var slots: Array
	if info.get("foundry", false):
		slots = ["structures/foundry", "structures/city"]
	elif kind == "city":
		slots = ["structures/city_" + String(info.get("style", "towers")), "structures/city"]
	else:
		slots = ["structures/" + kind]
	var facing: int = info.get("facing", -1)
	for slot in slots:
		if not has(slot):
			continue
		var sp := ArtSlots.spec(slot)
		var m := meta(slot)
		# The plain image faces east (water to the right); mirror it for water to the west.
		var flip_slot: bool = sp["facing"] and facing in [2, 3, 4] and bool(m.get("mirror", true))
		var key: String = slot
		var flip := flip_slot
		if sp["facing"] and facing >= 0 and has("%s_f%d" % [slot, facing]):
			key = "%s_f%d" % [slot, facing]
			flip = false
		var art := {"slot": slot, "key": key, "flip": flip, "flip_slot": flip_slot,
			"smoke": bool(m.get("smoke", true)), "signs": bool(m.get("signs", true)),
			"pulse": float(m.get("pulse", 2.0))}
		var a := _part(art, "_anim")
		art["anim"] = a[0]
		art["anim_flip"] = a[1]
		var l := _part(art, "_lights")
		art["lights"] = l[0]
		art["lights_flip"] = l[1]
		art["top"] = top(key)
		return art
	return {}


static func _part(art: Dictionary, suffix: String) -> Array:
	if has(String(art["key"]) + suffix):
		return [String(art["key"]) + suffix, art["flip"]]
	if has(String(art["slot"]) + suffix):
		return [String(art["slot"]) + suffix, art["flip_slot"]]
	return ["", false]


## The image for a damage stage (0 intact, 1 damaged, 2 critical): [key, flip, draw the
## procedural damage marks on top].
static func structure_image(art: Dictionary, stage: int) -> Array:
	if stage >= 2:
		var c := _part(art, "_critical")
		if c[0] != "":
			return [c[0], c[1], false]
	if stage >= 1:
		var d := _part(art, "_damaged")
		if d[0] != "":
			return [d[0], d[1], false]
	return [art["key"], art["flip"], stage > 0]


## Draws a destroyed structure's remains, if there is an image for them.
static func draw_ruin(ci, kind: String, pos: Vector2) -> bool:
	return draw(ci, "structures/%s_ruin" % kind, pos) or draw(ci, "structures/ruin", pos)


# --------------------------------------------------------------------------------------------
# Terrain and sea
# --------------------------------------------------------------------------------------------

## Every terrain tile packed into one texture with a white cell for untextured shapes, so the
## map remains one draw call. {} when no terrain art is installed; otherwise
## {"texture", "white" (UV of a white texel), "tiles": {terrain: [Rect2 UV, ...]},
##  "meta": {terrain: options}}.
static func terrain_atlas() -> Dictionary:
	if not enabled:
		return {}
	var mode := "1" if Defs.real else "0"
	if _atlases.has(mode):
		return _atlases[mode]
	var entries: Array = []
	for slot in ArtSlots.ids("terrain"):
		if slot == "terrain/ocean":
			continue
		for v in range(1, int(ArtSlots.spec(slot)["variants"]) + 1):
			var key: String = slot if v == 1 else "%s_%d" % [slot, v]
			var img := image(key)
			if img != null and not img.is_empty():
				entries.append([String(slot).get_file(), img])
	if entries.is_empty():
		_atlases[mode] = {}
		return {}
	var cell := TILE + Vector2i(TILE_PAD, TILE_PAD) * 2
	var n := entries.size() + 1
	var cols := ceili(sqrt(float(n)))
	var rows := ceili(float(n) / cols)
	var atlas := Image.create(cols * cell.x, rows * cell.y, false, Image.FORMAT_RGBA8)
	var size := Vector2(atlas.get_size())
	var tiles := {}
	for i in entries.size():
		var src := (entries[i][1] as Image).duplicate() as Image
		if src.is_compressed():
			src.decompress()
		src.clear_mipmaps()
		if src.get_format() != Image.FORMAT_RGBA8:
			src.convert(Image.FORMAT_RGBA8)
		var bleed := src.duplicate() as Image
		bleed.resize(cell.x, cell.y, Image.INTERPOLATE_BILINEAR)
		src.resize(TILE.x, TILE.y, Image.INTERPOLATE_LANCZOS)
		var o := Vector2i(i % cols, i / cols) * cell
		atlas.blit_rect(bleed, Rect2i(Vector2i.ZERO, cell), o)
		atlas.blit_rect(src, Rect2i(Vector2i.ZERO, TILE), o + Vector2i(TILE_PAD, TILE_PAD))
		var name: String = entries[i][0]
		if not tiles.has(name):
			tiles[name] = []
		tiles[name].append(Rect2(Vector2(o + Vector2i(TILE_PAD, TILE_PAD)) / size, Vector2(TILE) / size))
	var wo := Vector2i(entries.size() % cols, entries.size() / cols) * cell
	atlas.fill_rect(Rect2i(wo, cell), Color.WHITE)
	atlas.generate_mipmaps()
	var out := {"texture": ImageTexture.create_from_image(atlas), "white": (Vector2(wo) + Vector2(cell) * 0.5) / size,
		"tiles": tiles, "meta": {}}
	for name in tiles:
		out["meta"][name] = meta("terrain/" + name)
	_atlases[mode] = out
	return out


## Atlas UVs for the corners `pts` of a hexagon centered on `center`, on the tile `uv`.
static func hex_uvs(pts: PackedVector2Array, center: Vector2, uv: Rect2) -> PackedVector2Array:
	var sp := ArtSlots.spec("terrain/plains")
	var size: Vector2 = sp["size"]
	var anchor: Vector2 = sp["anchor"]
	var out := PackedVector2Array()
	for p in pts:
		out.append(uv.position + (anchor + p - center) / size * uv.size)
	return out


## Hands the ocean shader its texture, if there is one.
static func apply_ocean(mat: ShaderMaterial) -> void:
	var t := tex("terrain/ocean")
	if t == null:
		return
	mat.set_shader_parameter("detail", t)
	mat.set_shader_parameter("detail_mix", clampf(float(meta("terrain/ocean").get("mix", 1.0)), 0.0, 1.0))
	mat.set_shader_parameter("detail_scale", ArtSlots.spec("terrain/ocean")["size"].x)
