extends CanvasLayer
## The opponent wheel (DESIGN.md "The spinning wheel", 2.0): a horizontal
## reel of opponent cards scrolls across the screen and stops on your next
## opponent. Press (Space, Enter, click, gamepad A) to stop it; it then
## slows down over about a second, so where it lands is mostly luck. Left
## alone it stops by itself after AUTO_STOP seconds. Once it has landed:
## Fight, Respin (charges from the skill tree) or Nudge (one card left or
## right, once a floor, from the skill tree).
## Cards show names and the live paddle preview only (with design info on,
## the twist line too). With `sfx` set (main.gd) it ticks as each card
## passes the pointer and plays "land" when it stops. Emits respin_used / nudge_used when a charge is
## spent and `chosen(index)` (into the cards it was given) once, then
## removes itself.

signal chosen(index: int)
signal respin_used
signal nudge_used

const UI := preload("res://ui_style.gd")
const Settings := preload("res://settings.gd")
const Opponents := preload("res://opponents.gd")
const MapIcon := preload("res://map_icon.gd")
const CARD_SIZE := Vector2(200, 210)
const STEP := 228.0                # card width + gap
const SPIN_SPEED := 16.0           # cards per second at full spin (Dave: faster, Dec 11)
const SPIN_UP := 0.5               # seconds to reach full spin
const AUTO_STOP := 7.0             # Dave's call (Dec 11)
const SLOW_TIME := 4.0             # seconds from the press to a full stop (about; Dave: gradual)
const CONFIRM_DELAY := 0.35        # after it lands, so the stopping press can't also start the fight
const REEL_Y := 214.0
const COLOR_OPPONENT := Color(1.0, 0.25, 0.75)
const COLOR_BONUS := Color(0.3, 1.0, 0.8)

enum Phase { SPINNING, STOPPING, LANDED, DONE }

var _cards: Array = []             # Opponents.make dicts, or {cabinet = true}
var _title := ""
var _subtitle := ""
var _respins := 0
var _nudge := false
var _forced := -1                  # daily run: the card index it must land on (-1 = your press decides)
var _boss := false

var _phase := Phase.SPINNING
var _pos := 0.0                    # reel position, in cards (card i is centred at i)
var _speed := 0.0
var _clock := 0.0                  # seconds since this spin started
var _stop_from := 0.0
var _stop_to := 0.0
var _stop_time := 0.0
var _stop_t := 0.0
var _landed_at := 0.0
var arena: Node = null             # Paddle Punk 3D: the reel turns on a drum over the arena
var sfx: Node = null               # main.gd's sfx.gd: tick and land sounds
var _last_tick := 0                # card index last under the pointer (for ticks)
var _strip: Control
var _slots: Array = []             # [card control, card index]
var _buttons: HBoxContainer
var _fight: Button
var _respin_button: Button
var _nudge_left: Button
var _nudge_right: Button
var _hint: Label


## `cards`: what the wheel holds; `forced`: the index to land on (a daily
## run, so everyone meets the same opponents), or -1.
func setup(cards: Array, title: String, subtitle: String, respins: int, nudge: bool,
		forced := -1, boss := false) -> void:
	_cards = cards
	_title = title
	_subtitle = subtitle
	_respins = respins
	_nudge = nudge
	_forced = forced
	_boss = boss


func _ready() -> void:
	layer = 10
	UI.backdrop(self, 0.93 if arena == null else 0.3)
	if arena != null:
		# Dark bands top and bottom (over the match HUD), so the title reads
		# and the arena shows through the middle.
		for band in [[0.0, 190.0, false], [520.0, 128.0, true]]:
			var g := Gradient.new()
			g.set_color(0, Color(0.0, 0.0, 0.03, 0.0 if band[2] else 0.94))
			g.set_color(1, Color(0.0, 0.0, 0.03, 0.94 if band[2] else 0.0))
			var gt := GradientTexture2D.new()
			gt.gradient = g
			gt.fill_from = Vector2(0, 0)
			gt.fill_to = Vector2(0, 1)
			var r := TextureRect.new()
			r.texture = gt
			r.position = Vector2(0, band[0])
			r.size = Vector2(1152, band[1])
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(r)

	var title := UI.neon_label(_title, 40, UI.COLOR_BOSS if _boss else Color(0.2, 0.95, 1.0), 6, false)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 34)
	title.size = Vector2(1152, 56)
	add_child(title)
	var sub := UI.label(_subtitle, 18, UI.COLOR_DIM, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(80, 100)
	sub.size = Vector2(992, 90)
	add_child(sub)

	var clip := Control.new()
	clip.clip_contents = true
	clip.position = Vector2(0, REEL_Y - 20)
	clip.size = Vector2(1152, CARD_SIZE.y + 40)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if arena != null:
		# 3D: the strip is drawn off screen and wrapped round the arena's drum.
		var vp := SubViewport.new()
		vp.size = Vector2i(clip.size) * 2
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
		add_child(vp)
		vp.canvas_transform = Transform2D().scaled(Vector2(2, 2))
		clip.position = Vector2.ZERO
		vp.add_child(clip)
		arena.show_reel(vp.get_texture(), UI.COLOR_BOSS if _boss else Color(1.0, 0.85, 0.3))
		arena.stage = arena.Stage.WHEEL
	else:
		add_child(clip)
	_strip = Control.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_strip)
	var n := _cards.size()
	for i in range(-4, n + 9):
		var idx := posmod(i, n)
		var card := _make_card(_cards[idx])
		card.position = Vector2(i * STEP - CARD_SIZE.x / 2.0, 20)
		_strip.add_child(card)
		_slots.append([card, i])

	# The pointer: two notches above and below the middle card.
	var pointer := _Pointer.new()
	pointer.color = UI.COLOR_BOSS if _boss else Color(1.0, 0.85, 0.3)
	pointer.position = Vector2(576, REEL_Y)
	pointer.height = CARD_SIZE.y
	add_child(pointer)

	_hint = UI.label("", 18, UI.COLOR_TEXT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(0, REEL_Y + CARD_SIZE.y + 46)
	_hint.size = Vector2(1152, 30)
	add_child(_hint)

	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 16)
	_buttons.position = Vector2(0, REEL_Y + CARD_SIZE.y + 86)
	_buttons.size = Vector2(1152, 54)
	add_child(_buttons)
	_nudge_left = UI.menu_button("◀ Nudge", COLOR_BONUS, Vector2(150, 50), 20)
	_nudge_left.pressed.connect(_do_nudge.bind(-1))
	_buttons.add_child(_nudge_left)
	_fight = UI.menu_button("Fight", UI.COLOR_TEXT, Vector2(200, 50), 24)
	_fight.pressed.connect(_confirm)
	_buttons.add_child(_fight)
	_respin_button = UI.menu_button("", Color(1.0, 0.85, 0.3), Vector2(170, 50), 20)
	_respin_button.pressed.connect(_do_respin)
	_buttons.add_child(_respin_button)
	_nudge_right = UI.menu_button("Nudge ▶", COLOR_BONUS, Vector2(150, 50), 20)
	_nudge_right.pressed.connect(_do_nudge.bind(1))
	_buttons.add_child(_nudge_right)
	_pos = randf() * n
	_start_spin()


func _exit_tree() -> void:
	if arena != null:
		arena.hide_reel()
		if arena.stage == arena.Stage.WHEEL:
			arena.stage = arena.Stage.DRIFT


func _start_spin() -> void:
	_phase = Phase.SPINNING
	_clock = 0.0
	_speed = 0.0
	_buttons.visible = false
	_hint.text = "Press Space, Enter or click to stop the wheel"
	for s in _slots:
		s[0].scale = Vector2.ONE
		s[0].modulate = Color.WHITE


func _process(delta: float) -> void:
	match _phase:
		Phase.SPINNING:
			_clock += delta
			_speed = SPIN_SPEED * minf(_clock / SPIN_UP, 1.0)
			_pos += _speed * delta
			if _clock >= AUTO_STOP:
				stop()
		Phase.STOPPING:
			_stop_t = minf(_stop_t + delta, _stop_time)
			var k := _stop_t / _stop_time
			_pos = lerpf(_stop_from, _stop_to, 1.0 - pow(1.0 - k, 3.0))
			if _stop_t >= _stop_time:
				_land()
	if _phase != Phase.LANDED and sfx != null:
		var card := posmod(floori(_pos + 0.5), _cards.size())
		if card != _last_tick:
			_last_tick = card
			sfx.play("tick")
	_place()


## Wraps the reel position and moves the strip so card `_pos` sits under the pointer.
func _place() -> void:
	var n := _cards.size()
	if _phase == Phase.SPINNING and _pos >= n:
		_pos -= n
	_strip.position.x = 576.0 - fposmod(_pos, n) * STEP


## Stop the wheel: from its current speed it slows down gradually (a cubic
## ease, so the last cards crawl by) over about SLOW_TIME seconds, halting on
## a card (the forced one on a daily run). The ease's start speed matches the
## spin, so the press never jerks the reel.
func stop() -> void:
	if _phase != Phase.SPINNING:
		return
	var n := _cards.size()
	var v := maxf(_speed, 4.0)
	var t := SLOW_TIME * randf_range(0.85, 1.15)
	var to := roundf(_pos + v * t / 3.0)
	if _forced >= 0:
		while posmod(int(to), n) != _forced:
			to += 1.0
	_stop_from = _pos
	_stop_to = to
	_stop_time = 3.0 * (to - _pos) / v
	_stop_t = 0.0
	_phase = Phase.STOPPING


func _land() -> void:
	_phase = Phase.LANDED
	_landed_at = Time.get_ticks_msec() / 1000.0
	if sfx != null:
		sfx.play("land")
	_pos = fposmod(_stop_to, _cards.size())
	_highlight()
	_buttons.visible = true
	_respin_button.text = "Respin (%d)" % _respins
	_respin_button.visible = _respins > 0
	_nudge_left.visible = _nudge and _forced < 0
	_nudge_right.visible = _nudge and _forced < 0
	_hint.text = "%s  ·  Space to fight" % _landed_card_name()
	_fight.grab_focus()


func landed_index() -> int:
	return posmod(int(roundf(_pos)), _cards.size())


func _landed_card_name() -> String:
	var c: Dictionary = _cards[landed_index()]
	return "Arcade Cabinet" if c.get("cabinet", false) else str(c.get("name", "?"))


func _highlight() -> void:
	for s in _slots:
		var on: bool = absf(s[1] - fposmod(_pos, _cards.size())) < 0.5
		s[0].pivot_offset = CARD_SIZE / 2.0
		s[0].scale = Vector2.ONE * (1.08 if on else 1.0)
		s[0].modulate = Color.WHITE if on else Color(1, 1, 1, 0.45)


func _do_respin() -> void:
	if _phase != Phase.LANDED or _respins <= 0:
		return
	_respins -= 1
	respin_used.emit()
	_start_spin()


func _do_nudge(dir: int) -> void:
	if _phase != Phase.LANDED or not _nudge:
		return
	_nudge = false
	nudge_used.emit()
	_nudge_left.visible = false
	_nudge_right.visible = false
	_stop_from = _pos
	_stop_to = _pos + dir
	_stop_time = 0.3
	_stop_t = 0.0
	_phase = Phase.STOPPING


func _confirm() -> void:
	if _phase != Phase.LANDED or Time.get_ticks_msec() / 1000.0 - _landed_at < CONFIRM_DELAY:
		return
	_phase = Phase.DONE
	chosen.emit(landed_index())
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	var press: bool = event.is_action_pressed("ui_accept") \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed)
	if _phase == Phase.SPINNING and press:
		get_viewport().set_input_as_handled()
		stop()
	elif _phase == Phase.LANDED and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_do_respin()
		elif event.keycode == KEY_LEFT or event.keycode == KEY_A:
			_do_nudge(-1)
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			_do_nudge(1)


func _make_card(def: Dictionary) -> Control:
	var cabinet: bool = def.get("cabinet", false)
	var color: Color = COLOR_BONUS if cabinet else (UI.COLOR_BOSS if def.get("boss", false) \
			else def.get("color", COLOR_OPPONENT))
	var card := UI.card_panel(CARD_SIZE, color, 0.12)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var content: VBoxContainer = card.get_meta("content")
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	if cabinet:
		content.add_child(MapIcon.make("star", color))
		content.add_child(UI.neon_label("Arcade Cabinet", 17, color))
		if Settings.full_info:
			content.add_child(_note("Bonus: a 20 s rally for score, then spin again"))
	else:
		content.add_child(MapIcon.paddle(def))
		content.add_child(UI.neon_label(def.name, 17, color))
		if Settings.full_info:     # hidden info: just the name
			content.add_child(_note(def.get("twist", "")))
	return card


func _note(text: String) -> Label:
	var l := UI.label(text, 13, UI.COLOR_TEXT, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## The two notches marking where the wheel stops.
class _Pointer extends Node2D:
	var color := Color.WHITE
	var height := 200.0

	func _draw() -> void:
		var w := 14.0
		draw_colored_polygon(PackedVector2Array([Vector2(-w, -8), Vector2(w, -8), Vector2(0, 10)]), color)
		draw_colored_polygon(PackedVector2Array([Vector2(-w, height + 48), Vector2(w, height + 48),
				Vector2(0, height + 30)]), color)
