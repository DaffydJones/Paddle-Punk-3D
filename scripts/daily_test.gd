extends SceneTree
## Daily run smoke test (DESIGN.md "Daily run"). Run headless with a
## throwaway save:
##   PADDLE_PUNK_SAVE=/tmp/pp_daily.json godot --headless --path . --audio-driver Dummy -s scripts/daily_test.gd
## Plays the same daily path twice (same picks each time) and checks every
## map, boss, pick and shop draw matches; then checks the one scored try,
## the day streak, and that the daily stays off the high-score tables.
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
	return cards.map(func(c): return "shop" if c.get("shop", false) else ("event:" + c.event if c.has("event") else c.key))

## Plays `matches` stops of a daily run, always taking the first opponent and
## the first upgrade. Returns a log of everything drawn.
func play_daily(matches: int) -> Array:
	main._new_run(0, "standard", true, true)
	var log := []
	for i in matches:
		log.append(["boss", main.floor_boss, "map", _names(main.map_choices), "shop", main.shop_stock.duplicate()])
		var choice = null
		for c in main.map_choices:
			if not c.get("shop", false) and not c.has("event"):
				choice = c
				break
		if choice == null:
			main._on_shop_left()
			continue
		main._on_opponent_chosen(choice)
		main.second_wind_used = true
		while main.state != main.State.MATCH_WON:
			main._score(0)
		main.end_timer = null
		log.append(["pick", main.pending_pick.duplicate()])
		main._on_upgrade_picked(main.pending_pick[0])
	return log

func lose() -> void:
	var choice = null
	for c in main.map_choices:
		if not c.get("shop", false) and not c.has("event"):
			choice = c
			break
	if choice == null:
		main._on_shop_left()
		return lose()
	main._on_opponent_chosen(choice)
	main.second_wind_used = true
	while main.state != main.State.RUN_OVER:
		main._score(1)

func _run():
	await create_timer(0.3).timeout
	main._stop_attract()
	var today: String = main.SaveData.daily_today()
	check(not main.save.daily_played(today), "no daily played yet")
	var a := play_daily(14)
	check(main.daily and main.sprint, "daily is a Sprint")
	check(main.daily_scored, "first try is scored")
	check(main._free_rerolls() == 0, "no free rerolls on a daily")
	check(main.run_meta.is_empty(), "no meta boosts")
	lose()
	var score: int = main.run_score
	check(main.save.daily_score(today) == score, "daily score saved (%d)" % score)
	check(main.save.data.high_scores_sprint.is_empty(), "daily kept off the Sprint table")
	check(main.save.daily_streak(today) == 1, "day streak 1")
	var b := play_daily(14)
	check(not main.daily_scored, "second try is practice")
	check(a == b, "same draws on the same path")
	if a != b:
		for i in a.size():
			if a[i] != b[i]:
				print("  first diff at ", i, ": ", a[i], " vs ", b[i])
				break
	lose()
	check(main.save.daily_score(today) == score, "practice doesn't change the daily score")
	# Yesterday's try keeps the streak going.
	main.save.data.daily.last = main.SaveData._day_before(today)
	main.save.data.daily.streak = 4
	check(main.save.daily_streak(today) == 4, "streak alive from yesterday")
	check(main.save.start_daily(today) == 5, "streak 5 today")
	main.save.data.daily.last = "2000-01-01"
	check(main.save.daily_streak(today) == 0, "old streak broken")
	# A normal Sprint isn't seeded.
	main._new_run(0, "standard", true)
	check(not main.daily, "plain Sprint isn't daily")
	print("ALL OK" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
