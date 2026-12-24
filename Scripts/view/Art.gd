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
## Limits for images from outside the game, read from each file's header before it is decoded,
## so a broken or hostile file can't make the game run out of memory. An 8K screen picture fits.
const MAX_SIDE := 8192
const MAX_PIXELS := 1 << 25            # 32 megapixels
const MAX_FILE := 64 << 20             # 64 MiB
const JPEG_HEAD := 4 << 20             # how far into a JPEG its frame header may be
const PNG_SIGNATURE := [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
## Options art.json understands, with the JSON type each takes. Numbers are kept within a range;
## an option of the wrong type is ignored (the art kit's --check reports it).
const OPTIONS := {"fps": TYPE_FLOAT, "frames": TYPE_FLOAT, "duration": TYPE_FLOAT, "mirror": TYPE_BOOL, "tint": TYPE_BOOL,
	"grade": TYPE_STRING, "decor": TYPE_BOOL, "signs": TYPE_BOOL, "smoke": TYPE_BOOL, "pulse": TYPE_FLOAT, "mix": TYPE_FLOAT}
const RANGES := {"fps": [0.1, 120.0], "frames": [1.0, 256.0], "duration": [0.05, 10.0], "pulse": [0.1, 20.0], "mix": [0.0, 1.0]}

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
		var j = SafeFile.read_json(p)
		if not (j is Dictionary):
			push_warning("Art: %s is not a JSON object of at most 1 MB" % p)
			continue
		for k in j:
			if j[k] is Dictionary:
				var key := String(k).to_lower()
				var cur: Dictionary = _meta.get(key, {})
				cur.merge(clean_options(j[k]), true)
				_meta[key] = cur


## The options of one art.json entry the game can use: known names with the right type, numbers
## kept within their range. Everything else is left out.
static func clean_options(entry: Dictionary) -> Dictionary:
	var out := {}
	for opt in entry:
		var v = entry[opt]
		if not OPTIONS.has(opt) or typeof(v) != OPTIONS[opt]:
			continue
		if RANGES.has(opt):
			if is_nan(v) or is_inf(v):
				continue
			v = clampf(v, RANGES[opt][0], RANGES[opt][1])
		out[opt] = v
	return out


## Why the game won't load an image file from outside the game ("" if it will): too large on
## disk, contents that don't match its name, a header it can't read, or more pixels than
## MAX_SIDE and MAX_PIXELS allow. Godot picks the decoder by the file's extension, so the header
## checked must be the one that decoder reads.
static func too_big(p: String) -> String:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return "it can't be opened"
	if f.get_length() > MAX_FILE:
		return "the file is over %d MB" % (MAX_FILE >> 20)
	var ext := p.get_extension().to_lower()
	if _format(f) != ("jpg" if ext == "jpeg" else ext):
		return "it isn't really a %s image" % ext.to_upper()
	var s := image_size(f)
	if s.x <= 0 or s.y <= 0:
		return "it isn't a PNG, WebP or JPEG image the game can read"
	if s.x > MAX_SIDE or s.y > MAX_SIDE or s.x * s.y > MAX_PIXELS:
		return "%d × %d is larger than the game takes (up to %d px a side and %d megapixels)" % [s.x, s.y, MAX_SIDE, MAX_PIXELS >> 20]
	return ""


## "png", "webp" or "jpg" from a file's first bytes; "" for anything else.
static func _format(f: FileAccess) -> String:
	f.seek(0)
	var h := f.get_buffer(12)
	if h.size() >= 8 and h.slice(0, 8) == PackedByteArray(PNG_SIGNATURE):
		return "png"
	if h.size() >= 12 and h.slice(0, 4).get_string_from_ascii() == "RIFF" and h.slice(8, 12).get_string_from_ascii() == "WEBP":
		return "webp"
	if h.size() >= 3 and h[0] == 0xFF and h[1] == 0xD8 and h[2] == 0xFF:
		return "jpg"
	return ""


## The width and height a PNG, WebP or JPEG file says it has, read from its header without
## decoding it; (0, 0) if the header isn't one of those or can't be trusted.
static func image_size(f: FileAccess) -> Vector2i:
	f.seek(0)
	var h := f.get_buffer(32)
	if h.size() >= 24 and h.slice(0, 8) == PackedByteArray(PNG_SIGNATURE) and h.slice(12, 16).get_string_from_ascii() == "IHDR":
		return Vector2i(_be(h, 16, 4), _be(h, 20, 4))
	if h.size() >= 32 and h.slice(0, 4).get_string_from_ascii() == "RIFF" and h.slice(8, 12).get_string_from_ascii() == "WEBP":
		match h.slice(12, 16).get_string_from_ascii():
			"VP8 ":  # lossy: 14-bit sizes after the frame tag and start code
				return Vector2i(h.decode_u16(26) & 0x3FFF, h.decode_u16(28) & 0x3FFF)
			"VP8L":  # lossless: 14 bits each, minus one, after the signature byte
				var bits := h.decode_u32(21)
				return Vector2i((bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1)
			"VP8X":  # extended: the canvas size, 24 bits each, minus one
				return Vector2i((h.decode_u32(24) & 0xFFFFFF) + 1, (h.decode_u32(27) & 0xFFFFFF) + 1)
		return Vector2i.ZERO
	if h.size() >= 4 and h[0] == 0xFF and h[1] == 0xD8:
		# JPEG: step through the segments to the frame header, which holds the size. Anything Godot's
		# decoder would read differently makes the file unreadable rather than misread: a stuffed
		# zero (FF 00, which the decoder skips), a scan, restart or end marker before the frame
		# header, or a header further in than JPEG_HEAD. The walk is in memory and bounded.
		f.seek(0)
		var b := f.get_buffer(mini(f.get_length(), JPEG_HEAD))
		var pos := 2
		var steps := 0
		while pos + 9 <= b.size() and steps < 4096:
			steps += 1
			if b[pos] != 0xFF:
				return Vector2i.ZERO
			var marker := b[pos + 1]
			if marker == 0xFF:  # fill byte
				pos += 1
			elif marker == 0x00 or marker == 0x01 or (marker >= 0xD0 and marker <= 0xDA):
				return Vector2i.ZERO
			elif marker >= 0xC0 and marker <= 0xCF and not marker in [0xC4, 0xC8, 0xCC]:
				return Vector2i(_be(b, pos + 7, 2), _be(b, pos + 5, 2))
			else:
				var length := _be(b, pos + 2, 2)
				if length < 2:
					return Vector2i.ZERO
				pos += 2 + length
	return Vector2i.ZERO


static func _be(b: PackedByteArray, at: int, count: int) -> int:
	var v := 0
	for i in count:
		v = (v << 8) | b[at + i]
	return v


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
	var why := too_big(p)
	if why != "":
		push_warning("Art: skipped %s: %s" % [p, why])
		return null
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


## A portrait as a square print `2 r` across, centred on `c`: a soft shadow, a thin bone border and
## the faction's colour (`ring`) as a hairline inside it, the picture cropped square from its middle.
## Returns false (and draws nothing) when there is no picture. `ci` is a CanvasItem or a batcher.
static func draw_portrait(ci, key: String, c: Vector2, r: float, ring: Color, alpha := 1.0) -> bool:
	var t := tex(key)
	if t == null:
		return false
	var outer := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	var border := maxf(1.5, r * 0.08)
	ci.draw_rect(Rect2(outer.position + Vector2(2, 2), outer.size), Color(Palette.SHADOW_INK, 0.35 * alpha))
	ci.draw_rect(outer, Color(Palette.BONE, alpha))
	var inner := outer.grow(-border)
	var ts := t.get_size()
	var side := minf(ts.x, ts.y)
	var uv0 := (ts - Vector2(side, side)) * 0.5 / ts
	var uv1 := Vector2.ONE - uv0
	var pts := PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)])
	var uvs := PackedVector2Array([uv0, Vector2(uv1.x, uv0.y), uv1, Vector2(uv0.x, uv1.y)])
	ci.draw_colored_polygon(pts, Color(1, 1, 1, alpha), uvs, t)
	ci.draw_rect(inner.grow(-0.5), Color(ring, ring.a * alpha), false, 1.0)
	return true


## A site's photograph (structures/<kind>, or its real/ version in the campaign), or null when none
## is installed or the file cannot be read: the selected-site panel then shows only the counter.
static func site_photo(kind: String) -> Texture2D:
	return tex("structures/" + kind)


## The drawing on a recognition card: "aircraft/<kind>" for an enemy (and the interceptor),
## "ships/<kind>" for a ship (and the frigate and drone boat); "" when none is installed, so the
## card shows the glyph instead.
static func card_key(mode: String, kind: String) -> String:
	var k := ""
	match mode:
		"enemy":
			k = "aircraft/" + kind
		"ship":
			k = "ships/" + kind
		"unit":
			k = ("aircraft/" if kind == "interceptor" else "ships/") + kind
	return k if k != "" and has(k) else ""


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
