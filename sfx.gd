extends Node
## Tiny built-in synth: generates every sound effect as a short waveform at
## startup, so the game needs no audio files yet. Swap any entry in _ready()
## for a real AudioStream later (e.g. load("res://audio/hit.wav")).

const MIX_RATE := 44100
const ATTACK := 0.004              # seconds of fade-in (avoids clicks)

var _players := {}                 # sound name -> AudioStreamPlayer
var _synth := {}                   # sound name -> the built-in synth stream
var _packs := []                  # [game, ui] last applied by set_packs
var _ui_on := false                # a menu sound pack is picked: buttons make sounds
var _steps := {}                   # sound -> [streams]: a pack's rising series (play_step)
var _step_db := {}                 # sound -> volume dB for its series

## Art lab (2026-12 art pass): sound packs from itch.io that can replace the
## synth sounds, picked in Settings > Art lab so they can be compared in play.
## Each entry: game sound name -> [file, volume dB]. The dB evens out loudness
## (loudest 50 ms of each file measured to about -12 dBFS; menu sounds quieter).
## Sounds a pack leaves out keep the synth version. A file can also be a list:
## a rising series played one step at a time (play_step), e.g. a combo count.
##
## Wheel and boss sounds (2.0.11, Dec 16): tick (a card passes the pointer),
## land (the wheel stops), boss_in (a boss is picked), boss_down (a boss is
## beaten, in place of win) and rally (every RALLY_STEP hits in a point,
## rising) are in every pack, synth included.
const GAME_PACKS := {
	"synth": {},
	"circuit_neon": {          # Circuit Neon Audio Pack, Happy Toons Studio (credit appreciated)
		"hit": ["res://assets/sfx/circuit_neon/hit.wav", 0.6],
		"wall": ["res://assets/sfx/circuit_neon/spark.wav", 3.3],
		"save": ["res://assets/sfx/circuit_neon/shield_hit.wav", -1.9],
		"deflect": ["res://assets/sfx/circuit_neon/hit_heavy.wav", -0.3],
		"goal": ["res://assets/sfx/circuit_neon/explosion_small.wav", -0.8],
		"win": ["res://assets/sfx/circuit_neon/level_clear.wav", -4.8],
		"lose": ["res://assets/sfx/circuit_neon/player_death.wav", -0.6],
		"dash": ["res://assets/sfx/circuit_neon/dash.wav", 0.2],
		"pulse": ["res://assets/sfx/circuit_neon/electric_zap.wav", -1.8],
		"charge": ["res://assets/sfx/circuit_neon/bonus_tick.wav", -0.5],
		"split": ["res://assets/sfx/circuit_neon/laser_alt.wav", -2.3],
		"ghost": ["res://assets/sfx/circuit_neon/teleport_out.wav", -2.9],
		"buy": ["res://assets/sfx/circuit_neon/pickup_coin.wav", -3.4],
		"reroll": ["res://assets/sfx/circuit_neon/warp.wav", -1.7],
		"build": ["res://assets/sfx/circuit_neon/teleport_in.wav", -0.9],
		"crack": ["res://assets/sfx/circuit_neon/hit_armor.wav", 1.2],
		"wallbreak": ["res://assets/sfx/circuit_neon/explosion_med.wav", -0.9],
		"phase": ["res://assets/sfx/circuit_neon/alarm_short.wav", -8.3],
		"shield": ["res://assets/sfx/circuit_neon/shield_up.wav", -2.5],
		"beat": ["res://assets/sfx/circuit_neon/round_start.wav", -2.0],
		"secondwind": ["res://assets/sfx/circuit_neon/extra_life.wav", -5.4],
		"tick": ["res://assets/sfx/circuit_neon/bonus_tick.wav", -6.5],
		"land": ["res://assets/sfx/circuit_neon/pickup_gem.wav", -2.4],
		"boss_in": ["res://assets/sfx/circuit_neon/charge_up.wav", -2.6],
		"boss_down": ["res://assets/sfx/circuit_neon/explosion_big.wav", -0.6],
		"rally": ["res://assets/sfx/circuit_neon/one_up.wav", -1.2],
	},
	"neon_arcade": {           # Neon Arcade Synth SFX, Nightknot (credit appreciated)
		"hit": ["res://assets/sfx/neon_arcade/hit_02.wav", 0.5],
		"wall": ["res://assets/sfx/neon_arcade/hit_04.wav", 1.4],
		"save": ["res://assets/sfx/neon_arcade/hit_03.wav", 0.6],
		"deflect": ["res://assets/sfx/neon_arcade/shoot_02.wav", -4.5],
		"goal": ["res://assets/sfx/neon_arcade/explosion_01.wav", -5.2],
		"win": ["res://assets/sfx/neon_arcade/win_jingle.wav", -2.2],
		"lose": ["res://assets/sfx/neon_arcade/lose_jingle.wav", -3.1],
		"dash": ["res://assets/sfx/neon_arcade/dash_01.wav", -2.1],
		"pulse": ["res://assets/sfx/neon_arcade/shoot_01.wav", -4.7],
		"charge": ["res://assets/sfx/neon_arcade/pickup_chain_01.wav", -2.5],
		"split": ["res://assets/sfx/neon_arcade/shoot_03.wav", -4.6],
		"ghost": ["res://assets/sfx/neon_arcade/creature_chirp_03.wav", 1.4],
		"buy": ["res://assets/sfx/neon_arcade/coin.wav", -2.1],
		"reroll": ["res://assets/sfx/neon_arcade/ui_card_flip_01.wav", 0.8],
		"build": ["res://assets/sfx/neon_arcade/power_up_evolve.wav", -0.9],
		"crack": ["res://assets/sfx/neon_arcade/hit_01.wav", 2.0],
		"wallbreak": ["res://assets/sfx/neon_arcade/explosion_02.wav", -5.4],
		"phase": ["res://assets/sfx/neon_arcade/level_up.wav", -0.7],
		"shield": ["res://assets/sfx/neon_arcade/ignite_sparkle.wav", -2.1],
		"beat": ["res://assets/sfx/neon_arcade/ui_tick.wav", 0.0],
		"secondwind": ["res://assets/sfx/neon_arcade/revive.wav", -2.3],
		"tick": ["res://assets/sfx/neon_arcade/ui_tick.wav", -6.0],
		"land": ["res://assets/sfx/neon_arcade/ui_card_flip_01.wav", 0.8],
		"boss_in": ["res://assets/sfx/neon_arcade/boss_appear.wav", -3.8],
		"boss_down": ["res://assets/sfx/neon_arcade/boss_defeat.wav", -4.9],
		"rally": [["res://assets/sfx/neon_arcade/combo_02.wav", "res://assets/sfx/neon_arcade/combo_03.wav",
				"res://assets/sfx/neon_arcade/combo_04.wav", "res://assets/sfx/neon_arcade/combo_05.wav",
				"res://assets/sfx/neon_arcade/combo_06.wav", "res://assets/sfx/neon_arcade/combo_07.wav",
				"res://assets/sfx/neon_arcade/combo_08.wav", "res://assets/sfx/neon_arcade/combo_09.wav",
				"res://assets/sfx/neon_arcade/combo_10.wav", "res://assets/sfx/neon_arcade/combo_11.wav",
				"res://assets/sfx/neon_arcade/combo_12.wav"], -5.4],
	},
}

## Menu sound packs: focus moves (ui_move), presses (ui_select), Back (ui_back),
## a menu screen opening and closing (ui_popup_open / ui_popup_close, 2.0.11),
## plus any game sounds that belong to menus (buy, denied, reroll).
## Menu sounds sit quieter than game sounds (ui_move about -22 dBFS, the
## others about -17.5).
const UI_PACKS := {
	"off": {},
	"jdsherbert": {            # JDSherbert Sci-Fi UI SFX Pack (FULL since 2.0.11): credit required
		"ui_move": ["res://assets/sfx/jdsherbert/cursor_1.wav", 6.4],
		"ui_select": ["res://assets/sfx/jdsherbert/select_1.wav", -3.4],
		"ui_back": ["res://assets/sfx/jdsherbert/cancel_1.wav", 0.5],
		"buy": ["res://assets/sfx/jdsherbert/select_2.wav", 2.3],
		"denied": ["res://assets/sfx/jdsherbert/error_1.wav", 6.2],
		"reroll": ["res://assets/sfx/jdsherbert/swipe_1.wav", 1.7],
		"ui_popup_open": ["res://assets/sfx/jdsherbert/popup_open_1.wav", -0.8],
		"ui_popup_close": ["res://assets/sfx/jdsherbert/popup_close_1.wav", 0.1],
	},
	"neon_arcade": {           # Neon Arcade Synth SFX, Nightknot (credit appreciated)
		"ui_move": ["res://assets/sfx/neon_arcade/ui_tick.wav", -10.0],
		"ui_select": ["res://assets/sfx/neon_arcade/ui_click.wav", -3.6],
		"ui_back": ["res://assets/sfx/neon_arcade/ui_card_flip_02.wav", -1.8],
		"buy": ["res://assets/sfx/neon_arcade/coin.wav", -2.1],
		"reroll": ["res://assets/sfx/neon_arcade/ui_card_flip_01.wav", 0.8],
		"ui_popup_open": ["res://assets/sfx/neon_arcade/ui_card_flip_01.wav", -4.8],
		"ui_popup_close": ["res://assets/sfx/neon_arcade/ui_card_flip_02.wav", -1.8],
	},
}

## Menu screens that play ui_popup_open / ui_popup_close as they open and close.
const POPUP_SCRIPTS := ["res://skill_tree.gd", "res://settings_menu.gd", "res://compendium.gd",
		"res://pause_menu.gd", "res://twist_picker.gd", "res://god_mode.gd"]
const RALLY_STEP := 5              # rally: a step every 5 hits in a point
const PENTATONIC := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]   # semitones, for one-file rally steps


const BUS_SFX := "SFX"
const BUS_MUSIC := "Music"


## Makes the SFX and Music buses (both into Master) if the project has none,
## so each has its own volume in Settings.
static func ensure_buses() -> void:
	for bus_name in [BUS_SFX, BUS_MUSIC]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus_name)
			AudioServer.set_bus_send(i, "Master")


## Volume 0..1 for a bus ("Master", "SFX", "Music"); 0 mutes it.
static func set_volume(bus_name: String, volume: float) -> void:
	var i := AudioServer.get_bus_index(bus_name)
	if i == -1:
		return
	AudioServer.set_bus_mute(i, volume <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(volume, 0.001)))


func _ready() -> void:
	ensure_buses()
	# Each sound: list of [start_hz, end_hz, seconds] segments, a waveform, a volume.
	# Pitch bends downward on most sounds to give a soft synth "bloop" rather
	# than a flat arcade beep.
	_add("hit",     _tone([[880.0, 600.0, 0.09]], "triangle", 0.6))
	_add("wall",    _tone([[520.0, 430.0, 0.06]], "sine", 0.45))
	_add("save",    _tone([[660.0, 700.0, 0.05], [990.0, 1400.0, 0.14]], "square", 0.22))
	_add("deflect", _tone([[240.0, 110.0, 0.10]], "triangle", 0.6))
	_add("goal",    _tone([[720.0, 140.0, 0.45]], "square", 0.18))
	_add("win",     _tone([[523.0, 523.0, 0.1], [659.0, 659.0, 0.1], [784.0, 784.0, 0.1], [1047.0, 1047.0, 0.3]], "triangle", 0.55))
	_add("lose",    _tone([[392.0, 392.0, 0.15], [330.0, 330.0, 0.15], [262.0, 200.0, 0.4]], "triangle", 0.55))
	# Upgrade sounds.
	_add("dash",    _tone([[300.0, 900.0, 0.12]], "sine", 0.45))
	_add("pulse",   _tone([[880.0, 1760.0, 0.07], [1760.0, 1700.0, 0.12]], "square", 0.2))
	_add("charge",  _tone([[600.0, 760.0, 0.05]], "triangle", 0.35))
	_add("denied",  _tone([[150.0, 140.0, 0.06]], "square", 0.12))
	_add("split",   _tone([[1200.0, 700.0, 0.07], [1300.0, 750.0, 0.09]], "triangle", 0.45))
	_add("ghost",   _tone([[1100.0, 300.0, 0.28]], "sine", 0.35))
	_add("buy",     _tone([[1319.0, 1319.0, 0.06], [1760.0, 1760.0, 0.16]], "triangle", 0.45))
	_add("reroll",  _tone([[500.0, 900.0, 0.08], [600.0, 1000.0, 0.08]], "triangle", 0.35))
	_add("build",   _tone([[180.0, 260.0, 0.12], [260.0, 260.0, 0.06]], "square", 0.18))
	_add("crack",   _tone([[700.0, 420.0, 0.06]], "square", 0.16))
	_add("wallbreak", _tone([[520.0, 90.0, 0.3]], "square", 0.2))
	_add("phase",   _tone([[220.0, 220.0, 0.12], [330.0, 330.0, 0.12], [440.0, 445.0, 0.3]], "square", 0.18))
	_add("shield",  _tone([[200.0, 420.0, 0.16]], "square", 0.2))
	_add("beat",    _tone([[1000.0, 980.0, 0.04]], "square", 0.12))   # The Conductor's tempo change
	_add("secondwind", _tone([[392.0, 392.0, 0.12], [523.0, 523.0, 0.12], [784.0, 790.0, 0.35]], "triangle", 0.55))
	# Wheel and boss sounds (2.0.11).
	_add("tick",    _tone([[2400.0, 2200.0, 0.015]], "square", 0.06))
	_add("land",    _tone([[784.0, 784.0, 0.06], [1175.0, 1180.0, 0.18]], "triangle", 0.45))
	_add("boss_in", _tone([[110.0, 110.0, 0.2], [104.0, 104.0, 0.2], [98.0, 60.0, 0.5]], "square", 0.2))
	_add("boss_down", _tone([[523.0, 523.0, 0.08], [659.0, 659.0, 0.08], [784.0, 784.0, 0.08],
			[1047.0, 1047.0, 0.08], [1319.0, 1319.0, 0.08], [1568.0, 1570.0, 0.4]], "triangle", 0.55))
	_add("rally",   _tone([[880.0, 880.0, 0.05], [1320.0, 1325.0, 0.12]], "triangle", 0.35))


## Play a sound. pitch 1.0 = as generated; 2.0 = an octave up.
var quiet := false                 # attract mode: the demo rally makes no sound


func play(sound: String, pitch := 1.0) -> void:
	if quiet and not sound.begins_with("ui_"):   # menu sounds still play over the title demo
		return
	var player: AudioStreamPlayer = _players.get(sound)
	if player == null:
		return
	player.pitch_scale = pitch
	player.play()


## One step of a rising series (`rally`): the pack's own file for that step
## if it has a list, else the single sound pitched up a pentatonic scale.
func play_step(sound: String, step: int) -> void:
	step = maxi(step, 0)
	if _steps.has(sound):
		var series: Array = _steps[sound]
		var p: AudioStreamPlayer = _players.get(sound)
		if p == null or (quiet and not sound.begins_with("ui_")):
			return
		p.stream = series[mini(step, series.size() - 1)]
		p.volume_db = _step_db[sound]
		p.pitch_scale = 1.0
		p.play()
		return
	play(sound, pow(2.0, PENTATONIC[mini(step, PENTATONIC.size() - 1)] / 12.0))


func _add(sound: String, stream: AudioStream) -> void:
	_synth[sound] = stream
	_make_player(sound, stream)


func _make_player(sound: String, stream: AudioStream) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.max_polyphony = 4       # overlapping hits don't cut each other off
	player.bus = BUS_SFX
	add_child(player)
	_players[sound] = player


func _tone(segments: Array, wave: String, volume: float) -> AudioStreamWAV:
	var total := 0
	for seg in segments:
		total += int(seg[2] * MIX_RATE)

	var data := PackedByteArray()
	data.resize(total * 2)
	var idx := 0
	var phase := 0.0
	for seg in segments:
		var n := int(seg[2] * MIX_RATE)
		for i in n:
			var t := float(i) / n
			var freq := lerpf(seg[0], seg[1], t)
			phase = fmod(phase + freq / MIX_RATE, 1.0)
			var v: float
			match wave:
				"square":
					v = 1.0 if phase < 0.5 else -1.0
				"triangle":
					v = 4.0 * absf(phase - 0.5) - 1.0
				_:
					v = sin(phase * TAU)
			# Quick fade-in, then a curved fade-out per segment.
			var env := minf(1.0, i / (ATTACK * MIX_RATE)) * pow(1.0 - t, 1.5)
			data.encode_s16(idx * 2, int(clampf(v * env * volume, -1.0, 1.0) * 32767.0))
			idx += 1

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream


## Art lab: use `game` (a GAME_PACKS key) for game sounds and `ui` (a UI_PACKS
## key) for menu sounds. Unknown keys fall back to the synth / no menu sounds.
func set_packs(game: String, ui: String) -> void:
	if _packs == [game, ui]:
		return
	_packs = [game, ui]
	for sound in _synth:
		var p: AudioStreamPlayer = _players[sound]
		p.stream = _synth[sound]
		p.volume_db = 0.0
	for sound in _players.keys():
		if sound.begins_with("ui_"):
			_players[sound].queue_free()
			_players.erase(sound)
	_steps.clear()
	_step_db.clear()
	var entries: Dictionary = GAME_PACKS.get(game, {}).duplicate()
	entries.merge(UI_PACKS.get(ui, {}), true)    # menu packs win for menu sounds (buy, denied, reroll)
	for sound in entries:
		var file = entries[sound][0]
		if file is Array:
			var series := []
			for f in file:
				var st: AudioStream = load(f)
				if st != null:
					series.append(st)
			if series.is_empty():
				continue
			_steps[sound] = series
			_step_db[sound] = entries[sound][1]
			file = file[0]
		var stream: AudioStream = load(file)
		if stream == null:
			continue
		if not _players.has(sound):
			_make_player(sound, stream)
		var p: AudioStreamPlayer = _players[sound]
		p.stream = stream
		p.volume_db = entries[sound][1]
	_ui_on = UI_PACKS.get(ui, {}).size() > 0
	if _ui_on and not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


## Menu sounds: every Button plays ui_move when it gains focus or the mouse
## enters it, and ui_select (ui_back for "Back") when pressed. Menu screens
## (POPUP_SCRIPTS) play ui_popup_open / ui_popup_close.
func _on_node_added(node: Node) -> void:
	if node is CanvasLayer and node.get_script() != null \
			and node.get_script().resource_path in POPUP_SCRIPTS:
		if _ui_on:
			play("ui_popup_open")
		node.tree_exiting.connect(func(): if _ui_on and is_inside_tree(): play("ui_popup_close"))
		return
	if not node is Button:
		return
	var b := node as Button
	b.focus_entered.connect(func(): if _ui_on: play("ui_move"))
	b.mouse_entered.connect(func(): if _ui_on and not b.disabled: play("ui_move"))
	b.pressed.connect(func(): if _ui_on: play("ui_back" if b.text.strip_edges() == "Back" else "ui_select"))
