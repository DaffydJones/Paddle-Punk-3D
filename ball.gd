extends RefCounted
## One ball in play. Several can exist at once (Split Shot, later The Juggler).

var pos := Vector2.ZERO
var prev_pos := Vector2.ZERO           # pos at the start of this physics step (drawing blends between them)
var vel := Vector2.ZERO
var spin := 0.0                    # Curveball side spin: how fast the path turns, rad/s (+ = clockwise on screen)
var spin_angle := 0.0              # visual only: rotation of the stripe drawn on a spinning ball
var last_hitter := -1              # side that last hit it: 0 player, 1 AI, -1 serve
var ghost_armed := false           # Ghost Ball: goes invisible to the AI at mid-field
var ghost_timer := 0.0             # > 0 while invisible to the AI
var passing: Array = []            # Twin paddles it is passing through from behind
var lob_base := 0.0                # The Lobber: speed its return would have had
var lob_armed := false             # …slowed, waiting to cross mid-field
var lob_t := -1.0                  # …seconds into the speed-up (-1 = not ramping)
var bruising := false              # The Bruiser hit it last: returning it slows you
var decoy_timer := 0.0             # Decoy: > 0 while the opponent chases a fake
var decoy_y0 := 0.0                # …the height it was hit at (the fake mirrors its path)
var late_slow := false             # Knuckleball: this return was an Off-Speed slow one
var banked := false                # Bank Shot: already bent harder off a wall this shot
var late_side := -1                # Late Break: side whose return speeds up at mid-field (-1 = none)
var traced := false                # Tracer: show its path until the first bounce
var history: Array = []            # Rewind: recent {t, pos, vel, spin}; [0] is the newest one at least REWIND_TIME old
var trail: Array[Vector2] = []
var squash_timer := 0.0
var squash_scale := Vector2.ONE


func _init(at := Vector2.ZERO) -> void:
	pos = at
	prev_pos = at


## Where the opponent thinks the ball is while a Decoy is up: the path
## mirrored across the height it was hit at.
func decoy_pos() -> Vector2:
	return Vector2(pos.x, clampf(2.0 * decoy_y0 - pos.y, 7.0, 641.0))


## A copy flying in the same state (for Split Shot). Trail starts fresh.
func clone() -> RefCounted:
	var b: RefCounted = (get_script() as GDScript).new(pos)
	b.vel = vel
	b.spin = spin
	b.last_hitter = last_hitter
	b.ghost_armed = ghost_armed
	b.ghost_timer = ghost_timer
	b.passing = passing.duplicate()
	b.lob_base = lob_base
	b.lob_armed = lob_armed
	b.lob_t = lob_t
	b.bruising = bruising
	b.decoy_timer = decoy_timer
	b.decoy_y0 = decoy_y0
	b.late_side = late_side
	b.traced = traced
	b.history = history.duplicate()
	return b
