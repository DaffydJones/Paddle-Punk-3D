extends SceneTree
## Bot-vs-AI difficulty sweep (docs/BALANCE-1.0.md). Run headless:
##   godot --headless --path . --fixed-fps 60 --audio-driver Dummy -s scripts/balance_sweep.gd -- <matches> <aim error px> <out.csv> [ids,comma,separated]
## Set PP_TWISTS=double_trouble,overclock to play with loop twists on.
## Set PP_BALL_SPEED=1.5 to serve 50% faster; the rally cap scales with it
## too unless PP_SPEED_CAP=fixed (cap stays 950, or the serve speed if higher).
## Opponents are met on their 2.0 floors (band A/B/C = floor 1/2/3, the Elite
## on its band's floor, bosses on their batch's floor), at heat 0.
## PP_AI_SPEED=1.25 scales AI paddle speed; PP_HEAT=2 plays at that heat (default 0).
## PP_DEBUG=1 prints every match.
## The bot steers the paddle like a mouse player: it predicts where an incoming
## ball crosses its paddle (wall bounces, no spin) and misses by a random
## error with the given spread. It never aims its returns.
var main
var n := 12
var err := 30.0
var out := ""
var shot_err := {}   # ball instance id -> its aim error
var rng := RandomNumberGenerator.new()
var only := []
var heat := 0

func _initialize():
	var a := OS.get_cmdline_user_args()
	n = int(a[0]); err = float(a[1]); out = a[2]
	only = a[3].split(",") if a.size() > 3 else []
	rng.seed = 12345
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	heat = int(OS.get_environment("PP_HEAT")) if OS.get_environment("PP_HEAT") != "" else 0
	if OS.get_environment("PP_AI_SPEED") != "":
		main.ai_speed_scale = float(OS.get_environment("PP_AI_SPEED"))
	var sp := OS.get_environment("PP_BALL_SPEED")
	if sp != "":
		main.ball_speed_scale = float(sp)
		main.ball_cap_scale = 1.0 if OS.get_environment("PP_SPEED_CAP") == "fixed" else float(sp)
	_run.call_deferred()

func predict_y(b) -> float:
	var fx: float = main.player_paddle.face_x()
	var top: float = main.BALL_SIZE / 2.0
	var bot: float = main.FIELD.y - main.BALL_SIZE / 2.0
	var t: float = (b.pos.x - fx) / maxf(-b.vel.x, 1.0)
	var y: float = b.pos.y + b.vel.y * t
	var span := bot - top
	var m := fposmod(y - top, 2.0 * span)
	return top + (m if m <= span else 2.0 * span - m)

func _physics_process(_d):
	if main == null or main.attract or main.state != 2 or main.balls.is_empty():
		return false
	var best = null
	for b in main.balls:
		if b.vel.x < 0 and (best == null or b.pos.x < best.pos.x):
			best = b
	var target: float = main.FIELD.y / 2.0
	if best != null and best.pos.x < main.FIELD.x * 0.75:
		var id: int = best.get_instance_id()
		if not shot_err.has(id) or shot_err[id][1] != best.vel.x:
			shot_err[id] = [rng.randfn(0.0, err), best.vel.x]
		target = predict_y(best) + shot_err[id][0]
	main.pointer_y = target
	main.pointer_active = true
	return false

func play(opp: Dictionary, floor_n: int) -> Array:
	main._new_run(heat)
	main.heat = heat               # _new_run starts every game cold
	var tw := OS.get_environment("PP_TWISTS")
	if tw != "":
		main.twists = Array(tw.split(","))
	main.floor_number = floor_n
	main.opponent = opp
	main.opponent_id = opp.id
	main.second_wind_used = true
	main._start_match()
	var frames := 0
	while main.state == 1 or main.state == 2:
		await physics_frame
		frames += 1
		if frames > 60 * 600:
			break
	# Cancel the after-match pause: its wheel would start a match of its own.
	main.end_timer = null
	if is_instance_valid(main.map_node):
		main.map_node.queue_free()
	return [main.scores[0], main.scores[1], frames / 60.0]

func _run():
	await create_timer(0.5).timeout
	main._stop_attract()
	for c in main.get_children():
		if c is CanvasLayer and c.get_script() != null and str(c.get_script().resource_path).get_file() == "title_menu.gd":
			c.queue_free()
	var O = main.Opponents
	var lines := ["opponent,kind,floor,wins,matches,avg_for,avg_against,avg_secs"]
	var jobs := []
	var band_floor := {"A": 1, "B": 2, "C": 3}
	var batch_floor := {1: 1, 2: 2, 3: 2, 4: 3}
	for id in O.ALL:
		var d: Dictionary = O.ALL[id]
		if d.get("boss", false):
			var f: int = 2 if d.get("not_floor_1", false) else batch_floor[d.batch]
			jobs.append([id, "boss", f])
		else:
			jobs.append([id, "base", band_floor[d.band]])
			jobs.append([id, "elite", band_floor[d.band]])
	for j in jobs:
		if not only.is_empty() and not (j[0] in only):
			continue
		var w := 0; var sf := 0; var sa := 0; var secs := 0.0
		for i in n:
			var opp: Dictionary
			if j[1] == "boss":
				opp = O.make_boss(j[0], j[2], heat)
			else:
				opp = O.make(j[0], "elite" if j[1] == "elite" else "", j[2], heat)
			var r = await play(opp, j[2])
			if OS.get_environment("PP_DEBUG") != "":
				print("  match %d: %d-%d %.0fs" % [i, r[0], r[1], r[2]])
			if r[0] > r[1]: w += 1
			sf += r[0]; sa += r[1]; secs += r[2]
		var line := "%s,%s,%d,%d,%d,%.2f,%.2f,%.0f" % [j[0], j[1], j[2], w, n, float(sf)/n, float(sa)/n, secs/n]
		print(line)
		lines.append(line)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	quit()
