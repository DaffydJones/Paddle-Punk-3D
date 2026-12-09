extends CanvasLayer
## "Pick 1 of 3" screen shown after a won match. Works with keyboard
## (arrows/A/D + Enter/Space), gamepad (d-pad/stick + A) and mouse.
## Emits `picked(id)` once and then removes itself. Free rerolls (one per
## heat won, see save_data.gd) show a Reroll button that re-rolls the cards.

signal picked(id: String)

const Upgrades := preload("res://upgrades.gd")
const UI := preload("res://ui_style.gd")
const INPUT_DELAY := 0.5           # ignore input briefly so a held key can't auto-pick

var _choices: Array
var _owned: Dictionary
var _title: String
var _active_id: String          # Active currently held ("" = none)
var _buttons: Array[Button] = []
var _rerolls := 0                  # free rerolls left on this pick
var _roll: Callable                # returns a fresh Array of choices
var _row: HBoxContainer
var _reroll_button: Button


## `rerolls` free rerolls; `roll` makes a new set of choices for each one.
func setup(choices: Array, owned: Dictionary, title: String, active_id := "",
		rerolls := 0, roll := Callable()) -> void:
	_choices = choices
	_owned = owned
	_title = title
	_active_id = active_id
	_rerolls = rerolls if roll.is_valid() else 0
	_roll = roll


func _ready() -> void:
	layer = 10                     # above the game; not affected by screen shake

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 28)
	center.add_child(column)

	var heading := UI.label(_title, 36, UI.COLOR_TEXT)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)

	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 24)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_row)

	for id in _choices:
		_row.add_child(_make_card(id))

	if _rerolls > 0:
		var color := Color(0.45, 1.0, 0.5)
		_reroll_button = Button.new()
		_reroll_button.custom_minimum_size = Vector2(240, 44)
		_reroll_button.disabled = true
		_reroll_button.add_theme_font_size_override("font_size", 18)
		for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
			_reroll_button.add_theme_color_override(state, color)
		UI.style_button(_reroll_button, color)
		_reroll_button.mouse_entered.connect(func(): if not _reroll_button.disabled: _reroll_button.grab_focus())
		_reroll_button.pressed.connect(_on_reroll)
		var holder := CenterContainer.new()
		holder.add_child(_reroll_button)
		column.add_child(holder)
		_update_reroll_text()

	await get_tree().create_timer(INPUT_DELAY).timeout
	for b in _buttons:
		b.disabled = false
	if _reroll_button != null:
		_reroll_button.disabled = false
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


func _update_reroll_text() -> void:
	_reroll_button.text = "Reroll (free, %d left)" % _rerolls


func _on_reroll() -> void:
	if _rerolls <= 0:
		return
	_rerolls -= 1
	_choices = _roll.call()
	for c in _row.get_children():
		c.queue_free()
	_buttons.clear()
	for id in _choices:
		var card := _make_card(id)
		card.disabled = false
		_row.add_child(card)
	_update_reroll_text()
	if _rerolls == 0:
		_reroll_button.disabled = true
		if not _buttons.is_empty():
			_buttons[0].grab_focus()
	else:
		_reroll_button.grab_focus()


func _make_card(id: String) -> Button:
	var def: Dictionary = Upgrades.ALL[id]
	var color: Color = Upgrades.TYPE_COLORS.get(def.type, Color.WHITE)
	var card := UI.card_button(Vector2(280, 290), color)
	card.disabled = true
	card.pressed.connect(_on_card_pressed.bind(id))
	_buttons.append(card)

	var content: VBoxContainer = card.get_meta("content")
	content.add_theme_constant_override("separation", 10)
	content.add_child(UI.label(def.name, 26, color))
	var info := "%s · %s" % [def.type, def.rarity]
	var cap := Upgrades.max_stacks(id)
	if cap > 0:
		info += " · %d/%d" % [_owned.get(id, 0), cap]
	content.add_child(UI.label(info, 15, UI.COLOR_DIM))
	for combo in Upgrades.known_combos_with(id):
		content.add_child(UI.label("◆ " + combo, 16, Upgrades.COLOR_COMBO))
	if Upgrades.describe(id) != "":
		content.add_child(UI.label(Upgrades.describe(id), 17, UI.COLOR_TEXT, true))
	if Upgrades.is_active(id):
		var note := "Use with Space, click or gamepad A"
		if _active_id != "":
			note += "\nReplaces " + Upgrades.ALL[_active_id].name
		content.add_child(UI.label(note, 14, color, true))
	return card


func _on_card_pressed(id: String) -> void:
	for b in _buttons:
		b.disabled = true          # no double picks
	if _reroll_button != null:
		_reroll_button.disabled = true
	picked.emit(id)
	queue_free()
