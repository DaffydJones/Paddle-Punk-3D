extends RefCounted
## Starting paddles (DESIGN.md "Meta-progression": paddles as characters).
## Chosen on the pre-run screen; each changes your main paddle for the whole
## run and/or what you start with. All but the Standard paddle are unlocked
## through play.
##
## Fields (optional ones default to no change):
##   height_mult / speed_mult   your main paddle's height / speed
##   return_mult                your returns' speed (Glass)
##   coin_mult                  coins earned (Gold)
##   face                       "mountain": the front bulges out, so hits near
##                              the tips fly off steeper; "bowl": the front
##                              dips in, so off-centre hits bend back toward
##                              the middle line
##   unlock                     how to unlock it (shown while locked)

const ORDER := ["standard", "glass", "brick", "gold", "mountain", "bowl"]

const ALL := {
	"standard": {name = "Standard Paddle", desc = "No perks, no drawbacks"},
	"glass": {
		name = "Glass Paddle", desc = "Returns 30% faster · paddle 20% shorter",
		return_mult = 1.3, height_mult = 0.8,
		unlock = "Win a match without conceding a point",
	},
	"brick": {
		name = "Brick Paddle", desc = "40% taller · moves 20% slower",
		height_mult = 1.4, speed_mult = 0.8,
		unlock = "Beat The Wall",
	},
	"gold": {
		name = "Gold Paddle", desc = "+25% coins · paddle 10% shorter",
		coin_mult = 1.25, height_mult = 0.9,
		unlock = "Hold %d coins at once" % 200,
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


const BOWL_SCORE := 100000         # Bowl Paddle: score this much in one game (not a daily)
const GOLD_COINS := 200            # Gold Paddle: hold this many coins at once (2.0; was 20 in-run coins)

## `unlocks` = the save's unlocked ids; `heat_unlocked` = best heat reached in one game.
static func is_unlocked(id: String, unlocks: Array, heat_unlocked: int) -> bool:
	var def: Dictionary = ALL[id]
	if not def.has("unlock"):
		return true
	if def.has("unlock_heat"):
		return heat_unlocked >= def.unlock_heat
	return unlocks.has(id)
