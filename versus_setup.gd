extends CanvasLayer
## Versus setup (DESIGN.md "Roadmap": bonus mode, local 2-player versus with
## no upgrades): pick the match length and see who uses which controls.
## Emits `start(target)` or `back` once and then removes itself.

signal start(target: int)
signal back

const UI := preload("res://ui_style.gd")
const TARGETS := [3, 5, 7, 11]
const DEFAULT_TARGET := 5
const COLOR_HEAD := Color(0.2, 0.95, 1.0)
const COLOR_P2 := Color(1.0, 0.25, 0.75)
const INPUT_DELAY := 0.3

var _target := DEFAULT_TARGET
var _target_label: Label
var _buttons: Array[Button] = []
var _ready_for_input := false


func setup(target: int) -> void:
	_target = target if TARGETS.has(target) else DEFAULT_TARGET


func _ready() -> void:
	layer = 10
	var column := UI.menu_column(self, 0.8, 16)
	var title := UI.label("VERSUS", 56, COLOR_HEAD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(UI.title_rule(COLOR_HEAD))
	var sub := UI.label("Two players, one keyboard or two gamepads. No upgrades, just paddles.", 17, UI.COLOR_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	var first := UI.label("FIRST TO", 24, UI.COLOR_TEXT)
	first.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(first)
	var down := _button("<", UI.COLOR_TEXT, Vector2(44, 40))
	down.pressed.connect(_step.bind(-1))
	row.add_child(down)
	_target_label = UI.label("", 30, UI.COLOR_TEXT)
	_target_label.custom_minimum_size = Vector2(50, 0)
	_target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_target_label)
	var up := _button(">", UI.COLOR_TEXT, Vector2(44, 40))
	up.pressed.connect(_step.bind(1))
	row.add_child(up)

	var controls := GridContainer.new()
	controls.columns = 2
	controls.add_theme_constant_override("h_separation", 60)
	controls.add_theme_constant_override("v_separation", 4)
	var holder := CenterContainer.new()
	holder.add_child(controls)
	column.add_child(holder)
	controls.add_child(UI.label("PLAYER 1  (left)", 20, COLOR_HEAD))
	controls.add_child(UI.label("PLAYER 2  (right)", 20, COLOR_P2))
	controls.add_child(UI.label("W / S  or  first gamepad", 17, UI.COLOR_TEXT))
	controls.add_child(UI.label("↑ / ↓  or  second gamepad", 17, UI.COLOR_TEXT))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	column.add_child(buttons)
	var back_button := _button("Back", UI.COLOR_DIM, Vector2(180, 50))
	back_button.pressed.connect(_on_back)
	buttons.add_child(back_button)
	var go := _button("Start", UI.COLOR_TEXT, Vector2(220, 50))
	go.pressed.connect(_on_start)
	buttons.add_child(go)

	_refresh()
	for b in _buttons:
		b.disabled = true
	await get_tree().create_timer(INPUT_DELAY).timeout
	for b in _buttons:
		b.disabled = false
	_ready_for_input = true
	go.grab_focus()


## Left / right always change the length; Esc goes back.
func _input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()
	elif event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		_step(-1)
	elif event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		_step(1)


func _step(amount: int) -> void:
	var i := clampi(TARGETS.find(_target) + amount, 0, TARGETS.size() - 1)
	_target = TARGETS[i]
	_refresh()


func _refresh() -> void:
	_target_label.text = str(_target)


func _button(text: String, color: Color, size: Vector2) -> Button:
	var b := UI.menu_button(text, color, size, 22)
	_buttons.append(b)
	return b


func _on_start() -> void:
	_ready_for_input = false
	start.emit(_target)
	queue_free()


func _on_back() -> void:
	_ready_for_input = false
	back.emit()
	queue_free()
