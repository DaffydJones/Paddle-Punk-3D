extends Control
## Small neon pictures for the run map's cards. For an opponent it's a live
## preview: its paddle(s) drawn the way a match draws them (same size ratio,
## glow and mark from marks.gd, boss spikes, Elite orange) and moving the
## way it moves (The Blinker hops, The Pendulum never stops, The Phantom
## fades, The Twins guard their own zones). Marks show with hidden info too:
## they're how names-only players learn who is who by sight.
## Other cards get an icon: coin (shop), coin + star (the fork), check (beaten).
## With the Art lab's opponent art on Blender (main.gd sets `art`), the
## paddles are the match's Blender renders (match_art.gd), as in a match.

const Marks := preload("res://marks.gd")
const Opponents := preload("res://opponents.gd")
const Settings := preload("res://settings.gd")
const MatchArt := preload("res://match_art.gd")
const ICON_HEIGHT := 62.0
const PREVIEW_HEIGHT := 88.0       # opponent previews: room for a tall paddle to move
const SCALE := 0.6                 # match pixels -> card pixels (smaller if it wouldn't fit)
const GAME_PADDLE := Vector2(16, 100)   # main.gd PADDLE_SIZE
const COLOR_AI := Color(1.0, 0.25, 0.75)  # main.gd COLOR_AI: opponents without their own colour

var kind := "paddle"               # paddle, coin, star, fork, check
var color := Color.WHITE
var def := {}                      # paddle: the opponent (Opponents.make / make_boss)
var _phase := 0.0                  # so two previews side by side don't move in step

static var art := true             # Art lab "marks" == "blender" (main.gd); compendium.gd reads it too
static var _glow: GradientTexture2D  # soft round glow, white -> clear (as in main.gd)


static func _glow_tex() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.5))
		g.set_color(1, Color(1, 1, 1, 0.0))
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 64
		_glow.height = 64
	return _glow


static func make(p_kind: String, p_color: Color) -> Control:
	var icon = load("res://map_icon.gd").new()
	icon.kind = p_kind
	icon.color = p_color
	icon.custom_minimum_size = Vector2(0, ICON_HEIGHT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## A live preview of an opponent, as it looks and moves in a match.
static func paddle(p_def: Dictionary) -> Control:
	var icon = make("paddle", p_def.get("color", COLOR_AI))
	icon.def = p_def
	icon.custom_minimum_size.y = PREVIEW_HEIGHT
	icon._phase = randf() * TAU
	return icon


func _process(_delta: float) -> void:
	if kind == "paddle":
		queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	match kind:
		"paddle": _draw_preview()
		"coin": _draw_coin(c, 15.0)
		"star": _draw_star(c, 17.0)
		"fork":
			_draw_coin(c + Vector2(-20, 0), 12.0)
			_draw_star(c + Vector2(20, 0), 13.0)
		"check": _draw_check(c)


## The opponent in match pixels: a lane as tall as the card allows, its
## paddles placed and moved in it, then scaled down into the card.
func _draw_preview() -> void:
	var t := Time.get_ticks_msec() / 1000.0 + _phase
	var id := str(def.get("id", ""))
	var h: float = GAME_PADDLE.y * float(def.get("height", 1.0))
	# Lane height in match px: what the card shows, or enough for every paddle.
	var needed := h * 1.15
	if def.get("twins", false):
		needed = h * int(def.get("twin_count", 2)) * 1.2
	elif def.has("hydra_start"):
		var ph0: float = GAME_PADDLE.y * float(def.get("hydra_height", 1.0))
		needed = (ph0 * Opponents.HYDRA_SPACING * (int(def.hydra_start) - 1) + ph0) * 1.15
	var scale := minf(SCALE, size.y / needed)
	var lane := size.y / scale
	var alpha := 1.0
	if def.has("phantom_reveal") or def.has("eclipse_light"):
		# Shows only while the ball is near: fade in and out.
		alpha = clampf(0.5 + 0.9 * sin(t * 1.3), 0.0, 1.0)
	var rects: Array[Rect2] = []
	if def.get("twins", false):
		# One small paddle per zone of the goal, each moving in its own.
		var n := int(def.get("twin_count", 2))
		for i in n:
			var zone := lane / n
			var free := maxf(zone - h, 0.0)
			var y := zone * i + free * (0.5 + 0.45 * sin(t * 1.4 + i * 2.1))
			rects.append(Rect2(-GAME_PADDLE.x / 2.0, y, GAME_PADDLE.x, h))
	elif def.has("hydra_start"):
		# Pieces in a column, moving as one.
		var n := int(def.hydra_start)
		var ph: float = GAME_PADDLE.y * float(def.get("hydra_height", 1.0))
		var step := ph * Opponents.HYDRA_SPACING
		var span := step * (n - 1) + ph
		var top := _glide(t, lane, span, 1.0)
		for i in n:
			rects.append(Rect2(-GAME_PADDLE.x / 2.0, top + step * i, GAME_PADDLE.x, ph))
	else:
		var top: float
		if def.has("blink_interval"):
			# No sliding: it jumps to a new spot every interval.
			var interval: float = def.blink_interval
			var hop := floorf(t / interval)
			top = (lane - h) * (0.5 + 0.45 * sin(hop * 2.3))
			if fmod(t, interval) > interval - Opponents.BLINK_TELL:
				alpha = 0.6 if Settings.reduce_flashing else (0.25 if fmod(t, 0.05) < 0.025 else 1.0)
		elif def.get("pendulum", false):
			top = _glide(t * 1.6, lane, h, 1.0)        # never stops, end to end
		else:
			top = _glide(t, lane, h, 0.7)
		rects.append(Rect2(-GAME_PADDLE.x / 2.0, top, GAME_PADDLE.x, h))
		if def.has("shadow"):
			# Elite Pendulum: a second paddle sweeping the other way.
			var sh: float = GAME_PADDLE.y * float(def.shadow)
			rects.append(Rect2(-GAME_PADDLE.x / 2.0, lane - top - h / 2.0 - sh / 2.0, GAME_PADDLE.x, sh))

	draw_set_transform(Vector2(size.x / 2.0, 0.0), 0.0, Vector2(scale, scale))
	var col := Color(color, color.a * alpha)
	for i in rects.size():
		var r := rects[i]
		var c := col.darkened(0.15) if def.has("shadow") and i == 1 else col
		if art and MatchArt.has_paddle(id):
			# As main.gd _draw_art_paddle: the glow, then chrome and tube.
			draw_texture_rect(_glow_tex(), r.grow(22.0), false, Color(c, c.a * 0.6))
			MatchArt.paddle(self, r, id, c, 0.0, t)
		else:
			_game_paddle(r, c)
			Marks.draw(self, r, id, c.a, def.get("boss", false), t)
	draw_set_transform(Vector2.ZERO)


## Top of a paddle `h` tall gliding up and down a lane (match px).
func _glide(t: float, lane: float, h: float, reach: float) -> float:
	var free := maxf(lane - h, 0.0)
	return free * (0.5 + 0.5 * reach * sin(t * 1.1))


## main.gd _draw_glow_rect, in match pixels.
func _game_paddle(r: Rect2, c: Color) -> void:
	draw_texture_rect(_glow_tex(), r.grow(22.0), false, Color(c, c.a * 0.6))
	draw_rect(r, c)
	draw_rect(Rect2(r.position.x + r.size.x * 0.35, r.position.y + 3.0, r.size.x * 0.3, r.size.y - 6.0),
			Color(1, 1, 1, 0.35 * c.a))


func _glow_line(points: PackedVector2Array, width: float, closed := false) -> void:
	if closed:
		points.append(points[0])
	draw_polyline(points, Color(color, 0.12 * color.a), width + 5.0, true)
	draw_polyline(points, color, width, true)


func _draw_coin(c: Vector2, r: float) -> void:
	draw_texture_rect(_glow_tex(), Rect2(c - Vector2.ONE * (r + 12.0), Vector2.ONE * (r + 12.0) * 2.0), false,
			Color(color, 0.6 * color.a))
	draw_circle(c, r, Color(color, 0.15 * color.a))
	draw_arc(c, r, 0, TAU, 32, color, 3.0, true)
	draw_arc(c, r * 0.62, 0, TAU, 24, Color(color, 0.6 * color.a), 1.5, true)
	draw_line(c + Vector2(0, -r * 0.4), c + Vector2(0, r * 0.4), color, 3.0, true)


func _draw_star(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rad := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2.from_angle(-PI / 2.0 + TAU * i / 10.0) * rad)
	draw_texture_rect(_glow_tex(), Rect2(c - Vector2.ONE * (r + 10.0), Vector2.ONE * (r + 10.0) * 2.0), false,
			Color(color, 0.5 * color.a))
	draw_colored_polygon(pts, Color(color, 0.3 * color.a))
	_glow_line(pts, 2.0, true)


func _draw_check(c: Vector2) -> void:
	_glow_line(PackedVector2Array([c + Vector2(-12, 0), c + Vector2(-3, 9), c + Vector2(13, -10)]), 3.5)
