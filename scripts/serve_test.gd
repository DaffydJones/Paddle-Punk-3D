extends SceneTree
## Multi-ball serve check (The Juggler's phase 2, Double Trouble). Run:
##   PADDLE_PUNK_SAVE=/tmp/pp_test.json godot --headless --path . --audio-driver Dummy -s scripts/serve_test.gd
## Serves many times and flies every ball in a straight line (wall bounces
## only) to the paddle it was served at. Two balls served the same way must
## reach that paddle at the same height, the later one a beat after the first.
var main
var fails := 0

func _initialize():
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL " + what)
		fails += 1

## Height and time a ball reaches x = to_x, flown in small steps.
func fly(pos: Vector2, vel: Vector2, to_x: float) -> Vector2:
	var r: float = main.BALL_SIZE / 2.0
	var t := 0.0
	var dt := 1.0 / 600.0
	while (to_x - pos.x) * signf(vel.x) > 0.0:
		pos += vel * dt
		t += dt
		if pos.y < r:
			pos.y = 2.0 * r - pos.y
			vel.y = absf(vel.y)
		elif pos.y > main.FIELD.y - r:
			pos.y = 2.0 * (main.FIELD.y - r) - pos.y
			vel.y = -absf(vel.y)
	return Vector2(pos.y, t)

func serve_case(id: String, elite: bool, twists: Array, expect_balls: int) -> void:
	main._new_run(0)
	main.twists = twists
	main.floor_number = 3
	var opp: Dictionary = main.Opponents.make_boss(id, 3, 4 if elite else 0)
	main.opponent = opp
	main.opponent_id = id
	main.second_wind_used = true
	main._start_match()
	main.phase2 = true
	var worst_gap := 0.0
	var min_lag := 99.0
	for n in 300:
		main._reset_ball()
		check(main.balls.size() == expect_balls, "%s: %d balls (want %d)" % [id, main.balls.size(), expect_balls])
		main.serve_dir = 1 if n % 2 == 0 else -1
		main._launch_ball()
		var first := {}
		for b in main.balls:
			var dir := signf(b.vel.x)
			check(absf(b.vel.angle_to(Vector2(dir, 0))) <= main.MAX_BOUNCE_ANGLE, "%s: serve too steep %.2f" % [id, b.vel.angle_to(Vector2(dir, 0))])
			var to_x: float = main.ai_paddle.face_x() if dir > 0 else main.player_paddle.face_x()
			var hit := fly(b.pos, b.vel, to_x)
			if not first.has(dir):
				first[dir] = hit
				continue
			worst_gap = maxf(worst_gap, absf(hit.x - first[dir].x))
			min_lag = minf(min_lag, hit.y - first[dir].y)
	print("%s%s %s: %d balls, worst landing gap %.1f px, shortest lag %.2f s" % [
			"Elite " if elite else "", id, twists, expect_balls, worst_gap, min_lag])
	check(worst_gap < 3.0, "%s: same-way balls land %.1f px apart" % [id, worst_gap])
	check(min_lag > 0.25, "%s: second ball only %.2f s behind" % [id, min_lag])

func _run():
	await create_timer(0.3).timeout
	main._stop_attract()
	serve_case("juggler", false, [], 3)
	serve_case("juggler", true, [], 4)
	serve_case("juggler", false, ["double_trouble"], 4)
	serve_case("juggler", true, ["double_trouble"], 5)
	print("serve test: %d failures" % fails)
	quit(1 if fails else 0)
