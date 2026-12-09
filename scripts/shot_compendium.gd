extends SceneTree
## Screenshots of the compendium and a picker with combo marks (manual check).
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
	var picker = main.UpgradePicker.new()
	picker.setup(["ghost_ball", "curveball", "magnet"], {}, "Test pick", "", 0, Callable())
	main.add_child(picker)
	await _shot("picker_marks")
	quit()
