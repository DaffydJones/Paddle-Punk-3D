extends CanvasLayer
## Meta shop screen (DESIGN.md "Meta shop"), opened from the pre-run screen
## once it's unlocked: one row per boost with its level, what it gives now
## and next, and a Buy button. Like the run shop it changes nothing itself:
## it emits buy_requested(id) and main.gd calls refresh() with the result.
## Emits `closed` on Back / Esc and then removes itself.

signal buy_requested(id: String)
signal closed

const Meta := preload("res://meta.gd")
const UI := preload("res://ui_style.gd")
const INPUT_DELAY := 0.3
const COLOR_SPARKS := Color(1.0, 0.85, 0.3)
const COLOR_HEAD := Color(0.2, 0.95, 1.0)

var _sparks := 0
var _levels := {}                  # boost id -> level bought
var _accepting_input := false
var _sparks_label: Label
var _grid: GridContainer
var _back: Button
var _focus_id := ""                # keep focus on the row just bought


func setup(sparks: int, levels: Dictionary) -> void:
	_sparks = sparks
	_levels = levels


func refresh(sparks: int, levels: Dictionary) -> void:
	setup(sparks, levels)
	_rebuild()


func _ready() -> void:
	layer = 10
	var column := UI.menu_column(self, 0.9, 14)
	var title := UI.label("META SHOP", 44, COLOR_HEAD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var sub := UI.label("Permanent boosts for every run. Switch them off on the pre-run screen.", 16, UI.COLOR_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)
	_sparks_label = UI.label("", 26, COLOR_SPARKS)
	_sparks_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_sparks_label)

	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 22)
	_grid.add_theme_constant_override("v_separation", 8)
	column.add_child(_grid)

	_back = UI.menu_button("Back", UI.COLOR_TEXT, Vector2(200, 46))
	_back.pressed.connect(_close)
	var back_row := CenterContainer.new()
	back_row.add_child(_back)
	column.add_child(back_row)

	_rebuild()
	await get_tree().create_timer(INPUT_DELAY).timeout
	_accepting_input = true
	_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if _accepting_input and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _rebuild() -> void:
	_sparks_label.text = "%d Sparks" % _sparks
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var focus: Control = null
	for id in Meta.ORDER:
		var def: Dictionary = Meta.BOOSTS[id]
		var level: int = _levels.get(id, 0)
		var top := Meta.max_level(id)
		var cost := Meta.next_cost(id, level)

		var name_label := UI.label(def.name, 20, UI.COLOR_TEXT)
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.custom_minimum_size = Vector2(160, 0)
		_grid.add_child(name_label)

		var pips := UI.label("●".repeat(level) + "○".repeat(top - level), 24, COLOR_HEAD)
		pips.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pips.custom_minimum_size = Vector2(90, 0)
		_grid.add_child(pips)

		var effect := "now: none" if level == 0 else "now: " + Meta.describe(id, level)
		if cost >= 0 and id != "head_start":
			effect += "   next: " + Meta.describe(id, level + 1)
		elif cost >= 0:
			effect = Meta.describe(id, 1)
		var effect_label := UI.label(effect, 15, UI.COLOR_DIM)
		effect_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		effect_label.custom_minimum_size = Vector2(440, 0)
		_grid.add_child(effect_label)

		var buy := UI.menu_button("MAXED" if cost < 0 else "%d Sparks" % cost,
				COLOR_SPARKS if cost >= 0 and _sparks >= cost else UI.COLOR_DIM, Vector2(150, 38), 17)
		buy.disabled = not _accepting_input or cost < 0 or _sparks < cost
		buy.pressed.connect(func():
			_focus_id = id
			buy_requested.emit(id))
		_grid.add_child(buy)
		if not buy.disabled and (focus == null or id == _focus_id):
			focus = buy
	_back.disabled = not _accepting_input
	if _accepting_input:
		(focus if focus != null else _back).grab_focus.call_deferred()


func _close() -> void:
	closed.emit()
	queue_free()
