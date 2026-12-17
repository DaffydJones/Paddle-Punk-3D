extends CanvasLayer
## Title screen (the main menu), shown when the game starts, after quitting
## a game and from Menu on the game-over screen: Play (to the pre-run
## screen), Skill tree (upgrades and loadout, skill_tree.gd), Compendium, Settings, Quit (not in the web build, where closing
## the tab does that).

signal play
signal skill_tree                  # the skill tree: Upgrades and Loadout tabs
signal compendium                  # everything met, taken and found (compendium.gd)
signal settings_requested
signal classic_toggled             # Classic Mode on / off (the 2D view)
signal quit_game

const UI := preload("res://ui_style.gd")
const Settings := preload("res://settings.gd")
const COLOR_TITLE := Color(0.2, 0.95, 1.0)
const COLOR_SUB := Color(1.0, 0.25, 0.75)
const INPUT_DELAY := 0.3

var _buttons: Array[Button] = []
var _has_saved_run := false


## `has_saved_run`: Play says "Play (continue your run)".
func setup(has_saved_run: bool) -> void:
	_has_saved_run = has_saved_run


func _ready() -> void:
	layer = 10
	var column := UI.menu_column(self, 0.72, 16)   # the attract-mode rally shows through
	var title := UI.label("PADDLE PUNK", 72, COLOR_TITLE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var marquee := UI.title_marquee(title)        # Blender marquee behind it (classic: just the text)
	column.add_child(marquee)
	# Paddle Punk 3D: a magenta neon "3D" tag on the marquee's corner
	# (not in Classic Mode).
	var tag := UI.label("3D", 46, Color(1.0, 0.25, 0.75))
	tag.add_theme_color_override("font_shadow_color", Color(1.0, 0.25, 0.75, 0.6))
	tag.add_theme_constant_override("shadow_outline_size", 16)
	tag.add_theme_constant_override("shadow_offset_x", 0)
	tag.add_theme_constant_override("shadow_offset_y", 0)
	tag.position = Vector2(574, 70)
	tag.rotation = -0.14
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not Settings.classic:
		marquee.add_child(tag)
	var sub := UI.label("every point counts  ·  one loss ends the game  ·  come back stronger", 18, COLOR_SUB)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 0 if UI.art else 18)   # the marquee is taller than the bare title
	column.add_child(gap)
	_add(column, "Play (continue your run)" if _has_saved_run else "Play", UI.COLOR_TEXT, play)
	_add(column, "Skill tree", Color(0.45, 1.0, 0.5), skill_tree)
	_add(column, "Compendium", Color(1.0, 0.85, 0.3), compendium)
	# Settings and Classic Mode share a row (a sixth full-size button would
	# run off the bottom). In Classic Mode the button goes back to 3D.
	var pair := HBoxContainer.new()
	pair.alignment = BoxContainer.ALIGNMENT_CENTER
	pair.add_theme_constant_override("separation", 8)
	_add(pair, "Settings", UI.COLOR_DIM, settings_requested, Vector2(156, 54), 20)
	_add(pair, "3D Mode" if Settings.classic else "Classic Mode", COLOR_SUB, classic_toggled, Vector2(156, 54), 20)
	column.add_child(pair)
	if not OS.has_feature("web"):
		_add(column, "Quit", UI.COLOR_BOSS, quit_game)
	var version := UI.label(str(ProjectSettings.get_setting("application/config/version", "")), 14, UI.COLOR_DIM)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(version)
	for b in _buttons:
		b.disabled = true
	await get_tree().create_timer(INPUT_DELAY).timeout
	for b in _buttons:
		b.disabled = false
	_buttons[0].grab_focus()


func _add(column: BoxContainer, text: String, color: Color, sig: Signal,
		size := Vector2(320, 54), font_size := 24) -> void:
	var b := UI.menu_button(text, color, size, font_size)
	b.pressed.connect(func(): sig.emit())
	if column is HBoxContainer:
		column.add_child(b)        # a pair in one row
	else:
		var row := CenterContainer.new()
		row.add_child(b)
		column.add_child(row)
	_buttons.append(b)


## Give focus back after the settings screen closes.
func refocus() -> void:
	if not _buttons.is_empty():
		_buttons[0].grab_focus()
