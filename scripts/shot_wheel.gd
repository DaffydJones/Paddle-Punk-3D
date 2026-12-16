extends SceneTree
## Screenshots of the opponent wheel's paddle previews and the Compendium's
## swatches, for checking the Blender previews (map_icon.gd, compendium.gd)
## against the classic ones.
##   PADDLE_PUNK_SAVE=/tmp/pp_wheel.json xvfb-run godot --path . --rendering-driver opengl3 \
##       -s scripts/shot_wheel.gd -- <out dir> [classic]
## `classic` switches the Art lab's "Opponents" to the classic look first.
const Wheel := preload("res://wheel.gd")
const Opponents := preload("res://opponents.gd")
const ShotItch := preload("res://scripts/shot_itch.gd")

const SETS := [
	["wall", "sniper", "pendulum", "twins", "blinker", "tide", "shrinker"],
	["phantom", "vortex", "hydra", "fortress", "juggler", "architect", "champion"],
]

var main
var out_dir := ""
var classic := false


func _initialize():
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	classic = args.size() > 1 and args[1] == "classic"
	_run.call_deferred()


func _card(id: String) -> Dictionary:
	if Opponents.ALL.has(id) and Opponents.ALL[id].get("boss", false):
		return Opponents.make_boss(id, 3, 0)
	return Opponents.make(id, "", 2, 0)


func _run():
	seed(7)
	var helper = ShotItch.new()       # its seeded save: Compendium entries seen
	helper.main = main
	helper._seed_save()
	main.settings["marks"] = "classic" if classic else "blender"   # after main's _ready loads the save
	main._apply_settings()
	main.menu_node.queue_free()
	for n in SETS.size():
		var cards := []
		for id in SETS[n]:
			cards.append(_card(id))
		var wheel := Wheel.new()
		wheel.setup(cards, "PREVIEW CHECK", "", 0, false, 3)
		main.add_child(wheel)
		await create_timer(0.5).timeout
		wheel.stop()
		await create_timer(5.0).timeout
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/wheel-%d.png" % [out_dir, n + 1])
		print("shot wheel-%d" % (n + 1))
		wheel.queue_free()
		await process_frame
	for tab in 2:
		var book = main.Compendium.new()
		book.setup(main.save.data)
		main.add_child(book)
		await create_timer(0.6).timeout
		if tab == 1:
			book._show_tab(1)
			await create_timer(0.3).timeout
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/compendium-%d.png" % [out_dir, tab + 1])
		print("shot compendium-%d" % (tab + 1))
		book.queue_free()
		await process_frame
	quit()
