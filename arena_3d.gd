extends Node3D
## Paddle Punk 3D: the match seen from behind your paddle, like the itch.io
## cover (tools/blender/paddle_punk_key_art.py, "LANE" camera).
##
## The game itself is unchanged: main.gd still plays in 2D field pixels
## (1152 x 648, you on the left, the opponent on the right). This node only
## presents it:
##   - main's field drawing (floor, lines, effects, sparks, trails) is drawn
##     into a SubViewport and laid on a 3D floor plane;
##   - paddles, walls and blocks stand up from it as glowing 3D slabs whose
##     tops show that same drawing (so marks, curved faces and flashes carry
##     over), and balls are glowing spheres above it;
##   - around it: a grid floor running to the horizon, neon rails, end posts,
##     distant towers and a dusk sky, with bloom.
## 2D field point (x, y) -> 3D: X = (y - 324) * U (screen left/right),
## Z = (576 - x) * U * DEPTH (you near the camera), Y = height.

const U := 0.01                    # 1 field pixel = 1 cm
const DEPTH := 0.72                # the field is shortened in depth, as on the cover, so the far paddle reads
const FIELD := Vector2(1152, 648)
const SS := 2                      # the field drawing renders at 2x for a crisp near end
const PADDLE_H := 30.0             # px tall
const BLOCK_H := 26.0              # Architect walls, Fortress blocks
const BALL_Y := 16.0               # ball centre height, px (it meets the paddle face)
const SHAKE_3D := 0.09             # metres of camera jitter at full shake

# The cover's camera, in this node's axes (Blender LANE: loc (-7.6, 0, 2.7),
# looking at (-1, 0, 0)), raised and pulled in a little so the whole field
# shows in 16:9 with room for the score at the top.
const CAM_POS := Vector3(0.0, 2.7, 7.6)
const CAM_PITCH := -11.0           # degrees: the cover tilts 22° and shifts the lens up; this matches the frame
const CAM_FOV := 60.0              # vertical degrees

const BLOCK_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back;
uniform sampler2D field_tex : source_color, filter_linear;
uniform vec4 tint : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform float energy = 1.4;
uniform vec4 map = vec4(0.01, 0.72, 1152.0, 648.0);
varying vec3 wpos;
varying vec3 lnorm;
varying float hfrac;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lnorm = NORMAL;
	hfrac = VERTEX.y + 0.5;
}
void fragment() {
	vec3 base = mix(tint.rgb, vec3(1.0), 0.6 * flash);
	vec3 col;
	if (lnorm.y > 0.5) {
		// Top: the 2D drawing of this paddle / block, lit.
		vec2 f = vec2(map.z * 0.5 - wpos.z / (map.x * map.y), wpos.x / map.x + map.w * 0.5);
		vec3 t = texture(field_tex, f / map.zw).rgb;
		col = max(t, base * 0.6) * energy;
	} else {
		// Sides: dark chrome with a lit strip along the top edge and a glow at the foot.
		float top = smoothstep(0.72, 0.95, hfrac);
		float foot = 1.0 - smoothstep(0.0, 0.22, hfrac);
		col = base * (0.18 + 0.25 * hfrac + 1.6 * top + 0.7 * foot) * energy;
	}
	ALBEDO = col;
	ALPHA = tint.a;
}
"""

const BALL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always;
uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.55, 1.0);
uniform float energy = 2.2;
uniform float ghost = 0.0;
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 core = mix(vec3(1.0), tint.rgb, smoothstep(0.0, 0.8, rim));
	ALBEDO = core * energy * (1.0 - 0.6 * ghost);
	ALPHA = tint.a * mix(1.0, 0.25 + rim, ghost);
}
"""

const FIELD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D field_tex : source_color, filter_linear;
uniform vec4 map = vec4(0.01, 0.72, 1152.0, 648.0);
uniform float energy = 1.7;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 f = vec2(map.z * 0.5 - wpos.z / (map.x * map.y), wpos.x / map.x + map.w * 0.5);
	ALBEDO = texture(field_tex, f / map.zw).rgb * energy;
}
"""

const GROUND_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec4 line_color : source_color = vec4(0.2, 0.95, 1.0, 1.0);
uniform vec4 base_color : source_color = vec4(0.012, 0.008, 0.03, 1.0);
uniform vec4 haze_color : source_color = vec4(0.2, 0.06, 0.23, 1.0);   // the sky's horizon, so the floor melts into it
uniform vec2 cell = vec2(0.48, 0.3456);   // the field grid (48 px) with the depth squeeze
uniform vec2 offset = vec2(0.0, 0.5);      // lines up with the field's own grid
uniform float energy = 0.9;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = wpos.xz / cell + offset;
	vec2 w = fwidth(g);
	vec2 d = abs(fract(g - 0.5) - 0.5) / max(w, vec2(1e-4));
	float line = 1.0 - min(min(d.x, d.y), 1.0);
	float far = clamp(max(w.x, w.y) * 1.2, 0.0, 1.0);          // thin out where cells get tiny
	float fade = exp(-length(wpos.xz) * 0.045);
	vec3 col = base_color.rgb + line_color.rgb * line * (1.0 - far) * fade * energy;
	ALBEDO = mix(col, haze_color.rgb, smoothstep(15.0, 110.0, length(wpos.xz)));
}
"""

var main: Node                     # main.gd
var viewport: SubViewport          # the field drawing
var field_canvas: Node2D           # main draws the field on this
var camera: Camera3D
var shake_amount := 0.0            # 0..1, set by main (shake²)
var menu_mode := false             # set by main: a menu is up (title, wheel, tree…), so the camera drifts
const MENU_GLIDE := 1.2            # seconds to glide between the menu and match cameras
var _menu_t := 1.0                 # starts on the title
var _time := 0.0

var _block_mat_base: ShaderMaterial
var _ball_mat_base: ShaderMaterial
var _blocks: Array[MeshInstance3D] = []
var _balls: Array[MeshInstance3D] = []
var _n_blocks := 0
var _n_balls := 0
var _trail_mesh: ImmediateMesh   # every ball's streak, rebuilt each frame
var _trails: Array = []            # this frame's trails: [points (field px), radius]
var _rail_mats: Array[StandardMaterial3D] = []
var _ground_mat: ShaderMaterial


func _ready() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(FIELD) * SS
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.disable_3d = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(viewport)
	viewport.canvas_transform = Transform2D().scaled(Vector2(SS, SS))
	var bg := ColorRect.new()          # the field's clear colour
	bg.color = Color(0.02, 0.01, 0.05)
	bg.size = FIELD
	bg.z_index = -10
	viewport.add_child(bg)
	field_canvas = Node2D.new()
	viewport.add_child(field_canvas)

	var tex := viewport.get_texture()
	_build_environment()
	_build_ground()
	_build_field(tex)
	_build_rails()
	_build_towers()

	_block_mat_base = ShaderMaterial.new()
	_block_mat_base.shader = _shader(BLOCK_SHADER)
	_block_mat_base.set_shader_parameter("field_tex", tex)
	_block_mat_base.set_shader_parameter("map", Vector4(U, DEPTH, FIELD.x, FIELD.y))
	_ball_mat_base = ShaderMaterial.new()
	_ball_mat_base.shader = _shader(BALL_SHADER)

	_trail_mesh = ImmediateMesh.new()
	var trail_mi := MeshInstance3D.new()
	trail_mi.mesh = _trail_mesh
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.vertex_color_use_as_albedo = true
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	tm.no_depth_test = false
	tm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	trail_mi.material_override = tm
	trail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail_mi)

	camera = Camera3D.new()
	camera.fov = CAM_FOV
	camera.near = 0.05
	camera.far = 400.0
	add_child(camera)
	camera.position = CAM_POS
	camera.rotation_degrees = Vector3(CAM_PITCH, 0.0, 0.0)
	camera.current = true


func _shader(code: String) -> Shader:
	var s := Shader.new()
	s.code = code
	return s


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.015, 0.008, 0.04)
	sky_mat.sky_horizon_color = Color(0.32, 0.1, 0.36)
	sky_mat.sky_curve = 0.09
	sky_mat.ground_bottom_color = Color(0.01, 0.005, 0.02)
	sky_mat.ground_horizon_color = Color(0.32, 0.1, 0.36)
	sky_mat.sun_angle_max = 0.0
	sky_mat.sky_energy_multiplier = 1.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.1, 0.06, 0.15)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i, 1.0 if i in [1, 2, 3, 4] else 0.0)
	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.07, 0.26)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy)
	return m


func _dark_metal() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.05, 0.07)
	m.metallic = 0.8
	m.roughness = 0.3
	return m


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _build_ground() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	mi.mesh = pm
	_ground_mat = ShaderMaterial.new()
	_ground_mat.shader = _shader(GROUND_SHADER)
	mi.material_override = _ground_mat
	mi.position = Vector3(0, -0.004, -120)
	add_child(mi)


func _build_field(tex: Texture2D) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(FIELD.y * U, FIELD.x * U * DEPTH)
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = _shader(FIELD_SHADER)
	m.set_shader_parameter("field_tex", tex)
	m.set_shader_parameter("map", Vector4(U, DEPTH, FIELD.x, FIELD.y))
	mi.material_override = m
	add_child(mi)


## Neon rails along both long walls (the ones the ball bounces off), dark
## kerbs under them and end posts capped in each side's colour, as on the cover.
func _build_rails() -> void:
	var length := FIELD.x * U * DEPTH + 0.8
	var kerb := _dark_metal()
	for sx in [-1.0, 1.0]:
		var x: float = sx * (FIELD.y / 2.0 + 4.0) * U
		var rail_mat := _emissive(Color(0.2, 0.95, 1.0), 3.0)
		_rail_mats.append(rail_mat)
		_box(Vector3(0.045, 0.045, length), Vector3(x, 0.07, 0), rail_mat)
		_box(Vector3(0.1, 0.04, length), Vector3(x + sx * 0.04, 0.02, 0), kerb)
		for sz in [-1.0, 1.0]:
			var z: float = sz * length / 2.0
			_box(Vector3(0.14, 0.3, 0.14), Vector3(x, 0.15, z), kerb)
			var cap := Color(0.2, 0.95, 1.0) if sz > 0 else Color(1.0, 0.25, 0.75)
			_box(Vector3(0.15, 0.03, 0.15), Vector3(x, 0.315, z), _emissive(cap, 1.6))


## Distant monoliths with neon bands, all round the arena (as on the cover:
## the same seed-free layout rules as paddle_punk_key_art.py's towers).
func _build_towers() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 7
	var body := StandardMaterial3D.new()
	body.albedo_color = Color(0.015, 0.012, 0.025)
	body.metallic = 0.6
	body.roughness = 0.3
	var neon := [Color(0.2, 0.95, 1.0), Color(1.0, 0.25, 0.75), Color(0.65, 0.4, 1.0), Color(0.65, 0.4, 1.0), Color(1.0, 0.45, 0.15)]
	for i in 60:
		var ang := rnd.randf_range(-0.9, 3.3)
		var dist := rnd.randf_range(70.0, 140.0)
		var pos := Vector3(-sin(ang) * dist, 0.0, -cos(ang) * dist)
		var w := rnd.randf_range(2.0, 6.0)
		var h := rnd.randf_range(2.5, 10.0) * dist / 100.0
		var t := Node3D.new()
		t.position = pos
		t.rotation.y = rnd.randf_range(0.0, PI)
		add_child(t)
		var d := w * rnd.randf_range(0.6, 1.4)
		var tower := _box(Vector3(w, h, d), Vector3(0, h / 2.0, 0), body)
		tower.reparent(t, false)
		var c: Color = neon[rnd.randi() % neon.size()]
		var band := _box(Vector3(w * 1.01, 0.18, d * 1.01), Vector3(0, h * rnd.randf_range(0.55, 1.0), 0), _emissive(c, rnd.randf_range(1.0, 1.8)))
		band.reparent(t, false)
		if rnd.randf() < 0.5:
			var v := _box(Vector3(0.14, h * 0.8, 0.14), Vector3(w / 2.0, h * 0.4, d / 2.0), _emissive(c, rnd.randf_range(0.8, 1.4)))
			v.reparent(t, false)


# --- Per frame ----------------------------------------------------------------

## Field pixel -> 3D point at `height` px.
static func to_3d(p: Vector2, height := 0.0) -> Vector3:
	return Vector3((p.y - FIELD.y / 2.0) * U, height * U, (FIELD.x / 2.0 - p.x) * U * DEPTH)


## 3D point on the floor -> field pixel (for mouse / touch steering).
static func to_field(v: Vector3) -> Vector2:
	return Vector2(FIELD.x / 2.0 - v.z / (U * DEPTH), v.x / U + FIELD.y / 2.0)


## Where on the field a screen point is (the floor under the pointer).
func screen_to_field(screen: Vector2) -> Vector2:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	if absf(dir.y) < 1e-4:
		return FIELD / 2.0
	var t := -from.y / dir.y
	return to_field(from + dir * t)


## Mouse / touch steering: the field row under the pointer, read on the
## upright plane through your paddle's line, so the mouse's left / right
## steers the paddle wherever the pointer is on screen.
func pointer_lane(screen: Vector2, field_x: float) -> float:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	var z := (FIELD.x / 2.0 - field_x) * U * DEPTH
	if absf(dir.z) < 1e-4:
		return FIELD.y / 2.0
	var hit := from + dir * ((z - from.z) / dir.z)
	return to_field(hit).y


func begin_frame() -> void:
	_n_blocks = 0
	_n_balls = 0
	_trails.clear()


func end_frame() -> void:
	for i in range(_n_blocks, _blocks.size()):
		_blocks[i].visible = false
	for i in range(_n_balls, _balls.size()):
		_balls[i].visible = false
	_build_trails()


## A ball's streak (oldest point first), drawn at the ball's height.
func add_trail(points: Array, r: float) -> void:
	if points.size() >= 2:
		_trails.append([points.duplicate(), r])


## Each streak is a ribbon turned to face the camera, thin and dim at the
## tail, as wide as the ball and bright at the head.
func _build_trails() -> void:
	_trail_mesh.clear_surfaces()
	if _trails.is_empty():
		return
	var cam := camera.global_position
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in _trails:
		var pts: Array = t[0]
		var r: float = t[1]
		var n := pts.size()
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		var prev_c := Color()
		for i in n:
			var k := float(i) / (n - 1)
			var p := to_3d(pts[i], BALL_Y)
			var along := to_3d(pts[mini(i + 1, n - 1)], BALL_Y) - to_3d(pts[maxi(i - 1, 0)], BALL_Y)
			var side := along.cross(cam - p).normalized()
			var w := r * U * (0.15 + 0.85 * k)
			var lp := p - side * w
			var rp := p + side * w
			var c := Color(1.0 * 1.6, 0.95 * 1.6, 0.55 * 1.6, 0.7 * k * k)
			if i > 0:
				for v in [[prev_l, prev_c], [prev_r, prev_c], [rp, c], [prev_l, prev_c], [rp, c], [lp, c]]:
					_trail_mesh.surface_set_color(v[1])
					_trail_mesh.surface_add_vertex(v[0])
			prev_l = lp
			prev_r = rp
			prev_c = c
	_trail_mesh.surface_end()


## A paddle, wall or block standing on the field over `rect` (field px).
func add_block(rect: Rect2, color: Color, flash: float, height := PADDLE_H) -> void:
	if _n_blocks == _blocks.size():
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		mi.mesh = bm
		mi.material_override = _block_mat_base.duplicate()
		add_child(mi)
		_blocks.append(mi)
	var mi := _blocks[_n_blocks]
	_n_blocks += 1
	mi.visible = true
	mi.position = to_3d(rect.get_center(), height / 2.0)
	mi.scale = Vector3(rect.size.y * U, height * U, rect.size.x * U * DEPTH)
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("flash", flash)


## A ball at field point `pos`, radius `r` px.
func add_ball(pos: Vector2, r: float, squash: Vector2, alpha := 1.0, ghost := false) -> void:
	if _n_balls == _balls.size():
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 24
		sm.rings = 12
		mi.mesh = sm
		mi.material_override = _ball_mat_base.duplicate()
		add_child(mi)
		_balls.append(mi)
	var mi := _balls[_n_balls]
	_n_balls += 1
	mi.visible = true
	mi.position = to_3d(pos, BALL_Y)
	mi.scale = Vector3(r * squash.y, r * minf(squash.x, squash.y), r * squash.x) * U
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("tint", Color(1.0, 0.95, 0.55, alpha))
	m.set_shader_parameter("ghost", 1.0 if ghost else 0.0)


## The rails and the outer grid take the floor's tint.
func set_tint(c: Color, rail_alpha: float) -> void:
	for m in _rail_mats:
		var e := 3.0 * rail_alpha / 0.55
		m.albedo_color = Color(c.r * e, c.g * e, c.b * e)
	_ground_mat.set_shader_parameter("line_color", c)


func _process(delta: float) -> void:
	_time += delta
	_menu_t = move_toward(_menu_t, 1.0 if menu_mode else 0.0, delta / MENU_GLIDE)
	var game := Transform3D(Basis.from_euler(Vector3(deg_to_rad(CAM_PITCH), 0.0, 0.0)), CAM_POS)
	# Menus: the camera drifts slowly around the demo rally, a little higher.
	var sway := sin(_time * 0.12)
	var menu_pos := Vector3(sway * 3.2, 3.4 + 0.3 * sin(_time * 0.21), 7.2 + 0.8 * cos(_time * 0.12))
	var menu := Transform3D.IDENTITY.translated(menu_pos).looking_at(Vector3(sway * 0.6, 0.0, -1.5), Vector3.UP)
	var t := game.interpolate_with(menu, smoothstep(0.0, 1.0, _menu_t))
	t.origin += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * SHAKE_3D * shake_amount
	camera.transform = t
