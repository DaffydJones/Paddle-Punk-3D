extends SceneTree
## Paddle Punk 3D: the menus and end screens staged in the arena (settings,
## skill tree, Compendium, a match win, a won daily run).
##   PADDLE_PUNK_SAVE=/tmp/pp3d.json xvfb-run -a -s "-screen 0 1152x648x24" godot --path . \
##       --rendering-driver opengl3 -s scripts/shot_menus_3d.gd -- <out dir>
const ShotItch := preload("res://scripts/shot_itch.gd")
const SkillTree := preload("res://skill_tree.gd")
const Opponents := preload("res://opponents.gd")
var main
var out := "/tmp/menus3d"
func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()
func _shot(n, wait := 2.6):
	await create_timer(wait).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
	print("shot ", n)
func _run():
	seed(7)
	var helper = ShotItch.new()
	helper.main = main
	helper._seed_save()
	main._apply_settings()
	main.menu_node.queue_free()
	main._show_title()
	await _shot("menu-title", 2.0)
	main._open_settings(main.menu_node)
	await _shot("menu-settings")
	for c in main.get_children():
		if c is CanvasLayer and c.get_script() == main.SettingsMenu:
			c.queue_free()
	main.menu_node.queue_free()
	var tree = SkillTree.new()
	tree.setup(main.save)
	main.add_child(tree)
	await _shot("menu-skill-tree")
	tree.queue_free()
	var book = main.Compendium.new()
	book.setup(main.save.data)
	main.add_child(book)
	await _shot("menu-compendium")
	book.queue_free()
	# A match win: play a moment, then win it.
	main._new_run(0)
	await create_timer(0.5).timeout
	main.map_node.queue_free()
	main.map_node = null
	main._on_opponent_chosen(Opponents.make("sniper", "", 1, main.heat))
	await create_timer(2.0).timeout
	main.scores = [2, 1]
	main._score(0, main.balls[0] if main.balls.size() > 0 else null)
	await _shot("end-match-won", 1.3)
	# A won daily run.
	await create_timer(0.5).timeout
	if is_instance_valid(main.map_node):
		main.map_node.queue_free()
	main.state = main.State.RUN_WON
	main._finish_run(true)
	await _shot("end-run-won", 4.0)
	quit()
