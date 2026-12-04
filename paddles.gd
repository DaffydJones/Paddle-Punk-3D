extends RefCounted
## Starting paddles (DESIGN.md "Meta-progression": paddles as characters).
## Chosen on the pre-run screen; each changes your main paddle for the whole
## run and/or what you start with. All but the Standard paddle are unlocked
## through play.
##
## Fields (optional ones default to no change):
##   height_mult / speed_mult   your main paddle's height / speed
##   start_upgrades             id -> stacks you start the run with
##   start_coins                coins you start the run with
##   face                       "mountain": the front bulges out, so hits near
##                              the tips fly off steeper; "bowl": the front
##                              dips in, so off-centre hits bend back toward
##                              the middle line
##   unlock                     how to unlock it (shown while locked)

const ORDER := ["standard", "glass", "brick", "gold", "mountain", "bowl"]

const ALL := {
	"standard": {name = "Standard Paddle", desc = "No perks, no drawbacks"},
	"glass": {
		name = "Glass Paddle", desc = "Starts with 2× Heavy Hit · paddle 20% shorter",
		start_upgrades = {"heavy_hit": 2}, height_mult = 0.8,
		unlock = "Win a match without conceding a point",
	},
	"brick": {
		name = "Brick Paddle", desc = "40% taller · moves 20% slower",
		height_mult = 1.4, speed_mult = 0.8,
		unlock = "Beat The Wall",
	},
	"gold": {
		name = "Gold Paddle", desc = "Starts with Lucky Coin and 5 coins",
		start_upgrades = {"lucky_coin": 1}, start_coins = 5,
		unlock = "Hold 20 coins at once",
	},
	"mountain": {
		name = "Mountain Paddle", desc = "Bulging face: hits near the tips fly off at steeper angles",
		face = "mountain",
		unlock = "Clear a run", unlock_heat = 1,
	},
	"bowl": {
		name = "Bowl Paddle", desc = "Hollow face: off-centre hits bend back toward the middle",
		face = "bowl",
		unlock = "Score %s in one game" % "100,000",
	},
}

# Face shapes, applied to the hit-spot part of the return angle.
const MOUNTAIN_SPOT_MULT := 1.6    # tip hits: ~40° -> ~64° (cap raised to match)
const MOUNTAIN_MAX_ANGLE := 1.15   # radians (~66°)
const BOWL_SPOT_MULT := -0.6       # top half sends the ball down, bottom half up
const FACE_CURVE := 6.0            # px the drawn face curves in or out


const BOWL_SCORE := 100000         # Bowl Paddle: score this much in one full game (not Sprint)

## `unlocks` = the save's unlocked ids; `heat_unlocked` = best heat reached in one game.
static func is_unlocked(id: String, unlocks: Array, heat_unlocked: int) -> bool:
	var def: Dictionary = ALL[id]
	if not def.has("unlock"):
		return true
	if def.has("unlock_heat"):
		return heat_unlocked >= def.unlock_heat
	return unlocks.has(id)
