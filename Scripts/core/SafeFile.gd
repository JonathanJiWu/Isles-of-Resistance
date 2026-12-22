class_name SafeFile
extends RefCounted
## Crash-safe writes and size-capped reads for the player's own files: the saved game, campaign
## progress, the Hall of Fame and settings.
##
## A write goes to "<file>.tmp" and is read back to check it; the previous file is kept as
## "<file>.bak" and the new one is renamed into place. A crash, power cut or full disk mid-save can
## then cost at most the save being written, never the one before it: readers try the file, then a
## complete .tmp a crash left before its rename, then the .bak (see candidates()).

const MAX_TEXT := 1 << 20      # 1 MiB: settings, campaign progress and scores are a few KB
const MAX_SAVE := 4 << 20      # 4 MiB: a late-game save is about 75 KB

## Words that make Godot's ConfigFile syntax build objects or load resources. A file containing
## any of them is refused rather than parsed (see read_legacy_cfg).
static var _object_words := RegEx.create_from_string("\\b(Object|Resource|SubResource|ExtResource)\\b")


## `sound` says whether some bytes are a complete, readable copy of this kind of file. With it, a
## complete copy that a crash left in .tmp is kept (see below); without it, the leftover is simply
## overwritten.
static func write_bytes(path: String, data: PackedByteArray, sound: Callable = Callable()) -> bool:
	var tmp := path + ".tmp"
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return false
	var file := path.get_file()
	# A crash between the two renames below leaves the newest copy in .tmp and none in the file.
	# Put it in place first, so writing the new .tmp can't destroy it if this write fails too. Only a
	# copy that reads back sound: a half-written one must not push the good backup out.
	if sound.is_valid() and not dir.file_exists(file) and dir.file_exists(file + ".tmp") \
			and sound.call(read_bytes(tmp, MAX_SAVE)):
		dir.rename(file + ".tmp", file)
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(data)
	var err := f.get_error()
	f.close()
	if err != OK or read_bytes(tmp, data.size()) != data:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	if dir.file_exists(file):
		if dir.file_exists(file + ".bak"):
			dir.remove(file + ".bak")
		if dir.rename(file, file + ".bak") != OK:
			return false
	return dir.rename(file + ".tmp", file) == OK


static func write_text(path: String, text: String) -> bool:
	return write_bytes(path, text.to_utf8_buffer())


static func write_json(path: String, data) -> bool:
	return write_bytes(path, JSON.stringify(data, "\t").to_utf8_buffer(), func(b: PackedByteArray) -> bool:
		return not b.is_empty() and JSON.new().parse(b.get_string_from_utf8()) == OK)


## The file's bytes; empty when it is missing, unreadable or larger than max_size.
static func read_bytes(path: String, max_size: int) -> PackedByteArray:
	if not FileAccess.file_exists(path):
		return PackedByteArray()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return PackedByteArray()
	var n := f.get_length()
	if n > max_size:
		f.close()
		return PackedByteArray()
	var data := f.get_buffer(n)
	f.close()
	return data


## JSON from one file; null when it is missing, too large or not valid JSON. JSON never builds
## objects, so a doctored file can only hold wrong values, which the callers check.
static func read_json(path: String) -> Variant:
	var data := read_bytes(path, MAX_TEXT)
	if data.is_empty():
		return null
	var json := JSON.new()
	if json.parse(data.get_string_from_utf8()) != OK:
		return null
	return json.data


## Where a file's content may be, newest first: the file itself, a complete temporary file a crash
## left before it was renamed into place, then the previous version.
static func candidates(path: String) -> Array:
	return [path, path + ".tmp", path + ".bak"]


static func any_exists(path: String) -> bool:
	return candidates(path).any(func(p): return FileAccess.file_exists(p))


## Removes the file and its temporary and backup copies.
static func remove(path: String) -> void:
	for p in candidates(path):
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## Puts a file that failed to load aside as "<file>.unreadable", so the next save can't destroy
## something a player might still recover by hand.
static func set_aside(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return
	var file := path.get_file()
	if dir.file_exists(file + ".unreadable"):
		dir.remove(file + ".unreadable")
	dir.rename(file, file + ".unreadable")


## A settings, progress or scores file from version 1.3 or older, when those were ConfigFiles.
## Godot's ConfigFile syntax can construct objects (including scripts) and load resources, so a
## doctored file could run code the moment it is parsed: any file that so much as mentions those
## constructors is refused, never parsed. Returns null for a refused, missing or broken file.
static func read_legacy_cfg(path: String) -> ConfigFile:
	var data := read_bytes(path, MAX_TEXT)
	if data.is_empty():
		return null
	var text := data.get_string_from_utf8()
	if _object_words.search(text) != null:
		push_warning("Ignored %s: it contains object or resource constructors." % path.get_file())
		return null
	var cfg := ConfigFile.new()
	return cfg if cfg.parse(text) == OK else null
