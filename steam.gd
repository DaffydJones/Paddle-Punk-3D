extends Node
## Steam integration (see STEAM.md): GodotSteam achievements. It only does
## anything when the GodotSteam GDExtension is installed (addons/godotsteam)
## and Steam starts up for this game; otherwise (the editor without Steam,
## web and itch.io playtest builds, the tests) every call quietly does nothing, so
## the game never depends on Steam to run.
##
## The App ID comes from Steam when the game is launched from the Steam
## client. For local testing, put it in the `steam/app_id` project setting
## (or a steam_appid.txt next to the executable, kept out of git).

const Achievements := preload("res://achievements.gd")

var active := false                # Steam is up: achievements are sent
var _steam: Object = null


func _ready() -> void:
	if OS.has_feature("web") or OS.has_feature("playtest") or not Engine.has_singleton("Steam"):
		return
	var app_id := int(ProjectSettings.get_setting("steam/app_id", 0))
	if app_id > 0:
		# What GodotSteam does with an app ID argument; set it ourselves so the
		# no-argument init below works across GodotSteam versions.
		OS.set_environment("SteamAppId", str(app_id))
		OS.set_environment("SteamGameId", str(app_id))
	_steam = Engine.get_singleton("Steam")
	var result = _steam.call("steamInitEx")
	var status := int(result.get("status", -1)) if result is Dictionary else -1
	active = status == 0
	if not active:
		push_warning("Steam didn't start (%s); achievements are off this session." % str(result))


func _process(_delta: float) -> void:
	if active:
		_steam.call("run_callbacks")


## Unlock an achievement by its API name (Achievements.ALL). Safe to call
## again for one that's already unlocked.
func unlock(id: String) -> void:
	if not active or id == "" or not Achievements.ALL.has(id):
		return
	var got = _steam.call("getAchievement", id)
	if got is Dictionary and got.get("achieved", false):
		return
	_steam.call("setAchievement", id)
	_steam.call("storeStats")


## Catch up on progress made before Steam (or before an achievement
## existed): heats won, bosses whose upgrade unlock is in the save, paddles.
## `unlocked_by` = Upgrades.UNLOCKED_BY (upgrade id -> boss id).
func sync(save_data: Dictionary, unlocked_by: Dictionary, all_paddles: bool) -> void:
	if not active:
		return
	var best := int(save_data.get("heat_unlocked", 0))   # best heat reached in one game
	if best >= 1:
		unlock("WIN_RUN")
	for h in range(1, best + 1):
		unlock(Achievements.for_heat(h))
	for id in save_data.get("unlocks", []):
		if unlocked_by.has(id):
			unlock(Achievements.for_boss(unlocked_by[id]))
	for id in save_data.get("bosses_beaten", []):
		unlock(Achievements.for_boss(id))
	if all_paddles:
		unlock("ALL_PADDLES")
