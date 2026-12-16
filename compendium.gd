extends CanvasLayer
## Compendium (DESIGN.md "Compendium", Dec 9): everything you've met, taken,
## found or unlocked, in five tabs: opponents, bosses, upgrades, combos and
## paddles. Unseen entries are "???". Seen ones show the name, the paddle
## mark (opponents and bosses) or type colour (upgrades), and counts. No
## descriptions: info stays names-only, the compendium just remembers.
## Opened from the title screen; emits `closed` on Back / Esc and then
## removes itself.

signal closed

const Opponents := preload("res://opponents.gd")
const Upgrades := preload("res://upgrades.gd")
const TreeData := preload("res://tree.gd")
const Paddles := preload("res://paddles.gd")
const Marks := preload("res://marks.gd")
const MatchArt := preload("res://match_art.gd")
const MapIcon := preload("res://map_icon.gd")
const UI := preload("res://ui_style.gd")
const INPUT_DELAY := 0.3
const COLOR_HEAD := Color(0.2, 0.95, 1.0)
const COLOR_AI := Color(1.0, 0.25, 0.75)       # main.gd COLOR_AI
const COLOR_UNSEEN := Color(1, 1, 1, 0.25)
const TABS := ["Opponents", "Bosses", "Upgrades", "Combos", "Paddles"]
const COLUMNS := 4
const CELL := Vector2(250, 92)

var _data := {}                    # save.data
var _tab := 0
var _accepting_input := false
var _grid: GridContainer
var _tabs: Array[Button] = []
var _back: Button
var _count_label: Label


## A small paddle with an opponent's mark, as it looks in a match (the
## Blender render when the Art lab's opponent art is on).
class MarkSwatch extends Control:
	var id := ""
	var color := Color.WHITE
	var boss := false
	var seen := true

	func _draw() -> void:
		var r := Rect2(Vector2(4, (size.y - 56.0) / 2.0), Vector2(14, 56))
		if not seen:
			draw_rect(r, COLOR_UNSEEN, false, 1.5)
			return
		if MapIcon.art and MatchArt.has_paddle(id):     # Art lab "Opponents": Blender
			MatchArt.paddle(self, r, id, color, 0.0, 0.0)
			return
		draw_rect(r, color)
		Marks.draw(self, r, id, 1.0, boss, 0.0)


func setup(save_data: Dictionary) -> void:
	_data = save_data


func _ready() -> void:
	layer = 10
	var column := UI.menu_column(self, 0.92, 12)
	var title := UI.label("COMPENDIUM", 44, COLOR_HEAD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(UI.title_rule(COLOR_HEAD))
	_count_label = UI.label("", 18, UI.COLOR_DIM)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_count_label)

	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 12)
	column.add_child(tab_row)
	for i in TABS.size():
		var b := UI.menu_button("", UI.COLOR_TEXT, Vector2(176, 40), 17)
		b.pressed.connect(_show_tab.bind(i))
		tab_row.add_child(b)
		_tabs.append(b)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(COLUMNS * (CELL.x + 12.0) + 16.0, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 8)   # room for the focus glow
	scroll.add_child(pad)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	pad.add_child(_grid)

	_back = UI.menu_button("Back", UI.COLOR_DIM, Vector2(200, 44), 18)
	_back.pressed.connect(_close)
	var holder := CenterContainer.new()
	holder.add_child(_back)
	column.add_child(holder)

	_count_label.text = "%d%% discovered" % roundi(100.0 * _found_total() / maxf(1.0, _entry_total()))
	_show_tab(0)
	for b in _tabs + [_back]:
		b.disabled = true
	await get_tree().create_timer(INPUT_DELAY).timeout
	_accepting_input = true
	for b in _tabs + [_back]:
		b.disabled = false
	_tabs[0].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _accepting_input and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if not _accepting_input:
		return
	_accepting_input = false
	closed.emit()
	queue_free()


func _show_tab(i: int) -> void:
	_tab = i
	for k in _tabs.size():
		var counts := _tab_counts(k)
		_tabs[k].text = "%s %d/%d" % [TABS[k], counts.x, counts.y]
		_tabs[k].modulate = Color.WHITE if k == i else Color(1, 1, 1, 0.6)
	for c in _grid.get_children():
		c.queue_free()
	for e in _entries(i):
		_grid.add_child(_cell(e))


# --- Entries ----------------------------------------------------------------
# Each entry: {name, seen, color, sub (a line of counts), mark (opponent id
# for the paddle swatch, or ""), boss}.

func _entries(tab: int) -> Array:
	match tab:
		0: return _opponent_entries(false)
		1: return _opponent_entries(true)
		2: return _upgrade_entries()
		3: return _combo_entries()
		_: return _paddle_entries()


func _codex(what: String, key: String) -> int:
	return int(_data.get("codex", {}).get(what, {}).get(key, 0))


## Regular opponents by band (A, B, C), or bosses by batch; each followed by
## its Elite version.
func _opponent_entries(bosses: bool) -> Array:
	var ids := Opponents.ALL.keys().filter(func(id): return Opponents.ALL[id].get("boss", false) == bosses)
	var order := func(id): return Opponents.ALL[id].get("batch", 0) if bosses else Opponents.ALL[id].get("band", "Z")
	ids.sort_custom(func(a, b): return order.call(a) < order.call(b))
	var out := []
	for id in ids:
		for elite in [false, true]:
			if elite and not Opponents.ALL[id].has("elite"):
				continue
			var key := Opponents.key_of(id, elite)
			var won := _codex("beaten", key)
			var lost := _codex("lost", key)
			var name: String = Opponents.ALL[id].name
			if elite:
				name = name.replace("The ", "Elite ")
			var color: Color = Opponents.COLOR_ELITE if elite else Opponents.ALL[id].get("color", COLOR_AI)
			out.append({name = name, seen = won + lost > 0, color = color, mark = id, boss = bosses,
					sub = "beaten %d  ·  lost %d" % [won, lost]})
	return out


func _upgrade_entries() -> Array:
	var out := []
	for id in Upgrades.POOL:
		var def: Dictionary = Upgrades.ALL[id]
		var lv := TreeData.level(_data.get("tree", {}), id)
		var taken := _codex("taken", id)  # 1.x: times picked in a run
		out.append({name = def.name, seen = lv > 0 or taken > 0, color = Upgrades.TYPE_COLORS.get(def.type, Color.WHITE),
				sub = "%s  ·  skill tree %d/%d" % [def.type, lv, TreeData.max_level(id)], mark = ""})
	return out


func _combo_entries() -> Array:
	var found: Array = _data.get("combos_found", [])
	var out := []
	for id in Upgrades.COMBOS:
		var c: Dictionary = Upgrades.COMBOS[id]
		out.append({name = c.name, seen = found.has(id), color = Upgrades.COLOR_COMBO, mark = "",
				sub = "%s + %s" % [Upgrades.ALL[c.a].name, Upgrades.ALL[c.b].name]})
	return out


func _paddle_entries() -> Array:
	var out := []
	for id in Paddles.ORDER:
		var seen := Paddles.is_unlocked(id, _data.get("unlocks", []), int(_data.get("heat_unlocked", 0)))
		out.append({name = Paddles.ALL[id].name, seen = seen, color = COLOR_HEAD, mark = "", sub = "unlocked"})
	return out


func _tab_counts(tab: int) -> Vector2i:
	var entries := _entries(tab)
	return Vector2i(entries.filter(func(e): return e.seen).size(), entries.size())


func _found_total() -> int:
	var n := 0
	for t in TABS.size():
		n += _tab_counts(t).x
	return n


func _entry_total() -> int:
	var n := 0
	for t in TABS.size():
		n += _tab_counts(t).y
	return n


## One card. Buttons (not panels) so a gamepad can move through the grid
## and the list scrolls to follow.
func _cell(e: Dictionary) -> Button:
	var color: Color = e.color if e.seen else COLOR_UNSEEN
	var card := UI.card_button(CELL, color)
	card.focus_mode = Control.FOCUS_ALL
	var content: VBoxContainer = card.get_meta("content")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(row)
	if e.mark != "":
		var sw := MarkSwatch.new()
		sw.custom_minimum_size = Vector2(26, 60)
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.id = e.mark
		sw.color = e.color
		sw.boss = e.get("boss", false)
		sw.seen = e.seen
		row.add_child(sw)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 4)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_child(UI.label(e.name if e.seen else "???", 18, color))
	if e.seen:
		text.add_child(UI.label(e.sub, 13, UI.COLOR_DIM, true))
	return card
