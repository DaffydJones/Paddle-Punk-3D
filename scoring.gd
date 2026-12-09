extends RefCounted
## Arcade score (DESIGN.md "Arcade loops", Dec 4): one life is one game, and
## the score is what you chase. Every score event is its base value times
## the multiplier: (1 + heat) plus a streak bonus for points won in a row.
## Coins are separate and unchanged. Numbers are first guesses, to tune.

const POINT := 100                 # each point you score
const MARGIN := 100                # a won match: per point of margin (3-0 = 300)
const FLAWLESS := 200              # a won match where you conceded nothing
const ELITE := 300                 # an Elite beaten (the fork's, or floors 5-8)
const BOSS := 1000                 # a boss beaten
const LOOP := 5000                 # the final boss beaten: the run is cleared, heat +1

const STREAK_STEP := 0.1           # multiplier per point won in a row…
const STREAK_MAX := 10             # …counting at most this many points (+1.0)
const HIGH_SCORES_MAX := 10        # entries kept per high-score table


## The score multiplier at `heat` with `streak` points won in a row, plus
## `extra` (loop twists add 0.5 each).
static func multiplier(heat: int, streak: int, extra := 0.0) -> float:
	return 1.0 + heat + STREAK_STEP * mini(streak, STREAK_MAX) + extra


## `base` scored at this multiplier, rounded.
static func points(base: int, heat: int, streak: int, extra := 0.0) -> int:
	return roundi(base * multiplier(heat, streak, extra))


## "1,234,567"
static func format(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out
