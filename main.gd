extends Node2D
## Paddle Punk, milestone 2: player (left) vs. simple AI (right), first to WIN_SCORE.
## Everything is drawn with _draw() and moved by hand — no physics engine —
## so the bounce rules are easy to read and tweak.

const FIELD := Vector2(1152, 648)
const PADDLE_SIZE := Vector2(16, 100)
const PADDLE_MARGIN := 40.0        # gap between screen edge and paddle
const BALL_SIZE := 14.0
const PLAYER_SPEED := 520.0
const AI_SPEED := 360.0            # slower than the player so the AI can be beaten
const AI_AIM_ERROR := 45.0         # AI aims up to this many px off the ball
const BALL_START_SPEED := 420.0
const BALL_SPEEDUP := 1.06         # multiplier on every paddle hit
const BALL_MAX_SPEED := 950.0
# Return angle = hit-spot tilt + paddle-movement tilt, capped at MAX_BOUNCE_ANGLE.
# Movement is the main aiming control: move up while hitting -> ball goes up.
const HIT_SPOT_ANGLE := 0.7        # radians (~40°) from hitting the paddle tip
const MOVE_ANGLE := 0.6            # radians (~34°) from moving at full player speed
const MAX_BOUNCE_ANGLE := 1.0      # radians (~57°) overall cap

# Side hits: the ball has already slipped past the paddle's face and touches
# its top/bottom edge. Caught within SIDE_SAVE_WINDOW seconds of passing the
# face -> a steep save back to the opponent. Later -> only knocked up/down,
# still heading for your goal.
const SIDE_SAVE_WINDOW := 0.04     # seconds (~2.5 frames at 60 fps)
const SIDE_SAVE_ANGLE := 1.13      # radians (~65°), steeper than any normal return
const SIDE_ESCAPE_MARGIN := 60.0   # deflects leave this much faster than the paddle so it can't re-catch the ball
const WIN_SCORE := 5
const SERVE_DELAY := 1.0

const STICK_DEADZONE := 0.2

# Neon-on-black (see DESIGN.md "Art, audio and feel").
const COLOR_BG := Color(0.02, 0.01, 0.05)
const COLOR_FG := Color(0.92, 0.92, 0.98)
const COLOR_PLAYER := Color(0.2, 0.95, 1.0)     # cyan
const COLOR_AI := Color(1.0, 0.25, 0.75)        # magenta
const COLOR_BALL := Color(1.0, 0.95, 0.55)      # warm yellow

enum State { SERVING, PLAYING, GAME_OVER }

var state := State.SERVING
var scores := [0, 0]               # [player, ai]
var left_y := FIELD.y / 2.0        # paddle centres
var right_y := FIELD.y / 2.0
var left_vel := 0.0               # paddle speeds this frame (px/s, + = down)
var right_vel := 0.0
var ball_pos := FIELD / 2.0        # ball centre
var ball_vel := Vector2.ZERO
var serve_timer := SERVE_DELAY
var serve_dir := 1                 # +1 = towards AI, -1 = towards player
var ai_offset := 0.0

var player_score_label: Label
var ai_score_label: Label
var message_label: Label


func _ready() -> void:
	randomize()
	player_score_label = _make_label(64, Vector2(-120, 24), COLOR_PLAYER)
	ai_score_label = _make_label(64, Vector2(120, 24), COLOR_AI)
	message_label = _make_label(32, Vector2(0, FIELD.y / 2.0 + 60), COLOR_FG)
	serve_dir = 1 if randf() < 0.5 else -1
	_reset_ball()
	_update_labels()


func _make_label(font_size: int, pos: Vector2, color: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = Vector2(FIELD.x, font_size + 16)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func _physics_process(delta: float) -> void:
	_move_player(delta)
	_move_ai(delta)

	match state:
		State.SERVING:
			serve_timer -= delta
			if serve_timer <= 0.0:
				_launch_ball()
		State.PLAYING:
			_move_ball(delta)

	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if state == State.GAME_OVER and event.is_action_pressed("ui_accept"):
		_new_match()


# --- Paddles ---------------------------------------------------------------

func _move_player(delta: float) -> void:
	var dir := 0.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		dir -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		dir += 1.0
	# Gamepad: left stick or d-pad on any connected controller.
	for pad in Input.get_connected_joypads():
		var stick := Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y)
		if absf(stick) > STICK_DEADZONE:
			dir += stick
		if Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_UP):
			dir -= 1.0
		if Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_DOWN):
			dir += 1.0
	dir = clampf(dir, -1.0, 1.0)
	var old_y := left_y
	left_y = _clamp_paddle(left_y + dir * PLAYER_SPEED * delta)
	left_vel = (left_y - old_y) / delta   # 0 when pinned against a wall


func _move_ai(delta: float) -> void:
	# Chase the ball only while it's heading our way; otherwise drift to centre.
	var target := FIELD.y / 2.0
	if state == State.PLAYING and ball_vel.x > 0.0:
		target = ball_pos.y + ai_offset
	var old_y := right_y
	var diff := target - right_y
	if absf(diff) > 4.0:
		right_y += signf(diff) * minf(AI_SPEED * delta, absf(diff))
	right_y = _clamp_paddle(right_y)
	right_vel = (right_y - old_y) / delta


func _clamp_paddle(y: float) -> float:
	var half := PADDLE_SIZE.y / 2.0
	return clampf(y, half, FIELD.y - half)


# --- Ball ------------------------------------------------------------------

func _move_ball(delta: float) -> void:
	var r := BALL_SIZE / 2.0
	var prev := ball_pos
	ball_pos += ball_vel * delta

	# Top / bottom walls.
	if ball_pos.y - r < 0.0:
		ball_pos.y = r
		ball_vel.y = absf(ball_vel.y)
	elif ball_pos.y + r > FIELD.y:
		ball_pos.y = FIELD.y - r
		ball_vel.y = -absf(ball_vel.y)

	# Paddles: check whether the ball's front edge crossed the paddle's face
	# this frame (so a fast ball can't tunnel through).
	var left_face := PADDLE_MARGIN + PADDLE_SIZE.x
	var right_face := FIELD.x - PADDLE_MARGIN - PADDLE_SIZE.x
	if ball_vel.x < 0.0 and prev.x - r >= left_face and ball_pos.x - r <= left_face \
			and _overlaps_paddle(left_y):
		ball_pos.x = left_face + r
		_bounce(left_y, left_vel, 1)
		ai_offset = randf_range(-AI_AIM_ERROR, AI_AIM_ERROR)
	elif ball_vel.x > 0.0 and prev.x + r <= right_face and ball_pos.x + r >= right_face \
			and _overlaps_paddle(right_y):
		ball_pos.x = right_face - r
		_bounce(right_y, right_vel, -1)
	elif ball_vel.x < 0.0 and _side_hit(left_y, left_vel, PADDLE_MARGIN, 1):
		ai_offset = randf_range(-AI_AIM_ERROR, AI_AIM_ERROR)
	elif ball_vel.x > 0.0:
		_side_hit(right_y, right_vel, right_face, -1)

	# Out of bounds -> point.
	if ball_pos.x < -BALL_SIZE:
		_score(1)
	elif ball_pos.x > FIELD.x + BALL_SIZE:
		_score(0)


## Handles the ball touching a paddle's top or bottom edge after it has
## already passed the front face. `paddle_x` is the paddle's left edge;
## `dir` is the direction a save sends the ball (+1 = right). Returns true
## if the ball was sent back (a save), false for a deflect or no contact.
func _side_hit(paddle_y: float, paddle_vel: float, paddle_x: float, dir: int) -> bool:
	var r := BALL_SIZE / 2.0
	var paddle_rect := Rect2(Vector2(paddle_x, paddle_y - PADDLE_SIZE.y / 2.0), PADDLE_SIZE)
	var ball_rect := Rect2(ball_pos - Vector2(r, r), Vector2(BALL_SIZE, BALL_SIZE))
	if not paddle_rect.intersects(ball_rect):
		return false

	# Which edge: -1 = top (push ball up), +1 = bottom (push ball down).
	var edge := -1.0 if ball_pos.y < paddle_y else 1.0
	ball_pos.y = paddle_y + edge * (PADDLE_SIZE.y / 2.0 + r + 0.5)

	# How long ago did the ball's leading edge pass the face?
	var face_x := paddle_x + PADDLE_SIZE.x if dir == 1 else paddle_x
	var depth := absf((ball_pos.x - r * dir) - face_x)
	var time_past := depth / maxf(absf(ball_vel.x), 1.0)

	if time_past <= SIDE_SAVE_WINDOW:
		# Pop the ball back in front of the face so it's clear of the paddle.
		ball_pos.x = face_x + r * dir
		var speed := minf(ball_vel.length() * BALL_SPEEDUP, BALL_MAX_SPEED)
		var angle := edge * SIDE_SAVE_ANGLE
		ball_vel = Vector2(cos(angle) * dir, sin(angle)) * speed
		return true

	ball_vel.y = edge * maxf(absf(ball_vel.y), absf(paddle_vel) + SIDE_ESCAPE_MARGIN)
	return false


func _overlaps_paddle(paddle_y: float) -> bool:
	return absf(ball_pos.y - paddle_y) <= PADDLE_SIZE.y / 2.0 + BALL_SIZE / 2.0


## Return angle: moving the paddle while hitting tilts the ball the same way,
## and hitting off-centre adds more tilt (top half = up, bottom half = down).
## Each hit also speeds the ball up a little.
func _bounce(paddle_y: float, paddle_vel: float, dir: int) -> void:
	var reach := PADDLE_SIZE.y / 2.0 + BALL_SIZE / 2.0
	var offset := clampf((ball_pos.y - paddle_y) / reach, -1.0, 1.0)
	var motion := clampf(paddle_vel / PLAYER_SPEED, -1.0, 1.0)
	var angle := clampf(offset * HIT_SPOT_ANGLE + motion * MOVE_ANGLE, -MAX_BOUNCE_ANGLE, MAX_BOUNCE_ANGLE)
	var speed := minf(ball_vel.length() * BALL_SPEEDUP, BALL_MAX_SPEED)
	ball_vel = Vector2(cos(angle) * dir, sin(angle)) * speed


func _reset_ball() -> void:
	ball_pos = FIELD / 2.0
	ball_vel = Vector2.ZERO
	serve_timer = SERVE_DELAY
	state = State.SERVING


func _launch_ball() -> void:
	var angle := randf_range(-0.45, 0.45)
	ball_vel = Vector2(cos(angle) * serve_dir, sin(angle)) * BALL_START_SPEED
	ai_offset = randf_range(-AI_AIM_ERROR, AI_AIM_ERROR)
	state = State.PLAYING


# --- Scoring ---------------------------------------------------------------

func _score(side: int) -> void:
	scores[side] += 1
	# Serve towards whoever just lost the point.
	serve_dir = -1 if side == 1 else 1
	if scores[side] >= WIN_SCORE:
		state = State.GAME_OVER
		ball_vel = Vector2.ZERO
	else:
		_reset_ball()
	_update_labels()


func _new_match() -> void:
	scores = [0, 0]
	left_y = FIELD.y / 2.0
	right_y = FIELD.y / 2.0
	_reset_ball()
	_update_labels()


func _update_labels() -> void:
	player_score_label.text = str(scores[0])
	ai_score_label.text = str(scores[1])
	if state == State.GAME_OVER:
		var winner := "YOU WIN!" if scores[0] > scores[1] else "CPU WINS"
		message_label.text = "%s\nPress Enter or Space to play again" % winner
	elif scores == [0, 0]:
		message_label.text = "W/S, arrows or stick to move — first to %d" % WIN_SCORE
	else:
		message_label.text = ""


# --- Drawing ---------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, FIELD), COLOR_BG)

	# Thin solid midline, faintly tinted.
	draw_line(Vector2(FIELD.x / 2.0, 0), Vector2(FIELD.x / 2.0, FIELD.y), Color(COLOR_FG, 0.12), 2.0)

	var half := PADDLE_SIZE / 2.0
	_draw_glow_rect(Rect2(Vector2(PADDLE_MARGIN, left_y - half.y), PADDLE_SIZE), COLOR_PLAYER)
	_draw_glow_rect(Rect2(Vector2(FIELD.x - PADDLE_MARGIN - PADDLE_SIZE.x, right_y - half.y), PADDLE_SIZE), COLOR_AI)

	if state != State.GAME_OVER:
		var r := BALL_SIZE / 2.0
		for i in range(3, 0, -1):
			draw_circle(ball_pos, r + i * 4.0, Color(COLOR_BALL, 0.08))
		draw_circle(ball_pos, r, COLOR_BALL)


## Cheap neon glow: a few translucent, larger copies behind the solid shape.
func _draw_glow_rect(rect: Rect2, color: Color) -> void:
	for i in range(3, 0, -1):
		draw_rect(rect.grow(i * 4.0), Color(color, 0.08))
	draw_rect(rect, color)
