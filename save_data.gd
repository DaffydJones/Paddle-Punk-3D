extends RefCounted
## Meta-progression save file (DESIGN.md "Meta-progression"): what carries
## over between runs. Stored as JSON in user://save.json. Missing or broken
## files start fresh; unknown fields from newer versions are kept.
## Setting the PADDLE_PUNK_SAVE environment variable to another path (tests do)
## leaves the real save untouched.
##
## The run in progress (mid-run save, DESIGN.md "Run structure") lives in its
## own file next to it (user://save_run.dat), written at every map stop and
## between points and deleted when the run ends. It's stored with Godot's
## typed binary format so ints, colours and rects come back as they were.

const PATH := "user://save.json"
const VERSION := 2                 # 2 = Paddle Punk 2.0 (skill tree, coins kept between games)
const HISTORY_MAX := 30            # runs kept in the history log, newest first
const FREE_REROLLS_MAX := 5        # free rerolls per pick and shop visit, at most
const RUN_VERSION := 2             # bump when the saved-run fields change; older runs are dropped (2 = 2.0)

var data := {}
var path := PATH
var run_path := PATH.get_basename() + "_run.dat"


func _init() -> void:
	data = _defaults()
	var override := OS.get_environment("PADDLE_PUNK_SAVE")
	if override != "":
		path = override
		run_path = override.get_basename() + "_run.dat"


static func _defaults() -> Dictionary:
	return {
		version = VERSION,
		heat_unlocked = 0,         # best heat reached in one game (arcade loops; before Dec 4: highest heat unlocked)
		heats_won = [],            # distinct heats you've cleared a run at
		unlocks = [],              # unlocked upgrade / paddle ids (milestone 7 parts 2-3)
		history = [],              # one entry per finished run, newest first
		sparks = 0,                # meta shop currency (earned from the first run, shown once the shop opens)
		meta = {},                 # meta shop boost id -> level bought
		meta_on = true,            # boosts apply to new runs (switch on the pre-run screen)
		bosses_beaten = [],        # boss ids ever beaten (Steam achievements; not in God Mode)
		high_scores = [],          # best games, highest first: {score, heat, floor, paddle, date}
		high_scores_sprint = [],   # the same for Sprint games
		daily = {},                # daily run: {last (UTC date of the last scored try), streak, scores: [{date, score, heat, floor}] newest first}
		codex = {},                # compendium counts: {beaten, lost: opponent key -> n; taken: upgrade id -> n}
		coins = 0,                 # 2.0: coins kept between games (skill tree currency)
		tree = {},                 # 2.0: skill tree node id -> level bought (tree.gd)
		loadout = {active = "", techniques = [], legend = "", paddle = "standard"},
		tree_seen = [],            # tree nodes already shown once (the rest get a NEW tag)
		best_floor = 0,            # best floor whose boss you've beaten (tree gates)
	}


func load_file() -> void:
	data = _defaults()
	if not FileAccess.file_exists(path):
		return
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		for key in parsed:
			data[key] = parsed[key]
		data.heat_unlocked = int(data.heat_unlocked)
		data.heats_won = data.heats_won.map(func(h): return int(h))
		data.sparks = int(data.sparks)
		data.coins = int(data.coins)
		for id in data.tree:
			data.tree[id] = int(data.tree[id])
		data.best_floor = int(data.best_floor)
		if int(data.get("version", 1)) < 2:
			_upgrade_to_2()
		# 2.0.2: the 10-level basics split in two nodes, Overdrive gone.
		data.sparks += preload("res://tree.gd").split_old_basics(data.tree)
		for id in data.meta:
			data.meta[id] = int(data.meta[id])
		if not data.codex is Dictionary:
			data.codex = {}
		# Saves from before the compendium (Dec 9): bosses already beaten
		# count once, so it doesn't start empty.
		if not data.codex.has("beaten"):
			_seed_codex()
		# Before arcade loops (Dec 4) the Bowl Paddle came with heat 2; keep it.
		if data.heat_unlocked >= 2 and not data.unlocks.has("bowl"):
			data.unlocks.append("bowl")
	else:
		push_warning("Save file unreadable, starting fresh: " + path)


## Paddle Punk 2.0 (Dec 11): Sparks were earned with what is now the coin
## formula, so the old balance, plus everything spent in the old meta shop,
## becomes coins; Sparks start at 0. The old high-score tables are kept as an
## archive; 2.0 starts fresh ones.
const OLD_META_COSTS := {
	"paddle_size": [20, 40, 70, 110, 160], "paddle_speed": [20, 40, 70, 110, 160],
	"return_speed": [20, 40, 70, 110, 160], "edge_window": [20, 40, 70, 110, 160],
	"start_coins": [20, 40, 70, 110, 160], "reroll": [30, 60, 100], "head_start": [80],
}


func _upgrade_to_2() -> void:
	var refund := 0
	for id in data.meta:
		var costs: Array = OLD_META_COSTS.get(id, [])
		for i in mini(int(data.meta[id]), costs.size()):
			refund += costs[i]
	data.coins += data.sparks + refund
	data.sparks = 0
	data.meta = {}
	data.high_scores_v1 = data.high_scores
	data.high_scores_sprint_v1 = data.high_scores_sprint
	data.high_scores = []
	data.high_scores_sprint = []
	if data.heat_unlocked >= 1:
		data.best_floor = 3
	elif data.bosses_beaten.size() > 1:
		data.best_floor = 2
	elif data.bosses_beaten.size() == 1:
		data.best_floor = 1
	data.version = VERSION


## Progress the skill tree's gates read (tree.gd gate_met).
func progress() -> Dictionary:
	return {bosses = data.bosses_beaten, best_heat = data.heat_unlocked, best_floor = data.best_floor}


func _seed_codex() -> void:
	data.codex.beaten = {}
	for id in data.bosses_beaten:
		data.codex.beaten[id] = 1


func save_file() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Couldn't write save file: %s (%s)" % [path, FileAccess.get_open_error()])
		return
	f.store_string(JSON.stringify(data, "\t"))


## Compendium (DESIGN.md "Compendium"): adds 1 to `what` ("beaten", "lost"
## or "taken") for `key` (an opponent key such as "elite:wall", or an
## upgrade id). Not saved here; the caller's next save_file keeps it.
func codex_add(what: String, key: String) -> void:
	var codex: Dictionary = data.codex
	if not codex.has(what):
		codex[what] = {}
	codex[what][key] = int(codex[what].get(key, 0)) + 1


func codex_count(what: String, key: String) -> int:
	return int(data.codex.get(what, {}).get(key, 0))


## --- Daily run (DESIGN.md "Daily run") ------------------------------------

const DAILY_KEEP := 30             # daily scores kept, newest first


## Today's date in UTC ("2026-12-09"), so everyone shares the same daily game.
static func daily_today() -> String:
	return Time.get_date_string_from_system(true)


static func _day_before(date: String) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(date) - 86400)


func _daily() -> Dictionary:
	if not data.daily is Dictionary:
		data.daily = {}
	return data.daily


## True once today's scored try has been started.
func daily_played(date: String) -> bool:
	return str(_daily().get("last", "")) == date


## Starts today's scored try: counts the day streak. Returns the streak.
func start_daily(date: String) -> int:
	var d := _daily()
	var last := str(d.get("last", ""))
	d.streak = int(d.get("streak", 0)) + 1 if last == _day_before(date) else 1
	d.last = date
	return d.streak


## Days in a row with a scored daily try, still alive today (0 if the run of
## days has been broken).
func daily_streak(date: String) -> int:
	var d := _daily()
	var last := str(d.get("last", ""))
	return int(d.get("streak", 0)) if last == date or last == _day_before(date) else 0


## Records a scored daily game. Returns true if it's the best daily yet.
func add_daily_score(entry: Dictionary) -> bool:
	var d := _daily()
	var scores: Array = d.get("scores", [])
	var best := daily_best()
	scores.push_front(entry)
	if scores.size() > DAILY_KEEP:
		scores.resize(DAILY_KEEP)
	d.scores = scores
	return best.is_empty() or int(entry.score) > int(best.score)


## The best daily game kept ({} if none).
func daily_best() -> Dictionary:
	var best := {}
	for e in _daily().get("scores", []):
		if best.is_empty() or int(e.score) > int(best.score):
			best = e
	return best


## The score of the scored try on `date` (-1 if none yet).
func daily_score(date: String) -> int:
	for e in _daily().get("scores", []):
		if e.date == date:
			return int(e.score)
	return -1


## The best heat reached in one game (arcade loops).
func best_heat() -> int:
	return data.heat_unlocked


## Free rerolls on every upgrade pick and every shop visit: one per heat of
## your best game, up to FREE_REROLLS_MAX.
func free_rerolls() -> int:
	return mini(data.heat_unlocked, FREE_REROLLS_MAX)


## Record a run cleared at `heat` (the game goes on at heat + 1). Returns
## the new best heat if this game just beat the old best, or -1.
func record_loop(heat: int) -> int:
	if not data.heats_won.has(heat):
		data.heats_won.append(heat)
	if heat + 1 > data.heat_unlocked:
		data.heat_unlocked = heat + 1
		return heat + 1
	return -1


## The meta shop opens once a game reaches heat `unlock_heat`.
func meta_unlocked(unlock_heat: int) -> bool:
	return data.heat_unlocked >= unlock_heat


## The best score on the full-run high-score table (0 if none).
func best_score(sprint := false) -> int:
	var table: Array = data["high_scores_sprint" if sprint else "high_scores"]
	return int(table[0].score) if not table.is_empty() else 0


func meta_level(id: String) -> int:
	return int(data.meta.get(id, 0))


func is_unlocked(id: String) -> bool:
	return data.unlocks.has(id)


## Returns true if `id` wasn't unlocked before.
func unlock(id: String) -> bool:
	if is_unlocked(id):
		return false
	data.unlocks.append(id)
	return true


## Enters a finished game on its high-score table (Sprint has its own).
## Returns its place (1 = best), or 0 if it didn't make the table.
func add_high_score(entry: Dictionary, sprint: bool, keep: int) -> int:
	var key := "high_scores_sprint" if sprint else "high_scores"
	var table: Array = data[key]
	var at := table.size()
	for i in table.size():
		if int(entry.score) > int(table[i].score):
			at = i
			break
	if at >= keep:
		return 0
	table.insert(at, entry)
	if table.size() > keep:
		table.resize(keep)
	data[key] = table
	return at + 1


func add_history(entry: Dictionary) -> void:
	data.history.push_front(entry)
	if data.history.size() > HISTORY_MAX:
		data.history.resize(HISTORY_MAX)


## The saved run in progress, or {} if there is none (or it can't be read).
func load_run() -> Dictionary:
	if not FileAccess.file_exists(run_path):
		return {}
	var f := FileAccess.open(run_path, FileAccess.READ)
	if f == null:
		return {}
	var run = f.get_var(false)     # never decode objects from the file
	if run is Dictionary and int(run.get("version", 0)) == RUN_VERSION:
		return run
	push_warning("Saved run unreadable or from another version, ignoring it: " + run_path)
	return {}


func save_run(run: Dictionary) -> void:
	run.version = RUN_VERSION
	var f := FileAccess.open(run_path, FileAccess.WRITE)
	if f == null:
		push_warning("Couldn't write saved run: %s (%s)" % [run_path, FileAccess.get_open_error()])
		return
	f.store_var(run)


func clear_run() -> void:
	if FileAccess.file_exists(run_path):
		DirAccess.remove_absolute(run_path)
