class_name Art
extends RefCounted
## Plug-in artwork: the reference pictures the table takes from image files, slot by slot (site
## photographs, recognition drawings, glyphs, portraits, the title's key art, mission pictures).
## Whatever has no picture falls back (the counter, the glyph, the emblem), so art can arrive one
## file at a time. The slots are in ArtSlots; the conventions are in docs/ART_GUIDE.md.
##
## Folders, searched in this order (the first file found wins):
##   1. --art-dir=<folder> on the command line (repeatable), then `extra_dirs` (tests, tools)
##   2. user://art (on Windows: %APPDATA%\Isles of Resistance\art)
##   3. res://Assets/art (shipped with the game)
## During the campaign (Defs.real), each folder's real/ subfolder is searched before the folder
## itself, so the campaign can show an F-16V where Skirmish shows the fictional Kestrel.
## A file is named after its slot: structures/harbor.png, aircraft/bomber.png.
## Each folder may hold an art.json with per-slot options (see the guide).

const RES_DIR := "res://Assets/art"
const USER_DIR := "user://art"
const EXTS := ["png", "webp", "jpg", "jpeg"]
const META_FILE := "art.json"
## Limits for images from outside the game, read from each file's header before it is decoded,
## so a broken or hostile file can't make the game run out of memory. An 8K screen picture fits.
const MAX_SIDE := 8192
const MAX_PIXELS := 1 << 25            # 32 megapixels
const MAX_FILE := 64 << 20             # 64 MiB
const JPEG_HEAD := 4 << 20             # how far into a JPEG its frame header may be
const PNG_SIGNATURE := [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
## Options art.json understands, with the JSON type each takes. An option of the wrong type is
## ignored (the art kit's --check reports it).
const OPTIONS := {"tint": TYPE_BOOL}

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
static var _meta := {}                 # key -> options from art.json files
static var _meta_cache := {}           # "<mode>|key" -> merged options


## Forgets everything loaded, so files added or changed on disk are picked up.
static func rescan() -> void:
	_scanned = false
	_roots.clear()
	_resolved.clear()
	_tex.clear()
	_meta.clear()
	_meta_cache.clear()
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


## The options of one art.json entry the game can use: known names with the right type.
## Everything else is left out.
static func clean_options(entry: Dictionary) -> Dictionary:
	var out := {}
	for opt in entry:
		if OPTIONS.has(opt) and typeof(entry[opt]) == OPTIONS[opt]:
			out[opt] = entry[opt]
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
	var mip := img.duplicate() as Image
	mip.generate_mipmaps()
	return ImageTexture.create_from_image(mip)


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


# --------------------------------------------------------------------------------------------
# Drawing
# --------------------------------------------------------------------------------------------

## Draws `key` with its slot's anchor at `pos`, rotated by `rot` and scaled by `s` (1 = the
## slot's canvas in world units). `flip` mirrors it about the anchor. `ci` is a CanvasItem or a
## CanvasBatcher. Returns false, drawing nothing, without an image.
static func draw(ci, key: String, pos: Vector2, rot := 0.0, s := 1.0, mod := Color.WHITE, flip := false) -> bool:
	var t := tex(key)
	if t == null:
		return false
	var sp := ArtSlots.spec(ArtSlots.slot_of(key))
	if sp.is_empty():
		return false
	var size: Vector2 = sp["size"]
	var anchor: Vector2 = sp["anchor"]
	var cs := cos(rot)
	var sn := sin(rot)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var corners := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	var tex_uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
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


## The photograph the selected-site panel shows for a site (a GameState structure): the foundry's
## own, else any city's; a city's style, else any city's; otherwise its kind's. Null when none is
## installed.
static func photo_for(s: Dictionary) -> Texture2D:
	var kind := String(s.get("kind", ""))
	var kinds: Array = [kind]
	if s.get("foundry", false):
		kinds = ["foundry", "city"]
	elif kind == "city":
		kinds = ["city_" + city_style(String(s.get("name", "")), int(s.get("facing", -1))), "city"]
	for k in kinds:
		var t := site_photo(k)
		if t != null:
			return t
	return null


## A city's photograph style, fixed by its name: modern towers or the old quarter, or a port town for
## a city on the coast (`facing` 0 to 5 is the direction of its water; -1 inland).
static func city_style(city_name: String, facing: int) -> String:
	var styles: Array = ["towers", "oldtown", "port"] if facing >= 0 else ["towers", "oldtown"]
	return styles[absi(hash(city_name)) % styles.size()]


## The drawing on a recognition card: "aircraft/<kind>" for an enemy (and the interceptor),
## "ships/<kind>" for a ship (and the frigate and drone boat), the assault ship for a landing group;
## "" when none is installed, so the card shows the glyph instead.
static func card_key(mode: String, kind: String) -> String:
	var k := ""
	match mode:
		"enemy":
			k = "aircraft/" + kind
		"ship":
			k = "ships/" + ("landing_assault" if kind == "landing" else kind)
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
