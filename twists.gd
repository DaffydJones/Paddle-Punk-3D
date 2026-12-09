extends RefCounted
## Loop twists (DESIGN.md "Loop twists", approved by Dave Dec 9): each time
## you clear a loop you pick 1 of 3 (or skip). A twist lasts the rest of the
## game, only makes things harder, and adds MULT to the score multiplier.
## Names only on the cards, like upgrades; the effect shows in play.

const MULT := 0.5                  # score multiplier per twist held
const OFFER := 3                   # twists offered per loop clear
const COLOR := Color(1.0, 0.35, 0.35)

const OVERCLOCK_SPEED := 600.0     # Overclock: serve speed (normal 420)
const REDLINE_MAX := 1150.0        # Redline: rally speed cap (normal 950)
const BIG_GUNS := 0.15             # opponent paddles taller
const FAST_HANDS := 0.15           # opponent paddles faster
const HEADWIND := 0.1              # your returns slower
const CRAMPED := 0.1               # your paddle shorter
const INFLATION_PRICE := 2         # shop prices up
const INFLATION_REROLL := 1        # shop rerolls up
const TAX_MAN_COINS := 1           # coins lost per point conceded
const WOBBLE_SPEED := 40.0         # px/s of up-and-down drift at the peak
const WOBBLE_RATE := 7.0           # rad/s
const COLD_START_SPEED := 700.0    # Cold Start: the first serve of a match, at you
const LOCKDOWN := 1.5              # Active cooldowns this much longer

const ALL := {
	"double_trouble": {name = "Double Trouble", desc = "Every serve launches two balls; the first one in scores"},
	"overclock": {name = "Overclock", desc = "Balls start each point at 600 px/s instead of 420"},
	"redline": {name = "Redline", desc = "The rally speed cap rises from 950 to 1,150"},
	"deuce": {name = "Deuce", desc = "Matches must be won by 2 points"},
	"long_game": {name = "Long Game", desc = "Matches are first to 4 (Overtime makes it 3)"},
	"big_guns": {name = "Big Guns", desc = "Opponent paddles are 15% taller"},
	"fast_hands": {name = "Fast Hands", desc = "Opponent paddles move 15% faster"},
	"headwind": {name = "Headwind", desc = "Your returns are 10% slower"},
	"cramped": {name = "Cramped", desc = "Your paddle is 10% shorter"},
	"inflation": {name = "Inflation", desc = "Shop prices +2, rerolls +1"},
	"tax_man": {name = "Tax Man", desc = "Each point you concede costs 1 coin"},
	"bodyguard": {name = "Bodyguard", desc = "Every boss gets one extra upgrade"},
	"wobble": {name = "Wobble", desc = "The ball's path wobbles gently up and down"},
	"cold_start": {name = "Cold Start", desc = "The first serve of every match comes at you, fast"},
	"lockdown": {name = "Lockdown", desc = "Your Active's cooldown is 50% longer"},
}


## Up to OFFER random twists you don't hold yet.
static func roll(held: Array) -> Array:
	var pool := ALL.keys().filter(func(id): return not held.has(id))
	pool.shuffle()
	return pool.slice(0, OFFER)
