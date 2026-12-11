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
const BASIC10 := [[3, "c"], [5, "c"], [8, "c"], [12, "c"], [17, "c"], [24, "c"], [33, "c"], [45, "c"], [60, "c"], [80, "c"]]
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
const NODES := {
	# Paddle (open from the start)
	"long_paddle": {name = "Long Paddle", kind = "basic", parent = "", plevel = 0, gate = "", costs = BASIC10, pos = Vector2i(6, 0)},
	"quick_feet": {name = "Quick Feet", kind = "basic", parent = "long_paddle", plevel = 1, gate = "", costs = BASIC10, pos = Vector2i(1, 1)},
	"wide_angle": {name = "Wide Angle", kind = "basic", parent = "long_paddle", plevel = 3, gate = "", costs = [[8, "c"], [18, "c"], [35, "c"]], pos = Vector2i(3, 1)},
	"recoil": {name = "Recoil", kind = "technique", parent = "quick_feet", plevel = 1, gate = "", costs = C3, pos = Vector2i(0, 2)},
	"edge_master": {name = "Edge Master", kind = "basic", parent = "quick_feet", plevel = 3, gate = "", costs = [[6, "c"], [12, "c"], [20, "c"], [32, "c"], [50, "c"]], pos = Vector2i(2, 2)},
	"stretch": {name = "Stretch", kind = "technique", parent = "recoil", plevel = 1, gate = "", costs = U2, pos = Vector2i(0, 3)},
	"tracer": {name = "Tracer", kind = "technique", parent = "edge_master", plevel = 1, gate = "", costs = C1, pos = Vector2i(2, 3)},
	"afterimage": {name = "Afterimage", kind = "technique", parent = "recoil", plevel = 3, gate = "boss:hydra", costs = R1, pos = Vector2i(1, 4)},
	# Ball (open from the start)
	"heavy_hit": {name = "Heavy Hit", kind = "basic", parent = "long_paddle", plevel = 2, gate = "", costs = BASIC10, pos = Vector2i(8, 1)},
	"curveball": {name = "Curveball", kind = "technique", parent = "heavy_hit", plevel = 1, gate = "", costs = U3, pos = Vector2i(7, 2)},
	"hot_streak": {name = "Hot Streak", kind = "technique", parent = "heavy_hit", plevel = 3, gate = "", costs = C3, pos = Vector2i(8, 2)},
	"sweet_spot": {name = "Sweet Spot", kind = "technique", parent = "heavy_hit", plevel = 1, gate = "", costs = U3, pos = Vector2i(9, 2)},
	"ricochet": {name = "Ricochet", kind = "technique", parent = "curveball", plevel = 1, gate = "", costs = U3, pos = Vector2i(7, 3)},
	"off_speed": {name = "Off-Speed", kind = "technique", parent = "curveball", plevel = 1, gate = "", costs = U2, pos = Vector2i(8, 3)},
	"magnet": {name = "Magnet", kind = "technique", parent = "sweet_spot", plevel = 2, gate = "floor2", costs = R3, pos = Vector2i(9, 3)},
	"late_break": {name = "Late Break", kind = "technique", parent = "off_speed", plevel = 1, gate = "", costs = U3, pos = Vector2i(8, 4)},
	# Economy and loadout (open from the start)
	"lucky_coin": {name = "Lucky Coin", kind = "meta", parent = "long_paddle", plevel = 1, gate = "", costs = [[10, "c"], [20, "c"], [35, "c"], [55, "c"], [80, "c"]], pos = Vector2i(11, 1)},
	"bargain": {name = "Bargain", kind = "meta", parent = "lucky_coin", plevel = 2, gate = "", costs = [[15, "c"], [35, "c"], [70, "c"]], pos = Vector2i(10, 2)},
	"respin": {name = "Respin", kind = "meta", parent = "lucky_coin", plevel = 1, gate = "", costs = [[20, "c"], [50, "c"], [100, "c"]], pos = Vector2i(11, 2)},
	"slot_3": {name = "Technique slot 3", kind = "meta", parent = "lucky_coin", plevel = 1, gate = "boss", costs = [[20, "c"]], pos = Vector2i(12, 2)},
	"boss_hunter": {name = "Boss Hunter", kind = "meta", parent = "lucky_coin", plevel = 3, gate = "boss", costs = [[10, "s"], [20, "s"], [35, "s"], [55, "s"], [80, "s"]], pos = Vector2i(10, 3)},
	"nudge": {name = "Nudge", kind = "meta", parent = "respin", plevel = 1, gate = "", costs = [[60, "c"]], pos = Vector2i(11, 3)},
	"slot_4": {name = "Technique slot 4", kind = "meta", parent = "slot_3", plevel = 1, gate = "loop", costs = [[50, "c"]], pos = Vector2i(12, 3)},
	"slot_5": {name = "Technique slot 5", kind = "meta", parent = "slot_4", plevel = 1, gate = "heat2", costs = [[30, "s"]], pos = Vector2i(12, 4)},
	"slot_6": {name = "Technique slot 6", kind = "meta", parent = "slot_5", plevel = 1, gate = "heat3", costs = [[60, "s"]], pos = Vector2i(12, 5)},
	# Defense (gate: beat a boss)
	"shield_wall": {name = "Shield Wall", kind = "technique", parent = "long_paddle", plevel = 3, gate = "boss", costs = U2, pos = Vector2i(5, 1)},
	"aftershock": {name = "Aftershock", kind = "technique", parent = "shield_wall", plevel = 1, gate = "", costs = U2, pos = Vector2i(5, 2)},
	"comeback": {name = "Comeback", kind = "technique", parent = "shield_wall", plevel = 1, gate = "", costs = U1, pos = Vector2i(5, 3)},
	# Actives (gate: beat a boss)
	"dash": {name = "Dash", kind = "active", parent = "quick_feet", plevel = 2, gate = "boss", costs = ACT, pos = Vector2i(2, 5)},
	"pulse_shot": {name = "Pulse Shot", kind = "active", parent = "dash", plevel = 1, gate = "", costs = ACT, pos = Vector2i(1, 6)},
	"blink": {name = "Blink", kind = "active", parent = "dash", plevel = 1, gate = "", costs = ACT, pos = Vector2i(3, 6)},
	"split_shot": {name = "Split Shot", kind = "active", parent = "pulse_shot", plevel = 1, gate = "boss:juggler", costs = ACT_RARE, pos = Vector2i(1, 7)},
	"barrier": {name = "Barrier", kind = "active", parent = "blink", plevel = 1, gate = "boss:fortress", costs = ACT, pos = Vector2i(3, 7)},
	"stasis": {name = "Stasis", kind = "active", parent = "barrier", plevel = 1, gate = "boss:conductor", costs = ACT_RARE, pos = Vector2i(3, 8)},
	"rewind": {name = "Rewind", kind = "active", parent = "stasis", plevel = 1, gate = "boss:collector", costs = ACT_RARE, pos = Vector2i(2, 9)},
	# Tricks (gate: clear a loop)
	"drag": {name = "Drag", kind = "technique", parent = "heavy_hit", plevel = 5, gate = "loop", costs = U3, pos = Vector2i(7, 5)},
	"serve_control": {name = "Serve Control", kind = "technique", parent = "heavy_hit", plevel = 5, gate = "loop", costs = U1, pos = Vector2i(9, 5)},
	"jinx": {name = "Jinx", kind = "technique", parent = "drag", plevel = 1, gate = "", costs = R2, pos = Vector2i(7, 6)},
	"shrink_ray": {name = "Shrink Ray", kind = "technique", parent = "jinx", plevel = 1, gate = "", costs = R2, pos = Vector2i(7, 7)},
	"ghost_ball": {name = "Ghost Ball", kind = "technique", parent = "serve_control", plevel = 1, gate = "", costs = R1, pos = Vector2i(9, 6)},
	"decoy": {name = "Decoy", kind = "technique", parent = "ghost_ball", plevel = 1, gate = "", costs = R1, pos = Vector2i(9, 7)},
	# Legends (gate: reach heat 2; Sparks only)
	"legend_slot": {name = "Legend slot", kind = "meta", parent = "slot_3", plevel = 1, gate = "heat2", costs = [[20, "s"]], pos = Vector2i(11, 5)},
	"second_wind": {name = "Second Wind", kind = "legend", parent = "legend_slot", plevel = 1, gate = "", costs = [[50, "s"]], pos = Vector2i(10, 6)},
	"match_point": {name = "Match Point", kind = "legend", parent = "legend_slot", plevel = 1, gate = "boss:champion", costs = [[40, "s"]], pos = Vector2i(11, 6)},
	"twin_paddle": {name = "Twin Paddle", kind = "legend", parent = "legend_slot", plevel = 1, gate = "boss:architect", costs = [[60, "s"]], pos = Vector2i(12, 6)},
	"overtime": {name = "Overtime", kind = "legend", parent = "legend_slot", plevel = 1, gate = "heat3", costs = [[100, "s"]], pos = Vector2i(11, 7)},
	# Combos: appear when both halves are at max level (Upgrades.COMBOS)
	"momentum": {name = "Momentum", kind = "combo", costs = COMBO, pos = Vector2i(0, 5)},
	"pinpoint": {name = "Pinpoint", kind = "combo", costs = COMBO, pos = Vector2i(3, 3)},
	"bank_shot": {name = "Bank Shot", kind = "combo", costs = COMBO, pos = Vector2i(6, 4)},
	"knuckleball": {name = "Knuckleball", kind = "combo", costs = COMBO, pos = Vector2i(7, 4)},
	"locked_in": {name = "Locked In", kind = "combo", costs = COMBO, pos = Vector2i(9, 4)},
	"bulwark": {name = "Bulwark", kind = "combo", costs = COMBO, pos = Vector2i(4, 2)},
	"wither": {name = "Wither", kind = "combo", costs = COMBO, pos = Vector2i(7, 8)},
	"smoke_and_mirrors": {name = "Smoke and Mirrors", kind = "combo", costs = COMBO, pos = Vector2i(9, 8)},
	"last_stand": {name = "Last Stand", kind = "combo", costs = COMBO_BIG, pos = Vector2i(5, 6)},
	"double_vision": {name = "Double Vision", kind = "combo", costs = COMBO_BIG, pos = Vector2i(12, 7)},
	"heat_check": {name = "Heat Check", kind = "combo", costs = COMBO_BIG, pos = Vector2i(10, 7)},
}

## Branch colours for the tree screen (by the node's first ancestor below the root).
const KIND_COLORS := {
	"basic": Color(0.2, 0.95, 1.0),
	"technique": Color(1.0, 0.95, 0.55),
	"active": Color(1.0, 0.6, 0.2),
	"legend": Color(1.0, 0.3, 0.3),
	"meta": Color(0.45, 1.0, 0.5),
	"combo": Color(1.0, 0.85, 0.3),
}
const KIND_NAMES := {
	"basic": "Basic · always on", "technique": "Technique · needs a slot", "active": "Active · the Active slot",
	"legend": "Legendary · the Legend slot", "meta": "Economy and loadout", "combo": "Combo",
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


## What a node does at level `lv` (stat nodes always say; upgrades follow
## the design-info setting like everywhere else).
static func describe(id: String, lv: int) -> String:
	match id:
		"long_paddle":
			return "+%d%% paddle height" % roundi(LONG_PADDLE * lv * 100)
		"quick_feet":
			return "+%d%% paddle speed" % roundi(QUICK_FEET * lv * 100)
		"heavy_hit":
			return "+%d%% return speed" % roundi(HEAVY_HIT * lv * 100)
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
	var n: Dictionary = NODES[id]
	if n.kind == "active" and lv > 1:
		return "Cooldown -%d%%" % roundi(ACTIVE_COOLDOWN * (lv - 1) * 100)
	if n.kind == "combo":
		return Upgrades.COMBOS[id].desc if Upgrades.Settings.full_info else ""
	return Upgrades.describe(id)
