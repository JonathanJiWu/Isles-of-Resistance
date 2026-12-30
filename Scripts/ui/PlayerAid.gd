class_name PlayerAid
extends Control
## The player aid: a printed card on the console's lower left that reads the board. Each row is a
## real miniature drawn with Pieces, and its line.

const ROWS := [["military", "Military site: cobalt tile, white glyph"], ["civil", "Civil site: bone tile"],
	["capital", "Objective: gold tile (the capital)"], ["foundry", "The foundry: magenta, foil edge"],
	["friendly", "Your units: cobalt disc"], ["hostile", "Hostile: red diamond, line = heading"],
	["stale", "Last seen: printed outline, not a tile"], ["estimate", "Estimate: printed in teal"],
	["marker", "Marker on a site: its state"]]
const _ROW := 26.0
const _TOP := 50.0


## Whether the aid shows: the player's choice (0 hidden, 1 shown) or, until they make one (-1),
## on Recruit and in the campaign's first mission.
static func shown(setting: int, difficulty: String, mission_num: int) -> bool:
	if setting >= 0:
		return setting == 1
	return difficulty == "recruit" or mission_num == 1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP   # it lies on the map: nothing under it is meant
	custom_minimum_size = Vector2(262, _TOP + ROWS.size() * _ROW + 12.0)


func _draw() -> void:
	draw_style_box(UITheme.paper_box(), Rect2(Vector2.ZERO, size))
	var bold: Font = UITheme.font_bold if UITheme.font_bold != null else ThemeDB.fallback_font
	var body: Font = UITheme.font_regular if UITheme.font_regular != null else ThemeDB.fallback_font
	draw_string(bold, Vector2(16, 24), "P L A Y E R   A I D", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Palette.INK)
	draw_string(body, Vector2(16, 38), "READING THE BOARD", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(Palette.INK, 0.7))
	var n: int = Palette.RAMP.size()
	for i in n:
		draw_rect(Rect2(size.x - 16 - 30 + 5.0 * i, 18, 5.0, 2.0), Palette.RAMP[i])
	for i in ROWS.size():
		var y := _TOP + i * _ROW
		_miniature(String(ROWS[i][0]), Vector2(30, y + 11))
		draw_string(body, Vector2(54, y + 16), String(ROWS[i][1]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 12, Palette.INK)


func _miniature(what: String, c: Vector2) -> void:
	var s := 20.0
	match what:
		"military":
			Pieces.counter(self, c, s, "military", "radar")
		"civil":
			Pieces.counter(self, c, s, "civil", "harbor")
		"capital":
			Pieces.counter(self, c, s, "capital", "capital")
		"foundry":
			Pieces.counter(self, c, s, "foundry", "city", PackedStringArray(), 0.0, true)
		"friendly":
			Pieces.token(self, c, s, "friendly", "unit", "interceptor", -PI * 0.5)
		"hostile":
			Pieces.token(self, c, s * 0.9, "hostile", "enemy", "bomber", PI)
			draw_line(c + Vector2(-s * 0.5, 0), c + Vector2(-s * 0.5 - 7, 0), Palette.SIGNAL_RED, 1.4, true)
		"stale":
			Pieces.outline(self, Pieces.Shape.DIAMOND, c, s * 0.9, Palette.SIGNAL_RED)
			Glyphs.draw(self, "enemy", "bomber", c, s * 0.5, Palette.SIGNAL_RED, -PI * 0.5)
		"estimate":
			for k in range(0, 6, 2):
				draw_arc(c + Vector2(0, 10), 13.0, -PI * 0.85 + k * 0.23, -PI * 0.85 + (k + 1) * 0.23, 4, Palette.TEAL, 1.6, true)
			var font: Font = UITheme.font_bold if UITheme.font_bold != null else ThemeDB.fallback_font
			draw_string(font, c + Vector2(-4, 6), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Palette.on_paper(Palette.TEAL))
		"marker":
			Pieces.counter(self, c, s, "military", "flak")
			Pieces.chit(self, c + Vector2(s * 0.42, -s * 0.42), s * 0.42, "damaged")
