extends SceneTree
## Paddle Punk 3D: one match shot per opponent, to check each trick reads
## from the 3D camera.
##   PADDLE_PUNK_SAVE=/tmp/pp3d.json xvfb-run -a -s "-screen 0 1152x648x24" godot --path . \
##       --rendering-driver opengl3 -s scripts/shot_opponents_3d.gd -- <out dir> [id ...]
const Opponents := preload("res://opponents.gd")
var main
var out := "/tmp/opp3d"
var only: Array = []
func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	only = args.slice(1)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()
func _shot(n):
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
	print("shot ", n)
func _fight(id, floor):
	main.floor_number = floor
	main.beaten.clear()
	main._start_floor()
	main.step = Opponents.BOSS_STEP if Opponents.is_boss(id) else 1
	if is_instance_valid(main.map_node): main.map_node.queue_free()
	main.map_node = null
	main._on_opponent_chosen(Opponents.make(id, "", floor, main.heat))
func _run():
	await create_timer(1.5).timeout
	main.menu_node.queue_free()
	main._new_run(0)
	for id in Opponents.ALL:
		if not only.is_empty() and not only.has(id):
			continue
		_fight(id, 2)
		await create_timer(2.6).timeout
		await _shot(id)
		await create_timer(1.4).timeout
		await _shot(id + "-b")
	quit()
