extends CanvasLayer
## Floor map shown before every step: Match 1 → Match 2 → Match 3 → Shop →
## Boss. Passed steps show who you beat (or the shop you visited); the
## current step offers cards to choose from (opponents, now and then a shop;
## one card for the shop and boss steps); later matches are hidden, but the
## shop and the boss are always shown so you know what's coming.
## Emits `chosen(index)` (into the choices it was given) once and then
## removes itself.

signal chosen(index: int)

const Opponents := preload("res://opponents.gd")
const UI := preload("res://ui_style.gd")
const INPUT_DELAY := 0.5           # so a key still held from the last screen can't auto-pick
const CARD_SIZE := Vector2(180, 140)
const COLOR_OPPONENT := Color(1.0, 0.25, 0.75)
const COLOR_COINS := Color(0.45, 1.0, 0.5)

var _floor: int
var _step: int                     # 0..2 = matches, then Opponents.SHOP_STEP, BOSS_STEP
var _beaten: Array                 # per step passed on this floor: opponent id, or "shop"
var _choices: Array                # cards at the current step: Opponents.make dicts, or {shop = true}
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
	var sub := UI.label("Choose your next step  ·  %d coins" % _coins, 18, UI.COLOR_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)

	var steps := Opponents.BOSS_STEP + 1
	for i in steps:
		if i > 0:
			var arrow := UI.label("›", 40, Color(1, 1, 1, 0.3))
			arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(arrow)
		row.add_child(_make_step(i))

	await get_tree().create_timer(INPUT_DELAY).timeout
	for b in _buttons:
		b.disabled = false
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


func _make_step(i: int) -> Control:
	var is_boss_step := i == Opponents.BOSS_STEP
	var is_shop_step := i == Opponents.SHOP_STEP
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := "BOSS" if is_boss_step else "SHOP" if is_shop_step else "MATCH %d" % (i + 1)
	var header_color := UI.COLOR_BOSS if is_boss_step else COLOR_COINS if is_shop_step else UI.COLOR_DIM
	var header := UI.label(title, 16, header_color)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(header)

	if i < _step:
		# Passed: dim card with the opponent beaten, or the shop visited.
		var passed: String = _beaten[i] if i < _beaten.size() else ""
		var p := UI.card_panel(CARD_SIZE, Color(1, 1, 1, 0.25))
		var content: VBoxContainer = p.get_meta("content")
		if passed == "shop":
			content.add_child(UI.label("Shop", 20, Color(1, 1, 1, 0.45)))
			content.add_child(UI.label("Visited", 15, Color(COLOR_COINS, 0.7)))
		else:
			content.add_child(UI.label(Opponents.ALL[passed].name if passed != "" else "—", 20, Color(1, 1, 1, 0.45)))
			content.add_child(UI.label("Beaten", 15, Color(0.45, 1.0, 0.5, 0.7)))
		col.add_child(p)
	elif i == _step:
		for c in _choices.size():
			col.add_child(_make_choice(_choices[c], c))
	elif is_shop_step:
		var p := UI.card_panel(CARD_SIZE, COLOR_COINS)
		var content: VBoxContainer = p.get_meta("content")
		content.add_child(UI.label("Shop", 20, COLOR_COINS))
		content.add_child(UI.label("Spend coins before the boss", 15, UI.COLOR_DIM, true))
		col.add_child(p)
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
	var shop: bool = def.get("shop", false)
	var color := COLOR_COINS if shop else UI.COLOR_BOSS if def.get("boss", false) else COLOR_OPPONENT
	var card := UI.card_button(CARD_SIZE, color)
	card.disabled = true
	var content: VBoxContainer = card.get_meta("content")
	if shop:
		content.add_child(UI.label("Shop", 20, color))
		var note := "Spend your coins" if _step == Opponents.SHOP_STEP else "Skip this match to shop"
		content.add_child(UI.label(note, 15, UI.COLOR_TEXT, true))
	else:
		content.add_child(UI.label(def.name, 20, color))
		content.add_child(UI.label(def.twist, 15, UI.COLOR_TEXT, true))
	card.pressed.connect(_on_pressed.bind(index))
	_buttons.append(card)
	return card


func _on_pressed(index: int) -> void:
	for b in _buttons:
		b.disabled = true
	chosen.emit(index)
	queue_free()
