extends RefCounted
## Upgrade definitions (see DESIGN.md "Upgrades"). Data only — the effects
## are applied where they matter in main.gd, by asking how many stacks of an
## upgrade the player owns. Upgrades stack: each extra copy adds the bonus again.

# Effect sizes, per stack.
const LONG_PADDLE_BONUS := 0.25    # +25% paddle height
const QUICK_FEET_BONUS := 0.20     # +20% paddle speed
const HEAVY_HIT_BONUS := 0.15      # your returns +15% faster
const LUCKY_COIN_BONUS := 1        # +1 coin per point you score

# One colour per upgrade type (DESIGN.md "Art, audio and feel").
const TYPE_COLORS := {
	"Paddle": Color(0.2, 0.95, 1.0),       # cyan
	"Ball": Color(1.0, 0.95, 0.55),        # yellow
	"Economy": Color(0.45, 1.0, 0.5),      # green
	"Active": Color(1.0, 0.6, 0.2),        # orange
	"Survival": Color(0.7, 0.5, 1.0),      # violet
	"Rule-bender": Color(1.0, 0.3, 0.3),   # red
}

const ALL := {
	"long_paddle": {name = "Long Paddle", type = "Paddle", rarity = "Common", desc = "Paddle 25% taller"},
	"quick_feet": {name = "Quick Feet", type = "Paddle", rarity = "Common", desc = "Paddle moves 20% faster"},
	"heavy_hit": {name = "Heavy Hit", type = "Ball", rarity = "Common", desc = "Your returns are 15% faster"},
	"lucky_coin": {name = "Lucky Coin", type = "Economy", rarity = "Common", desc = "+1 coin per point scored"},
}

## Upgrades that can currently be offered. Milestone 4 = the 4 Commons.
const POOL := ["long_paddle", "quick_feet", "heavy_hit", "lucky_coin"]


## Pick `count` different upgrades at random from the pool.
static func roll_choices(count: int) -> Array:
	var pool := POOL.duplicate()
	pool.shuffle()
	return pool.slice(0, mini(count, pool.size()))
