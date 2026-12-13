extends SceneTree
## 2.0 loop smoke test (DESIGN.md "Floors and the wheel"). Run headless with
## a throwaway save:
##   PADDLE_PUNK_SAVE=/tmp/pp_test.json godot --headless --path . --audio-driver Dummy -s scripts/loop_test.gd
## Buys a few tree nodes, wins every match by forcing points through one
## whole loop (3 floors of 2 matches, Elite, boss) and into the next, checks
## coins, boss Sparks, heat and score, then loses and checks game over.
var main
var fails := 0

func _initialize():
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

## The first card on the wheel that isn't the Arcade Cabinet.
func pick() -> Dictionary:
	for c in main.spin_cards:
		if not c.get("cabinet", false):
			return c
	return main.spin_cards[0]

func play(card: Dictionary) -> void:
	if is_instance_valid(main.map_node):
		main.map_node.queue_free()
	main._on_wheel_chosen(card)
	main.second_wind_used = true

func win_step() -> String:
	var stop: String = main._stop()
	var card := pick()
	play(card)
	while main.state != main.State.MATCH_WON:
		main._score(0)
	main.end_timer = null          # skip the pause: on to the next stop now
	main._after_win()
	if not main.pending_twists.is_empty():
		for c in main.get_children():
			if c is CanvasLayer and c.has_signal("picked"):
				c.queue_free()
		main.pending_twists = []
		main._show_wheel()
	return stop + ":" + str(card.get("key", card.get("id", "?")))

func _run():
	await create_timer(0.3).timeout
	main._stop_attract()
	var save = main.save
	# Gamepad A / B press and close menus (Godot 4.7 binds no pad buttons there).
	var pad_a := InputEventJoypadButton.new()
	pad_a.button_index = JOY_BUTTON_A
	pad_a.pressed = true
	var pad_b := InputEventJoypadButton.new()
	pad_b.button_index = JOY_BUTTON_B
	pad_b.pressed = true
	check(pad_a.is_action_pressed("ui_accept") and pad_b.is_action_pressed("ui_cancel"), "pad A accepts, pad B goes back")
	# Tree: a new save shows one node.
	var vis: Array = main.TreeData.visible_ids(save.data.tree, save.progress())
	check(vis == ["long_paddle"], "new tree shows only Long Paddle (%s)" % [vis])
	save.data.coins = 1000
	var screen = load("res://skill_tree.gd").new()
	screen.setup(save)
	root.add_child(screen)
	await process_frame
	screen._buy("long_paddle")
	check(save.data.tree.get("long_paddle", 0) == 1 and save.data.coins == 997, "bought Long Paddle 1 for 3 coins")
	screen._buy("quick_feet")
	screen._buy("recoil")
	check(save.data.loadout.techniques.has("recoil"), "first technique goes into the loadout")
	vis = main.TreeData.visible_ids(save.data.tree, save.progress())
	check(not vis.has("shield_wall") and not vis.has("dash"), "boss-gated branches stay hidden")
	# Spark gates: Stretch hides behind Paddle Core; then the split basics.
	save.data.tree["recoil"] = 1
	vis = main.TreeData.visible_ids(save.data.tree, save.progress())
	check(vis.has("paddle_core") and not vis.has("stretch"), "Stretch waits for Paddle Core")
	save.data.sparks = 10
	screen._buy("paddle_core")
	check(save.data.sparks == 0 and main.TreeData.is_visible(save.data.tree, "stretch", save.progress()), "Paddle Core (10 Sparks) opens Stretch")
	# Split basics (Dec 12): part I has 5 levels; part II waits deeper in the
	# branch, for part I at max and its own gate.
	var T = main.TreeData
	var t2 := {long_paddle = 5, shield_wall = 1, guard_core = 1, aftershock = 1}
	check(T.max_level("long_paddle") == 5 and T.max_level("long_paddle_2") == 5, "Long Paddle is two nodes of 5")
	check(not T.is_visible(t2, "long_paddle_2", {best_heat = 0, bosses = ["gatekeeper"]}), "Long Paddle II waits for a loop")
	check(T.is_visible(t2, "long_paddle_2", {best_heat = 1, bosses = ["gatekeeper"]}), "Long Paddle II shows after a loop")
	t2.long_paddle = 4
	check(not T.is_visible(t2, "long_paddle_2", {best_heat = 1, bosses = ["gatekeeper"]}), "Long Paddle II waits for part I at max")
	t2.long_paddle_2 = 3
	t2.long_paddle = 5
	check(T.basic_level(t2, "long_paddle") == 8, "both parts add up")
	var old := {quick_feet = 8, heavy_hit = 4, overdrive = 1}
	check(T.split_old_basics(old) == 15 and old.quick_feet == 5 and old.quick_feet_2 == 3 \
			and old.heavy_hit == 4 and not old.has("heavy_hit_2") and not old.has("overdrive"), "old saves: levels past 5 move to part II, Overdrive refunded")
	# Buying keeps the view where it is (no rebuild).
	await process_frame               # the screen's opening centre-on is done
	await process_frame
	var sc: ScrollContainer = screen._scroll
	sc.scroll_horizontal = 37
	sc.scroll_vertical = 23
	var lp_button = screen._node_buttons["long_paddle"]
	screen._buy("lucky_coin")
	await process_frame
	await process_frame
	check(screen._scroll == sc and screen._node_buttons["long_paddle"] == lp_button, "buying updates the tree in place")
	check(sc.scroll_horizontal == 37 and sc.scroll_vertical == 23, "buying keeps the scroll (%d, %d)" % [sc.scroll_horizontal, sc.scroll_vertical])
	# Wheel: stopping slows down gradually, about 4 s, without a jump in speed.
	var w = load("res://wheel.gd").new()
	w.setup(main.spin_cards if not main.spin_cards.is_empty() else [{name = "A"}, {name = "B"}, {name = "C"}, {name = "D"}, {name = "E"}, {name = "F"}], "t", "", 0, false)
	root.add_child(w)
	await process_frame
	w._clock = 1.0
	w._process(0.0)
	w.stop()
	check(w._stop_time > 3.0 and w._stop_time < 5.5, "wheel slows down over %.1f s" % w._stop_time)
	var v0: float = 3.0 * (w._stop_to - w._stop_from) / w._stop_time
	check(absf(v0 - w.SPIN_SPEED) < 0.01, "no jump in speed when it starts slowing")
	w.queue_free()
	screen._buy("slot_6")
	check(save.data.tree.get("slot_6", 0) == 0, "no Sparks, no Sparks node")  # Sparks-priced: denied
	screen._close()
	save.data.coins = 0
	main._new_run(0)
	check(main.owned.get("recoil", 0) == 1, "loadout technique owned in game")
	check(is_equal_approx(float(main.run_meta.get("paddle_size", 0)), 0.04), "Long Paddle applied (%s)" % [main.run_meta])
	var log := []
	var guard := 0
	var last_score := 0
	var sparks_seen := []
	while main.heat == 0 and guard < 60:
		var before_sparks: int = int(save.data.sparks)
		log.append(win_step())
		if int(save.data.sparks) > before_sparks:
			sparks_seen.append(int(save.data.sparks) - before_sparks)
		check(main.run_score > last_score, "score climbs (%d)" % main.run_score)
		last_score = main.run_score
		guard += 1
	print("loop path: ", log)
	check(log.size() == 12, "12 matches a loop (%d)" % log.size())
	var stops := log.map(func(s): return s.split(":")[0])
	check(stops == ["match", "match", "elite", "boss"].duplicate() + ["match", "match", "elite", "boss"] + ["match", "match", "elite", "boss"],
			"2 normal, Elite, boss on each floor")
	check(sparks_seen.size() == 3, "Sparks from the 3 bosses only (%s)" % [sparks_seen])
	check(sparks_seen.size() == 3 and sparks_seen[0] == 13 and sparks_seen[1] == 15 and sparks_seen[2] == 18,
			"boss Sparks 3/5/8 + 10 first kill")
	# coins: 12 matches x1 + 3 floors x3 + loop 5 = 26 at heat 0
	# (The Bounty pays extra on its match, so at least 26.)
	check(int(save.data.coins) >= 26 and int(save.data.coins) <= 30, "26+ coins banked for the loop (%d)" % int(save.data.coins))
	check(main.heat == 1 and main.floor_number == 1 and main.step == 0, "heat 1, back on floor 1")
	check(save.best_heat() == 1, "best heat 1 saved")
	check(main.TreeData.gate_met("loop", save.progress()), "loop gate open")
	# Heat 1 pays x1.5.
	var c0 := int(save.data.coins)
	win_step()
	check(int(save.data.coins) - c0 >= 1, "heat 1 match pays coins (%d)" % (int(save.data.coins) - c0))
	# Lose: game over, Restart / Menu.
	play(pick())
	main._score(0)
	var streak_before: int = main.score_streak
	main._score(1)
	check(streak_before > 0 and main.score_streak == 0, "conceding resets the streak")
	while main.state != main.State.RUN_OVER:
		main._score(1)
	var table: Array = save.data.high_scores
	check(not table.is_empty() and int(table[0].score) == main.run_score, "game entered the high-score table")
	check(int(save.data.history[0].get("score", -1)) == main.run_score, "history keeps the score")
	print("final score %s at heat %d" % [main.Scoring.format(main.run_score), main.heat])
	print("FAILED %d" % fails if fails else "ALL OK")
	quit(1 if fails else 0)
