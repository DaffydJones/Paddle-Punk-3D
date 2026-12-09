extends CanvasLayer
## Floor map shown before every stop: Match 1 → Match 2 → Fork (Shop or
## Elite) → Match 3 → Shop → Boss (Opponents.STOPS). Passed stops show who you
## beat (or the shop you visited); the current stop offers cards to choose
## from (opponents, now and then a shop; shop or Elite at the fork; one card
## for the shop and boss); later matches are hidden, but the fork, the shop
## and the boss are always shown so you know what's coming.
## Emits `chosen(index)` (into the choices it was given) once and then
## removes itself.

signal chosen(index: int)

const Opponents := preload("res://opponents.gd")
const UI := preload("res://ui_style.gd")
const Settings := preload("res://settings.gd")
const INPUT_DELAY := 0.5           # so a key still held from the last screen can't auto-pick
const CARD_SIZE := Vector2(150, 140)
const CARD_PADDING := 32.0         # card_button's margins, top + bottom
const COLOR_OPPONENT := Color(1.0, 0.25, 0.75)
const COLOR_COINS := Color(0.45, 1.0, 0.5)
const Events := preload("res://events.gd")

var _floor: int
var _step: int                     # index into Opponents.STOPS
var _beaten: Array                 # per stop passed on this floor: opponent name, or "shop"
var _choices: Array                # cards at the current step: Opponents.make dicts, or {shop = true}
var _coins: int
var _boss: Dictionary              # this floor's boss (Opponents.make_boss)
var _buttons: Array[Button] = []
var _final_floor := Opponents.FINAL_FLOOR   # 3 in a Sprint


func setup(floor_number: int, step: int, beaten: Array, choices: Array, coins: int,
		boss: Dictionary, final_floor := Opponents.FINAL_FLOOR) -> void:
	_final_floor = final_floor
	_boss = boss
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

	var heading := UI.label("FLOOR %d / %d" % [_floor, _final_floor], 40, UI.COLOR_TEXT)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var sub := UI.label("Choose your next step  ·  %d coins" % _coins, 18, UI.COLOR_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)

	for i in Opponents.STOPS.size():
		if i > 0:
			var arrow := UI.label("›", 32, Color(1, 1, 1, 0.3))
			arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(arrow)
		row.add_child(_make_step(i))

	await get_tree().create_timer(INPUT_DELAY).timeout
	for b in _buttons:
		b.disabled = false
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


func _make_step(i: int) -> Control:
	var kind: String = Opponents.STOPS[i]
	var is_boss_step := kind == "boss"
	var is_shop_step := kind == "shop"
	var is_fork := kind == "fork"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := "MATCH %d" % Opponents.STOPS.slice(0, i + 1).count("match") if kind == "match" \
			else "SHOP OR ELITE" if is_fork else kind.to_upper()
	var header_color := UI.COLOR_BOSS if is_boss_step else COLOR_COINS if is_shop_step \
			else Opponents.COLOR_ELITE if is_fork else UI.COLOR_DIM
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
		elif passed == "event":
			content.add_child(UI.label("?", 20, Color(1, 1, 1, 0.45)))
			content.add_child(UI.label("Visited", 15, Color(Events.COLOR, 0.7)))
		else:
			content.add_child(UI.label(passed if passed != "" else "—", 20, Color(1, 1, 1, 0.45), true))
			content.add_child(UI.label("Beaten", 15, Color(0.45, 1.0, 0.5, 0.7)))
		col.add_child(p)
	elif i == _step:
		for c in _choices.size():
			col.add_child(_make_choice(_choices[c], c))
	elif is_fork:
		var p := UI.card_panel(CARD_SIZE, Opponents.COLOR_ELITE)
		var content: VBoxContainer = p.get_meta("content")
		content.add_child(UI.label("Shop or Elite", 20, Opponents.COLOR_ELITE, true))
		content.add_child(UI.label("A second shop, or a tough fight for a rare reward", 15, UI.COLOR_DIM, true))
		col.add_child(p)
	elif is_shop_step:
		var p := UI.card_panel(CARD_SIZE, COLOR_COINS)
		var content: VBoxContainer = p.get_meta("content")
		content.add_child(UI.label("Shop", 20, COLOR_COINS))
		content.add_child(UI.label("Spend coins before the boss", 15, UI.COLOR_DIM, true))
		col.add_child(p)
	elif is_boss_step:
		# Bosses are announced in advance.
		var p := UI.card_panel(CARD_SIZE, UI.COLOR_BOSS)
		var content: VBoxContainer = p.get_meta("content")
		content.add_child(UI.label(_boss.name, 20, UI.COLOR_BOSS, true))
		if Settings.full_info:     # hidden info: just the name
			content.add_child(UI.label(_boss.twist, 15, UI.COLOR_DIM, true))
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
	if def.has("event"):
		return _event_card(index)
	var color: Color = COLOR_COINS if shop else UI.COLOR_BOSS if def.get("boss", false) \
			else def.get("color", COLOR_OPPONENT)
	var card := UI.card_button(CARD_SIZE, color)
	card.disabled = true
	var content: VBoxContainer = card.get_meta("content")
	if shop:
		content.add_child(UI.label("Shop", 20, color))
		var kind: String = Opponents.STOPS[_step]
		var note := "Spend your coins" if kind == "shop" else "Shop instead of the Elite" \
				if kind == "fork" else "Skip this match to shop"
		content.add_child(UI.label(note, 15, UI.COLOR_TEXT, true))
	else:
		content.add_child(UI.label(def.name, 20, color, true))
		if Settings.full_info:     # hidden info: just the name
			if def.get("fork", false):
				var reward := "Rare+ pick · +%d coins" % Opponents.FORK_ELITE_COINS
				content.add_child(UI.label(reward, 13, COLOR_COINS, true))
			content.add_child(UI.label(def.twist, 14, UI.COLOR_TEXT, true))
	# Buttons don't grow with their text: Elite cards (longer twists) grow here.
	content.minimum_size_changed.connect(func():
		card.custom_minimum_size.y = maxf(CARD_SIZE.y, content.get_combined_minimum_size().y + CARD_PADDING))
	card.pressed.connect(_on_pressed.bind(index))
	_buttons.append(card)
	return card


## Map event: just a "?" (the event screen says what it is).
func _event_card(index: int) -> Button:
	var card := UI.card_button(CARD_SIZE, Events.COLOR)
	card.disabled = true
	var q := UI.label("?", 48, Events.COLOR)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.get_meta("content").add_child(q)
	card.pressed.connect(_on_pressed.bind(index))
	_buttons.append(card)
	return card


func _on_pressed(index: int) -> void:
	for b in _buttons:
		b.disabled = true
	chosen.emit(index)
	queue_free()
