extends RefCounted
## One ball in play. Several can exist at once (Split Shot, later The Juggler).

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var spin := 0.0                    # Curveball side spin: how fast the path turns, rad/s (+ = clockwise on screen)
var spin_angle := 0.0              # visual only: rotation of the stripe drawn on a spinning ball
var last_hitter := -1              # side that last hit it: 0 player, 1 AI, -1 serve
var bounces := 0                   # Split Shot: walls + paddles since serve / last split
var ghost_armed := false           # Ghost Ball: goes invisible to the AI at mid-field
var ghost_timer := 0.0             # > 0 while invisible to the AI
var passing: Array = []            # Twin paddles it is passing through from behind
var trail: Array[Vector2] = []
var squash_timer := 0.0
var squash_scale := Vector2.ONE


func _init(at := Vector2.ZERO) -> void:
	pos = at


## A copy flying in the same state (for Split Shot). Trail starts fresh.
func clone() -> RefCounted:
	var b: RefCounted = (get_script() as GDScript).new(pos)
	b.vel = vel
	b.spin = spin
	b.last_hitter = last_hitter
	b.ghost_armed = ghost_armed
	b.ghost_timer = ghost_timer
	b.passing = passing.duplicate()
	return b
