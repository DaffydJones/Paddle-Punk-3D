extends SceneTree
## Daily run smoke test (DESIGN.md "Daily run", 2.0). Run headless with a
## throwaway save:
##   PADDLE_PUNK_SAVE=/tmp/pp_daily.json godot --headless --path . --audio-driver Dummy -s scripts/daily_test.gd
## Plays the same daily path twice and checks the loadout, every wheel and
## landing match; then checks the one scored try, the day streak, and that
## the daily stays off the high-score table.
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

func _names(cards: Array) -> Array:
	return cards.map(func(c): return "cabinet" if c.get("cabinet", false) else str(c.get("key", c.get("id", "?"))))

func play(card: Dictionary) -> void:
	if is_instance_valid(main.map_node):
		main.map_node.queue_free()
	main._on_wheel_chosen(card)
	main.second_wind_used = true

## Plays `matches` stops of a daily run, always taking the forced landing.
## Returns a log of everything drawn.
func play_daily(matches: int) -> Array:
	main._new_run(0, true)
	var log := [["loadout", main.run_loadout.duplicate(true)]]
	for i in matches:
		log.append(["wheel", _names(main.spin_cards), "lands", main.spin_forced])
		var card: Dictionary = main.spin_cards[main.spin_forced]
		play(card)
		if card.get("cabinet", false):
			while main.state != main.State.MAP:
				main._tick_cabinet(1.0)
			continue
		while main.state != main.State.MATCH_WON:
			main._score(0)
		main.end_timer = null
		main._after_win()
	return log

func lose() -> void:
	var card: Dictionary = main.spin_cards[maxi(main.spin_forced, 0)]
	play(card)
	while main.state != main.State.RUN_OVER:
		main._score(1)

func _run():
	await create_timer(0.3).timeout
	main._stop_attract()
	var today: String = main.SaveData.daily_today()
	check(not main.save.daily_played(today), "no daily played yet")
	var a := play_daily(6)
	check(main.daily and main.daily_scored, "first try is scored")
	check(main.spin_forced >= 0, "the wheel's landing is seeded")
	check(main.run_loadout.techniques.size() == 3 and main.run_loadout.active != "", "daily loadout: 3 techniques and an Active (%s)" % [main.run_loadout])
	lose()
	var score: int = main.run_score
	check(main.save.daily_score(today) == score, "daily score saved (%d)" % score)
	check(main.save.data.high_scores.is_empty(), "daily kept off the high-score table")
	check(main.save.daily_streak(today) == 1, "day streak 1")
	var b := play_daily(6)
	check(not main.daily_scored, "second try is practice")
	check(a == b, "same draws on the same path")
	if a != b:
		for i in a.size():
			if a[i] != b[i]:
				print("  first diff at ", i, ": ", a[i], " vs ", b[i])
				break
	lose()
	check(main.save.daily_score(today) == score, "practice doesn't change the daily score")
	main.save.data.daily.last = main.SaveData._day_before(today)
	main.save.data.daily.streak = 4
	check(main.save.daily_streak(today) == 4, "streak alive from yesterday")
	check(main.save.start_daily(today) == 5, "streak 5 today")
	main.save.data.daily.last = "2000-01-01"
	check(main.save.daily_streak(today) == 0, "old streak broken")
	main._new_run(0)
	check(not main.daily and main.spin_forced == -1, "a normal game isn't seeded")
	print("ALL OK" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
