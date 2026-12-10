extends Control
## Small neon pictures for the run map's cards, drawn like the game itself:
## an opponent's paddle(s) (a crown on top for bosses), or an icon: coin
## (shop), star (Elite), coin + star (the fork), check (a stop passed).

const PADDLE_W := 9.0
const PADDLE_H := 40.0             # a 1.0-height paddle; taller ones are capped to fit
const ICON_HEIGHT := 62.0

var kind := "paddle"               # paddle, coin, star, fork, check
var color := Color.WHITE
var heights: Array = [1.0]         # paddle: one height multiplier per paddle
var crown := false                 # paddle: draw a crown above (bosses)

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


## An opponent's paddle(s). With `show_shape` the picture follows its
## definition (The Wall is tall, The Twins are two or three small paddles,
## an Elite Pendulum has its shadow); without it (hidden info) every
## opponent gets one plain paddle in its colour.
static func paddle(def: Dictionary, p_color: Color, show_shape: bool) -> Control:
	var icon = make("paddle", p_color)
	icon.crown = def.get("boss", false)
	if show_shape:
		var h: float = def.get("height", 1.0)
		if def.get("twins", false):
			var hs := []
			for i in int(def.get("twin_count", 2)):
				hs.append(h)
			icon.heights = hs
		elif def.has("shadow"):
			icon.heights = [h, float(def.shadow)]
		else:
			icon.heights = [h]
	return icon


func _draw() -> void:
	var c := size / 2.0
	match kind:
		"paddle": _draw_paddles(c)
		"coin": _draw_coin(c, 15.0)
		"star": _draw_star(c, 17.0)
		"fork":
			_draw_coin(c + Vector2(-20, 0), 12.0)
			_draw_star(c + Vector2(20, 0), 13.0)
		"check": _draw_check(c)


func _draw_paddles(c: Vector2) -> void:
	var top_room := 14.0 if crown else 0.0
	var max_h := size.y - 8.0 - top_room
	var gap := 18.0
	var total_w := heights.size() * PADDLE_W + (heights.size() - 1) * gap
	var x := c.x - total_w / 2.0
	var mid_y := c.y + top_room / 2.0
	for h in heights:
		var ph := minf(PADDLE_H * float(h), max_h)
		_glow_rect(Rect2(x, mid_y - ph / 2.0, PADDLE_W, ph))
		x += PADDLE_W + gap
	if crown:
		_draw_crown(Vector2(c.x, mid_y - minf(PADDLE_H * float(heights.max()), max_h) / 2.0 - 7.0))


## A paddle as the game draws it: soft glow, solid body, a pale core.
func _glow_rect(r: Rect2) -> void:
	draw_texture_rect(_glow_tex(), r.grow(14.0), false, Color(color, 0.7 * color.a))
	draw_rect(r, color)
	draw_rect(Rect2(r.position.x + r.size.x * 0.35, r.position.y + 3.0, r.size.x * 0.3, r.size.y - 6.0),
			Color(1, 1, 1, 0.35 * color.a))


func _glow_line(points: PackedVector2Array, width: float, closed := false) -> void:
	if closed:
		points.append(points[0])
	draw_polyline(points, Color(color, 0.12 * color.a), width + 5.0, true)
	draw_polyline(points, color, width, true)


func _draw_crown(base: Vector2) -> void:
	var w := 22.0
	var h := 12.0
	var pts := PackedVector2Array([
		base + Vector2(-w / 2, 0), base + Vector2(-w / 2, -h), base + Vector2(-w / 4, -h * 0.45),
		base + Vector2(0, -h), base + Vector2(w / 4, -h * 0.45), base + Vector2(w / 2, -h),
		base + Vector2(w / 2, 0)])
	draw_colored_polygon(pts, Color(color, 0.35 * color.a))
	_glow_line(pts, 2.0, true)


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
