extends SceneTree
## Writes THIRD-PARTY-NOTICES.txt for a release: the Godot Engine license,
## every third-party component compiled into the engine, and the licenses of the fonts.
## Run it with the Godot version whose export templates make the release.
##   godot --headless -s installer/windows/notices.gd -- <out.txt> <OFL.txt> <OFL-Barlow.txt> <OFL-NotoSansSymbols2.txt>

## The typefaces the game ships, in the order their license files are given.
const FONTS := ["Chakra Petch typeface", "Barlow typeface (Barlow and Barlow Condensed)", "Noto Sans Symbols 2 typeface"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1 + FONTS.size():
		push_error("usage: notices.gd -- <out.txt> <OFL.txt> <OFL-Barlow.txt> <OFL-NotoSansSymbols2.txt>")
		quit(1)
		return
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	var rule := "=".repeat(72)
	var info := Engine.get_version_info()
	out.store_line("Isles of Resistance: third-party notices")
	out.store_line(rule)
	out.store_line("")
	out.store_line("Isles of Resistance is built with the Godot Engine %s (https://godotengine.org)." % info["string"])
	out.store_line("Its user interface uses the Barlow, Chakra Petch and Noto Sans Symbols 2 typefaces. Their licenses follow.")
	out.store_line("")
	out.store_line(rule)
	out.store_line("Godot Engine")
	out.store_line(rule)
	out.store_line(Engine.get_license_text())
	out.store_line("")
	out.store_line(rule)
	out.store_line("Third-party components of the Godot Engine")
	out.store_line(rule)
	for c in Engine.get_copyright_info():
		out.store_line("")
		out.store_line(c["name"])
		for part in c["parts"]:
			for line in part["copyright"]:
				out.store_line("  Copyright: " + line)
			out.store_line("  License: " + part["license"])
	# Godot's Windows export templates link Mesa's shader compiler (for the Direct3D 12
	# renderer), which the engine's own list leaves out. Its license is the Expat text below.
	out.store_line("")
	out.store_line("Mesa 3D Graphics Library (shader compiler, in the Windows builds)")
	out.store_line("  Copyright: Intel Corporation, Valve Corporation, Collabora Ltd., Microsoft Corporation and other Mesa contributors")
	out.store_line("  License: Expat")
	var licenses := Engine.get_license_info()
	var names := licenses.keys()
	names.sort()
	for name in names:
		out.store_line("")
		out.store_line(rule)
		out.store_line("License: " + name)
		out.store_line(rule)
		out.store_line(licenses[name])
	for i in FONTS.size():
		var text := FileAccess.get_file_as_string(args[1 + i])
		if text.strip_edges() == "":
			push_error("the license file %s is missing or empty" % args[1 + i])
		out.store_line("")
		out.store_line(rule)
		out.store_line(FONTS[i])
		out.store_line(rule)
		out.store_line(text)
	out.close()
	quit()
