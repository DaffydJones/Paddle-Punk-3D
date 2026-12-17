extends RefCounted
## Loop twists (DESIGN.md "Loop twists", approved by Dave Dec 9): each time
## you clear a loop you pick 1 of 3 (or skip). A twist lasts the rest of the
## game, only makes things harder, and adds MULT to the score multiplier.
## Names only on the cards, like upgrades; the effect shows in play.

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
	"double_trouble": {name = "Double Trouble", desc = "Two balls every serve; the first goal counts"},
	"overclock": {name = "Overclock", desc = "Serves start faster: 900 instead of 630"},
	"redline": {name = "Redline", desc = "Top ball speed 1,725 instead of 1,425"},
	"deuce": {name = "Deuce", desc = "Win every match by 2 points"},
	"long_game": {name = "Long Game", desc = "Matches go to 4 points"},
	"big_guns": {name = "Big Guns", desc = "Opponent paddles 15% wider"},
	"fast_hands": {name = "Fast Hands", desc = "Opponents move 15% faster"},
	"headwind": {name = "Headwind", desc = "Your returns 10% slower"},
	"cramped": {name = "Cramped", desc = "Your paddle 10% smaller"},
	"tax_man": {name = "Tax Man", desc = "Lose 1 coin per point conceded"},
	"bodyguard": {name = "Bodyguard", desc = "Bosses get 1 extra upgrade"},
	"wobble": {name = "Wobble", desc = "The ball weaves side to side"},
	"cold_start": {name = "Cold Start", desc = "Each match opens with a fast serve at you"},
	"lockdown": {name = "Lockdown", desc = "Your Active recharges 50% slower"},
}


## Up to OFFER random twists you don't hold yet.
static func roll(held: Array) -> Array:
	var pool := ALL.keys().filter(func(id): return not held.has(id))
	pool.shuffle()
	return pool.slice(0, OFFER)
