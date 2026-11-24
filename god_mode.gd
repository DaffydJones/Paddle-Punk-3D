extends CanvasLayer
## God Mode (testing): set any upgrade's stacks and your Active directly.
## Also picks an opponent (any regular one or boss, at any floor and heat,
## with any extra twist) to fight straight away. The heat is kept for the
## run (and new runs) like the loadout.
## Opened with F1 on the run map. Edits `owned` in place and emits `closed`
## with the chosen Active when Done / Esc is pressed; `fight` is empty, or
## {id, extra, floor} when Fight now was pressed. The caller remembers the
## loadout and re-applies it to new runs until it is cleared.

signal closed(active_id: String, fight: Dictionary, heat: int)

const Upgrades := preload("res://upgrades.gd")
const Opponents := preload("res://opponents.gd")
const UI := preload("res://ui_style.gd")
const NO_CAP_LIMIT := 9            # stack limit for upgrades without a cap

var _owned: Dictionary
var _active_id: String
var _count_labels := {}            # id -> Label
var _done: Button
var _opp_ids: Array = Opponents.ALL.keys()
var _twists: Array = [""] + Opponents.EXTRA_TWISTS.keys()
var _fight := {id = "wall", extra = "", floor = 1}
var _heat := 0
var _heat_label: Label
var _opp_label: Label
var _floor_label: Label
var _twist_label: Label
var _twist_button_row: HBoxContainer
var _opp_info: Label


## `fight` = the last opponent picked here ({id, extra, floor}), to start from.
## `heat` = the run's current heat (difficulty tiers).
func setup(owned: Dictionary, active_id: String, fight: Dictionary, heat: int) -> void:
	_owned = owned
	_active_id = active_id
	_fight = fight.duplicate()
	_heat = heat


func _ready() -> void:
	layer = 11                     # above the map and shop

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)

	var heading := UI.label("GOD MODE  ·  choose your loadout", 30, UI.COLOR_BOSS)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var hint := UI.label("Kept for every new run until you press Clear all.  F1 / Esc to close.", 15, UI.COLOR_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 4)
	column.add_child(grid)
	for id in Upgrades.POOL:
		grid.add_child(_make_row(id))

	column.add_child(_make_opponent_row())
	_opp_info = UI.label("", 15, UI.COLOR_DIM)
	_opp_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_opp_info)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	column.add_child(buttons)
	var clear := _small_button("Clear all", UI.COLOR_BOSS, Vector2(160, 44))
	clear.pressed.connect(_on_clear)
	buttons.add_child(clear)
	_done = _small_button("Done", UI.COLOR_TEXT, Vector2(160, 44))
	_done.pressed.connect(_close)
	buttons.add_child(_done)
	var fight := _small_button("Fight now", Upgrades.TYPE_COLORS["Active"], Vector2(160, 44))
	fight.pressed.connect(_on_fight)
	buttons.add_child(fight)

	_refresh()
	_done.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") \
			or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1):
		get_viewport().set_input_as_handled()
		_close()


func _make_row(id: String) -> HBoxContainer:
	var def: Dictionary = Upgrades.ALL[id]
	var color: Color = Upgrades.TYPE_COLORS.get(def.type, Color.WHITE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var name_label := UI.label(def.name, 18, color)
	name_label.custom_minimum_size = Vector2(170, 0)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)

	var minus := _small_button("-", color, Vector2(40, 30))
	minus.pressed.connect(_change.bind(id, -1))
	row.add_child(minus)

	var count := UI.label("", 18, UI.COLOR_TEXT)
	count.custom_minimum_size = Vector2(70, 0)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(count)
	_count_labels[id] = count

	var plus := _small_button("+", color, Vector2(40, 30))
	plus.pressed.connect(_change.bind(id, 1))
	row.add_child(plus)
	return row


## Opponent  < name >    Floor  - n +    Extra twist  < none >
func _make_opponent_row() -> HBoxContainer:
	var color := UI.COLOR_BOSS
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)

	row.add_child(_row_label("Opponent", color))
	_opp_label = _add_stepper(row, color, 170, _cycle_opponent)
	row.add_child(_spacer())
	row.add_child(_row_label("Floor", color))
	_floor_label = _add_stepper(row, color, 40, _step_floor)
	row.add_child(_spacer())
	row.add_child(_row_label("Heat", color))
	_heat_label = _add_stepper(row, color, 30, _step_heat)
	row.add_child(_spacer())
	_twist_button_row = HBoxContainer.new()
	_twist_button_row.add_theme_constant_override("separation", 8)
	_twist_button_row.add_child(_row_label("Extra twist", color))
	_twist_label = _add_stepper(_twist_button_row, color, 110, _cycle_twist)
	row.add_child(_twist_button_row)
	return row


## Adds  [<] value [>]  to `row`; the buttons call `on_step(-1 / +1)`.
## Returns the value label.
func _add_stepper(row: HBoxContainer, color: Color, width: float, on_step: Callable) -> Label:
	var prev := _small_button("<", color, Vector2(34, 30))
	prev.pressed.connect(on_step.bind(-1))
	row.add_child(prev)
	var value := UI.label("", 18, UI.COLOR_TEXT)
	value.custom_minimum_size = Vector2(width, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value)
	var next := _small_button(">", color, Vector2(34, 30))
	next.pressed.connect(on_step.bind(1))
	row.add_child(next)
	return value


func _row_label(text: String, color: Color) -> Label:
	var l := UI.label(text, 18, color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _spacer() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(16, 0)
	return c


func _cycle_opponent(amount: int) -> void:
	var i := _opp_ids.find(_fight.id)
	_fight.id = _opp_ids[posmod(i + amount, _opp_ids.size())]
	_refresh()


func _step_floor(amount: int) -> void:
	_fight.floor = clampi(_fight.floor + amount, 1, Opponents.FINAL_FLOOR)
	_refresh()


func _step_heat(amount: int) -> void:
	_heat = clampi(_heat + amount, 0, Opponents.MAX_HEAT)
	_refresh()


func _cycle_twist(amount: int) -> void:
	var i := _twists.find(_fight.extra)
	_fight.extra = _twists[posmod(i + amount, _twists.size())]
	_refresh()


func _on_fight() -> void:
	var f := _fight.duplicate()
	if Opponents.is_boss(f.id):
		f.extra = ""               # bosses don't take extra twists
	closed.emit(_active_id, f, _heat)
	queue_free()


func _small_button(text: String, color: Color, size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_focus_color", color)
	b.add_theme_color_override("font_hover_color", color)
	UI.style_button(b, color)
	for side in ["left", "right", "top", "bottom"]:
		for state in ["normal", "hover", "pressed", "focus"]:
			(b.get_theme_stylebox(state) as StyleBoxFlat).set("content_margin_" + side, 4)
	return b


func _change(id: String, amount: int) -> void:
	if Upgrades.is_active(id):
		# One Active slot: + equips it (replacing any other), - removes it.
		if amount > 0:
			_active_id = id
		elif _active_id == id:
			_active_id = ""
	else:
		var cap := Upgrades.max_stacks(id)
		var limit := cap if cap >= 0 else NO_CAP_LIMIT
		var n := clampi(_owned.get(id, 0) + amount, 0, limit)
		if n == 0:
			_owned.erase(id)
		else:
			_owned[id] = n
	_refresh()


func _on_clear() -> void:
	_owned.clear()
	_active_id = ""
	_refresh()


func _refresh() -> void:
	for id in _count_labels:
		var label: Label = _count_labels[id]
		if Upgrades.is_active(id):
			label.text = "ON" if _active_id == id else "off"
		else:
			var cap := Upgrades.max_stacks(id)
			label.text = "%d/%d" % [_owned.get(id, 0), cap] if cap >= 0 else str(_owned.get(id, 0))
		label.modulate.a = 1.0 if label.text not in ["0", "off"] and not label.text.begins_with("0/") else 0.45

	var boss := Opponents.is_boss(_fight.id)
	var o := Opponents.make(_fight.id, "" if boss else _fight.extra, _fight.floor, _heat)
	_opp_label.text = o.name
	_floor_label.text = str(_fight.floor)
	_heat_label.text = str(_heat)
	_twist_label.text = "none" if _fight.extra == "" else _fight.extra
	_twist_button_row.modulate.a = 0.35 if boss else 1.0
	_opp_info.text = "%s%s  ·  %s AI  ·  speed %d  ·  aim error %d  ·  height %d%%" % [
			"BOSS  ·  " if boss else "", o.twist, o.tier, roundi(o.speed), roundi(o.aim_error),
			roundi(o.height * 100.0)]


func _close() -> void:
	closed.emit(_active_id, {}, _heat)
	queue_free()
