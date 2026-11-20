extends CanvasLayer
## "Pick 1 of 3" screen shown after a won match. Works with keyboard
## (arrows/A/D + Enter/Space), gamepad (d-pad/stick + A) and mouse.
## Emits `picked(id)` once and then removes itself.

signal picked(id: String)

const Upgrades := preload("res://upgrades.gd")
const UI := preload("res://ui_style.gd")
const INPUT_DELAY := 0.5           # ignore input briefly so a held key can't auto-pick

var _choices: Array
var _owned: Dictionary
var _title: String
var _active_id: String          # Active currently held ("" = none)
var _buttons: Array[Button] = []


func setup(choices: Array, owned: Dictionary, title: String, active_id := "") -> void:
	_choices = choices
	_owned = owned
	_title = title
	_active_id = active_id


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

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)

	for id in _choices:
		row.add_child(_make_card(id))

	await get_tree().create_timer(INPUT_DELAY).timeout
	for b in _buttons:
		b.disabled = false
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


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
	content.add_child(UI.label(def.desc, 17, UI.COLOR_TEXT, true))
	if Upgrades.is_active(id):
		var note := "Use with Space / gamepad A"
		if _active_id != "":
			note += "\nReplaces " + Upgrades.ALL[_active_id].name
		content.add_child(UI.label(note, 14, color, true))
	return card


func _on_card_pressed(id: String) -> void:
	for b in _buttons:
		b.disabled = true          # no double picks
	picked.emit(id)
	queue_free()
