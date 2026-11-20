extends RefCounted
## Opponent definitions (see DESIGN.md "Opponents and bosses"). Each opponent
## is the same AI paddle with different numbers plus one twist, shown to the
## player on the map before the match.
##
## Fields:
##   speed        paddle speed, px/s (player is 520)
##   height       paddle height multiplier (1.0 = 100 px)
##   aim_error    AI aims up to this many px off the ball (bigger = sloppier)
##   misread      chance per incoming ball to badly misjudge where it's going
##   grow_on_score  boss only: paddle grows by this fraction per point you score

const ALL := {
	"rookie": {
		name = "The Rookie", floors = [1], twist = "Slow, sometimes misreads the ball",
		speed = 300.0, height = 1.0, aim_error = 45.0, misread = 0.3,
	},
	"wall": {
		name = "The Wall", floors = [1, 2], twist = "Tall paddle, slow movement",
		speed = 250.0, height = 1.6, aim_error = 30.0, misread = 0.0,
	},
	"gatekeeper": {
		name = "The Gatekeeper", boss = true, twist = "Grows each time you score",
		speed = 360.0, height = 1.0, aim_error = 40.0, misread = 0.0, grow_on_score = 0.15,
	},
}

const FLOOR_BOSS := {1: "gatekeeper"}
const MATCHES_PER_FLOOR := 3       # regular matches before the boss
const LAST_BUILT_FLOOR := 1        # floors 2–3 come in milestone 6

const MISREAD_MIN := 90.0          # a misread aims this far off the ball, or more
const MISREAD_MAX := 150.0


## Up to `count` different regular opponents who can appear on `floor`, shuffled.
static func roll_choices(floor_number: int, count: int) -> Array:
	var pool := ALL.keys().filter(func(id):
		return not ALL[id].get("boss", false) and floor_number in ALL[id].get("floors", []))
	pool.shuffle()
	return pool.slice(0, mini(count, pool.size()))


static func is_boss(id: String) -> bool:
	return ALL[id].get("boss", false)
