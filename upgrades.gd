extends RefCounted
## Upgrade definitions (see DESIGN.md "Upgrades"). Data only — the effects
## are applied where they matter in main.gd, by asking how many stacks of an
## upgrade a side owns. Upgrades stack (each copy adds the bonus again) up to
## `max_stacks`. Actives are held one at a time in a separate slot: picking a
## new Active replaces the old one.

# --- Effect sizes (per stack unless noted) ---------------------------------
const LONG_PADDLE_BONUS := 0.20    # +20% paddle height
const QUICK_FEET_BONUS := 0.20     # +20% paddle speed
const HEAVY_HIT_BONUS := 0.15      # your returns +15% faster
const LUCKY_COIN_BONUS := 1        # +1 coin per point you score (the only per-point income since the Nov 30 economy rework)

# Curveball = side spin. Brushing the ball while moving spins it, and the
# spin turns its path in a steady arc (Magnus effect) *against* the paddle's
# movement: move up while hitting -> it leaves aimed up, then bends back down.
const CURVE_TURN_RATE := 0.40      # rad/s the path turns, per stack, at full paddle speed (was 0.22)
const CURVE_DECAY := 3.0           # seconds for the spin to fade to ~37% (lasts the whole flight)
const CURVE_DIRECTION := -1.0      # -1 = curves against your movement (real spin); +1 = with it
const RICOCHET_BONUS := 0.05       # +5% ball speed per wall bounce (balls you hit last)
const RICOCHET_MAX_MULT := 1.3     # wall boosts stop at 130% of max rally speed
const SPLIT_ANGLE := PI / 2.0      # halves fly off at right angles to the ball's path
const SPLIT_MIN_ACROSS := 0.26     # …but keep >= 26% of their speed across the field (<= 75° from horizontal)
const MAX_BALLS := 6               # safety cap on balls in play
const TWIN_HEIGHT := 50.0          # Twin Paddle: half a normal paddle
const TWIN_X := 290.0              # distance of the twin's left edge from your goal
const MAGNET_ACCEL := 500.0        # Magnet: pull towards paddle centre, px/s²
const MAGNET_RANGE := 360.0        # …only within this distance of the paddle
const GHOST_TIME := 0.4            # Ghost Ball: seconds invisible to the opponent

# Actives (one slot; Space / Shift / gamepad A or RB).
const DASH_TIME := 0.25
const DASH_SPEED_MULT := 2.5
const DASH_COOLDOWN := 4.0
const PULSE_WINDOW := 0.2          # press within this many seconds of your hit (before or after)
const PULSE_COOLDOWN := 8.0
const PULSE_SPEED_MULT := 2.0      # the boosted return flies at double speed
const SPLIT_COOLDOWN := 12.0       # Split Shot: the longest cooldown of the Actives
const BARRIER_TIME := 0.8          # Barrier: a wall covers your goal this long
const BARRIER_COOLDOWN := 10.0
const STASIS_TIME := 0.6           # Stasis: every ball slows for this long
const STASIS_MULT := 0.4           # …to 40% speed
const STASIS_COOLDOWN := 10.0

# New upgrades (DESIGN.md "New upgrades", built Nov 25).
const WIDE_ANGLE_BONUS := 0.15     # hit-spot tilt +15% per stack
const WIDE_ANGLE_MAX := 0.05       # …and the steepest return +0.05 rad (~3°) per stack
const RALLY_PAY_HITS := 8          # Rally Pay: a point won after a rally this long…
const RALLY_PAY_COINS := 1         # …pays this many coins per stack
const SWEET_SPOT_BONUS := 0.10     # middle-third hits +10% faster per stack
const EDGE_MASTER_WINDOW := 0.03   # side-save window +0.03 s per stack
const DRAG_BONUS := 0.06           # the other side's returns -6% per stack
const INTEREST_PER := 5            # Interest: +1 coin per 5 held on entering a shop…
const INTEREST_MAX := 2            # …up to +2 per stack
const COMEBACK_HEIGHT := 0.25      # at the opponent's match point: paddle +25% taller…
const COMEBACK_SPEED := 0.15       # …and +15% faster
const JINX_BONUS := 0.10           # the other side's paddle -10% per stack
const BOUNTY_HUNTER_COINS := 3     # +3 coins for beating an Elite
const DECOY_TIME := 0.3            # Decoy: the opponent follows a fake ball this long

# Third batch (DESIGN.md "Third batch of upgrades", built Dec 1).
const RECOIL_TIME := 0.6           # Recoil: after your hit, your paddle is faster this long…
const RECOIL_BONUS := 0.15         # …by 15% per stack
const HOT_STREAK_BONUS := 0.04     # Hot Streak: returns +4% per stack per point won in a row…
const HOT_STREAK_MAX := 5          # …counting at most this many points (+20% per stack)
const INSURANCE_COINS := 1         # Insurance: +1 coin per stack for each point you concede
const ALLOWANCE_COINS := 2         # Allowance: +2 coins per stack when a floor starts
const TRACER_LENGTH := 900.0       # Tracer: longest the predicted path line is drawn, px
const STRETCH_BONUS := 0.06        # Stretch: paddle +6% per stack per hit this rally…
const STRETCH_MAX := 0.30          # …up to +30%
const OFF_SPEED_SLOW := 0.10       # Off-Speed: slow returns x(1 - 0.1 per stack)…
const OFF_SPEED_FAST := 0.15       # …fast ones x(1 + 0.15 per stack), alternating
const LATE_BREAK_BONUS := 0.10     # Late Break: your return +10% per stack once past mid-field
const AFTERSHOCK_BONUS := 0.30     # Aftershock: a Shield Wall / Barrier block sends it back +30% per stack
const FLAWLESS_COINS := 2          # Flawless: +2 coins per stack for a win without conceding
const SERVE_AIM := 0.6             # Serve Control: steepest aimed serve, radians (~34°)
const AFTERIMAGE_TIME := 0.8       # Afterimage: the copy of your paddle lasts this long
const SHRINK_RAY_BONUS := 0.04     # Shrink Ray: each of your hits shrinks theirs 4% per stack…
const SHRINK_RAY_MAX := 0.20       # …up to -20%, until the point ends
const BLINK_PX := 150.0            # Blink: teleport up to this far toward the incoming ball
const BLINK_COOLDOWN := 6.0
const REWIND_TIME := 0.5           # Rewind: every ball jumps back to where it was this long ago
const REWIND_COOLDOWN := 14.0

# One colour per upgrade type (DESIGN.md "Art, audio and feel").
const Settings := preload("res://settings.gd")

const COLOR_COMBO := Color(1.0, 0.85, 0.3)   # combo banner and the combo marks on upgrade cards

const TYPE_COLORS := {
	"Paddle": Color(0.2, 0.95, 1.0),       # cyan
	"Ball": Color(1.0, 0.95, 0.55),        # yellow
	"Economy": Color(0.45, 1.0, 0.5),      # green
	"Active": Color(1.0, 0.6, 0.2),        # orange
	"Survival": Color(0.7, 0.5, 1.0),      # violet
	"Rule-bender": Color(1.0, 0.3, 0.3),   # red
}

# Shop (between matches, opened from the run map).
const PRICES := {"Common": 4, "Uncommon": 6, "Rare": 9, "Legendary": 14}
const SHOP_SIZE := 3               # upgrades in stock per visit
const SHOP_REROLL_COST := 2

# How often each rarity is rolled, relative to each other.
const RARITY_WEIGHTS := {"Common": 60, "Uncommon": 28, "Rare": 10, "Legendary": 2}

const ALL := {
	"long_paddle": {name = "Long Paddle", type = "Paddle", rarity = "Common", desc = "Paddle 20% taller", max_stacks = 5},
	"quick_feet": {name = "Quick Feet", type = "Paddle", rarity = "Common", desc = "Paddle moves 20% faster", max_stacks = 5},
	"heavy_hit": {name = "Heavy Hit", type = "Ball", rarity = "Common", desc = "Your returns are 15% faster", max_stacks = 5},
	"lucky_coin": {name = "Lucky Coin", type = "Economy", rarity = "Common", desc = "+1 coin per point scored", max_stacks = 3},
	"curveball": {name = "Curveball", type = "Ball", rarity = "Uncommon", desc = "Moving while hitting puts side spin on the ball: it bends back against your movement", max_stacks = 3},
	"dash": {name = "Dash", type = "Active", rarity = "Uncommon", desc = "Short burst of paddle speed. Cooldown 4 s"},
	"pulse_shot": {name = "Pulse Shot", type = "Active", rarity = "Uncommon", desc = "Press within 0.2 s of hitting the ball: that return flies at double speed. Cooldown 8 s"},
	"shield_wall": {name = "Shield Wall", type = "Survival", rarity = "Uncommon", desc = "Blocks the first goal against you each match", max_stacks = 2},
	"ricochet": {name = "Ricochet", type = "Ball", rarity = "Uncommon", desc = "Your shots gain speed off the top and bottom walls", max_stacks = 3},
	"split_shot": {name = "Split Shot", type = "Active", rarity = "Rare", desc = "Splits every ball in play in two, flying off at right angles. Cooldown 12 s"},
	"twin_paddle": {name = "Twin Paddle", type = "Paddle", rarity = "Rare", desc = "A second small paddle guards mid-field", max_stacks = 1},
	"magnet": {name = "Magnet", type = "Paddle", rarity = "Rare", desc = "Paddle pulls the ball slightly toward its centre", max_stacks = 3},
	"ghost_ball": {name = "Ghost Ball", type = "Ball", rarity = "Rare", desc = "Your shots turn invisible to the opponent for a moment mid-flight", max_stacks = 1},
	"second_wind": {name = "Second Wind", type = "Survival", rarity = "Rare", desc = "Once per run, a lost match is replayed instead of ending the run", max_stacks = 1},
	"overtime": {name = "Overtime", type = "Rule-bender", rarity = "Legendary", desc = "You win matches at 2 points instead of 3", max_stacks = 1},
	"wide_angle": {name = "Wide Angle", type = "Paddle", rarity = "Common", desc = "Hits near your paddle's tips leave steeper", max_stacks = 3},
	"rally_pay": {name = "Rally Pay", type = "Economy", rarity = "Common", desc = "+1 coin for each point you win after a rally of 8+ hits", max_stacks = 3},
	"sweet_spot": {name = "Sweet Spot", type = "Ball", rarity = "Uncommon", desc = "Hits on the middle third of your paddle leave 10% faster", max_stacks = 3},
	"edge_master": {name = "Edge Master", type = "Paddle", rarity = "Uncommon", desc = "Edge saves are easier to pull off", max_stacks = 2},
	"drag": {name = "Drag", type = "Ball", rarity = "Uncommon", desc = "The opponent's returns are 6% slower", max_stacks = 3},
	"interest": {name = "Interest", type = "Economy", rarity = "Uncommon", desc = "Entering a shop pays +1 coin per 5 you hold (up to +2)", max_stacks = 3},
	"bargain": {name = "Bargain", type = "Economy", rarity = "Uncommon", desc = "Shop prices -1 (min 2); rerolls -1", max_stacks = 2},
	"barrier": {name = "Barrier", type = "Active", rarity = "Uncommon", desc = "A wall covers your goal for 0.8 s. Cooldown 10 s"},
	"comeback": {name = "Comeback", type = "Survival", rarity = "Uncommon", desc = "At the opponent's match point, your paddle is 25% taller and 15% faster", max_stacks = 1},
	"jinx": {name = "Jinx", type = "Rule-bender", rarity = "Rare", desc = "The opponent's paddle is 10% shorter", max_stacks = 2},
	"bounty_hunter": {name = "Bounty Hunter", type = "Economy", rarity = "Rare", desc = "Beating an Elite pays +3 coins", max_stacks = 1},
	"decoy": {name = "Decoy", type = "Ball", rarity = "Rare", desc = "After your hit, the opponent chases a fake ball for a moment", max_stacks = 1},
	"stasis": {name = "Stasis", type = "Active", rarity = "Rare", desc = "Every ball slows to 40% for 0.6 s. Cooldown 10 s"},
	"match_point": {name = "Match Point", type = "Rule-bender", rarity = "Legendary", desc = "Your first point each match counts double", max_stacks = 1},
	"recoil": {name = "Recoil", type = "Paddle", rarity = "Common", desc = "After your hit, your paddle is 15% faster for 0.6 s", max_stacks = 3},
	"hot_streak": {name = "Hot Streak", type = "Ball", rarity = "Common", desc = "Each point you win in a row makes your returns 4% faster; resets when you concede", max_stacks = 3},
	"insurance": {name = "Insurance", type = "Economy", rarity = "Common", desc = "+1 coin for each point you concede", max_stacks = 3},
	"allowance": {name = "Allowance", type = "Economy", rarity = "Common", desc = "+2 coins at the start of each floor", max_stacks = 3},
	"tracer": {name = "Tracer", type = "Survival", rarity = "Common", desc = "After each opponent hit, a line shows the ball's path up to its first bounce", max_stacks = 1},
	"stretch": {name = "Stretch", type = "Paddle", rarity = "Uncommon", desc = "Your paddle grows 6% with each of your hits this rally (max +30%)", max_stacks = 2},
	"off_speed": {name = "Off-Speed", type = "Ball", rarity = "Uncommon", desc = "Your returns alternate slow (x0.9) and fast (x1.15)", max_stacks = 2},
	"late_break": {name = "Late Break", type = "Ball", rarity = "Uncommon", desc = "Your returns speed up 10% after crossing mid-field", max_stacks = 3},
	"aftershock": {name = "Aftershock", type = "Survival", rarity = "Uncommon", desc = "When Shield Wall or Barrier blocks a goal, the ball flies back 30% faster", max_stacks = 2},
	"flawless": {name = "Flawless", type = "Economy", rarity = "Uncommon", desc = "Winning a match without conceding pays +2 coins", max_stacks = 2},
	"serve_control": {name = "Serve Control", type = "Rule-bender", rarity = "Uncommon", desc = "You serve every point; move while it launches to aim it", max_stacks = 1},
	"blink": {name = "Blink", type = "Active", rarity = "Uncommon", desc = "Teleport up to 150 px toward the incoming ball. Cooldown 6 s"},
	"afterimage": {name = "Afterimage", type = "Paddle", rarity = "Rare", desc = "After your hit, a faint copy of your paddle stays for 0.8 s and can return one ball", max_stacks = 1},
	"shrink_ray": {name = "Shrink Ray", type = "Rule-bender", rarity = "Rare", desc = "Each of your hits shrinks the opponent's paddle 4% until the point ends (max -20%)", max_stacks = 2},
	"rewind": {name = "Rewind", type = "Active", rarity = "Rare", desc = "Every ball jumps back to where it was 0.5 s ago. Cooldown 14 s"},
}

## Upgrades that can be offered. Later: some start locked (meta-progression).
const POOL := [
	"long_paddle", "quick_feet", "heavy_hit", "lucky_coin",
	"curveball", "dash", "pulse_shot", "shield_wall", "ricochet",
	"split_shot", "twin_paddle", "magnet", "ghost_ball", "second_wind",
	"overtime",
	"wide_angle", "rally_pay", "sweet_spot", "edge_master", "drag", "interest",
	"bargain", "barrier", "comeback", "jinx", "bounty_hunter", "decoy", "stasis",
	"match_point",
	"recoil", "hot_streak", "insurance", "allowance", "tracer", "stretch",
	"off_speed", "late_break", "aftershock", "flawless", "serve_control", "blink",
	"afterimage", "shrink_ray", "rewind",
]


## Upgrades that start locked, and the boss that unlocks each one for good
## (DESIGN.md "Meta-progression": unlock pool). Until then they're never
## offered in picks or the shop.
const UNLOCKED_BY := {
	"long_paddle": "gatekeeper",
	"split_shot": "juggler",
	"twin_paddle": "architect",
	"barrier": "fortress",
	"stasis": "conductor",
	"match_point": "champion",
	"afterimage": "hydra",
	"rewind": "collector",
}


## Pick up to `count` different upgrades, weighted by rarity. Skips upgrades
## at their stack cap and anything in `excluded` (e.g. the Active you hold).
## `rare_or_better` (the fork's Elite reward) offers Rare and Legendary
## upgrades first, filling any slots left over from the whole pool;
## `legendary` offers Legendaries first, then Rare-or-better.
static func roll_choices(count: int, owned: Dictionary, excluded: Array, rare_or_better := false,
		legendary := false) -> Array:
	var pool := POOL.filter(func(id): return not is_maxed(id, owned.get(id, 0)) and not excluded.has(id))
	if legendary:                  # The Rival's third defeat: Legendaries first
		var top := pool.filter(func(id): return ALL[id].rarity == "Legendary")
		var got := _weighted(count, top)
		return got + roll_choices(count - got.size(), owned, excluded + got, true)
	if rare_or_better:
		var rare := pool.filter(func(id): return ALL[id].rarity in ["Rare", "Legendary"])
		var picks := _weighted(count, rare)
		return picks + _weighted(count - picks.size(), pool.filter(func(id): return not picks.has(id)))
	return _weighted(count, pool)


static func _weighted(count: int, pool: Array) -> Array:
	pool = pool.duplicate()
	var picks := []
	while picks.size() < count and not pool.is_empty():
		var total := 0
		for id in pool:
			total += RARITY_WEIGHTS[ALL[id].rarity]
		var roll := randi() % total
		for id in pool:
			roll -= RARITY_WEIGHTS[ALL[id].rarity]
			if roll < 0:
				picks.append(id)
				pool.erase(id)
				break
	return picks


## -1 = no cap.
static func max_stacks(id: String) -> int:
	return ALL[id].get("max_stacks", -1)


static func is_maxed(id: String, stacks: int) -> bool:
	var cap := max_stacks(id)
	return cap >= 0 and stacks >= cap


## Combos (approved by Dave, Dec 3): a pair of upgrades that switches on a
## new rule once you own BOTH at their max stacks. Player only; a Saboteur
## switch-off of either half turns the combo off for that point.
const COMBOS := {
	"bank_shot": {name = "Bank Shot", a = "curveball", b = "ricochet",
			desc = "Your curved shots come off a wall bending twice as hard"},
	"bulwark": {name = "Bulwark", a = "shield_wall", b = "aftershock",
			desc = "Shield Wall gets one block back each time you win a point"},
	"pinpoint": {name = "Pinpoint", a = "edge_master", b = "wide_angle",
			desc = "Edge saves fly back 25% faster"},
	"smoke_and_mirrors": {name = "Smoke and Mirrors", a = "ghost_ball", b = "decoy",
			desc = "While your shot is invisible, the opponent chases the decoy"},
	"wither": {name = "Wither", a = "jinx", b = "shrink_ray",
			desc = "Shrink Ray lasts the whole match instead of resetting each point (max -35%)"},
	"momentum": {name = "Momentum", a = "stretch", b = "recoil",
			desc = "Stretch growth carries over when you win a point; only conceding resets it"},
	"knuckleball": {name = "Knuckleball", a = "off_speed", b = "late_break",
			desc = "Your slow returns speed up 40% after mid-field instead of 10%"},
	"compound_interest": {name = "Compound Interest", a = "interest", b = "bargain",
			desc = "Interest has no cap: +1 coin per 5 you hold, however many"},
	"double_vision": {name = "Double Vision", a = "twin_paddle", b = "afterimage",
			desc = "Your Twin Paddle leaves an afterimage after its hits too"},
	"last_stand": {name = "Last Stand", a = "comeback", b = "second_wind",
			desc = "A Second Wind replay starts 1-0 for you, with Comeback on all replay"},
	"locked_in": {name = "Locked In", a = "sweet_spot", b = "magnet",
			desc = "Every hit counts as a sweet-spot hit"},
	"heat_check": {name = "Heat Check", a = "hot_streak", b = "match_point",
			desc = "Hot Streak survives the first point you concede each match"},
}
const WITHER_MAX := 0.35            # Wither: Shrink Ray's cap while it lasts all match
const KNUCKLE_BONUS := 0.4          # Knuckleball: a slow return's late speed-up
const PINPOINT_BONUS := 0.25        # Pinpoint: edge saves this much faster


## Combo ids that `held` (id -> stacks) switches on: both halves at max.
## Combos the player has found in any game (save.data.combos_found); main.gd
## keeps it current. Upgrade cards mark the halves of found combos.
static var combos_found: Array = []


## Names of the found combos that `id` is half of (for the card marks).
static func known_combos_with(id: String) -> Array:
	var out := []
	for c in combos_found:
		if COMBOS.has(c) and (COMBOS[c].a == id or COMBOS[c].b == id):
			out.append(COMBOS[c].name)
	return out


static func combos_for(held: Dictionary) -> Array:
	var out := []
	for id in COMBOS:
		var c: Dictionary = COMBOS[id]
		if held.get(c.a, 0) >= ALL[c.a].max_stacks and held.get(c.b, 0) >= ALL[c.b].max_stacks:
			out.append(id)
	return out


## Inflation (loop twist): added to every shop price and reroll; main.gd
## keeps these current.
static var price_bump := 0
static var reroll_bump := 0


## Shop price; Bargain takes 1 coin off per stack (never below 2).
static func price(id: String, bargain := 0) -> int:
	return maxi(PRICES[ALL[id].rarity] - bargain, mini(2, PRICES[ALL[id].rarity])) + price_bump


## Paid reroll cost; Bargain takes 1 coin off per stack.
static func reroll_cost(bargain := 0) -> int:
	return maxi(SHOP_REROLL_COST - bargain, 0) + reroll_bump


## What an upgrade does (design info). With info HIDDEN there's no text:
## players find out by using it.
static func describe(id: String) -> String:
	return ALL[id].desc if Settings.full_info else ""


static func is_active(id: String) -> bool:
	return ALL[id].type == "Active"


## Full cooldown of an Active, in seconds.
static func cooldown(id: String) -> float:
	return {"dash": DASH_COOLDOWN, "pulse_shot": PULSE_COOLDOWN, "split_shot": SPLIT_COOLDOWN,
			"barrier": BARRIER_COOLDOWN, "stasis": STASIS_COOLDOWN, "blink": BLINK_COOLDOWN,
			"rewind": REWIND_COOLDOWN}[id]
