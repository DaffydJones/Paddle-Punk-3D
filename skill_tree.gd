extends CanvasLayer
## The skill tree screen (2.0, approved by Dave Dec 11), opened from the
## title or the pre-game screen. Two tabs:
## - Upgrades: the tree itself. Only nodes you can buy or own are shown;
##   buying a level can reveal new ones. Press a node to buy its next level.
## - Loadout: what the next game starts with: the Active, the techniques
##   (one per slot), the Legendary (with the Legend slot) and the paddle.
## Data and rules live in tree.gd; this is the screen.

signal bought(id: String)
signal denied
signal closed

const TreeData := preload("res://tree.gd")
const Upgrades := preload("res://upgrades.gd")
const Paddles := preload("res://paddles.gd")
const UI := preload("res://ui_style.gd")

const CELL := Vector2(160, 66)     # grid step of the tree canvas
const NODE_SIZE := Vector2(150, 50)
const MARGIN := Vector2(16, 12)
const COLOR_NEW := Color(1.0, 0.45, 0.85)

var save                           # save_data.gd
var _tab := "upgrades"
var _body: Control                 # the current tab's content, rebuilt on each change
var _detail: Label
var _bank: Label
var _tab_buttons := {}
var _node_buttons := {}            # id -> Button
var _canvas: Control
var _scroll: ScrollContainer
var _focus_id := ""
var _new_ids: Array = []           # shown for the first time this visit


func setup(save_data) -> void:
	save = save_data


func _ready() -> void:
	layer = 20
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.94)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 24
	root.offset_right = -24
	root.offset_top = 16
	root.offset_bottom = -16
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	root.add_child(top)
	var title := UI.neon_label("SKILL TREE", 30, TreeData.COLOR_SPARKS, 6, false)
	top.add_child(title)
	for t in [["upgrades", "Upgrades"], ["loadout", "Loadout"]]:
		var b := UI.menu_button(t[1], UI.COLOR_TEXT, Vector2(150, 40), 18)
		b.pressed.connect(_set_tab.bind(t[0]))
		top.add_child(b)
		_tab_buttons[t[0]] = b
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	_bank = UI.label("", 20, TreeData.COLOR_SPARKS)
	top.add_child(_bank)
	var back := UI.menu_button("Back", UI.COLOR_DIM, Vector2(110, 40), 18)
	back.pressed.connect(_close)
	top.add_child(back)

	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_body)

	_detail = UI.label("", 17, UI.COLOR_TEXT, true)
	_detail.custom_minimum_size = Vector2(0, 52)
	root.add_child(_detail)

	_new_ids = TreeData.visible_ids(save.data.tree, save.progress()).filter(
			func(id): return not save.data.tree_seen.has(id))
	_set_tab("upgrades")


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	_mark_seen()
	save.data.loadout = TreeData.clean_loadout(save.data.tree, save.data.loadout)
	closed.emit()
	queue_free()


func _mark_seen() -> void:
	for id in TreeData.visible_ids(save.data.tree, save.progress()):
		if not save.data.tree_seen.has(id):
			save.data.tree_seen.append(id)


func _set_tab(tab: String) -> void:
	_tab = tab
	for k in _tab_buttons:
		UI.style_button(_tab_buttons[k], TreeData.COLOR_SPARKS if k == tab else UI.COLOR_DIM)
	_rebuild()


func _rebuild() -> void:
	for c in _body.get_children():
		c.queue_free()
	_node_buttons.clear()
	_update_bank()
	if _tab == "upgrades":
		_build_tree()
	else:
		_build_loadout()


func _update_bank() -> void:
	_bank.text = "%d coins  ·  %d Sparks" % [int(save.data.coins), int(save.data.sparks)]


# --- Upgrades tab ---

func _build_tree() -> void:
	var progress: Dictionary = save.progress()
	var ids := TreeData.visible_ids(save.data.tree, progress)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	_body.add_child(_scroll)
	_canvas = Control.new()
	var max_cell := Vector2i(0, 0)
	for id in ids:
		max_cell.x = maxi(max_cell.x, TreeData.NODES[id].pos.x)
		max_cell.y = maxi(max_cell.y, TreeData.NODES[id].pos.y)
	_canvas.custom_minimum_size = MARGIN * 2 + Vector2(max_cell.x + 1, max_cell.y + 1) * CELL
	_canvas.draw.connect(_draw_lines.bind(_canvas, ids))
	_scroll.add_child(_canvas)

	for id in ids:
		var b := _node_button(id)
		b.position = _cell_pos(id)
		_canvas.add_child(b)
		_node_buttons[id] = b
	var first := _focus_id if _node_buttons.has(_focus_id) else "long_paddle"
	if _node_buttons.has(first):
		_node_buttons[first].grab_focus.call_deferred()
	_show_detail(first)


func _cell_pos(id: String) -> Vector2:
	var p: Vector2i = TreeData.NODES[id].pos
	return MARGIN + Vector2(p) * CELL + (CELL - NODE_SIZE) / 2


func _centre(id: String) -> Vector2:
	return _cell_pos(id) + NODE_SIZE / 2


func _draw_lines(canvas: Control, ids: Array) -> void:
	for id in ids:
		var n: Dictionary = TreeData.NODES[id]
		var parents: Array = TreeData.halves(id) if n.kind == "combo" else ([n.parent] if n.parent != "" else [])
		for p in parents:
			if not ids.has(p):
				continue
			var owned := TreeData.level(save.data.tree, id) > 0
			var col: Color = TreeData.KIND_COLORS[n.kind]
			canvas.draw_line(_centre(p), _centre(id), Color(col, 0.7 if owned else 0.25), 2.0 if owned else 1.5, true)


func _node_button(id: String) -> Button:
	var n: Dictionary = TreeData.NODES[id]
	var lv := TreeData.level(save.data.tree, id)
	var col: Color = TreeData.KIND_COLORS[n.kind]
	var b := Button.new()
	b.custom_minimum_size = NODE_SIZE
	b.size = NODE_SIZE
	b.focus_mode = Control.FOCUS_ALL
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 13)
	var maxed := TreeData.is_maxed(save.data.tree, id)
	b.text = "%s\n%s%s" % [n.name, "MAX" if maxed else "%d/%d" % [lv, TreeData.max_level(id)],
			"  ·  NEW" if _new_ids.has(id) else ""]
	var text_col := col if lv > 0 else Color(col, 0.6)
	for st in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(st, text_col)
	b.add_theme_stylebox_override("normal", UI.card_style(col if lv > 0 else Color(col, 0.45), 2, 0.18 if maxed else 0.0))
	b.add_theme_stylebox_override("hover", UI.card_style(col, 3, 0.12))
	b.add_theme_stylebox_override("focus", UI.card_style(col, 3, 0.12))
	b.add_theme_stylebox_override("pressed", UI.card_style(col, 3, 0.25))
	b.mouse_entered.connect(func(): b.grab_focus())
	b.focus_entered.connect(_show_detail.bind(id))
	b.pressed.connect(_buy.bind(id))
	return b


func _show_detail(id: String) -> void:
	if not TreeData.NODES.has(id):
		_detail.text = ""
		return
	_focus_id = id
	var n: Dictionary = TreeData.NODES[id]
	var lv := TreeData.level(save.data.tree, id)
	var what := TreeData.describe(id, maxi(lv, 1))
	if n.kind == "combo":
		var h := TreeData.halves(id)
		what = "%s + %s at max, both equipped. %s" % [TreeData.NODES[h[0]].name, TreeData.NODES[h[1]].name, what]
	var cost := TreeData.next_cost(save.data.tree, id)
	var price := "MAXED" if cost.is_empty() else "Next level: %d %s" % [cost[0], "coins" if cost[1] == "c" else "Sparks"]
	_detail.text = "%s  ·  %s  ·  level %d/%d\n%s  ·  %s" % [n.name, TreeData.KIND_NAMES[n.kind], lv,
			TreeData.max_level(id), what, price]


func _buy(id: String) -> void:
	var cost := TreeData.next_cost(save.data.tree, id)
	if cost.is_empty():
		denied.emit()
		return
	var key := "coins" if cost[1] == "c" else "sparks"
	if int(save.data[key]) < cost[0]:
		denied.emit()
		_detail.text += "  ·  not enough %s" % ("coins" if key == "coins" else "Sparks")
		return
	save.data[key] = int(save.data[key]) - cost[0]
	save.data.tree[id] = TreeData.level(save.data.tree, id) + 1
	_auto_equip(id)
	_focus_id = id
	var before := _node_buttons.keys()
	bought.emit(id)
	_rebuild()
	for nid in _node_buttons:
		if not before.has(nid) and not _new_ids.has(nid):
			_new_ids.append(nid)
	if _new_ids.any(func(nid): return not before.has(nid)):
		_rebuild()                 # repaint with the NEW tags


## The first time you buy something that needs a slot, it goes straight
## into your loadout if there's room.
func _auto_equip(id: String) -> void:
	if TreeData.level(save.data.tree, id) != 1:
		return
	var lo: Dictionary = TreeData.clean_loadout(save.data.tree, save.data.loadout)
	match TreeData.NODES[id].kind:
		"active":
			if lo.active == "":
				lo.active = id
		"technique":
			if lo.techniques.size() < TreeData.technique_slots(save.data.tree):
				lo.techniques.append(id)
		"legend":
			if lo.legend == "":
				lo.legend = id
	save.data.loadout = lo


# --- Loadout tab ---

func _build_loadout() -> void:
	var tree: Dictionary = save.data.tree
	save.data.loadout = TreeData.clean_loadout(tree, save.data.loadout)
	var lo: Dictionary = save.data.loadout
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)
	var first: Button = null

	var basics := TreeData.owned_of_kind(tree, "basic").map(func(id): return "%s %d" % [TreeData.NODES[id].name, TreeData.level(tree, id)])
	col.add_child(UI.label("Always on: " + (", ".join(basics) if not basics.is_empty() else "nothing yet"), 16, TreeData.KIND_COLORS.basic, true))

	# Active
	col.add_child(_heading("ACTIVE  (one)", TreeData.KIND_COLORS.active))
	var actives := TreeData.owned_of_kind(tree, "active")
	if actives.is_empty():
		col.add_child(UI.label("None owned yet. Actives appear in the tree after you beat a boss.", 15, UI.COLOR_DIM))
	else:
		var row := _row(col)
		for id in [""] + actives:
			var b := _choice(row, "None" if id == "" else "%s %d" % [TreeData.NODES[id].name, TreeData.level(tree, id)],
					lo.active == id, TreeData.KIND_COLORS.active)
			b.pressed.connect(func(): _set_loadout("active", id))
			if first == null:
				first = b

	# Techniques
	var slots := TreeData.technique_slots(tree)
	col.add_child(_heading("TECHNIQUES  (%d of %d slots)" % [lo.techniques.size(), slots], TreeData.KIND_COLORS.technique))
	var techs := TreeData.owned_of_kind(tree, "technique")
	if techs.is_empty():
		col.add_child(UI.label("None owned yet. Buy one in the tree (Recoil, Curveball...).", 15, UI.COLOR_DIM))
	else:
		var row := _row(col)
		for id in techs:
			var on: bool = lo.techniques.has(id)
			var b := _choice(row, "%s %d/%d" % [TreeData.NODES[id].name, TreeData.level(tree, id), TreeData.max_level(id)], on,
					TreeData.KIND_COLORS.technique)
			b.pressed.connect(func(): _toggle_technique(id))
			if first == null:
				first = b

	# Legend
	if TreeData.level(tree, "legend_slot") > 0:
		col.add_child(_heading("LEGENDARY  (one)", TreeData.KIND_COLORS.legend))
		var legends := TreeData.owned_of_kind(tree, "legend")
		if legends.is_empty():
			col.add_child(UI.label("None owned yet.", 15, UI.COLOR_DIM))
		else:
			var row := _row(col)
			for id in [""] + legends:
				var b := _choice(row, "None" if id == "" else TreeData.NODES[id].name, lo.legend == id, TreeData.KIND_COLORS.legend)
				b.pressed.connect(func(): _set_loadout("legend", id))

	# Combos that will be on
	var on_combos := []
	for id in TreeData.owned_of_kind(tree, "combo"):
		var h := TreeData.halves(id)
		if h.all(func(x): return _equipped(lo, x) and TreeData.is_maxed(tree, x)):
			on_combos.append(TreeData.NODES[id].name)
	if not on_combos.is_empty():
		col.add_child(UI.label("Combos on: " + ", ".join(on_combos), 16, TreeData.KIND_COLORS.combo, true))

	# Paddle
	col.add_child(_heading("PADDLE", Color(0.2, 0.95, 1.0)))
	var prow := _row(col)
	for id in Paddles.ORDER:
		var unlocked := Paddles.is_unlocked(id, save.data.unlocks, save.best_heat())
		var name: String = Paddles.ALL[id].name if unlocked else "Locked"
		var b := _choice(prow, name, lo.paddle == id, Color(0.2, 0.95, 1.0))
		b.disabled = not unlocked
		if unlocked:
			b.pressed.connect(func(): _set_loadout("paddle", id))
			b.focus_entered.connect(func(): _detail.text = "%s  ·  %s" % [Paddles.ALL[id].name, Paddles.ALL[id].get("desc", "")])
		else:
			b.focus_entered.connect(func(): _detail.text = "Unlock: %s" % Paddles.ALL[id].get("unlock", "?"))
		if first == null:
			first = b
	if first != null:
		first.grab_focus.call_deferred()
	_detail.text = "Your next game starts with this loadout. Restart after a game keeps it."


## Basics are always on; everything else needs to be in the loadout.
func _equipped(lo: Dictionary, id: String) -> bool:
	match TreeData.NODES[id].kind:
		"basic":
			return true
		"active":
			return lo.active == id
		"technique":
			return lo.techniques.has(id)
		"legend":
			return lo.legend == id
	return false


func _set_loadout(key: String, id: String) -> void:
	save.data.loadout[key] = id
	_rebuild()


func _toggle_technique(id: String) -> void:
	var lo: Dictionary = save.data.loadout
	if lo.techniques.has(id):
		lo.techniques.erase(id)
	elif lo.techniques.size() < TreeData.technique_slots(save.data.tree):
		lo.techniques.append(id)
	else:
		denied.emit()
		_detail.text = "All technique slots are full: take one out first."
		return
	_rebuild()


func _heading(text: String, color: Color) -> Label:
	return UI.label(text, 18, color)


func _row(parent: Control) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	parent.add_child(row)
	return row


func _choice(row: Control, text: String, on: bool, color: Color) -> Button:
	var b := UI.menu_button(("> " if on else "") + text, color if on else Color(color, 0.55), Vector2(150, 38), 15)
	if on:
		b.add_theme_stylebox_override("normal", UI.card_style(color, 2, 0.2))
	row.add_child(b)
	return b
