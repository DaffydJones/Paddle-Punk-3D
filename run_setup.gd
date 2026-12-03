extends CanvasLayer
## Screen before every run: choose the heat (AI difficulty) and starting
## paddle, start the run, and look back at the run history. When a run was
## left unfinished it offers Continue run (starting a new run replaces it).
## Emits `start(heat, paddle_id)` or `continue_run()` once and then removes
## itself.

signal start(heat: int, paddle_id: String, sprint: bool)   # sprint: 3 floors instead of 8
signal continue_run
signal info_changed(full: bool)
signal back                        # Esc: back to the title
signal meta_shop_requested         # open the meta shop (this screen closes; main.gd reopens it after)
signal meta_toggled(on: bool)      # meta boosts on / off for new runs

const Opponents := preload("res://opponents.gd")
const Upgrades := preload("res://upgrades.gd")
const Paddles := preload("res://paddles.gd")
const UI := preload("res://ui_style.gd")
const Settings := preload("res://settings.gd")
const INPUT_DELAY := 0.4           # so the key that ended the last run can't start the next
const HISTORY_SHOWN := 3
const LINE_WIDTH := 900.0          # long info lines wrap at this width
const UNLOCKS_WIDTH := 1060.0      # the unlocks line (8 boss-locked upgrades) gets a little more
const HISTORY_SHOWN_WITH_SAVE := 2
const COLOR_HEAT := Color(1.0, 0.45, 0.2)
const COLOR_WON := Color(0.45, 1.0, 0.5)
const COLOR_LOST := Color(1.0, 0.4, 0.4)
const COLOR_SPRINT := Color(1.0, 0.85, 0.3)

var _heat := 0
var _heat_unlocked := 0
var _free_rerolls := 0
var _history: Array = []
var _any_heat := false             # God Mode: every heat can be picked
var _unlocks: Array = []           # unlocked upgrade / paddle ids
var _paddle := "standard"
var _paddle_label: Label
var _paddle_info: Label
var _saved_run := ""               # summary of the saved run in progress, "" if none
var _continue_button: Button
var _info_button: Button
var _unlocks_label: Control
var _meta := {}                    # {unlocked, sparks, on}: the meta shop, once a heat-2 win opens it
var _meta_toggle: Button

var _heat_label: Label
var _tier_label: Label
var _start_button: Button
var _sprint_button: Button         # a 3-floor run
var _buttons: Array[Button] = []


## `heat` = the heat to start on; `any_heat` lets locked heats be picked (God Mode).
func setup(heat: int, heat_unlocked: int, free_rerolls: int, history: Array, any_heat := false,
		unlocks: Array = [], paddle := "standard", saved_run := "", meta := {}) -> void:
	_saved_run = saved_run
	_meta = meta
	_unlocks = unlocks
	_paddle = paddle if Paddles.ALL.has(paddle) else "standard"
	_heat_unlocked = heat_unlocked
	_any_heat = any_heat
	_heat = clampi(heat, 0, _max_pickable())
	_free_rerolls = free_rerolls
	_history = history


func _ready() -> void:
	layer = 10

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.8)        # the attract-mode rally shows through
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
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

	# Paddle picker:  PADDLE  [^] Glass Paddle [v]   (up / down keys)
	var paddle_color := Color(0.2, 0.95, 1.0)
	var paddle_row := HBoxContainer.new()
	paddle_row.alignment = BoxContainer.ALIGNMENT_CENTER
	paddle_row.add_theme_constant_override("separation", 12)
	column.add_child(paddle_row)
	paddle_row.add_child(_v_center(UI.label("PADDLE", 22, paddle_color)))
	var prev := _button("<", paddle_color, Vector2(44, 40))
	prev.pressed.connect(_step_paddle.bind(-1))
	paddle_row.add_child(prev)
	_paddle_label = UI.label("", 24, UI.COLOR_TEXT)
	_paddle_label.custom_minimum_size = Vector2(240, 0)
	_paddle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	paddle_row.add_child(_v_center(_paddle_label))
	var next := _button(">", paddle_color, Vector2(44, 40))
	next.pressed.connect(_step_paddle.bind(1))
	paddle_row.add_child(next)
	_paddle_info = UI.label("", 16, UI.COLOR_DIM)
	_paddle_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_paddle_info)

	var rerolls := "Free rerolls: %d on every upgrade pick and shop visit" % _free_rerolls \
			if _free_rerolls > 0 else "Win a run to earn free rerolls"
	var reroll_label := UI.label(rerolls, 16, Color(0.45, 1.0, 0.5, 0.8))
	reroll_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(reroll_label)

	var start_row := HBoxContainer.new()
	start_row.alignment = BoxContainer.ALIGNMENT_CENTER
	start_row.add_theme_constant_override("separation", 20)
	if _saved_run != "":
		_continue_button = _button("Continue run", COLOR_WON, Vector2(220, 50))
		_continue_button.pressed.connect(_on_continue)
		start_row.add_child(_continue_button)
	_start_button = _button("Start run", UI.COLOR_TEXT, Vector2(220, 50))
	_start_button.pressed.connect(_on_start)
	start_row.add_child(_start_button)
	_sprint_button = _button("Sprint (3 floors)", COLOR_SPRINT, Vector2(220, 50))
	_sprint_button.pressed.connect(_on_start.bind(true))
	start_row.add_child(_sprint_button)
	column.add_child(start_row)
	if _is_new_player():
		var tip := UI.label("New here? Try a Sprint first: 3 floors instead of 8.", 16, COLOR_SPRINT)
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(tip)
	if _saved_run != "":
		var saved := UI.label("Saved run: %s  ·  starting a new run replaces it" % _saved_run, 15,
				Color(COLOR_WON, 0.8), true)
		saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		saved.custom_minimum_size.x = LINE_WIDTH
		column.add_child(saved)

	# One row: design info, then (once unlocked) the meta shop and its switch.
	var info_row := HBoxContainer.new()
	info_row.alignment = BoxContainer.ALIGNMENT_CENTER
	info_row.add_theme_constant_override("separation", 16)
	_info_button = _button("", UI.COLOR_DIM, Vector2(0, 36))
	_info_button.add_theme_font_size_override("font_size", 15)
	_info_button.pressed.connect(_toggle_info)
	info_row.add_child(_info_button)
	_info_button.visible = not Settings.release   # release builds always hide design info
	column.add_child(info_row)
	if _meta.get("unlocked", false):
		var meta_row := info_row
		var spark_color := Color(1.0, 0.85, 0.3)
		var shop := _button("Meta shop  ·  %d Sparks" % _meta.get("sparks", 0), spark_color, Vector2(0, 36))
		shop.add_theme_font_size_override("font_size", 17)
		shop.pressed.connect(_on_meta_shop)
		meta_row.add_child(shop)
		_meta_toggle = _button("", spark_color, Vector2(0, 36))
		_meta_toggle.add_theme_font_size_override("font_size", 17)
		_meta_toggle.pressed.connect(_toggle_meta)
		meta_row.add_child(_meta_toggle)

	_unlocks_label = _unlocks_line()
	column.add_child(_unlocks_label)
	column.add_child(_history_panel())

	_refresh()
	await get_tree().create_timer(INPUT_DELAY).timeout
	for b in _buttons:
		b.disabled = false
	_refresh()                     # keeps Start disabled on a locked paddle
	if _continue_button != null:
		_continue_button.grab_focus()
	elif _is_new_player() and not _sprint_button.disabled:
		_sprint_button.grab_focus()   # first visit: a short run is the friendlier start
	else:
		_start_button.grab_focus()


## No finished runs and none in progress: a first-time player.
func _is_new_player() -> bool:
	return _history.is_empty() and _saved_run == ""


## Arrow keys / d-pad always change the heat (left/right) and paddle
## (up/down), before button focus navigation sees them; Enter / Space / A
## presses the focused button (Start).
func _input(event: InputEvent) -> void:
	if _buttons[0].disabled:       # still in the input delay
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back.emit()
		queue_free()
	elif event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		_step_heat(-1)
	elif event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		_step_heat(1)
	elif event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		_step_paddle(-1)
	elif event.is_action_pressed("ui_down"):
		get_viewport().set_input_as_handled()
		_step_paddle(1)


func _max_pickable() -> int:
	return Opponents.MAX_HEAT if _any_heat else _heat_unlocked


func _step_heat(amount: int) -> void:
	_heat = clampi(_heat + amount, 0, _max_pickable())
	_refresh()


## Cycles through every paddle, locked ones too (shown with how to unlock).
func _step_paddle(amount: int) -> void:
	var i := Paddles.ORDER.find(_paddle)
	_paddle = Paddles.ORDER[posmod(i + amount, Paddles.ORDER.size())]
	_refresh()


func _paddle_unlocked(id: String) -> bool:
	return _any_heat or Paddles.is_unlocked(id, _unlocks, _heat_unlocked)


func _refresh() -> void:
	var def: Dictionary = Paddles.ALL[_paddle]
	var open := _paddle_unlocked(_paddle)
	_paddle_label.text = def.name
	_paddle_label.modulate.a = 1.0 if open else 0.45
	var desc: String = def.desc if Settings.full_info else ""   # hidden info: just the name
	if open:
		_paddle_info.text = desc
		if _any_heat and not Paddles.is_unlocked(_paddle, _unlocks, _heat_unlocked):
			_paddle_info.text += "\n(God Mode: not unlocked yet)"
	else:
		_paddle_info.text = "LOCKED — %s\n%s" % [def.unlock, desc] if Settings.full_info else "LOCKED — ???"
	_start_button.disabled = not open or _buttons[0].disabled
	_start_button.text = "Start run" if open else "Locked"
	_sprint_button.disabled = _start_button.disabled
	_sprint_button.text = "Sprint (3 floors)" if open else "Locked"

	_heat_label.text = str(_heat)
	if _meta_toggle != null:
		_meta_toggle.text = "Boosts: %s" % ("ON" if _meta.get("on", true) else "OFF (pure run)")
	_info_button.text = "Info: %s" % ("FULL (design numbers)" if Settings.full_info else "HIDDEN")
	var low: String = Opponents.TIERS[Opponents.tier_for(_heat, 1)].name
	var high: String = Opponents.TIERS[Opponents.tier_for(_heat, Opponents.ELITE_FROM_FLOOR)].name
	var tiers := "AI: %s" % low if low == high else "AI: %s on floors 1–4, %s on floors 5–8" % [low, high]
	if not Settings.full_info:
		tiers = ""                 # hidden info: the heat number says enough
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
		elif Settings.full_info:
			parts.append("%s: beat %s" % [name, Opponents.ALL[Upgrades.UNLOCKED_BY[id]].name])
		else:
			parts.append("???")
	var l := UI.label("UNLOCKS   " + "   ·   ".join(parts), 14, Color(0.7, 0.5, 1.0, 0.9), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = UNLOCKS_WIDTH   # wraps instead of widening the screen
	return l


func _history_panel() -> Control:
	var panel := UI.card_panel(Vector2(760, 0), UI.COLOR_DIM)
	var content: VBoxContainer = panel.get_meta("content")
	content.add_theme_constant_override("separation", 4)
	content.add_child(UI.label("RUN HISTORY", 18, UI.COLOR_TEXT))
	if _history.is_empty():
		content.add_child(UI.label("No runs yet.", 15, UI.COLOR_DIM))
	# Fewer lines when the saved-run line and Continue button take room.
	var shown := HISTORY_SHOWN if _saved_run == "" else HISTORY_SHOWN_WITH_SAVE
	if _meta.get("unlocked", false):
		shown -= 1                 # the meta shop's Sparks line in the info row
	for entry in _history.slice(0, shown):
		content.add_child(_history_line(entry))
	if _history.size() > shown and shown >= HISTORY_SHOWN:
		content.add_child(UI.label("…and %d older" % (_history.size() - shown), 14, UI.COLOR_DIM))
	return panel


func _history_line(e: Dictionary) -> Control:
	var won: bool = e.get("won", false)
	var date := str(e.get("date", "")).substr(0, 16).replace("T", " ")
	var result := ("SPRINT WON" if e.get("sprint", false) else "WON") if won else "LOST to %s, floor %d" % [e.get("beaten_by", "?"), int(e.get("floor", 1))]
	var text := "%s  ·  heat %d  ·  %s  ·  %s  ·  %d match%s" % [date, int(e.get("heat", 0)),
			e.get("paddle", "Standard Paddle"), result,
			int(e.get("matches", 0)), "" if int(e.get("matches", 0)) == 1 else "es"]
	if e.get("sprint", false) and not won:
		text += "  ·  sprint"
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


## Design info on / off (the A/B test setting), saved by main.gd.
func _toggle_info() -> void:
	Settings.full_info = not Settings.full_info
	info_changed.emit(Settings.full_info)
	_refresh()
	# The unlocks line depends on it too: rebuild it in place.
	var old := _unlocks_label
	_unlocks_label = _unlocks_line()
	old.add_sibling(_unlocks_label)
	old.queue_free()


func _toggle_meta() -> void:
	_meta.on = not _meta.get("on", true)
	meta_toggled.emit(_meta.on)
	_refresh()


func _on_meta_shop() -> void:
	for b in _buttons:
		b.disabled = true
	meta_shop_requested.emit()
	queue_free()


func _on_continue() -> void:
	for b in _buttons:
		b.disabled = true
	continue_run.emit()
	queue_free()


func _on_start(sprint := false) -> void:
	if not _paddle_unlocked(_paddle):
		return
	for b in _buttons:
		b.disabled = true
	start.emit(_heat, _paddle, sprint)
	queue_free()
