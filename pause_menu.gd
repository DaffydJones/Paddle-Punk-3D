extends CanvasLayer
## Pause menu (Esc / gamepad Start during a match or on the map). The game
## is paused underneath; this keeps running. Emits one of: resumed,
## settings_requested, quit_to_title, quit_game.
## The run is saved between points and at every map stop, so quitting to the
## title loses at most the rally in progress.

signal resumed
signal settings_requested
signal quit_to_title
signal quit_game

const UI := preload("res://ui_style.gd")
const INPUT_DELAY := 0.15          # the Esc that opened it can't also close it

var _buttons: Array[Button] = []
var _column: VBoxContainer
var _ready_for_input := false
var versus := false                # a versus match: nothing to save


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_column = UI.menu_column(self, 0.75, 14, false)   # the game stays visible
	var title := UI.label("PAUSED", 44, UI.COLOR_TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(title)
	_column.add_child(UI.title_rule(UI.COLOR_TEXT, 240))
	_add("Resume", UI.COLOR_TEXT, resumed)
	_add("Settings", UI.COLOR_DIM, settings_requested)
	_add("Quit to title" if versus else "Save and quit to title", UI.COLOR_DIM, quit_to_title)
	if not OS.has_feature("web"):
		_add("Quit game", UI.COLOR_BOSS, quit_game)
	var note := UI.label("Versus matches aren't saved." if versus
			else "Your run is saved: you'll continue from the last point.", 15, UI.COLOR_DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(note)
	_buttons[0].grab_focus()
	await get_tree().create_timer(INPUT_DELAY).timeout
	_ready_for_input = true


func _add(text: String, color: Color, sig: Signal) -> void:
	var b := UI.menu_button(text, color, Vector2(320, 50))
	b.pressed.connect(func(): sig.emit())
	var row := CenterContainer.new()
	row.add_child(b)
	_column.add_child(row)
	_buttons.append(b)


func _unhandled_input(event: InputEvent) -> void:
	if _ready_for_input and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		resumed.emit()


## Give focus back after the settings screen closes.
func refocus() -> void:
	if not _buttons.is_empty():
		_buttons[0].grab_focus()
