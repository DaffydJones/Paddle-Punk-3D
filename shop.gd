extends CanvasLayer
## Shop between matches (opened from the run map). Shows the current stock
## of upgrades with prices, a Reroll button and a Leave button. It doesn't
## change any run state itself: it asks main.gd via signals, and main.gd
## calls refresh() with the result.

signal buy_requested(id: String)
signal reroll_requested
signal closed

const Upgrades := preload("res://upgrades.gd")
const UI := preload("res://ui_style.gd")
const INPUT_DELAY := 0.3           # so the key that opened the shop can't also buy
const CARD_SIZE := Vector2(260, 290)
const COLOR_COINS := Color(0.45, 1.0, 0.5)
const COLOR_TOO_EXPENSIVE := Color(1.0, 0.4, 0.4)

var _stock: Array                  # upgrade ids; "" = sold
var _coins: int
var _owned: Dictionary
var _active_id: String
var _free_rerolls := 0             # free rerolls left this step (one per heat won)
var _accepting_input := false

var _coins_label: Label
var _row: HBoxContainer
var _reroll_button: Button
var _leave_button: Button


func setup(stock: Array, coins: int, owned: Dictionary, active_id: String, free_rerolls := 0) -> void:
	_stock = stock
	_coins = coins
	_owned = owned
	_active_id = active_id
	_free_rerolls = free_rerolls


## Show new state after a purchase or reroll.
func refresh(stock: Array, coins: int, owned: Dictionary, active_id: String, free_rerolls := 0) -> void:
	setup(stock, coins, owned, active_id, free_rerolls)
	_rebuild()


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
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)

	var heading := UI.label("SHOP", 40, UI.COLOR_TEXT)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	_coins_label = UI.label("", 22, COLOR_COINS)
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_coins_label)

	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 20)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_row)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 20)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(buttons)
	_reroll_button = _small_button("", COLOR_COINS)
	_reroll_button.pressed.connect(func(): reroll_requested.emit())
	buttons.add_child(_reroll_button)
	_leave_button = _small_button("Back to map", UI.COLOR_TEXT)
	_leave_button.pressed.connect(_on_leave)
	buttons.add_child(_leave_button)

	_rebuild()
	await get_tree().create_timer(INPUT_DELAY).timeout
	_accepting_input = true
	_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if _accepting_input and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_leave()


func _rebuild() -> void:
	for c in _row.get_children():
		c.queue_free()
	_coins_label.text = "%d coins" % _coins

	var first_focus: Control = null
	for id in _stock:
		if id == "":
			_row.add_child(_sold_card())
			continue
		var card := _make_card(id)
		_row.add_child(card)
		if first_focus == null and not card.disabled:
			first_focus = card

	if _free_rerolls > 0:
		_reroll_button.text = "Reroll stock (free, %d left)" % _free_rerolls
	else:
		_reroll_button.text = "Reroll stock (%d)" % Upgrades.reroll_cost(_owned.get("bargain", 0))
	_reroll_button.disabled = not _accepting_input \
			or (_free_rerolls == 0 and _coins < Upgrades.reroll_cost(_owned.get("bargain", 0)))
	_leave_button.disabled = not _accepting_input
	if _accepting_input:
		(first_focus if first_focus != null else _leave_button).grab_focus.call_deferred()


func _make_card(id: String) -> Button:
	var def: Dictionary = Upgrades.ALL[id]
	var color: Color = Upgrades.TYPE_COLORS.get(def.type, Color.WHITE)
	var price := Upgrades.price(id, _owned.get("bargain", 0))
	var affordable := _coins >= price
	var card := UI.card_button(CARD_SIZE, color)
	card.disabled = not _accepting_input or not affordable
	card.pressed.connect(func(): buy_requested.emit(id))

	var content: VBoxContainer = card.get_meta("content")
	content.add_child(UI.label(def.name, 24, color))
	var info := "%s · %s" % [def.type, def.rarity]
	var cap := Upgrades.max_stacks(id)
	if cap > 0:
		info += " · %d/%d" % [_owned.get(id, 0), cap]
	content.add_child(UI.label(info, 14, UI.COLOR_DIM))
	for combo in Upgrades.known_combos_with(id):
		content.add_child(UI.label("◆ " + combo, 14, Upgrades.COLOR_COMBO))
	if Upgrades.describe(id) != "":
		content.add_child(UI.label(Upgrades.describe(id), 16, UI.COLOR_TEXT, true))
	if Upgrades.is_active(id) and _active_id != "":
		content.add_child(UI.label("Replaces " + Upgrades.ALL[_active_id].name, 14, color, true))
	var price_label := UI.label("%d coins" % price, 22, COLOR_COINS if affordable else COLOR_TOO_EXPENSIVE)
	content.add_child(price_label)
	if not affordable:
		card.modulate = Color(1, 1, 1, 0.55)
	return card


func _sold_card() -> Control:
	var p := UI.card_panel(CARD_SIZE, Color(1, 1, 1, 0.2))
	var sold := UI.label("SOLD", 28, Color(1, 1, 1, 0.3))
	sold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.get_meta("content").add_child(sold)
	return p


func _small_button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 50)
	b.focus_mode = Control.FOCUS_ALL
	UI.style_button(b, color)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_disabled_color", Color(color, 0.35))
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	return b


func _on_leave() -> void:
	closed.emit()
	queue_free()
