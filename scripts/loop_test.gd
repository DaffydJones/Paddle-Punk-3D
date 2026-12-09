extends SceneTree
## Arcade-loop smoke test (DESIGN.md "Arcade loops"). Run headless with a
## throwaway save:
##   PADDLE_PUNK_SAVE=/tmp/pp_test.json godot --headless --path . --audio-driver Dummy -s scripts/loop_test.gd -- [sprint]
## Wins every match by forcing points, through one whole loop and into the
## next, checks heat, floor and score, then loses and checks the high scores.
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

func win_step() -> void:
	var choice = null
	for c in main.map_choices:
		if not c.get("shop", false) and not c.has("event"):
			choice = c
			break
	if choice == null:
		main._on_shop_left()
		return
	main._on_opponent_chosen(choice)
	main.second_wind_used = true
	while main.state != main.State.MATCH_WON:
		main._score(0)
	main.end_timer = null          # skip the picker screen: pick straight away
	main._on_upgrade_picked(main.pending_pick[0])

func _run():
	await create_timer(0.3).timeout
	main._stop_attract()
	var sprint := OS.get_cmdline_user_args().has("sprint")
	main._new_run(0, "standard", sprint)
	var final: int = main._final_floor()
	var last_score := 0
	var guard := 0
	while main.heat == 0 and guard < 200:
		win_step()
		guard += 1
		check(main.run_score > last_score or main.map_choices.is_empty() == false, "score never drops (%d)" % main.run_score)
		last_score = main.run_score
	check(main.heat == 1, "heat 1 after clearing %d floors" % final)
	check(main.floor_number == 1 and main.step == 0, "back on floor 1, step 0")
	check(main.used.is_empty(), "no-repeat list reset")
	check(not main.owned.is_empty(), "build carried over (%s)" % main._upgrade_summary())
	print("loop banner: " + main.loop_note.replace("\n", " | "))
	if not sprint and not main.god_mode:
		check(main.save.best_heat() == 1, "best heat 1 saved")
		check(main.save.meta_unlocked(main.Meta.UNLOCK_HEAT), "meta shop open after the first clear")
		check(main.save.free_rerolls() == 1, "1 free reroll")
		check(main.Paddles.is_unlocked("mountain", main.save.data.unlocks, main.save.best_heat()), "Mountain unlocked")
	else:
		check(main.save.best_heat() == 0, "Sprint unlocks no heat")
	print("score after one loop: %d (%d matches)" % [main.run_score, main.matches_won])
	# Multiplier: heat 1, streak counted.
	check(is_equal_approx(main.Scoring.multiplier(1, 0), 2.0), "multiplier at heat 1 = 2.0")
	# Lose a match: game over and the high-score table.
	var before: int = main.run_score
	win_step()                     # one more win at heat 1
	check(main.run_score > before, "heat 1 points pay")
	var choice = null
	for c in main.map_choices:
		if not c.get("shop", false) and not c.has("event"):
			choice = c
			break
	if choice == null:
		main._on_shop_left()
		for c in main.map_choices:
			if not c.get("shop", false) and not c.has("event"):
				choice = c
				break
	main._on_opponent_chosen(choice)
	main.second_wind_used = true
	main._score(0)
	var streak_before: int = main.score_streak
	main._score(1)
	check(streak_before > 0 and main.score_streak == 0, "conceding resets the streak")
	while main.state != main.State.RUN_OVER:
		main._score(1)
	var table: Array = main.save.data["high_scores_sprint" if sprint else "high_scores"]
	check(not table.is_empty() and int(table[0].score) == main.run_score, "game entered the high-score table")
	check(main.score_rank >= 1, "rank shown (%d)" % main.score_rank)
	check(int(main.save.data.history[0].get("score", -1)) == main.run_score, "history keeps the score")
	print("final score %s at heat %d" % [main.Scoring.format(main.run_score), main.heat])
	print("FAILED %d" % fails if fails else "ALL OK")
	quit(1 if fails else 0)
