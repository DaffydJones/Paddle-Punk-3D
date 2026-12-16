extends CanvasLayer
## Loop twist pick (DESIGN.md "Loop twists"), after each loop clear: 1 of 3
## twists, names only (the effect is learned in play; design info shows it),
## or Skip for no twist and no bonus. Emits `picked(id)` ("" = skipped) once
## and then removes itself.

signal picked(id: String)

const Twists := preload("res://twists.gd")
const UI := preload("res://ui_style.gd")
const Settings := preload("res://settings.gd")
const INPUT_DELAY := 0.6           # a key held from the last pick can't take a twist

var _choices: Array = []
var _held: Array = []
var _buttons: Array[Button] = []


func setup(choices: Array, held: Array) -> void:
	_choices = choices
	_held = held


func _ready() -> void:
	layer = 10
	var column := UI.menu_column(self, 0.85, 24)
	var title := UI.label("PICK A TWIST", 40, Twists.COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(UI.title_rule(Twists.COLOR))
	var sub := UI.label("It stays for the rest of the game.  Each twist: +%.1f score multiplier" % Twists.MULT,
			18, UI.COLOR_TEXT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	column.add_child(row)
	for id in _choices:
		var card := UI.card_button(Vector2(260, 180), Twists.COLOR)
		var content: VBoxContainer = card.get_meta("content")
		content.add_child(UI.label(Twists.ALL[id].name, 26, Twists.COLOR))
		if Settings.full_info:
			content.add_child(UI.label(Twists.ALL[id].desc, 16, UI.COLOR_TEXT, true))
		card.pressed.connect(_pick.bind(id))
		row.add_child(card)
		_buttons.append(card)
	var skip := UI.menu_button("Skip (no twist, no bonus)", UI.COLOR_DIM, Vector2(320, 44), 18)
	skip.pressed.connect(_pick.bind(""))
	var holder := CenterContainer.new()
	holder.add_child(skip)
	column.add_child(holder)
	_buttons.append(skip)
	if not _held.is_empty():
		var held := UI.label("Twists so far: " + ", ".join(_held.map(func(t): return Twists.ALL[t].name)),
				15, Color(Twists.COLOR, 0.8), true)
		held.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		held.custom_minimum_size.x = 900
		column.add_child(held)
	for b in _buttons:
		b.disabled = true
	await get_tree().create_timer(INPUT_DELAY).timeout
	for b in _buttons:
		b.disabled = false
	_buttons[0].grab_focus()


func _pick(id: String) -> void:
	for b in _buttons:
		b.disabled = true
	picked.emit(id)
	queue_free()
