extends RefCounted
## Shared look for menu cards (upgrade picks, run map): dark panels with a
## neon border and glow, matching the game's neon-on-black style.
##
## Since 2.1 (Dec 16 2026) the panels, buttons, sliders, backdrops and HUD
## plates are Blender renders (tools/blender/ui_art.py -> assets/art/ui/),
## white and tinted per use. `art` = false (Art lab "Menus and HUD":
## Classic) brings back the flat code-drawn look. Text is always code-drawn.

const COLOR_PANEL := Color(0.04, 0.03, 0.08)
const COLOR_TEXT := Color(0.92, 0.92, 0.98)
const COLOR_DIM := Color(1, 1, 1, 0.55)
const COLOR_BOSS := Color(1.0, 0.3, 0.3)


const Settings := preload("res://settings.gd")
static var art := true             # Blender UI art on (Art lab "Menus and HUD")
const ART_DIR := "res://assets/art/ui/"
const ART_PAD := 10                 # glow round a panel's body (ui_art.py PANEL_PAD)
const ART_MARGIN := 22              # 9-slice corner: pad + chamfer + rim
const MENU_DIM_3D := 0.62          # 3D: menus dim the live arena at most this much
const BACKDROP_LIGHT := 0.5        # menu backdrop brightness (text sits on it)
static var _textures := {}


## A texture from assets/art/ui/ (`file` with its extension), loaded once.
static func art_texture(file: String) -> Texture2D:
	if not _textures.has(file):
		_textures[file] = load(ART_DIR + file)
	return _textures[file]


## `border` = line width; `fill` (0..1) tints the inside with the colour.
## With the Blender art: the plain frame, the lit one (hover / focus, or a
## border of 3+) or the pressed one (fill 0.2+), tinted `color`.
static func card_style(color: Color, border: int, fill: float) -> StyleBox:
	if not art:
		return flat_style(color, border, fill)
	var sb := StyleBoxTexture.new()
	var file := "ui_panel.png"
	if fill >= 0.2:
		file = "ui_panel_press.png"
	elif border >= 3:
		file = "ui_panel_hot.png"
	sb.texture = art_texture(file)
	sb.set_texture_margin_all(ART_MARGIN)
	sb.set_expand_margin_all(ART_PAD)
	sb.modulate_color = color
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


## The classic flat card (before the Blender art).
static func flat_style(color: Color, border: int, fill: float) -> StyleBoxFlat:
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


## Fonts (all SIL Open Font License, in fonts/): Exo 2 for all text, set as
## the default by use_fonts(); Neon Sans (GGBotNet) for titles and headings.
## Orbitron, the old display font, stays in fonts/: point DISPLAY_FONT back at
## it to compare.
const DISPLAY_FONT := "res://fonts/NeonSans.ttf"
const DISPLAY_SIZE := 36           # labels this big or bigger use the display font
static var _display: Font
static var _display_small: Font   # Orbitron: neon labels under SMALL_DISPLAY_SIZE (Neon Sans's thin tubes blur there)
const SMALL_DISPLAY_SIZE := 24
static var _numbers: Font         # Exo 2 extra-bold: the score digits (Orbitron's 0 is slashed)


## Makes Exo 2 the default font for every Control. Call once at startup,
## before any text is made. Glyphs it lacks (arrows) fall back to Godot's.
static func use_fonts() -> void:
	if _display != null:
		return
	var old := ThemeDB.fallback_font
	var body := _font("res://fonts/Exo2.ttf", 500, old)
	ThemeDB.fallback_font = body
	ThemeDB.get_default_theme().default_font = body
	_display = _font(DISPLAY_FONT, 700, old)   # Neon Sans has one weight; the wght axis is ignored
	_display_small = _font("res://fonts/Orbitron.ttf", 700, old)
	_numbers = _font("res://fonts/Exo2.ttf", 800, old)


static func _font(path: String, weight: int, fallback: Font) -> Font:
	var f := FontVariation.new()
	f.base_font = load(path)
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	if fallback != null:
		f.fallbacks = [fallback]
	return f


## The score-digit font, or null before use_fonts().
static func numbers_font() -> Font:
	return _numbers


## Gives a big label the display font.
static func display(c: Control, size: int) -> void:
	if size >= DISPLAY_SIZE and _display != null:
		c.add_theme_font_override("font", _display)


## A centred title in the display font with a neon glow in its own colour
## (wheel card names, step headers): Neon Sans from SMALL_DISPLAY_SIZE up,
## Orbitron below it. Used at any size, unlike label().
static func neon_label(text: String, size: int, color: Color, glow := 6, wrap := true) -> Label:
	var l := label(text, size, color, wrap)
	if _display != null:
		l.add_theme_font_override("font", _display if size >= SMALL_DISPLAY_SIZE else _display_small)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(color, 0.22 * color.a))
	l.add_theme_constant_override("shadow_outline_size", glow)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	return l


static func label(text: String, size: int, color: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	display(l, size)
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
## Returns the column (a VBoxContainer) to fill. `scenic` = false keeps the
## game visible behind the dim (pause): only the frame is added.
static func menu_column(layer: CanvasLayer, dim_alpha := 0.88, separation := 14, scenic := true) -> VBoxContainer:
	backdrop(layer, dim_alpha, scenic)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", separation)
	center.add_child(column)
	return column


## The screen behind a menu: a dark dim (classic), or with the Blender art
## the menu backdrop (a metal floor running to a neon horizon) at the dim's
## strength, so an attract rally still shows through, and the chrome corner
## frame on top. `scenic` = false: dim and frame only.
## 3D: the live arena (with the demo rally and a drifting camera) is the
## scenery now, so the painted menu backdrop is left out and the dim is
## capped at MENU_DIM_3D so the arena shows through.
static func backdrop(parent: Node, dim_alpha: float, scenic := true) -> void:
	var classic: bool = Settings.classic   # Classic Mode: the 2D menus as they were
	if scenic and not classic:
		dim_alpha = minf(dim_alpha, MENU_DIM_3D)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, dim_alpha)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(dim)
	if not art:
		return
	for file in (["menu_backdrop.webp", "menu_frame.png"] if scenic and classic else ["menu_frame.png"]):
		var t := TextureRect.new()
		t.texture = art_texture(file)
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if file.ends_with(".webp"):
			t.modulate = Color(BACKDROP_LIGHT, BACKDROP_LIGHT, BACKDROP_LIGHT, dim_alpha)
		parent.add_child(t)


## A neon rail with chrome end caps, for under a screen title (Blender
## art); an empty spacer in the classic look.
static func title_rule(color: Color, width := 320.0) -> Control:
	var row := CenterContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not art:
		return row
	var t := TextureRect.new()
	t.texture = art_texture("ui_rule.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.custom_minimum_size = Vector2(width, 14.0)
	t.modulate = color
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(t)
	return row


## Slider look: a chrome track with a lit groove (filled part in `color`)
## and a chrome knob with a neon ring. Classic: Godot's default slider.
static func style_slider(s: HSlider, color: Color) -> void:
	if not art:
		return
	var track := func(c: Color) -> StyleBoxTexture:
		var sb := StyleBoxTexture.new()
		sb.texture = art_texture("ui_slider.png")
		sb.set_texture_margin_all(6)
		sb.texture_margin_left = 8
		sb.texture_margin_right = 8
		sb.modulate_color = c
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		return sb
	s.add_theme_stylebox_override("slider", track.call(Color(0.55, 0.55, 0.65)))
	s.add_theme_stylebox_override("grabber_area", track.call(color))
	s.add_theme_stylebox_override("grabber_area_highlight", track.call(color.lightened(0.25)))
	s.add_theme_icon_override("grabber", art_texture("ui_grabber.png"))
	s.add_theme_icon_override("grabber_highlight", art_texture("ui_grabber_hot.png"))
	s.add_theme_icon_override("grabber_disabled", art_texture("ui_grabber.png"))


## The marquee behind the game's name on the title screen (Blender art), with
## `title` centred on it. Classic: just the title.
static func title_marquee(title: Label) -> Control:
	if not art:
		return title
	var box := Control.new()
	box.custom_minimum_size = Vector2(640, 126)   # title_plate.png is 760 x 150 at 2x
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := TextureRect.new()
	plate.texture = art_texture("title_plate.png")
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_SCALE
	plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(plate)
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	return box


## A dark glass plate with a chrome rim that follows a HUD label's text
## (Blender art). Added to the label's parent just before it, so it draws
## underneath. Hidden in the classic look or while the label is empty.
static func hud_plate(label: Label) -> void:
	var plate = load("res://hud_plate.gd").new()
	plate.label = label
	label.get_parent().add_child(plate)
	label.get_parent().move_child(plate, label.get_index())
