extends RefCounted
## Opponent definitions (see DESIGN.md "Opponents and bosses"). Each opponent
## is the AI paddle with different numbers plus a twist, shown to the player
## on the map before the match. Floor 3 regular opponents get a second,
## random twist on top (DESIGN.md: "later floors ... can stack two twists").
##
## Fields (optional ones default to off):
##   speed        paddle speed, px/s (player is 520)
##   height       paddle height multiplier (1.0 = 100 px)
##   aim_error    AI aims up to this many px off the ball (bigger = sloppier)
##   misread      chance per incoming ball to badly misjudge where it's going
##   aim_corners  returns are aimed at the far corner of your goal (The Sniper)
##   twins        two small paddles at the goal line, one per half (The Twins)
##   gambler      a random upgrade, swapped every point (The Gambler)
##   mirror       copies your upgrades when the match starts (The Mirror)
##   upgrades     upgrades it always has, id -> stacks (The Sniper: Heavy Hit x3)
##   grow_on_score  boss: paddle grows by this fraction per point you score
##   serve_balls  boss: balls in play from each serve (The Juggler)
##   walls_*      boss: mid-field walls built by The Architect
##   phase2_*     boss: what changes once you're one point from winning

const ALL := {
	"rookie": {
		name = "The Rookie", floors = [1], twist = "Slow, sometimes misreads the ball",
		speed = 300.0, height = 1.0, aim_error = 45.0, misread = 0.3,
	},
	"wall": {
		name = "The Wall", floors = [1, 2], twist = "Tall paddle, slow movement",
		speed = 250.0, height = 1.6, aim_error = 30.0, misread = 0.0,
	},
	"sniper": {
		name = "The Sniper", floors = [2], twist = "Aims returns at the corners, hits hard",
		speed = 340.0, height = 1.0, aim_error = 30.0, misread = 0.0, aim_corners = true,
		upgrades = {heavy_hit = 3},
	},
	"twins": {
		name = "The Twins", floors = [2, 3], twist = "Two small paddles",
		speed = 330.0, height = 0.6, aim_error = 30.0, misread = 0.0, twins = true,
	},
	"gambler": {
		name = "The Gambler", floors = [2, 3], twist = "Random upgrade swapped in each point",
		speed = 360.0, height = 1.0, aim_error = 35.0, misread = 0.0, gambler = true,
	},
	"mirror": {
		name = "The Mirror", floors = [3], twist = "Copies your current upgrades",
		speed = 380.0, height = 1.0, aim_error = 30.0, misread = 0.0, mirror = true,
	},
	# --- Bosses ---
	"gatekeeper": {
		name = "The Gatekeeper", boss = true, twist = "Grows each time you score",
		speed = 360.0, height = 1.0, aim_error = 40.0, misread = 0.0, grow_on_score = 0.5,
	},
	"juggler": {
		name = "The Juggler", boss = true, twist = "Plays with 2 balls from the first serve",
		speed = 380.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		serve_balls = 2, phase2_serve_balls = 3, phase2_text = "Three balls!",
	},
	"architect": {
		name = "The Architect", boss = true, twist = "Builds walls in mid-field; they break after 3 hits",
		speed = 380.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		walls_start = 1, walls_max = 2, phase2_walls_max = 3, phase2_text = "More walls!",
	},
}

const FLOOR_BOSS := {1: "gatekeeper", 2: "juggler", 3: "architect"}
const FINAL_FLOOR := 3
const MATCHES_PER_FLOOR := 3       # regular matches before the boss

# Second twist for regular opponents from this floor on.
const EXTRA_TWIST_FLOOR := 3
const EXTRA_TWISTS := {
	"corners": {text = "aims at your corners", aim_corners = true},
	"tall": {text = "taller paddle", height_mult = 1.4},
	"quick": {text = "faster paddle", speed_mult = 1.2},
}

# Later floors draw tougher opponents (DESIGN.md): per floor past the first,
# AI paddles get faster and aim more accurately.
const FLOOR_SPEED_BONUS := 0.12    # +12% paddle speed per floor
const FLOOR_AIM_BONUS := 0.15      # -15% aim error per floor

const MISREAD_MIN := 90.0          # a misread aims this far off the ball, or more
const MISREAD_MAX := 150.0

# The Gambler draws from upgrades that work for the AI and keep the ball
# visible (no Ghost Ball), and that change play (no coins, no rule-benders).
const GAMBLER_POOL := ["long_paddle", "quick_feet", "heavy_hit", "curveball",
		"ricochet", "magnet", "shield_wall", "twin_paddle"]
# The Mirror copies everything you own except these (they do nothing for it,
# or would hide the ball from you).
const MIRROR_SKIP := ["lucky_coin", "second_wind", "ghost_ball"]


## One opponent for a match: a copy of its definition, scaled for the floor
## it's met on, plus an optional extra twist, with its `id` filled in.
static func make(id: String, extra := "", floor_number := 1) -> Dictionary:
	var o: Dictionary = ALL[id].duplicate(true)
	o.id = id
	var floors_up := maxi(0, floor_number - 1)
	o.speed = o.speed * (1.0 + FLOOR_SPEED_BONUS * floors_up)
	o.aim_error = o.aim_error * maxf(0.2, 1.0 - FLOOR_AIM_BONUS * floors_up)
	if extra != "":
		var t: Dictionary = EXTRA_TWISTS[extra]
		if t.get("aim_corners", false):
			o.aim_corners = true
		o.height = o.height * t.get("height_mult", 1.0)
		o.speed = o.speed * t.get("speed_mult", 1.0)
		o.twist = "%s + %s" % [o.twist, t.text]
		o.extra = extra
	return o


## Up to `count` different regular opponents for `floor`, ready to play
## (floor 3 ones with their extra twist already rolled).
static func roll_choices(floor_number: int, count: int) -> Array:
	var pool := ALL.keys().filter(func(id):
		return not ALL[id].get("boss", false) and floor_number in ALL[id].get("floors", []))
	pool.shuffle()
	var picks := []
	for id in pool.slice(0, mini(count, pool.size())):
		var extra := ""
		if floor_number >= EXTRA_TWIST_FLOOR:
			var options := EXTRA_TWISTS.keys().filter(func(t):
				return not (t == "corners" and ALL[id].get("aim_corners", false)))
			extra = options.pick_random()
		picks.append(make(id, extra, floor_number))
	return picks


static func boss_for(floor_number: int) -> Dictionary:
	return make(FLOOR_BOSS[floor_number], "", floor_number)


static func is_boss(id: String) -> bool:
	return ALL[id].get("boss", false)
