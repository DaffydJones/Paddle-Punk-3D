extends CanvasLayer
## Floor map shown before every match: Match 1 → Match 2 → Match 3 → Boss.
## Beaten steps show who you beat; the current step offers opponent cards
## to choose from (one card for the boss); later steps are hidden, except
## the boss, who is always shown so you know what's coming.
## Emits `chosen(index)` (into the choices it was given) once and then
## removes itself.

signal chosen(index: int)
signal shop_requested

const Opponents := preload("res://opponents.gd")
const UI := preload("res://ui_style.gd")
const INPUT_DELAY := 0.5           # so a key still held from the last screen can't auto-pick
const CARD_SIZE := Vector2(220, 140)
const COLOR_OPPONENT := Color(1.0, 0.25, 0.75)
const COLOR_COINS := Color(0.45, 1.0, 0.5)

var _floor: int
var _step: int                     # 0..MATCHES_PER_FLOOR (last = boss)
var _beaten: Array                 # opponent ids beaten so far on this floor
var _choices: Array                # opponents offered at the current step (dicts from Opponents.make)
var _coins: int
var _buttons: Array[Button] = []


func setup(floor_number: int, step: int, beaten: Array, choices: Array, coins: int) -> void:
	_floor = floor_number
	_step = step
	_beaten = beaten
	_choices = choices
	_coins = coins


func _ready() -> void:
	layer = 10

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 26)
	center.add_child(column)

	var heading := UI.label("FLOOR %d" % _floor, 40, UI.COLOR_TEXT)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var sub := UI.label("Choose your next opponent", 18, UI.COLOR_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)

	var steps := Opponents.MATCHES_PER_FLOOR + 1
	for i in steps:
		if i > 0:
			var arrow := UI.label("›", 40, Color(1, 1, 1, 0.3))
			arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(arrow)
		row.add_child(_make_step(i, i == steps - 1))

	# Shop: spend coins between matches.
	var shop_row := CenterContainer.new()
	column.add_child(shop_row)
	var shop := Button.new()
	shop.text = "SHOP  ·  %d coins" % _coins
	shop.custom_minimum_size = Vector2(260, 50)
	shop.focus_mode = Control.FOCUS_ALL
	shop.disabled = true
	UI.style_button(shop, COLOR_COINS)
	shop.add_theme_font_size_override("font_size", 18)
	shop.add_theme_color_override("font_color", COLOR_COINS)
	shop.add_theme_color_override("font_focus_color", COLOR_COINS)
	shop.add_theme_color_override("font_hover_color", COLOR_COINS)
	shop.add_theme_color_override("font_disabled_color", Color(COLOR_COINS, 0.4))
	shop.mouse_entered.connect(func(): if not shop.disabled: shop.grab_focus())
	shop.pressed.connect(_on_shop_pressed)
	shop_row.add_child(shop)
	_buttons.append(shop)          # enabled with the cards, focused after them

	await get_tree().create_timer(INPUT_DELAY).timeout
	for b in _buttons:
		b.disabled = false
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


func _make_step(i: int, is_boss_step: bool) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := "BOSS" if is_boss_step else "MATCH %d" % (i + 1)
	var header := UI.label(title, 16, UI.COLOR_BOSS if is_boss_step else UI.COLOR_DIM)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(header)

	if i < _step:
		# Beaten: dim card with the opponent's name.
		var p := UI.card_panel(CARD_SIZE, Color(1, 1, 1, 0.25))
		var content: VBoxContainer = p.get_meta("content")
		content.add_child(UI.label(Opponents.ALL[_beaten[i]].name, 20, Color(1, 1, 1, 0.45)))
		content.add_child(UI.label("Beaten", 15, Color(0.45, 1.0, 0.5, 0.7)))
		col.add_child(p)
	elif i == _step:
		for c in _choices.size():
			col.add_child(_make_choice(_choices[c], c))
	elif is_boss_step:
		# Bosses are announced in advance.
		var boss_id: String = Opponents.FLOOR_BOSS[_floor]
		var p := UI.card_panel(CARD_SIZE, UI.COLOR_BOSS)
		var content: VBoxContainer = p.get_meta("content")
		content.add_child(UI.label(Opponents.ALL[boss_id].name, 20, UI.COLOR_BOSS))
		content.add_child(UI.label(Opponents.ALL[boss_id].twist, 15, UI.COLOR_DIM, true))
		col.add_child(p)
	else:
		var p := UI.card_panel(CARD_SIZE, Color(1, 1, 1, 0.2))
		var q := UI.label("?", 36, Color(1, 1, 1, 0.3))
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.get_meta("content").add_child(q)
		col.add_child(p)
	return col


func _make_choice(def: Dictionary, index: int) -> Button:
	var color := UI.COLOR_BOSS if def.get("boss", false) else COLOR_OPPONENT
	var card := UI.card_button(CARD_SIZE, color)
	card.disabled = true
	var content: VBoxContainer = card.get_meta("content")
	content.add_child(UI.label(def.name, 20, color))
	content.add_child(UI.label(def.twist, 15, UI.COLOR_TEXT, true))
	card.pressed.connect(_on_pressed.bind(index))
	_buttons.append(card)
	return card


func _on_shop_pressed() -> void:
	for b in _buttons:
		b.disabled = true
	shop_requested.emit()
	queue_free()


func _on_pressed(index: int) -> void:
	for b in _buttons:
		b.disabled = true
	chosen.emit(index)
	queue_free()
