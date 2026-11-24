extends RefCounted
## Meta-progression save file (DESIGN.md "Meta-progression"): what carries
## over between runs. Stored as JSON in user://save.json. Missing or broken
## files start fresh; unknown fields from newer versions are kept.
## Setting the PADDLE_PUNK_SAVE environment variable to another path (tests do)
## leaves the real save untouched.

const PATH := "user://save.json"
const VERSION := 1
const HISTORY_MAX := 30            # runs kept in the history log, newest first

var data := {}
var path := PATH


func _init() -> void:
	data = _defaults()
	var override := OS.get_environment("PADDLE_PUNK_SAVE")
	if override != "":
		path = override


static func _defaults() -> Dictionary:
	return {
		version = VERSION,
		heat_unlocked = 0,         # highest heat you may pick (win at N unlocks N+1)
		heats_won = [],            # distinct heats you've won a run at
		unlocks = [],              # unlocked upgrade / paddle ids (milestone 7 parts 2-3)
		history = [],              # one entry per finished run, newest first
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
