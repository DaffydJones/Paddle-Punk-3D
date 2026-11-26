extends RefCounted
## Shared look for menu cards (upgrade picks, run map): dark panels with a
## neon border and glow, matching the game's neon-on-black style.

const COLOR_PANEL := Color(0.04, 0.03, 0.08)
const COLOR_TEXT := Color(0.92, 0.92, 0.98)
const COLOR_DIM := Color(1, 1, 1, 0.55)
const COLOR_BOSS := Color(1.0, 0.3, 0.3)


## `border` = line width; `fill` (0..1) tints the inside with the colour.
static func card_style(color: Color, border: int, fill: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COLOR_PANEL.lerp(color, fill)
	sb.border_color = color
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(color, 0.25 + fill)
	sb.shadow_size = 6 + border * 2
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


## Apply the full set of card states to a Button.
static func style_button(b: Button, color: Color) -> void:
	b.add_theme_stylebox_override("normal", card_style(color, 2, 0.0))
	b.add_theme_stylebox_override("disabled", card_style(color, 2, 0.0))
	b.add_theme_stylebox_override("hover", card_style(color, 3, 0.10))
	b.add_theme_stylebox_override("pressed", card_style(color, 4, 0.25))
	b.add_theme_stylebox_override("focus", card_style(color, 4, 0.15))


static func label(text: String, size: int, color: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A Button whose content is a vertical stack of labels (Buttons can't lay
## out rich content on their own). Returns the button; add labels to
## `button.get_meta("content")`.
static func card_button(size: Vector2, color: Color) -> Button:
	var b := Button.new()
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_ALL
	style_button(b, color)
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(content)
	b.set_meta("content", content)
	return b


## A non-interactive card (for map steps that can't be chosen).
static func card_panel(size: Vector2, color: Color, fill := 0.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = size
	p.add_theme_stylebox_override("panel", card_style(color, 2, fill))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	p.add_child(content)
	p.set_meta("content", content)
	return p


## A focusable menu button in the neon style (title, pause, settings).
static func menu_button(text: String, color: Color, size := Vector2(260, 50), font_size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", font_size)
	for st in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(st, color)
	style_button(b, color)
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	return b


## A full-screen dimmed backdrop with a centred column, for menu screens.
## Returns the column (a VBoxContainer) to fill.
static func menu_column(layer: CanvasLayer, dim_alpha := 0.88, separation := 14) -> VBoxContainer:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, dim_alpha)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", separation)
	center.add_child(column)
	return column
