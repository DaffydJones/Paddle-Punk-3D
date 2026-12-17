extends RefCounted
## Loop twists (DESIGN.md "Loop twists", approved by Dave Dec 9): each time
## you clear a loop you pick 1 of 3 (or skip). A twist lasts the rest of the
## game, only makes things harder, and adds MULT to the score multiplier.
## Each card shows the name and its one-line `desc` (Dave, Dec 17); the 3D
## view words the few that depend on which way the paddles face (DESC_3D).

const Settings := preload("res://settings.gd")

const MULT := 0.5                  # score multiplier per twist held
const OFFER := 3                   # twists offered per loop clear
const COLOR := Color(1.0, 0.35, 0.35)

const OVERCLOCK_SPEED := 900.0     # Overclock: serve speed (normal 630)
const REDLINE_MAX := 1725.0        # Redline: rally speed cap (normal 1,425)
const BIG_GUNS := 0.15             # opponent paddles taller
const FAST_HANDS := 0.15           # opponent paddles faster
const HEADWIND := 0.1              # your returns slower
const CRAMPED := 0.1               # your paddle shorter
const TAX_MAN_COINS := 1           # coins lost per point conceded
const WOBBLE_SPEED := 40.0         # px/s of up-and-down drift at the peak
const WOBBLE_RATE := 7.0           # rad/s
const COLD_START_SPEED := 1050.0   # Cold Start: the first serve of a match, at you
const LOCKDOWN := 1.5              # Active cooldowns this much longer

const ALL := {
	"double_trouble": {name = "Double Trouble", desc = "Two balls per serve; the first goal counts"},
	"overclock": {name = "Overclock", desc = "Serves start at 900 px/s instead of 630"},
	"redline": {name = "Redline", desc = "The rally speed cap rises from 1,425 to 1,725"},
	"deuce": {name = "Deuce", desc = "Matches must be won by 2 points"},
	"long_game": {name = "Long Game", desc = "Matches are first to 4 (Overtime makes it 3)"},
	"big_guns": {name = "Big Guns", desc = "Opponent paddles are 15% taller"},
	"fast_hands": {name = "Fast Hands", desc = "Opponent paddles move 15% faster"},
	"headwind": {name = "Headwind", desc = "Your returns are 10% slower"},
	"cramped": {name = "Cramped", desc = "Your paddle is 10% shorter"},
	"tax_man": {name = "Tax Man", desc = "Each point you concede costs 1 coin"},
	"bodyguard": {name = "Bodyguard", desc = "Bosses get one extra upgrade"},
	"wobble": {name = "Wobble", desc = "The ball drifts up and down as it flies"},
	"cold_start": {name = "Cold Start", desc = "Each match opens with a fast serve at you"},
	"lockdown": {name = "Lockdown", desc = "Your Active's cooldown is 50% longer"},
}

## 3D: the paddles run across the screen, so "taller" / "up and down" become
## "wider" / "side to side". Classic Mode uses ALL's desc, as in the 2D game.
const DESC_3D := {
	"big_guns": "Opponent paddles are 15% wider",
	"cramped": "Your paddle is 10% narrower",
	"wobble": "The ball drifts side to side as it flies",
}


## A twist's one-line description for the current view.
static func describe(id: String) -> String:
	if not Settings.classic and DESC_3D.has(id):
		return DESC_3D[id]
	return ALL[id].desc


## Up to OFFER random twists you don't hold yet.
static func roll(held: Array) -> Array:
	var pool := ALL.keys().filter(func(id): return not held.has(id))
	pool.shuffle()
	return pool.slice(0, OFFER)
