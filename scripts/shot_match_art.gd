extends SceneTree
## Screenshots of the Blender match art (tools/blender/match_art.py) next to
## Classic, for review:
##   PADDLE_PUNK_SAVE=/tmp/pp_art.json xvfb-run godot --path . --rendering-driver opengl3 \
##     -s scripts/shot_match_art.gd -- <out dir> [classic] [paddle]
## `classic` turns every Art lab switch to Classic; `paddle` adds the Blender
## paddle and ball. Uses shot_itch.gd's bot and fight helpers.
const ShotItch := preload("res://scripts/shot_itch.gd")
const Opponents := preload("res://opponents.gd")

var main
var bot
var out_dir := "/tmp/shots"
var prefix := "blender"
var mode_args := []


func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	bot = ShotItch.Bot.new()
	bot.main = main
	root.add_child(bot)
	mode_args = args
	prefix = "classic" if args.has("classic") else ("paddle" if args.has("paddle") else "blender")
	_run.call_deferred()


func _shot(name: String, wait := 0.6) -> void:
	await create_timer(wait).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("%s/%s-%s.png" % [out_dir, prefix, name])
	print("shot ", name)


func _fight(id: String, floor: int, extra := "") -> void:
	main.floor_number = floor
	main.beaten.clear()
	main._start_floor()
	main.step = Opponents.BOSS_STEP if Opponents.is_boss(id) else 1
	if is_instance_valid(main.map_node):
		main.map_node.queue_free()
	main.map_node = null
	main._on_opponent_chosen(Opponents.make(id, extra, floor, main.heat))
	main.scores = [0, 0]
	main._update_labels()
	main.background.queue_redraw()


func _run():
	seed(3)
	await create_timer(2.0).timeout
	for part in ["arena", "marks", "effects", "paddle_art"]:      # after main's _ready loads the save
		main.settings[part] = "classic" if mode_args.has("classic") else "blender"
	if not mode_args.has("paddle"):
		main.settings.paddle_art = "classic"
	main.menu_node.queue_free()
	main._new_run(0)
	bot.hold = true
	for f in [["sniper", 1, ""], ["architect", 2, ""], ["hydra", 3, "elite"], ["fortress", 1, ""],
			["pendulum", 2, ""], ["juggler", 3, ""]]:
		_fight(f[0], f[1], f[2])
		await create_timer(2.6).timeout
		await _shot(f[0], 0.0)
		await _shot(f[0] + "-b", 0.37)
	# Effects: a goal burst and a paddle-hit ring with sparks, mid-flight.
	_fight("hive", 1)
	await create_timer(2.0).timeout
	main.freeze_timer = 0.0
	var b = main.balls[0] if not main.balls.is_empty() else null
	main._on_goal(0, b)
	main._spawn_sparks(Vector2(560, 300), Vector2.RIGHT, main.COLOR_PLAYER, 14)
	main.rings.append({pos = Vector2(560, 300), life = 0.13, max_life = 0.22, radius = 60.0, color = main.COLOR_PLAYER})
	await _shot("effects", 0.12)
	quit()
