extends Panel
## A HUD label's backing plate (Blender art, ui_style.gd hud_plate): dark
## glass with a chrome rim, sized to the label's text each frame and drawn
## just under it. Hidden in the classic look and while the label is empty.

const UI := preload("res://ui_style.gd")
const PAD := Vector2(12, 3)

var label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = label.z_index
	var sb := StyleBoxTexture.new()
	sb.texture = UI.art_texture("ui_hud.png")
	sb.set_texture_margin_all(14)
	sb.set_expand_margin_all(6)
	add_theme_stylebox_override("panel", sb)


func _process(_delta: float) -> void:
	var text := label.text.strip_edges()
	visible = UI.art and label.is_visible_in_tree() and text != "" and label.modulate.a > 0.05
	if not visible:
		return
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	var lines := text.split("\n")
	var w := 0.0
	for line in lines:
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	w = minf(w, label.size.x)
	var h := font.get_height(font_size) * lines.size()
	var x := label.position.x
	match label.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_RIGHT:
			x += label.size.x - w
		HORIZONTAL_ALIGNMENT_CENTER:
			x += (label.size.x - w) / 2.0
	position = Vector2(x, label.position.y + (label.size.y - h) / 2.0) - PAD
	size = Vector2(w, h) + PAD * 2.0
	modulate.a = label.modulate.a
