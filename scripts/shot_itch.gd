extends SceneTree
## itch.io page media: screenshots of the current game, and a short scripted
## clip for the GIF / MP4. The player's paddle is steered by a simple bot.
##   Screenshots: PADDLE_PUNK_SAVE=/tmp/pp_itch.json godot --path . --rendering-driver opengl3 \
##                  -s scripts/shot_itch.gd -- shots <out dir>
##   Clip:        PADDLE_PUNK_SAVE=/tmp/pp_itch.json godot --path . --rendering-driver opengl3 \
##                  --write-movie /tmp/clip/f.png --fixed-fps 30 -s scripts/shot_itch.gd -- clip
## Add xvfb-run on a machine with no screen. opengl3 matches the web build's
## Compatibility renderer. Turn the clip's PNG frames into a GIF / MP4 with
## ffmpeg; see docs/itch-page/README.md.
const Opponents := preload("res://opponents.gd")
const TreeData := preload("res://tree.gd")

var main
var mode := "shots"
var out_dir := ""


## Steers the player's paddle at the ball coming its way, through the same
## pointer steering a mouse uses. Runs before main each physics frame.
class Bot extends Node:
	var main
	var hold := false              # keep both scores under 2, so no match ends

	func _ready() -> void:
		process_physics_priority = -100
	func _physics_process(delta: float) -> void:
		if main == null or main.player_paddle == null:
			return
		var target: float = main.FIELD.y / 2.0
		var best := INF
		for b in main.balls:
			if b.vel.x < 0.0 and b.pos.x < best:
				best = b.pos.x
				target = b.pos.y + sin(main.clock * 2.3) * 18.0
		main.pointer_active = true
		main.pointer_y = target
		if hold and (main.scores[0] > 1 or main.scores[1] > 1):
			main.scores = [mini(main.scores[0], 1), mini(main.scores[1], 1)]
			main._update_labels()


var bot: Bot


func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		mode = args[0]
	if args.size() > 1:
		out_dir = args[1]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	bot = Bot.new()
	bot.main = main
	root.add_child(bot)
	_run.call_deferred()


func _shot(name: String, wait := 0.6) -> void:
	await create_timer(wait).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(out_dir + "/" + name + ".png")
	print("shot ", name)


## A save that looks like a few hours in: a good part of the tree bought,
## some bosses beaten, a filled-in compendium.
func _seed_save() -> void:
	var save = main.save
	save.data.coins = 184
	save.data.sparks = 37
	save.data.bosses_beaten = ["gatekeeper", "fortress", "juggler", "hydra", "architect"]
	for id in ["long_paddle", "quick_feet", "heavy_hit"]:
		save.data.tree[id] = 5
	for id in ["recoil", "curveball", "hot_streak", "lucky_coin", "shield_wall", "dash", "respin",
			"paddle_core", "guard_core", "ball_core", "active_core", "pulse_shot", "split_shot",
			"sweet_spot", "edge_master", "slot_3", "aftershock", "ricochet"]:
		save.data.tree[id] = 1
	save.data.tree["curveball"] = 3
	save.data.tree["recoil"] = 3
	save.data.tree["hot_streak"] = 2
	save.data.tree["edge_master"] = 3
	save.data.tree["lucky_coin"] = 3
	save.data.tree_seen = TreeData.NODES.keys()
	save.data.loadout = {active = "split_shot", techniques = ["curveball", "recoil", "hot_streak"], legend = ""}
	for id in Opponents.ALL.keys():
		if Opponents.is_boss(id) and not save.data.bosses_beaten.has(id):
			continue
		for i in randi_range(1, 6):
			save.codex_add("beaten", id)
		if randf() < 0.4:
			save.codex_add("lost", id)
		if Opponents.ALL[id].has("elite") and randf() < 0.5:
			save.codex_add("beaten", Opponents.key_of(id, true))
	save.data.combos_found = ["momentum", "bank_shot", "locked_in"]
	for id in ["curveball", "recoil", "hot_streak", "split_shot", "dash", "pulse_shot", "shield_wall", "sweet_spot", "ricochet"]:
		save.codex_add("taken", id)


## Fires the Active once it's ready (Split Shot: one ball becomes several).
func _fire() -> void:
	while main.active_cooldown > 0.0 or main.balls.is_empty() or main.state != main.State.PLAYING:
		await process_frame
	main._use_active()


func _score_shot(name: String, score: Array, wait: float) -> void:
	await create_timer(wait).timeout
	main.scores = score.duplicate()
	main._update_labels()
	await _shot(name, 0.05)


func _close_wheel() -> void:
	if is_instance_valid(main.map_node):
		main.map_node.queue_free()
	main.map_node = null


## Straight into a match with `id` on `floor`, a few points in.
func _fight(id: String, floor: int, score := [0, 0], extra := "") -> void:
	main.floor_number = floor
	main.beaten.clear()
	main._start_floor()
	main.step = Opponents.BOSS_STEP if Opponents.is_boss(id) else 1
	_close_wheel()
	main._on_opponent_chosen(Opponents.make(id, extra, floor, main.heat))
	main.scores = score.duplicate()
	main._update_labels()


func _run():
	seed(7)
	_seed_save()
	if mode == "clip":
		await _clip()
	else:
		await _shots()
	quit()


func _shots():
	await create_timer(2.5).timeout
	await _shot("01-title")
	main.menu_node.queue_free()
	main._new_run(0)
	main.matches_won = 5
	main.coins = 9
	main.run_score = 4200
	main.floor_number = 2
	main.step = 1
	main._start_floor()
	main._prepare_step()
	_close_wheel()
	main._show_wheel()
	await _shot("02-wheel", 0.9)
	main.map_node.stop()
	await create_timer(4.5).timeout
	await _shot("03-wheel-landed", 0.1)
	# Gameplay: Split Shot against The Architect's walls.
	bot.hold = true
	_fight("architect", 2)
	await create_timer(4.0).timeout
	await _fire()
	await _score_shot("04-architect", [1, 1], 0.2)
	# Boss: The Hydra, split into pieces.
	_fight("hydra", 3, [0, 0], "elite")
	await create_timer(3.0).timeout
	bot.hold = false
	main.scores = [2, 1]
	main.phase2 = true
	main._start_phase2()
	main._update_labels()
	await _shot("05-hydra", 1.4)
	bot.hold = true
	# A normal match: The Twins.
	_fight("twins", 1)
	await create_timer(3.0).timeout
	await _score_shot("06-twins", [1, 0], 0.0)
	bot.hold = false
	# Results after a lost run.
	main.run_score = 18650
	main.loops_cleared = 1
	main.heat = 1
	main.matches_won = 14
	main.run_sparks = 12
	main.coins = 31
	main.scores = [2, 3]
	main.balls.clear()
	main.state = main.State.MAP
	_close_wheel()
	main._finish_run(false)
	await _shot("07-results", 3.5)
	main._show_title()
	await create_timer(0.5).timeout
	# Skill tree.
	var tree = main.SkillTree.new()
	tree.setup(main.save)
	main.add_child(tree)
	await _shot("08-skill-tree", 0.8)
	tree.queue_free()
	# Compendium.
	main.menu_node.compendium.emit()
	await _shot("09-compendium", 0.8)


func _clip():
	main.menu_node.queue_free()
	main._new_run(0)
	main.matches_won = 8
	main.coins = 11
	main.run_score = 6100
	main.floor_number = 3
	main.step = Opponents.BOSS_STEP
	main._start_floor()
	main._prepare_step()
	# The wheel lands on an Elite Hydra.
	var hydra := Opponents.make("hydra", "elite", 3, 0)
	main.spin_cards[2] = hydra
	main.spin_forced = 2
	_close_wheel()
	main._show_wheel()
	await create_timer(1.2).timeout
	var wheel = main.map_node
	wheel.stop()
	while wheel._phase != wheel.Phase.LANDED:
		await process_frame
	await create_timer(1.0).timeout
	print("landed on ", wheel.landed_index())
	wheel.chosen.emit(wheel.landed_index())
	wheel.queue_free()
	await create_timer(0.2).timeout
	main.scores = [1, 1]
	main._build_paddles()
	main._update_labels()
	var t := 0.0
	while main.state != main.State.MATCH_WON and t < 40.0:
		if main.active_cooldown <= 0.0 and main.state == main.State.PLAYING and not main.balls.is_empty():
			main._use_active()
		await process_frame
		t += 1.0 / 30.0
	await create_timer(2.5).timeout
