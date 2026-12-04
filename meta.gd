extends RefCounted
## Meta shop (DESIGN.md "Meta shop"): permanent, capped boosts bought with
## Sparks, a currency earned on every run, win or lose. The shop unlocks
## after your first cleared run (reaching heat 1, arcade loops); Sparks are
## earned (and saved) from the first game but stay hidden until then. Data only: main.gd applies the boosts and
## meta_shop.gd is the screen. Numbers are first guesses, to tune in playtests.

const UNLOCK_HEAT := 1             # reach this heat in a game to open the shop (was: win at heat 2)

# Sparks for a loop: per floor cleared, per boss beaten, for clearing the
# run, all x (1 + heat / 2) at the heat that loop was played at. Paid at
# each loop clear and at game over. Clearing heat 2 pays (8 + 16 + 5) x 2 = 58.
const SPARKS_PER_FLOOR := 1
const SPARKS_PER_BOSS := 2
const SPARKS_FOR_WIN := 5

const STAT_COSTS := [20, 40, 70, 110, 160]

## Each boost: name, what one level gives (`per`, shown with `fmt`), and the
## cost of each level (its size is the number of levels).
const BOOSTS := {
	"paddle_size": {name = "Paddle size", per = 0.03, fmt = "+%d%% paddle height", pct = true, costs = STAT_COSTS},
	"paddle_speed": {name = "Paddle speed", per = 0.03, fmt = "+%d%% paddle speed", pct = true, costs = STAT_COSTS},
	"return_speed": {name = "Return speed", per = 0.02, fmt = "+%d%% return speed", pct = true, costs = STAT_COSTS},
	"edge_window": {name = "Edge saves", per = 0.01, fmt = "+%.2f s edge-save window", costs = STAT_COSTS},
	"start_coins": {name = "Starting coins", per = 2, fmt = "+%d coins at the start of a run", costs = STAT_COSTS},
	"reroll": {name = "Extra rerolls", per = 1, fmt = "+%d free reroll%s per run", costs = [30, 60, 100]},
	"head_start": {name = "Head start", per = 1, fmt = "Start each run with a random Common upgrade", costs = [80]},
}
const ORDER := ["paddle_size", "paddle_speed", "return_speed", "edge_window", "start_coins", "reroll", "head_start"]


## Sparks earned by a run. `floors_cleared` = bosses beaten.
static func sparks_for_run(floors_cleared: int, won: bool, heat: int) -> int:
	var base := floors_cleared * (SPARKS_PER_FLOOR + SPARKS_PER_BOSS) + (SPARKS_FOR_WIN if won else 0)
	return floori(base * (1.0 + heat / 2.0))


static func max_level(id: String) -> int:
	return BOOSTS[id].costs.size()


## Sparks for the next level, or -1 when maxed.
static func next_cost(id: String, level: int) -> int:
	var costs: Array = BOOSTS[id].costs
	return costs[level] if level < costs.size() else -1


## The boost's total effect at `level` (0 = none).
static func value(id: String, level: int) -> float:
	return BOOSTS[id].per * level


## "+9% paddle height", "+2 free rerolls per run"…
static func describe(id: String, level: int) -> String:
	var def: Dictionary = BOOSTS[id]
	var v := value(id, level)
	match id:
		"head_start":
			return def.fmt
		"reroll":
			return def.fmt % [int(v), "" if int(v) == 1 else "s"]
		"edge_window":
			return def.fmt % v
	if def.get("pct", false):
		return def.fmt % roundi(v * 100.0)
	return def.fmt % int(v)
