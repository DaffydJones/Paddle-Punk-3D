extends RefCounted
## Opponent paddle marks (DESIGN.md "Hook pass"): drawn on the AI paddle in a
## match (main.gd) and on the compendium's opponent cards.

const BG := Color(0.02, 0.01, 0.05)   # main.gd COLOR_BG: marks are cut into the paddle in it


## Each opponent's paddle carries its own mark, so players learn who is who
## by sight (names-only info shows no twists). Marks are cut into the paddle
## in the background colour, or drawn in white; bosses also wear spikes on
## their back edge. `alpha` follows the paddle (The Phantom fades).
static func draw(ci: CanvasItem, r: Rect2, id: String, alpha: float, boss: bool, clock: float) -> void:
	if r.size.x < 6.0 or r.size.y < 20.0:
		return
	var cut := Color(BG, 0.9 * alpha)
	var lit := Color(1, 1, 1, 0.85 * alpha)
	var l := r.position.x                  # face side (the AI plays on the right)
	var rt := r.end.x
	var cx := r.get_center().x
	var cy := r.get_center().y
	var top := r.position.y
	var h := r.size.y
	var w := r.size.x
	match id:
		"wall":                            # bricks
			var y := top + 12.0
			while y < r.end.y - 4.0:
				ci.draw_line(Vector2(l, y), Vector2(rt, y), cut, 2.0)
				y += 12.0
		"sniper":                          # a scope
			ci.draw_arc(Vector2(cx, cy), w * 0.55, 0.0, TAU, 16, lit, 1.5)
			ci.draw_line(Vector2(cx, cy - w * 0.9), Vector2(cx, cy + w * 0.9), lit, 1.0)
		"spinner":                         # spiral stripes
			var y2 := top - w
			while y2 < r.end.y:
				ci.draw_line(Vector2(l, maxf(y2 + w, top)), Vector2(rt, maxf(y2, top)), cut, 2.0)
				y2 += 10.0
		"changeup":                        # half bright, half dark
			ci.draw_rect(Rect2(l + 2.0, cy, w - 4.0, h / 2.0 - 3.0), cut)
		"leech":                           # teeth on its face
			for i in 6:
				var ty := top + h * (i + 0.5) / 6.0
				ci.draw_colored_polygon(PackedVector2Array([Vector2(l, ty - 4.0), Vector2(l + 5.0, ty), Vector2(l, ty + 4.0)]), cut)
		"pendulum":                        # a swinging weight
			ci.draw_circle(Vector2(cx, cy + sin(clock * 3.0) * (h * 0.38)), w * 0.32, cut)
		"bounty":                          # a gold diamond
			var d := w * 0.45
			ci.draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - d * 1.6), Vector2(cx + d, cy),
					Vector2(cx, cy + d * 1.6), Vector2(cx - d, cy)]), Color(1.0, 0.85, 0.3, alpha))
		"twins":                           # twin cores
			ci.draw_line(Vector2(l + w * 0.3, top + 4.0), Vector2(l + w * 0.3, r.end.y - 4.0), cut, 2.0)
			ci.draw_line(Vector2(l + w * 0.7, top + 4.0), Vector2(l + w * 0.7, r.end.y - 4.0), cut, 2.0)
		"blinker":                         # dashed
			var y3 := top + 8.0
			while y3 < r.end.y - 8.0:
				ci.draw_rect(Rect2(l, y3, w, 4.0), cut)
				y3 += 16.0
		"tide":                            # a wave
			var pts := PackedVector2Array()
			for i in 13:
				var t := float(i) / 12.0
				pts.append(Vector2(cx + sin(t * TAU * 2.0 + clock * 2.0) * w * 0.3, top + 3.0 + t * (h - 6.0)))
			ci.draw_polyline(pts, cut, 2.0)
		"shrinker":                        # arrows pointing in
			for sgn in [-1.0, 1.0]:
				var ay: float = cy + sgn * h * 0.3
				ci.draw_colored_polygon(PackedVector2Array([Vector2(l + 2.0, ay), Vector2(rt - 2.0, ay),
						Vector2(cx, ay - sgn * w * 0.6)]), cut)
		"lobber":                          # a column of dots
			for i in 5:
				ci.draw_circle(Vector2(cx, top + h * (i + 0.5) / 5.0), w * 0.18, cut)
		"bruiser":                         # knuckles on its back
			for i in 4:
				ci.draw_rect(Rect2(rt - 5.0, top + h * (i * 2 + 1) / 8.0 - 3.0, 5.0, 6.0), cut)
		"gambler":                         # dice pips
			for p in [Vector2(-0.25, -0.12), Vector2(0.25, -0.04), Vector2(-0.25, 0.04), Vector2(0.25, 0.12)]:
				ci.draw_circle(Vector2(cx + p.x * w * 1.4, cy + p.y * h), w * 0.14, cut)
		"mirror":                          # a bright mirrored face
			ci.draw_line(Vector2(l + 1.5, top + 2.0), Vector2(l + 1.5, r.end.y - 2.0), lit, 2.0)
			ci.draw_line(Vector2(rt - 1.5, top + 2.0), Vector2(rt - 1.5, r.end.y - 2.0), lit, 2.0)
		"phantom":                         # hollow
			ci.draw_rect(r.grow(-3.0), cut)
		"saboteur":                        # crosses
			for i in 3:
				var sy := top + h * (i + 0.5) / 3.0
				var k := w * 0.35
				ci.draw_line(Vector2(cx - k, sy - k), Vector2(cx + k, sy + k), cut, 2.0)
				ci.draw_line(Vector2(cx - k, sy + k), Vector2(cx + k, sy - k), cut, 2.0)
		"jammer":                          # zigzag
			var zz := PackedVector2Array()
			for i in 9:
				zz.append(Vector2(cx + (w * 0.28 if i % 2 == 0 else -w * 0.28), top + 4.0 + (h - 8.0) * i / 8.0))
			ci.draw_polyline(zz, cut, 2.0)
		"repeller":                        # spikes off its face
			for i in 4:
				var py := top + h * (i + 0.5) / 4.0
				ci.draw_colored_polygon(PackedVector2Array([Vector2(l, py - 5.0), Vector2(l - 6.0, py), Vector2(l, py + 5.0)]),
						Color(1, 1, 1, 0.7 * alpha))
		"squeeze":                         # brackets at both ends
			ci.draw_rect(Rect2(l, top + 6.0, w, 3.0), cut)
			ci.draw_rect(Rect2(l, r.end.y - 9.0, w, 3.0), cut)
			ci.draw_rect(Rect2(cx - 1.0, top + 6.0, 2.0, 10.0), cut)
			ci.draw_rect(Rect2(cx - 1.0, r.end.y - 16.0, 2.0, 10.0), cut)
		# Bosses: their own mark, plus the crown below.
		"champion":                        # a belt buckle
			ci.draw_rect(Rect2(l, cy - 7.0, w, 14.0), Color(1.0, 0.85, 0.3, alpha))
			ci.draw_rect(Rect2(cx - 2.0, cy - 4.0, 4.0, 8.0), cut)
		"collector":                       # coins
			for i in 3:
				ci.draw_arc(Vector2(cx, top + h * (i + 0.5) / 3.0), w * 0.32, 0.0, TAU, 12, Color(1.0, 0.85, 0.3, alpha), 2.0)
		"eclipse":                         # a dark half
			ci.draw_rect(Rect2(cx, top + 2.0, w / 2.0 - 2.0, h - 4.0), cut)
		"vortex":                          # a spiral
			var sp := PackedVector2Array()
			for i in 24:
				var a2 := i * 0.55
				sp.append(Vector2(cx, cy) + Vector2.RIGHT.rotated(a2 + clock * 3.0) * (1.0 + i * 0.28))
			ci.draw_polyline(sp, cut, 1.5)
		"usurper":                         # an arrow stealing back
			ci.draw_colored_polygon(PackedVector2Array([Vector2(l + 2.0, cy), Vector2(rt - 2.0, cy - 8.0), Vector2(rt - 2.0, cy + 8.0)]), cut)
		"hydra":                           # forked heads
			for sgn in [-1.0, 0.0, 1.0]:
				ci.draw_line(Vector2(rt - 3.0, cy), Vector2(l + 2.0, cy + sgn * h * 0.3), cut, 2.0)
		"conductor":                       # staff lines
			for i in 5:
				var cyy := cy - 12.0 + i * 6.0
				ci.draw_line(Vector2(l, cyy), Vector2(rt, cyy), cut, 1.5)
		"gatekeeper":                      # a keyhole
			ci.draw_circle(Vector2(cx, cy - 4.0), w * 0.25, cut)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - 2.0, cy - 2.0), Vector2(cx + 2.0, cy - 2.0),
					Vector2(cx + 4.0, cy + 10.0), Vector2(cx - 4.0, cy + 10.0)]), cut)
		"fortress":                        # battlements on its face
			for i in 5:
				ci.draw_rect(Rect2(l, top + h * (i * 2 + 1) / 10.0 - 4.0, 4.0, 8.0), cut)
		"hive":                            # honeycomb
			for i in 4:
				var hc := Vector2(cx + (w * 0.15 if i % 2 == 0 else -w * 0.15), top + h * (i + 0.5) / 4.0)
				var hex := PackedVector2Array()
				for k in 7:
					hex.append(hc + Vector2.RIGHT.rotated(TAU * k / 6.0) * w * 0.3)
				ci.draw_polyline(hex, cut, 1.5)
		"juggler":                         # two balls
			ci.draw_circle(Vector2(cx, cy - h * 0.18), w * 0.28, Color(1, 1, 1, 0.85 * alpha))
			ci.draw_circle(Vector2(cx, cy + h * 0.18), w * 0.28, Color(1, 1, 1, 0.85 * alpha))
		"architect":                       # a blueprint grid
			ci.draw_line(Vector2(cx, top + 4.0), Vector2(cx, r.end.y - 4.0), cut, 1.5)
			for i in 4:
				var gy := top + h * (i + 1) / 5.0
				ci.draw_line(Vector2(l + 2.0, gy), Vector2(rt - 2.0, gy), cut, 1.5)
	if boss:                               # a crown of spikes on the back edge
		for i in 5:
			var by := top + h * (i + 0.5) / 5.0
			ci.draw_colored_polygon(PackedVector2Array([Vector2(rt, by - 5.0), Vector2(rt + 7.0, by), Vector2(rt, by + 5.0)]),
					Color(1.0, 0.85, 0.3, 0.8 * alpha))
