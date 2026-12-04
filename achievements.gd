extends RefCounted
## Steam achievements (DESIGN.md "Steam"): a first draft, to confirm before
## they're entered on the Steamworks site. The keys are the API names to
## create there; name and desc are the suggested display text. steam.gd
## unlocks them; nothing here needs Steam.

const ALL := {
	"WIN_RUN": {name = "Paddle Punk", desc = "Clear a run"},
	"WIN_HEAT_1": {name = "Warming Up", desc = "Reach heat 1 in one game"},
	"WIN_HEAT_2": {name = "Getting Hot", desc = "Reach heat 2 in one game"},
	"WIN_HEAT_3": {name = "Burning", desc = "Reach heat 3 in one game"},
	"WIN_HEAT_4": {name = "Blazing", desc = "Reach heat 4 in one game"},
	"WIN_HEAT_5": {name = "Meltdown", desc = "Reach heat 5 in one game"},
	"BEAT_GATEKEEPER": {name = "Gate Crasher", desc = "Beat The Gatekeeper"},
	"BEAT_FORTRESS": {name = "Breach", desc = "Beat The Fortress"},
	"BEAT_HIVE": {name = "Swatter", desc = "Beat The Hive"},
	"BEAT_JUGGLER": {name = "Both Eyes Open", desc = "Beat The Juggler"},
	"BEAT_ARCHITECT": {name = "Demolition", desc = "Beat The Architect"},
	"BEAT_CONDUCTOR": {name = "On the Beat", desc = "Beat The Conductor"},
	"BEAT_VORTEX": {name = "Eye of the Storm", desc = "Beat The Vortex"},
	"BEAT_USURPER": {name = "Plan B", desc = "Beat The Usurper"},
	"BEAT_HYDRA": {name = "Head Count", desc = "Beat The Hydra"},
	"BEAT_CHAMPION": {name = "New Champion", desc = "Beat The Champion"},
	"BEAT_COLLECTOR": {name = "Nothing to Collect", desc = "Beat The Collector"},
	"BEAT_ECLIPSE": {name = "Lights On", desc = "Beat The Eclipse"},
	"ALL_PADDLES": {name = "Full Rack", desc = "Unlock every starting paddle"},
	"VERSUS": {name = "Couch Rivals", desc = "Finish a versus match"},
}


## The achievement for beating boss `id` ("" if it has none).
static func for_boss(id: String) -> String:
	var key := "BEAT_" + id.to_upper()
	return key if ALL.has(key) else ""


## The achievement for reaching `heat` in one game (arcade loops; the API
## names are from when they meant "win a run at heat N").
static func for_heat(heat: int) -> String:
	var key := "WIN_HEAT_%d" % heat
	return key if ALL.has(key) else ""
