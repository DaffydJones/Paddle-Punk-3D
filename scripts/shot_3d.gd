extends SceneTree
## Paddle Punk 3D: screenshots of the 3D view (title, then three matches).
##   PADDLE_PUNK_SAVE=/tmp/pp3d.json xvfb-run -a -s "-screen 0 1152x648x24" godot --path . \
##       --rendering-driver opengl3 -s scripts/shot_3d.gd -- <out dir>
## opengl3 matches the web build's Compatibility renderer.
const Opponents := preload("res://opponents.gd")
var main
var out := "/tmp/shots"
func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()
func _shot(n):
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
	print("shot ", n)
func _fight(id, floor, extra := ""):
	main.floor_number = floor
	main.beaten.clear()
	main._start_floor()
	main.step = Opponents.BOSS_STEP if Opponents.is_boss(id) else 1
	if is_instance_valid(main.map_node): main.map_node.queue_free()
	main.map_node = null
	main._on_opponent_chosen(Opponents.make(id, extra, floor, main.heat))
func _run():
	await create_timer(2.0).timeout
	await _shot("01-title")
	main.menu_node.queue_free()
	main._new_run(0)
	for spec in [["sniper",1,1.2], ["architect",2,2.5], ["fortress",2,2.0], ["hydra",3,3.0]]:
		_fight(spec[0], spec[1])
		await create_timer(spec[2]).timeout
		main.pointer_active = true
		await _shot("match-" + spec[0])
	# Effects: a burst of hit sparks mid-field and a goal at the far end.
	_fight("sniper", 1)
	await create_timer(1.0).timeout
	for i in 3:
		main._spawn_sparks(Vector2(300 + 120 * i, 200 + 110 * i), Vector2(-1, 0.3 * (i - 1)), Color(0.2, 0.95, 1.0), 14)
	main._on_goal(0, main.balls[0] if main.balls.size() > 0 else null)
	await create_timer(0.1).timeout
	await _shot("fx-sparks-goal")
	main._spawn_sparks(Vector2(120, 324), Vector2(1, 0), Color(1.0, 0.3, 0.8), 16)
	main._on_goal(1, main.balls[0] if main.balls.size() > 0 else null)
	await create_timer(0.12).timeout
	await _shot("fx-own-goal")
	# Menus in 3D: the opponent wheel's drum, spinning then landed.
	main._start_floor()
	main._show_wheel()
	await create_timer(1.6).timeout
	await _shot("wheel-spin")
	main.map_node.stop()
	await create_timer(5.5).timeout
	await _shot("wheel-landed")
	# Game over: the camera cranes up and away.
	main.map_node._confirm()
	await create_timer(1.5).timeout
	main.state = main.State.RUN_OVER
	main._finish_run(false)
	await create_timer(7.0).timeout
	await _shot("game-over")
	quit()
