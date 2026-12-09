extends SceneTree
## Loop twists and map events smoke test (DESIGN.md "Loop twists", "Map
## events"). Run headless with a throwaway save:
##   PADDLE_PUNK_SAVE=/tmp/pp_ev.json godot --headless --path . --audio-driver Dummy -s scripts/events_test.gd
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

func win_match() -> void:
	main.second_wind_used = true
	while main.state != main.State.MATCH_WON:
		main._score(0)
	main.end_timer = null

func clear_screens() -> void:
	for c in main.get_children():
		if c is CanvasLayer and c.get_script() != null and c != main.pause_node:
			var f: String = str(c.get_script().resource_path).get_file()
			if f in ["event_screen.gd", "upgrade_picker.gd", "twist_picker.gd", "run_map.gd"]:
				c.queue_free()

## Opens event `id` at the current map stop.
func open(id: String) -> Node:
	clear_screens()
	main.map_choices = [{event = id}]
	main._on_map_pick(main.map_choices[0])
	return main.event_node

func _run():
	await create_timer(0.3).timeout
	main._stop_attract()
	main._new_run(0, "standard", false)
	# --- Twists ---
	var h0: float = main._paddle_size(0).y
	var a0: float = main._paddle_size(1).y
	main.twists = ["long_game", "cramped", "big_guns", "inflation", "deuce", "double_trouble"]
	main._sync_twists()
	check(main._win_target(0) == 4, "Long Game: first to 4")
	check(is_equal_approx(main._paddle_size(0).y, h0 * 0.9), "Cramped: 10% shorter")
	check(is_equal_approx(main._paddle_size(1).y, a0 * 1.15), "Big Guns: 15% taller")
	check(main.Upgrades.price("quick_feet") == 6, "Inflation: Common costs 4 + 2")
	check(is_equal_approx(main._twist_mult(), 3.0), "six twists: +3.0 multiplier")
	check(main._serve_ball_count() == 2, "Double Trouble: two balls")
	main.scores = [4, 3]
	check(not main._match_won(0), "Deuce: 4-3 isn't a win")
	main.scores = [5, 3]
	check(main._match_won(0), "Deuce: 5-3 is")
	main.scores = [0, 0]
	main.twists = ["tax_man"]
	main._sync_twists()
	check(main.Upgrades.price("quick_feet") == 4, "Inflation off again")
	main._on_opponent_chosen(main.Opponents.make("wall"))
	main.coins = 5
	main._score(1)
	check(main.coins == 4, "Tax Man: a conceded point costs a coin")
	main.twists = []
	main._sync_twists()
	# Twist offer after a loop: force the final boss win.
	main._new_run(0, "standard", true)
	main.floor_number = main._final_floor()
	main.step = main.Opponents.BOSS_STEP
	main._prepare_step()
	main._on_opponent_chosen(main.map_choices[0])
	win_match()
	main._on_upgrade_picked(main.pending_pick[0])
	check(main.pending_twists.size() == 3, "3 twists offered after the clear")
	var tp = null
	for c in main.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("twist_picker.gd"):
			tp = c
	check(tp != null, "twist picker shown")
	var pick: String = main.pending_twists[0]
	tp.picked.emit(pick)
	check(main.twists == [pick], "twist taken: " + pick)
	var saved: Dictionary = main.save.load_run()
	check(saved.get("twists", []) == [pick], "twists saved in the run")
	# --- Events ---
	main._new_run(0, "standard", false)
	check(main.event_stop in [0, 1, 3], "a \"?\" stop chosen for the floor")
	var found := false
	for s in 4:
		main.step = s
		main._prepare_step()
		for c in main.map_choices:
			if c.has("event"):
				found = true
	check(found, "the \"?\" card appears on its stop")
	main.step = 0
	main.owned = {"quick_feet": 2, "heavy_hit": 1}
	main.coins = 30
	var s = open("scrapyard")
	s.chosen.emit("list")
	s.chosen.emit("up:quick_feet")
	check(main.owned.quick_feet == 1 and main.coins == 34, "Scrapyard: sold a Common for 4")
	s.chosen.emit("done")
	check(main.step == 1 and main.beaten[-1] == "event", "event done: on to the next stop")
	s = open("back_alley")
	s.chosen.emit("list")
	s.chosen.emit("up:heavy_hit")
	check(not main.owned.has("heavy_hit"), "Back-alley: Heavy Hit given up")
	var uncommon: int = main.owned.keys().filter(func(id): return main.Upgrades.ALL[id].rarity == "Uncommon").size() + \
			(1 if main.active_id != "" and main.Upgrades.ALL[main.active_id].rarity == "Uncommon" else 0)
	check(uncommon == 1, "Back-alley: got an Uncommon")
	s.chosen.emit("done")
	s = open("workshop")
	s.chosen.emit("list")
	s.chosen.emit("up:quick_feet")
	check(main.owned.quick_feet == 2 and main.coins == 31, "Workshop: +1 stack for 3 coins")
	s.chosen.emit("done")
	s = open("slots")
	var before: int = main.coins
	for i in 5:
		s.chosen.emit("pull")
	check(main.coins == before - 15 and main.slot_pulls == 5, "Slot Machine: 5 pulls, 15 coins")
	check(is_equal_approx(main.Events.slot_chance(0), 0.75) and is_equal_approx(main.Events.slot_chance(9), 0.05),
			"Slot odds 75% falling to 5%")
	s.chosen.emit("walk")
	s = open("blood_pact")
	var h1: float = main._paddle_size(0).y
	s.chosen.emit("accept")
	check(main.blood_pacts == 1 and main._paddle_size(0).y < h1, "Blood Pact: shorter paddle")
	s.chosen.emit("done")
	main.second_wind_used = true
	main.owned["second_wind"] = 1
	main.coins = 20
	s = open("repair")
	s.chosen.emit("accept")
	check(not main.second_wind_used and main.coins == 8, "Repair Bay: Second Wind back for 12")
	s.chosen.emit("done")
	s = open("wager")
	main.coins = 10
	s.chosen.emit("bet:6")
	check(main.wager == 6 and main.coins == 4, "Wager: 6 coins riding")
	s.chosen.emit("done")
	main._prepare_step()
	var opp = null
	for c in main.map_choices:
		if not c.get("shop", false) and not c.has("event"):
			opp = c
	if opp == null:
		opp = main.Opponents.make("wall")
	main._on_opponent_chosen(opp)
	win_match()
	check(main.wager == 0 and main.coins >= 4 + 12, "Wager: flawless win pays 12 back")
	main._on_upgrade_picked(main.pending_pick[0])
	# Fights
	var old_boss := "hive" if main.floor_boss != "hive" else "gatekeeper"
	main.used_bosses = [old_boss, main.floor_boss]
	s = open("rematch")
	s.chosen.emit("fight")
	check(main.opponent.get("boss", false) and main.opponent.id == old_boss, "Rematch: a beaten boss")
	main.coins = 0
	win_match()
	check(main.coins >= main.scores[0] - main.scores[1] + 3, "Rematch: +3 coins on top (%d, %d-%d)" % [main.coins, main.scores[0], main.scores[1]])
	main._on_upgrade_picked(main.pending_pick[0])
	s = open("rival")
	s.chosen.emit("fight")
	check(main.opponent.get("rival", false) and main.opponent.name == "The Rival", "The Rival appears")
	win_match()
	check(main.rival_wins == 1 and main.rival_meetings == 1, "Rival beaten once")
	main._on_upgrade_picked(main.pending_pick[0])
	main.rival_meetings = 2
	main.rival_wins = 2
	s = open("rival")
	s.chosen.emit("fight")
	check(main.opponent.get("legendary_pick", false), "third Rival win pays a Legendary pick")
	win_match()
	var legend_left: bool = not main._legendaries().is_empty()
	check(main.pending_pick.size() > 0 and (main.Upgrades.ALL[main.pending_pick[0]].rarity == "Legendary"
			or (not legend_left and main.Upgrades.ALL[main.pending_pick[0]].rarity == "Rare")),
			"Legendary first in the pick (Rare if none left)")
	main._on_upgrade_picked(main.pending_pick[0])
	s = open("cabinet")
	s.chosen.emit("play")
	check(main.opponent.get("cabinet", false), "Arcade Cabinet starts")
	var sc: int = main.run_score
	main._score(1)
	check(main.scores == [0, 0], "Cabinet: a miss costs nothing")
	main._add_score(main.Events.CABINET_POINTS)
	main.state = main.State.PLAYING
	var st: int = main.step
	main._tick_cabinet(main.Events.CABINET_TIME + 1.0)
	check(main.step == st + 1 and main.state == main.State.MAP, "Cabinet ends after its time")
	check(main.run_score > sc, "Cabinet returns score")
	s = open("training")
	var tr = null
	for c in main.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("upgrade_picker.gd") \
				and not c.is_queued_for_deletion():
			tr = c
	check(tr != null, "Training Room: a pick")
	print("ALL OK" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
