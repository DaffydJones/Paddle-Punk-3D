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
const VERSION := 1
const HISTORY_MAX := 30            # runs kept in the history log, newest first
const RUN_VERSION := 1             # bump when the saved-run fields change; older runs are dropped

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
		heat_unlocked = 0,         # highest heat you may pick (win at N unlocks N+1)
		heats_won = [],            # distinct heats you've won a run at
		unlocks = [],              # unlocked upgrade / paddle ids (milestone 7 parts 2-3)
		history = [],              # one entry per finished run, newest first
		sparks = 0,                # meta shop currency (earned from the first run, shown once the shop opens)
		meta = {},                 # meta shop boost id -> level bought
		meta_on = true,            # boosts apply to new runs (switch on the pre-run screen)
		bosses_beaten = [],        # boss ids ever beaten (Steam achievements; not in God Mode)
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
		for id in data.meta:
			data.meta[id] = int(data.meta[id])
	else:
		push_warning("Save file unreadable, starting fresh: " + path)


func save_file() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Couldn't write save file: %s (%s)" % [path, FileAccess.get_open_error()])
		return
	f.store_string(JSON.stringify(data, "\t"))


func heat_unlocked() -> int:
	return data.heat_unlocked


## Free rerolls on every upgrade pick and every shop visit: one per heat
## you've won a run at.
func free_rerolls() -> int:
	return data.heats_won.size()


## Record a run won at `heat`. Returns the newly unlocked heat, or -1.
func record_win(heat: int, max_heat: int) -> int:
	if not data.heats_won.has(heat):
		data.heats_won.append(heat)
	var next := mini(heat + 1, max_heat)
	if next > data.heat_unlocked:
		data.heat_unlocked = next
		return next
	return -1


## The meta shop opens once a run is won at `unlock_heat` or higher.
func meta_unlocked(unlock_heat: int) -> bool:
	return data.heats_won.any(func(h): return h >= unlock_heat)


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
