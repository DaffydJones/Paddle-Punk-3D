extends CanvasLayer
## Settings screen, opened from the title or the pause menu: volumes,
## fullscreen, screen shake, reduce flashing, design info (FULL / HIDDEN), the
## Art lab (asset packs under test) and the controls.
## Edits the `settings` dictionary it's given in place and emits `changed`
## after every edit (main.gd applies and saves); emits `closed` on Back / Esc.
## Keeps working while the game is paused.

signal changed
signal closed

const UI := preload("res://ui_style.gd")
const Settings := preload("res://settings.gd")
const COLOR_HEAD := Color(0.2, 0.95, 1.0)
const CONTROLS := [
	["Move", "W / S, ↑ / ↓, left stick, d-pad, mouse or touch"],
	["Active upgrade", "Space, Shift, left click, gamepad A or RB, or a second finger"],
	["Pause", "Esc, gamepad Start"],
	["Versus", "player 1: W / S or 1st gamepad · player 2: ↑ / ↓ or 2nd gamepad"],
	["Menus", "arrow keys + Enter, gamepad, or mouse"],
]

var _settings: Dictionary
var _back: Button
var lab_only := false              # the Art lab sub-screen (asset packs under test)

## Art lab (2026-12 art pass): itch.io packs under test, switchable in play.
## Each row: settings key, name, then [id, label] options (ids in sfx.gd).
const LAB_ROWS := [
	["sfx_pack", "Game sounds", [["synth", "Synth (built in)"], ["circuit_neon", "Circuit Neon"],
			["neon_arcade", "Neon Arcade Synth"]]],
	["ui_sounds", "Menu sounds", [["off", "Off"], ["jdsherbert", "Sci-Fi UI (JDSherbert)"],
			["neon_arcade", "Neon Arcade Synth"]]],
	["music_pack", "Music", [["original", "Original (built in)"], ["janevo", "Synthwave & Retrowave (Janevo)"],
			["circuit_neon", "Circuit Neon"]]],
	["arena", "Arena floor", [["blender", "Blender floors + rails"], ["classic", "Classic grid"]]],
	["marks", "Opponents", [["blender", "Blender paddles + walls"], ["classic", "Classic"]]],
	["effects", "Effects", [["blender", "Blender bursts + sparks"], ["classic", "Classic"]]],
	["paddle_art", "Your paddle & ball", [["classic", "Classic"], ["blender", "Blender"]]],
	["ui_art", "Menus and HUD", [["blender", "Chrome and neon (Blender)"], ["classic", "Classic flat"]]],
]


## `settings`: {master, sfx, music, shake (0..1), fullscreen, reduce_flashing, full_info (bools)}.
func setup(settings: Dictionary) -> void:
	_settings = settings


func _ready() -> void:
	layer = 21 if lab_only else 20  # above the pause menu (the Art lab above Settings)
	process_mode = Node.PROCESS_MODE_ALWAYS

	var column := UI.menu_column(self, 0.94, 10)
	if lab_only:
		_build_lab(column)
		return
	var title := UI.label("SETTINGS", 40, COLOR_HEAD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	var first := _slider_row(grid, "Master volume", "master")
	_slider_row(grid, "Sound effects", "sfx")
	_slider_row(grid, "Music", "music")
	_slider_row(grid, "Screen shake", "shake")
	_toggle_row(grid, "Fullscreen", "fullscreen", "On", "Off")
	_toggle_row(grid, "Reduce flashing", "reduce_flashing", "On (softer flashes)", "Off")
	if not Settings.release:       # release builds always hide design info
		_toggle_row(grid, "Design info", "full_info", "FULL (exact numbers)", "HIDDEN (learn by playing)")

	var controls := UI.label("CONTROLS", 18, COLOR_HEAD)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(controls)
	var cgrid := GridContainer.new()
	cgrid.columns = 2
	cgrid.add_theme_constant_override("h_separation", 28)
	cgrid.add_theme_constant_override("v_separation", 2)
	column.add_child(cgrid)
	for row in CONTROLS:
		cgrid.add_child(UI.label(row[0], 16, UI.COLOR_TEXT))
		cgrid.add_child(UI.label(row[1], 16, UI.COLOR_DIM))

	_back = UI.menu_button("Back", UI.COLOR_TEXT, Vector2(200, 46))
	_back.pressed.connect(_close)
	var lab := UI.menu_button("Art lab  ›", COLOR_HEAD, Vector2(200, 46))
	lab.pressed.connect(_open_lab.bind(lab))
	var back_row := HBoxContainer.new()
	back_row.alignment = BoxContainer.ALIGNMENT_CENTER
	back_row.add_theme_constant_override("separation", 20)
	back_row.add_child(_back)
	back_row.add_child(lab)
	column.add_child(back_row)
	first.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()


## Name, then a 0-100% slider; left / right change it 5% at a time.
func _slider_row(grid: GridContainer, text: String, key: String) -> HSlider:
	var name_label := _name_label(text)
	grid.add_child(name_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = _settings.get(key, 1.0)
	slider.custom_minimum_size = Vector2(300, 28)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_ALL
	UI.style_slider(slider, COLOR_HEAD)
	# The selected slider's name lights up (sliders draw no focus frame).
	slider.focus_entered.connect(func(): name_label.add_theme_color_override("font_color", COLOR_HEAD))
	slider.focus_exited.connect(func(): name_label.add_theme_color_override("font_color", UI.COLOR_TEXT))
	var value := UI.label("", 18, UI.COLOR_TEXT)
	value.custom_minimum_size = Vector2(60, 0)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var show_value := func(v: float): value.text = "%d%%" % roundi(v * 100.0)
	show_value.call(slider.value)
	slider.value_changed.connect(func(v: float):
		_settings[key] = v
		show_value.call(v)
		changed.emit())
	row.add_child(slider)
	row.add_child(value)
	grid.add_child(row)
	return slider


## Name, then a button that flips between two labels.
func _toggle_row(grid: GridContainer, text: String, key: String, on_text: String, off_text: String) -> void:
	grid.add_child(_name_label(text))
	var b := UI.menu_button("", UI.COLOR_TEXT, Vector2(372, 38), 17)
	var show := func(): b.text = on_text if _settings.get(key, false) else off_text
	show.call()
	b.pressed.connect(func():
		_settings[key] = not _settings.get(key, false)
		show.call()
		changed.emit())
	grid.add_child(b)


## The Art lab sub-screen: one row per LAB_ROWS entry, then Back.
func _build_lab(column: VBoxContainer) -> void:
	var title := UI.label("ART LAB", 40, COLOR_HEAD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(UI.title_rule(COLOR_HEAD))
	var note := UI.label("Asset packs being tested for the art pass. Switch them while playing to compare.", 16, UI.COLOR_DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	var first: Button = null
	for row in LAB_ROWS:
		var b := _cycle_row(grid, row[1], row[0], row[2])
		if first == null:
			first = b
	_back = UI.menu_button("Back", UI.COLOR_TEXT, Vector2(200, 46))
	_back.pressed.connect(_close)
	var back_row := CenterContainer.new()
	back_row.add_child(_back)
	column.add_child(back_row)
	first.grab_focus()


func _open_lab(from: Button) -> void:
	var lab = load("res://settings_menu.gd").new()
	lab.setup(_settings)
	lab.lab_only = true
	lab.changed.connect(func(): changed.emit())
	lab.closed.connect(func(): if is_instance_valid(from): from.grab_focus())
	add_child(lab)
	set_process_unhandled_input(false)
	lab.tree_exited.connect(func(): set_process_unhandled_input(true))


## Name, then a button that steps through `options` ([id, label] pairs).
func _cycle_row(grid: GridContainer, text: String, key: String, options: Array) -> Button:
	grid.add_child(_name_label(text))
	var b := UI.menu_button("", UI.COLOR_TEXT, Vector2(372, 38), 17)
	var index := func() -> int:
		for i in options.size():
			if options[i][0] == _settings.get(key, options[0][0]):
				return i
		return 0
	var show := func(): b.text = "%s  ›" % options[index.call()][1]
	show.call()
	b.pressed.connect(func():
		_settings[key] = options[(index.call() + 1) % options.size()][0]
		show.call()
		changed.emit()
		if key == "ui_art":
			_rebuild_lab.call_deferred())   # show the new menu look at once
	grid.add_child(b)
	b.set_meta("key", key)
	return b


## Builds the Art lab again in the menu look just picked, focus kept on
## the "Menus and HUD" row.
func _rebuild_lab() -> void:
	for c in get_children():
		c.queue_free()
	await get_tree().process_frame
	_build_lab(UI.menu_column(self, 0.94, 10))
	for b in find_children("*", "Button", true, false):
		if b.get_meta("key", "") == "ui_art":
			b.grab_focus()


func _name_label(text: String) -> Label:
	var l := UI.label(text, 19, UI.COLOR_TEXT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _close() -> void:
	closed.emit()
	queue_free()
