extends Node
## Tiny built-in synth: generates every sound effect as a short waveform at
## startup, so the game needs no audio files yet. Swap any entry in _ready()
## for a real AudioStream later (e.g. load("res://audio/hit.wav")).

const MIX_RATE := 44100
const ATTACK := 0.004              # seconds of fade-in (avoids clicks)

var _players := {}                 # sound name -> AudioStreamPlayer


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


## Play a sound. pitch 1.0 = as generated; 2.0 = an octave up.
var quiet := false                 # attract mode: the demo rally makes no sound


func play(sound: String, pitch := 1.0) -> void:
	if quiet:
		return
	var player: AudioStreamPlayer = _players.get(sound)
	if player == null:
		return
	player.pitch_scale = pitch
	player.play()


func _add(sound: String, stream: AudioStream) -> void:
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
