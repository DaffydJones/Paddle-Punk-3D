extends Node2D
## Paddle Punk: player (left) vs. AI (right).
## Everything is drawn with _draw() and moved by hand — no physics engine —
## so the bounce rules are easy to read and tweak.
## Pieces: ball.gd, paddle.gd (one of each in play); sfx.gd (sounds);
## upgrades.gd, opponents.gd, tree.gd (data); wheel.gd, skill_tree.gd
## (screens, styled by ui_style.gd).
##
## Game flow (DESIGN.md "Run structure", 2.0): everything you own is bought
## between games in the skill tree (tree.gd) and set in your loadout. A game:
## each floor is 2 matches, an Elite, then a boss, each opponent picked by
## the spinning wheel. Lose any match -> game over (unless Second Wind): one
## life. Beat the floor 3 boss -> the loop is cleared and starts over at
## floor 1, one heat hotter (arcade loops). Coins pay for every win and are
## kept between games; Sparks drop only from bosses. Every point and win adds
## to the arcade score (scoring.gd).
##
## Upgrade effects are looked up per side (side_stacks) so opponents can own
## upgrades too (The Mirror copies yours; The Gambler gets a random one).

const Upgrades := preload("res://upgrades.gd")
const Opponents := preload("res://opponents.gd")
const TreeData := preload("res://tree.gd")
const Wheel := preload("res://wheel.gd")
const SkillTree := preload("res://skill_tree.gd")
const GodMode := preload("res://god_mode.gd")
const RunSetup := preload("res://run_setup.gd")
const SaveData := preload("res://save_data.gd")
const Paddles := preload("res://paddles.gd")
const VersusSetup := preload("res://versus_setup.gd")
const SteamScript := preload("res://steam.gd")
const Achievements := preload("res://achievements.gd")
const Scoring := preload("res://scoring.gd")
const Settings := preload("res://settings.gd")
const TitleMenu := preload("res://title_menu.gd")
const PauseMenu := preload("res://pause_menu.gd")
const SettingsMenu := preload("res://settings_menu.gd")
const Sfx := preload("res://sfx.gd")
const Music := preload("res://music.gd")
const Marks := preload("res://marks.gd")
const MatchArt := preload("res://match_art.gd")
const MapIcon := preload("res://map_icon.gd")
const Compendium := preload("res://compendium.gd")
const Twists := preload("res://twists.gd")
const TwistPicker := preload("res://twist_picker.gd")
const Events := preload("res://events.gd")
const Arena3D := preload("res://arena_3d.gd")
const DEFAULT_SETTINGS := {master = 0.8, sfx = 1.0, music = 0.7, shake = 1.0, fullscreen = false,
		reduce_flashing = false}
## The game's art and sound (Dave, Dec 16, picked in the old Art lab):
## Circuit Neon game sounds, Neon Arcade Synth menu sounds, Janevo music and
## the Blender art everywhere. Fixed: always written over the saved settings.
## ("synth" / "off" / "original" / "classic" still work, for screenshots.)
const ART := {sfx_pack = "circuit_neon", ui_sounds = "neon_arcade", music_pack = "janevo",
		arena = "blender", marks = "blender", effects = "blender", paddle_art = "blender", ui_art = "blender"}
const Ball := preload("res://ball.gd")
const Paddle := preload("res://paddle.gd")

const FIELD := Vector2(1152, 648)
const PADDLE_SIZE := Vector2(16, 100)
const PADDLE_MARGIN := 40.0        # gap between screen edge and paddle
const BALL_SIZE := 14.0
const PLAYER_SPEED := 520.0
# Economy (DESIGN.md "Coins and Sparks", 2.0). Coins: the old Spark formula,
# extended to every match won; x(1 + heat / 2), Lucky Coin, the Gold Paddle.
const COINS_MATCH := 1             # every match won
const COINS_FLOOR := 3             # a floor cleared (its boss beaten)
const COINS_LOOP := 5              # a loop cleared
const BOSS_SPARKS := [3, 5, 8]     # Sparks from the floor 1 / 2 / 3 boss, x(1 + heat / 2)
const ELITE_BOSS_SPARKS := 1.5     # Elite bosses pay this much more
const FIRST_KILL_SPARKS := 10      # the first time you ever beat each boss
const RIVAL_CHANCE := 0.2          # The Rival on a normal wheel (from the second loop, once a floor)
const CABINET_CHANCE := 0.12       # the Arcade Cabinet bonus card (once a loop)
const BALL_START_SPEED := 630.0    # 2.0.4: +50% (420 until 2.0.2, 840 in 2.0.3 was too fast)
const EXTRA_SERVE_SPEED := 0.65      # a 2nd ball served the same way flies this much slower (x0.65 again per extra; keeps it ~0.35 s behind the first at the 2.0.4 speed)
const BALL_SPEEDUP := 1.06         # multiplier on every paddle hit
const BALL_MAX_SPEED := 1425.0     # 2.0.4: +50% (950 until 2.0.2, 1,900 in 2.0.3); cap on rally speed (Heavy Hit can go past it)
# Return angle = hit-spot tilt + paddle-movement tilt, capped at MAX_BOUNCE_ANGLE.
# Movement is the main aiming control: move up while hitting -> ball goes up.
const HIT_SPOT_ANGLE := 0.7        # radians (~40°) from hitting the paddle tip
const MOVE_ANGLE := 0.6            # radians (~34°) from moving at full player speed
const MAX_BOUNCE_ANGLE := 1.0      # radians (~57°) overall cap

# Side hits: the ball has already slipped past the paddle's face and touches
# its top/bottom edge. Caught within SIDE_SAVE_WINDOW seconds of passing the
# face -> a steep save back to the opponent. Later -> only knocked up/down,
# still heading for your goal.
const SIDE_SAVE_WINDOW := 0.04     # seconds (~2.5 frames at 60 fps)
const SIDE_SAVE_ANGLE := 1.13      # radians (~65°), steeper than any normal return
const SIDE_ESCAPE_MARGIN := 60.0   # deflects leave this much faster than the paddle so it can't re-catch the ball
const WIN_SCORE := 3               # first to 3 (was 5; shortened after playtesting)
const SERVE_DELAY := 1.0
const PICK_DELAY := 1.4            # pause after a won match before the wheel spins again
const SECOND_WIND_DELAY := 2.0     # pause before a Second Wind replay starts
const TWINS_OVERLAP := 0.05       # The Twins' zones overlap by this much of the field height
const UIStyle := preload("res://ui_style.gd")
const RUN_END_INPUT_DELAY := 0.6
const MESSAGE_MARGIN := 60.0       # side margin for the centre message
const BARRIER_X := 28.0            # Barrier sits this far in front of the goal line (behind the paddle)
const SHIELD_X := 14.0             # Shield Wall sits this far in front of the goal line

const STICK_DEADZONE := 0.2
const PAD_CLAIM := 0.6             # how far a stick must move to make its pad the one in use (solo)

# Neon-on-black (see DESIGN.md "Art, audio and feel").
const COLOR_BG := Color(0.02, 0.01, 0.05)
const COLOR_LOSE := Color(1.0, 0.3, 0.35)   # the results panel after a lost run
const WIPE_TIME := 0.3             # screen-change wipe
const COLOR_FG := Color(0.92, 0.92, 0.98)
const COLOR_PLAYER := Color(0.2, 0.95, 1.0)     # cyan
const COLOR_AI := Color(1.0, 0.25, 0.75)        # magenta
const COLOR_BALL := Color(1.0, 0.95, 0.55)      # warm yellow

# Game feel ("juice"). Rule from DESIGN.md: effects never hide the ball.
const SHAKE_MAX_OFFSET := 9.0      # px at full shake
const SHAKE_DECAY := 2.2           # shake fades by this much per second
const SHAKE_HIT_MIN_SPEED := 900.0 # paddle hits slower than this don't shake
const GOAL_FREEZE := 0.14          # seconds the game holds still on a goal
const SAVE_FREEZE := 0.06          # brief hit-stop on a side save
const SQUASH_TIME := 0.12
const SQUASH_AMOUNT := 0.45        # 0.45 = squashed to 55% on impact
const TRAIL_MAX := 16              # trail length at top speed
const FLASH_TIME := 0.18           # paddle / goal-edge flash
const SPARK_LIFE := 0.35
const PITCH_RANGE := 0.8           # sounds rise up to +80% pitch at top speed
const COLOR_GHOST := Color(0.75, 0.85, 1.0)     # pale blue-white
const COLOR_WALL := Color(1.0, 0.5, 0.15)       # The Architect's walls, orange
# Art pass (DESIGN.md "Art, audio and feel"): each pair of floors has a tint
# for the background grid and the top / bottom walls, so the run visibly moves on.
const FLOOR_TINTS := [Color(0.2, 0.95, 1.0), Color(0.65, 0.4, 1.0), Color(1.0, 0.62, 0.2), Color(1.0, 0.3, 0.35)]
const GRID_STEP := 48.0
const GRID_ALPHA := 0.14             # 3D: brighter, so the arena grid reads at a glance like the cover (2D: 0.065)
const BORDER_ALPHA := 0.55
const SCREEN_FLASH_TIME := 0.25
const SCORE_POP := 1.35            # a score label jumps to this scale when it changes
const ATTRACT_OPPONENT := "sniper" # the demo rally's right-hand AI

# The Architect's walls.
const WALL_SIZE := Vector2(16, 90)
const WALL_HP := 3
const WALL_ZONE := Rect2(430, 60, 290, 528)     # where wall centres may go (mid-field)
const SERVE_CLEARANCE := Rect2(516, 184, 120, 280)  # keep the serve spot clear

var sfx := preload("res://sfx.gd").new()
var music := Music.new()
var steam := SteamScript.new()     # achievements; does nothing without GodotSteam / Steam
var glow_tex: GradientTexture2D    # soft round glow, white -> clear (tinted when drawn)
var vignette_tex: GradientTexture2D  # darkens the field's edges
var floor_texs: Array[Texture2D] = []   # Blender-rendered arena floors, one per floor (tools/blender/match_art.py)
var background: Node2D             # grid + vignette, drawn behind the labels (z -2)
var arena: Arena3D                 # Paddle Punk 3D: the 3D view the field is shown in (arena_3d.gd)
var cv: CanvasItem = self          # what the field is drawn on: the 3D view's floor canvas
var attract := false               # a silent AI-vs-AI rally behind the title and pre-run screens
var screen_flash := 0.0            # goal: brief full-field flash in the scorer's colour
var screen_flash_color := Color.WHITE
var shown_scores := [0, 0]         # last scores on the labels, to pop them when they change
var shake := 0.0                   # 0..1, offset grows with shake²
var freeze_timer := 0.0
var reset_pending := false         # serve the next point once the goal freeze ends
var goal_flash: Array[float] = [0.0, 0.0]     # [left edge, right edge]
var sparks := []                   # each: {pos, vel, life, color}
var rings := []                    # expanding outlines, each: {pos, life, max_life, radius, color}

enum State { MAP, SERVING, PLAYING, MATCH_WON, SECOND_WIND, RUN_OVER, RUN_WON, VERSUS_OVER }

var state := State.MAP
var end_timer: SceneTreeTimer = null  # the wait after a match (pick or replay), while it runs
var scores := [0, 0]               # [player, ai]
var balls: Array = []              # Ball objects in play
var paddles: Array = []            # every Paddle in play
var player_paddle: Paddle
var ai_paddle: Paddle              # the AI's (first) main paddle
var ai_mains: Array = []           # all AI main paddles (two for The Twins)
var walls: Array = []              # The Architect: each {rect: Rect2, hp: int, flash: float}
var phase2 := false                # boss's second phase (you're one point from winning)
var phase_banner := ""             # shown before the next serve when a phase starts
var rally_speed := BALL_START_SPEED  # base speed, +6% per hit; returns build on this
var serve_timer := SERVE_DELAY
## Test-only knobs for scripts/balance_sweep.gd (PP_BALL_SPEED, PP_SPEED_CAP):
## serve speed and rally cap multipliers. Always 1.0 in the game.
var ball_speed_scale := 1.0
var ball_cap_scale := 1.0
var ai_speed_scale := 1.0           # PP_AI_SPEED: AI paddle speed multiplier
var serve_dir := 1                 # +1 = towards AI, -1 = towards player
var ai_offset := 0.0
var ai_seen_y := FIELD.y / 2.0     # where the AI last saw its target ball (Ghost Ball)
var clock := 0.0                   # gameplay time, pauses during freezes

# Run state: kept between matches, cleared when a run ends.
var floor_number := 1
var step := 0                      # map stop on this floor: index into Opponents.STOPS
var beaten := []                   # per stop passed on this floor: name of the opponent beaten
var used := []                     # opponent keys fought this run (Opponents.key_of): never offered again
var used_bosses := []              # boss ids drawn this run (one per floor)
var floor_boss := ""               # this floor's boss, drawn when the floor starts
var matches_won := 0               # across the whole run
var coins := 0                     # coins earned this game (already banked in save.data.coins)
var coin_frac := 0.0               # fractions of a coin earned so far (paid once they make a whole coin)
var last_sparks := 0               # Sparks from the boss just beaten, for the win message
var run_tree := {}                 # skill tree levels for this game (fixed when it starts)
var run_loadout := {}              # loadout for this game (TreeData.clean_loadout)
var active_cd_mult := 1.0          # the equipped Active's cooldown, from its tree level
var respins_left := 0              # wheel respins left this game (skill tree)
var nudge_used_key := -1           # floor (loops * 10 + floor) where Nudge was used
var spin_cards: Array = []         # what the wheel holds at this stop
var spin_forced := -1              # daily run: the card the wheel lands on
var rival_key := -1                # floor (loops * 10 + floor) The Rival last turned up on
var cabinet_loop := -1             # loop the Arcade Cabinet was played in
var owned := {}                    # player's upgrade id -> stacks (not Actives)
var active_id := ""                # player's Active upgrade ("" = none)
var second_wind_used := false
var last_win_bonus := 0            # coins from the point-difference bonus, for the win message
var map_node: Node = null          # the wheel while it's open
var save := SaveData.new()         # meta-progression (heat unlocks, run history)
var run_end_note := ""             # unlocks earned by the run that just ended
var run_score := 0                 # arcade score this game (scoring.gd)
var score_streak := 0              # points you've won in a row, across matches (the multiplier's streak part)
var loop_note := ""                # "RUN 1 CLEARED" banner for the pick after a final boss
var loops_cleared := 0             # runs cleared this game (arcade loops)
var run_sparks := 0                # Sparks earned this game (paid per loop)
var score_rank := 0                # this game's place on the high-score table (0 = off it, or God Mode)
var unlock_note := ""              # upgrades unlocked by the match just won
var god_mode := false              # testing: a God Mode loadout is set (F1 on the map)
## Developer build: God Mode (F1) is available. On in the editor and debug
## exports; off in release exports (the playtest builds), or with --no-dev.
var dev_build := OS.is_debug_build() and not OS.get_cmdline_user_args().has("--no-dev")
var god_loadout := {}              # …its upgrades, given at the start of every run
var god_active := ""               # …and its Active
var god_fight := {}                # last opponent picked in God Mode ({id, extra, floor})
var god_heat := 0                  # heat set in God Mode, kept for new runs like the loadout

# Match state: reset every match.
var shields := [0, 0]              # Shield Wall blocks left per side
var active_cooldown := 0.0
var dash_timer := 0.0
var pulse_pressed_at := -INF       # clock time of the last Pulse Shot press
var last_player_hit_at := -INF
var last_player_hit_ball: Ball = null

# Current opponent (see opponents.gd for the fields).
var opponent_id := "wall"
var opponent: Dictionary = Opponents.make("wall")
var paddle_id := "standard"        # starting paddle for this run (paddles.gd)
var paddle_def: Dictionary = Paddles.ALL["standard"]
var heat := 0                      # run difficulty (Opponents.TIERS); 0 until heat levels unlock (milestone 7)
var ai_owned := {}                 # upgrades the opponent has (Mirror / Gambler)
var ai_growth := 0.0               # Gatekeeper / Leech: extra paddle height this match
var changeup_count := 0            # The Changeup: returns made this match (odd = fast)
var pendulum_vel := 0.0            # The Pendulum: its paddle's current speed, px/s (+ = down)
var pendulum_shadow: Paddle = null # Elite Pendulum: second paddle, mirrored top-to-bottom
var blink_timer := 0.0             # The Blinker: seconds until its next hop
var blink_tell := false            # …flickering: about to hop
var tide_dir := 1.0                # The Tide: +1 pulls the ball down, -1 up
var shrink := 0.0                  # The Shrinker: fraction taken off your paddle this point
var bruise_timer := 0.0            # The Bruiser: your paddle is slowed while > 0
var phantom_alpha := 1.0           # The Phantom: how visible its paddle is (0..1)
var sabotaged: Array = []          # The Saboteur: your upgrade ids switched off this point
var squeeze := 0.0                 # The Squeeze: how far each wall has moved in this point, px
var fortress: Array = []           # The Fortress: per column, per block: true = still standing
var drones: Array = []             # The Hive: drone Paddles (kept across points)
var beat_clock := 0.0              # The Conductor: seconds into this point's beat (when no music plays)
var beat_base := 0                 # …beat index at the serve, so every point starts slow
var beat_flip := 0                 # …1 = Elite flipped which beats are fast
var ai_actives: Array = []         # Actives the AI uses this match (Usurper, Champion, Elite Mirror)
var ai_cooldowns := {}             # …seconds until each is ready again
var ai_dash_timer := 0.0           # AI Dash in progress
var usurped := ""                  # The Usurper holds your Active ("" = you have it)
var vortices: Array = []           # The Vortex: each {pos, dir (+1/-1), drift}
var rally_hits := 0                # paddle hits this point (Rally Pay)
var barrier_timers := [0.0, 0.0]   # Barrier up in front of each goal while > 0
var stasis_timer := 0.0            # Stasis: every ball slowed while > 0
var recoil_timers := [0.0, 0.0]    # Recoil: each side's paddle is faster while > 0
var hot_streak := [0, 0]           # Hot Streak: points each side has won in a row (yours carries across matches)
var stretch_hits := [0, 0]         # Stretch: each side's hits this rally
var off_speed_count := [0, 0]      # Off-Speed: each side's returns this match (odd = slow)
var ray := [0.0, 0.0]              # Shrink Ray: fraction taken off each side's paddle this point
var afterimages: Array = []        # Afterimage: fading paddle copies (also in `paddles`)
var run_meta := {}                 # basics from the skill tree: paddle_size, paddle_speed, return_speed, edge_window (fractions)
var versus := false                # local 2-player versus (bonus mode): the right paddle is player 2
var sprint := false                # Sprint (before 2.0): always false now; every game is 3-floor loops
var daily := false                 # Daily run: today's seeded loop with a seeded loadout, the same for everyone
var daily_date := ""               # …its UTC date, which seeds every draw
var daily_scored := false          # …the day's one scored try (later tries are practice)
var daily_draws := {}
var daily_note := ""
var twists: Array = []             # loop twists held this game (twists.gd), in the order picked
var cold_serve := false
var pending_twists: Array = []
var rival_id := ""                 # The Rival: the opponent it plays like, drawn once a game
var rival_meetings := 0            # …times met this game
var rival_wins := 0                # …times beaten this game
var cabinet_time := 0.0            # Arcade Cabinet: seconds left in its rally
#     # twists offered after a loop clear, until one is picked (or skipped)            # Cold Start: the next serve is the match's first               # …the game-over line about today's daily              # …draws made at this map stop, per kind (seeds each one)
var pointer_active := false        # mouse / touch steering: the paddle follows pointer_y until a key or stick moves it
var pointer_y := 324.0             # …the pointer's height on the field
var last_scorer := -1              # side that won the last point (-1 = none yet this match)
var heat_check_used := false       # Heat Check: the conceded point it forgave this match
var last_stand := false            # Last Stand: this match is a Second Wind replay with Comeback on
var last_stand_next := false       # …set when the replay is queued
var solo_pad := -1                 # solo play: the gamepad in use (last to press a button or push a stick hard); -1 = first connected
var touch_seen := false            # a touch screen was used: taps steer, a second finger fires the Active
var versus_target := 5             # …first to this many points
var run_log: Array = []            # one line per match played this run, for the run summary
var run_end_layer: CanvasLayer = null   # Copy run summary / Continue buttons after a run
var settings := {}                 # player settings (save.data.settings), see DEFAULT_SETTINGS
var pause_node: Node = null        # the pause menu while open
var menu_node: Node = null         # the title screen while open

var player_score_label: Label
var ai_score_label: Label
var message_label: Label
var match_label: Label
var coins_label: Label
var upgrades_label: Label
var active_label: Label
var ai_upgrades_label: Label
var score_label: Label


func _ready() -> void:
	randomize()
	UIStyle.use_fonts()
	add_child(sfx)
	# Music is off in headless runs (tests, exports) unless asked for.
	music.enabled = DisplayServer.get_name() != "headless" or OS.get_environment("PADDLE_PUNK_MUSIC") == "1"
	add_child(music)
	_add_active_input()
	# The background is the clear colour, so labels can sit behind the ball
	# (z_index -1) without the field covering them.
	RenderingServer.set_default_clear_color(COLOR_BG)
	_make_art_textures()
	# 3D: the field is drawn onto the arena floor (a SubViewport), and the
	# labels and menus stay on screen over the 3D view.
	arena = Arena3D.new()
	add_child(arena)
	cv = arena.field_canvas
	cv.draw.connect(_draw_frame)
	background = Node2D.new()
	background.z_index = -2        # under the field drawing
	background.draw.connect(_draw_background)
	arena.viewport.add_child(background)
	arena.viewport.move_child(background, 1)
	player_score_label = _make_label(64, Vector2(-120, 24), COLOR_PLAYER)
	ai_score_label = _make_label(64, Vector2(120, 24), COLOR_AI)
	for l in [player_score_label, ai_score_label]:
		# Neon glow on the digits: a soft shadow with no offset.
		l.add_theme_color_override("font_shadow_color", Color(l.get_theme_color("font_color"), 0.55))
		l.add_theme_constant_override("shadow_outline_size", 14)
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 0)
		l.pivot_offset = l.size / 2.0
	message_label = _make_label(32, Vector2(0, FIELD.y / 2.0 + 60), COLOR_FG)
	message_label.position.x = MESSAGE_MARGIN          # long twists wrap instead of running off screen
	message_label.size.x = FIELD.x - 2.0 * MESSAGE_MARGIN
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	match_label = _make_label(18, Vector2(20, 14), Color(COLOR_FG, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
	coins_label = _make_label(18, Vector2(-20, 14), Upgrades.TYPE_COLORS["Economy"], HORIZONTAL_ALIGNMENT_RIGHT)
	upgrades_label = _make_label(16, Vector2(20, FIELD.y - 34), Color(COLOR_FG, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
	active_label = _make_label(16, Vector2(-20, FIELD.y - 34), Upgrades.TYPE_COLORS["Active"], HORIZONTAL_ALIGNMENT_RIGHT)
	ai_upgrades_label = _make_label(16, Vector2(-20, 40), Color(COLOR_AI, 0.7), HORIZONTAL_ALIGNMENT_RIGHT)
	score_label = _make_label(18, Vector2(0, 100), Color(1.0, 0.85, 0.3, 0.8))
	score_label.pivot_offset = score_label.size / 2.0
	for l in [match_label, coins_label, upgrades_label, active_label, ai_upgrades_label, score_label]:
		UIStyle.hud_plate(l)           # Blender glass plates behind the HUD text
	_build_paddles()
	save.load_file()
	if not save.data.has("combos_found"):
		save.data.combos_found = []
	Upgrades.combos_found = save.data.combos_found   # the same array: found combos show at once
	add_child(steam)
	steam.sync(save.data, Upgrades.UNLOCKED_BY, _all_paddles_unlocked())
	Settings.release = (not OS.is_debug_build() and not OS.has_feature("playtest")) \
			or OS.get_cmdline_user_args().has("--release")
	if Settings.release:
		save.data.full_info = false        # finished game: learn by playing
	elif not save.data.has("full_info"):
		# First launch: start hidden, like the finished game. The public itch.io
		# page replaced the friends-only A/B test (Dec 3); players can still
		# switch to full design info in Settings or on the pre-run screen.
		save.data.full_info = false
		save.save_file()
	settings = save.data.get("settings", {})
	for k in DEFAULT_SETTINGS:
		if not settings.has(k):
			settings[k] = DEFAULT_SETTINGS[k]
	settings.merge(ART, true)         # the fixed art and sound packs
	settings.full_info = save.data.full_info
	save.data.settings = settings
	_apply_settings()
	_show_title()


## The Active-upgrade button: Space, Shift, gamepad A or right shoulder.
## Added in code so the project needs no input-map setup.
## Also gamepad A / B on the menus' accept / back (Dave, Dec 12): Godot
## 4.7's default ui_accept and ui_cancel are keyboard only, so pads could
## move around menus but not press anything.
## WASD moves around menus like the arrow keys (Dave, Dec 16): Godot's
## default ui_left / right / up / down are arrows only.
func _add_active_input() -> void:
	for pair in [["ui_left", KEY_A], ["ui_right", KEY_D], ["ui_up", KEY_W], ["ui_down", KEY_S]]:
		var has_key := InputMap.action_get_events(pair[0]).any(
				func(e): return e is InputEventKey and e.physical_keycode == pair[1])
		if not has_key:
			var k := InputEventKey.new()
			k.physical_keycode = pair[1]
			InputMap.action_add_event(pair[0], k)
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var has_pad := InputMap.action_get_events(pair[0]).any(
				func(e): return e is InputEventJoypadButton and e.button_index == pair[1])
		if not has_pad:
			var jb := InputEventJoypadButton.new()
			jb.button_index = pair[1]
			InputMap.action_add_event(pair[0], jb)
	if not InputMap.has_action("pause"):
		InputMap.add_action("pause")
		var esc := InputEventKey.new()
		esc.physical_keycode = KEY_ESCAPE
		InputMap.action_add_event("pause", esc)
		var start := InputEventJoypadButton.new()
		start.button_index = JOY_BUTTON_START
		InputMap.action_add_event("pause", start)
	if InputMap.has_action("active"):
		return
	InputMap.add_action("active")
	for key in [KEY_SPACE, KEY_SHIFT]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		InputMap.action_add_event("active", e)
	for button in [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER]:
		var j := InputEventJoypadButton.new()
		j.button_index = button
		InputMap.action_add_event("active", j)


func _make_label(font_size: int, pos: Vector2, color: Color,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = Vector2(FIELD.x, font_size + 16)
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	if font_size >= 64 and UIStyle.numbers_font() != null:
		label.add_theme_font_override("font", UIStyle.numbers_font())   # the score digits
	label.add_theme_color_override("font_color", color)
	label.z_index = -1             # text draws under the ball, never over it
	add_child(label)
	return label


func _physics_process(delta: float) -> void:
	_snapshot_positions()
	# Freeze-frame: gameplay holds still; effects in _process keep animating.
	if freeze_timer > 0.0:
		freeze_timer -= delta
		return
	if reset_pending:
		reset_pending = false
		_reset_ball()

	clock += delta
	_tick_cabinet(delta)
	music.in_play = state == State.SERVING or state == State.PLAYING
	active_cooldown = maxf(active_cooldown - delta * opponent.get("jam_rate", 1.0)    # The Jammer slows it
			/ (Twists.LOCKDOWN if _twist("lockdown") else 1.0), 0.0)                # …and Lockdown
	dash_timer = maxf(dash_timer - delta, 0.0)
	bruise_timer = maxf(bruise_timer - delta, 0.0)
	ai_dash_timer = maxf(ai_dash_timer - delta, 0.0)
	stasis_timer = maxf(stasis_timer - delta, 0.0)
	for i in 2:
		barrier_timers[i] = maxf(barrier_timers[i] - delta, 0.0)
		recoil_timers[i] = maxf(recoil_timers[i] - delta, 0.0)
	_fade_afterimages(delta)
	for id in ai_cooldowns:
		ai_cooldowns[id] = maxf(ai_cooldowns[id] - delta, 0.0)
	_move_vortices(delta)
	_update_paddle_sizes()
	_move_player(delta)
	_move_ai(delta)

	match state:
		State.SERVING:
			serve_timer -= delta
			if serve_timer <= 0.0:
				_launch_ball()
		State.PLAYING:
			_tick_beat(delta)
			for b in balls.duplicate():
				_move_ball(b, delta)
				if state != State.PLAYING:
					break          # a goal ended the point
			for b in balls:
				_update_trail(b)


## The mouse cursor hides while a point is being played and shows on every
## menu (the pause menu shows it too: see _open_pause).
func _update_cursor() -> void:
	var playing := (state == State.SERVING or state == State.PLAYING) and not attract
	var want := Input.MOUSE_MODE_HIDDEN if playing else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want


## Floors in a loop (2.0: always 3).
func _final_floor() -> int:
	return Opponents.FINAL_FLOOR


## Where every ball and paddle starts this physics step. The game moves in
## fixed 60 Hz steps but draws every rendered frame; drawing blends between
## this and the new position, so motion stays smooth on 120/144 Hz screens.
func _snapshot_positions() -> void:
	for b in balls:
		b.prev_pos = b.pos
	for p in paddles:
		p.prev_pos = Vector2(p.x, p.y)


## A teleport (Blink, Rewind) shows at once instead of sliding there.
func _snap_drawn(p: Paddle) -> void:
	p.prev_pos = Vector2(p.x, p.y)


## Visual effects run every rendered frame, independent of the freeze.
func _process(delta: float) -> void:
	shake = maxf(shake - SHAKE_DECAY * delta, 0.0)
	arena.shake_amount = shake * shake         # 3D: the camera shakes, not the HUD
	arena.menu_mode = attract or state == State.MAP or state == State.RUN_OVER
	if state == State.RUN_OVER and not attract:
		arena.stage = Arena3D.Stage.RESULTS     # game over: the camera cranes up and away
	elif arena.stage == Arena3D.Stage.RESULTS:
		arena.stage = Arena3D.Stage.DRIFT
	# 3D menus (wheel drum, game-over crane): the score HUD steps aside.
	var hud_on: bool = arena.stage == Arena3D.Stage.DRIFT
	player_score_label.visible = hud_on
	ai_score_label.visible = hud_on
	score_label.visible = hud_on and not attract and not versus   # as _update_labels has it
	for b in balls:
		b.squash_timer = maxf(b.squash_timer - delta, 0.0)
	for p in paddles:
		p.flash = maxf(p.flash - delta, 0.0)
	for w in walls:
		w.flash = maxf(w.flash - delta, 0.0)
	for i in 2:
		goal_flash[i] = maxf(goal_flash[i] - delta, 0.0)
	for s in sparks:
		s.pos += s.vel * delta
		s.vel *= 1.0 - 4.0 * delta     # drag
		s.life -= delta
	sparks = sparks.filter(func(s): return s.life > 0.0)
	screen_flash = maxf(screen_flash - delta, 0.0)
	for ring in rings:
		ring.life -= delta
	rings = rings.filter(func(ring): return ring.life > 0.0)
	_update_phantom(delta)
	_update_active_label()
	_update_cursor()
	queue_redraw()
	cv.queue_redraw()
	background.queue_redraw()      # the floor tint changes between floors


## The Phantom's (and The Eclipse's) paddle fades out unless a ball is close enough.
func _update_phantom(delta: float) -> void:
	var shown := true
	if opponent.has("phantom_reveal") and state == State.PLAYING:
		var line: float = FIELD.x * opponent.phantom_reveal
		shown = balls.any(func(b): return b.pos.x >= line)
	elif opponent.has("eclipse_light") and (state == State.PLAYING or state == State.SERVING):
		# The Eclipse: lit only by a ball near its paddle; never in phase 2.
		var lit := ai_paddle.rect()
		shown = not phase2 and balls.any(func(b):
				return b.pos.distance_to(b.pos.clamp(lit.position, lit.end)) <= opponent.eclipse_light)
	phantom_alpha = move_toward(phantom_alpha, 1.0 if shown else 0.0, delta / Opponents.PHANTOM_FADE)


## Mouse and touch steering (solo only). Moving the mouse or dragging a
## finger hands the paddle to the pointer; a key or stick takes it back.
func _input(event: InputEvent) -> void:
	if (event is InputEventJoypadButton and event.pressed) \
			or (event is InputEventJoypadMotion and absf(event.axis_value) > PAD_CLAIM):
		solo_pad = event.device    # a drifting stick never gets this far, so it can't take over
	if versus or attract or not (state == State.SERVING or state == State.PLAYING):
		if event is InputEventScreenTouch:
			touch_seen = true
		return                     # pointer moves on menus don't take the paddle
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		touch_seen = true
		if event.index == 0:
			pointer_y = arena.pointer_lane(event.position, player_paddle.x)
			pointer_active = true
		elif event is InputEventScreenTouch and event.pressed and state == State.PLAYING and not versus:
			_use_active()          # a second finger fires the Active
	elif event is InputEventMouseMotion and not touch_seen and event.relative.length() > 1.0:
		pointer_y = arena.pointer_lane(event.position, player_paddle.x)
		pointer_active = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and not touch_seen and state == State.PLAYING and not versus:
		_use_active()              # left click (touch taps steer instead)
	elif event.is_action_pressed("pause") and _can_pause():
		get_viewport().set_input_as_handled()
		_open_pause()
	elif state == State.PLAYING and not versus and event.is_action_pressed("active"):
		_use_active()
	elif dev_build and state == State.MAP and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_F1 \
			and is_instance_valid(map_node) and not map_node.is_queued_for_deletion():
		get_viewport().set_input_as_handled()
		_open_god_mode()


# --- Menus: title, pause, settings -----------------------------------------

## Volumes, fullscreen and design info, from `settings`.
func _apply_settings() -> void:
	Sfx.set_volume("Master", settings.master)
	Sfx.set_volume(Sfx.BUS_SFX, settings.sfx)
	Sfx.set_volume(Sfx.BUS_MUSIC, settings.music)
	sfx.set_packs(settings.sfx_pack, settings.ui_sounds)
	music.set_pack(settings.music_pack)
	if background != null:
		background.queue_redraw()      # Art lab: arena floor
	UIStyle.art = settings.get("ui_art", "blender") != "classic"   # Art lab: menus and HUD (next screen opened)
	MapIcon.art = _art("marks")      # Art lab: opponent previews (wheel, map, compendium)
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want and not (DisplayServer.get_name() == "headless"):
		DisplayServer.window_set_mode(want)
	if Settings.release:
		settings.full_info = false
	Settings.full_info = settings.full_info
	Settings.reduce_flashing = settings.reduce_flashing
	save.data.full_info = settings.full_info


func _show_title() -> void:
	versus = false
	if is_instance_valid(run_end_layer):
		run_end_layer.queue_free()
	state = State.MAP              # nothing in play behind the screen
	balls.clear()
	music.want("title")
	music.prefetch("floor1")
	_start_attract()
	var title := TitleMenu.new()
	title.setup(not save.load_run().is_empty())
	title.play.connect(func():
		title.queue_free()
		_show_run_setup())
	title.versus.connect(func():
		title.queue_free()
		_show_versus_setup())
	title.skill_tree.connect(func():
		title.queue_free()
		_open_skill_tree(_show_title))
	title.compendium.connect(func():
		title.queue_free()
		var book := Compendium.new()
		book.setup(save.data)
		book.closed.connect(_show_title)
		add_child(book))
	title.settings_requested.connect(_open_settings.bind(title))
	title.quit_game.connect(func(): get_tree().quit())
	add_child(title)
	menu_node = title
	_update_labels()


## Attract mode: a silent AI-vs-AI rally behind the title and pre-run
## screens. It never touches the saved run (a run continued later is loaded
## from the save file), keeps no score and makes no sound or shake.
func _start_attract() -> void:
	if attract:
		return
	attract = true
	sfx.quiet = true
	owned = {}
	twists = []                    # the game is over: no twists in the demo rally
	ai_owned = {}
	active_id = ""
	opponent = Opponents.make(ATTRACT_OPPONENT, "", 3, 3)
	opponent_id = ATTRACT_OPPONENT
	floor_number = 1
	_start_match()
	_update_labels()


func _stop_attract() -> void:
	if not attract:
		return
	attract = false
	sfx.quiet = false
	balls.clear()
	walls.clear()
	state = State.MAP
	scores = [0, 0]
	shown_scores = [0, 0]


## The demo rally's left paddle: chase the ball coming its way, a little off.
func _move_attract_player(delta: float) -> void:
	var target := FIELD.y / 2.0
	for b in balls:
		if b.vel.x < 0.0:
			target = b.pos.y + sin(clock * 1.7) * 30.0
	var p := player_paddle
	var diff := target - p.y
	var step := clampf(diff, -PLAYER_SPEED * 0.85 * delta, PLAYER_SPEED * 0.85 * delta)
	_move_paddle(p, p.y + (step if absf(diff) > 4.0 else 0.0), delta)


## Waits `seconds` after a match ends, then calls `callback`. The wait stops
## while the game is paused, so alt-tabbing away (which pauses) can't let a
## Second Wind replay start serving behind your back.
func _after_match_delay(seconds: float, callback: Callable) -> void:
	var t := get_tree().create_timer(seconds, false)
	end_timer = t
	t.timeout.connect(func():
		if end_timer == t:
			end_timer = null
			callback.call())


## `back_to`: the menu to give focus back to when Settings closes.
func _open_settings(back_to: Node) -> void:
	var menu := SettingsMenu.new()
	menu.setup(settings)
	menu.changed.connect(func(): _apply_settings())
	menu.closed.connect(func():
		save.save_file()
		if is_instance_valid(back_to):
			back_to.refocus())
	add_child(menu)


## Pausing works during a match, in the short wait after one (before the
## upgrade pick or a Second Wind replay) and on the map (not on other
## screens, which don't run on a clock).
func _can_pause() -> bool:
	if attract or pause_node != null or get_tree().paused:
		return false
	if state == State.SERVING or state == State.PLAYING:
		return true
	if end_timer != null and (state == State.MATCH_WON or state == State.SECOND_WIND):
		return true
	return state == State.MAP and is_instance_valid(map_node) and not map_node.is_queued_for_deletion()


func _open_pause() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var menu := PauseMenu.new()
	menu.versus = versus
	menu.resumed.connect(_close_pause)
	menu.settings_requested.connect(_open_settings.bind(menu))
	menu.quit_to_title.connect(_quit_to_title)
	menu.quit_game.connect(func(): get_tree().quit())
	add_child(menu)
	pause_node = menu


func _close_pause() -> void:
	if is_instance_valid(pause_node):
		pause_node.queue_free()
	pause_node = null
	get_tree().paused = false


## The run is already saved (at the map, or after the last point), so this
## just leaves it; Play on the title picks it up again.
func _quit_to_title() -> void:
	_close_pause()
	if state == State.SECOND_WIND and end_timer != null:
		_start_match()             # saves the replay at 0–0 with Second Wind spent
	end_timer = null               # a pending upgrade pick or replay no longer fires
	if is_instance_valid(map_node):
		map_node.queue_free()
	walls.clear()
	drones.clear()
	vortices.clear()
	scores = [0, 0]
	_show_title()


## Losing focus (another window, another browser tab) pauses the game.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _can_pause():
		_open_pause()


# --- God Mode (testing) ----------------------------------------------------

## F1 on the run map: set your upgrades directly. The loadout is kept and
## given again at the start of every new run until it's cleared.
func _open_god_mode() -> void:
	map_node.queue_free()
	map_node = null
	var gm := GodMode.new()
	if god_fight.is_empty():
		god_fight = {id = "wall", extra = "", floor = floor_number}
	gm.setup(owned, active_id, god_fight, heat)   # edits `owned` in place
	gm.closed.connect(_on_god_mode_closed)
	add_child(gm)


## `fight` = {id, extra, floor} to start that match right away, or empty to
## go back to the map.
func _on_god_mode_closed(new_active: String, fight: Dictionary, new_heat: int) -> void:
	active_id = new_active
	god_loadout = owned.duplicate()
	god_active = active_id
	if new_heat != heat:
		heat = new_heat
		_prepare_step()            # re-roll this step's opponents at the new heat
	god_heat = heat
	god_mode = not god_loadout.is_empty() or god_active != "" or god_heat != 0
	Upgrades.combos_all = god_mode or daily
	active_cd_mult = 1.0
	_build_paddles()               # adds / removes the Twin Paddle
	if fight.is_empty():
		_show_wheel()
		return
	# Jump the run to that floor (and to its boss step for a boss), so what
	# follows the match carries on from there.
	god_fight = fight
	if fight.floor != floor_number:
		floor_number = fight.floor
		beaten.clear()
		_start_floor()
	if Opponents.is_boss(fight.id):
		step = Opponents.BOSS_STEP
	elif _stop() != "match":
		step = 0
	_on_opponent_chosen(Opponents.make(fight.id, fight.extra, fight.floor, heat))


# --- Upgrades --------------------------------------------------------------

## Player's stacks of an upgrade.
func stacks(id: String) -> int:
	if sabotaged.has(id):
		return 0                   # switched off this point by The Saboteur
	return owned.get(id, 0)


## A combo is on (2.0): its skill-tree node is bought (God Mode and the
## daily run don't need it) and both halves are equipped at their max level
## (a Saboteur switch-off of either half turns it off for that point).
func _combo(id: String) -> bool:
	if not Upgrades.combos_all and not Upgrades.combos_bought.has(id):
		return false
	var c: Dictionary = Upgrades.COMBOS[id]
	return _combo_level(c.a) >= _combo_cap(c.a) and _combo_level(c.b) >= _combo_cap(c.b)


## Edge Master is a basic (always on, from the tree); the rest are equipped.
func _combo_level(id: String) -> int:
	if id == "edge_master" and not god_mode:
		return TreeData.level(run_tree, "edge_master")
	return stacks(id)


func _combo_cap(id: String) -> int:
	return int(Upgrades.combo_max.get(id, Upgrades.max_stacks(id)))


## What counts towards combos this game, for the build line and summary.
func _combo_held() -> Dictionary:
	var held := owned.duplicate()
	if not god_mode:
		held["edge_master"] = TreeData.level(run_tree, "edge_master")
	return held


## Stacks of an upgrade for either side (0 = player, 1 = opponent).
func side_stacks(side: int, id: String) -> int:
	return stacks(id) if side == 0 else ai_owned.get(id, 0)


## Main paddle size for a side. Long Paddle makes it taller; the opponent's
## base height comes from its definition (+ Gatekeeper growth).
func _paddle_size(side: int) -> Vector2:
	var h := PADDLE_SIZE.y * (1.0 + Upgrades.LONG_PADDLE_BONUS * side_stacks(side, "long_paddle"))
	h *= 1.0 - Upgrades.JINX_BONUS * side_stacks(1 - side, "jinx")
	if _comeback(side):
		h *= 1.0 + Upgrades.COMEBACK_HEIGHT
	h *= 1.0 + minf(Upgrades.STRETCH_BONUS * side_stacks(side, "stretch") * stretch_hits[side], Upgrades.STRETCH_MAX)
	h *= 1.0 - ray[side]               # Shrink Ray (the other side's)
	if side == 0:
		h *= paddle_def.get("height_mult", 1.0) * (1.0 - shrink)
		h *= 1.0 + float(run_meta.get("paddle_size", 0.0))
		if _twist("cramped"):
			h *= 1.0 - Twists.CRAMPED
	if side == 1:
		h *= opponent.height * (1.0 + ai_growth)
		if _twist("big_guns"):
			h *= 1.0 + Twists.BIG_GUNS
		if opponent.has("hydra_start") and ai_mains.size() > 1:
			h *= opponent.hydra_height     # The Hydra's pieces
	return Vector2(PADDLE_SIZE.x, h)


func _paddle_speed(side: int) -> float:
	var base: float = PLAYER_SPEED * paddle_def.get("speed_mult", 1.0) if side == 0 else opponent.speed
	var speed := base * (1.0 + Upgrades.QUICK_FEET_BONUS * side_stacks(side, "quick_feet"))
	if side == 0:
		speed *= 1.0 + float(run_meta.get("paddle_speed", 0.0))
	if _comeback(side):
		speed *= 1.0 + Upgrades.COMEBACK_SPEED
	if recoil_timers[side] > 0.0:
		speed *= 1.0 + Upgrades.RECOIL_BONUS * side_stacks(side, "recoil")
	if side == 0 and dash_timer > 0.0:
		speed *= Upgrades.DASH_SPEED_MULT
	elif side == 0 and bruise_timer > 0.0:
		speed *= 1.0 - opponent.bruise_slow    # The Bruiser (Dash ignores it)
	if side == 1 and phase2:
		speed *= opponent.get("phase2_speed_mult", 1.0)   # The Gatekeeper
	if side == 1 and _twist("fast_hands"):
		speed *= 1.0 + Twists.FAST_HANDS
	if side == 1 and ai_dash_timer > 0.0:
		speed *= Upgrades.DASH_SPEED_MULT
	if side == 1:
		speed *= ai_speed_scale
	return speed


## Comeback: `side` owns it and the other side is one point from winning.
func _comeback(side: int) -> bool:
	if side == 0 and last_stand and state != State.MAP:
		return true                # Last Stand: on for the whole replay
	return side_stacks(side, "comeback") > 0 and state != State.MAP \
			and scores[1 - side] == _win_target(1 - side) - 1


## Speed of a return by `side`. Every hit raises the shared rally speed by
## BALL_SPEEDUP; Heavy Hit makes that side's returns faster than that without
## compounding, so the bonus stays the same size all rally long.
## Hot Streak and Off-Speed scale it too (Off-Speed counts every return).
func _return_speed(side: int) -> float:
	rally_speed = minf(rally_speed * BALL_SPEEDUP, _max_rally_speed())
	var speed := rally_speed * (1.0 + Upgrades.HEAVY_HIT_BONUS * side_stacks(side, "heavy_hit")) \
			* (1.0 - Upgrades.DRAG_BONUS * side_stacks(1 - side, "drag"))
	if side == 0:
		speed *= (1.0 + float(run_meta.get("return_speed", 0.0))) * paddle_def.get("return_mult", 1.0)
		if _twist("headwind"):
			speed *= 1.0 - Twists.HEADWIND
	speed *= 1.0 + Upgrades.HOT_STREAK_BONUS * side_stacks(side, "hot_streak") \
			* mini(hot_streak[side], Upgrades.HOT_STREAK_MAX)
	var off := side_stacks(side, "off_speed")
	if off > 0:
		off_speed_count[side] += 1
		speed *= 1.0 - Upgrades.OFF_SPEED_SLOW * off if off_speed_count[side] % 2 == 1 \
				else 1.0 + Upgrades.OFF_SPEED_FAST * off
	return speed


## Coins for this game's wins: x(1 + heat / 2), Lucky Coin and the Gold
## Paddle. The Bounty and The Rival multiply a match's coins on top.
func _coin_gain_mult() -> float:
	return (1.0 + heat / 2.0) * (1.0 + TreeData.LUCKY_COIN * TreeData.level(run_tree, "lucky_coin")) \
			* paddle_def.get("coin_mult", 1.0)


## Earns `base` coins (x _coin_gain_mult), banked at once so a loss never
## takes them back. Fractions carry over to the next payout. Returns the
## whole coins paid now. Nothing in God Mode or the demo rally.
func _earn_coins(base: float) -> int:
	if god_mode or attract or versus:
		return 0
	coin_frac += base * _coin_gain_mult()
	var n := floori(coin_frac + 0.0001)
	coin_frac -= n
	coins += n
	save.data.coins = int(save.data.coins) + n
	if int(save.data.coins) >= Paddles.GOLD_COINS and save.unlock("gold"):
		unlock_note = "UNLOCKED: %s — choose it in your loadout" % Paddles.ALL["gold"].name \
				if unlock_note == "" else unlock_note + "\nUNLOCKED: " + Paddles.ALL["gold"].name
		_check_paddle_achievement()
	return n


## The Leech and Tax Man: coins taken back from this game's earnings.
func _lose_coins(n: int) -> void:
	n = mini(n, coins)
	coins -= n
	save.data.coins = maxi(int(save.data.coins) - n, 0)


## Sparks for the boss just beaten: by floor, x(1 + heat / 2), x1.5 for an
## Elite boss, Boss Hunter on top, +FIRST_KILL_SPARKS the first time you ever
## beat it. Call before _check_unlocks (which records the boss as beaten).
func _pay_boss_sparks() -> int:
	if god_mode:
		return 0
	var n := floori(BOSS_SPARKS[clampi(floor_number, 1, 3) - 1] * (1.0 + heat / 2.0))
	if opponent.get("extra", "") == "elite":
		n = floori(n * ELITE_BOSS_SPARKS)
	n = floori(n * (1.0 + TreeData.BOSS_HUNTER * TreeData.level(run_tree, "boss_hunter")))
	if not save.data.bosses_beaten.has(opponent_id):
		n += FIRST_KILL_SPARKS
	save.data.sparks = int(save.data.sparks) + n
	run_sparks += n
	save.data.best_floor = maxi(int(save.data.best_floor), floor_number)
	return n


## Points a side needs to win the match (Overtime lowers yours; the Long
## Game twist adds one for both sides).
func _win_target(side: int) -> int:
	if versus:
		return versus_target
	return maxi(1, WIN_SCORE + (1 if _twist("long_game") else 0) - side_stacks(side, "overtime"))


## Has `side` won the match? Deuce (twist): only with a 2-point lead.
func _match_won(side: int) -> bool:
	if scores[side] < _win_target(side):
		return false
	return not _twist("deuce") or scores[side] - scores[1 - side] >= 2


func _twist(id: String) -> bool:
	return twists.has(id)


## Loop twists' share of the score multiplier.
func _twist_mult() -> float:
	return Twists.MULT * twists.size()


## Rally speed cap (Redline raises it).
func _max_rally_speed() -> float:
	var cap: float = Twists.REDLINE_MAX if _twist("redline") else BALL_MAX_SPEED
	return maxf(cap * ball_cap_scale, BALL_START_SPEED * ball_speed_scale)


## Daily run: seeds the next draw of kind `tag` (map cards, boss, upgrade
## wheel cards and stops, the loadout) from the date and where you are in the game, so every
## player gets the same choices for the same path. Undo with _daily_unseed.
## Match play itself (serves, AI aim) stays random.
func _daily_seed(tag: String) -> void:
	if not daily:
		return
	var n: int = daily_draws.get(tag, 0)
	daily_draws[tag] = n + 1
	seed(hash(["paddle-punk-daily", daily_date, loops_cleared, floor_number, step, tag, n]))


func _daily_unseed() -> void:
	if daily:
		randomize()


## Beating a boss unlocks its upgrade for good (not in God Mode). Sets
## `unlock_note` for the win message and saves.
func _check_unlocks() -> void:
	unlock_note = ""
	if god_mode:
		return
	if opponent.get("boss", false):
		steam.unlock(Achievements.for_boss(opponent_id))
		if not save.data.bosses_beaten.has(opponent_id):
			save.data.bosses_beaten.append(opponent_id)
			save.save_file()
	var names := []
	for id in Upgrades.UNLOCKED_BY:
		if Upgrades.UNLOCKED_BY[id] == opponent_id and save.unlock(id):
			names.append(Upgrades.ALL[id].name)
	if not names.is_empty():
		var note := "NEW IN THE SKILL TREE: %s" % ", ".join(names)
		unlock_note = note if unlock_note == "" else unlock_note + "\n" + note
	# Starting paddles unlocked by what happened in this match.
	var paddles_new := []
	if scores[1] == 0 and save.unlock("glass"):
		paddles_new.append("glass")
	if opponent_id == "wall" and save.unlock("brick"):
		paddles_new.append("brick")
	paddles_new.append_array(_check_score_unlock())
	if not paddles_new.is_empty():
		var note := "UNLOCKED: %s — choose it in your loadout" % ", ".join(
				paddles_new.map(func(id): return Paddles.ALL[id].name))
		unlock_note = note if unlock_note == "" else unlock_note + "\n" + note
	if unlock_note != "":
		save.save_file()
		sfx.play("phase")
	_check_paddle_achievement()


func _all_paddles_unlocked() -> bool:
	return Paddles.ORDER.all(func(id): return Paddles.is_unlocked(id, save.data.unlocks, save.best_heat()))


func _check_paddle_achievement() -> void:
	if _all_paddles_unlocked():
		steam.unlock("ALL_PADDLES")


## Bowl Paddle: unlocked by scoring Paddles.BOWL_SCORE in one game (not a
## daily). Returns ["bowl"] if it just unlocked.
func _check_score_unlock() -> Array:
	if god_mode or daily or run_score < Paddles.BOWL_SCORE or not save.unlock("bowl"):
		return []
	return ["bowl"]


## After a won match: on to the next stop. Beating the floor 3 boss clears
## the loop: back to floor 1 one heat hotter (a loop twist first), or, on a
## daily run, the day's game is done.
func _after_win() -> void:
	if _is_boss_step():
		if floor_number >= _final_floor():
			if daily:
				state = State.RUN_WON
				_finish_run(true)
				return
			heat += 1
			loops_cleared += 1
			floor_number = 1
			used.clear()
			used_bosses.clear()
			step = 0
			beaten.clear()
			_start_floor()
			_prepare_step()
			# Loop twist: pick 1 of 3 before floor 1 starts again.
			_daily_seed("twist")
			pending_twists = Twists.roll(twists)
			_daily_unseed()
			if not pending_twists.is_empty():
				_show_twist_picker()
				return
			_show_wheel()
			return
		floor_number += 1          # boss beaten: on to the next floor
		step = 0
		beaten.clear()
		_start_floor()
	else:
		step += 1
	_prepare_step()
	_show_wheel()


## The loop twist pick (pending_twists), saved so quitting can't reroll it.
func _show_twist_picker() -> void:
	_save_run("twist")
	_wipe()
	state = State.MAP
	var picker := TwistPicker.new()
	picker.setup(pending_twists, twists)
	picker.picked.connect(func(id: String):
		pending_twists = []
		if id != "":
			twists.append(id)
			run_log.append("twist: %s" % Twists.ALL[id].name)
		_show_wheel())
	add_child(picker)
	_update_labels()


## Compendium counts (save_data.gd codex_add), saved at once. Not in God Mode.
func _codex_add(what: String, key: String) -> void:
	if god_mode or key == "":
		return
	save.codex_add(what, key)
	save.save_file()


## Shows a banner with a combo's name (and what it does, with design info
## on). 2.0: combos switch on at the start of a game, from the loadout.
func _announce_combo(id: String) -> void:
	var c: Dictionary = Upgrades.COMBOS[id]
	run_log.append("combo: %s" % c.name)
	var layer := CanvasLayer.new()
	layer.layer = 45
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.position = Vector2(0, 70)
	col.size = Vector2(FIELD.x, 120)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	layer.add_child(col)
	var title := UIStyle.label("COMBO: %s" % c.name.to_upper(), 40, Color(1.0, 0.85, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	if Settings.full_info:
		var d := UIStyle.label(c.desc, 18, UIStyle.COLOR_TEXT)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(d)
	add_child(layer)
	col.modulate.a = 0.0
	var t := layer.create_tween()
	t.tween_property(col, "modulate:a", 1.0, 0.2)
	t.tween_interval(2.6)
	t.tween_property(col, "modulate:a", 0.0, 0.4)
	t.tween_callback(layer.queue_free)


# --- Map events (events.gd) ---------------------------------------------------

## The Arcade Cabinet is over: spin the same stop again.
func _finish_event() -> void:
	_prepare_step()
	_show_wheel()


## The Rival (2.0: a wheel card from the second loop): plays like one
## opponent drawn at the start of each game, named The Rival, in gold. Each
## meeting adds an AI upgrade and multiplies its coins by the meetings so far.
func _make_rival() -> Dictionary:
	var o := Opponents.make(rival_id, "", floor_number, heat)
	o.name = "The Rival"
	o.color = Events.RIVAL_COLOR
	o.key = "rival"
	o.rival = true
	var ups: Dictionary = o.get("upgrades", {}).duplicate()
	for i in rival_meetings + 1:   # one more upgrade every meeting
		var u: String = Opponents.GAMBLER_POOL.pick_random()
		ups[u] = ups.get(u, 0) + 1
	o.upgrades = ups
	o.coin_mult = rival_meetings + 1
	return o


## Arcade Cabinet: a CABINET_TIME rally against a wall that returns
## everything. Each of your returns scores; a miss just serves again.
func _start_cabinet() -> void:
	var o := Opponents.make("wall", "", floor_number, 0)
	o.id = "cabinet"
	o.key = ""                     # not in the compendium
	o.name = "Arcade Cabinet"
	o.cabinet = true
	o.height = 6.2
	o.speed = 3000.0
	o.aim_error = 0.0
	o.misread = 0.0
	o.upgrades = {}
	o.color = Events.COLOR
	cabinet_time = Events.CABINET_TIME
	cabinet_loop = loops_cleared
	run_log.append("Arcade Cabinet")
	_on_opponent_chosen(o)


func _tick_cabinet(delta: float) -> void:
	if not opponent.get("cabinet", false) or not (state == State.SERVING or state == State.PLAYING):
		return
	cabinet_time -= delta
	match_label.text = "ARCADE CABINET  ·  %d s" % ceili(maxf(cabinet_time, 0.0))
	if cabinet_time <= 0.0:
		_end_cabinet(true)


## The Arcade Cabinet rally ends: time ran out (`survived`) or you missed.
func _end_cabinet(survived: bool) -> void:
	balls.clear()
	reset_pending = false          # no serve after the goal freeze
	state = State.MAP
	if survived:
		sfx.play("win")
	_finish_event()


# --- Shop ------------------------------------------------------------------

## Active button pressed during play.
## The Active button. The first time any Active is used, the "how to use
## it" line stops showing before serves.
func _use_active() -> void:
	_fire_active()
	if active_cooldown > 0.0 and not save.data.get("active_taught", false):
		save.data.active_taught = true
		save.save_file()


func _fire_active() -> void:
	if active_id == "":
		return
	if active_cooldown > 0.0 or sabotaged.has(active_id) or usurped != "":
		sfx.play("denied")
		return
	match active_id:
		"dash":
			dash_timer = Upgrades.DASH_TIME
			active_cooldown = Upgrades.DASH_COOLDOWN
			sfx.play("dash")
			_spawn_sparks(Vector2(player_paddle.face_x(), player_paddle.y), Vector2(-1, 0),
					Upgrades.TYPE_COLORS["Active"], 8)
		"pulse_shot":
			active_cooldown = Upgrades.PULSE_COOLDOWN
			pulse_pressed_at = clock
			# Pressed just *after* a hit: boost that return now.
			if clock - last_player_hit_at <= Upgrades.PULSE_WINDOW and balls.has(last_player_hit_ball):
				_pulse(last_player_hit_ball)
			else:
				sfx.play("charge")
		"barrier":
			_raise_barrier(0)
			active_cooldown = Upgrades.BARRIER_COOLDOWN
		"stasis":
			_cast_stasis()
			active_cooldown = Upgrades.STASIS_COOLDOWN
		"blink":
			var target := _blink_target()
			if target == null:
				sfx.play("denied")
				return
			_blink(player_paddle, target.pos.y)
			active_cooldown = Upgrades.BLINK_COOLDOWN
		"rewind":
			_rewind()
			active_cooldown = Upgrades.REWIND_COOLDOWN
		"split_shot":
			# Split every ball in play (as many as the ball cap allows).
			var split_any := false
			for b in balls.duplicate():
				if balls.size() >= Upgrades.MAX_BALLS:
					break
				_split(b)
				split_any = true
			if not split_any:
				sfx.play("denied")
				return
			active_cooldown = Upgrades.SPLIT_COOLDOWN
	active_cooldown *= active_cd_mult  # the Active's tree level


## Barrier: a wall in front of `side`'s goal for a moment.
func _raise_barrier(side: int) -> void:
	barrier_timers[side] = Upgrades.BARRIER_TIME
	sfx.play("shield", 1.3)
	var x := BARRIER_X if side == 0 else FIELD.x - BARRIER_X
	_spawn_sparks(Vector2(x, FIELD.y / 2.0), Vector2(1 if side == 0 else -1, 0), Upgrades.TYPE_COLORS["Active"], 12)


## Stasis: every ball in play slows to 40% for a moment.
func _cast_stasis() -> void:
	stasis_timer = Upgrades.STASIS_TIME
	sfx.play("ghost", 0.6)
	for b in balls:
		_spawn_sparks(b.pos, Vector2.UP, COLOR_GHOST, 8)


## Blink: the ball to blink toward. The next one coming at you, else the
## nearest one (null if no ball is in play).
func _blink_target() -> Ball:
	var best: Ball = null
	var best_time := INF
	for b in balls:
		if b.vel.x < 0.0:
			var t: float = (b.pos.x - player_paddle.face_x()) / -b.vel.x
			if t > -0.1 and t < best_time:
				best_time = t
				best = b
	if best == null:
		for b in balls:
			if best == null or absf(b.pos.x - player_paddle.face_x()) < absf(best.pos.x - player_paddle.face_x()):
				best = b
	return best


## Blink: paddle `p` teleports up to BLINK_PX toward height `y`. A teleport
## isn't a swing, so it doesn't aim the next return.
func _blink(p: Paddle, y: float) -> void:
	var from := Vector2(p.face_x(), p.y)
	_move_paddle(p, p.y + clampf(y - p.y, -Upgrades.BLINK_PX, Upgrades.BLINK_PX), 1.0)
	p.vel = 0.0
	_snap_drawn(p)
	p.flash = FLASH_TIME
	sfx.play("dash", 1.4)
	var color: Color = Upgrades.TYPE_COLORS["Active"]
	_spawn_sparks(from, Vector2.UP if p.y < from.y else Vector2.DOWN, color, 8)
	rings.append({pos = Vector2(p.face_x(), p.y), life = 0.2, max_life = 0.2, radius = 40.0, color = color})


## Rewind: every ball jumps back to where (and how) it was REWIND_TIME ago,
## or as far back as it goes if it's younger than that.
func _rewind() -> void:
	sfx.play("ghost", 0.5)
	for b in balls:
		if b.history.is_empty():
			continue
		var past: Dictionary = b.history[0]
		for entry in b.history:        # the newest one at least REWIND_TIME old
			if entry.t <= clock - Upgrades.REWIND_TIME + 0.001:
				past = entry
		_spawn_sparks(b.pos, -b.vel.normalized(), COLOR_GHOST, 8)
		b.pos = past.pos
		b.vel = past.vel
		b.spin = past.spin
		b.trail.clear()
		b.prev_pos = b.pos         # jump there, don't slide
		b.history = [past]
		rings.append({pos = b.pos, life = 0.3, max_life = 0.3, radius = 36.0, color = COLOR_GHOST})


## Pulse Shot lands: this return flies at double speed. Only this shot —
## the next hit continues from the normal rally speed.
func _pulse(b: Ball) -> void:
	pulse_pressed_at = -INF
	last_player_hit_at = -INF
	b.vel *= Upgrades.PULSE_SPEED_MULT
	sfx.play("pulse", _speed_pitch(b))
	player_paddle.flash = FLASH_TIME * 2.0
	_spawn_sparks(b.pos, b.vel.normalized(), Upgrades.TYPE_COLORS["Active"], 14)
	_add_shake(0.4)


## Split Shot: the ball splits into two halves flying off at right angles
## to its path, one to each side, at the same speed.
func _split(b: Ball) -> void:
	var twin := b.clone() as Ball
	var forward := 1.0 if b.vel.x >= 0.0 else -1.0
	b.vel = _keep_crossing(b.vel.rotated(Upgrades.SPLIT_ANGLE), forward)
	twin.vel = _keep_crossing(twin.vel.rotated(-Upgrades.SPLIT_ANGLE), forward)
	balls.append(twin)
	sfx.play("split", _speed_pitch(b))
	_spawn_sparks(b.pos, b.vel.normalized(), COLOR_BALL, 10)


## Safety net for split halves: a ball moving (almost) straight up and down
## would bounce between the walls forever and the point could never end. If
## less than SPLIT_MIN_ACROSS of its speed goes across the field, tilt it to
## that minimum, drifting in the `forward` direction the ball was travelling.
func _keep_crossing(v: Vector2, forward: float) -> Vector2:
	var speed := v.length()
	if absf(v.x) >= speed * Upgrades.SPLIT_MIN_ACROSS:
		return v
	var across := speed * Upgrades.SPLIT_MIN_ACROSS
	var updown := 1.0 if v.y >= 0.0 else -1.0
	return Vector2(forward * across, updown * sqrt(speed * speed - across * across))


# --- Run map ---------------------------------------------------------------

## What the current stop is: "match", "elite" or "boss".
func _stop() -> String:
	return Opponents.STOPS[mini(step, Opponents.STOPS.size() - 1)]


func _is_boss_step() -> bool:
	return _stop() == "boss"


## "MATCH 2", "ELITE", "BOSS" — for the header.
func _stop_title() -> String:
	if _stop() != "match":
		return _stop().to_upper()
	return "MATCH %d" % (Opponents.STOPS.slice(0, step + 1).count("match"))


## A new floor. (2.0: the boss is picked by the wheel at the boss stop.)
func _start_floor() -> void:
	floor_boss = ""
	_floor_music()


## This floor's music, with the next floor's rendering in the background.
func _floor_music() -> void:
	music.loop_index = loops_cleared   # Art lab music packs cycle their playlist by loop
	music.want("floor%d" % floor_number)
	if floor_number < _final_floor():
		music.prefetch("floor%d" % (floor_number + 1))


## New stop: fill the wheel once, so leaving and coming back doesn't
## change it. Normal stops hold WHEEL_CARDS opponents from the floor's band
## (now and then The Rival or the Arcade Cabinet in place of one); the Elite
## stop their Elite versions; the boss stop the floor's boss pool.
func _prepare_step() -> void:
	daily_draws = {}
	_daily_seed("wheel")
	match _stop():
		"boss":
			spin_cards = Opponents.boss_pool(floor_number, used_bosses).map(
					func(id): return Opponents.make_boss(id, floor_number, heat))
		"elite":
			spin_cards = Opponents.roll_choices(floor_number, Opponents.WHEEL_CARDS, heat, used, true)
		_:
			spin_cards = Opponents.roll_choices(floor_number, Opponents.WHEEL_CARDS, heat, used)
			if spin_cards.size() > 2 and loops_cleared >= 1 and rival_key != _floor_key() \
					and randf() < RIVAL_CHANCE:
				spin_cards[-1] = _make_rival()
			elif spin_cards.size() > 2 and cabinet_loop != loops_cleared and randf() < CABINET_CHANCE:
				spin_cards[-1] = {cabinet = true, name = "Arcade Cabinet"}
			spin_cards.shuffle()
	spin_forced = randi() % spin_cards.size() if daily else -1
	_daily_unseed()


## This floor in this game, for once-a-floor things (Nudge, The Rival).
func _floor_key() -> int:
	return loops_cleared * 10 + floor_number


## The wheel for this stop. Its result starts the match (_on_wheel_chosen).
func _show_wheel() -> void:
	_wipe()
	state = State.MAP
	balls.clear()
	var wheel := Wheel.new()
	wheel.sfx = sfx                # ticks as cards pass, a sound as it lands
	wheel.arena = arena            # 3D: the reel turns on a drum over the arena
	map_node = wheel
	var title := "FLOOR %d/%d  ·  %s" % [floor_number, _final_floor(), _stop_title()]
	var lines := []
	if loop_note != "":
		lines.append(loop_note)
		loop_note = ""
	if not god_mode:
		lines.append("This game: +%d coins  ·  +%d Sparks" % [coins, run_sparks])
	var nudge := TreeData.level(run_tree, "nudge") > 0 and nudge_used_key != _floor_key()
	wheel.setup(spin_cards, title, "\n".join(lines), respins_left, nudge, spin_forced, _is_boss_step())
	wheel.respin_used.connect(func():
		respins_left -= 1
		_save_run())
	wheel.nudge_used.connect(func():
		nudge_used_key = _floor_key()
		_save_run())
	wheel.chosen.connect(func(i: int): _on_wheel_chosen(spin_cards[i]))
	add_child(wheel)
	_update_labels()
	_save_run()


## The wheel landed: the Arcade Cabinet, or the next match.
func _on_wheel_chosen(card: Dictionary) -> void:
	map_node = null
	if card.get("cabinet", false):
		_start_cabinet()
		return
	var o := card.duplicate(true)
	if o.get("rival", false):
		rival_meetings += 1
		rival_key = _floor_key()
	if o.get("boss", false):
		floor_boss = o.id
		used_bosses.append(o.id)
		if _twist("bodyguard"):
			# Bodyguard (twist): one more upgrade, like an Elite's.
			var ups: Dictionary = o.get("upgrades", {}).duplicate()
			var id: String = Opponents.GAMBLER_POOL.pick_random()
			ups[id] = ups.get(id, 0) + 1
			o.upgrades = ups
	_on_opponent_chosen(o)


## `choice` is an opponent dict from Opponents.make (or just an id).
func _on_opponent_chosen(choice) -> void:
	if choice is String:
		choice = Opponents.make(choice, "", floor_number, heat)
	opponent = choice
	opponent_id = choice.id
	if opponent.get("boss", false):
		sfx.play("boss_in")
	_start_match()


# --- Paddles ---------------------------------------------------------------

## Main paddle each side (two small ones for The Twins, each guarding half
## the goal), plus a Twin Paddle on any side that owns one. Keeps the main
## paddles where they were, so it's safe to call between points.
func _build_paddles() -> void:
	var player_y := player_paddle.y if player_paddle != null else FIELD.y / 2.0
	var ai_y := ai_paddle.y if ai_paddle != null else FIELD.y / 2.0
	player_paddle = Paddle.new(0, PADDLE_MARGIN)
	player_paddle.y = player_y
	var ai_x := FIELD.x - PADDLE_MARGIN - PADDLE_SIZE.x
	ai_paddle = Paddle.new(1, ai_x)
	ai_paddle.y = ai_y
	ai_mains = [ai_paddle]
	if opponent.get("twins", false):
		# One paddle per zone of the goal (2, or 3 for Elite Twins); the zones
		# overlap a little.
		var n: int = opponent.get("twin_count", 2)
		for i in n:
			var p := ai_paddle if i == 0 else Paddle.new(1, ai_x)
			p.min_y = FIELD.y * maxf(0.0, float(i) / n - TWINS_OVERLAP)
			p.max_y = FIELD.y * minf(1.0, float(i + 1) / n + TWINS_OVERLAP)
			p.y = FIELD.y * (i + 0.5) / n
			if i > 0:
				ai_mains.append(p)
	if opponent.has("hydra_start"):
		# The Hydra: one more piece per point you've scored. Until phase 2
		# they move as one (see _move_hydra_formation); then each guards a zone.
		var n: int = opponent.hydra_start + scores[0]
		for i in n:
			var p := ai_paddle if i == 0 else Paddle.new(1, ai_x)
			if phase2:
				p.min_y = FIELD.y * maxf(0.0, float(i) / n - TWINS_OVERLAP)
				p.max_y = FIELD.y * minf(1.0, float(i + 1) / n + TWINS_OVERLAP)
			if i > 0:
				p.y = ai_y + (i - (n - 1) / 2.0) * PADDLE_SIZE.y * opponent.hydra_height * Opponents.HYDRA_SPACING
				ai_mains.append(p)
	paddles = [player_paddle] + ai_mains
	paddles.append_array(drones)
	pendulum_shadow = null
	if opponent.has("shadow"):
		pendulum_shadow = Paddle.new(1, ai_x)
		pendulum_shadow.y = FIELD.y - ai_paddle.y
		paddles.append(pendulum_shadow)
	for side in 2:
		if side_stacks(side, "twin_paddle") > 0:
			var x := Upgrades.TWIN_X if side == 0 else FIELD.x - Upgrades.TWIN_X - PADDLE_SIZE.x
			var twin := Paddle.new(side, x, false)
			twin.size = Vector2(PADDLE_SIZE.x, Upgrades.TWIN_HEIGHT)
			twin.y = FIELD.y / 2.0
			paddles.append(twin)
	paddles.append_array(afterimages)
	_update_paddle_sizes()


func _update_paddle_sizes() -> void:
	player_paddle.size = _paddle_size(0)
	for p in ai_mains:
		p.size = _paddle_size(1)
	if pendulum_shadow != null:
		pendulum_shadow.size = _paddle_size(1) * Vector2(1.0, opponent.shadow)


func _move_player(delta: float) -> void:
	if attract:
		_move_attract_player(delta)
		return
	var dir := _input_dir(0)
	if dir != 0.0:
		pointer_active = false     # keys or a stick take over from the mouse
	elif pointer_active and not versus:
		# Head for the pointer at the paddle's normal top speed (Quick Feet and
		# Dash still count), arriving exactly instead of overshooting.
		var step := _paddle_speed(0) * delta
		if step > 0.0:
			dir = clampf((pointer_y - player_paddle.y) / step, -1.0, 1.0)
	_move_paddle(player_paddle, player_paddle.y + dir * _paddle_speed(0) * delta, delta)
	_move_twins(0, delta)


## Up / down input for a human paddle, -1..1. Alone you can use W/S or the
## arrows and any gamepad; in versus, player 1 (side 0) has W/S and the first
## gamepad, player 2 (side 1) the arrows and the second.
func _input_dir(side: int) -> float:
	# 3D: the paddle moves across the screen, so left / right (A/D, the
	# arrows, the stick's x) steer it; up / down still work as before.
	var keys := [[KEY_A, KEY_LEFT, KEY_W, KEY_UP], [KEY_D, KEY_RIGHT, KEY_S, KEY_DOWN]]
	if versus:
		keys = [[KEY_A, KEY_W], [KEY_D, KEY_S]] if side == 0 else [[KEY_LEFT, KEY_UP], [KEY_RIGHT, KEY_DOWN]]
	var dir := 0.0
	if keys[0].any(func(k): return Input.is_physical_key_pressed(k)):
		dir -= 1.0
	if keys[1].any(func(k): return Input.is_physical_key_pressed(k)):
		dir += 1.0
	# Gamepad: left stick or d-pad.
	var pads := Input.get_connected_joypads()
	if versus:
		pads = pads.slice(side, side + 1)
	elif pads.has(solo_pad):
		pads = [solo_pad]          # solo: only the pad in use, so a second pad's drift can't nudge you
	else:
		pads = pads.slice(0, 1)
	for pad in pads:
		var stick := Input.get_joy_axis(pad, JOY_AXIS_LEFT_X)
		if absf(stick) > STICK_DEADZONE:
			dir += stick
		if Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_LEFT):
			dir -= 1.0
		if Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_RIGHT):
			dir += 1.0
	return clampf(dir, -1.0, 1.0)


func _move_ai(delta: float) -> void:
	if versus:                     # player 2
		_move_paddle(ai_paddle, ai_paddle.y + _input_dir(1) * _paddle_speed(1) * delta, delta)
		return
	if not drones.is_empty() and (state == State.PLAYING or state == State.SERVING):
		_move_drones(delta)
	# Chase the incoming ball that will arrive first; otherwise drift back to
	# the middle of its zone. (The Twins: each paddle only chases balls headed
	# for its own half.)
	var incoming := _first_incoming_ball()
	var smoke := incoming != null and incoming.ghost_timer > 0.0 and _combo("smoke_and_mirrors")
	if state == State.PLAYING and incoming != null and (incoming.ghost_timer <= 0.0 or smoke):
		# A ghosted ball can't be seen: keep the old guess. A Decoy fools it
		# (Smoke and Mirrors: for as long as the ball is invisible).
		ai_seen_y = incoming.decoy_pos().y if incoming.decoy_timer > 0.0 or smoke else incoming.pos.y
	if opponent.has("blink_px"):
		_move_blinker(incoming, delta)
		_move_twins(1, delta)
		return
	if opponent.get("pendulum", false):
		_move_pendulum(incoming, delta)
		_move_twins(1, delta)
		return
	_ai_try_dash(incoming)
	if opponent.has("hydra_start") and not phase2 and ai_mains.size() > 1:
		_move_hydra_formation(incoming, delta)
		_move_twins(1, delta)
		return
	for p in ai_mains:
		var target: float = (p.min_y + p.max_y) / 2.0
		var aim := ai_seen_y + ai_offset
		if state == State.PLAYING and incoming != null and aim >= p.min_y and aim <= p.max_y:
			target = aim
		var diff: float = target - p.y
		var new_y: float = p.y
		if absf(diff) > 4.0:
			new_y += signf(diff) * minf(_paddle_speed(1) * delta, absf(diff))
		_move_paddle(p, new_y, delta)
	_move_twins(1, delta)


## AI Dash (DESIGN.md "AI Actives"): when the next incoming ball is close and
## its paddle can't get there in time at normal speed, it Dashes. Barrier,
## Stasis, Blink and Rewind are used the same way.
func _ai_try_dash(incoming: Ball) -> void:
	if state != State.PLAYING or incoming == null or incoming.vel.x <= 0.0:
		return
	# Whichever rescue Active it has ready: Dash first, then Barrier / Stasis.
	var rescue := ""
	for id in ["dash", "blink", "barrier", "stasis", "rewind"]:
		if ai_actives.has(id) and ai_cooldowns.get(id, 0.0) <= 0.0:
			rescue = id
			break
	if rescue == "":
		return
	var arrive := (ai_paddle.face_x() - incoming.pos.x) / incoming.vel.x
	if arrive > Opponents.AI_DASH_LOOKAHEAD or arrive < 0.0:
		return
	var gap := absf(ai_seen_y + ai_offset - ai_paddle.y) - ai_paddle.size.y * 0.4
	if gap <= 0.0 or gap / _paddle_speed(1) <= arrive:
		return
	_ai_cooldown(rescue)
	match rescue:
		"dash":
			ai_dash_timer = Upgrades.DASH_TIME
			sfx.play("dash", 0.8)
			_spawn_sparks(Vector2(ai_paddle.face_x(), ai_paddle.y), Vector2.RIGHT, Upgrades.TYPE_COLORS["Active"], 8)
		"barrier":
			_raise_barrier(1)
		"stasis":
			_cast_stasis()
		"blink":
			_blink(ai_paddle, ai_seen_y + ai_offset)
		"rewind":
			_rewind()


func _ai_cooldown(id: String) -> void:
	var mult: float = opponent.get("phase2_ai_cooldown_mult", 1.0) if phase2 else 1.0
	ai_cooldowns[id] = Upgrades.cooldown(id) * mult


## AI Pulse Shot / Split Shot: fired right after its own hit, when ready.
func _ai_after_hit(b: Ball) -> void:
	if ai_actives.has("pulse_shot") and ai_cooldowns.get("pulse_shot", 0.0) <= 0.0:
		_ai_cooldown("pulse_shot")
		b.vel *= Upgrades.PULSE_SPEED_MULT
		sfx.play("pulse", _speed_pitch(b) * 0.8)
		ai_paddle.flash = FLASH_TIME * 2.0
		_spawn_sparks(b.pos, b.vel.normalized(), Upgrades.TYPE_COLORS["Active"], 14)
		_add_shake(0.4)
	elif ai_actives.has("split_shot") and ai_cooldowns.get("split_shot", 0.0) <= 0.0 \
			and balls.size() < Upgrades.MAX_BALLS:
		_ai_cooldown("split_shot")
		_split(b)


## The Usurper takes your Active for the rest of the match (and uses it);
## with no Active to take, it gets Pulse Shot.
func _usurp() -> void:
	if usurped != "" or ai_actives.has("pulse_shot") and active_id == "":
		return
	var taken := active_id if active_id != "" else "pulse_shot"
	usurped = active_id
	if not ai_actives.has(taken):
		ai_actives.append(taken)
	ai_cooldowns[taken] = 0.0
	sfx.play("phase")
	_update_labels()


## The Hydra before phase 2: its pieces move as one, with gaps between them.
func _move_hydra_formation(incoming: Ball, delta: float) -> void:
	var n := ai_mains.size()
	var piece_h: float = ai_mains[0].size.y
	var spacing := piece_h * Opponents.HYDRA_SPACING
	var span := spacing * (n - 1) + piece_h
	var centre: float = (ai_mains[0].y + ai_mains[n - 1].y) / 2.0
	var target := FIELD.y / 2.0
	if state == State.PLAYING and incoming != null:
		# Line up the nearest piece with the ball.
		var aim := ai_seen_y + ai_offset
		var best := INF
		for i in n:
			var offset := (i - (n - 1) / 2.0) * spacing
			if absf(aim - (centre + offset)) < absf(best):
				best = aim - (centre + offset)
		target = centre + best
	target = clampf(target, span / 2.0, FIELD.y - span / 2.0)
	var step := clampf(target - centre, -_paddle_speed(1) * delta, _paddle_speed(1) * delta)
	if absf(target - centre) <= 4.0:
		step = 0.0
	for i in n:
		_move_paddle(ai_mains[i], centre + step + (i - (n - 1) / 2.0) * spacing, delta)


## The Pendulum never stands still: it chases at full speed when it can,
## otherwise keeps drifting at its minimum speed, bouncing off the ends,
## and takes PENDULUM_REVERSE_TIME to turn around. Elite: a shadow paddle
## mirrors it top-to-bottom.
func _move_pendulum(incoming: Ball, delta: float) -> void:
	var p := ai_paddle
	var top := _paddle_speed(1)
	var min_speed := top * Opponents.PENDULUM_MIN_FRAC
	var accel := 2.0 * top / Opponents.PENDULUM_REVERSE_TIME
	var heading := 1.0 if pendulum_vel >= 0.0 else -1.0
	var want := heading * min_speed
	if state == State.PLAYING and incoming != null:
		var diff := ai_seen_y + ai_offset - p.y
		if absf(diff) > 12.0:
			want = signf(diff) * top
	# Start turning early enough to stop before the end of its range, so it
	# swings back instead of sitting against the wall.
	var half := p.size.y / 2.0
	var braking := pendulum_vel * pendulum_vel / (2.0 * accel) + 2.0
	if p.y - half - p.min_y <= braking and want < 0.0 and pendulum_vel <= 0.0:
		want = min_speed
	elif p.max_y - (p.y + half) <= braking and want > 0.0 and pendulum_vel >= 0.0:
		want = -min_speed
	pendulum_vel = move_toward(pendulum_vel, want, accel * delta)
	if signf(pendulum_vel) == signf(want) and absf(pendulum_vel) < min_speed:
		pendulum_vel = signf(want) * min_speed     # only a reversal dips below the minimum
	_move_paddle(p, p.y + pendulum_vel * delta, delta)
	if p.vel == 0.0 and pendulum_vel != 0.0:
		pendulum_vel = -signf(pendulum_vel) * min_speed    # hit an end: bounce off it
	if pendulum_shadow != null:
		_move_paddle(pendulum_shadow, FIELD.y - p.y, delta)


## The Blinker doesn't slide: every blink_interval it hops up to blink_px
## toward where it wants to be, flickering for BLINK_TELL s before each hop.
func _move_blinker(incoming: Ball, delta: float) -> void:
	var p := ai_paddle
	var target: float = (p.min_y + p.max_y) / 2.0
	if state == State.PLAYING and incoming != null:
		target = ai_seen_y + ai_offset
	var hop := clampf(target - p.y, -opponent.blink_px, opponent.blink_px)
	blink_timer -= delta
	blink_tell = blink_timer <= Opponents.BLINK_TELL and absf(hop) > 6.0
	if blink_timer > 0.0:
		_move_paddle(p, p.y, delta)
		return
	blink_timer = opponent.blink_interval
	if absf(hop) > 6.0:
		_spawn_sparks(Vector2(p.face_x(), p.y), Vector2.UP if hop > 0.0 else Vector2.DOWN, _paddle_color(1), 5)
		_move_paddle(p, p.y + hop, delta)
		p.vel = 0.0                # a hop isn't a swing: it doesn't aim the return


## Twin paddles mirror their main paddle top-to-bottom, so together they
## cover both halves of the field.
func _move_twins(side: int, delta: float) -> void:
	var main := player_paddle if side == 0 else ai_paddle
	for p in paddles:
		if p.side == side and not p.is_main and not p.drone and not p.afterimage:
			_move_paddle(p, FIELD.y - main.y, delta)


func _move_paddle(p: Paddle, new_y: float, delta: float) -> void:
	var old_y := p.y
	var half := p.size.y / 2.0
	# The Squeeze's walls close in on every paddle's range too.
	var lo := maxf(p.min_y, squeeze) + half
	var hi := minf(p.max_y, FIELD.y - squeeze) - half
	p.y = clampf(new_y, lo, hi) if lo <= hi else (lo + hi) / 2.0
	p.vel = (p.y - old_y) / delta  # 0 when pinned against a wall


func _first_incoming_ball() -> Ball:
	var best: Ball = null
	var best_time := INF
	for b in balls:
		if b.vel.x > 0.0:
			var t: float = (ai_paddle.face_x() - b.pos.x) / b.vel.x
			if t > -0.1 and t < best_time:
				best_time = t
				best = b
	return best


## Where the AI will aim for the next incoming ball: a little off, or — on a
## misread — badly off (the Rookie and Intermediate tiers "sometimes misread the ball").
func _roll_ai_offset() -> void:
	if randf() < opponent.misread:
		ai_offset = randf_range(Opponents.MISREAD_MIN, Opponents.MISREAD_MAX) * (1 if randf() < 0.5 else -1)
	else:
		ai_offset = randf_range(-opponent.aim_error, opponent.aim_error)


# --- Ball ------------------------------------------------------------------

func _move_ball(b: Ball, delta: float) -> void:
	var r := BALL_SIZE / 2.0

	# Curveball spin turns the path in an arc (speed unchanged); Magnet pulls.
	if b.spin != 0.0:
		var forward := 1.0 if b.vel.x >= 0.0 else -1.0
		b.vel = b.vel.rotated(b.spin * delta)
		# Strong spin can't curl the ball into going straight up and down (or
		# back the way it came): it straightens out and the spin is spent.
		if absf(b.vel.x) < b.vel.length() * Upgrades.SPLIT_MIN_ACROSS or b.vel.x * forward < 0.0:
			b.vel = _keep_crossing(Vector2(absf(b.vel.x) * forward, b.vel.y), forward)
			b.spin = 0.0
		b.spin_angle += b.spin * 40.0 * delta    # visible stripe spins with it
		b.spin *= exp(-delta / Upgrades.CURVE_DECAY)
		if absf(b.spin) < 0.005:
			b.spin = 0.0
	_apply_magnets(b, delta)
	_apply_repel(b, delta)
	_apply_vortices(b, delta)
	if opponent.has("tide"):
		b.vel.y += tide_dir * opponent.tide * delta
	if _twist("wobble") and state == State.PLAYING:
		b.pos.y += cos(clock * Twists.WOBBLE_RATE + b.get_instance_id() % 7) * Twists.WOBBLE_SPEED * delta

	# Rewind keeps a short history; [0] stays the newest entry at least
	# REWIND_TIME old.
	b.history.append({t = clock, pos = b.pos, vel = b.vel, spin = b.spin})
	while b.history.size() > 1 and b.history[1].t <= clock - Upgrades.REWIND_TIME:
		b.history.pop_front()

	var prev: Vector2 = b.pos
	b.pos += b.vel * delta * _tempo() * (Upgrades.STASIS_MULT if stasis_timer > 0.0 else 1.0)
	b.decoy_timer = maxf(b.decoy_timer - delta, 0.0)
	_update_lob(b, prev, delta)
	_update_late_break(b, prev)

	# Ghost Ball: invisible to the opponent for a moment after crossing mid-field.
	b.ghost_timer = maxf(b.ghost_timer - delta, 0.0)
	if b.ghost_armed and prev.x < FIELD.x / 2.0 and b.pos.x >= FIELD.x / 2.0:
		b.ghost_armed = false
		b.ghost_timer = Upgrades.GHOST_TIME
		_on_ghost(b)

	# Top / bottom walls. Spin flips so a curving ball bends away from the wall.
	if b.pos.y - r < squeeze or b.pos.y + r > FIELD.y - squeeze:
		var top: bool = b.pos.y - r < squeeze
		b.pos.y = squeeze + r if top else FIELD.y - squeeze - r
		b.vel.y = absf(b.vel.y) if top else -absf(b.vel.y)
		b.spin = -b.spin
		if b.last_hitter == 0 and not b.banked and b.spin != 0.0 and _combo("bank_shot"):
			b.spin *= 2.0          # Bank Shot: bends twice as hard off the wall
			b.banked = true
		b.traced = false           # Tracer: shown up to the first bounce
		_apply_ricochet(b)
		_on_wall_hit(b)

	# Paddle faces: did the ball's leading edge cross a face this frame?
	# (Checked against the movement, so a fast ball can't tunnel through.)
	# Every paddle has one face, towards the opponent. A ball reaching a
	# mid-field paddle (Twin Paddle) from behind passes straight through it.
	var hit := false
	for p in paddles:
		var d: int = p.dir()   # the way this face sends the ball
		if b.vel.x * d >= 0.0:
			continue           # moving away from this face
		var face: float = p.face_x()
		var lead_prev := prev.x - r * d
		var lead_now: float = b.pos.x - r * d
		if (lead_prev - face) * d >= 0.0 and (lead_now - face) * d <= 0.0 \
				and absf(b.pos.y - p.y) <= p.size.y / 2.0 + r:
			b.pos.x = face + r * d
			_paddle_return(b, p, d)
			hit = true
			break

	if not hit:
		hit = _drone_back(b, prev)
	if not hit:
		hit = _hit_fortress(b, prev)
	if not hit:
		# Main paddles' top/bottom edges (side saves and deflects).
		for p in paddles:
			if p.is_main and b.vel.x * p.dir() < 0.0 and _side_hit(b, p):
				hit = true
				break
	if not hit:
		# Mid-field paddles' top/bottom edges: knocked away up or down
		# (unless the ball is passing through from behind).
		for p in paddles:
			if not p.is_main and not p.afterimage:
				_edge_knock(b, p, prev)

	# The Architect's walls: the ball bounces off any side.
	if not hit and not walls.is_empty():
		_collide_walls(b, prev)

	# Barrier (Active): a wall in front of the goal while it's up.
	if b.vel.x < 0.0 and barrier_timers[0] > 0.0 and b.pos.x - r <= BARRIER_X:
		_barrier_block(b, 0)
	elif b.vel.x > 0.0 and barrier_timers[1] > 0.0 and b.pos.x + r >= FIELD.x - BARRIER_X:
		_barrier_block(b, 1)

	# Shield Wall: an invisible-until-needed barrier in front of the goal.
	if b.vel.x < 0.0 and shields[0] > 0 and not sabotaged.has("shield_wall") and b.pos.x - r <= SHIELD_X:
		_shield_block(b, 0)
	elif b.vel.x > 0.0 and shields[1] > 0 and b.pos.x + r >= FIELD.x - SHIELD_X:
		_shield_block(b, 1)

	# Ball centre past the screen edge -> point. (Paddles sit well inside the
	# edge, so it's unreachable by then.) The goal freeze shows it half in.
	if b.pos.x < 0.0:
		_score(1, b)
	elif b.pos.x > FIELD.x:
		_score(0, b)


## The Vortex: a ball inside a vortex has its path turned, hardest at the
## centre. It can't be turned into going straight up and down or backward.
func _apply_vortices(b: Ball, delta: float) -> void:
	for v in vortices:
		var d: float = b.pos.distance_to(v.pos)
		if d >= Opponents.VORTEX_RADIUS:
			continue
		var forward := 1.0 if b.vel.x >= 0.0 else -1.0
		b.vel = b.vel.rotated(v.dir * Opponents.VORTEX_TURN * (1.0 - d / Opponents.VORTEX_RADIUS) * delta)
		if absf(b.vel.x) < b.vel.length() * Upgrades.SPLIT_MIN_ACROSS or b.vel.x * forward < 0.0:
			b.vel = _keep_crossing(Vector2(absf(b.vel.x) * forward, b.vel.y), forward)


## The Vortex: `count` vortices stacked in mid-field, alternating spin.
func _build_vortices() -> void:
	vortices = []
	var count: int = opponent.get("phase2_vortex_count", 0) if phase2 else opponent.get("vortex_count", 0)
	for i in count:
		var y := FIELD.y / 2.0 + (i - (count - 1) / 2.0) * (300.0 if count == 2 else 200.0)
		var drift: Vector2 = Vector2.from_angle(randf() * TAU) * opponent.get("vortex_drift", 0.0)
		vortices.append({pos = Vector2(FIELD.x / 2.0, y), dir = 1.0 if i % 2 == 0 else -1.0, drift = drift})


## Elite Vortex: vortices wander slowly inside a mid-field box.
func _move_vortices(delta: float) -> void:
	var box: Rect2 = Opponents.VORTEX_BOX
	for v in vortices:
		if v.drift == Vector2.ZERO:
			continue
		v.pos += v.drift * delta
		if v.pos.x < box.position.x or v.pos.x > box.end.x:
			v.drift.x = -v.drift.x
		if v.pos.y < box.position.y or v.pos.y > box.end.y:
			v.drift.y = -v.drift.y
		v.pos = v.pos.clamp(box.position, box.end)


## Late Break: a return by a side that owns it speeds up as it crosses
## mid-field, heading for the other side.
func _update_late_break(b: Ball, prev: Vector2) -> void:
	if b.late_side < 0:
		return
	var mid := FIELD.x / 2.0
	var crossed := prev.x < mid and b.pos.x >= mid if b.late_side == 0 else prev.x >= mid and b.pos.x < mid
	if not crossed:
		return
	var bonus := Upgrades.LATE_BREAK_BONUS * side_stacks(b.late_side, "late_break")
	if b.late_side == 0 and b.late_slow and _combo("knuckleball"):
		bonus = Upgrades.KNUCKLE_BONUS     # Knuckleball: the slow one breaks hard
	b.vel *= 1.0 + bonus
	b.late_side = -1
	_spawn_sparks(b.pos, b.vel.normalized(), Upgrades.TYPE_COLORS["Ball"], 6)


## The Lobber's return: slow until it crosses mid-field, then it ramps up
## to lob_end x the speed it would have had, over lob_ramp seconds.
func _update_lob(b: Ball, prev: Vector2, delta: float) -> void:
	if b.lob_armed and prev.x >= FIELD.x / 2.0 and b.pos.x < FIELD.x / 2.0:
		b.lob_armed = false
		b.lob_t = 0.0
		_spawn_sparks(b.pos, b.vel.normalized(), _paddle_color(1), 8)
	if b.lob_t < 0.0:
		return
	b.lob_t += delta
	var k := minf(b.lob_t / opponent.lob_ramp, 1.0)
	b.vel = b.vel.normalized() * b.lob_base * lerpf(opponent.lob_start, opponent.lob_end, k)
	if k >= 1.0:
		b.lob_t = -1.0


## The Hive: a ball coming at a drone from behind (moving toward you) is
## knocked back toward the Hive's own goal. Returns true on a knock.
func _drone_back(b: Ball, prev: Vector2) -> bool:
	if drones.is_empty() or b.vel.x >= 0.0:
		return false
	var r := BALL_SIZE / 2.0
	for d in drones:
		var back: float = d.x + d.size.x
		if prev.x - r >= back and b.pos.x - r <= back and absf(b.pos.y - d.y) <= d.size.y / 2.0 + r:
			b.pos.x = back + r
			b.vel.x = absf(b.vel.x)
			d.flash = FLASH_TIME
			sfx.play("crack", _speed_pitch(b))
			_spawn_sparks(b.pos, Vector2.RIGHT, _paddle_color(1), 8)
			return true
	return false


## Magnet: a paddle pulls an incoming ball towards its centre when it's close.
func _apply_magnets(b: Ball, delta: float) -> void:
	for side in 2:
		var strength := side_stacks(side, "magnet")
		if strength == 0:
			continue
		var p := player_paddle if side == 0 else ai_paddle
		if b.vel.x * p.dir() >= 0.0:
			continue               # only balls coming towards this paddle
		if absf(b.pos.x - p.face_x()) < Upgrades.MAGNET_RANGE:
			var pull := clampf((p.y - b.pos.y) / 80.0, -1.0, 1.0)
			b.vel.y += pull * Upgrades.MAGNET_ACCEL * strength * delta


## The Repeller: near your paddle, an incoming ball is pushed away from its
## centre toward its tips (one Magnet stack outpulls the base push).
func _apply_repel(b: Ball, delta: float) -> void:
	if not opponent.has("repel") or b.vel.x >= 0.0:
		return
	var p := player_paddle
	if absf(b.pos.x - p.face_x()) < opponent.repel_range:
		var push := clampf((b.pos.y - p.y) / 80.0, -1.0, 1.0)
		b.vel.y += push * opponent.repel * delta


## Ricochet: balls you hit last speed up off the top and bottom walls.
func _apply_ricochet(b: Ball) -> void:
	if b.last_hitter < 0:
		return
	var n := side_stacks(b.last_hitter, "ricochet")
	if n == 0:
		return
	var speed := minf(b.vel.length() * (1.0 + Upgrades.RICOCHET_BONUS * n),
			BALL_MAX_SPEED * Upgrades.RICOCHET_MAX_MULT)
	b.vel = b.vel.normalized() * speed


func _barrier_block(b: Ball, side: int) -> void:
	var r := BALL_SIZE / 2.0
	b.pos.x = BARRIER_X + r if side == 0 else FIELD.x - BARRIER_X - r
	b.vel.x = absf(b.vel.x) if side == 0 else -absf(b.vel.x)
	b.vel *= 1.0 + Upgrades.AFTERSHOCK_BONUS * side_stacks(side, "aftershock")
	b.spin = 0.0
	b.last_hitter = side
	sfx.play("shield", 1.3)
	_squash(b, Vector2(1.0 - SQUASH_AMOUNT, 1.0 + SQUASH_AMOUNT))
	_spawn_sparks(b.pos, Vector2(1 if side == 0 else -1, 0), Upgrades.TYPE_COLORS["Active"], 14)


func _shield_block(b: Ball, side: int) -> void:
	var r := BALL_SIZE / 2.0
	shields[side] -= 1
	if side == 0:
		b.pos.x = SHIELD_X + r
		b.vel.x = absf(b.vel.x)
	else:
		b.pos.x = FIELD.x - SHIELD_X - r
		b.vel.x = -absf(b.vel.x)
	b.vel *= 1.0 + Upgrades.AFTERSHOCK_BONUS * side_stacks(side, "aftershock")
	b.spin = 0.0
	b.lob_armed = false
	b.lob_t = -1.0
	b.last_hitter = side
	sfx.play("shield")
	_squash(b, Vector2(1.0 - SQUASH_AMOUNT, 1.0 + SQUASH_AMOUNT))
	_spawn_sparks(b.pos, Vector2(1 if side == 0 else -1, 0), Upgrades.TYPE_COLORS["Survival"], 20)
	_add_shake(0.5)
	freeze_timer = SAVE_FREEZE


## Handles a ball touching a main paddle's top or bottom edge after it has
## already passed the front face. Returns true if there was contact (a save
## sends it back; a deflect knocks it up/down, still heading for goal).
func _side_hit(b: Ball, p: Paddle) -> bool:
	var r := BALL_SIZE / 2.0
	var ball_rect := Rect2(b.pos - Vector2(r, r), Vector2(BALL_SIZE, BALL_SIZE))
	if not p.rect().intersects(ball_rect):
		return false

	# Which edge: -1 = top (push ball up), +1 = bottom (push ball down).
	var edge := -1.0 if b.pos.y < p.y else 1.0
	b.pos.y = p.y + edge * (p.size.y / 2.0 + r + 0.5)

	# How long ago did the ball's leading edge pass the face?
	var d := p.dir()
	var face_x := p.face_x()
	var depth := absf((b.pos.x - r * d) - face_x)
	var time_past := depth / maxf(absf(b.vel.x), 1.0)

	var window := SIDE_SAVE_WINDOW + Upgrades.EDGE_MASTER_WINDOW * side_stacks(p.side, "edge_master")
	if p.side == 0:
		window += float(run_meta.get("edge_window", 0.0))
	if time_past <= window:
		# Pop the ball back in front of the face so it's clear of the paddle.
		b.pos.x = face_x + r * d
		var angle := edge * SIDE_SAVE_ANGLE
		b.vel = Vector2(cos(angle) * d, sin(angle)) * _return_speed(p.side)
		if p.side == 0 and _combo("pinpoint"):
			b.vel *= 1.0 + Upgrades.PINPOINT_BONUS
		_after_hit(b, p.side, 0.0, d)
		_on_side_save(b, p)
		_spawn_afterimage(p)
		return true

	b.vel.y = edge * maxf(absf(b.vel.y), absf(p.vel) + SIDE_ESCAPE_MARGIN)
	_on_deflect(b)
	return true


## Return angle: moving the paddle while hitting tilts the ball the same way,
## and hitting off-centre adds more tilt (top half = up, bottom half = down).
## Each hit also speeds the ball up a little. Your twin paddle aims with your
## main paddle's movement, so "move up -> ball goes up" holds for it too.
## `out_dir` = which way the ball is sent (+1 right, -1 left).
func _paddle_return(b: Ball, p: Paddle, out_dir: int) -> void:
	var reach := p.size.y / 2.0 + BALL_SIZE / 2.0
	var offset := clampf((b.pos.y - p.y) / reach, -1.0, 1.0)
	var aim_vel := player_paddle.vel if p.side == 0 else ai_paddle.vel
	var motion := clampf(aim_vel / PLAYER_SPEED, -1.0, 1.0)
	# Your starting paddle's face shape changes how the hit spot tilts it.
	var spot := HIT_SPOT_ANGLE
	var max_angle := MAX_BOUNCE_ANGLE
	if p == player_paddle:
		match paddle_def.get("face", ""):
			"mountain":
				spot *= Paddles.MOUNTAIN_SPOT_MULT
				max_angle = Paddles.MOUNTAIN_MAX_ANGLE
			"bowl":
				spot *= Paddles.BOWL_SPOT_MULT
	var wide := side_stacks(p.side, "wide_angle")
	spot *= 1.0 + Upgrades.WIDE_ANGLE_BONUS * wide
	max_angle += Upgrades.WIDE_ANGLE_MAX * wide
	var angle := clampf(offset * spot + motion * MOVE_ANGLE, -max_angle, max_angle)
	if p.side == 1 and opponent.get("aim_corners", false):
		angle = _corner_shot_angle(b)
	b.vel = Vector2(cos(angle) * out_dir, sin(angle)) * _return_speed(p.side)
	if absf(b.pos.y - p.y) <= p.size.y / 6.0 or (p.side == 0 and _combo("locked_in")):
		b.vel *= 1.0 + Upgrades.SWEET_SPOT_BONUS * side_stacks(p.side, "sweet_spot")   # middle third
	if p.side == 1:
		b.vel *= _changeup_mult()
	_after_hit(b, p.side, motion, out_dir)
	_on_paddle_hit(b, p, out_dir)
	if p.side == 0 and opponent.get("cabinet", false):
		_add_score(Events.CABINET_POINTS)   # Arcade Cabinet: every return scores
	if p.afterimage:
		_remove_afterimage(p)      # an afterimage returns one ball
	elif p.is_main or (p.side == 0 and not p.drone and _combo("double_vision")):
		_spawn_afterimage(p)       # Double Vision: the Twin Paddle leaves one too


## The Changeup: this return's speed multiplier (1 for everyone else).
## Strict slow / fast alternation; Elite is random, fast now and then.
func _changeup_mult() -> float:
	if not opponent.has("changeup_slow"):
		return 1.0
	changeup_count += 1
	var fast: bool = randf() < opponent.changeup_random if opponent.has("changeup_random") \
			else changeup_count % 2 == 0
	return opponent.changeup_fast if fast else opponent.changeup_slow


## The Sniper: aim straight at the corner of your goal farthest from your
## paddle (a little noise so it isn't perfect), within the normal angle limit.
func _corner_shot_angle(b: Ball) -> float:
	var top_y := BALL_SIZE * 2.0
	var bottom_y := FIELD.y - BALL_SIZE * 2.0
	var target_y := top_y if player_paddle.y > FIELD.y / 2.0 else bottom_y
	var dx := absf(b.pos.x - player_paddle.face_x())
	var angle := atan2(target_y - b.pos.y, dx) + randf_range(-0.06, 0.06)
	return clampf(angle, -MAX_BOUNCE_ANGLE, MAX_BOUNCE_ANGLE)


## The Architect's walls: check the ball's path this frame in small steps
## (so a fast ball can't skip through a wall), bounce off the side it hit,
## and chip the wall. Returns true on a hit.
func _collide_walls(b: Ball, prev: Vector2) -> bool:
	var r := BALL_SIZE / 2.0
	var travel: Vector2 = b.pos - prev
	var steps := maxi(1, ceili(travel.length() / 6.0))
	var last_free := prev
	for i in range(1, steps + 1):
		var at: Vector2 = prev + travel * (float(i) / steps)
		var ball_rect := Rect2(at - Vector2(r, r), Vector2(BALL_SIZE, BALL_SIZE))
		for w in walls:
			if not w.rect.intersects(ball_rect):
				continue
			# Which side? If the ball was already level with the wall
			# vertically, it came in from the left/right; otherwise top/bottom.
			var was := Rect2(last_free - Vector2(r, r), Vector2(BALL_SIZE, BALL_SIZE))
			var level_vertically: bool = was.end.y > w.rect.position.y and was.position.y < w.rect.end.y
			if level_vertically:
				b.vel.x = -b.vel.x
			else:
				b.vel.y = -b.vel.y
				b.spin = -b.spin
			b.pos = last_free
			_hit_wall(b, w)
			return true
		last_free = at
	return false


func _hit_wall(b: Ball, w: Dictionary) -> void:
	w.hp -= 1
	w.flash = FLASH_TIME
	_squash(b, Vector2(1.0 - SQUASH_AMOUNT * 0.7, 1.0 + SQUASH_AMOUNT * 0.7))
	if w.hp <= 0:
		walls.erase(w)
		sfx.play("wallbreak")
		_spawn_sparks(w.rect.get_center(), Vector2.UP, COLOR_WALL, 18)
		_spawn_sparks(w.rect.get_center(), Vector2.DOWN, COLOR_WALL, 18)
		_add_shake(0.35)
	else:
		sfx.play("crack", _speed_pitch(b))
		_spawn_sparks(b.pos, -b.vel.normalized(), COLOR_WALL, 6)


## The Architect builds walls until there are `count`. Each goes somewhere
## in mid-field, clear of the other walls, the serve spot and any ball.
func _build_walls(count: int) -> void:
	var built := false
	for attempt in 60:
		if walls.size() >= count:
			break
		var centre := Vector2(randf_range(WALL_ZONE.position.x, WALL_ZONE.end.x),
				randf_range(WALL_ZONE.position.y, WALL_ZONE.end.y))
		var rect := Rect2(centre - WALL_SIZE / 2.0, WALL_SIZE)
		if rect.grow(20).intersects(SERVE_CLEARANCE):
			continue
		if walls.any(func(w): return w.rect.grow(50).intersects(rect)):
			continue
		if balls.any(func(x): return rect.grow(40).has_point(x.pos)):
			continue
		walls.append({rect = rect, hp = _wall_hp(), flash = FLASH_TIME * 2.0})
		built = true
	if built:
		sfx.play("build")


## A mid-field paddle's top or bottom edge touching the ball from outside
## (e.g. the twin moving into it): the ball is pushed out and knocked away up
## or down, keeping its sideways direction. A ball that came in through the
## back face is left alone until it is out the other side. Returns true if
## the ball was knocked.
func _edge_knock(b: Ball, p: Paddle, prev: Vector2) -> bool:
	var r := BALL_SIZE / 2.0
	var ball_rect := Rect2(b.pos - Vector2(r, r), Vector2(BALL_SIZE, BALL_SIZE))
	if not p.rect().intersects(ball_rect):
		b.passing.erase(p)
		return false
	if p in b.passing:
		return false
	var d := p.dir()
	var back := p.x if d == 1 else p.x + p.size.x
	if (prev.x + r * d - back) * d <= 0.0:
		b.passing.append(p)    # came in through the back: let it through
		return false
	var edge := -1.0 if b.pos.y < p.y else 1.0
	b.pos.y = p.y + edge * (p.size.y / 2.0 + r + 0.5)
	b.vel.y = edge * maxf(absf(b.vel.y), absf(p.vel) + SIDE_ESCAPE_MARGIN)
	_on_deflect(b)
	return true


## Afterimage: after a main paddle's hit, a fading copy stays where it was
## (one per side at a time) and can return one ball.
func _spawn_afterimage(p: Paddle) -> void:
	if side_stacks(p.side, "afterimage") == 0:
		return
	for old in afterimages.filter(func(a): return a.side == p.side and a.x == p.x):
		_remove_afterimage(old)    # one afterimage per paddle
	var copy := Paddle.new(p.side, p.x, false)
	copy.afterimage = true
	copy.y = p.y
	copy.size = p.size
	copy.life = Upgrades.AFTERIMAGE_TIME
	afterimages.append(copy)
	paddles.append(copy)


func _remove_afterimage(p: Paddle) -> void:
	afterimages.erase(p)
	paddles.erase(p)


func _fade_afterimages(delta: float) -> void:
	for p in afterimages.duplicate():
		p.life -= delta
		if p.life <= 0.0:
			_remove_afterimage(p)


## Everything that follows any successful return by `side`, sent off in
## direction `out_dir` (+1 right, -1 left).
func _after_hit(b: Ball, side: int, motion: float, out_dir: int) -> void:
	b.last_hitter = side
	rally_hits += 1
	if rally_hits % Sfx.RALLY_STEP == 0:
		sfx.play_step("rally", floori(rally_hits / float(Sfx.RALLY_STEP)) - 1)   # rising every few hits
	stretch_hits[side] += 1
	if side_stacks(side, "recoil") > 0:
		recoil_timers[side] = Upgrades.RECOIL_TIME
	ray[1 - side] = minf(ray[1 - side] + Upgrades.SHRINK_RAY_BONUS * side_stacks(side, "shrink_ray"),
			Upgrades.WITHER_MAX if side == 0 and _combo("wither") else Upgrades.SHRINK_RAY_MAX)
	b.late_side = side if side_stacks(side, "late_break") > 0 else -1
	b.late_slow = side == 0 and side_stacks(0, "off_speed") > 0 and off_speed_count[0] % 2 == 1
	b.banked = false
	b.traced = side == 1 and stacks("tracer") > 0
	b.decoy_timer = Upgrades.DECOY_TIME if side == 0 and stacks("decoy") > 0 else 0.0
	b.decoy_y0 = b.pos.y
	b.lob_armed = false
	b.lob_t = -1.0
	if side == 0 and b.bruising:
		bruise_timer = opponent.bruise_time        # returned a Bruiser shot
		_spawn_sparks(Vector2(player_paddle.face_x(), player_paddle.y), Vector2.LEFT, _paddle_color(1), 10)
	b.bruising = side == 1 and opponent.has("bruise_slow")
	if side == 1:
		if opponent.has("lob_start"):
			b.lob_base = b.vel.length()
			b.vel *= opponent.lob_start
			b.lob_armed = true
		if opponent.has("shrink_per_hit"):
			shrink = minf(shrink + opponent.shrink_per_hit, 1.0 - opponent.shrink_min)
			player_paddle.flash = FLASH_TIME
	if opponent.get("tide_flip_on_hit", false):
		tide_dir = -tide_dir
	if side == 1 and opponent.has("jam_add") and active_id != "":
		active_cooldown = minf(active_cooldown + opponent.jam_add, Upgrades.cooldown(active_id) * active_cd_mult)
	if opponent.has("squeeze_px"):
		squeeze = minf(squeeze + opponent.squeeze_px, Opponents.SQUEEZE_MAX)
	if side == 1 and opponent.get("beat_sync", false):
		_sync_beat()
	if side == 1 and not ai_actives.is_empty():
		_ai_after_hit(b)
	# Curveball: moving while hitting puts side spin on the ball. The turn is
	# mirrored by travel direction so "moving up" always bends it back down.
	b.spin = Upgrades.CURVE_DIRECTION * motion * out_dir * Upgrades.CURVE_TURN_RATE * side_stacks(side, "curveball")
	if side == 1 and opponent.get("spin_returns", 0.0) > 0.0:
		# The Spinner: bend toward the half your paddle isn't in. A leftward
		# ball with + spin turns upward, so bending down takes - spin.
		var down := 1.0 if player_paddle.y < FIELD.y / 2.0 else -1.0
		b.spin += -down * Upgrades.CURVE_TURN_RATE * opponent.spin_returns
	b.ghost_armed = side == 0 and stacks("ghost_ball") > 0
	b.ghost_timer = 0.0
	if side == 0:
		_roll_ai_offset()
		last_player_hit_at = clock
		last_player_hit_ball = b
		# Pulse Shot pressed just *before* this hit.
		if clock - pulse_pressed_at <= Upgrades.PULSE_WINDOW:
			_pulse(b)


## Set up the next serve: balls waiting at centre (two or three for The
## Juggler), plus whatever the opponent does between points.
func _reset_ball() -> void:
	var n := _serve_ball_count()
	balls = []
	for i in n:
		balls.append(Ball.new(FIELD / 2.0 + Vector2(0, (i - (n - 1) / 2.0) * 70.0)))
	serve_timer = SERVE_DELAY
	state = State.SERVING
	_collector_serve()
	shrink = 0.0
	bruise_timer = 0.0
	squeeze = 0.0
	rally_hits = 0
	# Momentum: your Stretch growth survives a point you won. Wither: your
	# Shrink Ray on the opponent lasts the whole match.
	var keep_stretch := last_scorer == 0 and _combo("momentum")
	stretch_hits = [stretch_hits[0] if keep_stretch else 0, 0]
	ray = [0.0, ray[1] if _combo("wither") and scores != [0, 0] else 0.0]
	recoil_timers = [0.0, 0.0]
	for p in afterimages.duplicate():
		_remove_afterimage(p)
	stasis_timer = 0.0
	barrier_timers = [0.0, 0.0]
	beat_clock = 0.0               # every point starts on a slow beat
	beat_flip = 0
	beat_base = _beat_index()
	tide_dir = -tide_dir           # The Tide flips every serve
	_sabotage()
	if opponent.get("gambler", false):
		_gamble()
	if opponent.has("walls_start"):
		var cap: int = opponent.phase2_walls_max if phase2 else opponent.walls_max
		var want: int = opponent.walls_start if scores == [0, 0] else mini(walls.size() + 1, cap)
		_build_walls(want)


func _serve_ball_count() -> int:
	var extra := 1 if _twist("double_trouble") else 0
	if phase2 and opponent.has("phase2_serve_balls"):
		return opponent.phase2_serve_balls + extra
	return opponent.get("serve_balls", 1) + extra


## Serve every waiting ball: the first towards whoever lost the last point,
## extra ones (The Juggler) alternate directions so both sides are busy, and
## any more going the same way follow the first one's line, a beat later.
## Serve Control: you serve every point, aimed by how you're moving.
func _launch_ball() -> void:
	var start: float = (Twists.OVERCLOCK_SPEED if _twist("overclock") else BALL_START_SPEED) * ball_speed_scale
	rally_speed = start
	if balls.is_empty():
		balls = [Ball.new(FIELD / 2.0)]
	var controlled := stacks("serve_control") > 0
	if controlled:
		serve_dir = 1
	# Cold Start: the match's first serve comes at you, at rally speed.
	var cold := cold_serve and _twist("cold_start")
	cold_serve = false
	if cold:
		serve_dir = -1
		controlled = false
		start = Twists.COLD_START_SPEED
	# Where the first ball served each way will reach that side's paddle.
	var landing := {}
	for i in balls.size():
		var dir := serve_dir if i % 2 == 0 else -serve_dir
		var to_x := ai_paddle.face_x() if dir > 0 else player_paddle.face_x()
		if landing.has(dir):
			# A later ball served the same way (The Juggler's phase 2, Double
			# Trouble): aimed at the same spot as the first one and a beat
			# slower, so one paddle can take both instead of two balls landing
			# far apart at once (an instant point won or lost).
			var k := int(i / 2.0)        # 1 for the 2nd ball each way, 2 for the 3rd
			balls[i].vel = _serve_aimed_at(balls[i].pos, Vector2(to_x, landing[dir])) \
					* start * pow(EXTRA_SERVE_SPEED, k)
			continue
		var angle := randf_range(-0.45, 0.45)
		if controlled and i == 0:
			angle = clampf(player_paddle.vel / PLAYER_SPEED, -1.0, 1.0) * Upgrades.SERVE_AIM
		balls[i].vel = Vector2(cos(angle) * dir, sin(angle)) * start
		landing[dir] = _serve_landing_y(balls[i].pos, balls[i].vel, to_x)
	_roll_ai_offset()
	state = State.PLAYING
	phase_banner = ""
	message_label.text = ""        # the hint is done once the ball is in play


## Height a ball flying straight from `from` with `vel` reaches at `to_x`,
## bouncing off the top and bottom walls on the way (spin etc. ignored).
func _serve_landing_y(from: Vector2, vel: Vector2, to_x: float) -> float:
	var r := BALL_SIZE / 2.0
	var span := FIELD.y - 2.0 * r
	var y := from.y - r + vel.y * (to_x - from.x) / vel.x
	y = fposmod(y, 2.0 * span)
	if y > span:
		y = 2.0 * span - y        # odd number of bounces: mirrored back
	return y + r


## Unit direction from `from` to `target`, taking the straight line or a
## single wall bounce, whichever is flatter (a steep serve is no serve).
func _serve_aimed_at(from: Vector2, target: Vector2) -> Vector2:
	var r := BALL_SIZE / 2.0
	var best := Vector2.ZERO
	for y in [target.y, 2.0 * r - target.y, 2.0 * (FIELD.y - r) - target.y]:
		var d := (Vector2(target.x, y) - from).normalized()
		if best == Vector2.ZERO or absf(d.y) < absf(best.y):
			best = d
	return best


## Adds a line to the message shown before the next serve.
func _add_banner(text: String) -> void:
	phase_banner = text if phase_banner == "" else phase_banner + "\n" + text


## The Collector: drop last serve's borrowed twists and borrow new ones
## (DESIGN.md "The Collector's own pool").
func _collector_serve() -> void:
	if not opponent.has("collector"):
		return
	for id in Opponents.COLLECTOR_TWISTS:
		for k in Opponents.COLLECTOR_TWISTS[id].keys:
			if k == "height":
				opponent.height = Opponents.ALL[opponent.id].height
			else:
				opponent.erase(k)
	var count: int = opponent.phase2_collector if phase2 else opponent.collector
	var picks := Opponents.collector_pick(used, count)
	for id in picks:
		for k in Opponents.COLLECTOR_TWISTS[id].keys:
			opponent[k] = Opponents.ALL[id][k]
	blink_timer = opponent.get("blink_interval", 0.0)
	pendulum_vel = 0.0
	if not Settings.full_info:
		return                     # hidden info: you work out what it borrowed
	_add_banner("%s borrows: %s" % [opponent.name.to_upper(), ", ".join(picks.map(func(id):
			return "%s (%s)" % [Opponents.ALL[id].name, Opponents.COLLECTOR_TWISTS[id].label]))])


## The Champion learns Pulse Shot once you've scored enough.
func _champion_check() -> void:
	if opponent.has("champion_pulse_after") and scores[0] >= opponent.champion_pulse_after \
			and not ai_actives.has("pulse_shot"):
		ai_actives.append("pulse_shot")
		_add_banner("%s adds Pulse Shot!" % opponent.name.to_upper())
		_update_labels()


## Boss phase 2 effects that happen once, when it starts.
func _start_phase2() -> void:
	if opponent.has("phase2_shield"):
		shields[1] += opponent.phase2_shield     # The Champion
	if opponent.get("phase2_fortress_regrow", false):
		for col in fortress:       # The Fortress: broken blocks grow back (once)
			col.fill(true)
	if opponent.has("phase2_hive_drones"):
		_build_drones(opponent.phase2_hive_drones)
	if opponent.has("phase2_vortex_count"):
		_build_vortices()
	if opponent.get("phase2_usurp", false):
		_usurp()
	if opponent.has("hydra_start"):
		_build_paddles()           # The Hydra: its pieces get their own zones


## The Fortress: fresh columns of blocks in front of its goal.
func _build_fortress() -> void:
	fortress = []
	for c in opponent.get("fortress_columns", 0):
		var col := []
		col.resize(Opponents.FORTRESS_BLOCKS)
		col.fill(true)
		fortress.append(col)


func _fortress_rect(c: int, i: int) -> Rect2:
	var h := FIELD.y / Opponents.FORTRESS_BLOCKS
	return Rect2(Opponents.FORTRESS_X[c], i * h + 1.0, Opponents.FORTRESS_BLOCK_W, h - 2.0)


## A ball heading for The Fortress's goal meets its columns: a standing block
## breaks and sends the ball back; a hole lets it through. Returns true if a
## block was hit.
func _hit_fortress(b: Ball, prev: Vector2) -> bool:
	if fortress.is_empty() or b.vel.x <= 0.0:
		return false
	var r := BALL_SIZE / 2.0
	for c in fortress.size():
		var face: float = Opponents.FORTRESS_X[c]
		if prev.x + r > face or b.pos.x + r < face:
			continue
		var i := clampi(int(b.pos.y / (FIELD.y / Opponents.FORTRESS_BLOCKS)), 0, Opponents.FORTRESS_BLOCKS - 1)
		if not fortress[c][i]:
			continue               # a hole: on to the next column, or the goal
		fortress[c][i] = false
		b.pos.x = face - r
		b.vel.x = -absf(b.vel.x)
		b.spin = -b.spin
		var block := _fortress_rect(c, i)
		sfx.play("wallbreak")
		_spawn_sparks(block.get_center(), Vector2.LEFT, _paddle_color(1), 16)
		_add_shake(0.3)
		_squash(b, Vector2(1.0 - SQUASH_AMOUNT, 1.0 + SQUASH_AMOUNT))
		return true
	return false


## The Conductor's beat: how long each slow / fast half lasts right now.
func _beat_period() -> float:
	return opponent.phase2_beat if phase2 and opponent.has("phase2_beat") else opponent.get("beat", 0.0)


## The Conductor's beat counts bars of the music (half-bars in phase 2), so
## the tempo switches land on its bar lines; with no music playing it counts
## `beat` seconds instead. Floors 3-4 (its own) play at 120 BPM: a bar is 2 s.
func _beat_count() -> float:
	var bars := music.bar_position()
	if bars >= 0.0:
		return bars / (0.5 if phase2 and opponent.has("phase2_beat") else 1.0)
	var period := _beat_period()
	return beat_clock / period if period > 0.0 else 0.0


func _beat_index() -> int:
	return floori(_beat_count())


func _beat_fast() -> bool:
	if not opponent.has("tempo_slow"):
		return false
	return posmod(_beat_index() - beat_base + beat_flip, 2) == 1


## Ball speed multiplier from The Conductor's beat (1 for everyone else).
func _tempo() -> float:
	if not opponent.has("tempo_slow"):
		return 1.0
	return opponent.tempo_fast if _beat_fast() else opponent.tempo_slow


func _tick_beat(delta: float) -> void:
	if not opponent.has("tempo_slow"):
		return
	var was_fast := _beat_fast()
	beat_clock += delta
	if _beat_fast() != was_fast:
		sfx.play("beat", 1.5 if _beat_fast() else 0.75)


## Elite Conductor: its return starts a fast beat, so the ball comes at you fast.
func _sync_beat() -> void:
	if _beat_fast():
		return
	if music.bar_position() >= 0.0:
		beat_flip = 1 - beat_flip  # this bar becomes a fast one
	else:
		var period := _beat_period()
		beat_clock = (floorf(beat_clock / period) + 1.0) * period
	sfx.play("beat", 1.5)


## The Hive: make sure there are `count` drones, and set their drift speed.
func _build_drones(count: int) -> void:
	var speed: float = opponent.get("phase2_hive_speed", 0.0) if phase2 else opponent.get("hive_speed", 0.0)
	while drones.size() < count:
		var d := Paddle.new(1, 0.0, false)
		d.drone = true
		d.size = Vector2(PADDLE_SIZE.x, Opponents.HIVE_DRONE_H)
		var box: Rect2 = Opponents.HIVE_BOX
		d.x = randf_range(box.position.x, box.end.x - d.size.x)
		d.y = randf_range(box.position.y + 20.0, box.end.y - 20.0)
		d.drift = Vector2.from_angle(randf() * TAU)
		drones.append(d)
	for d in drones:
		d.drift = d.drift.normalized() * speed
	_build_paddles()


## Drones drift around the Hive's half, bouncing off the edges of its box.
func _move_drones(delta: float) -> void:
	var box: Rect2 = Opponents.HIVE_BOX
	for d in drones:
		d.x += d.drift.x * delta
		d.y += d.drift.y * delta
		if d.x < box.position.x or d.x + d.size.x > box.end.x:
			d.drift.x = -d.drift.x
			d.x = clampf(d.x, box.position.x, box.end.x - d.size.x)
		var half: float = d.size.y / 2.0
		if d.y - half < box.position.y or d.y + half > box.end.y:
			d.drift.y = -d.drift.y
			d.y = clampf(d.y, box.position.y + half, box.end.y - half)
		d.vel = d.drift.y


## The Saboteur: switch off `sabotage` of your upgrades (Active included)
## for this point. Rolled before every serve.
func _sabotage() -> void:
	var had_twin := stacks("twin_paddle") > 0
	sabotaged = []
	var n: int = opponent.get("sabotage", 0)
	if n > 0:
		var pool: Array = owned.keys().filter(func(id): return not Opponents.SABOTAGE_SKIP.has(id))
		if active_id != "":
			pool.append(active_id)
		pool.shuffle()
		sabotaged = pool.slice(0, n)
		if not sabotaged.is_empty():
			_add_banner("%s switched off %s" % [opponent.name.to_upper(),
					", ".join(sabotaged.map(func(id): return Upgrades.ALL[id].name))])
			sfx.play("denied")
	if had_twin != (stacks("twin_paddle") > 0):
		_build_paddles()           # Twin Paddle switched off or back on
	_update_labels()


## The Leech scored: it takes coins (gone for good) and its paddle grows.
func _leech_steal() -> void:
	var stolen := mini(coins, opponent.steal)
	if stolen <= 0:
		return
	_lose_coins(stolen)
	ai_growth = minf(ai_growth + Opponents.LEECH_GROWTH * stolen, Opponents.LEECH_GROWTH_MAX)
	phase_banner = "%s stole %d coin%s" % [opponent.name.to_upper(), stolen, "" if stolen == 1 else "s"]
	for p in ai_mains:
		p.flash = FLASH_TIME * 2.0
		_spawn_sparks(Vector2(p.face_x(), p.y), Vector2.LEFT, Upgrades.TYPE_COLORS["Economy"], 12)
	sfx.play("denied")


## Hits an Architect wall takes to break (Elite: more).
func _wall_hp() -> int:
	return opponent.get("wall_hp", WALL_HP)


## The Gambler: new random upgrades every point (1, or 2 for Elite), on top
## of the ones it always has.
func _gamble() -> void:
	var had_twin := side_stacks(1, "twin_paddle") > 0
	ai_owned = opponent.get("upgrades", {}).duplicate()
	var pool: Array = Opponents.GAMBLER_POOL.duplicate()
	pool.shuffle()
	for pick in pool.slice(0, opponent.get("gamble_count", 1)):
		ai_owned[pick] = ai_owned.get(pick, 0) + 1
	if had_twin or side_stacks(1, "twin_paddle") > 0:
		_build_paddles()
	shields[1] = side_stacks(1, "shield_wall")
	sfx.play("reroll")
	ai_paddle.flash = FLASH_TIME * 2.0
	_update_labels()


# --- Scoring and run flow --------------------------------------------------

## `side` scored with ball `b`. Any point ends the rally for every ball.
func _score(side: int, b: Ball = null) -> void:
	if attract:                    # demo rally: just the goal effect, then serve again
		serve_dir = -1 if side == 1 else 1
		_on_goal(side, b)
		state = State.SERVING
		serve_timer = INF
		reset_pending = true
		return
	if versus:
		_versus_score(side, b)
		return
	if opponent.get("cabinet", false):
		_on_goal(side, b)
		if side == 1:                  # Arcade Cabinet: your miss ends the rally (no other cost)
			_end_cabinet(false)
			return
		serve_dir = 1
		state = State.SERVING
		serve_timer = INF
		reset_pending = true
		return
	# Match Point: the first point of the match counts double.
	scores[side] += 2 if scores[side] == 0 and side_stacks(side, "match_point") > 0 else 1
	hot_streak[side] += 1
	last_scorer = side
	if side == 0:
		score_streak += 1
		_add_score(Scoring.POINT)
	else:
		score_streak = 0           # conceding breaks the streak (Second Wind doesn't save it)
	if side == 1 and _combo("heat_check") and not heat_check_used:
		heat_check_used = true     # Heat Check: the first conceded point doesn't cool you
	else:
		hot_streak[1 - side] = 0
	if side == 0 and _combo("bulwark") and shields[0] < side_stacks(0, "shield_wall"):
		shields[0] += 1            # Bulwark: a block back
	if side == 1 and _twist("tax_man"):
		_lose_coins(Twists.TAX_MAN_COINS)
	if side == 0:
		if opponent.get("grow_on_score", 0.0) > 0.0 and scores[0] < _win_target(0):
			ai_growth += opponent.grow_on_score
			for p in ai_mains:
				p.flash = FLASH_TIME * 2.0
		# Boss phase 2 once you're one point from winning.
		if opponent.has("phase2_text") and not phase2 and scores[0] == _win_target(0) - 1:
			phase2 = true
			phase_banner = "%s — PHASE 2" % opponent.name.to_upper()
			if Settings.full_info:
				phase_banner += "\n" + opponent.phase2_text   # hidden info: you find out in play
			sfx.play("phase")
			_start_phase2()
		_champion_check()
	elif opponent.get("steal", 0) > 0:
		_leech_steal()
	if side == 0 and opponent.has("hydra_start") and scores[0] < _win_target(0):
		_build_paddles()           # The Hydra splits into one more piece
		for p in ai_mains:
			p.flash = FLASH_TIME * 2.0
	# Serve towards whoever just lost the point.
	serve_dir = -1 if side == 1 else 1
	_on_goal(side, b)
	if _match_won(side):
		run_log.append("F%d %s %d–%d %s" % [floor_number, opponent.name, scores[0], scores[1],
				"won" if side == 0 else "lost"])
		sabotaged = []             # the match is over: everything works again
		squeeze = 0.0
		usurped = ""               # The Usurper gives your Active back
		vortices = []
		if side == 0:
			# Coins: one per match won (x The Bounty's or The Rival's
			# multiplier), more for a floor; Sparks only from bosses.
			unlock_note = ""
			last_win_bonus = _earn_coins(COINS_MATCH * float(opponent.get("coin_mult", 1)))
			if _is_boss_step():
				last_win_bonus += _earn_coins(COINS_FLOOR)
			if opponent.get("rival", false):
				rival_wins += 1
			var base: int = Scoring.MARGIN * (scores[0] - scores[1])
			if scores[1] == 0:
				base += Scoring.FLAWLESS
			if str(opponent.get("key", "")).begins_with("elite:"):
				base += Scoring.ELITE
			if opponent.get("boss", false):
				base += Scoring.BOSS
			_add_score(base)
			beaten.append(opponent.name)
			_codex_add("beaten", opponent.key)
			if not opponent.get("boss", false):
				used.append(opponent.key)
			matches_won += 1
			sfx.play("boss_down" if opponent.get("boss", false) else "win")
			last_sparks = _pay_boss_sparks() if opponent.get("boss", false) else 0
			_check_unlocks()
			loop_note = ""
			if _is_boss_step() and floor_number >= _final_floor():
				_loop_cleared()            # arcade loop: floor 1 again at heat + 1
			save.save_file()
			state = State.MATCH_WON
			_save_run("won")
			_after_match_delay(PICK_DELAY, _after_win)
		elif stacks("second_wind") > 0 and not second_wind_used:
			_codex_add("lost", opponent.key)
			second_wind_used = true
			last_stand_next = _combo("last_stand")
			state = State.SECOND_WIND
			sfx.play("secondwind")
			_after_match_delay(SECOND_WIND_DELAY, _start_match)
		else:
			_codex_add("lost", opponent.key)
			state = State.RUN_OVER
			_finish_run(false)
			sfx.play("lose")
	else:
		sfx.play("goal")
		state = State.SERVING      # stops the balls; _reset_ball runs after the freeze
		serve_timer = INF
		reset_pending = true
		_save_run("match")         # between points: quitting resumes at this score
	_update_labels()


## Starts the match against `opponent`. `resume` (a saved run's match) puts
## the score, shields, boss growth, phase and walls back as they were.
func _start_match(resume := {}) -> void:
	if not attract:
		_wipe()
	scores = [0, 0]
	off_speed_count = [0, 0]
	hot_streak[1] = 0              # a new opponent starts cold (yours carries over)
	heat_check_used = false
	last_scorer = -1
	last_stand = last_stand_next
	last_stand_next = false
	ai_growth = 0.0
	changeup_count = 0
	pendulum_vel = 0.0
	blink_timer = opponent.get("blink_interval", 0.0)
	blink_tell = false
	tide_dir = 1.0 if randf() < 0.5 else -1.0
	phantom_alpha = 1.0
	sabotaged = []
	squeeze = 0.0
	_build_fortress()
	drones = []
	ai_actives = opponent.get("ai_actives", []).duplicate()
	if opponent.get("copy_active", false) and active_id != "" and not ai_actives.has(active_id):
		ai_actives.append(active_id)   # Elite Mirror
	ai_cooldowns = {}
	ai_dash_timer = 0.0
	usurped = ""
	phase2 = false
	phase_banner = ""
	walls.clear()
	reset_pending = false
	# The Mirror copies your upgrades for this match; some opponents bring
	# their own (The Sniper's Heavy Hits); others start with none.
	ai_owned = {}
	if opponent.get("mirror", false):
		for id in owned:
			if not Opponents.MIRROR_SKIP.has(id):
				ai_owned[id] = owned[id]
	ai_owned.merge(opponent.get("upgrades", {}))
	shields = [side_stacks(0, "shield_wall"), side_stacks(1, "shield_wall")]
	active_cooldown = 0.0
	dash_timer = 0.0
	pulse_pressed_at = -INF
	last_player_hit_at = -INF
	last_player_hit_ball = null
	_build_paddles()
	if opponent.has("hive_drones"):
		_build_drones(opponent.hive_drones)
	_build_vortices()
	if opponent.get("usurp_at_start", false):
		_usurp()
	player_paddle.y = FIELD.y / 2.0
	for p in ai_mains:
		p.y = (p.min_y + p.max_y) / 2.0
	serve_dir = 1 if randf() < 0.5 else -1
	cold_serve = resume.is_empty()     # Cold Start (twist): only a fresh match's first serve
	ray = [0.0, 0.0]
	if last_stand:
		scores = [1, 0]            # Last Stand: the replay starts a point up
	if not resume.is_empty():
		last_stand = resume.get("last_stand", false)
		scores = resume.scores.duplicate()
		shields = resume.shields.duplicate()
		ai_growth = resume.ai_growth
		phase2 = resume.phase2
		walls = resume.walls.duplicate(true)
		serve_dir = resume.serve_dir
		if resume.has("fortress"):
			fortress = resume.fortress.duplicate(true)
		if phase2 and opponent.has("phase2_hive_drones"):
			_build_drones(opponent.phase2_hive_drones)
		if phase2:
			_build_vortices()
			if opponent.get("phase2_usurp", false):
				_usurp()
		_build_paddles()           # The Hydra's pieces follow the score
		_champion_check()
	_reset_ball()
	_update_labels()
	if resume.is_empty():
		_save_run("match")


# --- Versus (bonus mode) ------------------------------------------------------

## Local 2-player versus (DESIGN.md "Roadmap": bonus mode): no upgrades, no
## coins, nothing saved. Player 2 takes the right paddle.
func _show_versus_setup() -> void:
	versus = false
	if is_instance_valid(run_end_layer):
		run_end_layer.queue_free()
	run_end_layer = null
	music.want("title")
	_start_attract()
	var setup := VersusSetup.new()
	setup.setup(int(save.data.get("versus_target", VersusSetup.DEFAULT_TARGET)))
	setup.start.connect(func(target: int):
		save.data.versus_target = target
		save.save_file()
		_start_versus(target))
	setup.back.connect(_show_title)
	add_child(setup)
	menu_node = setup
	_update_labels()


func _start_versus(target: int) -> void:
	_stop_attract()
	if is_instance_valid(run_end_layer):
		run_end_layer.queue_free()
	run_end_layer = null
	versus = true
	versus_target = target
	# Run state is only in memory here: a saved run reloads from its file.
	owned = {}
	twists = []
	ai_owned = {}
	active_id = ""
	run_meta = {}
	hot_streak = [0, 0]
	coins = 0
	opponent = {id = "versus", key = "versus", name = "Player 2", twist = "", tier = "",
			speed = PLAYER_SPEED, height = 1.0, aim_error = 0.0, misread = 0.0, color = COLOR_AI}
	opponent_id = "versus"
	floor_number = randi_range(1, Opponents.FINAL_FLOOR)   # a random floor's look and music
	_floor_music()
	_start_match()


## A versus point. First to `versus_target` wins; then Rematch or Title.
func _versus_score(side: int, b: Ball) -> void:
	scores[side] += 1
	serve_dir = -1 if side == 1 else 1
	_on_goal(side, b)
	if scores[side] >= versus_target:
		state = State.VERSUS_OVER
		sfx.play("win")
		steam.unlock("VERSUS")
		_show_versus_end_buttons()
	else:
		sfx.play("goal")
		state = State.SERVING
		serve_timer = INF
		reset_pending = true
	_update_labels()


func _show_versus_end_buttons() -> void:
	run_end_layer = CanvasLayer.new()
	run_end_layer.layer = 10
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	row.position = Vector2(0, FIELD.y - 90)
	row.size = Vector2(FIELD.x, 50)
	run_end_layer.add_child(row)
	var again := _end_button("Rematch", UIStyle.COLOR_TEXT)
	again.pressed.connect(func(): _start_versus(versus_target))
	row.add_child(again)
	var title := _end_button("Back to title", UIStyle.COLOR_DIM)
	title.pressed.connect(func():
		balls.clear()
		scores = [0, 0]
		_show_title())
	row.add_child(title)
	add_child(run_end_layer)
	again.disabled = true
	title.disabled = true
	await get_tree().create_timer(RUN_END_INPUT_DELAY).timeout
	if is_instance_valid(again):
		again.disabled = false
		title.disabled = false
		again.grab_focus()


# --- Between runs (meta-progression) ---------------------------------------

func _show_run_setup() -> void:
	music.want("title")
	_start_attract()
	if is_instance_valid(run_end_layer):
		run_end_layer.queue_free()
	run_end_layer = null
	state = State.MAP              # nothing in play behind the screen
	balls.clear()
	run_end_note = ""
	unlock_note = ""
	var start_heat: int = god_heat if god_mode else 0   # arcade loops: every game starts at heat 0
	var setup := RunSetup.new()
	setup.setup(start_heat, save.best_heat(), save.data.history, god_mode, save.data.unlocks,
			_loadout_paddle(), _saved_run_summary(), {coins = int(save.data.coins), sparks = int(save.data.sparks)})
	setup.set_high_scores(save.data.high_scores)
	setup.start.connect(func(h: int): _new_run(h))
	var today := SaveData.daily_today()
	var best := save.daily_best()
	setup.set_daily({date = today, played = save.daily_played(today), score = save.daily_score(today),
			streak = save.daily_streak(today), best = int(best.score) if not best.is_empty() else -1})
	setup.daily_start.connect(func(): _new_run(0, true))
	setup.skill_tree_requested.connect(_open_skill_tree.bind(_show_run_setup))
	setup.continue_run.connect(_continue_run)
	setup.back.connect(_show_title)
	setup.info_changed.connect(func(full: bool):
		settings.full_info = full
		_apply_settings()
		save.save_file())
	add_child(setup)
	_update_labels()


## The starting paddle in your loadout (if it's still unlocked).
func _loadout_paddle() -> String:
	var id := str(save.data.loadout.get("paddle", save.data.get("last_paddle", "standard")))
	if not Paddles.ALL.has(id) or not Paddles.is_unlocked(id, save.data.unlocks, save.best_heat()):
		return "standard"
	return id


## The skill tree (Upgrades and Loadout tabs), from the title screen or the
## pre-run screen; `back_to` opens again when it closes.
func _open_skill_tree(back_to: Callable) -> void:
	var screen := SkillTree.new()
	music.want("shop")             # a pack's shop track, else the title music plays on
	screen.setup(save)
	screen.bought.connect(func(_id: String): sfx.play("buy"))
	screen.denied.connect(func(): sfx.play("denied"))
	screen.closed.connect(func():
		save.save_file()
		back_to.call())
	add_child(screen)


## Adds `base` x the multiplier to this game's score (not in the demo
## rally or versus) and pops the score line.
func _add_score(base: int) -> void:
	if attract or versus:
		return
	run_score += Scoring.points(base, heat, score_streak, _twist_mult())
	if is_instance_valid(score_label):
		_pop_label(score_label)


## The floor 3 boss is beaten: the loop is cleared. Pays the loop bonus and
## coins and unlocks what clearing used to (best heat, its paddle,
## achievements; not in God Mode or on a daily). The game goes on: after
## the win, _after_win starts floor 1 again at heat + 1.
func _loop_cleared() -> void:
	_add_score(Scoring.LOOP)
	var paid := _earn_coins(COINS_LOOP)
	loop_note = "%s %d CLEARED!  ·  HEAT %d NEXT  ·  +%s" % ["DAILY" if daily else "LOOP", loops_cleared + 1,
			heat + 1, Scoring.format(Scoring.points(Scoring.LOOP, heat, score_streak, _twist_mult()))]
	var notes := []
	if paid > 0:
		notes.append("+%d coins" % paid)
	if not god_mode and not daily:
		steam.unlock("WIN_RUN")
		steam.unlock(Achievements.for_heat(heat + 1))
		var best := save.record_loop(heat)
		if best >= 0:
			notes.append("NEW BEST: HEAT %d" % best)
			for id in Paddles.ORDER:
				if Paddles.ALL[id].get("unlock_heat", -1) == best:
					notes.append("%s unlocked" % Paddles.ALL[id].name)
			if best in [1, 2, 3]:
				notes.append("New in the skill tree")
		_check_paddle_achievement()
	if not notes.is_empty():
		loop_note += "\n" + "  ·  ".join(notes)
	save.save_file()


## The game is over (a lost match with no Second Wind, or a daily's loop
## cleared): log it, enter the high-score table, and save. Coins and Sparks
## were banked as they were earned.
func _finish_run(won := false) -> void:
	save.clear_run()
	music.want("victory" if won else "game_over")   # packs without these fade to silence
	run_end_note = ""
	var paddles_new: Array = _check_score_unlock()
	if not paddles_new.is_empty():
		run_end_note = "UNLOCKED: " + ", ".join(paddles_new.map(func(id): return Paddles.ALL[id].name))
	if not god_mode:
		var earned := "+%d coins  ·  +%d Sparks  (%d coins, %d Sparks to spend)" % [coins, run_sparks,
				int(save.data.coins), int(save.data.sparks)]
		run_end_note = earned if run_end_note == "" else run_end_note + "\n" + earned
	score_rank = 0
	daily_note = ""
	if daily:
		# The daily keeps its own record: one scored try a day, no high-score table.
		if daily_scored:
			var best := save.add_daily_score({date = daily_date, score = run_score, heat = heat, floor = floor_number})
			daily_note = "DAILY %s  ·  day streak %d%s" % [daily_date, save.daily_streak(daily_date),
					"  ·  BEST DAILY YET!" if best else ""]
		else:
			daily_note = "Daily practice  ·  today's scored try: %s" % Scoring.format(maxi(save.daily_score(daily_date), 0))
	elif not god_mode:
		score_rank = save.add_high_score({
			score = run_score, heat = heat, floor = floor_number, paddle = paddle_def.name, loops = loops_cleared,
			date = Time.get_datetime_string_from_system(false, true),
		}, false, Scoring.HIGH_SCORES_MAX)
	save.add_history({
		date = Time.get_datetime_string_from_system(false, true),
		heat = heat, won = won, floor = floor_number, matches = matches_won,
		paddle = paddle_def.name,
		beaten_by = "" if won else opponent.name,
		upgrades = _upgrade_summary(), god = god_mode, sparks = run_sparks, coins = coins,
		score = run_score, daily = daily,
	})
	save.save_file()
	_show_run_end_buttons(won)
	if not god_mode:
		_check_paddle_achievement()


# --- Mid-run save -------------------------------------------------------------

## Game state written to the saved-run file. `phase` is where to pick up:
## "map" (the wheel for this stop, with its cards), "match" (between points,
## at this score), "won" (a won match, before the next stop) or "twist".
func _save_run(phase := "map") -> void:
	if attract or versus:
		return                     # the demo rally and versus are never saved
	var run := {
		phase = phase, heat = heat, paddle_id = paddle_id,
		floor_number = floor_number, step = step, beaten = beaten, used = used,
		used_bosses = used_bosses, floor_boss = floor_boss, matches_won = matches_won,
		coins = coins, coin_frac = coin_frac, owned = owned, active_id = active_id,
		second_wind_used = second_wind_used, spin_cards = spin_cards, spin_forced = spin_forced,
		opponent = opponent, run_log = run_log, hot_streak = hot_streak[0], run_meta = run_meta,
		run_tree = run_tree, run_loadout = run_loadout, active_cd_mult = active_cd_mult,
		respins_left = respins_left, nudge_used_key = nudge_used_key,
		god_mode = god_mode, god_loadout = god_loadout, god_active = god_active,
		god_heat = god_heat, god_fight = god_fight,
		daily = daily, daily_date = daily_date, daily_scored = daily_scored, daily_draws = daily_draws,
		twists = twists, pending_twists = pending_twists,
		rival_id = rival_id, rival_meetings = rival_meetings, rival_wins = rival_wins, rival_key = rival_key,
		cabinet_loop = cabinet_loop,
		run_score = run_score, score_streak = score_streak, run_sparks = run_sparks, loops_cleared = loops_cleared,
	}
	if phase == "match":
		run.match = {scores = scores, shields = shields, ai_growth = ai_growth, phase2 = phase2,
				walls = walls.map(func(w): return {rect = w.rect, hp = w.hp, flash = 0.0}),
				serve_dir = serve_dir, fortress = fortress, last_stand = last_stand}
	save.save_run(run.duplicate(true))


## "Floor 3/3 · heat 2 · Glass Paddle · score 12,000" for the Continue
## button, or "" if there's no saved run.
func _saved_run_summary() -> String:
	var run := save.load_run()
	if run.is_empty():
		return ""
	var where: String = "mid-match vs %s %d–%d" % [run.opponent.name, run.match.scores[0],
			run.match.scores[1]] if run.phase == "match" else "at the wheel"
	var mode := "Daily · " if run.get("daily", false) else ""
	return "%sFloor %d/%d · heat %d · score %s · %s · %s" % [mode,
			run.floor_number, Opponents.FINAL_FLOOR, run.heat, Scoring.format(int(run.get("run_score", 0))),
			Paddles.ALL.get(run.paddle_id, Paddles.ALL["standard"]).name, where]


## Picks the saved game back up where it was left.
func _continue_run() -> void:
	_stop_attract()
	versus = false
	var run := save.load_run()
	if run.is_empty():
		_show_run_setup()
		return
	heat = run.heat
	paddle_id = run.paddle_id if Paddles.ALL.has(run.paddle_id) else "standard"
	paddle_def = Paddles.ALL[paddle_id]
	floor_number = run.floor_number
	step = run.step
	beaten = run.beaten
	used = run.used
	used_bosses = run.used_bosses
	floor_boss = run.floor_boss
	matches_won = run.matches_won
	coins = run.coins
	coin_frac = float(run.get("coin_frac", 0.0))
	owned = run.owned
	active_id = run.active_id
	second_wind_used = run.second_wind_used
	spin_cards = run.get("spin_cards", [])
	spin_forced = int(run.get("spin_forced", -1))
	run_log = run.get("run_log", [])
	hot_streak = [int(run.get("hot_streak", 0)), 0]
	run_meta = run.get("run_meta", {})
	run_tree = run.get("run_tree", {})
	run_loadout = run.get("run_loadout", {})
	active_cd_mult = float(run.get("active_cd_mult", 1.0))
	respins_left = int(run.get("respins_left", 0))
	nudge_used_key = int(run.get("nudge_used_key", -1))
	opponent = run.opponent
	opponent_id = opponent.id
	god_mode = run.god_mode
	god_loadout = run.god_loadout
	god_active = run.god_active
	god_heat = run.god_heat
	god_fight = run.god_fight
	sprint = false
	daily = run.get("daily", false)
	daily_date = str(run.get("daily_date", ""))
	daily_scored = run.get("daily_scored", false)
	daily_draws = run.get("daily_draws", {})
	twists = run.get("twists", [])
	pending_twists = run.get("pending_twists", [])
	rival_id = str(run.get("rival_id", "wall"))
	rival_meetings = int(run.get("rival_meetings", 0))
	rival_wins = int(run.get("rival_wins", 0))
	rival_key = int(run.get("rival_key", -1))
	cabinet_loop = int(run.get("cabinet_loop", -1))
	run_score = int(run.get("run_score", 0))
	score_streak = int(run.get("score_streak", 0))
	run_sparks = int(run.get("run_sparks", 0))
	loops_cleared = int(run.get("loops_cleared", 0))
	_sync_combos()
	loop_note = ""
	ai_owned = {}
	walls.clear()
	scores = [0, 0]
	_build_paddles()
	_floor_music()
	match run.phase:
		"match":
			_start_match(run.match)
		"won":
			state = State.MAP
			_update_labels()
			_after_win()
		"twist":
			_show_twist_picker()
		_:
			if spin_cards.is_empty():
				_prepare_step()
			_show_wheel()


## The game summary testers paste into feedback (DESIGN.md playtest plan).
func _run_summary(_won: bool) -> String:
	var lines := [
		"Paddle Punk game summary · %s" % ProjectSettings.get_setting("application/config/version", "dev"),
		"%s · heat %d · %s · info %s%s" % [Time.get_datetime_string_from_system(false, true), heat,
				paddle_def.name, "FULL" if Settings.full_info else "HIDDEN",
				(" · GOD MODE" if god_mode else "") + (" · DAILY " + daily_date if daily else "")],
		"Result: score %s · lost to %s on floor %d at heat %d, %d–%d" % [Scoring.format(run_score),
				opponent.name, floor_number, heat, scores[0], scores[1]],
		"Floor reached: %d/%d · matches won: %d · coins earned: %d · Sparks earned: %d" % [floor_number,
				_final_floor(), matches_won, coins, run_sparks],
		"Loadout: %s" % (_upgrade_summary() if _upgrade_summary() != "" else "none"),
		"Matches:",
	]
	for line in run_log:
		lines.append("  " + line)
	return "\n".join(lines)


## After a game: Restart (a new game at once, same loadout) or Menu (the
## title screen, where the skill tree is). Copy summary in playtest builds.
func _show_run_end_buttons(won: bool) -> void:
	var summary := _run_summary(won)
	run_end_layer = CanvasLayer.new()
	run_end_layer.layer = 10
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	row.position = Vector2(0, FIELD.y - 90)
	row.size = Vector2(FIELD.x, 50)
	run_end_layer.add_child(row)
	var copy := _end_button("Copy summary", UIStyle.COLOR_DIM)
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(summary)
		copy.text = "Copied!"
		sfx.play("buy"))
	copy.visible = not Settings.release   # a playtest feedback tool
	row.add_child(copy)
	var restart := _end_button("Restart", UIStyle.COLOR_TEXT)
	var was_daily := daily
	restart.pressed.connect(func():
		if is_instance_valid(run_end_layer):
			run_end_layer.queue_free()
		run_end_layer = null
		_new_run(god_heat if god_mode else 0, was_daily))
	row.add_child(restart)
	var menu := _end_button("Menu", Color(1.0, 0.85, 0.3))
	menu.pressed.connect(_show_title)
	row.add_child(menu)
	add_child(run_end_layer)
	# A short delay, so Space / Enter held for the last rally can't skip the screen.
	for b in [copy, restart, menu]:
		b.disabled = true
	row.modulate.a = 0.0
	await get_tree().create_timer(RUN_END_INPUT_DELAY).timeout
	if not is_instance_valid(restart):
		return
	_show_results(won, run_end_layer, row)
	for b in [copy, restart, menu]:
		b.disabled = false
	restart.grab_focus()


## The results panel after a run: a big title, who ended it (or who was
## beaten), the build, then each unlock or reward on its own line, revealed
## one at a time. A won run also gets fireworks in the floor's colour.
func _show_results(won: bool, layer: CanvasLayer, buttons: Control) -> void:
	var accent: Color = _floor_tint() if won else COLOR_LOSE
	var n := layer.get_child_count()
	UIStyle.backdrop(layer, 0.55 if won else 0.62)   # 3D: light enough to see the crane shot
	for i in layer.get_child_count() - n:     # under the buttons
		layer.move_child(layer.get_child(layer.get_child_count() - 1), 0)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	col.position = Vector2(60, 40)
	col.size = Vector2(FIELD.x - 120, FIELD.y - 150)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(col)
	var add := func(text: String, size: int, color: Color) -> Label:
		var l := UIStyle.label(text, size, color, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		return l
	var lines: Array[Label] = []
	lines.append(add.call("GAME OVER", 64, accent))
	lines.append(add.call("SCORE %s" % Scoring.format(run_score), 40, Color(1.0, 0.85, 0.3)))
	if daily_note != "":
		lines.append(add.call(daily_note, 22, Color(1.0, 0.85, 0.3)))
	if score_rank == 1:
		lines.append(add.call("NEW HIGH SCORE!", 24, Color(1.0, 0.85, 0.3)))
	elif score_rank > 1:
		lines.append(add.call("#%d on the %shigh scores" % [score_rank, ""],
				20, Color(1.0, 0.85, 0.3)))
	lines.append(add.call("Beaten %d–%d by %s on floor %d" % [scores[1], scores[0], opponent.name, floor_number],
			24, UIStyle.COLOR_TEXT))
	lines.append(add.call("%d run%s cleared  ·  heat %d  ·  floor %d / %d  ·  %d match%s won" % [loops_cleared,
			"" if loops_cleared == 1 else "s", heat, floor_number, _final_floor(), matches_won,
			"" if matches_won == 1 else "es"], 18, UIStyle.COLOR_DIM))
	var build := _upgrade_summary()
	if build != "":
		lines.append(add.call(build, 16, UIStyle.COLOR_DIM))
	# Rewards and unlocks, one per line.
	for part in run_end_note.replace("  ·  ", "\n").split("\n", false):
		lines.append(add.call(part, 20, Color(1.0, 0.85, 0.3)))
	for l in lines:
		l.modulate.a = 0.0
	var t := create_tween()
	for i in lines.size():
		t.tween_property(lines[i], "modulate:a", 1.0, 0.18)
		if i >= 4:
			t.tween_callback(sfx.play.bind("buy"))
		t.tween_interval(0.12 if i < 4 else 0.3)
	t.tween_property(buttons, "modulate:a", 1.0, 0.2)
	if score_rank == 1:
		_fireworks(accent)         # a new high score


## Screen change: a dark panel in the floor's colour sweeps off to the right,
## uncovering the new screen behind a bright edge. Purely visual: the new
## screen is already live underneath.
func _wipe() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size = FIELD
	var fill := ColorRect.new()
	fill.color = _floor_tint().darkened(0.85)
	fill.size = FIELD
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(fill)
	var edge := ColorRect.new()
	edge.color = _floor_tint()
	edge.position = Vector2(-4.0, 0.0)
	edge.size = Vector2(4.0, FIELD.y)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(edge)
	layer.add_child(panel)
	add_child(layer)
	var t := layer.create_tween()
	t.tween_property(panel, "position:x", FIELD.x + 8.0, WIPE_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(layer.queue_free)


## A few seconds of spark bursts across the field (a won run).
func _fireworks(color: Color) -> void:
	for i in 10:
		var at := Vector2(randf_range(150.0, FIELD.x - 150.0), randf_range(90.0, FIELD.y - 200.0))
		for d in 8:
			_spawn_sparks(at, Vector2.RIGHT.rotated(TAU * d / 8.0), color.lerp(Color.WHITE, randf() * 0.4), 4)
		rings.append({pos = at, life = 0.5, max_life = 0.5, radius = 90.0, color = color})
		sfx.play("wallbreak")
		await get_tree().create_timer(0.35).timeout
		if state != State.RUN_OVER:
			return


func _end_button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(240, 46)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 20)
	for st in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(st, color)
	UIStyle.style_button(b, color)
	b.mouse_entered.connect(func(): b.grab_focus())
	return b


func _upgrade_summary() -> String:
	var names := []
	for id in ["long_paddle", "quick_feet", "heavy_hit", "edge_master"]:
		var lv := TreeData.basic_level(run_tree, id) if TreeData.SPLIT_BASICS.has(id) else TreeData.level(run_tree, id)
		if lv > 0 and not god_mode:
			names.append("%s %d" % [TreeData.NODES[id].name, lv])
	for id in owned:
		var n: int = owned[id]
		names.append(Upgrades.ALL[id].name + (" %d" % n if n > 1 else ""))
	if active_id != "":
		names.append(Upgrades.ALL[active_id].name)
	for c in Upgrades.combos_for(_combo_held()):
		names.append("combo " + Upgrades.COMBOS[c].name)
	for t in twists:
		names.append("twist " + Twists.ALL[t].name)
	return ", ".join(names)


## A new game (2.0): starts at heat 0 with what the skill tree and your
## loadout give you. `chosen_heat` only counts in God Mode. A daily run uses
## the day's seeded loadout instead, the same for everyone.
func _new_run(chosen_heat := 0, chosen_daily := false) -> void:
	_stop_attract()
	versus = false
	sprint = false
	daily = chosen_daily
	daily_draws = {}
	loops_cleared = 0              # first, so the daily's seeded draws below start from the same spot
	floor_number = 1
	step = 0
	if daily:
		daily_date = SaveData.daily_today()
		daily_scored = not god_mode and not save.daily_played(daily_date)
		if daily_scored:
			save.start_daily(daily_date)   # the try counts from the start: quitting doesn't give another
	owned.clear()
	ai_owned.clear()
	active_id = ""
	heat = chosen_heat
	paddle_id = "standard" if daily else _loadout_paddle()
	paddle_def = Paddles.ALL[paddle_id]
	if god_mode:
		owned = god_loadout.duplicate()
		active_id = god_active
		god_heat = heat
		run_tree = {}
		run_loadout = {}
		run_meta = {}
		active_cd_mult = 1.0
		respins_left = 0
	else:
		heat = 0                   # arcade loops: every game starts cold
		_apply_loadout()
	_sync_combos()
	save.save_file()
	second_wind_used = false
	twists = []
	pending_twists = []
	rival_meetings = 0
	rival_wins = 0
	rival_key = -1
	cabinet_loop = -1
	nudge_used_key = -1
	_daily_seed("rival")
	rival_id = Opponents.ALL.keys().filter(func(id): return not Opponents.ALL[id].get("boss", false)).pick_random()
	_daily_unseed()
	hot_streak = [0, 0]
	run_score = 0
	score_streak = 0
	run_sparks = 0
	loops_cleared = 0
	loop_note = ""
	coins = 0
	coin_frac = 0.0
	floor_number = 1
	step = 0
	beaten.clear()
	used.clear()
	used_bosses.clear()
	run_log.clear()
	_start_floor()
	matches_won = 0
	walls.clear()
	scores = [0, 0]
	_build_paddles()
	_prepare_step()
	_show_wheel()


## What the skill tree gives this game (fixed when it starts): the basics as
## stat boosts (player only), Wide Angle, the equipped techniques at their
## tree level, the Legendary, the Active (its level shortens its cooldown)
## and wheel respins. A daily run gets the day's loadout instead.
func _apply_loadout() -> void:
	if daily:
		run_tree = _daily_tree()
		run_loadout = run_tree.get("_loadout", {})
		run_tree.erase("_loadout")
	else:
		run_tree = save.data.tree.duplicate()
		run_loadout = TreeData.clean_loadout(run_tree, save.data.loadout)
	run_meta = {
		paddle_size = TreeData.LONG_PADDLE * TreeData.basic_level(run_tree, "long_paddle"),
		paddle_speed = TreeData.QUICK_FEET * TreeData.basic_level(run_tree, "quick_feet"),
		return_speed = TreeData.HEAVY_HIT * TreeData.basic_level(run_tree, "heavy_hit"),
		edge_window = TreeData.EDGE_MASTER * TreeData.level(run_tree, "edge_master"),
	}
	if TreeData.level(run_tree, "wide_angle") > 0:
		owned["wide_angle"] = TreeData.level(run_tree, "wide_angle")
	for id in run_loadout.get("techniques", []):
		owned[id] = TreeData.level(run_tree, id)
	if str(run_loadout.get("legend", "")) != "":
		owned[run_loadout.legend] = 1
	active_id = str(run_loadout.get("active", ""))
	active_cd_mult = TreeData.cooldown_mult(TreeData.level(run_tree, active_id)) if active_id != "" else 1.0
	respins_left = TreeData.level(run_tree, "respin")


## The daily run's loadout, the same for everyone that day: basics at level
## 3, one random Active, three random techniques at max level.
func _daily_tree() -> Dictionary:
	_daily_seed("loadout")
	var tree := {long_paddle = 3, quick_feet = 3, heavy_hit = 3}
	var actives := TreeData.NODES.keys().filter(func(id): return TreeData.NODES[id].kind == "active")
	actives.sort()
	var active: String = actives.pick_random()
	tree[active] = 1
	var techs := TreeData.NODES.keys().filter(func(id): return TreeData.NODES[id].kind == "technique")
	techs.sort()
	techs.shuffle()
	for id in techs.slice(0, 3):
		tree[id] = TreeData.max_level(id)
	tree["_loadout"] = {active = active, techniques = techs.slice(0, 3), legend = "", paddle = "standard"}
	_daily_unseed()
	return tree


## Combos for this game: the tree's combo nodes bought (God Mode and the
## daily run don't need them), and the tree's max levels as "maxed".
func _sync_combos() -> void:
	Upgrades.combos_all = god_mode or daily
	Upgrades.combos_bought = run_tree.keys().filter(func(id): return TreeData.NODES.has(id) \
			and TreeData.NODES[id].kind == "combo" and TreeData.level(run_tree, id) > 0)
	var caps := {}
	if not god_mode:
		for id in TreeData.NODES:
			if Upgrades.ALL.has(id):
				caps[id] = TreeData.max_level(id)
	Upgrades.combo_max = caps


func _update_labels() -> void:
	player_score_label.text = str(scores[0])
	ai_score_label.text = str(scores[1])
	for i in 2:
		if scores[i] > shown_scores[i]:
			_pop_label(player_score_label if i == 0 else ai_score_label)
	shown_scores = scores.duplicate()
	for l in [player_score_label, ai_score_label, match_label, coins_label, upgrades_label,
			active_label, ai_upgrades_label, message_label, score_label]:
		l.visible = not attract    # the demo rally shows no game text
	score_label.visible = not attract and not versus
	if versus:
		_update_versus_labels()
		return
	match_label.text = "%sFLOOR %d/%d  ·  %s" % ["DAILY  ·  " if daily else "", floor_number,
			_final_floor(), _stop_title()]
	if state != State.MAP:         # on the map the next opponent isn't chosen yet
		match_label.text += "  ·  %s" % opponent.name.to_upper()
		if Settings.full_info:
			match_label.text += " (%s)" % opponent.tier.to_upper()   # AI tier: design info
	if heat > 0:
		match_label.text += "  ·  HEAT %d" % heat
	if god_mode:
		match_label.text += "  ·  GOD MODE"
	coins_label.text = "" if god_mode else "+%d COINS  ·  +%d SPARKS" % [coins, run_sparks]
	score_label.text = "SCORE %s   ×%.1f" % [Scoring.format(run_score), Scoring.multiplier(heat, score_streak, _twist_mult())]

	var names := []
	for id in owned:
		var n: int = owned[id]
		var text: String = Upgrades.ALL[id].name + (" x%d" % n if n > 1 else "")
		if id == "second_wind" and second_wind_used:
			text += " (used)"
		if sabotaged.has(id):
			text += " (OFF)"
		names.append(text)
	for c in Upgrades.combos_for(_combo_held()):
		names.append("COMBO " + Upgrades.COMBOS[c].name)
	for t in twists:
		names.append("TWIST " + Twists.ALL[t].name)
	upgrades_label.text = "  ·  ".join(names)

	# The opponent's upgrades (Mirror / Gambler), under the coins.
	var ai_names := []
	for id in ai_owned:
		var n: int = ai_owned[id]
		ai_names.append(Upgrades.ALL[id].name + (" x%d" % n if n > 1 else ""))
	for id in ai_actives:
		ai_names.append(Upgrades.ALL[id].name)
	ai_upgrades_label.text = "" if ai_names.is_empty() or state == State.MAP or not Settings.full_info \
			else "%s: %s" % [opponent.name.to_upper(), "  ·  ".join(ai_names)]

	match state:
		State.MAP:
			message_label.text = ""
		State.RUN_OVER, State.RUN_WON:
			message_label.text = ""     # the results panel (_show_results) says it all
		State.MATCH_WON:
			var title := "FLOOR %d CLEARED!" % floor_number if _is_boss_step() else "MATCH WON!"
			if loop_note != "":
				title = loop_note
			message_label.text = title
			if not god_mode:
				message_label.text += "\n+%d coin%s" % [last_win_bonus, "" if last_win_bonus == 1 else "s"]
				if last_sparks > 0:
					message_label.text += "  ·  +%d Sparks" % last_sparks
			if unlock_note != "":
				message_label.text += "\n" + unlock_note
		State.SECOND_WIND:
			message_label.text = "SECOND WIND!\nReplaying the match vs %s" % opponent.name
		_:
			if phase_banner != "" and scores != [0, 0]:
				message_label.text = phase_banner
			elif scores == [0, 0]:
				# Twist reminder before the first serve (DESIGN.md: shown before the match).
				var hint := "VS %s" % opponent.name.to_upper()
				if Settings.full_info:
					hint += " — " + opponent.twist      # hidden info: just the name
				if floor_number == 1 and step == 0 and matches_won == 0:
					hint += "\nW/S, arrows, stick or mouse to move — first to %d" % _win_target(0)
					hint += "\nEsc to pause · one life: lose a match and the game is over"
				elif _win_target(0) != WIN_SCORE:
					hint += "\nYou need %d points (Overtime)" % _win_target(0)
				if active_id != "" and not save.data.get("active_taught", false) and not versus:
					hint += "\n" + _active_lesson()
				if phase_banner != "":
					hint += "\n" + phase_banner      # e.g. The Saboteur's first switch-off
				message_label.text = hint
			else:
				message_label.text = ""


func _update_versus_labels() -> void:
	match_label.text = "VERSUS  ·  FIRST TO %d" % versus_target
	coins_label.text = ""
	upgrades_label.text = ""
	ai_upgrades_label.text = ""
	match state:
		State.VERSUS_OVER:
			var winner := 1 if scores[0] > scores[1] else 2
			message_label.text = "PLAYER %d WINS  %d–%d" % [winner, scores[0], scores[1]]
		_:
			message_label.text = "PLAYER 1: W / S  ·  PLAYER 2: ↑ / ↓\nFirst to %d" % versus_target \
					if scores == [0, 0] else ""


## A score that just changed jumps up and settles back.
func _pop_label(l: Label) -> void:
	l.scale = Vector2.ONE * SCORE_POP
	create_tween().tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _update_active_label() -> void:
	if active_id == "":
		active_label.text = ""
		return
	var active_name: String = Upgrades.ALL[active_id].name.to_upper()
	if usurped != "":
		active_label.text = "%s  STOLEN" % active_name
		active_label.modulate = Color(1, 1, 1, 0.3)
	elif sabotaged.has(active_id):
		active_label.text = "%s  OFF" % active_name
		active_label.modulate = Color(1, 1, 1, 0.3)
	elif active_cooldown > 0.0:
		active_label.text = "%s  %.1fs" % [active_name, active_cooldown]
		active_label.modulate = Color(1, 1, 1, 0.45)
	else:
		active_label.text = "%s  READY  [%s]" % [active_name, _active_key_name()]
		active_label.modulate = Color.WHITE


## How to use an Active, shown before serves until the first one is used.
func _active_lesson() -> String:
	var how := "tap with a second finger" if touch_seen else "press Space, left click or gamepad A"
	return "NEW ACTIVE: %s to use %s · it recharges after each use (bottom right)" \
			% [how, Upgrades.ALL[active_id].name]


## The button that fires the Active, for the HUD: whatever the player is
## steering with right now.
func _active_key_name() -> String:
	if touch_seen:
		return "2nd finger"
	if pointer_active:
		return "Click"
	return "Space"


# --- Game feel events ------------------------------------------------------

## 0 at serve speed, 1 at top speed.
func _speed_frac(b: Ball) -> float:
	return clampf((b.vel.length() - BALL_START_SPEED) / (BALL_MAX_SPEED - BALL_START_SPEED), 0.0, 1.0)


func _speed_pitch(b: Ball) -> float:
	return 1.0 + PITCH_RANGE * _speed_frac(b)


func _paddle_color(side: int) -> Color:
	if side == 0:
		return COLOR_PLAYER.darkened(0.45) if bruise_timer > 0.0 else COLOR_PLAYER
	return opponent.get("color", COLOR_AI)


func _on_paddle_hit(b: Ball, p: Paddle, out_dir: int) -> void:
	var frac := _speed_frac(b)
	sfx.play("hit", _speed_pitch(b))
	p.flash = FLASH_TIME
	_squash(b, Vector2(1.0 - SQUASH_AMOUNT, 1.0 + SQUASH_AMOUNT))
	_spawn_sparks(b.pos, Vector2(out_dir, 0), _paddle_color(p.side), 4 + int(8 * frac))
	# A ring at the hit, bigger the faster the ball.
	rings.append({pos = b.pos, life = 0.22, max_life = 0.22, radius = 26.0 + 44.0 * frac, color = _paddle_color(p.side)})
	if b.vel.length() >= SHAKE_HIT_MIN_SPEED:
		_add_shake(0.25 + 0.3 * frac)


func _on_wall_hit(b: Ball) -> void:
	sfx.play("wall", _speed_pitch(b))
	_squash(b, Vector2(1.0 + SQUASH_AMOUNT * 0.7, 1.0 - SQUASH_AMOUNT * 0.7))
	_spawn_sparks(b.pos, Vector2(0, signf(b.vel.y)), COLOR_BALL, 3)


func _on_side_save(b: Ball, p: Paddle) -> void:
	sfx.play("save", _speed_pitch(b))
	p.flash = FLASH_TIME * 1.5
	_squash(b, Vector2(1.0 - SQUASH_AMOUNT, 1.0 + SQUASH_AMOUNT))
	_spawn_sparks(b.pos, b.vel.normalized(), _paddle_color(p.side), 16)
	_add_shake(0.5)
	freeze_timer = SAVE_FREEZE


## Ghost Ball vanishes from the opponent's view: a pale ring bursts outward
## and the ball fades to an outline (you can still see it).
func _on_ghost(b: Ball) -> void:
	sfx.play("ghost")
	rings.append({pos = b.pos, life = 0.35, max_life = 0.35, radius = 46.0, color = COLOR_GHOST})
	_spawn_sparks(b.pos, -b.vel.normalized(), COLOR_GHOST, 12)


func _on_deflect(b: Ball) -> void:
	sfx.play("deflect")
	_squash(b, Vector2(1.0 + SQUASH_AMOUNT * 0.7, 1.0 - SQUASH_AMOUNT * 0.7))
	_spawn_sparks(b.pos, Vector2(0, signf(b.vel.y)), COLOR_FG, 5)


## `side` scored; the goal edge on the other side lights up in the scorer's colour.
func _on_goal(side: int, b: Ball) -> void:
	var edge := 1 if side == 0 else 0
	goal_flash[edge] = FLASH_TIME * 2.0
	var x := 0.0 if edge == 0 else FIELD.x
	var burst_y := clampf(b.pos.y, 0.0, FIELD.y) if b != null else FIELD.y / 2.0
	arena.goal_zap(edge, burst_y, _paddle_color(side))   # 3D: the goal laser zaps the ball
	_spawn_sparks(Vector2(x, burst_y), Vector2(1 if edge == 0 else -1, 0), _paddle_color(side), 48)
	rings.append({pos = Vector2(x, burst_y), life = 0.45, max_life = 0.45, radius = 170.0, color = _paddle_color(side)})
	screen_flash = SCREEN_FLASH_TIME
	screen_flash_color = _paddle_color(side)
	_add_shake(0.7)
	freeze_timer = GOAL_FREEZE


func _add_shake(amount: float) -> void:
	if attract:
		return
	shake = minf(shake + amount * settings.get("shake", 1.0), 1.0)


func _squash(b: Ball, full_scale: Vector2) -> void:
	b.squash_scale = full_scale
	b.squash_timer = SQUASH_TIME


func _spawn_sparks(at: Vector2, dir: Vector2, color: Color, count: int) -> void:
	for i in count:
		var v := dir.rotated(randf_range(-1.1, 1.1)) * randf_range(120.0, 420.0)
		sparks.append({pos = at, vel = v, life = SPARK_LIFE * randf_range(0.6, 1.0), color = color})


## Trail length grows with ball speed: none at serve speed, TRAIL_MAX at top.
func _update_trail(b: Ball) -> void:
	b.trail.append(b.pos)
	var length := int(round(TRAIL_MAX * _speed_frac(b))) + 2
	while b.trail.size() > length:
		b.trail.pop_front()


# --- Drawing ---------------------------------------------------------------

## Draws with balls and paddles moved to where they are between the last two
## physics steps (see _snapshot_positions), then puts the real values back.
## On screen (over the 3D view): only HUD bits. The field is drawn by
## _draw_frame onto the arena floor.
func _draw() -> void:
	_draw_active_bar()


func _draw_frame() -> void:
	arena.begin_frame()
	var f := Engine.get_physics_interpolation_fraction()
	var real_balls := []
	for b in balls:
		var tail: Variant = b.trail[-1] if not b.trail.is_empty() else null
		real_balls.append([b, b.pos, tail])
		b.pos = b.prev_pos.lerp(b.pos, f)
		if tail != null:
			b.trail[-1] = b.pos    # the streak ends at the drawn ball
	var real_paddles := []
	for p in paddles:
		if is_nan(p.prev_pos.x):
			continue
		real_paddles.append([p, p.x, p.y])
		p.x = lerpf(p.prev_pos.x, p.x, f)
		p.y = lerpf(p.prev_pos.y, p.y, f)
	_draw_scene()
	for entry in real_balls:
		entry[0].pos = entry[1]
		if entry[2] != null:
			entry[0].trail[-1] = entry[2]
	for entry in real_paddles:
		entry[0].x = entry[1]
		entry[0].y = entry[2]
	arena.end_frame()


func _draw_scene() -> void:
	# (Background = the clear colour set in _ready, so shake never shows an edge.)

	_draw_field()
	if screen_flash > 0.0 and not Settings.reduce_flashing:
		cv.draw_rect(Rect2(Vector2.ZERO, FIELD), Color(screen_flash_color, 0.12 * screen_flash / SCREEN_FLASH_TIME))

	# Thin solid midline, faintly tinted. The Conductor: field lines pulse
	# with the beat, bright and in its colour on the fast beat.
	var line_color := Color(COLOR_FG, 0.12)
	if opponent.has("tempo_slow") and state == State.PLAYING:
		var into := _beat_count() - floorf(_beat_count())        # 0 -> 1 through this beat
		var pulse := 1.0 - into
		if Settings.reduce_flashing:
			pulse *= 0.3           # a gentle beat, no bright jump
		line_color = Color(_paddle_color(1), 0.25 + 0.5 * pulse) if _beat_fast() else Color(COLOR_FG, 0.12 + 0.15 * pulse)
		for y in [1.0, FIELD.y - 1.0]:
			cv.draw_line(Vector2(0, y), Vector2(FIELD.x, y), line_color, 2.0)
	if opponent.has("eclipse_light") and state != State.MAP:
		line_color = Color(COLOR_FG, 0.0 if opponent.get("eclipse_lines", false) else 0.04)   # The Eclipse: dark field
	cv.draw_line(Vector2(FIELD.x / 2.0, 0), Vector2(FIELD.x / 2.0, FIELD.y), line_color, 2.0)

	# Goal edges flash in the scorer's colour.
	for edge in 2:
		if goal_flash[edge] > 0.0:
			var a := goal_flash[edge] / (FLASH_TIME * 2.0)
			if Settings.reduce_flashing:
				a *= 0.35
			var gx := 0.0 if edge == 0 else FIELD.x - 6.0
			var scorer_color := _paddle_color(1 - edge)
			arena.goal_laser(edge, a, scorer_color)
			cv.draw_rect(Rect2(gx - 6.0, 0, 18.0, FIELD.y), Color(scorer_color, 0.25 * a))
			cv.draw_rect(Rect2(gx, 0, 6.0, FIELD.y), Color(scorer_color, 0.9 * a))

	# Shield Wall: a thin violet line in front of the goal while it has blocks left.
	var shield_color: Color = Upgrades.TYPE_COLORS["Survival"]
	if state == State.SERVING or state == State.PLAYING:
		if shields[0] > 0 and not sabotaged.has("shield_wall"):
			_draw_glow_rect(Rect2(SHIELD_X - 3.0, 0, 3.0, FIELD.y), Color(shield_color, 0.5 + 0.25 * shields[0]))
			arena.add_barrier(Rect2(SHIELD_X - 3.0, 0, 3.0, FIELD.y), Color(shield_color, 0.5 + 0.25 * shields[0]))
		if shields[1] > 0:
			_draw_glow_rect(Rect2(FIELD.x - SHIELD_X, 0, 3.0, FIELD.y), Color(shield_color, 0.5 + 0.25 * shields[1]))
			arena.add_barrier(Rect2(FIELD.x - SHIELD_X, 0, 3.0, FIELD.y), Color(shield_color, 0.5 + 0.25 * shields[1]))

	# The Squeeze: the closed-in strips are filled, with a bright edge.
	if squeeze > 0.0 and (state == State.SERVING or state == State.PLAYING or freeze_timer > 0.0):
		var sq_color: Color = _paddle_color(1)
		cv.draw_rect(Rect2(0, 0, FIELD.x, squeeze), Color(sq_color, 0.12))
		cv.draw_rect(Rect2(0, FIELD.y - squeeze, FIELD.x, squeeze), Color(sq_color, 0.12))
		_draw_glow_rect(Rect2(0, squeeze - 3.0, FIELD.x, 3.0), Color(sq_color, 0.8))
		_draw_glow_rect(Rect2(0, FIELD.y - squeeze, FIELD.x, 3.0), Color(sq_color, 0.8))
		arena.add_barrier(Rect2(0, squeeze - 3.0, FIELD.x, 3.0), Color(sq_color, 0.8))
		arena.add_barrier(Rect2(0, FIELD.y - squeeze, FIELD.x, 3.0), Color(sq_color, 0.8))

	# The Vortex: a faint rim and spinning arcs (they turn the way the ball bends).
	if state == State.SERVING or state == State.PLAYING:
		for v in vortices:
			var vc: Color = _paddle_color(1)
			cv.draw_arc(v.pos, Opponents.VORTEX_RADIUS, 0.0, TAU, 48, Color(vc, 0.15), 2.0)
			for k in 3:
				var a0: float = clock * v.dir * 1.8 + k * TAU / 3.0
				cv.draw_arc(v.pos, Opponents.VORTEX_RADIUS * (0.3 + 0.22 * k), a0, a0 + 1.7, 16, Color(vc, 0.3), 3.0)

	# The Repeller: a faint field in front of your paddle where the push acts.
	if opponent.has("repel") and (state == State.SERVING or state == State.PLAYING):
		var rp_color: Color = _paddle_color(1)
		var fx := player_paddle.face_x()
		for i in 5:
			cv.draw_rect(Rect2(fx, 0, opponent.repel_range * (1.0 - i / 5.0), FIELD.y), Color(rp_color, 0.02))

	# The Tide: the wall gravity pulls toward glows, fading out into the field.
	if opponent.has("tide") and (state == State.SERVING or state == State.PLAYING):
		var tide_color: Color = _paddle_color(1)
		var wall_y := FIELD.y if tide_dir > 0.0 else 0.0
		for i in 6:
			var band := Rect2(0, wall_y - (i + 1) * 12.0 if tide_dir > 0.0 else wall_y + i * 12.0, FIELD.x, 12.0)
			cv.draw_rect(band, Color(tide_color, 0.10 * (1.0 - i / 6.0)))
		cv.draw_rect(Rect2(0, wall_y - 3.0 if tide_dir > 0.0 else 0.0, FIELD.x, 3.0), Color(tide_color, 0.7))

	for p in paddles:
		var color := _paddle_color(p.side)
		if not p.is_main:
			color = color.darkened(0.15)
		if p.side == 1 and blink_tell:
			if Settings.reduce_flashing:
				color.a = 0.6 + 0.25 * sin(clock * TAU * 2.0)          # a slow 2 Hz pulse, not a strobe
			else:
				color.a = 0.25 if fmod(clock, 0.05) < 0.025 else 1.0    # The Blinker's tell
		if p.side == 1:
			color.a *= phantom_alpha
			if color.a <= 0.01:
				continue
		if p.afterimage:
			color.a *= 0.3 * minf(p.life / 0.2, 1.0)   # Afterimage: faint, fading at the end
		var face: String = paddle_def.get("face", "") if p == player_paddle else ""
		var marked: bool = p.side == 1 and not p.afterimage and not versus and not attract
		var art_id := _paddle_art_id(p, marked)
		arena.add_block(p.rect(), color, _flash_amount(p.flash))
		if face != "":
			_draw_curved_paddle(p, face, color, _flash_amount(p.flash))
		elif art_id != "":
			_draw_art_paddle(p, art_id, color, _flash_amount(p.flash))
		else:
			_draw_glow_rect(p.rect(), color, _flash_amount(p.flash))
			if marked:
				Marks.draw(cv, p.rect(), str(opponent.get("id", "")), color.a, opponent.get("boss", false), clock)

	# The Architect's walls: dimmer as they crack, with pips for hits left.
	if state == State.SERVING or state == State.PLAYING or freeze_timer > 0.0:
		for w in walls:
			var strength: float = float(w.hp) / _wall_hp()
			_draw_glow_block(w.rect, Color(COLOR_WALL, 0.35 + 0.65 * strength), _flash_amount(w.flash))
			arena.add_armour(Arena3D.Armour.WALL, w.rect, Color(COLOR_WALL, 0.35 + 0.65 * strength), _flash_amount(w.flash))
			for i in w.hp:
				cv.draw_rect(Rect2(w.rect.position + Vector2(-6 + i * 10, -12), Vector2(6, 4)), COLOR_WALL)

	# Barrier (Active): a bright wall in front of the goal while it's up.
	for i in 2:
		if barrier_timers[i] > 0.0:
			var bx := BARRIER_X - 4.0 if i == 0 else FIELD.x - BARRIER_X
			var fade: float = minf(barrier_timers[i] / 0.2, 1.0)
			_draw_glow_rect(Rect2(bx, 0, 4.0, FIELD.y), Color(Upgrades.TYPE_COLORS["Active"], 0.9 * fade))

	# The Fortress: its blocks, in its colour.
	if state == State.SERVING or state == State.PLAYING or freeze_timer > 0.0:
		for c in fortress.size():
			for i in Opponents.FORTRESS_BLOCKS:
				if fortress[c][i]:
					_draw_glow_block(_fortress_rect(c, i), Color(_paddle_color(1), 0.85))
					arena.add_armour(Arena3D.Armour.FORTRESS, _fortress_rect(c, i), Color(_paddle_color(1), 0.85), 0.0)

	# Sparks are small and drawn under the balls so they never hide them.
	var fx_art := _art("effects")
	for s in sparks:
		var life_frac: float = s.life / SPARK_LIFE
		arena.add_spark(s.pos, s.vel, life_frac, s.color)   # 3D: they fly up off the hit
		if fx_art:
			MatchArt.spark(cv, s.pos, s.vel, life_frac, Color(s.color, 0.35))   # …and glint on the floor
		else:
			cv.draw_circle(s.pos, 1.5 + 1.5 * life_frac, Color(s.color, life_frac * 0.35))
	for ring in rings:
		var t: float = 1.0 - ring.life / ring.max_life     # 0 -> 1 as it expands
		if fx_art:
			MatchArt.ring(cv, ring.pos, ring.radius, t, ring.color)
		else:
			cv.draw_arc(ring.pos, lerpf(BALL_SIZE, ring.radius, t), 0.0, TAU, 32, Color(ring.color, 1.0 - t), 3.0 * (1.0 - t) + 1.0)

	# Between matches the balls are gone — except during the final goal's freeze.
	if state != State.SERVING and state != State.PLAYING and freeze_timer <= 0.0:
		return

	var r := BALL_SIZE / 2.0
	for b in balls:
		if b.traced:
			_draw_tracer(b)
	if opponent.has("eclipse_light"):
		# The Eclipse: in the dark, each ball casts a soft pool of light.
		for b in balls:
			for i in 4:
				cv.draw_circle(b.pos, 40.0 + i * 30.0, Color(COLOR_BALL, 0.025))
	for b in balls:
		# Trail: a tapered streak, oldest point first, thicker and brighter
		# toward the ball.
		# 3D: the streak flies with the ball; the floor keeps a faint copy
		# under it, like a reflection.
		var n: int = b.trail.size()
		arena.add_trail(b.trail, r)
		for i in n - 1:
			var k := float(i + 1) / n
			cv.draw_line(b.trail[i], b.trail[i + 1], Color(COLOR_BALL, 0.12 * k), r * 2.0 * (0.2 + 0.7 * k))

		# Ball, squashed briefly on impact.
		var squash_k: float = b.squash_timer / SQUASH_TIME
		var ball_scale: Vector2 = Vector2.ONE.lerp(b.squash_scale, squash_k)
		arena.add_ball(b.pos, r, ball_scale, 1.0, b.ghost_timer > 0.0, 7.0 + 5.0 * _speed_frac(b))
		cv.draw_set_transform(b.pos, 0.0, ball_scale)
		if stasis_timer > 0.0:
			cv.draw_arc(Vector2.ZERO, r + 7.0, 0.0, TAU, 20, Color(COLOR_GHOST, 0.6), 2.0)   # Stasis
		if b.ghost_timer > 0.0:
			# Ghost Ball is hidden from the opponent only; you still see an outline.
			cv.draw_circle(Vector2.ZERO, r, Color(COLOR_GHOST, 0.15))
			cv.draw_arc(Vector2.ZERO, r + 2.0, 0.0, TAU, 20, Color(COLOR_GHOST, 0.8), 2.0)
		else:
			# Soft glow that grows with speed, a solid ball and a hot white centre.
			var glow := r * (4.0 + 3.0 * _speed_frac(b))
			cv.draw_texture_rect(glow_tex, Rect2(-glow, -glow, glow * 2.0, glow * 2.0), false, Color(COLOR_BALL, 0.55))
			if _art("paddle_art") and MatchArt.ball(cv, r, b.spin != 0.0, b.spin_angle):
				pass                   # the Blender ball (Art lab "Paddles & ball")
			else:
				cv.draw_circle(Vector2.ZERO, r, COLOR_BALL)
				cv.draw_circle(Vector2.ZERO, r * 0.45, Color(1, 1, 1, 0.85))
			if b.spin != 0.0 and not _art("paddle_art"):
				# Spinning ball: a dark stripe rotates across it, so you can read the spin.
				var stripe := Vector2.from_angle(b.spin_angle) * (r - 1.0)
				cv.draw_line(-stripe, stripe, Color(COLOR_BG, 0.7), 3.0)
		cv.draw_set_transform(Vector2.ZERO)
		if b.decoy_timer > 0.0:
			# Decoy: the fake the opponent is chasing, as a pale outline.
			cv.draw_arc(b.decoy_pos(), r + 1.0, 0.0, TAU, 20, Color(COLOR_GHOST, 0.6), 2.0)


## Active cooldown bar, under the active label (on screen, not on the floor).
func _draw_active_bar() -> void:
	if active_id != "":
		var ready_frac := 1.0
		var cd := Upgrades.cooldown(active_id) * active_cd_mult
		if active_cooldown > 0.0:
			ready_frac = 1.0 - active_cooldown / cd
		var bar := Rect2(FIELD.x - 20.0 - 160.0, FIELD.y - 40.0, 160.0, 3.0)
		var active_color: Color = Upgrades.TYPE_COLORS["Active"]
		draw_rect(bar, Color(active_color, 0.2))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * ready_frac, bar.size.y)), active_color)


## Tracer: a dotted line along the ball's path from where it is now to its
## first bounce off a wall (or your goal line, if it gets there first).
func _draw_tracer(b: Ball) -> void:
	if b.vel.x >= 0.0:
		return
	var r := BALL_SIZE / 2.0
	var t := (b.pos.x - player_paddle.face_x()) / -b.vel.x
	if b.vel.y != 0.0:
		var wall_y := FIELD.y - squeeze - r if b.vel.y > 0.0 else squeeze + r
		t = minf(t, (wall_y - b.pos.y) / b.vel.y)
	var end: Vector2 = b.pos + b.vel * maxf(t, 0.0)
	end = b.pos + (end - b.pos).limit_length(Upgrades.TRACER_LENGTH)
	var color := Color(Upgrades.TYPE_COLORS["Survival"], 0.55)
	var dots := int(b.pos.distance_to(end) / 14.0)
	for i in dots:
		cv.draw_circle(b.pos.lerp(end, (i + 0.5) / maxf(dots, 1)), 2.0, color)


## The glow and vignette, made once from gradients, and the arena floor.
func _make_art_textures() -> void:
	for path in ["res://assets/art/arena_floor.webp", "res://assets/art/arena_floor_2.webp", "res://assets/art/arena_floor_3.webp"]:
		floor_texs.append(load(path) if ResourceLoader.exists(path) else null)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 0.45))         # bright core, long soft falloff
	glow_tex = GradientTexture2D.new()
	glow_tex.gradient = g
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5)
	glow_tex.fill_to = Vector2(1.0, 0.5)
	glow_tex.width = 128
	glow_tex.height = 128
	var v := Gradient.new()
	v.set_color(0, Color(0, 0, 0, 0))
	v.set_color(1, Color(0, 0, 0, 0.6))
	v.add_point(0.55, Color(0, 0, 0, 0))
	vignette_tex = GradientTexture2D.new()
	vignette_tex.gradient = v
	vignette_tex.fill = GradientTexture2D.FILL_RADIAL
	vignette_tex.fill_from = Vector2(0.5, 0.5)
	vignette_tex.fill_to = Vector2(1.15, 0.5)      # reaches into the corners
	vignette_tex.width = 256
	vignette_tex.height = 144


func _floor_tint() -> Color:
	return FLOOR_TINTS[clampi((floor_number - 1) / 2, 0, FLOOR_TINTS.size() - 1)]


## Background layer: the Blender-rendered metal floor (Art lab "Arena
## floor"; Classic = plain black), a faint grid in the floor's tint, darker
## toward the edges. Drawn on its own node so the vignette never dims the labels.
func _draw_background() -> void:
	var eclipse: bool = opponent.has("eclipse_light") and state != State.MAP
	var floor_tex: Texture2D = floor_texs[clampi(floor_number, 1, floor_texs.size()) - 1] if not floor_texs.is_empty() else null
	if floor_tex != null and _art("arena"):
		var dim := 0.15 if eclipse else 1.0    # The Eclipse: the floor all but vanishes
		background.draw_texture_rect(floor_tex, Rect2(Vector2.ZERO, FIELD), false, Color(dim, dim, dim))
	var grid := Color(_floor_tint(), 0.0 if eclipse else GRID_ALPHA)   # The Eclipse: no grid
	var x := GRID_STEP / 2.0
	while x < FIELD.x:
		background.draw_line(Vector2(x, 0), Vector2(x, FIELD.y), grid, 1.0)
		x += GRID_STEP
	var y := FIELD.y / 2.0 - floorf(FIELD.y / 2.0 / GRID_STEP) * GRID_STEP
	while y < FIELD.y:
		background.draw_line(Vector2(0, y), Vector2(FIELD.x, y), grid, 1.0)
		y += GRID_STEP
	background.draw_texture_rect(vignette_tex, Rect2(Vector2.ZERO, FIELD), false)


## Glowing top and bottom walls (the ones the ball bounces off).
func _draw_field() -> void:
	var alpha := BORDER_ALPHA
	if opponent.has("eclipse_light") and state != State.MAP:
		alpha = 0.0 if opponent.get("eclipse_lines", false) else 0.12   # The Eclipse: dark walls
	arena.set_tint(_floor_tint(), alpha)
	arena.set_side_colors(_paddle_color(0), _paddle_color(1))
	arena.darkness = 1.0 if opponent.has("eclipse_light") and state != State.MAP else 0.0
	if alpha <= 0.0:
		return
	if _art("arena"):
		# Blender rails: a dimmer code glow under the chrome rail and its lit strip.
		for wall_y in [0.0, FIELD.y - 3.0]:
			cv.draw_texture_rect(glow_tex, Rect2(0, wall_y, FIELD.x, 3.0).grow(18.0), false, Color(_floor_tint(), alpha * 0.35))
		MatchArt.rail(cv, FIELD, false, Color(_floor_tint(), alpha))
		MatchArt.rail(cv, FIELD, true, Color(_floor_tint(), alpha))
		return
	for wall_y in [0.0, FIELD.y - 3.0]:
		_draw_glow_rect(Rect2(0, wall_y, FIELD.x, 3.0), Color(_floor_tint(), alpha))


## Neon glow: a soft radial glow behind the solid shape, plus a pale core
## line down a tall shape (a lit tube). `flash` (0..1) brightens it.
## `flash` (0..1) brightens the shape toward white and widens the glow.
## Mountain / Bowl paddle: the front face (right side) curves out or in.
func _draw_curved_paddle(p: Paddle, face: String, color: Color, flash: float) -> void:
	var r := p.rect()
	var bulge := Paddles.FACE_CURVE if face == "mountain" else -Paddles.FACE_CURVE
	var pts := PackedVector2Array()
	pts.append(r.position)                                  # back top
	var segments := 12
	for i in segments + 1:
		var t := float(i) / segments                        # 0 = top, 1 = bottom
		var curve := 1.0 - pow(2.0 * t - 1.0, 2.0)          # 0 at the tips, 1 in the middle
		# Mountain: tips set back, middle at the face. Bowl: middle set back.
		var x := r.end.x - Paddles.FACE_CURVE + bulge * curve if face == "mountain" \
				else r.end.x + bulge * curve
		pts.append(Vector2(x, r.position.y + r.size.y * t))
	pts.append(Vector2(r.position.x, r.end.y))             # back bottom
	var glow_alpha := 0.08 + 0.1 * flash
	for i in range(3, 0, -1):
		cv.draw_rect(r.grow(i * (4.0 + 3.0 * flash)), Color(color, glow_alpha * 0.8))
	cv.draw_colored_polygon(pts, color.lerp(Color.WHITE, 0.6 * flash))


## Art lab: is this part of the match drawn with the Blender art?
## (arena: floors + rails; marks: opponent paddles; effects; paddle_art: your
## paddle and the ball, off by default.)
func _art(part: String) -> bool:
	return settings.get(part, ART[part]) == "blender"


## Which Blender paddle to draw for `p` ("" = the classic code-drawn one):
## the opponent's own mark when it carries one, else the plain paddle.
func _paddle_art_id(p: Paddle, marked: bool) -> String:
	if p.side == 1 and not versus and _art("marks"):
		var id := str(opponent.get("id", "")) if marked else "plain"
		return id if MatchArt.has_paddle(id) else ""
	if _art("paddle_art") and MatchArt.has_paddle("plain"):
		return "plain"
	return ""


## A Blender paddle: the code glow behind it (the same halo as the classic
## paddle), then the chrome and its lit tube in the paddle's colour.
func _draw_art_paddle(p: Paddle, id: String, color: Color, flash: float) -> void:
	var r := p.rect()
	var spread := 16.0 + 12.0 * flash       # tighter than the classic 22 px halo: crisper edges (2.0.13)
	cv.draw_texture_rect(glow_tex, r.grow(spread), false, Color(color, color.a * (0.5 + 0.3 * flash)))
	MatchArt.paddle(cv, r, id, color, flash, clock)


## Walls and blocks: Blender armour when the opponent art is on.
func _draw_glow_block(rect: Rect2, color: Color, flash := 0.0) -> void:
	if not _art("marks"):
		_draw_glow_rect(rect, color, flash)
		return
	cv.draw_texture_rect(glow_tex, rect.grow(18.0 + 10.0 * flash), false, Color(color, color.a * 0.5))
	MatchArt.block(cv, rect, color, flash)


## How bright a hit flash draws (0..), from its timer. Reduce flashing
## keeps a hint of it so hits still read.
func _flash_amount(timer: float) -> float:
	return timer / FLASH_TIME * (0.3 if Settings.reduce_flashing else 1.0)


func _draw_glow_rect(rect: Rect2, color: Color, flash := 0.0) -> void:
	var spread := 22.0 + 12.0 * flash
	cv.draw_texture_rect(glow_tex, rect.grow(spread), false, Color(color, color.a * (0.6 + 0.3 * flash)))
	cv.draw_rect(rect, color.lerp(Color.WHITE, 0.6 * flash))
	if rect.size.y > rect.size.x * 3.0 and rect.size.x >= 8.0:
		var core := Rect2(rect.position.x + rect.size.x * 0.35, rect.position.y + 3.0,
				rect.size.x * 0.3, rect.size.y - 6.0)
		cv.draw_rect(core, Color(1, 1, 1, 0.35 * color.a))
