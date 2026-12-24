class_name WeatherLayer
extends Node2D
## The weather, printed on an acetate sheet over the board: fine diagonal hatching for rain
## (heavier for a storm, with its lightning), a stipple for fog, a flat tint for haze and overcast.
## The patterns are small tiling textures anchored to the board and drawn only over the visible
## part of it; the sheet redraws only when the view, the weather or a lightning flash changes.

var weather := "clear":
	set(v):
		weather = v
		queue_redraw()
var _flash := 0.0
var _next_flash := 4.0
var _last_view := Rect2()

const _PERIOD := 32   # texels in a pattern tile: one world unit each
static var _tiles := {}


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## How each weather prints: "hatch" (rain), "storm", "stipple" (fog), "tint" (haze, overcast), or
## nothing.
static func pattern(w: String) -> String:
	match w:
		"rain":
			return "hatch"
		"storm":
			return "storm"
		"fog":
			return "stipple"
		"haze", "overcast":
			return "tint"
	return ""


func _process(delta: float) -> void:
	if pattern(weather) == "":
		return
	var vr := _visible_rect()
	if vr != _last_view:
		_last_view = vr
		queue_redraw()
	if weather == "storm":
		_next_flash -= delta
		if _next_flash <= 0.0:
			_flash = 0.0 if Effects.reduce_flashing else 1.0
			_next_flash = randf_range(3.5, 9.0)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 3.0)
		queue_redraw()


func _visible_rect() -> Rect2:
	var inv := get_canvas_transform().affine_inverse()
	var size := get_viewport_rect().size
	var a := inv * Vector2.ZERO
	var b := inv * size
	return Rect2(a, b - a)


func _draw() -> void:
	var pat := pattern(weather)
	if pat == "":
		return
	var vr := _visible_rect()
	if pat == "tint":
		draw_rect(vr, Color(Palette.ACETATE, 0.06))
	else:
		# Snapped to the tile so the pattern stays put on the board while the view moves.
		var p := (vr.position / _PERIOD).floor() * _PERIOD
		var r := Rect2(p, vr.end - p + Vector2(_PERIOD, _PERIOD))
		var alpha: float = {"hatch": 0.1, "storm": 0.16, "stipple": 0.08}[pat]
		draw_texture_rect(_tile(pat), r, true, Color(Palette.BONE, alpha))
	if _flash > 0.0:
		draw_rect(vr, Color(Palette.BONE, _flash * 0.3))


## A pattern's tile: white marks on clear, tinted when drawn.
static func _tile(pat: String) -> Texture2D:
	if _tiles.has(pat):
		return _tiles[pat]
	var n := _PERIOD
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	match pat:
		"hatch", "storm":
			# Diagonal lines, down to the left, 8 texels apart (4 and wider for a storm).
			var gap := 8 if pat == "hatch" else 4
			var width := 1.0 if pat == "hatch" else 1.4
			for y in n:
				for x in n:
					var d := fposmod(float(x + y), float(gap))
					var cover := clampf(width - minf(d, gap - d) + 0.5, 0.0, 1.0)
					if cover > 0.0:
						img.set_pixel(x, y, Color(1, 1, 1, cover))
		"stipple":
			var rng := RandomNumberGenerator.new()
			rng.seed = 23
			for k in 14:
				img.set_pixel(rng.randi_range(0, n - 1), rng.randi_range(0, n - 1), Color(1, 1, 1, 1))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tiles[pat] = tex
	return tex
