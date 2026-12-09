extends CanvasLayer
## A map event's screen (events.gd): a title, a line of text and a column of
## choices. Changes nothing itself: emits `chosen(id)` and main.gd either
## refreshes it (the Slot Machine, a second step) or closes it.

signal chosen(id: String)

const Events := preload("res://events.gd")
const UI := preload("res://ui_style.gd")
const INPUT_DELAY := 0.4           # the key that picked the "?" card can't also choose

var _title := ""
var _text := ""
var _options: Array = []           # each: {id, label, enabled (default true), color (optional)}
var _column: VBoxContainer
var _list: VBoxContainer
var _text_label: Label
var _ready_for_input := false


func setup(title: String, text: String, options: Array) -> void:
	_title = title
	_text = text
	_options = options


func refresh(text: String, options: Array) -> void:
	_text = text
	_options = options
	if is_inside_tree():
		_rebuild()


func _ready() -> void:
	layer = 10
	_column = UI.menu_column(self, 0.88, 18)
	var title := UI.label(_title.to_upper(), 40, Events.COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(title)
	_text_label = UI.label("", 20, UI.COLOR_TEXT, true)
	_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text_label.custom_minimum_size.x = 760
	_column.add_child(_text_label)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_column.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	scroll.add_child(pad)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_child(_list)
	_rebuild()
	await get_tree().create_timer(INPUT_DELAY).timeout
	_ready_for_input = true
	_rebuild()


func _rebuild() -> void:
	_text_label.text = _text
	for c in _list.get_children():
		c.queue_free()
	var first: Button = null
	for o in _options:
		var color: Color = o.get("color", UI.COLOR_DIM if o.id == "walk" else Events.COLOR)
		var b := UI.menu_button(o.label, color, Vector2(520, 46), 19)
		b.disabled = not _ready_for_input or not o.get("enabled", true)
		if b.disabled and _ready_for_input:
			b.modulate.a = 0.45
		b.pressed.connect(_on_pressed.bind(o.id))
		_list.add_child(b)
		if first == null and not b.disabled:
			first = b
	if first != null:
		first.grab_focus.call_deferred()


func _on_pressed(id: String) -> void:
	if not _ready_for_input:
		return
	chosen.emit(id)
