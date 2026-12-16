extends SceneTree
## Screenshots of every menu and the HUD, for before / after checks of the
## UI art (tools/blender/ui_art.py).
##   PADDLE_PUNK_SAVE=/tmp/pp_ui.json xvfb-run godot --path . --rendering-driver opengl3 \
##       -s scripts/shot_ui.gd -- <out dir> [classic]
## `classic` switches the Art lab's "Menus and HUD" to the classic look first.
const ShotItch := preload("res://scripts/shot_itch.gd")
const SkillTree := preload("res://skill_tree.gd")
const Twists := preload("res://twists.gd")
const Opponents := preload("res://opponents.gd")

var main
var out_dir := ""


func _initialize():
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if args.size() > 1 and args[1] == "classic":
		main.settings["ui_art"] = "classic"
	_run.call_deferred()


func _shot(name: String, wait := 0.7) -> void:
	await create_timer(wait).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out_dir + "/" + name + ".png")
	print("shot ", name)


func _top() -> Node:
	return main.get_child(main.get_child_count() - 1)


func _run():
	seed(7)
	var helper = ShotItch.new()       # borrow its seeded save (no SceneTree needed for that)
	helper.main = main
	helper._seed_save()
	main._apply_settings()
	main.menu_node.queue_free()
	main._show_title()
	await _shot("01-title", 2.0)
	main._open_settings(main.menu_node)
	await _shot("02-settings")
	var settings_menu := _top()
	settings_menu._open_lab(Button.new())
	await _shot("03-art-lab")
	for c in main.get_children():
		if c is CanvasLayer and c.get_script() == main.SettingsMenu:
			c.queue_free()
	main.menu_node.queue_free()
	main._show_run_setup()
	await _shot("04-run-setup", 1.0)
	_top().queue_free()
	var tree = SkillTree.new()
	tree.setup(main.save)
	main.add_child(tree)
	await _shot("05-skill-tree", 0.9)
	tree._set_tab("loadout")
	await _shot("06-loadout")
	tree.queue_free()
	var book = main.Compendium.new()
	book.setup(main.save.data)
	main.add_child(book)
	await _shot("07-compendium")
	book.queue_free()
	main._new_run(0)
	main.matches_won = 5
	main.coins = 9
	main.run_score = 4200
	await _shot("08-wheel", 0.9)
	main.map_node.stop()
	await create_timer(4.5).timeout
	await _shot("09-wheel-landed", 0.1)
	main.map_node.queue_free()
	main.map_node = null
	main.floor_number = 2
	main.step = 1
	main._on_opponent_chosen(Opponents.make("twins", "", 2, main.heat))
	await create_timer(3.0).timeout
	main.scores = [1, 2]
	main._update_labels()
	await _shot("10-match-hud", 0.2)
	main._open_pause()
	await _shot("11-pause", 0.3)
	main._close_pause()
	main.pending_twists = Twists.ALL.keys().slice(0, 3)
	main.balls.clear()
	main._show_twist_picker()
	await _shot("12-twist-pick", 1.0)
	_top().queue_free()
	main.run_score = 18650
	main.loops_cleared = 1
	main.heat = 1
	main.matches_won = 14
	main.scores = [2, 3]
	main.balls.clear()
	main.state = main.State.MAP
	if is_instance_valid(main.map_node):
		main.map_node.queue_free()
	main._finish_run(false)
	await _shot("13-results", 4.0)
	quit()
