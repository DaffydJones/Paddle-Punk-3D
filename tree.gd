extends RefCounted
## The skill tree (DESIGN.md "Skill tree", 2.0, approved by Dave Dec 11).
## Every permanent upgrade, slot and combo is a node. A new save shows one
## node, Long Paddle; a node appears once its parent reaches `plevel` and its
## progress `gate` is met. Nodes you can't buy yet are never shown.
## Coins ("c") buy most levels; Sparks ("s") buy the biggest ones.
## Data and rules only: skill_tree.gd is the screen, main.gd applies the
## effects at the start of a game.

const Upgrades := preload("res://upgrades.gd")

const COLOR_COINS := Color(0.45, 1.0, 0.5)
const COLOR_SPARKS := Color(1.0, 0.85, 0.3)

## Kinds: basic (always on), technique (needs a technique slot), active (the
## Active slot), legend (the Legend slot), meta (economy, wheel, slots),
## combo (on when both halves are equipped at max level).
## Long Paddle, Quick Feet and Heavy Hit come in two nodes of 5 levels (Dave,
## Dec 12: uncluster the tree): part I near the root, part II deeper in its
## branch, later in progression. Same prices as the old 10-level nodes.
const BASIC_I := [[3, "c"], [5, "c"], [8, "c"], [12, "c"], [17, "c"]]
const BASIC_II := [[24, "c"], [33, "c"], [45, "c"], [60, "c"], [80, "c"]]
const SPLIT_BASICS := ["long_paddle", "quick_feet", "heavy_hit"]   # part II is "<id>_2"
const C3 := [[6, "c"], [14, "c"], [28, "c"]]
const C1 := [[10, "c"]]
const U3 := [[10, "c"], [22, "c"], [40, "c"]]
const U2 := [[10, "c"], [30, "c"]]
const U1 := [[15, "c"]]
const R1 := [[15, "s"]]
const R2 := [[15, "s"], [30, "s"]]
const R3 := [[15, "s"], [30, "s"], [50, "s"]]
const ACT := [[15, "c"], [15, "c"], [30, "c"], [50, "c"]]
const ACT_RARE := [[25, "s"], [30, "c"], [60, "c"], [90, "c"]]
const COMBO := [[20, "s"]]
const COMBO_BIG := [[30, "s"]]

# Effect sizes per level for the nodes that aren't in-match upgrades.
const LONG_PADDLE := 0.04          # paddle height
const QUICK_FEET := 0.04           # paddle speed
const HEAVY_HIT := 0.03            # return speed
const EDGE_MASTER := 0.01          # side-save window, s
const LUCKY_COIN := 0.10           # coins earned
const BARGAIN := 0.05              # off coin prices
const BOSS_HUNTER := 0.10          # Sparks from bosses
const ACTIVE_COOLDOWN := 0.10      # an Active's cooldown, per level past the first
const START_SLOTS := 2             # technique slots before any are bought

## Gates: "" none · "boss" beat any boss · "floor2" beat a floor 2 boss ·
## "loop" clear a loop · "heat2" / "heat3" reach that heat in one game ·
## "boss:<id>" beat that boss.
## `after`: also hidden until that node is at max level (the part II nodes).
const NODES := {
	# Paddle (open from the start)
	"long_paddle": {name = "Long Paddle", kind = "basic", parent = "", plevel = 0, gate = "", costs = BASIC_I, pos = Vector2i(0, 0)},
	"quick_feet": {name = "Quick Feet", kind = "basic", parent = "long_paddle", plevel = 1, gate = "", costs = BASIC_I, pos = Vector2i(-1, 0)},
	"wide_angle": {name = "Wide Angle", kind = "basic", parent = "long_paddle", plevel = 3, gate = "", costs = [[8, "c"], [18, "c"], [35, "c"]], pos = Vector2i(-1, -1)},
	"recoil": {name = "Recoil", kind = "technique", parent = "quick_feet", plevel = 1, gate = "", costs = C3, pos = Vector2i(-2, 0)},
	"edge_master": {name = "Edge Master", kind = "basic", parent = "quick_feet", plevel = 3, gate = "", costs = [[6, "c"], [12, "c"], [20, "c"], [32, "c"], [50, "c"]], pos = Vector2i(-2, 1)},
	"stretch": {name = "Stretch", kind = "technique", parent = "recoil", plevel = 1, gate = "", needs = "paddle_core", costs = U2, pos = Vector2i(-3, 0)},
	"tracer": {name = "Tracer", kind = "technique", parent = "edge_master", plevel = 1, gate = "", needs = "paddle_core", costs = C1, pos = Vector2i(-3, 1)},
	"quick_feet_2": {name = "Quick Feet II", kind = "basic", parent = "stretch", plevel = 1, gate = "", after = "quick_feet", costs = BASIC_II, pos = Vector2i(-4, -1)},
	"afterimage": {name = "Afterimage", kind = "technique", parent = "recoil", plevel = 3, gate = "boss:hydra", needs = "paddle_core", costs = R1, pos = Vector2i(-3, -1)},
	# Ball (open from the start)
	"heavy_hit": {name = "Heavy Hit", kind = "basic", parent = "long_paddle", plevel = 2, gate = "", costs = BASIC_I, pos = Vector2i(1, 0)},
	"curveball": {name = "Curveball", kind = "technique", parent = "heavy_hit", plevel = 1, gate = "", costs = U3, pos = Vector2i(2, 0)},
	"hot_streak": {name = "Hot Streak", kind = "technique", parent = "heavy_hit", plevel = 3, gate = "", costs = C3, pos = Vector2i(2, -1)},
	"sweet_spot": {name = "Sweet Spot", kind = "technique", parent = "heavy_hit", plevel = 1, gate = "", costs = U3, pos = Vector2i(2, 1)},
	"ricochet": {name = "Ricochet", kind = "technique", parent = "curveball", plevel = 1, gate = "", needs = "ball_core", costs = U3, pos = Vector2i(3, 0)},
	"off_speed": {name = "Off-Speed", kind = "technique", parent = "curveball", plevel = 1, gate = "", needs = "ball_core", costs = U2, pos = Vector2i(3, -1)},
	"magnet": {name = "Magnet", kind = "technique", parent = "sweet_spot", plevel = 2, gate = "floor2", needs = "ball_core", costs = R3, pos = Vector2i(3, 1)},
	"late_break": {name = "Late Break", kind = "technique", parent = "off_speed", plevel = 1, gate = "", needs = "ball_core", costs = U3, pos = Vector2i(4, -1)},
	"heavy_hit_2": {name = "Heavy Hit II", kind = "basic", parent = "late_break", plevel = 1, gate = "floor2", after = "heavy_hit", costs = BASIC_II, pos = Vector2i(5, -2)},
	# Economy and loadout (open from the start)
	"lucky_coin": {name = "Lucky Coin", kind = "meta", parent = "long_paddle", plevel = 1, gate = "", costs = [[10, "c"], [20, "c"], [35, "c"], [55, "c"], [80, "c"]], pos = Vector2i(0, -1)},
	"bargain": {name = "Bargain", kind = "meta", parent = "lucky_coin", plevel = 2, gate = "", costs = [[15, "c"], [35, "c"], [70, "c"]], pos = Vector2i(-1, -2)},
	"respin": {name = "Respin", kind = "meta", parent = "lucky_coin", plevel = 1, gate = "", costs = [[20, "c"], [50, "c"], [100, "c"]], pos = Vector2i(0, -2)},
	"slot_3": {name = "Technique slot 3", kind = "meta", parent = "lucky_coin", plevel = 1, gate = "boss", costs = [[20, "c"]], pos = Vector2i(1, -2)},
	"boss_hunter": {name = "Boss Hunter", kind = "meta", parent = "bargain", plevel = 1, gate = "boss", costs = [[10, "s"], [20, "s"], [35, "s"], [55, "s"], [80, "s"]], pos = Vector2i(-1, -3)},
	"nudge": {name = "Nudge", kind = "meta", parent = "respin", plevel = 1, gate = "", costs = [[60, "c"]], pos = Vector2i(0, -3)},
	"slot_4": {name = "Technique slot 4", kind = "meta", parent = "slot_3", plevel = 1, gate = "loop", costs = [[50, "c"]], pos = Vector2i(1, -3)},
	"slot_5": {name = "Technique slot 5", kind = "meta", parent = "slot_4", plevel = 1, gate = "heat2", costs = [[30, "s"]], pos = Vector2i(1, -4)},
	"slot_6": {name = "Technique slot 6", kind = "meta", parent = "slot_5", plevel = 1, gate = "heat3", costs = [[60, "s"]], pos = Vector2i(1, -5)},
	# Defense (gate: beat a boss)
	"shield_wall": {name = "Shield Wall", kind = "technique", parent = "long_paddle", plevel = 3, gate = "boss", costs = U2, pos = Vector2i(0, 1)},
	"aftershock": {name = "Aftershock", kind = "technique", parent = "shield_wall", plevel = 1, gate = "", needs = "guard_core", costs = U2, pos = Vector2i(0, 3)},
	"long_paddle_2": {name = "Long Paddle II", kind = "basic", parent = "aftershock", plevel = 1, gate = "loop", after = "long_paddle", costs = BASIC_II, pos = Vector2i(-1, 4)},
	"comeback": {name = "Comeback", kind = "technique", parent = "aftershock", plevel = 1, gate = "", needs = "guard_core", costs = U1, pos = Vector2i(0, 4)},
	# Actives (gate: beat a boss)
	"dash": {name = "Dash", kind = "active", parent = "quick_feet", plevel = 2, gate = "boss", costs = ACT, pos = Vector2i(-2, 2)},
	"pulse_shot": {name = "Pulse Shot", kind = "active", parent = "dash", plevel = 1, gate = "", needs = "active_core", costs = ACT, pos = Vector2i(-3, 3)},
	"blink": {name = "Blink", kind = "active", parent = "dash", plevel = 1, gate = "", needs = "active_core", costs = ACT, pos = Vector2i(-2, 3)},
	"split_shot": {name = "Split Shot", kind = "active", parent = "pulse_shot", plevel = 1, gate = "boss:juggler", costs = ACT_RARE, pos = Vector2i(-3, 4)},
	"barrier": {name = "Barrier", kind = "active", parent = "blink", plevel = 1, gate = "boss:fortress", costs = ACT, pos = Vector2i(-2, 4)},
	"stasis": {name = "Stasis", kind = "active", parent = "barrier", plevel = 1, gate = "boss:conductor", costs = ACT_RARE, pos = Vector2i(-2, 5)},
	"rewind": {name = "Rewind", kind = "active", parent = "stasis", plevel = 1, gate = "boss:collector", costs = ACT_RARE, pos = Vector2i(-3, 5)},
	# Tricks (gate: clear a loop)
	"drag": {name = "Drag", kind = "technique", parent = "serve_control", plevel = 1, gate = "loop", costs = U3, pos = Vector2i(2, 2)},
	"serve_control": {name = "Serve Control", kind = "technique", parent = "heavy_hit", plevel = 5, gate = "loop", costs = U1, pos = Vector2i(1, 2)},
	"jinx": {name = "Jinx", kind = "technique", parent = "drag", plevel = 1, gate = "", needs = "trick_core", costs = R2, pos = Vector2i(3, 2)},
	"shrink_ray": {name = "Shrink Ray", kind = "technique", parent = "jinx", plevel = 1, gate = "", costs = R2, pos = Vector2i(4, 2)},
	"ghost_ball": {name = "Ghost Ball", kind = "technique", parent = "serve_control", plevel = 1, gate = "", needs = "trick_core", costs = R1, pos = Vector2i(1, 3)},
	"decoy": {name = "Decoy", kind = "technique", parent = "ghost_ball", plevel = 1, gate = "", costs = R1, pos = Vector2i(1, 4)},
	# Legends (gate: reach heat 2; Sparks only)
	"legend_slot": {name = "Legend slot", kind = "meta", parent = "slot_3", plevel = 1, gate = "heat2", costs = [[20, "s"]], pos = Vector2i(2, -3)},
	"second_wind": {name = "Second Wind", kind = "legend", parent = "legend_slot", plevel = 1, gate = "", costs = [[50, "s"]], pos = Vector2i(3, -4)},
	"match_point": {name = "Match Point", kind = "legend", parent = "legend_slot", plevel = 1, gate = "boss:champion", costs = [[40, "s"]], pos = Vector2i(3, -3)},
	"twin_paddle": {name = "Twin Paddle", kind = "legend", parent = "legend_slot", plevel = 1, gate = "boss:architect", costs = [[60, "s"]], pos = Vector2i(3, -2)},
	"overtime": {name = "Overtime", kind = "legend", parent = "legend_slot", plevel = 1, gate = "heat3", costs = [[100, "s"]], pos = Vector2i(4, -3)},
	# Spark gates (Dave, Dec 11): bought once with Sparks, they open the
	# advanced half of a branch, so progress on the tree needs boss wins.
	"paddle_core": {name = "Paddle Core", kind = "gate", parent = "recoil", plevel = 1, gate = "", costs = [[10, "s"]], pos = Vector2i(-2, -1)},
	"ball_core": {name = "Ball Core", kind = "gate", parent = "hot_streak", plevel = 1, gate = "", costs = [[10, "s"]], pos = Vector2i(2, -2)},
	"guard_core": {name = "Guard Core", kind = "gate", parent = "shield_wall", plevel = 1, gate = "", costs = [[10, "s"]], pos = Vector2i(0, 2)},
	"active_core": {name = "Active Core", kind = "gate", parent = "dash", plevel = 1, gate = "", costs = [[15, "s"]], pos = Vector2i(-3, 2)},
	"trick_core": {name = "Trick Core", kind = "gate", parent = "serve_control", plevel = 1, gate = "", costs = [[20, "s"]], pos = Vector2i(2, 3)},
	# Combos: appear when both halves are at max level (Upgrades.COMBOS)
	"momentum": {name = "Momentum", kind = "combo", costs = COMBO, pos = Vector2i(-4, 0)},
	"pinpoint": {name = "Pinpoint", kind = "combo", costs = COMBO, pos = Vector2i(-1, 1)},
	"bank_shot": {name = "Bank Shot", kind = "combo", costs = COMBO, pos = Vector2i(4, 0)},
	"knuckleball": {name = "Knuckleball", kind = "combo", costs = COMBO, pos = Vector2i(5, -1)},
	"locked_in": {name = "Locked In", kind = "combo", costs = COMBO, pos = Vector2i(4, 1)},
	"bulwark": {name = "Bulwark", kind = "combo", costs = COMBO, pos = Vector2i(-1, 3)},
	"wither": {name = "Wither", kind = "combo", costs = COMBO, pos = Vector2i(5, 2)},
	"smoke_and_mirrors": {name = "Smoke and Mirrors", kind = "combo", costs = COMBO, pos = Vector2i(2, 4)},
	"last_stand": {name = "Last Stand", kind = "combo", costs = COMBO_BIG, pos = Vector2i(0, 5)},
	"double_vision": {name = "Double Vision", kind = "combo", costs = COMBO_BIG, pos = Vector2i(-2, -2)},
	"heat_check": {name = "Heat Check", kind = "combo", costs = COMBO_BIG, pos = Vector2i(4, -2)},
}

## Branch colours for the tree screen (by the node's first ancestor below the root).
const KIND_COLORS := {
	"basic": Color(0.2, 0.95, 1.0),
	"technique": Color(1.0, 0.95, 0.55),
	"active": Color(1.0, 0.6, 0.2),
	"legend": Color(1.0, 0.3, 0.3),
	"meta": Color(0.45, 1.0, 0.5),
	"combo": Color(1.0, 0.85, 0.3),
	"gate": Color(1.0, 0.95, 0.85),
}
const KIND_NAMES := {
	"basic": "Basic · always on", "technique": "Technique · needs a slot", "active": "Active · the Active slot",
	"legend": "Legendary · the Legend slot", "meta": "Economy and loadout", "combo": "Combo",
	"gate": "Spark gate · opens the rest of its branch",
}


static func max_level(id: String) -> int:
	return NODES[id].costs.size()


static func level(tree: Dictionary, id: String) -> int:
	return int(tree.get(id, 0))


static func is_maxed(tree: Dictionary, id: String) -> bool:
	return level(tree, id) >= max_level(id)


## [amount, "c" or "s"] for the next level (Bargain takes its share off coin
## prices, never below 1), or [] when maxed.
static func next_cost(tree: Dictionary, id: String) -> Array:
	var lv := level(tree, id)
	if lv >= max_level(id):
		return []
	var c: Array = NODES[id].costs[lv]
	if c[1] == "c" and id != "bargain":
		var off := BARGAIN * level(tree, "bargain")
		return [maxi(1, ceili(c[0] * (1.0 - off))), "c"]
	return [int(c[0]), c[1]]


## A split basic's total level: part I plus part II (0 to 10).
static func basic_level(tree: Dictionary, id: String) -> int:
	return level(tree, id) + level(tree, id + "_2")


## Saves from 2.0.0-2.0.1 (one 10-level node each, behind Overdrive past 5):
## levels past 5 move to part II and Overdrive's 15 Sparks come back.
## Returns the Sparks to refund.
static func split_old_basics(tree: Dictionary) -> int:
	for id in SPLIT_BASICS:
		var lv := level(tree, id)
		if lv > 5:
			tree[id] = 5
			tree[id + "_2"] = level(tree, id + "_2") + lv - 5
	if tree.has("overdrive"):
		tree.erase("overdrive")
		return 15
	return 0


## A combo's two halves.
static func halves(id: String) -> Array:
	var c: Dictionary = Upgrades.COMBOS[id]
	return [c.a, c.b]


## Is a progress gate met? `progress` = {bosses: ids ever beaten,
## best_heat: best heat reached in one game, best_floor: best floor whose
## boss was beaten}.
static func gate_met(gate: String, progress: Dictionary) -> bool:
	match gate:
		"":
			return true
		"boss":
			return not progress.get("bosses", []).is_empty()
		"floor2":
			return int(progress.get("best_floor", 0)) >= 2
		"loop":
			return int(progress.get("best_heat", 0)) >= 1
		"heat2":
			return int(progress.get("best_heat", 0)) >= 2
		"heat3":
			return int(progress.get("best_heat", 0)) >= 3
	if gate.begins_with("boss:"):
		return progress.get("bosses", []).has(gate.trim_prefix("boss:"))
	return false


## Shown on the tree: owned, or buyable now (parent at its level, gate met;
## for a combo, both halves maxed).
static func is_visible(tree: Dictionary, id: String, progress: Dictionary) -> bool:
	if level(tree, id) > 0:
		return true
	var n: Dictionary = NODES[id]
	if n.kind == "combo":
		return halves(id).all(func(h): return is_maxed(tree, h))
	if n.parent == "":
		return true
	if n.get("needs", "") != "" and level(tree, n.needs) == 0:
		return false               # behind a Spark gate
	if n.get("after", "") != "" and not is_maxed(tree, n.after):
		return false               # part II waits for part I at max
	return level(tree, n.parent) >= n.plevel and gate_met(n.gate, progress)


static func visible_ids(tree: Dictionary, progress: Dictionary) -> Array:
	return NODES.keys().filter(func(id): return is_visible(tree, id, progress))


## Technique slots owned (2 to start, up to 6).
static func technique_slots(tree: Dictionary) -> int:
	var n := START_SLOTS
	for id in ["slot_3", "slot_4", "slot_5", "slot_6"]:
		n += level(tree, id)
	return n


static func owned_of_kind(tree: Dictionary, kind: String) -> Array:
	return NODES.keys().filter(func(id): return NODES[id].kind == kind and level(tree, id) > 0)


## Keeps a loadout valid for the tree: only owned items, techniques within
## the slots, a Legendary only with the Legend slot.
static func clean_loadout(tree: Dictionary, loadout: Dictionary) -> Dictionary:
	var out := {active = str(loadout.get("active", "")), techniques = [], legend = str(loadout.get("legend", "")),
			paddle = str(loadout.get("paddle", "standard"))}
	if out.active != "" and (not NODES.has(out.active) or NODES[out.active].kind != "active" or level(tree, out.active) == 0):
		out.active = ""
	for id in loadout.get("techniques", []):
		if NODES.has(id) and NODES[id].kind == "technique" and level(tree, id) > 0 \
				and not out.techniques.has(id) and out.techniques.size() < technique_slots(tree):
			out.techniques.append(id)
	if out.legend != "" and (level(tree, "legend_slot") == 0 or not NODES.has(out.legend) \
			or NODES[out.legend].kind != "legend" or level(tree, out.legend) == 0):
		out.legend = ""
	return out


## An Active's cooldown multiplier at its tree level (level 1 = unlocked).
static func cooldown_mult(lv: int) -> float:
	return maxf(0.1, 1.0 - ACTIVE_COOLDOWN * maxi(lv - 1, 0))


## What a node does at level `lv`: short and precise, always shown (2.0.1,
## Dave: an incremental game needs real descriptions).
static func describe(id: String, lv: int) -> String:
	match id:
		"long_paddle":
			return "+%d%% paddle height" % roundi(LONG_PADDLE * lv * 100)
		"quick_feet":
			return "+%d%% paddle speed" % roundi(QUICK_FEET * lv * 100)
		"heavy_hit":
			return "+%d%% return speed" % roundi(HEAVY_HIT * lv * 100)
		"long_paddle_2":
			return "+%d%% more paddle height (on top of Long Paddle)" % roundi(LONG_PADDLE * lv * 100)
		"quick_feet_2":
			return "+%d%% more paddle speed (on top of Quick Feet)" % roundi(QUICK_FEET * lv * 100)
		"heavy_hit_2":
			return "+%d%% more return speed (on top of Heavy Hit)" % roundi(HEAVY_HIT * lv * 100)
		"edge_master":
			return "+%.2f s side-save window" % (EDGE_MASTER * lv)
		"wide_angle":
			return "+%d%% hit-spot tilt" % roundi(Upgrades.WIDE_ANGLE_BONUS * lv * 100)
		"lucky_coin":
			return "+%d%% coins" % roundi(LUCKY_COIN * lv * 100)
		"bargain":
			return "-%d%% coin prices" % roundi(BARGAIN * lv * 100)
		"boss_hunter":
			return "+%d%% Sparks from bosses" % roundi(BOSS_HUNTER * lv * 100)
		"respin":
			return "%d wheel respin%s a game" % [lv, "" if lv == 1 else "s"]
		"nudge":
			return "Move the stopped wheel one card, once a floor"
		"slot_3", "slot_4", "slot_5", "slot_6":
			return "One more technique slot"
		"legend_slot":
			return "Equip one Legendary"
		"paddle_core":
			return "Opens Stretch, Tracer, Afterimage and Quick Feet II"
		"ball_core":
			return "Opens Ricochet, Off-Speed, Late Break, Magnet and Heavy Hit II"
		"guard_core":
			return "Opens Aftershock, Comeback and Long Paddle II"
		"active_core":
			return "Opens every Active after Dash"
		"trick_core":
			return "Opens Jinx, Shrink Ray, Ghost Ball and Decoy"
	var U := Upgrades
	var n: Dictionary = NODES[id]
	if n.kind == "active":
		var cd: float = U.cooldown(id) * cooldown_mult(lv)
		var what: String = {
			"dash": "Burst of 2.5x paddle speed for 0.25 s",
			"pulse_shot": "Press within 0.2 s of a hit: that return flies 2x faster",
			"blink": "Teleport up to %d px toward the incoming ball" % roundi(U.BLINK_PX),
			"split_shot": "Every ball in play splits in two",
			"barrier": "A wall covers your goal for %.1f s" % U.BARRIER_TIME,
			"stasis": "Every ball slows to %d%% for %.1f s" % [roundi(U.STASIS_MULT * 100), U.STASIS_TIME],
			"rewind": "Every ball jumps back %.1f s in time" % U.REWIND_TIME,
		}.get(id, "")
		return "%s · cooldown %.1f s" % [what, cd]
	if n.kind == "combo":
		return Upgrades.COMBOS[id].desc
	# Techniques and Legendaries: the effect at this level (level = stacks).
	match id:
		"recoil":
			return "After your hit: paddle +%d%% speed for %.1f s" % [roundi(U.RECOIL_BONUS * lv * 100), U.RECOIL_TIME]
		"stretch":
			return "Paddle +%d%% per hit this rally (max +%d%%)" % [roundi(U.STRETCH_BONUS * lv * 100), roundi(U.STRETCH_MAX * 100)]
		"tracer":
			return "Shows the ball's path after each opponent hit"
		"afterimage":
			return "A copy of your paddle stays %.1f s after your hit and can return one ball" % U.AFTERIMAGE_TIME
		"curveball":
			return "Move as you hit to curve the ball (strength %d)" % lv
		"hot_streak":
			return "Returns +%d%% per point won in a row (max %d points)" % [roundi(U.HOT_STREAK_BONUS * lv * 100), U.HOT_STREAK_MAX]
		"sweet_spot":
			return "Middle-third hits +%d%% faster" % roundi(U.SWEET_SPOT_BONUS * lv * 100)
		"ricochet":
			return "Your shots +%d%% speed per wall bounce" % roundi(U.RICOCHET_BONUS * lv * 100)
		"off_speed":
			return "Your returns alternate x%.2f and x%.2f speed" % [1.0 - U.OFF_SPEED_SLOW * lv, 1.0 + U.OFF_SPEED_FAST * lv]
		"late_break":
			return "Your returns +%d%% speed past mid-field" % roundi(U.LATE_BREAK_BONUS * lv * 100)
		"magnet":
			return "The ball bends toward your paddle's centre (strength %d)" % lv
		"shield_wall":
			return "Blocks %d goal%s against you each match" % [lv, "" if lv == 1 else "s"]
		"aftershock":
			return "Blocked balls fly back +%d%% faster" % roundi(U.AFTERSHOCK_BONUS * lv * 100)
		"comeback":
			return "At their match point: paddle +%d%% taller, +%d%% faster" % [roundi(U.COMEBACK_HEIGHT * 100), roundi(U.COMEBACK_SPEED * 100)]
		"drag":
			return "Opponent's returns -%d%% speed" % roundi(U.DRAG_BONUS * lv * 100)
		"serve_control":
			return "You serve every point; move to aim it"
		"jinx":
			return "Opponent's paddle -%d%% height" % roundi(U.JINX_BONUS * lv * 100)
		"shrink_ray":
			return "Each hit shrinks their paddle %d%% this point (max -%d%%)" % [roundi(U.SHRINK_RAY_BONUS * lv * 100), roundi(U.SHRINK_RAY_MAX * 100)]
		"ghost_ball":
			return "Your shots vanish for the opponent for %.1f s" % U.GHOST_TIME
		"decoy":
			return "After your hit, the opponent chases a fake ball for %.1f s" % U.DECOY_TIME
		"second_wind":
			return "Once a game, a lost match is replayed"
		"match_point":
			return "Your first point each match counts double"
		"twin_paddle":
			return "A small second paddle guards mid-field"
		"overtime":
			return "You win matches at 2 points instead of 3"
	return Upgrades.ALL[id].desc if Upgrades.ALL.has(id) else ""
