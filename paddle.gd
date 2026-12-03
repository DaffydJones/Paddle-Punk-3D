extends RefCounted
## One paddle. Each side has a main paddle; Twin Paddle adds a small second
## one in mid-field (later: The Twins). Only main paddles do side hits.

var side := 0                      # 0 = player (left, returns go right), 1 = AI
var x := 0.0                       # left edge
var y := 0.0                       # centre
var prev_pos := Vector2(NAN, NAN)  # (x, y) at the start of this physics step; NAN = not moved yet
var vel := 0.0                     # px/s this frame, + = down
var size := Vector2(16, 100)
var is_main := true
var flash := 0.0                   # hit flash timer
var min_y := 0.0                   # the paddle stays between these (The Twins
var max_y := 648.0                 # each guard one half of the goal)
var drone := false                 # The Hive: a drifting mini-paddle; its back knocks the ball away
var drift := Vector2.ZERO          # …its drift velocity, px/s
var afterimage := false            # Afterimage: a fading copy of a main paddle; returns one ball
var life := 0.0                    # …seconds left before it fades


func _init(p_side: int, p_x: float, p_is_main := true) -> void:
	side = p_side
	x = p_x
	is_main = p_is_main


func rect() -> Rect2:
	return Rect2(Vector2(x, y - size.y / 2.0), size)


## The face the ball bounces off (the side facing the opponent).
func face_x() -> float:
	return x + size.x if side == 0 else x


## Direction this paddle sends the ball: +1 = right, -1 = left.
func dir() -> int:
	return 1 if side == 0 else -1
