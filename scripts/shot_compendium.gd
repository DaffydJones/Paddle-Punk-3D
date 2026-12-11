extends SceneTree
## Screenshots of the compendium, the skill tree and the wheel (manual check).
##   PADDLE_PUNK_SAVE=/tmp/pp_test.json godot --path . -s scripts/shot_compendium.gd -- <out dir>
var main

func _initialize():
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()

func _shot(name: String) -> void:
	await create_timer(0.6).timeout
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")

func _run():
	await create_timer(0.5).timeout
	main.menu_node.compendium.emit()
	await _shot("title_to_compendium")
	var book = null
	for c in main.get_children():
		if c is CanvasLayer and c.has_method("_show_tab"):
			book = c
	for t in 5:
		book._show_tab(t)
		await _shot("compendium_%d" % t)
	book.queue_free()
	# Skill tree with a good part of it bought.
	var save = main.save
	save.data.coins = 120
	save.data.sparks = 40
	save.data.bosses_beaten = ["gatekeeper"]
	for id in ["long_paddle", "quick_feet", "heavy_hit"]:
		save.data.tree[id] = 5
	for id in ["recoil", "curveball", "hot_streak", "lucky_coin", "shield_wall", "dash", "respin", "paddle_core", "guard_core"]:
		save.data.tree[id] = 1
	var tree = main.SkillTree.new()
	tree.setup(save)
	main.add_child(tree)
	await _shot("skill_tree")
	tree._set_tab("loadout")
	await _shot("skill_tree_loadout")
	tree.queue_free()
	# The wheel at a normal stop.
	main._new_run(0)
	await _shot("wheel_spinning")
	main.map_node.stop()
	await create_timer(3.0).timeout
	await _shot("wheel_landed")
	quit()
