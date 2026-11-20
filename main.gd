extends Node2D
## Paddle Punk: player (left) vs. simple AI (right), first to WIN_SCORE.
## Everything is drawn with _draw() and moved by hand — no physics engine —
## so the bounce rules are easy to read and tweak.
## Sounds: sfx.gd. Data: upgrades.gd, opponents.gd. Screens: run_map.gd,
## upgrade_picker.gd (styled by ui_style.gd).
##
## Run flow (DESIGN.md "Run structure"): map -> choose 1 of 2 opponents ->
## match -> win -> pick 1 of 3 upgrades -> map ... 3 matches, then the floor
## boss. Lose any match -> run over. Beat the boss -> floor cleared (only
## floor 1 exists so far). Upgrades and coins last for the whole run.

const Upgrades := preload("res://upgrades.gd")
const Opponents := preload("res://opponents.gd")
const UpgradePicker := preload("res://upgrade_picker.gd")
const RunMap := preload("res://run_map.gd")

const FIELD := Vector2(1152, 648)
const PADDLE_SIZE := Vector2(16, 100)
const PADDLE_MARGIN := 40.0        # gap between screen edge and paddle
const BALL_SIZE := 14.0
const PLAYER_SPEED := 520.0
const BALL_START_SPEED := 420.0
const BALL_SPEEDUP := 1.06         # multiplier on every paddle hit
const BALL_MAX_SPEED := 950.0      # cap on rally speed (Heavy Hit can go past it)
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
const WIN_SCORE := 3             # first to 3 (was 5; shortened after playtesting)
const SERVE_DELAY := 1.0
const PICK_DELAY := 1.0            # pause after a won match before the upgrade pick appears

const STICK_DEADZONE := 0.2

# Neon-on-black (see DESIGN.md "Art, audio and feel").
const COLOR_BG := Color(0.02, 0.01, 0.05)
const COLOR_FG := Color(0.92, 0.92, 0.98)
const COLOR_PLAYER := Color(0.2, 0.95, 1.0)     # cyan
const COLOR_AI := Color(1.0, 0.25, 0.75)        # magenta
const COLOR_BALL := Color(1.0, 0.95, 0.55)      # warm yellow

# Game feel ("juice"). Rule from DESIGN.md: effects never hide the ball.
const SHAKE_MAX_OFFSET := 9.0      # px at full shake
const SHAKE_DECAY := 2.2           # shake fades by this much per second
const SHAKE_HIT_MIN_SPEED := 600.0 # paddle hits slower than this don't shake
const GOAL_FREEZE := 0.14          # seconds the game holds still on a goal
const SAVE_FREEZE := 0.06          # brief hit-stop on a side save
const SQUASH_TIME := 0.12
const SQUASH_AMOUNT := 0.45        # 0.45 = squashed to 55% on impact
const TRAIL_MAX := 16              # trail length at top speed
const FLASH_TIME := 0.18           # paddle / goal-edge flash
const SPARK_LIFE := 0.35
const PITCH_RANGE := 0.8           # sounds rise up to +80% pitch at top speed

var sfx := preload("res://sfx.gd").new()
var shake := 0.0                   # 0..1, offset grows with shake²
var freeze_timer := 0.0
var reset_pending := false        # serve the next point once the goal freeze ends
var squash_timer := 0.0
var squash_scale := Vector2.ONE    # ball scale at full squash
var trail: Array[Vector2] = []
var paddle_flash: Array[float] = [0.0, 0.0]   # [player, ai]
var goal_flash: Array[float] = [0.0, 0.0]     # [left edge, right edge]
var sparks := []                   # each: {pos, vel, life, color}

enum State { MAP, SERVING, PLAYING, MATCH_WON, RUN_OVER, RUN_WON }

var state := State.SERVING
var scores := [0, 0]               # [player, ai]
var left_y := FIELD.y / 2.0        # paddle centres
var right_y := FIELD.y / 2.0
var left_vel := 0.0               # paddle speeds this frame (px/s, + = down)
var right_vel := 0.0
var ball_pos := FIELD / 2.0        # ball centre
var ball_vel := Vector2.ZERO
var rally_speed := BALL_START_SPEED  # base speed, +6% per hit; returns build on this
var serve_timer := SERVE_DELAY
var serve_dir := 1                 # +1 = towards AI, -1 = towards player
var ai_offset := 0.0

# Run state: kept between matches, cleared when a run ends.
var floor_number := 1
var step := 0                      # 0..MATCHES_PER_FLOOR-1 = regular match, last = boss
var beaten := []                   # opponent ids beaten on this floor, in order
var coins := 0
var owned := {}                    # upgrade id -> stacks

# Current opponent (see opponents.gd for the fields).
var opponent_id := "rookie"
var opponent: Dictionary = Opponents.ALL["rookie"]
var ai_growth := 0.0               # Gatekeeper: extra paddle height from your points

var player_score_label: Label
var ai_score_label: Label
var message_label: Label
var match_label: Label
var coins_label: Label
var upgrades_label: Label


func _ready() -> void:
	randomize()
	add_child(sfx)
	# The background is the clear colour, so labels can sit behind the ball
	# (z_index -1) without the field covering them.
	RenderingServer.set_default_clear_color(COLOR_BG)
	player_score_label = _make_label(64, Vector2(-120, 24), COLOR_PLAYER)
	ai_score_label = _make_label(64, Vector2(120, 24), COLOR_AI)
	message_label = _make_label(32, Vector2(0, FIELD.y / 2.0 + 60), COLOR_FG)
	match_label = _make_label(18, Vector2(20, 14), Color(COLOR_FG, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
	coins_label = _make_label(18, Vector2(-20, 14), Upgrades.TYPE_COLORS["Economy"], HORIZONTAL_ALIGNMENT_RIGHT)
	upgrades_label = _make_label(16, Vector2(20, FIELD.y - 34), Color(COLOR_FG, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
	_new_run()


func _make_label(font_size: int, pos: Vector2, color: Color,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = Vector2(FIELD.x, font_size + 16)
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.z_index = -1             # text draws under the ball, never over it
	add_child(label)
	return label


func _physics_process(delta: float) -> void:
	# Freeze-frame: gameplay holds still; effects in _process keep animating.
	if freeze_timer > 0.0:
		freeze_timer -= delta
		return
	if reset_pending:
		reset_pending = false
		_reset_ball()

	_move_player(delta)
	_move_ai(delta)

	match state:
		State.SERVING:
			serve_timer -= delta
			if serve_timer <= 0.0:
				_launch_ball()
		State.PLAYING:
			_move_ball(delta)
			_update_trail()


## Visual effects run every rendered frame, independent of the freeze.
func _process(delta: float) -> void:
	shake = maxf(shake - SHAKE_DECAY * delta, 0.0)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * SHAKE_MAX_OFFSET * shake * shake
	squash_timer = maxf(squash_timer - delta, 0.0)
	for i in 2:
		paddle_flash[i] = maxf(paddle_flash[i] - delta, 0.0)
		goal_flash[i] = maxf(goal_flash[i] - delta, 0.0)
	for s in sparks:
		s.pos += s.vel * delta
		s.vel *= 1.0 - 4.0 * delta     # drag
		s.life -= delta
	sparks = sparks.filter(func(s): return s.life > 0.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if (state == State.RUN_OVER or state == State.RUN_WON) and event.is_action_pressed("ui_accept"):
		_new_run()


# --- Upgrades --------------------------------------------------------------

func stacks(id: String) -> int:
	return owned.get(id, 0)


## Paddle size for a side (0 = player, 1 = AI). Long Paddle makes yours
## taller; the opponent's height comes from its definition (+ boss growth).
func _paddle_size(side: int) -> Vector2:
	if side == 1:
		return Vector2(PADDLE_SIZE.x, PADDLE_SIZE.y * opponent.height * (1.0 + ai_growth))
	return Vector2(PADDLE_SIZE.x, PADDLE_SIZE.y * (1.0 + Upgrades.LONG_PADDLE_BONUS * stacks("long_paddle")))


func _player_speed() -> float:
	return PLAYER_SPEED * (1.0 + Upgrades.QUICK_FEET_BONUS * stacks("quick_feet"))


## Speed of a return by `side`. Every hit raises the shared rally speed by
## BALL_SPEEDUP; Heavy Hit makes *your* returns faster than that without
## compounding, so the bonus stays the same size all rally long.
func _return_speed(side: int) -> float:
	rally_speed = minf(rally_speed * BALL_SPEEDUP, BALL_MAX_SPEED)
	if side == 0:
		return rally_speed * (1.0 + Upgrades.HEAVY_HIT_BONUS * stacks("heavy_hit"))
	return rally_speed


func _coins_per_point() -> int:
	return 1 + Upgrades.LUCKY_COIN_BONUS * stacks("lucky_coin")


func _show_picker() -> void:
	var picker := UpgradePicker.new()
	picker.setup(Upgrades.roll_choices(3, owned), owned, "%s beaten! Pick an upgrade" % opponent.name)
	picker.picked.connect(_on_upgrade_picked)
	add_child(picker)


func _on_upgrade_picked(id: String) -> void:
	owned[id] = stacks(id) + 1
	step += 1
	_show_map()


# --- Run map ---------------------------------------------------------------

func _is_boss_step() -> bool:
	return step >= Opponents.MATCHES_PER_FLOOR


func _show_map() -> void:
	state = State.MAP
	ball_vel = Vector2.ZERO
	trail.clear()
	var choices: Array
	if _is_boss_step():
		choices = [Opponents.FLOOR_BOSS[floor_number]]
	else:
		choices = Opponents.roll_choices(floor_number, 2)
	var map := RunMap.new()
	map.setup(floor_number, step, beaten, choices, coins)
	map.chosen.connect(_on_opponent_chosen)
	add_child(map)
	_update_labels()


func _on_opponent_chosen(id: String) -> void:
	opponent_id = id
	opponent = Opponents.ALL[id]
	_start_match()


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
	left_y = _clamp_paddle(left_y + dir * _player_speed() * delta, 0)
	left_vel = (left_y - old_y) / delta   # 0 when pinned against a wall


func _move_ai(delta: float) -> void:
	# Chase the ball only while it's heading our way; otherwise drift to centre.
	var target := FIELD.y / 2.0
	if state == State.PLAYING and ball_vel.x > 0.0:
		target = ball_pos.y + ai_offset
	var old_y := right_y
	var diff := target - right_y
	if absf(diff) > 4.0:
		right_y += signf(diff) * minf(opponent.speed * delta, absf(diff))
	right_y = _clamp_paddle(right_y, 1)
	right_vel = (right_y - old_y) / delta


## Where the AI will aim for the next incoming ball: a little off, or — on a
## misread — badly off (DESIGN.md: The Rookie "sometimes misreads the ball").
func _roll_ai_offset() -> void:
	if randf() < opponent.misread:
		ai_offset = randf_range(Opponents.MISREAD_MIN, Opponents.MISREAD_MAX) * (1 if randf() < 0.5 else -1)
	else:
		ai_offset = randf_range(-opponent.aim_error, opponent.aim_error)


func _clamp_paddle(y: float, side: int) -> float:
	var half := _paddle_size(side).y / 2.0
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
		_on_wall_hit()
	elif ball_pos.y + r > FIELD.y:
		ball_pos.y = FIELD.y - r
		ball_vel.y = -absf(ball_vel.y)
		_on_wall_hit()

	# Paddles: check whether the ball's front edge crossed the paddle's face
	# this frame (so a fast ball can't tunnel through).
	var left_face := PADDLE_MARGIN + PADDLE_SIZE.x
	var right_face := FIELD.x - PADDLE_MARGIN - PADDLE_SIZE.x
	if ball_vel.x < 0.0 and prev.x - r >= left_face and ball_pos.x - r <= left_face \
			and _overlaps_paddle(left_y, 0):
		ball_pos.x = left_face + r
		_bounce(left_y, left_vel, 1)
		_roll_ai_offset()
	elif ball_vel.x > 0.0 and prev.x + r <= right_face and ball_pos.x + r >= right_face \
			and _overlaps_paddle(right_y, 1):
		ball_pos.x = right_face - r
		_bounce(right_y, right_vel, -1)
	elif ball_vel.x < 0.0 and _side_hit(left_y, left_vel, PADDLE_MARGIN, 1):
		_roll_ai_offset()
	elif ball_vel.x > 0.0:
		_side_hit(right_y, right_vel, right_face, -1)

	# Ball centre past the screen edge -> point. (Paddles sit well inside the
	# edge, so it's unreachable by then.) The goal freeze shows it half in.
	if ball_pos.x < 0.0:
		_score(1)
	elif ball_pos.x > FIELD.x:
		_score(0)


## Handles the ball touching a paddle's top or bottom edge after it has
## already passed the front face. `paddle_x` is the paddle's left edge;
## `dir` is the direction a save sends the ball (+1 = right). Returns true
## if the ball was sent back (a save), false for a deflect or no contact.
func _side_hit(paddle_y: float, paddle_vel: float, paddle_x: float, dir: int) -> bool:
	var side := 0 if dir == 1 else 1
	var size := _paddle_size(side)
	var r := BALL_SIZE / 2.0
	var paddle_rect := Rect2(Vector2(paddle_x, paddle_y - size.y / 2.0), size)
	var ball_rect := Rect2(ball_pos - Vector2(r, r), Vector2(BALL_SIZE, BALL_SIZE))
	if not paddle_rect.intersects(ball_rect):
		return false

	# Which edge: -1 = top (push ball up), +1 = bottom (push ball down).
	var edge := -1.0 if ball_pos.y < paddle_y else 1.0
	ball_pos.y = paddle_y + edge * (size.y / 2.0 + r + 0.5)

	# How long ago did the ball's leading edge pass the face?
	var face_x := paddle_x + size.x if dir == 1 else paddle_x
	var depth := absf((ball_pos.x - r * dir) - face_x)
	var time_past := depth / maxf(absf(ball_vel.x), 1.0)

	if time_past <= SIDE_SAVE_WINDOW:
		# Pop the ball back in front of the face so it's clear of the paddle.
		ball_pos.x = face_x + r * dir
		var angle := edge * SIDE_SAVE_ANGLE
		ball_vel = Vector2(cos(angle) * dir, sin(angle)) * _return_speed(side)
		_on_side_save(side)
		return true

	ball_vel.y = edge * maxf(absf(ball_vel.y), absf(paddle_vel) + SIDE_ESCAPE_MARGIN)
	_on_deflect()
	return false


func _overlaps_paddle(paddle_y: float, side: int) -> bool:
	return absf(ball_pos.y - paddle_y) <= _paddle_size(side).y / 2.0 + BALL_SIZE / 2.0


## Return angle: moving the paddle while hitting tilts the ball the same way,
## and hitting off-centre adds more tilt (top half = up, bottom half = down).
## Each hit also speeds the ball up a little.
func _bounce(paddle_y: float, paddle_vel: float, dir: int) -> void:
	var side := 0 if dir == 1 else 1
	var reach := _paddle_size(side).y / 2.0 + BALL_SIZE / 2.0
	var offset := clampf((ball_pos.y - paddle_y) / reach, -1.0, 1.0)
	var motion := clampf(paddle_vel / PLAYER_SPEED, -1.0, 1.0)
	var angle := clampf(offset * HIT_SPOT_ANGLE + motion * MOVE_ANGLE, -MAX_BOUNCE_ANGLE, MAX_BOUNCE_ANGLE)
	ball_vel = Vector2(cos(angle) * dir, sin(angle)) * _return_speed(side)
	_on_paddle_hit(side)


func _reset_ball() -> void:
	ball_pos = FIELD / 2.0
	ball_vel = Vector2.ZERO
	trail.clear()
	serve_timer = SERVE_DELAY
	state = State.SERVING


func _launch_ball() -> void:
	var angle := randf_range(-0.45, 0.45)
	rally_speed = BALL_START_SPEED
	ball_vel = Vector2(cos(angle) * serve_dir, sin(angle)) * BALL_START_SPEED
	_roll_ai_offset()
	state = State.PLAYING
	message_label.text = ""        # the hint is done once the ball is in play


# --- Scoring and run flow --------------------------------------------------

func _score(side: int) -> void:
	scores[side] += 1
	if side == 0:
		coins += _coins_per_point()
		if opponent.get("grow_on_score", 0.0) > 0.0 and scores[0] < WIN_SCORE:
			ai_growth += opponent.grow_on_score
			paddle_flash[1] = FLASH_TIME * 2.0
	# Serve towards whoever just lost the point.
	serve_dir = -1 if side == 1 else 1
	_on_goal(side)
	if scores[side] >= WIN_SCORE:
		ball_vel = Vector2.ZERO
		if side == 0:
			beaten.append(opponent_id)
			sfx.play("win")
			if _is_boss_step() and floor_number >= Opponents.LAST_BUILT_FLOOR:
				state = State.RUN_WON
			else:
				state = State.MATCH_WON
				get_tree().create_timer(PICK_DELAY).timeout.connect(_show_picker)
		else:
			state = State.RUN_OVER
			sfx.play("lose")
	else:
		sfx.play("goal")
		state = State.SERVING      # stops the ball; _reset_ball runs after the freeze
		serve_timer = INF
		reset_pending = true
	_update_labels()


func _start_match() -> void:
	scores = [0, 0]
	ai_growth = 0.0
	reset_pending = false
	left_y = FIELD.y / 2.0
	right_y = FIELD.y / 2.0
	serve_dir = 1 if randf() < 0.5 else -1
	_reset_ball()
	_update_labels()


func _new_run() -> void:
	owned.clear()
	coins = 0
	floor_number = 1
	step = 0
	beaten.clear()
	scores = [0, 0]
	_show_map()


func _update_labels() -> void:
	player_score_label.text = str(scores[0])
	ai_score_label.text = str(scores[1])
	var where := "BOSS" if _is_boss_step() else "MATCH %d" % (step + 1)
	match_label.text = "FLOOR %d  ·  %s" % [floor_number, where]
	if state != State.MAP:         # on the map the next opponent isn't chosen yet
		match_label.text += "  ·  " + opponent.name.to_upper()
	coins_label.text = "COINS %d" % coins

	var names := []
	for id in owned:
		var n: int = owned[id]
		names.append(Upgrades.ALL[id].name + (" x%d" % n if n > 1 else ""))
	upgrades_label.text = "  ·  ".join(names)

	match state:
		State.MAP:
			message_label.text = ""
		State.RUN_OVER:
			var wins := beaten.size()
			message_label.text = "RUN OVER — beaten by %s\n%d match%s won · Press Enter or Space for a new run" \
					% [opponent.name, wins, "" if wins == 1 else "es"]
		State.RUN_WON:
			message_label.text = "FLOOR %d CLEARED! %s is beaten.\nFloors 2–3 aren't built yet · Press Enter or Space for a new run" \
					% [floor_number, opponent.name]
		State.MATCH_WON:
			message_label.text = "MATCH WON!"
		_:
			if scores == [0, 0]:
				# Twist reminder before the first serve (DESIGN.md: shown before the match).
				var hint := "VS %s — %s" % [opponent.name.to_upper(), opponent.twist]
				if floor_number == 1 and step == 0:
					hint += "\nW/S, arrows or stick to move — first to %d" % WIN_SCORE
				message_label.text = hint
			else:
				message_label.text = ""


# --- Game feel events ------------------------------------------------------

## 0 at serve speed, 1 at top speed.
func _speed_frac() -> float:
	return clampf((ball_vel.length() - BALL_START_SPEED) / (BALL_MAX_SPEED - BALL_START_SPEED), 0.0, 1.0)


func _speed_pitch() -> float:
	return 1.0 + PITCH_RANGE * _speed_frac()


func _paddle_color(side: int) -> Color:
	return COLOR_PLAYER if side == 0 else COLOR_AI


func _on_paddle_hit(side: int) -> void:
	var frac := _speed_frac()
	sfx.play("hit", _speed_pitch())
	paddle_flash[side] = FLASH_TIME
	_squash(Vector2(1.0 - SQUASH_AMOUNT, 1.0 + SQUASH_AMOUNT))
	_spawn_sparks(ball_pos, Vector2(1 if side == 0 else -1, 0), _paddle_color(side), 4 + int(8 * frac))
	if ball_vel.length() >= SHAKE_HIT_MIN_SPEED:
		_add_shake(0.25 + 0.3 * frac)


func _on_wall_hit() -> void:
	sfx.play("wall", _speed_pitch())
	_squash(Vector2(1.0 + SQUASH_AMOUNT * 0.7, 1.0 - SQUASH_AMOUNT * 0.7))
	_spawn_sparks(ball_pos, Vector2(0, signf(ball_vel.y)), COLOR_BALL, 3)


func _on_side_save(side: int) -> void:
	sfx.play("save", _speed_pitch())
	paddle_flash[side] = FLASH_TIME * 1.5
	_squash(Vector2(1.0 - SQUASH_AMOUNT, 1.0 + SQUASH_AMOUNT))
	_spawn_sparks(ball_pos, ball_vel.normalized(), _paddle_color(side), 16)
	_add_shake(0.5)
	freeze_timer = SAVE_FREEZE


func _on_deflect() -> void:
	sfx.play("deflect")
	_squash(Vector2(1.0 + SQUASH_AMOUNT * 0.7, 1.0 - SQUASH_AMOUNT * 0.7))
	_spawn_sparks(ball_pos, Vector2(0, signf(ball_vel.y)), COLOR_FG, 5)


## `side` scored; the goal edge on the other side lights up in the scorer's colour.
func _on_goal(side: int) -> void:
	var edge := 1 if side == 0 else 0
	goal_flash[edge] = FLASH_TIME * 2.0
	var x := 0.0 if edge == 0 else FIELD.x
	var burst_y := clampf(ball_pos.y, 0.0, FIELD.y)
	_spawn_sparks(Vector2(x, burst_y), Vector2(1 if edge == 0 else -1, 0), _paddle_color(side), 32)
	_add_shake(0.7)
	freeze_timer = GOAL_FREEZE


func _add_shake(amount: float) -> void:
	shake = minf(shake + amount, 1.0)


func _squash(full_scale: Vector2) -> void:
	squash_scale = full_scale
	squash_timer = SQUASH_TIME


func _spawn_sparks(at: Vector2, dir: Vector2, color: Color, count: int) -> void:
	for i in count:
		var v := dir.rotated(randf_range(-1.1, 1.1)) * randf_range(120.0, 420.0)
		sparks.append({pos = at, vel = v, life = SPARK_LIFE * randf_range(0.6, 1.0), color = color})


## Trail length grows with ball speed: none at serve speed, TRAIL_MAX at top.
func _update_trail() -> void:
	trail.append(ball_pos)
	var length := int(round(TRAIL_MAX * _speed_frac())) + 2
	while trail.size() > length:
		trail.pop_front()


# --- Drawing ---------------------------------------------------------------

func _draw() -> void:
	# (Background = the clear colour set in _ready, so shake never shows an edge.)

	# Thin solid midline, faintly tinted.
	draw_line(Vector2(FIELD.x / 2.0, 0), Vector2(FIELD.x / 2.0, FIELD.y), Color(COLOR_FG, 0.12), 2.0)

	# Goal edges flash in the scorer's colour.
	for edge in 2:
		if goal_flash[edge] > 0.0:
			var a := goal_flash[edge] / (FLASH_TIME * 2.0)
			var gx := 0.0 if edge == 0 else FIELD.x - 6.0
			var scorer_color := _paddle_color(1 - edge)
			draw_rect(Rect2(gx - 6.0, 0, 18.0, FIELD.y), Color(scorer_color, 0.25 * a))
			draw_rect(Rect2(gx, 0, 6.0, FIELD.y), Color(scorer_color, 0.9 * a))

	var left_size := _paddle_size(0)
	var right_size := _paddle_size(1)
	_draw_glow_rect(Rect2(Vector2(PADDLE_MARGIN, left_y - left_size.y / 2.0), left_size), COLOR_PLAYER, paddle_flash[0] / FLASH_TIME)
	_draw_glow_rect(Rect2(Vector2(FIELD.x - PADDLE_MARGIN - right_size.x, right_y - right_size.y / 2.0), right_size), COLOR_AI, paddle_flash[1] / FLASH_TIME)

	# Sparks are small and drawn under the ball so they never hide it.
	for s in sparks:
		var life_frac: float = s.life / SPARK_LIFE
		draw_circle(s.pos, 1.5 + 1.5 * life_frac, Color(s.color, life_frac))

	# Between matches the ball is gone — except during the final goal's freeze.
	if state != State.SERVING and state != State.PLAYING and freeze_timer <= 0.0:
		return

	var r := BALL_SIZE / 2.0
	# Trail: fading, shrinking copies of the ball, oldest first.
	var n := trail.size()
	for i in n - 1:                 # skip the newest point (that's the ball itself)
		var k := float(i + 1) / n
		draw_circle(trail[i], r * (0.35 + 0.55 * k), Color(COLOR_BALL, 0.35 * k))

	# Ball, squashed briefly on impact.
	var squash_k := squash_timer / SQUASH_TIME
	var ball_scale := Vector2.ONE.lerp(squash_scale, squash_k)
	draw_set_transform(ball_pos, 0.0, ball_scale)
	for i in range(3, 0, -1):
		draw_circle(Vector2.ZERO, r + i * 4.0, Color(COLOR_BALL, 0.08))
	draw_circle(Vector2.ZERO, r, COLOR_BALL)
	draw_set_transform(Vector2.ZERO)


## Cheap neon glow: a few translucent, larger copies behind the solid shape.
## `flash` (0..1) brightens the shape toward white and widens the glow.
func _draw_glow_rect(rect: Rect2, color: Color, flash := 0.0) -> void:
	var glow_alpha := 0.08 + 0.1 * flash
	for i in range(3, 0, -1):
		draw_rect(rect.grow(i * (4.0 + 3.0 * flash)), Color(color, glow_alpha))
	draw_rect(rect, color.lerp(Color.WHITE, 0.6 * flash))
