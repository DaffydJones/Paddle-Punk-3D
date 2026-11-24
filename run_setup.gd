extends CanvasLayer
## Screen before every run: choose the heat (AI difficulty), start the run,
## and look back at the run history. Emits `start(heat)` once and then
## removes itself.

signal start(heat: int)

const Opponents := preload("res://opponents.gd")
const Upgrades := preload("res://upgrades.gd")
const UI := preload("res://ui_style.gd")
const INPUT_DELAY := 0.4           # so the key that ended the last run can't start the next
const HISTORY_SHOWN := 6
const COLOR_HEAT := Color(1.0, 0.45, 0.2)
const COLOR_WON := Color(0.45, 1.0, 0.5)
const COLOR_LOST := Color(1.0, 0.4, 0.4)

var _heat := 0
var _heat_unlocked := 0
var _free_rerolls := 0
var _history: Array = []
var _any_heat := false             # God Mode: every heat can be picked
var _unlocks: Array = []           # unlocked upgrade / paddle ids

var _heat_label: Label
var _tier_label: Label
var _start_button: Button
var _buttons: Array[Button] = []


## `heat` = the heat to start on; `any_heat` lets locked heats be picked (God Mode).
func setup(heat: int, heat_unlocked: int, free_rerolls: int, history: Array, any_heat := false,
		unlocks: Array = []) -> void:
	_unlocks = unlocks
	_heat_unlocked = heat_unlocked
	_any_heat = any_heat
	_heat = clampi(heat, 0, _max_pickable())
	_free_rerolls = free_rerolls
	_history = history


func _ready() -> void:
	layer = 10

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.9)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)

	var title := UI.label("PADDLE PUNK", 52, Color(0.2, 0.95, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	# Heat picker:  HEAT  [<] 2 [>]
	var heat_row := HBoxContainer.new()
	heat_row.alignment = BoxContainer.ALIGNMENT_CENTER
	heat_row.add_theme_constant_override("separation", 12)
	column.add_child(heat_row)
	heat_row.add_child(_v_center(UI.label("HEAT", 26, COLOR_HEAT)))
	var down := _button("<", COLOR_HEAT, Vector2(44, 40))
	down.pressed.connect(_step_heat.bind(-1))
	heat_row.add_child(down)
	_heat_label = UI.label("", 30, UI.COLOR_TEXT)
	_heat_label.custom_minimum_size = Vector2(44, 0)
	_heat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heat_row.add_child(_v_center(_heat_label))
	var up := _button(">", COLOR_HEAT, Vector2(44, 40))
	up.pressed.connect(_step_heat.bind(1))
	heat_row.add_child(up)

	_tier_label = UI.label("", 17, UI.COLOR_DIM)
	_tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_tier_label)

	var rerolls := "Free rerolls: %d on every upgrade pick and shop visit" % _free_rerolls \
			if _free_rerolls > 0 else "Win a run to earn free rerolls"
	var reroll_label := UI.label(rerolls, 16, Color(0.45, 1.0, 0.5, 0.8))
	reroll_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(reroll_label)

	_start_button = _button("Start run", UI.COLOR_TEXT, Vector2(220, 50))
	_start_button.pressed.connect(_on_start)
	var start_row := CenterContainer.new()
	start_row.add_child(_start_button)
	column.add_child(start_row)

	column.add_child(_unlocks_line())
	column.add_child(_history_panel())

	_refresh()
	await get_tree().create_timer(INPUT_DELAY).timeout
	for b in _buttons:
		b.disabled = false
	_start_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _start_button.disabled:
		return
	# Left / right change the heat even while Start is focused.
	if event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		_step_heat(-1)
	elif event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		_step_heat(1)


func _max_pickable() -> int:
	return Opponents.MAX_HEAT if _any_heat else _heat_unlocked


func _step_heat(amount: int) -> void:
	_heat = clampi(_heat + amount, 0, _max_pickable())
	_refresh()


func _refresh() -> void:
	_heat_label.text = str(_heat)
	var low: String = Opponents.TIERS[Opponents.tier_for(_heat, 1)].name
	var high: String = Opponents.TIERS[Opponents.tier_for(_heat, 2)].name
	var tiers := "AI: %s" % low if low == high else "AI: %s on floor 1, %s on floors 2–3" % [low, high]
	if _heat >= _max_pickable() and _heat < Opponents.MAX_HEAT:
		tiers += "\nHeat %d unlocks when you win a run at heat %d" % [_heat + 1, _heat]
	elif _any_heat and _heat > _heat_unlocked:
		tiers += "\n(God Mode: heat %d isn't unlocked yet)" % _heat
	_tier_label.text = tiers


## "UNLOCKS  Long Paddle ✓  ·  Split Shot: beat The Juggler  ·  …"
func _unlocks_line() -> Control:
	var parts := []
	for id in Upgrades.UNLOCKED_BY:
		var name: String = Upgrades.ALL[id].name
		if _unlocks.has(id):
			parts.append("%s ✓" % name)
		else:
			parts.append("%s: beat %s" % [name, Opponents.ALL[Upgrades.UNLOCKED_BY[id]].name])
	var l := UI.label("UNLOCKS   " + "   ·   ".join(parts), 15, Color(0.7, 0.5, 1.0, 0.9))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _history_panel() -> Control:
	var panel := UI.card_panel(Vector2(760, 0), UI.COLOR_DIM)
	var content: VBoxContainer = panel.get_meta("content")
	content.add_theme_constant_override("separation", 4)
	content.add_child(UI.label("RUN HISTORY", 18, UI.COLOR_TEXT))
	if _history.is_empty():
		content.add_child(UI.label("No runs yet.", 15, UI.COLOR_DIM))
	for entry in _history.slice(0, HISTORY_SHOWN):
		content.add_child(_history_line(entry))
	if _history.size() > HISTORY_SHOWN:
		content.add_child(UI.label("…and %d older" % (_history.size() - HISTORY_SHOWN), 14, UI.COLOR_DIM))
	return panel


func _history_line(e: Dictionary) -> Control:
	var won: bool = e.get("won", false)
	var date := str(e.get("date", "")).substr(0, 16).replace("T", " ")
	var result := "WON" if won else "LOST to %s, floor %d" % [e.get("beaten_by", "?"), int(e.get("floor", 1))]
	var text := "%s  ·  heat %d  ·  %s  ·  %d match%s" % [date, int(e.get("heat", 0)), result,
			int(e.get("matches", 0)), "" if int(e.get("matches", 0)) == 1 else "es"]
	if e.get("god", false):
		text += "  ·  GOD MODE"
	var upgrades: String = e.get("upgrades", "")
	var line := VBoxContainer.new()
	line.add_theme_constant_override("separation", 0)
	line.add_child(UI.label(text, 15, COLOR_WON if won else COLOR_LOST))
	if upgrades != "":
		line.add_child(UI.label("    " + upgrades, 13, UI.COLOR_DIM, true))
	return line


func _v_center(l: Label) -> Label:
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _button(text: String, color: Color, size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.disabled = true
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 22)
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, color)
	UI.style_button(b, color)
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	_buttons.append(b)
	return b


func _on_start() -> void:
	for b in _buttons:
		b.disabled = true
	start.emit(_heat)
	queue_free()
