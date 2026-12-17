extends Node
## Procedural synthwave (DESIGN.md "Art, audio and feel"), or an itch.io
## music pack under test (PACKS, Settings > Art lab): a calm title track
## and one 8-bar loop per floor, rendered in code like the sound effects, so
## the game ships no audio files. Rendering is spread over frames (a few ms
## each) so it never hitches the game; finished tracks are kept.
##
## want(id) crossfades to a track ("title", "floor1".."floor8", "shop",
## "victory", "game_over", or "" for silence) as soon as it's rendered. bar_position() tells The Conductor
## where the music is, so its tempo switches land on the bar lines.

const RATE := 22050                # mono, 16-bit: plenty for this sound, half the work
const BARS := 8
const FRAME_BUDGET_USEC := 3000    # rendering time per frame during a match
const IDLE_BUDGET_USEC := 10000    # …and on menus and the map, where a slower frame doesn't matter
const CHUNK := 2048                # samples per rendering step (keeps each step well under 1 ms)
const FADE := 1.2                  # crossfade seconds
const BUS := "Music"

# Natural minor scale steps from the root, and chord progressions as scale
# degrees (0 = i). A degree marked major (V) raises its third.
const MINOR := [0, 2, 3, 5, 7, 8, 10]
const PROGRESSIONS := [
	[0, 5, 2, 6],                  # i - VI - III - VII
	[0, 6, 5, 6],                  # i - VII - VI - VII
	[0, 3, 5, 4],                  # i - iv - VI - V
	[5, 6, 0, 0],                  # VI - VII - i - i
]

## Each track: root (MIDI note of the key), bpm, progression, and layers.
## Floors 3-4 are 120 BPM so a bar lasts exactly The Conductor's 2 s beat.
const TRACKS := {
	"title": {root = 57, bpm = 84, prog = 0, drums = false, arp = 1, bass = 0, hats = 0},
	"floor1": {root = 57, bpm = 96, prog = 0, drums = true, arp = 0, bass = 8, hats = 8},
	"floor2": {root = 52, bpm = 100, prog = 1, drums = true, arp = 1, bass = 8, hats = 8},
	"floor3": {root = 50, bpm = 120, prog = 2, drums = true, arp = 1, bass = 8, hats = 8},
	"floor4": {root = 59, bpm = 120, prog = 3, drums = true, arp = 2, bass = 8, hats = 8},
	"floor5": {root = 54, bpm = 108, prog = 0, drums = true, arp = 2, bass = 8, hats = 16},
	"floor6": {root = 48, bpm = 112, prog = 2, drums = true, arp = 2, bass = 16, hats = 16},
	"floor7": {root = 55, bpm = 124, prog = 1, drums = true, arp = 2, bass = 16, hats = 16},
	"floor8": {root = 57, bpm = 128, prog = 3, drums = true, arp = 2, bass = 16, hats = 16},
}

## Art lab (2026-12 art pass): music packs from itch.io, picked in
## Settings > Art lab. "original" is the procedural music below. A pack has
## a title track and a floor playlist: floor N of loop L plays entry
## (L * FINAL_FLOOR + N - 1) % size, so loops cycle through the whole pack.
## Entry: [file, volume dB (evens out loudness), BPM or 0 if unknown]. With
## a known BPM The Conductor follows the music's bars; otherwise its own clock.
const PACKS := {
	"janevo": {               # Synthwave & Retrowave Music Pack, Janevo (credit welcome)
		title = ["res://assets/music/janevo/retrowave_dream.ogg", -5.9, 0],
		floors = [
			["res://assets/music/janevo/synthwave.ogg", -4.1, 0],
			["res://assets/music/janevo/a_retrowave.ogg", -5.0, 0],
			["res://assets/music/janevo/the_retrowave.ogg", -4.3, 0],
			["res://assets/music/janevo/retrowave.ogg", -4.8, 0],
			["res://assets/music/janevo/at_synthwave.ogg", -4.8, 0],
			["res://assets/music/janevo/on_synthwave.ogg", -6.8, 0],
			["res://assets/music/janevo/cyberpunk_power.ogg", -7.0, 0],
			["res://assets/music/janevo/synthwave_80.ogg", -8.4, 0],
			["res://assets/music/janevo/fast_retrowave.ogg", -4.5, 0],
		],
	},
	"circuit_neon": {         # Circuit Neon Audio Pack, Happy Toons Studio (16-bar loops)
		title = ["res://assets/music/circuit_neon/title_theme.ogg", 3.4, 128],
		shop = ["res://assets/music/circuit_neon/shop_glow.ogg", 3.0, 96],
		victory = ["res://assets/music/circuit_neon/victory_loop.ogg", 4.0, 132],
		game_over = ["res://assets/music/circuit_neon/game_over.ogg", -0.2, 80],
		floors = [
			["res://assets/music/circuit_neon/stage_pulse.ogg", 2.6, 140],
			["res://assets/music/circuit_neon/stage_orbit.ogg", 3.8, 118],
			["res://assets/music/circuit_neon/tension_scan.ogg", 3.7, 100],
			["res://assets/music/circuit_neon/boss_circuit.ogg", 1.8, 160],
		],
	},
}
const FINAL_FLOOR := 3          # floors per loop (Opponents.FINAL_FLOOR)
## Screen tracks a pack may have (2.0.11): the skill tree, and the results
## screen after a won or lost game. Without one, the track named here plays
## (the title music in the skill tree, silence on results, as before).
const SCREEN_FALLBACK := {shop = "title", victory = "", game_over = ""}

var pack := "original"             # Art lab: "original" or a PACKS key
var loop_index := 0                # loops cleared this game (set by main), for pack playlists
var _pack_streams := {}            # file -> loaded stream
var enabled := true                # off in headless runs unless a test turns it on
var in_play := false               # a match is on: keep rendering light
var _cache := {}                   # id -> AudioStreamWAV
var _jobs: Array = []              # tracks being rendered, oldest first
var _players: Array[AudioStreamPlayer] = []
var _tweens := {}                  # player -> its running fade, so a reused player's old fade can't stop it
var _active := 0                   # which player is the current one
var _current := ""                 # id playing (or fading in)
var _wanted := ""                  # id asked for, after SCREEN_FALLBACK
var _asked := ""                   # id asked for, as asked (kept across pack switches)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS    # keeps playing and rendering while paused
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = BUS
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)


## Play this track (crossfading), or "" to fade out. Starts rendering it if
## needed; it starts once ready.
func want(id: String) -> void:
	_asked = id
	if SCREEN_FALLBACK.has(id) and (pack == "original" or not PACKS[pack].has(id)):
		id = SCREEN_FALLBACK[id]
	_wanted = id
	if id == "" or pack != "original" or _cache.has(id):
		_switch()
	elif enabled:
		_queue(id, true)


## Render a track ahead of time (e.g. the next floor's), without playing it.
func prefetch(id: String) -> void:
	if pack == "original" and enabled and TRACKS.has(id) and not _cache.has(id):
		_queue(id, false)


func is_ready(id: String) -> bool:
	return _cache.has(id)


## Where the current track is, in bars since it started (looping every
## BARS), or -1 if no track is playing. For The Conductor.
func bar_position() -> float:
	var p := _players[_active]
	if _current == "" or not p.playing:
		return -1.0
	if pack == "original" and not TRACKS.has(_current):
		return -1.0
	var bpm: float = TRACKS[_current].bpm if pack == "original" else float(_pack_entry(_current)[2])
	if bpm <= 0.0:
		return -1.0
	var t := p.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	return maxf(t, 0.0) * bpm / 240.0


## Art lab: switch music pack ("original" or a PACKS key); the track playing
## now is replaced by the new pack's version.
func set_pack(id: String) -> void:
	if not PACKS.has(id):
		id = "original"
	if id == pack:
		return
	pack = id
	var again := _asked
	_current = "-"                 # force _switch to restart even on the same id
	if again == "":
		_switch()
	else:
		want(again)


## This pack's [file, dB, bpm] for a track id ("title", "floorN").
func _pack_entry(id: String) -> Array:
	var p: Dictionary = PACKS[pack]
	if p.has(id):
		return p[id]
	if not id.begins_with("floor"):
		return p.title
	var floors: Array = p.floors
	return floors[(loop_index * FINAL_FLOOR + int(id.trim_prefix("floor")) - 1) % floors.size()]


func _queue(id: String, urgent: bool) -> void:
	for j in _jobs:
		if j.id == id:
			if urgent:
				_jobs.erase(j)
				_jobs.push_front(j)
			return
	var job := _make_job(id)
	if urgent:
		_jobs.push_front(job)
	else:
		_jobs.append(job)


func _process(_delta: float) -> void:
	if _jobs.is_empty():
		return
	var start := Time.get_ticks_usec()
	var job: Dictionary = _jobs[0]
	if not job.has("started_ms"):
		job.started_ms = Time.get_ticks_msec()
		job.frames = 0
	job.frames += 1
	var budget := FRAME_BUDGET_USEC if in_play else IDLE_BUDGET_USEC
	while Time.get_ticks_usec() - start < budget:
		if _step(job):
			_jobs.pop_front()
			_cache[job.id] = job.stream
			if OS.is_debug_build():
				print("music: %s ready after %d ms (%d frames)" % [job.id, Time.get_ticks_msec() - job.started_ms, job.frames])
			if job.id == _wanted:
				_switch()
			return


func _switch() -> void:
	if _wanted == _current:
		return
	var old := _players[_active]
	_fade(old, -80.0, true)
	_current = _wanted
	if _current == "":
		return
	_active = 1 - _active
	var p := _players[_active]
	var to_db := 0.0
	if pack == "original":
		p.stream = _cache[_current]
	else:
		var e := _pack_entry(_current)
		if not _pack_streams.has(e[0]):
			var st: AudioStream = load(e[0])
			if st is AudioStreamOggVorbis:
				st.loop = true
			_pack_streams[e[0]] = st
		p.stream = _pack_streams[e[0]]
		to_db = e[1]
	p.volume_db = -40.0
	p.play()
	_fade(p, to_db, false)


func _fade(p: AudioStreamPlayer, to_db: float, stop_after: bool) -> void:
	var old: Tween = _tweens.get(p)
	if old != null and old.is_valid():
		old.kill()                 # e.g. a fade-out (and stop) still running on this player
	var tw := create_tween()
	_tweens[p] = tw
	tw.tween_property(p, "volume_db", to_db, FADE)
	if stop_after:
		tw.tween_callback(p.stop)


# --- Rendering ---------------------------------------------------------------

## A render job: the note events for a track, rendered one at a time into a
## float buffer, then converted to a looping 16-bit stream.
func _make_job(id: String) -> Dictionary:
	var spec: Dictionary = TRACKS[id]
	var beat: float = 60.0 / spec.bpm
	var bar := beat * 4.0
	var length := int(round(bar * BARS * RATE))
	var buf := PackedFloat32Array()
	buf.resize(length)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)              # the same track always sounds the same
	return {id = id, spec = spec, buf = buf, length = length, events = _compose(spec, beat),
			next = 0, note = null, out = PackedByteArray(), converted = 0, stream = null,
			rng = rng}


## The track as a list of events: [start_s, length_s, kind, midi_note, gain].
func _compose(spec: Dictionary, beat: float) -> Array:
	var ev := []
	var prog: Array = PROGRESSIONS[spec.prog]
	for bar in BARS:
		var t0 := bar * beat * 4.0
		var degree: int = prog[(bar / 2) % prog.size()]
		var chord := _chord(spec.root, degree, spec.prog == 2 and degree == 4)
		if bar % 2 == 0:
			for n in chord:          # pad: the chord held for two bars
				ev.append([t0, beat * 8.0, "pad", n, 0.10])
		if spec.drums:
			for b in 4:
				ev.append([t0 + b * beat, 0.32, "kick", 0, 0.9])
				if b % 2 == 1:
					ev.append([t0 + b * beat, 0.22, "snare", 0, 0.45])
		var hat_steps: int = spec.hats
		for h in hat_steps:
			var accent := 1.0 if h % (hat_steps / 4) == 0 else 0.6
			ev.append([t0 + h * beat * 4.0 / hat_steps, 0.05, "hat", 0, 0.13 * accent])
		var bass_steps: int = spec.bass
		for s in bass_steps:         # octave-pumping synthwave bass on the root
			var n: int = chord[0] - 24 + (12 if s % 2 == 1 else 0)
			ev.append([t0 + s * beat * 4.0 / bass_steps, beat * 4.0 / bass_steps * 0.9, "bass", n, 0.22])
		if spec.arp > 0:
			var steps := 8 if spec.arp == 1 else 16
			var pattern := [0, 1, 2, 1] if spec.arp == 1 else [0, 1, 2, 0, 2, 1, 2, 1]
			for s in steps:
				var n: int = chord[pattern[s % pattern.size()]] + 12
				ev.append([t0 + s * beat * 4.0 / steps, beat * 4.0 / steps * 0.8, "arp", n, 0.07])
	return ev


## Triad on a scale degree of the minor key; `major` raises the third (V).
func _chord(root: int, degree: int, major: bool) -> Array:
	var notes := []
	for k in [0, 2, 4]:
		var i: int = degree + k
		var n: int = root + MINOR[i % 7] + 12 * (i / 7)
		notes.append(n)
	if major:
		notes[1] += 1
	return notes


## Does one unit of work: up to CHUNK samples of the current note, or a
## stretch of the final 16-bit conversion. Returns true when the track is
## finished. Long notes (pads) take several steps, so no step is slow.
func _step(job: Dictionary) -> bool:
	if job.next < job.events.size():
		var e: Array = job.events[job.next]
		if job.get("note") == null:
			job.note = {pos = 0, n = int(e[1] * RATE), phase = 0.0, phase2 = 0.37, lp = 0.0, prev = 0.0}
		var st: Dictionary = job.note
		var to := mini(st.pos + CHUNK, st.n)
		_render(job, e, st, st.pos, to)
		st.pos = to
		if to >= st.n:
			job.note = null
			job.next += 1
		return false
	if job.converted == 0:
		job.out.resize(job.length * 2)
	var buf: PackedFloat32Array = job.buf
	var out: PackedByteArray = job.out
	var end := mini(job.converted + CHUNK, job.length)
	for i in range(job.converted, end):
		var x := buf[i]
		x = x / (1.0 + absf(x))          # soft clip: no harsh distortion when layers stack
		out.encode_s16(i * 2, int(x * 30000.0))
	job.converted = end
	if end < job.length:
		return false
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = out
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = job.length
	job.stream = s
	job.buf = PackedFloat32Array()   # free the float buffer
	return true


## Adds samples [from, to) of one note to the buffer, wrapping past the loop
## end so tails carry into the start and the loop is seamless. `st` holds the
## note's oscillator and filter state between steps.
func _render(job: Dictionary, e: Array, st: Dictionary, from: int, to: int) -> void:
	var buf: PackedFloat32Array = job.buf
	var length: int = job.length
	var start := int(e[0] * RATE)
	var n: int = st.n
	var kind: String = e[2]
	var gain: float = e[4]
	var freq := 440.0 * pow(2.0, (e[3] - 69) / 12.0)
	var rng: RandomNumberGenerator = job.rng
	var phase: float = st.phase
	var phase2: float = st.phase2
	var lp: float = st.lp
	var prev: float = st.prev
	var inv := 1.0 / RATE
	match kind:
		"kick":
			for i in range(from, to):
				var t := i * inv
				var f := 45.0 + 85.0 * exp(-t * 30.0)
				phase += f * inv
				buf[(start + i) % length] += sin(TAU * phase) * exp(-t * 9.0) * gain
		"snare":
			for i in range(from, to):
				var t := i * inv
				var noise := rng.randf() * 2.0 - 1.0
				phase += 185.0 * inv
				buf[(start + i) % length] += (noise * 0.8 + sin(TAU * phase) * 0.4) * exp(-t * 18.0) * gain
		"hat":
			for i in range(from, to):
				var noise := rng.randf() * 2.0 - 1.0
				var hp := noise - prev                 # crude high-pass: just the hiss
				prev = noise
				buf[(start + i) % length] += hp * exp(-i * inv * 70.0) * gain
		"bass":
			for i in range(from, to):
				phase = fmod(phase + freq * inv, 1.0)
				lp += 0.25 * (2.0 * phase - 1.0 - lp)  # one-pole low-pass: round, not buzzy
				var env := minf(i * inv * 200.0, 1.0) * exp(-i * inv * 4.0)
				buf[(start + i) % length] += lp * env * gain
		"pad":
			var detune := freq * 1.006                 # two slightly detuned saws: wide and soft
			var attack := 0.6 * RATE
			var release := 0.8 * RATE
			for i in range(from, to):
				phase = fmod(phase + freq * inv, 1.0)
				phase2 = fmod(phase2 + detune * inv, 1.0)
				lp += 0.06 * (phase + phase2 - 1.0 - lp)
				var env := minf(i / attack, 1.0) * minf((n - i) / release, 1.0)
				buf[(start + i) % length] += lp * env * gain
		"arp":
			for i in range(from, to):
				phase = fmod(phase + freq * inv, 1.0)
				lp += 0.35 * ((1.0 if phase < 0.5 else -1.0) - lp)
				var env := minf(i * inv * 300.0, 1.0) * exp(-i * inv * 10.0)
				buf[(start + i) % length] += lp * env * gain
	st.phase = phase
	st.phase2 = phase2
	st.lp = lp
	st.prev = prev
