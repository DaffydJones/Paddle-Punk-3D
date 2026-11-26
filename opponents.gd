extends RefCounted
## Opponent definitions (see DESIGN.md "Opponents and bosses", "Opponent
## bank" and "Boss pools"). Each opponent is the AI paddle with different
## numbers plus a twist, shown to the player on the map before the match.
##
## A run is 8 floors. Floors 1-4 draw base opponents by band (floor 1: A,
## 2: A+B, 3: B+C, 4: C); floors 5-8 repeat that with Elite versions. Each
## floor's boss comes from its 2-floor batch's pool. Nothing repeats in a run
## (an Elite counts apart from its base version) while the bank has enough
## built opponents; until it does, picks widen to other bands, then repeat.
##
## Fields (optional ones default to off):
##   hint         short flavour line shown instead of the twist when design
##                info is hidden (DESIGN.md map hints)
##   band         A / B / C: which floors it's drawn on (regular opponents)
##   batch        1-4: which pair of floors draws it (bosses)
##   speed        paddle speed, px/s (player is 520)
##   height       paddle height multiplier (1.0 = 100 px)
##   aim_error    AI aims up to this many px off the ball (bigger = sloppier)
##   misread      chance per incoming ball to badly misjudge where it's going
##   aim_corners  returns are aimed at the far corner of your goal (The Sniper)
##   twins        small paddles at the goal line, one per zone (The Twins);
##                twin_count of them (default 2)
##   gambler      random upgrades, swapped every point (The Gambler);
##                gamble_count at once (default 1)
##   mirror       copies your upgrades when the match starts (The Mirror)
##   upgrades     upgrades it always has, id -> stacks (The Sniper: Heavy Hit x3)
##   tier_bonus   plays this many difficulty tiers above the run (The Bounty)
##   coin_mult    your coins for points and the win bonus are multiplied (The Bounty)
##   spin_returns its returns get this many stacks of Curveball spin, bending
##                away from your paddle (The Spinner)
##   changeup_*   its returns alternate slow / fast (The Changeup); Elite:
##                fast with changeup_random chance, otherwise slow
##   steal        coins it takes each time it scores; its paddle grows per
##                coin stolen this match (The Leech)
##   pendulum     never stops moving and turns around slowly (The Pendulum);
##                shadow = a second paddle this tall, mirrored top-to-bottom
##   blink_*      no sliding: every blink_interval s it jumps up to blink_px
##                toward its target, flickering for BLINK_TELL s first (The Blinker)
##   tide         gravity on the ball, px/s², toward the top or bottom wall,
##                flipping each serve (Elite: every paddle hit) (The Tide)
##   shrink_*     each of its hits shrinks your paddle until the point ends (The Shrinker)
##   lob_*        its returns leave at lob_start x speed and ramp to lob_end x
##                over lob_ramp s once past mid-field (The Lobber)
##   bruise_*     returning its shot slows your paddle by bruise_slow for
##                bruise_time s; Dash ignores it (The Bruiser)
##   phantom_reveal  its paddle only shows while a ball is past this fraction
##                of the field's width (0.5 = its own half) (The Phantom)
##   sabotage     how many of your upgrades it switches off each point (The Saboteur)
##   jam_*        your Active recharges at jam_rate speed; each of its hits
##                adds jam_add s (The Jammer)
##   repel*       within repel_range px of your paddle, the ball is pushed
##                from its centre toward its tips, px/s² (The Repeller)
##   squeeze_px   top and bottom walls move in this far on every hit, reset
##                each point (The Squeeze)
##   grow_on_score  boss: paddle grows by this fraction per point you score
##   serve_balls  boss: balls in play from each serve (The Juggler)
##   walls_*, wall_hp  boss: mid-field walls built by The Architect
##   phase2_*     boss: what changes once you're one point from winning
##                (phase2_speed_mult: The Gatekeeper speeds up)
##   fortress_columns  boss: columns of breakable blocks in front of its goal;
##                you only score through a hole (The Fortress)
##   hive_*       boss: drifting drone mini-paddles in its half, how many and
##                how fast (The Hive)
##   vortex_*     boss: spinning zones in mid-field that bend passing balls;
##                vortex_drift = they wander, px/s (The Vortex)
##   ai_actives   Actives the AI uses: Dash when it would miss, Pulse Shot /
##                Split Shot right after its own hit (shared cooldown rules)
##   copy_active  also copies your Active (Elite Mirror)
##   phase2_usurp / usurp_at_start  boss: takes your Active for the rest of
##                the match (Pulse Shot if you have none) (The Usurper)
##   hydra_*      boss: its paddle is hydra_start + your points pieces, each
##                hydra_height tall; they move as one until phase 2 (The Hydra)
##   tier_min     plays at least this tier (Elite Champion: Master)
##   champion_pulse_after / phase2_shield  boss: adds Pulse Shot after this
##                many of your points; gets Shield Walls in phase 2 (The Champion)
##   collector    boss: twists borrowed each serve from opponents you beat
##                this run (COLLECTOR_TWISTS) (The Collector)
##   eclipse_*    boss: dark field; its paddle only shows with a ball within
##                eclipse_light px; never in phase 2 (The Eclipse)
##   tempo_*, beat  boss: balls move at tempo_slow / tempo_fast x speed,
##                switching every `beat` s; beat_sync = its returns start a
##                fast beat (The Conductor)
##   elite        the Elite version: its twist text (added to the base one;
##                a boss's replaces it), fields that override the
##                base ones, `upgrades` added on top, and `picks`, the upgrades
##                it gains on later floors (1 on floors 5-6, 2 on 7-8, +1 at
##                heat 4+; padded from GAMBLER_POOL when the list runs out)

const ALL := {
	"wall": {
		name = "The Wall", hint = "Big. Slow. Stubborn.", band = "A", twist = "Tall paddle, slow movement",
		speed = 250.0, height = 1.6, aim_error = 30.0, misread = 0.0,
		elite = {twist = "Shield Wall blocks your first goal", upgrades = {shield_wall = 1},
				picks = ["heavy_hit"]},
	},
	"sniper": {
		name = "The Sniper", hint = "Never misses the corner.", band = "A", twist = "Aims returns at the corners, hits hard",
		speed = 340.0, height = 1.0, aim_error = 30.0, misread = 0.0, aim_corners = true,
		upgrades = {heavy_hit = 3},
		elite = {twist = "its corner shots curve", upgrades = {curveball = 2}, picks = ["heavy_hit"]},
	},
	"spinner": {
		name = "The Spinner", hint = "Nothing it hits flies straight.", band = "A", twist = "Every return it hits curves away from you",
		speed = 330.0, height = 1.0, aim_error = 30.0, misread = 0.0, spin_returns = 2.0,
		elite = {twist = "spins harder", spin_returns = 3.0, picks = ["ricochet"]},
	},
	"changeup": {
		name = "The Changeup", hint = "Fast, slow, fast…", band = "A", twist = "Alternates slow and fast returns",
		speed = 330.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		changeup_slow = 0.7, changeup_fast = 1.35,
		elite = {twist = "fast and slow at random", changeup_random = 0.33, picks = ["heavy_hit"]},
	},
	"leech": {
		name = "The Leech", hint = "Sticky fingers.", band = "A", twist = "Steals a coin each time it scores, and grows",
		speed = 340.0, height = 1.0, aim_error = 30.0, misread = 0.0, steal = 1,
		elite = {twist = "steals 2 coins", steal = 2, picks = ["shield_wall"]},
	},
	"pendulum": {
		name = "The Pendulum", hint = "Never stands still.", band = "A", twist = "Never stops moving; slow to turn around",
		speed = 420.0, height = 1.0, aim_error = 30.0, misread = 0.0, pendulum = true,
		elite = {twist = "a second paddle sweeps the other way", shadow = 0.5, picks = ["quick_feet"]},
	},
	"bounty": {
		name = "The Bounty", hint = "Worth a fortune. Hits like it.", band = "A", twist = "Plays a tier above the run; pays double coins",
		speed = 360.0, height = 1.0, aim_error = 30.0, misread = 0.0, tier_bonus = 1, coin_mult = 2,
		elite = {twist = "two tiers above, triple coins", tier_bonus = 2, coin_mult = 3},
	},
	"twins": {
		name = "The Twins", hint = "Two of them. Half the size.", band = "B", twist = "Two small paddles",
		speed = 330.0, height = 0.6, aim_error = 30.0, misread = 0.0, twins = true,
		elite = {twist = "three paddles", twin_count = 3, picks = ["long_paddle"]},
	},
	"blinker": {
		name = "The Blinker", hint = "Never where you left it.", band = "B", twist = "Teleports in short hops instead of sliding",
		speed = 330.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		blink_interval = 0.35, blink_px = 120.0,
		elite = {twist = "hops more often, and farther", blink_interval = 0.25, blink_px = 160.0,
				picks = ["heavy_hit"]},
	},
	"tide": {
		name = "The Tide", hint = "Everything falls.", band = "B", twist = "Gravity pulls the ball to one wall, flipping each serve",
		speed = 340.0, height = 1.0, aim_error = 30.0, misread = 0.0, tide = 250.0,
		elite = {twist = "stronger, flips on every hit", tide = 320.0, tide_flip_on_hit = true,
				picks = ["ricochet"]},
	},
	"shrinker": {
		name = "The Shrinker", hint = "The longer it lasts, the less of you there is.", band = "B", twist = "Each of its hits shrinks your paddle until the point ends",
		speed = 340.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		shrink_per_hit = 0.12, shrink_min = 0.5,
		elite = {twist = "shrinks you faster", shrink_per_hit = 0.18, shrink_min = 0.4, picks = ["magnet"]},
	},
	"lobber": {
		name = "The Lobber", hint = "Slow… then not.", band = "B", twist = "Its returns start slow, then speed up past mid-field",
		speed = 340.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		lob_start = 0.6, lob_end = 1.5, lob_ramp = 0.3,
		elite = {twist = "its lobs curve too", spin_returns = 1.0, picks = ["curveball"]},
	},
	"bruiser": {
		name = "The Bruiser", hint = "Every hit hurts.", band = "B", twist = "Hits hard; returning its shots slows your paddle",
		speed = 340.0, height = 1.0, aim_error = 30.0, misread = 0.0, upgrades = {heavy_hit = 2},
		bruise_slow = 0.3, bruise_time = 0.5,
		elite = {twist = "slows you more, for longer", bruise_slow = 0.45, bruise_time = 0.7,
				picks = ["heavy_hit"]},
	},
	"gambler": {
		name = "The Gambler", hint = "Feeling lucky?", band = "C", twist = "Random upgrade swapped in each point",
		speed = 360.0, height = 1.0, aim_error = 35.0, misread = 0.0, gambler = true,
		elite = {twist = "two random upgrades at once", gamble_count = 2,
				picks = ["quick_feet", "heavy_hit"]},
	},
	"mirror": {
		name = "The Mirror", hint = "Looks familiar.", band = "C", twist = "Copies your current upgrades",
		speed = 380.0, height = 1.0, aim_error = 30.0, misread = 0.0, mirror = true,
		elite = {twist = "also copies your Active", copy_active = true, picks = ["shield_wall", "heavy_hit"]},
	},
	"phantom": {
		name = "The Phantom", hint = "Where did it go?", band = "C", twist = "Its paddle fades out while the ball is on your half",
		speed = 360.0, height = 1.0, aim_error = 30.0, misread = 0.0, phantom_reveal = 0.5,
		elite = {twist = "only shows when the ball nears its goal", phantom_reveal = 0.75,
				picks = ["heavy_hit", "magnet"]},
	},
	"saboteur": {
		name = "The Saboteur", hint = "Something's broken.", band = "C", twist = "Switches off one of your upgrades each point",
		speed = 360.0, height = 1.0, aim_error = 30.0, misread = 0.0, sabotage = 1,
		elite = {twist = "two at a time", sabotage = 2, picks = ["quick_feet", "heavy_hit"]},
	},
	"jammer": {
		name = "The Jammer", hint = "Static on the line.", band = "C", twist = "Your Active recharges at half speed; its hits add to the wait",
		speed = 360.0, height = 1.0, aim_error = 30.0, misread = 0.0, jam_rate = 0.5, jam_add = 0.5,
		elite = {twist = "jams harder", jam_rate = 0.25, jam_add = 1.0, picks = ["heavy_hit", "curveball"]},
	},
	"repeller": {
		name = "The Repeller", hint = "Your paddle doesn't want it.", band = "C", twist = "Near your paddle, the ball is pushed from its centre to its tips",
		speed = 360.0, height = 1.0, aim_error = 30.0, misread = 0.0, repel = 400.0, repel_range = 200.0,
		elite = {twist = "pushes harder", repel = 600.0, picks = ["ricochet", "heavy_hit"]},
	},
	"squeeze": {
		name = "The Squeeze", hint = "Running out of room.", band = "C", twist = "Top and bottom walls close in on every hit",
		speed = 350.0, height = 1.0, aim_error = 30.0, misread = 0.0, squeeze_px = 12.0,
		elite = {twist = "closes in faster", squeeze_px = 18.0, picks = ["ricochet", "quick_feet"]},
	},
	# --- Bosses ---
	"champion": {
		name = "The Champion", hint = "Everything you can do.", boss = true, batch = 4,
		twist = "Plays like you: Heavy Hit x2 and Dash; learns more as you score",
		speed = 420.0, height = 1.0, aim_error = 30.0, misread = 0.0, upgrades = {heavy_hit = 2},
		ai_actives = ["dash"], champion_pulse_after = 1, phase2_shield = 1,
		phase2_text = "It raises a Shield Wall!",
		elite = {twist = "Plays at Master level, with a Shield Wall from the start", tier_min = 5,
				upgrades = {shield_wall = 1}},
	},
	"collector": {
		name = "The Collector", hint = "It remembers everyone you beat.", boss = true, batch = 4,
		twist = "Borrows a twist from an opponent you've beaten, a new one each serve",
		speed = 380.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		collector = 1, phase2_collector = 2, phase2_text = "Two twists at once!",
		elite = {twist = "Borrows two twists each serve; three when cornered", collector = 2,
				phase2_collector = 3, phase2_text = "Three twists at once!"},
	},
	"eclipse": {
		name = "The Eclipse", hint = "Lights out.", boss = true, batch = 4,
		twist = "The field goes dark; its paddle only shows when the ball is near it",
		speed = 380.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		eclipse_light = 300.0, phase2_eclipse_dark = true, phase2_text = "Total darkness!",
		elite = {twist = "Even the field lines go dark", eclipse_lines = true},
	},
	"vortex": {
		name = "The Vortex", hint = "Mind the drain.", boss = true, batch = 3,
		twist = "A spinning vortex in mid-field bends any ball passing through",
		speed = 380.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		vortex_count = 1, phase2_vortex_count = 2, phase2_text = "A second vortex, spinning the other way!",
		elite = {twist = "Drifting vortices; three when cornered", vortex_drift = 30.0, phase2_vortex_count = 3,
				phase2_text = "Three vortices!"},
	},
	"usurper": {
		name = "The Usurper", hint = "What's yours is mine.", boss = true, batch = 3,
		twist = "Dashes to reach balls it would otherwise miss",
		speed = 380.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		ai_actives = ["dash"], phase2_usurp = true, phase2_text = "It steals your Active!",
		elite = {twist = "Steals your Active from the start", usurp_at_start = true,
				phase2_ai_cooldown_mult = 0.5, phase2_text = "It uses your Active twice as often!"},
	},
	"hydra": {
		name = "The Hydra", hint = "Cut it, and it grows.", boss = true, batch = 3,
		twist = "Every point you score splits its paddle into one more piece",
		speed = 360.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		hydra_start = 1, hydra_height = 0.7, phase2_text = "The pieces break formation!",
		elite = {twist = "Starts split in two; bigger pieces", hydra_start = 2, hydra_height = 0.8},
	},
	"conductor": {
		name = "The Conductor", hint = "Keep the beat.", boss = true, batch = 2,
		twist = "The ball's speed pulses on a beat: slow, fast, slow…",
		speed = 380.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		tempo_slow = 0.75, tempo_fast = 1.3, beat = 2.0, phase2_beat = 1.0,
		phase2_text = "The tempo doubles!",
		elite = {twist = "Wilder tempo, and it hits on the fast beat", tempo_slow = 0.6, tempo_fast = 1.5,
				beat_sync = true},
	},
	"gatekeeper": {
		name = "The Gatekeeper", hint = "Every goal makes it bigger.", boss = true, batch = 1, twist = "Grows each time you score",
		speed = 360.0, height = 1.0, aim_error = 40.0, misread = 0.0, grow_on_score = 0.5,
		phase2_speed_mult = 1.2, phase2_text = "It stops growing — and speeds up!",
		elite = {twist = "Grows faster each time you score; has Shield Wall", grow_on_score = 0.7, upgrades = {shield_wall = 1}},
	},
	"fortress": {
		name = "The Fortress", hint = "Break in.", boss = true, batch = 1,
		twist = "Blocks guard its goal: break through them to score",
		speed = 300.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		fortress_columns = 1, phase2_fortress_regrow = true, phase2_text = "The blocks grow back!",
		elite = {twist = "Two layers of blocks guard its goal", fortress_columns = 2},
	},
	"hive": {
		name = "The Hive", hint = "Never alone.", boss = true, batch = 1,
		twist = "Drone paddles drift around its half; their backs knock the ball away",
		speed = 320.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		hive_drones = 3, hive_speed = 80.0, phase2_hive_drones = 5, phase2_hive_speed = 140.0,
		phase2_text = "The swarm grows!",
		elite = {twist = "Starts with 5 drones; 7 when cornered", hive_drones = 5, phase2_hive_drones = 7},
	},
	"juggler": {
		name = "The Juggler", hint = "Watch both.", boss = true, batch = 2, twist = "Plays with 2 balls from the first serve",
		speed = 380.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		serve_balls = 2, phase2_serve_balls = 3, phase2_text = "Three balls!",
		elite = {twist = "Plays with 3 balls from the first serve", serve_balls = 3, phase2_serve_balls = 4, phase2_text = "Four balls!"},
	},
	"architect": {
		name = "The Architect", hint = "It builds while you play.", boss = true, batch = 2, twist = "Builds walls in mid-field; they break after 3 hits",
		speed = 380.0, height = 1.0, aim_error = 30.0, misread = 0.0,
		walls_start = 1, walls_max = 2, phase2_walls_max = 3, phase2_text = "More walls!",
		elite = {twist = "Builds up to 3 walls in mid-field; they break after 5 hits", wall_hp = 5, walls_max = 3, phase2_walls_max = 4},
	},
}

const FINAL_FLOOR := 8
## Map stops on every floor (DESIGN.md "Run structure"). The fork offers a
## shop or an Elite fight.
const STOPS := ["match", "match", "fork", "match", "shop", "boss"]
const BOSS_STEP := 5
const SHOP_PICK_CHANCE := 0.02     # chance a match stop offers a shop in place of an opponent
const FORK_ELITE_COINS := 3        # bonus coins for beating the fork's Elite (on top of the Rare-or-better pick)

## Bands drawn on each floor; floors 5-8 repeat 1-4 with Elite versions.
const FLOOR_BANDS := {1: ["A"], 2: ["A", "B"], 3: ["B", "C"], 4: ["C"]}
const ELITE_FROM_FLOOR := 5
const COLOR_ELITE := Color(1.0, 0.45, 0.15)     # Elite opponents: orange-red (base: magenta)

# Later floors draw tougher opponents (DESIGN.md "Difficulty ramp for 8
# floors"): per floor past the first, AI paddles get faster and aim better.
const FLOOR_SPEED_BONUS := 0.04    # +4% paddle speed per floor
const FLOOR_AIM_BONUS := 0.06      # -6% aim error per floor

# AI difficulty tiers (DESIGN.md "Heat 0-5"). Every opponent's own numbers
# are for Advanced; a tier scales its paddle speed and aim error and can add
# a chance to misread the ball. A run's heat picks the tiers: heat 0 is
# Rookie and heat 1 Intermediate all run; from heat 2, floors 1-4 play the
# tier below the heat and floors 5-8 the tier equal to it. Grandmaster and
# Legend are only reached through tier_bonus (The Bounty, not built yet).
const TIERS := [
	{name = "Rookie", speed_mult = 0.85, aim_mult = 1.5, misread = 0.25},
	{name = "Intermediate", speed_mult = 0.92, aim_mult = 1.25, misread = 0.12},
	{name = "Advanced", speed_mult = 1.0, aim_mult = 1.0, misread = 0.0},
	{name = "Expert", speed_mult = 1.08, aim_mult = 0.8, misread = 0.0},
	{name = "Pro", speed_mult = 1.16, aim_mult = 0.6, misread = 0.0},
	{name = "Master", speed_mult = 1.25, aim_mult = 0.4, misread = 0.0},
	{name = "Grandmaster", speed_mult = 1.35, aim_mult = 0.25, misread = 0.0},
	{name = "Legend", speed_mult = 1.45, aim_mult = 0.15, misread = 0.0},
]
const MAX_HEAT := 5
const HEAT_TIER_MAX := 5           # heat alone never goes past Master

# The Leech: paddle growth per coin stolen this match, and its cap.
const LEECH_GROWTH := 0.1
const LEECH_GROWTH_MAX := 0.5
# The Pendulum: slowest it ever moves (fraction of its top speed), and how
# long a full reversal takes.
const PENDULUM_MIN_FRAC := 0.4
const PENDULUM_REVERSE_TIME := 0.3

const FORTRESS_BLOCKS := 8          # blocks per column, top to bottom
const FORTRESS_X := [1116.0, 1130.0] # left edge of each column (the first one is met first)
const FORTRESS_BLOCK_W := 10.0
const HIVE_DRONE_H := 30.0
const HIVE_BOX := Rect2(640, 40, 380, 568)   # where drones drift (its half, clear of the serve and its paddle)
const VORTEX_RADIUS := 140.0
const VORTEX_TURN := 2.4           # rad/s a ball's path turns at a vortex's centre (less toward its edge)
const VORTEX_BOX := Rect2(420, 150, 312, 348)   # where drifting vortex centres wander
const AI_DASH_LOOKAHEAD := 0.5
const HYDRA_SPACING := 1.6         # The Hydra's pieces sit this many piece-heights apart (gaps between)     # the AI only Dashes for a ball this close (seconds away)
## The Collector's pool (DESIGN.md "The Collector's own pool"): the fields it
## borrows from each opponent's definition, and how the banner names them.
## Never Twins, Mirror, Gambler, Bounty or Leech.
const COLLECTOR_TWISTS := {
	"wall": {keys = ["height"], label = "tall paddle"},
	"sniper": {keys = ["aim_corners"], label = "corner shots"},
	"spinner": {keys = ["spin_returns"], label = "curving returns"},
	"changeup": {keys = ["changeup_slow", "changeup_fast"], label = "slow-fast returns"},
	"pendulum": {keys = ["pendulum"], label = "never stops", movement = true},
	"blinker": {keys = ["blink_interval", "blink_px"], label = "teleport hops", movement = true},
	"tide": {keys = ["tide"], label = "gravity"},
	"shrinker": {keys = ["shrink_per_hit", "shrink_min"], label = "shrinking you"},
	"lobber": {keys = ["lob_start", "lob_end", "lob_ramp"], label = "lobs"},
	"bruiser": {keys = ["bruise_slow", "bruise_time"], label = "bruising hits"},
	"phantom": {keys = ["phantom_reveal"], label = "fading paddle"},
	"saboteur": {keys = ["sabotage"], label = "switching off an upgrade"},
	"jammer": {keys = ["jam_rate", "jam_add"], label = "jamming your Active"},
	"repeller": {keys = ["repel", "repel_range"], label = "pushing off your paddle"},
	"squeeze": {keys = ["squeeze_px"], label = "closing walls"},
}
const PHANTOM_FADE := 0.2         # The Phantom fades out / in over this long
const SQUEEZE_MAX := 162.0         # The Squeeze: each wall moves in at most this far (half the height in all)
const SABOTAGE_SKIP := ["second_wind"]   # The Saboteur never switches these off
const BLINK_TELL := 0.1            # The Blinker flickers this long before each hop

const MISREAD_MIN := 90.0          # a misread aims this far off the ball, or more
const MISREAD_MAX := 150.0

# The Gambler draws from upgrades that work for the AI and keep the ball
# visible (no Ghost Ball), and that change play (no coins, no rule-benders).
# Elite picks are padded from here too.
const GAMBLER_POOL := ["long_paddle", "quick_feet", "heavy_hit", "curveball",
		"ricochet", "magnet", "shield_wall", "twin_paddle",
		"wide_angle", "sweet_spot", "drag", "jinx"]
# The Mirror copies everything you own except these (they do nothing for it,
# or would hide the ball from you).
const MIRROR_SKIP := ["lucky_coin", "second_wind", "ghost_ball",
		"rally_pay", "interest", "bargain", "bounty_hunter", "decoy"]


## Difficulty tier (index into TIERS) for a run at `heat` on `floor_number`.
static func tier_for(heat: int, floor_number: int) -> int:
	if heat <= 1:
		return maxi(heat, 0)
	return heat - 1 if floor_number < ELITE_FROM_FLOOR else mini(heat, HEAT_TIER_MAX)


## Floors 5-8 play Elite versions.
static func elite_floor(floor_number: int) -> bool:
	return floor_number >= ELITE_FROM_FLOOR


## Bands drawn on a floor.
static func bands_for(floor_number: int) -> Array:
	return FLOOR_BANDS[(floor_number - 1) % 4 + 1]


## Which run-wide "used" entry an opponent takes: Elite versions count apart
## from their base version.
static func key_of(id: String, elite: bool) -> String:
	return "elite:" + id if elite else id


## Upgrades an Elite gains: 1 on floors up to 6 (the fork's Elite on floors
## 1-4 too), 2 on floors 7-8, +1 at heat 4+, +1 for the fork's "Elite+" on
## floors 5-8.
static func elite_pick_count(floor_number: int, heat: int, plus: bool) -> int:
	var n := 1 if floor_number <= 6 else 2
	if heat >= 4:
		n += 1
	if plus:
		n += 1
	return n


## One opponent for a match: a copy of its definition, scaled for the floor
## it's met on and the run's heat (difficulty tier), with its `id`, `key`
## and `tier` (name) filled in. `extra` is "" (base), "elite", or
## "elite_plus" (the fork's Elite on floors 5-8: one more upgrade).
static func make(id: String, extra := "", floor_number := 1, heat := 0) -> Dictionary:
	var o: Dictionary = ALL[id].duplicate(true)
	o.id = id
	var elite := extra != "" and o.has("elite")
	if elite:
		_apply_elite(o, floor_number, heat, extra == "elite_plus")
	o.erase("elite")
	o.key = key_of(id, elite)
	o.extra = extra if elite else ""
	var tier_index := mini(tier_for(heat, floor_number) + int(o.get("tier_bonus", 0)), TIERS.size() - 1)
	tier_index = maxi(tier_index, int(o.get("tier_min", 0)))
	var tier: Dictionary = TIERS[tier_index]
	o.tier = tier.name
	var floors_up := maxi(0, floor_number - 1)
	var speed_factor: float = (1.0 + FLOOR_SPEED_BONUS * floors_up) * tier.speed_mult
	o.speed = o.speed * speed_factor
	if o.has("blink_px"):
		o.blink_px = o.blink_px * speed_factor     # The Blinker's hops scale like speed
	o.aim_error = o.aim_error * maxf(0.2, 1.0 - FLOOR_AIM_BONUS * floors_up) * tier.aim_mult
	o.misread = maxf(o.get("misread", 0.0), tier.misread)
	return o


## Turns a copied definition into its Elite version (in place).
static func _apply_elite(o: Dictionary, floor_number: int, heat: int, plus: bool) -> void:
	var e: Dictionary = o.elite
	o.name = o.name.replace("The ", "Elite ")
	o.color = COLOR_ELITE
	# Bosses get a whole new twist line; others add theirs to the base one.
	o.twist = e.twist if o.get("boss", false) else "%s + %s" % [o.twist, e.twist]
	var ups: Dictionary = o.get("upgrades", {}).duplicate()
	for id in e.get("upgrades", {}):
		ups[id] = ups.get(id, 0) + e.upgrades[id]
	if not o.get("boss", false):
		# Its listed picks first, padded with random AI-safe upgrades.
		var picks: Array = e.get("picks", []).duplicate()
		var n := elite_pick_count(floor_number, heat, plus)
		while picks.size() < n:
			picks.append(GAMBLER_POOL.pick_random())
		for id in picks.slice(0, n):
			ups[id] = ups.get(id, 0) + 1
	if not ups.is_empty():
		o.upgrades = ups
	for k in e:
		if k not in ["twist", "upgrades", "picks"]:
			o[k] = e[k]
	o.elite_text = e.twist


## Up to `count` different regular opponents for `floor_number`, ready to
## play, never one whose key is in `used` (Elite on floors 5-8, or when
## `elite` is set: the fork). Draws from the floor's bands; if those run
## short, from any band; only if nothing is left at all, from opponents
## already fought, longest ago first (the bank isn't fully built yet).
static func roll_choices(floor_number: int, count: int, heat: int, used: Array,
		elite := false, plus := false) -> Array:
	elite = elite or elite_floor(floor_number)
	var extra := ("elite_plus" if plus else "elite") if elite else ""
	var regular := ALL.keys().filter(func(id): return not ALL[id].get("boss", false))
	var fresh := regular.filter(func(id): return not used.has(key_of(id, elite)))
	var bands := bands_for(floor_number)
	var in_band := fresh.filter(func(id): return ALL[id].band in bands)
	var off_band := fresh.filter(func(id): return not (ALL[id].band in bands))
	in_band.shuffle()
	off_band.shuffle()
	var pool := in_band + off_band
	if pool.is_empty():
		pool = _oldest_first(regular.map(func(id): return key_of(id, elite)), used) \
				.map(func(key): return key.trim_prefix("elite:"))
	var picks := []
	for id in pool.slice(0, mini(count, pool.size())):
		picks.append(make(id, extra, floor_number, heat))
	return picks


## The boss for a floor: drawn from its batch's pool, never one already in
## `used_bosses`; if the pool is empty, any unused boss, then the one met
## longest ago (only 3 bosses are built so far).
static func pick_boss(floor_number: int, used_bosses: Array) -> String:
	var batch := ceili(floor_number / 2.0)
	var bosses := ALL.keys().filter(func(id): return ALL[id].get("boss", false))
	var fresh := bosses.filter(func(id): return not used_bosses.has(id))
	for pool in [fresh.filter(func(id): return ALL[id].batch == batch), fresh]:
		if not pool.is_empty():
			return pool.pick_random()
	return _oldest_first(bosses, used_bosses)[0]


## `keys` shuffled, then ordered by when each last appears in `used`
## (never used first, then longest ago).
static func _oldest_first(keys: Array, used: Array) -> Array:
	var out := keys.duplicate()
	out.shuffle()
	out.sort_custom(func(a, b): return used.rfind(a) < used.rfind(b))
	return out


## Elite bosses: floors 5-8 from heat 4, every floor at heat 5.
static func boss_is_elite(floor_number: int, heat: int) -> bool:
	return heat >= 5 or (heat >= 4 and elite_floor(floor_number))


static func make_boss(id: String, floor_number: int, heat: int) -> Dictionary:
	return make(id, "elite" if boss_is_elite(floor_number, heat) else "", floor_number, heat)


## The Collector's twists for this serve: `count` of them, from opponents
## you've beaten this run (`used` keys, Elite or not) where it can, filled
## in at random from its pool; at most one movement twist.
static func collector_pick(used: Array, count: int) -> Array:
	var beaten := []
	for key in used:
		var id: String = key.trim_prefix("elite:")
		if COLLECTOR_TWISTS.has(id) and not beaten.has(id):
			beaten.append(id)
	beaten.shuffle()
	var rest := COLLECTOR_TWISTS.keys().filter(func(id): return not beaten.has(id))
	rest.shuffle()
	var picks := []
	var moving := false
	for id in beaten + rest:
		if picks.size() >= count:
			break
		if COLLECTOR_TWISTS[id].get("movement", false):
			if moving:
				continue
			moving = true
		picks.append(id)
	return picks


static func is_boss(id: String) -> bool:
	return ALL[id].get("boss", false)
