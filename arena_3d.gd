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
##   - around it: a grid floor running to the horizon, the Blender-modelled
##     rails, kerbs and end posts (assets/art/3d/arena_set.glb), and the
##     Blender-rendered dusk sky with its neon skyline (assets/art/3d/sky.webp),
##     both from tools/blender/arena3d_art.py; bloom on top;
##   - the floor is a little see-through, and everything standing on it has a
##     mirrored twin below, so paddles, balls and rails reflect in it.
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
uniform float dim = 1.0;           // reflections are drawn dimmer
uniform sampler2D field_tex : source_color, filter_linear;
uniform vec4 tint : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform float energy = 1.4;
uniform vec4 map = vec4(0.01, 0.72, 1152.0, 648.0);
uniform vec2 rect_x = vec2(0.0, 16.0);   // the block's left edge and width along the field, px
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
		// Dark chrome housing: a neon lip along the top, a lit strip at the foot,
		// and a faint vertical sheen so the slab reads as metal.
		float lip = smoothstep(0.80, 0.97, hfrac);
		float strip = smoothstep(0.08, 0.14, hfrac) * (1.0 - smoothstep(0.2, 0.26, hfrac));
		vec3 chrome = vec3(0.05, 0.05, 0.07) * (0.6 + 0.8 * hfrac);
		col = chrome + base * (0.12 + 1.9 * lip + 1.4 * strip) * energy;
		if (abs(lnorm.z) > 0.5) {
			// Ends (the face toward you): the paddle's own 2D drawing, its marks
			// included, stood up between the foot strip and the lip, so an
			// opponent reads from the far end of the field.
			float band = smoothstep(0.24, 0.3, hfrac) * (1.0 - smoothstep(0.76, 0.82, hfrac));
			vec2 f = vec2(rect_x.x + rect_x.y * clamp((hfrac - 0.27) / 0.52, 0.0, 1.0), wpos.x / map.x + map.w * 0.5);
			vec3 t = texture(field_tex, f / map.zw).rgb;
			col = mix(col, max(t * energy, chrome), band * 0.9);
		}
	}
	ALBEDO = col * dim;
	ALPHA = tint.a;
}
"""

const BALL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always;
uniform float dim = 1.0;
uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.55, 1.0);
uniform float energy = 2.2;
uniform float ghost = 0.0;
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 core = mix(vec3(1.0), tint.rgb, smoothstep(0.0, 0.8, rim));
	ALBEDO = core * energy * (1.0 - 0.6 * ghost) * dim;
	ALPHA = tint.a * mix(1.0, 0.25 + rim, ghost);
}
"""

const FIELD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
uniform float opacity = 0.86;      // the rest is the reflection showing through
uniform sampler2D field_tex : source_color, filter_linear;
uniform vec4 map = vec4(0.01, 0.72, 1152.0, 648.0);
uniform float energy = 1.7;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 f = vec2(map.z * 0.5 - wpos.z / (map.x * map.y), wpos.x / map.x + map.w * 0.5);
	ALBEDO = texture(field_tex, f / map.zw).rgb * energy;
	ALPHA = opacity;
}
"""

const GROUND_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix;
uniform float opacity = 0.84;
uniform vec4 line_color : source_color = vec4(0.2, 0.95, 1.0, 1.0);
uniform vec4 base_color : source_color = vec4(0.012, 0.008, 0.03, 1.0);
uniform vec4 haze_color : source_color = vec4(0.13, 0.055, 0.14, 1.0);
uniform vec4 glow_color : source_color = vec4(0.3, 0.12, 0.3, 1.0);    // the horizon glow, far out   // the sky's horizon, so the floor melts into it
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
	float dist = length(wpos.xz);
	float h = smoothstep(4.0, 26.0, dist);
	ALBEDO = mix(mix(col, haze_color.rgb, h), glow_color.rgb, smoothstep(26.0, 140.0, dist));
	ALPHA = mix(opacity, 1.0, h);
}
"""

const GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.55, 1.0);
uniform float strength = 0.9;
void vertex() {
	// Billboard: face the camera.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float g = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	ALBEDO = tint.rgb * g * strength * tint.a;
}
"""

# Render order of the see-through floor: reflections, then the grid ground,
# then the field, then everything standing on it.
const PRI_TWIN := -3
const PRI_GROUND := -2
const PRI_FIELD := -1
const PRI_ABOVE := 1
const REFLECT_DIM := 0.55          # twins are this bright (the floor then dims them further)

# Hit sparks fly up off the floor; a goal laser on each goal line zaps the ball.
const SPARK_TEX := "res://assets/art/match/fx_spark.png"
const SPARK_MAX := 256
const SPARK_AGE := 0.35            # main's SPARK_LIFE, s
const SPARK_FALL := 1400.0         # px/s²
const LASER_W := 0.05             # m, the goal laser's glow width on the floor
const ZAP_TIME := 0.4              # s, the zap bolt's life
const ZAP_H := 0.8                 # m
const SPARK_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear;
varying vec4 col;
void vertex() {
	// Camera-facing quad, turned to the spark's screen direction and stretched along it.
	float c = cos(INSTANCE_CUSTOM.x), s = sin(INSTANCE_CUSTOM.x);
	vec2 v = VERTEX.xy * vec2(INSTANCE_CUSTOM.y, 1.0) * INSTANCE_CUSTOM.z;
	v = vec2(c * v.x - s * v.y, s * v.x + c * v.y);
	vec3 w = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	col = COLOR;
}
void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = col.rgb * t.rgb * t.a * col.a * 2.0;
}
"""
const LASER_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform vec4 zap_color : source_color = vec4(1.0);
uniform float idle = 1.0;
uniform float flash = 0.0;
uniform float hit_u = 0.5;
uniform float hit_age = 0.0;
uniform float time = 0.0;
void fragment() {
	float d = abs(UV.y - 0.5) * 2.0;
	float core = exp(-d * d * 30.0);
	float halo = exp(-d * d * 4.0) * 0.3;
	float ends = smoothstep(0.0, 0.01, UV.x) * smoothstep(1.0, 0.99, UV.x);
	float shimmer = 0.8 + 0.2 * sin(UV.x * 120.0 - time * 10.0);
	// The zap: a hot spot where the ball crossed, and two pulses running out
	// along the line from it.
	float off = abs(UV.x - hit_u);
	float wave = exp(-pow((off - hit_age * 1.4) * 22.0, 2.0));
	float spot = exp(-off * 16.0);
	vec3 c = color.rgb * idle * shimmer * (core + halo);
	c += zap_color.rgb * flash * ((wave + spot * 2.0) * (core * 2.5 + halo) + core * 0.5);
	ALBEDO = c * ends;
}
"""
const ZAP_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 zap_color : source_color = vec4(1.0);
uniform float strength = 0.0;
uniform float seed = 0.0;
float h(float n) { return fract(sin(n * 91.345 + seed * 17.13) * 43758.5453) - 0.5; }
void vertex() {
	// Turn to face the camera round the vertical axis.
	vec3 up = MODEL_MATRIX[1].xyz;
	vec3 right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz)) * length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(up, 0.0),
			vec4(normalize(cross(right, up)), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	// A jagged bolt from the floor up (UV.y = 1 at the floor).
	float k = (1.0 - UV.y) * 7.0;
	float jag = mix(h(floor(k)), h(floor(k) + 1.0), fract(k)) * 0.5 * (1.0 - UV.y * 0.6);
	float x = UV.x - 0.5 - jag;
	float core = exp(-x * x * 800.0) + exp(-x * x * 70.0) * 0.4;
	float rise = smoothstep(0.0, 0.35, UV.y);
	ALBEDO = zap_color.rgb * core * rise * strength * 3.0;
}
"""

const SKY_SHADER := """
shader_type sky;
uniform sampler2D pano : source_color, filter_linear;
uniform vec3 tint = vec3(1.0);
uniform float energy = 1.0;
void sky() {
	COLOR = texture(pano, SKY_COORDS).rgb * tint * energy;
}
"""
const SKY_TINT := 0.22             # how far the sky leans toward the floor's colour
const LASER_IDLE := 1.1           # the goal lasers' resting glow

const SKY_ENERGY := 0.55          # the panorama is lit for Blender's Standard view; Filmic + glow brighten it
const SKY_YAW := PI                # turns the panorama so its city (Blender +X) faces down the field
const SET_SCENE := "res://assets/art/3d/arena_set.glb"
const SKY_TEX := "res://assets/art/3d/sky.webp"
const BLOCKS_SCENE := "res://assets/art/3d/arena_blocks.glb"

# Armour pieces (arena_blocks.glb): mesh node name, and its modelled size in
# field px (depth along the field, length across it).
enum Armour { WALL, FORTRESS }
const ARMOUR := {
	Armour.WALL: {node = "Wall", depth = 16.0, length = 90.0},
	Armour.FORTRESS: {node = "FortressBlock", depth = 10.0, length = 79.0},
}

var main: Node                     # main.gd
var viewport: SubViewport          # the field drawing
var field_canvas: Node2D           # main draws the field on this
var camera: Camera3D
var shake_amount := 0.0            # 0..1, set by main (shake²)
var menu_mode := false             # set by main: a menu is up (title, wheel, tree…), so the camera drifts
# What the menu camera looks at: the demo rally (drift), the opponent wheel's
# drum, the game-over crane, a match win (low swing to your paddle), the
# daily run won (high circle), the skill tree (up at the sky), the Compendium
# (a dolly along the rail) or Settings (close on your paddle).
enum Stage { DRIFT, WHEEL, RESULTS, VICTORY, CHAMPION, TREE, GALLERY, SETTINGS }
const REEL_R := 6.0                # drum radius, m
const REEL_ARC := 1.72             # radians of the drum the wheel's window covers
const REEL_H := 2.2                # m
const REEL_FRONT := Vector3(0.0, 1.55, -0.6)   # the drum's front face (its centre is REEL_R behind)
const REEL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D reel : source_color, filter_linear;
uniform vec4 rim : source_color = vec4(1.0, 0.85, 0.3, 1.0);
uniform float time = 0.0;
void fragment() {
	vec4 c = texture(reel, UV);
	float side = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);   // cards fade round the drum
	float band = smoothstep(0.035, 0.0, UV.y) + smoothstep(0.965, 1.0, UV.y);  // lit rims top and bottom
	float scan = 0.92 + 0.08 * sin(UV.y * 260.0 - time * 6.0);
	vec3 col = c.rgb * scan + rim.rgb * band * 2.2;
	ALBEDO = col;
	ALPHA = clamp(c.a * 0.94 + band + 0.1, 0.0, 1.0) * side;
}
"""
const MENU_GLIDE := 1.2            # seconds to glide between the menu and match cameras
var _menu_t := 1.0                 # starts on the title
var _time := 0.0

var _block_mat_base: ShaderMaterial
var _ball_mat_base: ShaderMaterial
var _blocks: Array[MeshInstance3D] = []
var _balls: Array[MeshInstance3D] = []
var _block_twins: Array[MeshInstance3D] = []
var _ball_twins: Array[MeshInstance3D] = []
var _glows: Array[MeshInstance3D] = []
var _armour: Dictionary = {}       # Armour kind -> {mesh, offset, glow_surface, pool: [[real, twin, glow_mat, twin_glow_mat]], n}
var _glow_mat_base: ShaderMaterial
var _rail_tint_mats: Array = []    # their energies, in the same order as _rail_mats
var _twin_tints: Array = []        # [reflection material, the lit material it copies]
var _n_blocks := 0
var _n_balls := 0
var _trail_mesh: ImmediateMesh   # every ball's streak, rebuilt each frame
var _trails: Array = []            # this frame's trails: [points (field px), radius]
var _rail_mats: Array[StandardMaterial3D] = []
var _ground_mat: ShaderMaterial
var _sparks: MultiMeshInstance3D
var _sky_mat: ShaderMaterial
var _lights: Array[DirectionalLight3D] = []
var _line_color := Color(0.2, 0.95, 1.0)
var stage := Stage.DRIFT           # set by main / the wheel
var _menu_pose := Transform3D.IDENTITY
var _stage_clock := 0.0            # seconds in the current stage (the crane rises with it)
var _last_stage := Stage.DRIFT
var _reel: MeshInstance3D
var darkness := 0.0                # set by main: 1 = The Eclipse has the lights out
var _dark := 0.0                   # eased toward darkness
var _barriers: Array[MeshInstance3D] = []
var _n_barriers := 0
var _side_colors := [Color(0.2, 0.95, 1.0), Color(1.0, 0.25, 0.75)]   # you, the opponent
var _lens_mats: Array[StandardMaterial3D] = []   # emitter lenses, per goal line
var _n_sparks := 0
var _lasers: Array[ShaderMaterial] = []   # goal edge 0 (yours) and 1
var _laser_a := [0.0, 0.0]         # this frame's goal flash per edge
var _zaps: Array = []              # per edge: {mi, mat, age}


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
	_load_armour()
	_build_sparks()
	_build_lasers()

	_block_mat_base = ShaderMaterial.new()
	_block_mat_base.shader = _shader(BLOCK_SHADER)
	_block_mat_base.set_shader_parameter("field_tex", tex)
	_block_mat_base.set_shader_parameter("map", Vector4(U, DEPTH, FIELD.x, FIELD.y))
	_block_mat_base.render_priority = PRI_ABOVE
	_ball_mat_base = ShaderMaterial.new()
	_ball_mat_base.shader = _shader(BALL_SHADER)
	_ball_mat_base.render_priority = PRI_ABOVE
	_glow_mat_base = ShaderMaterial.new()
	_glow_mat_base.shader = _shader(GLOW_SHADER)
	_glow_mat_base.render_priority = PRI_ABOVE + 1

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
	# The Blender-rendered dusk panorama (tools/blender/arena3d_art.py "sky").
	# A sky shader rather than PanoramaSkyMaterial, so each floor can tint it.
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = _shader(SKY_SHADER)
	_sky_mat.set_shader_parameter("pano", load(SKY_TEX))
	_sky_mat.set_shader_parameter("energy", SKY_ENERGY)
	var sky_mat := _sky_mat
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0.0, SKY_YAW, 0.0)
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
	env.fog_enabled = false
	env.fog_light_color = Color(0.22, 0.07, 0.26)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.0
	# A dim violet key light from above the far end and a cyan fill from
	# behind you, so the chrome (kerbs, posts, armour) reads.
	var key := DirectionalLight3D.new()
	key.light_color = Color(0.75, 0.55, 1.0)
	key.light_energy = 0.9
	key.rotation_degrees = Vector3(-38.0, 160.0, 0.0)
	add_child(key)
	_lights.append(key)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.4, 0.9, 1.0)
	fill.light_energy = 0.35
	fill.rotation_degrees = Vector3(-25.0, -15.0, 0.0)
	add_child(fill)
	_lights.append(fill)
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
	_ground_mat.render_priority = PRI_GROUND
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
	m.render_priority = PRI_FIELD
	m.set_shader_parameter("field_tex", tex)
	m.set_shader_parameter("map", Vector4(U, DEPTH, FIELD.x, FIELD.y))
	mi.material_override = m
	add_child(mi)


## Neon rails along both long walls (the ones the ball bounces off), chrome
## kerbs under them and end posts capped in each side's colour, as on the
## cover: Blender-modelled pieces (arena_set.glb), each placed twice: once
## standing on the floor and once mirrored under it, for the reflection.
func _build_rails() -> void:
	var set_root: Node3D = load(SET_SCENE).instantiate()
	var piece := func(name: String) -> MeshInstance3D:
		return set_root.find_child(name, true, false) as MeshInstance3D
	var length := FIELD.x * U * DEPTH + 0.8
	for mirror in [1.0, -1.0]:
		for sx in [-1.0, 1.0]:
			var x: float = sx * (FIELD.y / 2.0 + 4.0) * U
			# Kerb + its lit groove, then the rail tube above.
			_place(piece.call("Kerb"), Vector3(x + sx * 0.04, 0.0, 0.0), Vector3(1, 1, length), mirror, null)
			_place(piece.call("KerbGlow"), Vector3(x + sx * 0.04, 0.0, 0.0), Vector3(1, 1, length), mirror, _tint_mat(1.2))
			_place(piece.call("RailTube"), Vector3(x, 0.07, 0.0), Vector3(1, 1, length), mirror, _tint_mat(3.0))
			for sz in [-1.0, 1.0]:
				var z: float = sz * length / 2.0
				var cap := Color(0.2, 0.95, 1.0) if sz > 0 else Color(1.0, 0.25, 0.75)
				_place(piece.call("Post"), Vector3(x, 0.0, z), Vector3.ONE, mirror, null)
				_place(piece.call("PostCap"), Vector3(x, 0.0, z), Vector3.ONE, mirror, _emissive(cap, 2.0))
				_place(piece.call("PostRing"), Vector3(x, 0.0, z), Vector3.ONE, mirror, _emissive(cap, 1.5))
	# Goal laser emitters at both ends of each goal line, facing along it.
	for e in 2:
		var lens := _emissive(_side_colors[e], 2.0)
		_lens_mats.append(lens)
		var z: float = to_3d(Vector2(0.0 if e == 0 else FIELD.x, 0.0)).z
		for sx in [-1.0, 1.0]:
			var x: float = sx * (FIELD.y / 2.0 + 1.0) * U
			for mirror in [1.0, -1.0]:
				_place(piece.call("LaserEmitter"), Vector3(x, 0.0, z), Vector3(-sx, 1, 1), mirror, null)
				_place(piece.call("LaserLens"), Vector3(x, 0.0, z), Vector3(-sx, 1, 1), mirror, lens)
	set_root.free()


## A rail tint material: white emissive pieces take the floor's colour.
func _tint_mat(energy: float) -> StandardMaterial3D:
	var m := _emissive(Color(0.2, 0.95, 1.0), energy)
	_rail_mats.append(m)
	_rail_tint_mats.append(energy)
	return m


## Copies a set piece into the arena at `pos`, its long axis (glTF -Z after
## import, Blender +X) along the field, scaled by `sc` (z = length).
## `mirror` -1 places the reflection under the floor, dimmed.
func _place(src: MeshInstance3D, pos: Vector3, sc: Vector3, mirror: float, mat: Material) -> void:
	if src == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = src.mesh
	var t := src.transform
	# Blender X (the length) comes in as glTF X; turn it to run along Z.
	var b3 := Basis(Vector3.UP, PI / 2.0) * t.basis
	var origin := Basis(Vector3.UP, PI / 2.0) * t.origin
	b3 = Basis.from_scale(sc) * b3
	origin = origin * sc
	if mirror < 0.0:
		b3 = Basis.from_scale(Vector3(1, -1, 1)) * b3
		origin.y = -origin.y
	mi.transform = Transform3D(b3, origin + pos)
	if mat != null:
		mi.material_override = mat
	if mirror < 0.0:
		var m: Material = mi.material_override if mi.material_override != null else (mi.mesh.surface_get_material(0) if mi.mesh.get_surface_count() > 0 else null)
		if m != null:
			m = m.duplicate()
			if m is StandardMaterial3D:
				(m as StandardMaterial3D).albedo_color *= Color(REFLECT_DIM, REFLECT_DIM, REFLECT_DIM)
			mi.material_override = m
			if mat != null:
				_twin_tints.append([m, mat])
	add_child(mi)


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
	for kind in _armour:
		_armour[kind].n = 0
	_n_blocks = 0
	_n_balls = 0
	_n_sparks = 0
	_n_barriers = 0
	_laser_a = [0.0, 0.0]
	_trails.clear()


func end_frame() -> void:
	for kind in _armour:
		var a: Dictionary = _armour[kind]
		for i in range(a.n, a.pool.size()):
			a.pool[i][0].visible = false
			a.pool[i][2].visible = false
	for i in range(_n_blocks, _blocks.size()):
		_blocks[i].visible = false
		_block_twins[i].visible = false
	for i in range(_n_balls, _balls.size()):
		_balls[i].visible = false
		_ball_twins[i].visible = false
		_glows[i].visible = false
	_build_trails()
	_sparks.multimesh.visible_instance_count = _n_sparks
	for i in range(_n_barriers, _barriers.size()):
		_barriers[i].visible = false
	# The Eclipse: the grid, the gate, the sky and the lights all go down.
	var lit := 1.0 - _dark
	_ground_mat.set_shader_parameter("line_color", _line_color * (1.0 - 0.85 * _dark))
	_sky_mat.set_shader_parameter("energy", SKY_ENERGY * (1.0 - 0.6 * _dark))
	_lights[0].light_energy = 0.9 * lit
	_lights[1].light_energy = 0.35 * lit
	for e in 2:
		var c: Color = _side_colors[e]
		_lasers[e].set_shader_parameter("color", c)
		_lasers[e].set_shader_parameter("idle", LASER_IDLE * (1.0 - 0.7 * _dark))
		_lasers[e].set_shader_parameter("flash", _laser_a[e])
		_lasers[e].set_shader_parameter("time", _time)
		var lit_lens: float = 2.0 * (1.0 + 2.0 * _laser_a[e]) * (1.0 - 0.6 * _dark)
		_lens_mats[e].albedo_color = Color(c.r * lit_lens, c.g * lit_lens, c.b * lit_lens)


## A pooled mesh with its own copy of `base`; `twin` = the mirrored
## reflection under the floor (dimmer, drawn before the floor).
func _pooled(mesh: Mesh, base: ShaderMaterial, twin: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m: ShaderMaterial = base.duplicate()
	if twin:
		m.render_priority = PRI_TWIN
		m.set_shader_parameter("dim", REFLECT_DIM)
	mi.material_override = m
	add_child(mi)
	return mi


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
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		_blocks.append(_pooled(bm, _block_mat_base, false))
		_block_twins.append(_pooled(bm, _block_mat_base, true))
	var size := Vector3(rect.size.y * U, height * U, rect.size.x * U * DEPTH)
	var at := to_3d(rect.get_center(), height / 2.0)
	for k in 2:
		var mi: MeshInstance3D = (_blocks if k == 0 else _block_twins)[_n_blocks]
		mi.visible = true
		mi.position = at if k == 0 else Vector3(at.x, -at.y, at.z)
		mi.scale = size if k == 0 else Vector3(size.x, -size.y, size.z)
		var m: ShaderMaterial = mi.material_override
		m.set_shader_parameter("tint", color)
		m.set_shader_parameter("flash", flash)
		m.set_shader_parameter("rect_x", Vector2(rect.position.x, rect.size.x))
	_n_blocks += 1


## The Architect's walls and The Fortress's blocks: Blender meshes
## (arena3d_art.py "blocks"), chrome with lit seams tinted per instance.
func _load_armour() -> void:
	var root: Node3D = load(BLOCKS_SCENE).instantiate()
	for kind in ARMOUR:
		var src := root.find_child(ARMOUR[kind].node, true, false) as MeshInstance3D
		if src == null:
			continue
		var glow_surface := -1
		for i in src.mesh.get_surface_count():
			var m := src.mesh.surface_get_material(i)
			if m != null and m.resource_name.contains("Glow"):
				glow_surface = i
		var off := src.transform.origin
		_armour[kind] = {mesh = src.mesh, offset = Vector3(0.0, off.y, off.z), basis = src.transform.basis,
				glow_surface = glow_surface, pool = [], n = 0}
	root.free()


func _armour_glow(twin: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.render_priority = PRI_TWIN if twin else PRI_ABOVE
	return m


## An armour piece standing over `rect` (field px), lit in `color` (its alpha
## dims the seams: a cracked wall glows less), `flash` 0..1 brightening it.
## Falls back to a plain slab if the mesh isn't there.
func add_armour(kind: int, rect: Rect2, color: Color, flash: float) -> void:
	if not _armour.has(kind):
		add_block(rect, color, flash, BLOCK_H)
		return
	var a: Dictionary = _armour[kind]
	if a.n == a.pool.size():
		var entry := []
		for twin in [false, true]:
			var mi := MeshInstance3D.new()
			mi.mesh = a.mesh
			var gm := _armour_glow(twin)
			if a.glow_surface >= 0:
				mi.set_surface_override_material(a.glow_surface, gm)
			if twin:
				for i in a.mesh.get_surface_count():
					if i != a.glow_surface and a.mesh.surface_get_material(i) is StandardMaterial3D:
						var cm: StandardMaterial3D = a.mesh.surface_get_material(i).duplicate()
						cm.albedo_color *= Color(REFLECT_DIM, REFLECT_DIM, REFLECT_DIM)
						mi.set_surface_override_material(i, cm)
			add_child(mi)
			entry.append(mi)
			entry.append(gm)
		a.pool.append(entry)
	var e: Array = a.pool[a.n]
	a.n += 1
	var spec: Dictionary = ARMOUR[kind]
	var turn := Basis(Vector3.UP, PI / 2.0)
	var sc := Vector3(rect.size.y / spec.length, 1.0, rect.size.x / spec.depth)
	var b3: Basis = Basis.from_scale(sc) * turn * a.basis
	var origin: Vector3 = Basis.from_scale(sc) * (turn * a.offset)
	var at := to_3d(rect.get_center())
	var energy := (1.6 + 3.0 * flash) * color.a
	for k in 2:
		var mi: MeshInstance3D = e[k * 2]
		var gm: StandardMaterial3D = e[k * 2 + 1]
		var t := Transform3D(b3, origin)
		if k == 1:
			t = Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3.ZERO) * t
		mi.transform = Transform3D(t.basis, t.origin + at)
		mi.visible = true
		var c := color.lerp(Color.WHITE, 0.5 * flash)
		var dim := REFLECT_DIM if k == 1 else 1.0
		gm.albedo_color = Color(c.r * energy * dim, c.g * energy * dim, c.b * energy * dim)


## A ball at field point `pos`, radius `r` px.
func add_ball(pos: Vector2, r: float, squash: Vector2, alpha := 1.0, ghost := false, glow := 8.0) -> void:
	if _n_balls == _balls.size():
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 24
		sm.rings = 12
		_balls.append(_pooled(sm, _ball_mat_base, false))
		_ball_twins.append(_pooled(sm, _ball_mat_base, true))
		var qm := QuadMesh.new()
		qm.size = Vector2(1, 1)
		_glows.append(_pooled(qm, _glow_mat_base, false))
	var at := to_3d(pos, BALL_Y)
	var size := Vector3(r * squash.y, r * minf(squash.x, squash.y), r * squash.x) * U
	for k in 2:
		var mi: MeshInstance3D = (_balls if k == 0 else _ball_twins)[_n_balls]
		mi.visible = true
		mi.position = at if k == 0 else Vector3(at.x, -at.y, at.z)
		mi.scale = size
		var m: ShaderMaterial = mi.material_override
		m.set_shader_parameter("tint", Color(1.0, 0.95, 0.55, alpha))
		m.set_shader_parameter("ghost", 1.0 if ghost else 0.0)
	# A soft halo round the ball, bigger the faster it flies.
	var g := _glows[_n_balls]
	g.visible = not ghost
	g.position = at
	g.scale = Vector3.ONE * r * U * glow
	(g.material_override as ShaderMaterial).set_shader_parameter("tint", Color(1.0, 0.85, 0.45, alpha))
	_n_balls += 1


## The rails and the outer grid take the floor's tint.
func set_tint(c: Color, rail_alpha: float) -> void:
	for i in _rail_mats.size():
		var e: float = _rail_tint_mats[i] * rail_alpha / 0.55
		_rail_mats[i].albedo_color = Color(c.r * e, c.g * e, c.b * e)
	for pair in _twin_tints:
		pair[0].albedo_color = pair[1].albedo_color * Color(REFLECT_DIM, REFLECT_DIM, REFLECT_DIM)
	_line_color = c
	# The sky leans a little toward the floor's colour (cyan, magenta, amber…).
	var t := Vector3(c.r, c.g, c.b) / maxf(0.001, maxf(c.r, maxf(c.g, c.b)))
	_sky_mat.set_shader_parameter("tint", Vector3.ONE.lerp(t, SKY_TINT))


## The goal lasers rest in their defender's colour: yours, the opponent's.
func set_side_colors(you: Color, them: Color) -> void:
	_side_colors = [you, them]


func _build_sparks() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = _shader(SPARK_SHADER)
	mat.set_shader_parameter("tex", load(SPARK_TEX))
	mat.render_priority = PRI_ABOVE + 1
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = SPARK_MAX
	mm.visible_instance_count = 0
	_sparks = MultiMeshInstance3D.new()
	_sparks.multimesh = mm
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sparks.extra_cull_margin = 16384.0
	add_child(_sparks)


## A thin laser lying along each goal line, and its zap bolt.
func _build_lasers() -> void:
	for e in 2:
		var plane := PlaneMesh.new()
		plane.size = Vector2(FIELD.y * U, LASER_W)
		var mat := ShaderMaterial.new()
		mat.shader = _shader(LASER_SHADER)
		mat.render_priority = PRI_ABOVE
		plane.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = plane
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = to_3d(Vector2(1.5 if e == 0 else FIELD.x - 1.5, FIELD.y / 2.0), 0.4)
		add_child(mi)
		_lasers.append(mat)
		var quad := QuadMesh.new()
		quad.size = Vector2(0.3, ZAP_H)
		var zm := ShaderMaterial.new()
		zm.shader = _shader(ZAP_SHADER)
		zm.render_priority = PRI_ABOVE + 1
		quad.material = zm
		var z := MeshInstance3D.new()
		z.mesh = quad
		z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		z.visible = false
		add_child(z)
		_zaps.append({mi = z, mat = zm, age = ZAP_TIME})


## The goal flash on `edge`'s laser this frame (0 = your end), `a` 0..1.
func goal_laser(edge: int, a: float, color: Color) -> void:
	# Your own goal line is right under the camera: keep it softer.
	_laser_a[edge] = maxf(_laser_a[edge], a * (0.5 if edge == 0 else 1.0))
	_lasers[edge].set_shader_parameter("zap_color", color)


## A goal: the laser on `edge` zaps the ball where it crossed (`y`, field px).
func goal_zap(edge: int, y: float, color: Color) -> void:
	var z: Dictionary = _zaps[edge]
	z.age = 0.0
	z.mi.position = to_3d(Vector2(0.0 if edge == 0 else FIELD.x, y), ZAP_H / U / 2.0)
	z.mi.visible = true
	z.mat.set_shader_parameter("zap_color", color)
	_lasers[edge].set_shader_parameter("hit_u", clampf(y / FIELD.y, 0.0, 1.0))
	_lasers[edge].set_shader_parameter("hit_age", 0.0)


func _update_zaps(delta: float) -> void:
	for e in _zaps.size():
		var z: Dictionary = _zaps[e]
		if z.age >= ZAP_TIME:
			continue
		z.age += delta
		_lasers[e].set_shader_parameter("hit_age", z.age)
		var k: float = clampf(1.0 - z.age / ZAP_TIME, 0.0, 1.0)
		z.mat.set_shader_parameter("strength", k * k * (0.5 if e == 0 else 1.0))
		z.mat.set_shader_parameter("seed", floorf(_time * 30.0))
		if z.age >= ZAP_TIME:
			z.mi.visible = false


## One hit spark this frame: it flies along `vel` on the field and arcs up and
## down off the hit. No random numbers (the game's RNG stays untouched): each
## spark's lift comes from its own speed.
func add_spark(pos: Vector2, vel: Vector2, life_frac: float, color: Color) -> void:
	if _n_sparks >= SPARK_MAX:
		return
	var age := (1.0 - life_frac) * SPARK_AGE
	var up := 160.0 + 320.0 * fposmod(vel.length() * 0.37, 1.0)
	var h := maxf(2.0, BALL_Y + up * age - 0.5 * SPARK_FALL * age * age)
	var p := to_3d(pos, h)
	var vy := up - SPARK_FALL * age
	var a := camera.unproject_position(p)
	var b := camera.unproject_position(to_3d(pos + vel * 0.02, h + vy * 0.02))
	var d := b - a
	var ang := -atan2(d.y, d.x) if d.length_squared() > 0.01 else 0.0
	var k := 0.5 + 0.5 * life_frac
	var mm := _sparks.multimesh
	mm.set_instance_transform(_n_sparks, Transform3D(Basis.IDENTITY, p))
	mm.set_instance_color(_n_sparks, Color(color, life_frac))
	mm.set_instance_custom_data(_n_sparks, Color(ang, 1.8, 18.0 * U * k, 0.0))
	_n_sparks += 1


## A raised glowing barrier along `rect` (field px): Shield Wall, the
## Squeeze's closing walls. Additive, so it reads as light, not a solid.
func add_barrier(rect: Rect2, color: Color, height := 18.0) -> void:
	if _n_barriers >= _barriers.size():
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		mi.mesh = box
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.render_priority = PRI_ABOVE
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_barriers.append(mi)
	var b := _barriers[_n_barriers]
	_n_barriers += 1
	var centre := to_3d(rect.get_center(), height / 2.0)
	b.position = centre
	b.scale = Vector3(rect.size.y * U, height * U, rect.size.x * U * DEPTH)
	var e := 0.55 * color.a
	(b.material_override as StandardMaterial3D).albedo_color = Color(color.r * e, color.g * e, color.b * e)
	b.visible = true


## The opponent wheel's reel as a drum standing over the arena: `tex` is the
## wheel's card strip (a SubViewport), wrapped round the front of a cylinder.
func show_reel(tex: Texture2D, rim: Color) -> void:
	hide_reel()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 48
	var verts := []
	for i in seg + 1:
		var u := float(i) / seg
		var a := (u - 0.5) * REEL_ARC
		var x := REEL_R * sin(a)
		var z := REEL_R * cos(a) - REEL_R
		verts.append([Vector3(x, REEL_H / 2.0, z), Vector3(x, -REEL_H / 2.0, z), u])
	for i in seg:
		var a0: Array = verts[i]
		var a1: Array = verts[i + 1]
		for v in [[a0[0], Vector2(a0[2], 0)], [a1[0], Vector2(a1[2], 0)], [a0[1], Vector2(a0[2], 1)],
				[a1[0], Vector2(a1[2], 0)], [a1[1], Vector2(a1[2], 1)], [a0[1], Vector2(a0[2], 1)]]:
			st.set_uv(v[1])
			st.add_vertex(v[0])
	_reel = MeshInstance3D.new()
	_reel.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = _shader(REEL_SHADER)
	m.set_shader_parameter("reel", tex)
	m.set_shader_parameter("rim", rim)
	m.render_priority = PRI_ABOVE + 2
	_reel.material_override = m
	_reel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_reel.position = REEL_FRONT
	add_child(_reel)


func hide_reel() -> void:
	if _reel != null:
		_reel.queue_free()
		_reel = null


## Where the menu camera wants to be for the current stage.
func _stage_pose() -> Transform3D:
	match stage:
		Stage.WHEEL:
			# Square on to the drum, low enough to see the arena under it.
			var sw := sin(_time * 0.25) * 0.25
			var eye := REEL_FRONT + Vector3(sw, 0.05, 4.55)
			return Transform3D.IDENTITY.translated(eye).looking_at(REEL_FRONT + Vector3(sw * 0.4, 0.0, 0.0), Vector3.UP)
		Stage.VICTORY:
			# A low swing round from behind your paddle to its side.
			var k := smoothstep(0.0, 1.0, minf(_stage_clock / 1.3, 1.0))
			var ang := lerpf(0.0, 0.85, k)
			var at := Vector3(0.0, 0.25, 3.8)
			var eye := at + Vector3(sin(ang) * 3.2, 0.9 - 0.3 * k, cos(ang) * 3.2)
			return Transform3D.IDENTITY.translated(eye).looking_at(at + Vector3(0.0, 0.0, -2.5 * k), Vector3.UP)
		Stage.CHAMPION:
			# The daily run won: a high, slow circle round the whole arena.
			var ang := _stage_clock * 0.16
			var eye := Vector3(sin(ang) * 8.5, 5.5, cos(ang) * 8.5)
			return Transform3D.IDENTITY.translated(eye).looking_at(Vector3.ZERO, Vector3.UP)
		Stage.TREE:
			# Low over your end, tilted up at the sky and the skyline.
			var sw := sin(_time * 0.1) * 0.6
			var eye := Vector3(sw, 0.6, 6.5)
			return Transform3D.IDENTITY.translated(eye).looking_at(Vector3(sw * 2.0, 5.5, -20.0), Vector3.UP)
		Stage.GALLERY:
			# A slow dolly along the left rail, looking across the field.
			var z := 3.2 * sin(_time * 0.07)
			var eye := Vector3(-4.6, 1.1, z + 1.0)
			return Transform3D.IDENTITY.translated(eye).looking_at(Vector3(1.5, 0.2, z - 0.5), Vector3.UP)
		Stage.SETTINGS:
			# Close and low on your paddle.
			var sw := sin(_time * 0.15) * 0.4
			var eye := Vector3(1.6 + sw, 0.55, 5.7)
			return Transform3D.IDENTITY.translated(eye).looking_at(Vector3(0.0, 0.2, 3.8), Vector3.UP)
		Stage.RESULTS:
			# Game over: a slow crane up and back from your end, looking down the field.
			var k := 1.0 - exp(-_stage_clock * 0.18)
			var eye := Vector3(sin(_time * 0.08) * 1.2, 3.2 + 3.2 * k, 7.6 + 3.0 * k)
			return Transform3D.IDENTITY.translated(eye).looking_at(Vector3(0.0, 0.0, -0.5 - 1.0 * k), Vector3.UP)
	# Drift slowly around the demo rally, a little higher.
	var sway := sin(_time * 0.12)
	var menu_pos := Vector3(sway * 3.2, 3.4 + 0.3 * sin(_time * 0.21), 7.2 + 0.8 * cos(_time * 0.12))
	return Transform3D.IDENTITY.translated(menu_pos).looking_at(Vector3(sway * 0.6, 0.0, -1.5), Vector3.UP)


func _process(delta: float) -> void:
	_time += delta
	_dark = move_toward(_dark, darkness, delta / 0.6)
	_update_zaps(delta)
	if stage != _last_stage:
		_last_stage = stage
		_stage_clock = 0.0
	_stage_clock += delta
	if _reel != null:
		(_reel.material_override as ShaderMaterial).set_shader_parameter("time", _time)
	var was_in_game := _menu_t <= 0.0
	_menu_t = move_toward(_menu_t, 1.0 if menu_mode else 0.0, delta / MENU_GLIDE)
	var game := Transform3D(Basis.from_euler(Vector3(deg_to_rad(CAM_PITCH), 0.0, 0.0)), CAM_POS)
	# The menu pose eases between stages, so the camera never jumps.
	var target := _stage_pose()
	if was_in_game or _menu_pose == Transform3D.IDENTITY:
		_menu_pose = target
	else:
		_menu_pose = _menu_pose.interpolate_with(target, 1.0 - exp(-delta * 2.2))
	var t := game.interpolate_with(_menu_pose, smoothstep(0.0, 1.0, _menu_t))
	t.origin += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * SHAKE_3D * shake_amount
	camera.transform = t
