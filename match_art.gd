extends RefCounted
## Blender-rendered match art (tools/blender/match_art.py -> assets/art/):
## opponent paddles with their marks, the rails, walls and blocks, hit and
## goal effects, sparks, and the optional Blender paddle and ball. main.gd
## calls these when the Art lab says "Blender"; Classic keeps the code-drawn
## look (marks.gd and main.gd's own drawing).
##
## Lit things come in two layers: `_metal` (chrome, gold and white trim,
## drawn as is) and `_light` (the lit tube in greys, multiplied by the
## paddle's colour), so one render serves every colour.

const DIR := "res://assets/art/match/"
const FRAME := Vector2(40, 124)       # a paddle frame, game px (paddle 16 x 100 + 12 px margin)
const MARGIN := 12.0
const PADDLE_W := 16.0
const CAP := 14.0                     # paddle end (cap + tube tip) kept unstretched
const SCALE := 3.0                    # PNG px per game px (tools/blender PP_SCALE)
const FX_RADIUS := 60.0               # outer radius of the last fx frame, game px
const FX_FRAME := 128.0
const ANIMATED := {pendulum = [12, 5.73], tide = [12, 3.82], vortex = [12, 5.73]}   # frames, fps (paddles.json)
const MARK_IDS := ["wall", "sniper", "spinner", "changeup", "leech", "pendulum", "bounty", "twins", "blinker",
		"tide", "shrinker", "lobber", "bruiser", "gambler", "mirror", "phantom", "saboteur", "jammer", "repeller",
		"squeeze", "champion", "collector", "eclipse", "vortex", "usurper", "hydra", "conductor", "gatekeeper",
		"fortress", "hive", "juggler", "architect"]

static var _cache := {}


static func _tex(file: String) -> Texture2D:
	if not _cache.has(file):
		_cache[file] = load(DIR + file) if ResourceLoader.exists(DIR + file) else null
	return _cache[file]


## True when the art is in the build (so a missing file falls back to Classic).
static func has_paddle(id: String) -> bool:
	return _tex("paddle_%s_metal.png" % _mark_id(id)) != null


static func _mark_id(id: String) -> String:
	return id if id in MARK_IDS else "plain"


## An opponent's (or, with id "plain", any) paddle in rect `r`. The ends
## keep their size and the middle stretches, so caps and crowns stay crisp
## on tall or short paddles. `flash` (0..1) brightens the tube toward white.
static func paddle(ci: CanvasItem, r: Rect2, id: String, color: Color, flash: float, clock: float) -> void:
	var mid := _mark_id(id)
	var metal := _tex("paddle_%s_metal.png" % mid)
	var light := _tex("paddle_%s_light.png" % mid)
	if metal == null or light == null:
		return
	var frame := 0
	if ANIMATED.has(mid):
		frame = int(clock * ANIMATED[mid][1]) % int(ANIMATED[mid][0])
	var sx := r.size.x / PADDLE_W
	var dest := Rect2(r.position.x - MARGIN * sx, r.position.y - MARGIN, FRAME.x * sx, r.size.y + MARGIN * 2.0)
	var src_x := frame * FRAME.x * SCALE
	var tint := color.lerp(Color.WHITE, 0.6 * flash)
	tint.a = color.a
	var trim := Color(1, 1, 1, color.a)
	_three_slice(ci, metal, dest, src_x, trim)
	_three_slice(ci, light, dest, src_x, tint)


## Draws one paddle frame into `dest`, stretching only the middle band.
static func _three_slice(ci: CanvasItem, tex: Texture2D, dest: Rect2, src_x: float, modulate: Color) -> void:
	var end := MARGIN + CAP                         # game px kept at each end
	var fw := FRAME.x * SCALE
	if dest.size.y <= end * 2.0 + 2.0:
		ci.draw_texture_rect_region(tex, dest, Rect2(src_x, 0, fw, FRAME.y * SCALE), modulate)
		return
	var e := end * SCALE
	var mid_src := FRAME.y * SCALE - e * 2.0
	ci.draw_texture_rect_region(tex, Rect2(dest.position, Vector2(dest.size.x, end)),
			Rect2(src_x, 0, fw, e), modulate)
	ci.draw_texture_rect_region(tex, Rect2(dest.position.x, dest.position.y + end, dest.size.x, dest.size.y - end * 2.0),
			Rect2(src_x, e, fw, mid_src), modulate)
	ci.draw_texture_rect_region(tex, Rect2(dest.position.x, dest.end.y - end, dest.size.x, end),
			Rect2(src_x, e + mid_src, fw, e), modulate)


## An armoured block (The Architect's walls, The Fortress's blocks), ends
## kept, middle stretched.
static func block(ci: CanvasItem, r: Rect2, color: Color, flash: float) -> void:
	var metal := _tex("block_metal.png")
	var light := _tex("block_light.png")
	if metal == null or light == null:
		ci.draw_rect(r, color)
		return
	var tint := color.lerp(Color.WHITE, 0.6 * flash)
	tint.a = color.a
	# The block render is 20 x 94 game px (2 px border round a 16 x 90 block).
	var src := Vector2(metal.get_width(), metal.get_height())
	var dest := r.grow(2.0)
	var e := minf(8.0, dest.size.y / 2.0)
	var es := e * SCALE
	for tex in [metal, light]:
		var m: Color = Color(1, 1, 1, color.a) if tex == metal else tint
		ci.draw_texture_rect_region(tex, Rect2(dest.position, Vector2(dest.size.x, e)), Rect2(0, 0, src.x, es), m)
		ci.draw_texture_rect_region(tex, Rect2(dest.position.x, dest.position.y + e, dest.size.x, dest.size.y - e * 2.0),
				Rect2(0, es, src.x, src.y - es * 2.0), m)
		ci.draw_texture_rect_region(tex, Rect2(dest.position.x, dest.end.y - e, dest.size.x, e),
				Rect2(0, src.y - es, src.x, es), m)


## The top or bottom wall: a chrome rail with its lit strip at the field's
## edge (y = 0 or `field_h`), in `color`.
static func rail(ci: CanvasItem, field: Vector2, bottom: bool, color: Color) -> void:
	var metal := _tex("rail_metal.png")
	var light := _tex("rail_light.png")
	if metal == null or light == null:
		return
	# The strip's centre is 1.5 px below the render's middle: put it on y = 1.5,
	# so it lies where the classic 3 px wall line does.
	var dest := Rect2(0, -6.0, field.x, 12.0)
	if bottom:
		ci.draw_set_transform(Vector2(0, field.y), 0.0, Vector2(1, -1))
	ci.draw_texture_rect(metal, dest, false, Color(1, 1, 1, color.a))
	ci.draw_texture_rect(light, dest, false, color)
	ci.draw_set_transform(Vector2.ZERO)


## A ring effect (main.gd `rings`): `t` 0 -> 1 over its life. Big rings
## (goals, fireworks) use the starburst.
static func ring(ci: CanvasItem, pos: Vector2, radius: float, t: float, color: Color) -> void:
	var nova := radius >= 90.0
	var tex := _tex("fx_nova.png" if nova else "fx_ring.png")
	if tex == null:
		return
	var frames := 14 if nova else 10
	var frame := clampi(int(t * frames), 0, frames - 1)
	var size := FX_FRAME * radius / FX_RADIUS
	var fs := FX_FRAME * SCALE
	ci.draw_texture_rect_region(tex, Rect2(pos - Vector2(size, size) / 2.0, Vector2(size, size)),
			Rect2(frame * fs, 0, fs, fs), Color(color, color.a * (1.0 - 0.6 * t)))


## One spark: a hot streak along its velocity.
static func spark(ci: CanvasItem, pos: Vector2, vel: Vector2, life_frac: float, color: Color) -> void:
	var tex := _tex("fx_spark.png")
	if tex == null:
		return
	var k := 0.5 + 0.5 * life_frac
	ci.draw_set_transform(pos, vel.angle(), Vector2(k, k))
	ci.draw_texture_rect(tex, Rect2(-8, -8, 16, 16), false, Color(color, life_frac))
	ci.draw_set_transform(Vector2.ZERO)


## The Blender ball (Art lab "Paddles & ball"), radius `r`, at the current
## draw transform's origin. Spinning: the band turns with `spin_angle`.
static func ball(ci: CanvasItem, r: float, spinning: bool, spin_angle: float) -> bool:
	var size := 48.0 * r / 7.0          # the render is 48 px across for a 14 px ball
	if spinning:
		var sheet := _tex("ball_spin_sheet.png")
		if sheet == null:
			return false
		var frame := int(fposmod(spin_angle, TAU) / TAU * 12.0) % 12
		ci.draw_texture_rect_region(sheet, Rect2(-size / 2.0, -size / 2.0, size, size), Rect2(frame * 48.0 * SCALE, 0, 48.0 * SCALE, 48.0 * SCALE))
		return true
	var tex := _tex("ball.png")
	if tex == null:
		return false
	ci.draw_texture_rect(tex, Rect2(-size / 2.0, -size / 2.0, size, size), false)
	return true
