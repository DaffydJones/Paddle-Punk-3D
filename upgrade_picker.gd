extends CanvasLayer
## "Pick 1 of 3" screen shown after a won match. Works with keyboard
## (arrows/A/D + Enter/Space), gamepad (d-pad/stick + A) and mouse.
## Emits `picked(id)` once and then removes itself.

signal picked(id: String)

const Upgrades := preload("res://upgrades.gd")
const INPUT_DELAY := 0.5           # ignore input briefly so a held key can't auto-pick

var _choices: Array
var _owned: Dictionary
var _title: String
var _buttons: Array[Button] = []


func setup(choices: Array, owned: Dictionary, title: String) -> void:
	_choices = choices
	_owned = owned
	_title = title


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

	var heading := Label.new()
	heading.text = _title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 36)
	column.add_child(heading)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)

	for id in _choices:
		var card := _make_card(id)
		row.add_child(card)
		_buttons.append(card)

	await get_tree().create_timer(INPUT_DELAY).timeout
	for b in _buttons:
		b.disabled = false
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


func _make_card(id: String) -> Button:
	var def: Dictionary = Upgrades.ALL[id]
	var color: Color = Upgrades.TYPE_COLORS.get(def.type, Color.WHITE)

	var card := Button.new()
	card.custom_minimum_size = Vector2(250, 190)
	card.disabled = true
	card.focus_mode = Control.FOCUS_ALL
	card.add_theme_stylebox_override("normal", _card_style(color, 2, 0.0))
	card.add_theme_stylebox_override("disabled", _card_style(color, 2, 0.0))
	card.add_theme_stylebox_override("hover", _card_style(color, 3, 0.10))
	card.add_theme_stylebox_override("pressed", _card_style(color, 4, 0.25))
	card.add_theme_stylebox_override("focus", _card_style(color, 4, 0.15))
	card.pressed.connect(_on_card_pressed.bind(id))
	card.mouse_entered.connect(card.grab_focus)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)

	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 10)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(text)

	text.add_child(_card_label(def.name, 26, color))
	var info := "%s · %s" % [def.type, def.rarity]
	var cap := Upgrades.max_stacks(id)
	if cap > 0:
		info += " · %d/%d" % [_owned.get(id, 0), cap]
	text.add_child(_card_label(info, 15, Color(1, 1, 1, 0.55)))
	var desc := _card_label(def.desc, 19, Color(0.92, 0.92, 0.98))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(desc)
	return card


func _card_label(s: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = s
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Dark card with a neon border in the upgrade type's colour; `fill` tints the inside.
func _card_style(color: Color, border: int, fill: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.03, 0.08).lerp(color, fill)
	sb.border_color = color
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(color, 0.25 + fill)
	sb.shadow_size = 6 + border * 2
	return sb


func _on_card_pressed(id: String) -> void:
	for b in _buttons:
		b.disabled = true          # no double picks
	picked.emit(id)
	queue_free()
