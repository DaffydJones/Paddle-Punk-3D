"""Paddle Punk: store and key art (itch.io page + Steam capsules), rendered in Blender.

Everything is built here from primitives, procedural shaders and the game's
own fonts (fonts/NeonSans.ttf, fonts/Exo2.ttf, both OFL): no outside images,
no AI-made art.

Three stages:
  1. scene  - the neon arena in 3D (player paddle, ball with its trail,
              sparks, the opponent, rails, a reflective grid floor running
              to the horizon, distant towers), rendered once per format with
              its own camera, then given a bloom pass.
  2. logo   - the PADDLE PUNK sign (neon tube letters on a dark chrome
              backing), rendered on a transparent background, stacked and
              one-line, plus the tagline.
  3. compose - logo over scene for each format, written as PNGs.

Run (Blender 4.2+, tested on 5.3.1, or `pip install bpy` + Python 3.13):
    python tools/blender/paddle_punk_key_art.py <out dir> [format ...]
    blender -b -P tools/blender/paddle_punk_key_art.py -- <out dir> [format ...]
Formats are the keys of FORMATS below (default: all). PP_PREVIEW=0.25 renders
at a quarter size with few samples, to check framing quickly.
Cycles on CPU: about 1-3 minutes a format on 4 cores, the 3840 px library
hero about 10.
"""

import math
import os
import random
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import paddle_punk_sprites as pp  # noqa: E402  (shared mesh/material helpers)

PREVIEW = float(os.environ.get("PP_PREVIEW", 1.0))
SAMPLES = int(os.environ.get("PP_SAMPLES", 96 if PREVIEW >= 1.0 else 16))

# Palette (main.gd)
CYAN = (0.2, 0.95, 1.0)
MAGENTA = (1.0, 0.25, 0.75)
BALL = (1.0, 0.95, 0.55)
VIOLET = (0.65, 0.4, 1.0)
ORANGE = (1.0, 0.45, 0.15)

U = 0.01                     # 1 game pixel = 1 cm
FIELD_W, FIELD_H = 1152 * U * 0.72, 648 * U   # shortened for the art, so the far paddle reads
PADDLE_W, PADDLE_H = 16 * U, 100 * U
PX = FIELD_W / 2 - 40 * U    # paddle x (both sides)


# --------------------------------------------------------------------------
# Formats. cam: location, look-at target, lens (mm), shift_y.
# logo: None, or (variant, centre x, centre y, width) as fractions of the image.

LANE = dict(loc=(-7.6, 0.0, 2.7), target=(-1.0, 0.0, 0.0), lens=22, shift_y=0.12)    # behind the player, down the arena
TALL = dict(loc=(-6.5, 0.0, 2.5), target=(-1.5, 0.0, 0.0), lens=18, shift_y=0.2)     # same, for portrait formats
HIGH = dict(loc=(-7.0, 0.0, 4.6), target=(-0.5, 0.0, 0.0), lens=20, shift_y=0.05)    # page backgrounds: more floor

FORMATS = {
    "itch_cover":        dict(size=(1260, 1000), cam=dict(LANE, lens=20, shift_y=0.2),
                              logo=("stacked", 0.5, 0.22, 0.74), out=[("itch/paddle-punk-cover@2x.png", 1.0), ("itch/paddle-punk-cover.png", 0.5)]),
    "itch_banner":       dict(size=(1920, 600), cam=dict(LANE, shift_y=0.06), logo=("line_tag", 0.5, 0.42, 0.62), dim=0.6,
                              out=[("itch/paddle-punk-banner@2x.png", 1.0), ("itch/paddle-punk-banner.png", 0.5)]),
    "itch_background":   dict(size=(1920, 1080), cam=HIGH, logo=None, dim=0.4, out=[("itch/paddle-punk-background.png", 1.0)]),
    "steam_header":      dict(size=(920, 430), cam=dict(LANE, lens=20, shift_y=0.16), logo=("stacked", 0.5, 0.3, 0.44),
                              out=[("steam/header_capsule_920x430.png", 1.0)]),
    "steam_small":       dict(size=(462, 174), cam=dict(LANE, lens=20, shift_y=0.1), logo=("line", 0.5, 0.5, 0.94), dim=0.55,
                              out=[("steam/small_capsule_462x174.png", 1.0)]),
    "steam_main":        dict(size=(1232, 706), cam=dict(LANE, shift_y=0.16), logo=("stacked", 0.5, 0.25, 0.5),
                              out=[("steam/main_capsule_1232x706.png", 1.0)]),
    "steam_vertical":    dict(size=(748, 896), cam=TALL, logo=("stacked", 0.5, 0.2, 0.84), out=[("steam/vertical_capsule_748x896.png", 1.0)]),
    "steam_library_capsule": dict(size=(600, 900), cam=dict(TALL, lens=17, shift_y=0.22), logo=("stacked", 0.5, 0.2, 0.88),
                              out=[("steam/library_capsule_600x900.png", 1.0)]),
    "steam_library_hero": dict(size=(3840, 1240), cam=dict(LANE, lens=24, shift_y=0.13), logo=None,
                              out=[("steam/library_hero_3840x1240.png", 1.0)]),
    "steam_page_background": dict(size=(1438, 810), cam=HIGH, logo=None, dim=0.35, out=[("steam/page_background_1438x810.png", 1.0)]),
    "steam_library_logo": dict(logo_only=("stacked", (1280, 720)), out=[("steam/library_logo_1280x720.png", 1.0)]),
}


# --------------------------------------------------------------------------
# Materials

def glossy_floor_mat():
    """Dark wet metal with a 48 px neon grid; the grid fades with distance
    (so it doesn't shimmer at the horizon) and is brighter inside the arena."""
    mat = bpy.data.materials.new("Floor")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    bsdf = N("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (0.008, 0.006, 0.016, 1)
    bsdf.inputs["Metallic"].default_value = 0.7
    tc = N("ShaderNodeTexCoord")
    # Roughness: patchy, so reflections look wet in places.
    noise = N("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 0.35
    noise.inputs["Detail"].default_value = 4.0
    L(tc.outputs["Object"], noise.inputs["Vector"])
    rough = N("ShaderNodeMapRange")
    rough.inputs["From Min"].default_value = 0.35
    rough.inputs["From Max"].default_value = 0.7
    rough.inputs["To Min"].default_value = 0.06
    rough.inputs["To Max"].default_value = 0.32
    L(noise.outputs["Fac"], rough.inputs["Value"])
    L(rough.outputs[0], bsdf.inputs["Roughness"])

    sep = N("ShaderNodeSeparateXYZ")
    L(tc.outputs["Object"], sep.inputs[0])

    def grid_line(comp, cell, width):
        # distance to the nearest line, in cells -> 1 on the line, 0 off it
        div = N("ShaderNodeMath"); div.operation = "DIVIDE"; div.inputs[1].default_value = cell
        L(sep.outputs[comp], div.inputs[0])
        add = N("ShaderNodeMath"); add.operation = "ADD"; add.inputs[1].default_value = 0.5
        L(div.outputs[0], add.inputs[0])
        fr = N("ShaderNodeMath"); fr.operation = "FRACT"
        L(add.outputs[0], fr.inputs[0])
        sub = N("ShaderNodeMath"); sub.operation = "SUBTRACT"; sub.inputs[1].default_value = 0.5
        L(fr.outputs[0], sub.inputs[0])
        ab = N("ShaderNodeMath"); ab.operation = "ABSOLUTE"
        L(sub.outputs[0], ab.inputs[0])
        mr = N("ShaderNodeMapRange")
        mr.inputs["From Min"].default_value = 0.0
        mr.inputs["From Max"].default_value = width
        mr.inputs["To Min"].default_value = 1.0
        mr.inputs["To Max"].default_value = 0.0
        L(ab.outputs[0], mr.inputs["Value"])
        return mr.outputs[0]

    cell = 48 * U
    gx = grid_line("X", cell, 0.035)
    gy = grid_line("Y", cell, 0.035)
    mx = N("ShaderNodeMath"); mx.operation = "MAXIMUM"
    L(gx, mx.inputs[0]); L(gy, mx.inputs[1])
    # Major lines every 8 cells, brighter.
    Gx = grid_line("X", cell * 8, 0.006)
    Gy = grid_line("Y", cell * 8, 0.006)
    Mx = N("ShaderNodeMath"); Mx.operation = "MAXIMUM"
    L(Gx, Mx.inputs[0]); L(Gy, Mx.inputs[1])
    Mk = N("ShaderNodeMath"); Mk.operation = "MULTIPLY"; Mk.inputs[1].default_value = 2.5
    L(Mx.outputs[0], Mk.inputs[0])
    lines = N("ShaderNodeMath"); lines.operation = "MAXIMUM"
    L(mx.outputs[0], lines.inputs[0]); L(Mk.outputs[0], lines.inputs[1])

    # Distance fade from the arena centre.
    ln = N("ShaderNodeVectorMath"); ln.operation = "LENGTH"
    L(tc.outputs["Object"], ln.inputs[0])
    fade = N("ShaderNodeMapRange")
    fade.inputs["From Min"].default_value = 6.0
    fade.inputs["From Max"].default_value = 45.0
    fade.inputs["To Min"].default_value = 1.0
    fade.inputs["To Max"].default_value = 0.0
    L(ln.outputs["Value"], fade.inputs["Value"])
    # Inside the arena the grid is cyan and brighter; outside, violet and dim.
    ax = N("ShaderNodeMath"); ax.operation = "ABSOLUTE"; L(sep.outputs["X"], ax.inputs[0])
    ay = N("ShaderNodeMath"); ay.operation = "ABSOLUTE"; L(sep.outputs["Y"], ay.inputs[0])
    inx = N("ShaderNodeMath"); inx.operation = "LESS_THAN"; inx.inputs[1].default_value = FIELD_W / 2
    L(ax.outputs[0], inx.inputs[0])
    iny = N("ShaderNodeMath"); iny.operation = "LESS_THAN"; iny.inputs[1].default_value = FIELD_H / 2
    L(ay.outputs[0], iny.inputs[0])
    inside = N("ShaderNodeMath"); inside.operation = "MULTIPLY"
    L(inx.outputs[0], inside.inputs[0]); L(iny.outputs[0], inside.inputs[1])
    col = N("ShaderNodeMix"); col.data_type = "RGBA"
    col.inputs["A"].default_value = (*VIOLET, 1)
    col.inputs["B"].default_value = (*CYAN, 1)
    L(inside.outputs[0], col.inputs["Factor"])
    k_in = N("ShaderNodeMapRange")   # strength: 0.5 outside, 0.9 inside
    k_in.inputs["To Min"].default_value = 0.18
    k_in.inputs["To Max"].default_value = 0.9
    L(inside.outputs[0], k_in.inputs["Value"])

    s1 = N("ShaderNodeMath"); s1.operation = "MULTIPLY"
    L(lines.outputs[0], s1.inputs[0]); L(fade.outputs[0], s1.inputs[1])
    s2 = N("ShaderNodeMath"); s2.operation = "MULTIPLY"
    L(s1.outputs[0], s2.inputs[0]); L(k_in.outputs[0], s2.inputs[1])
    em = N("ShaderNodeEmission")
    L(col.outputs["Result"], em.inputs["Color"])
    L(s2.outputs[0], em.inputs["Strength"])
    add = N("ShaderNodeAddShader")
    L(bsdf.outputs[0], add.inputs[0]); L(em.outputs[0], add.inputs[1])
    L(add.outputs[0], out.inputs[0])
    return mat


def world_sky(scene):
    """Black sky with a violet-to-magenta glow low on the horizon."""
    world = bpy.data.worlds.new("Sky")
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputWorld")
    bg = N("ShaderNodeBackground")
    tc = N("ShaderNodeTexCoord")
    sep = N("ShaderNodeSeparateXYZ")
    L(tc.outputs["Generated"], sep.inputs[0])
    ramp = N("ShaderNodeValToRGB")
    cr = ramp.color_ramp
    cr.elements[0].position = 0.0
    cr.elements[0].color = (0.16, 0.025, 0.14, 1)
    cr.elements[1].position = 0.12
    cr.elements[1].color = (0.004, 0.002, 0.012, 1)
    e = cr.elements.new(0.03)
    e.color = (0.05, 0.012, 0.09, 1)
    L(sep.outputs["Z"], ramp.inputs["Fac"])
    L(ramp.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 1.0
    L(bg.outputs[0], out.inputs[0])
    scene.world = world


# --------------------------------------------------------------------------
# Scene

def add_cyl_between(name, a, b, radius, mat, verts=16):
    a, b = np.array(a), np.array(b)
    d = b - a
    length = float(np.linalg.norm(d))
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=length, location=tuple((a + b) / 2))
    obj = bpy.context.active_object
    obj.name = name
    obj.rotation_mode = "QUATERNION"
    from mathutils import Vector
    obj.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(Vector(tuple(d)).normalized())
    bpy.ops.object.shade_smooth()
    obj.data.materials.append(mat)
    return obj


def paddle3d(name, color, x, y, glow=6.0):
    """A standing paddle: chrome housing with a lit tube along the top,
    footprint 16 x 100 game px like the game's paddle."""
    h = 30 * U
    housing = pp.add_box(name + "Housing", (PADDLE_W, PADDLE_H, h), (x, y, h / 2), bevel=3 * U)
    housing.data.materials.append(pp.metal_mat(name + "Chrome", (0.05, 0.05, 0.07), 0.18, color, 0.02))
    tube = pp.add_capsule(name + "Tube", PADDLE_H - 6 * U, PADDLE_W * 0.42, (x, y, h + 2 * U))
    tube.data.materials.append(pp.neon_tube_mat(name + "TubeMat", color, glow, 0.35))
    # A glowing strip down each long side, low, so the floor catches it.
    strip = pp.emission_mat(name + "Strip", color, glow * 0.8)
    for sx in (-1, 1):
        add_cyl_between(name + "Strip", (x + sx * PADDLE_W * 0.52, y - PADDLE_H * 0.45, 4 * U),
                        (x + sx * PADDLE_W * 0.52, y + PADDLE_H * 0.45, 4 * U), 1.2 * U, strip, 8)
    return housing


def trail_mesh(name, pts, r_head, mat):
    """A tube swept along pts (tail first), thinning to the tail, with a
    'fade' attribute 0 at the tail, 1 at the head."""
    ring = 12
    verts, faces, fade = [], [], []
    n = len(pts)
    for i, p in enumerate(pts):
        t = i / (n - 1)
        r = r_head * (0.15 + 0.85 * t ** 1.5)
        nxt = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        tdir = nxt / (np.linalg.norm(nxt) + 1e-9)
        up = np.array([0, 0, 1.0])
        side = np.cross(tdir, up); side /= np.linalg.norm(side) + 1e-9
        up2 = np.cross(side, tdir)
        for k in range(ring):
            a = 2 * math.pi * k / ring
            verts.append(tuple(p + r * (math.cos(a) * side + math.sin(a) * up2)))
            fade.append(t)
    for i in range(n - 1):
        for k in range(ring):
            a0 = i * ring + k
            a1 = i * ring + (k + 1) % ring
            faces.append((a0, a1, a1 + ring, a0 + ring))
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    attr = me.attributes.new("fade", "FLOAT", "POINT")
    attr.data.foreach_set("value", fade)
    obj = bpy.data.objects.new(name, me)
    pp.link(obj)
    for poly in me.polygons:
        poly.use_smooth = True
    obj.data.materials.append(mat)
    return obj


def trail_mat(color, strength):
    mat = bpy.data.materials.new("Trail")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    at = N("ShaderNodeAttribute"); at.attribute_name = "fade"
    pw = N("ShaderNodeMath"); pw.operation = "POWER"; pw.inputs[1].default_value = 2.0
    L(at.outputs["Fac"], pw.inputs[0])
    em = N("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1)
    mul = N("ShaderNodeMath"); mul.operation = "MULTIPLY"; mul.inputs[1].default_value = strength
    L(pw.outputs[0], mul.inputs[0])
    L(mul.outputs[0], em.inputs["Strength"])
    tr = N("ShaderNodeBsdfTransparent")
    mix = N("ShaderNodeMixShader")
    L(at.outputs["Fac"], mix.inputs["Fac"])
    L(tr.outputs[0], mix.inputs[1]); L(em.outputs[0], mix.inputs[2])
    L(mix.outputs[0], out.inputs[0])
    return mat


def ball3d(pos, color, r=9 * U, light=25.0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=r, location=pos)
    ball = bpy.context.active_object
    bpy.ops.object.shade_smooth()
    ball.data.materials.append(pp.neon_tube_mat("BallMat", color, 14.0, 0.6))
    ld = bpy.data.lights.new("BallLight", "POINT")
    ld.energy = light
    ld.color = color
    ld.shadow_soft_size = r
    lo = bpy.data.objects.new("BallLight", ld)
    lo.location = (pos[0], pos[1], pos[2] + r * 1.6)
    pp.link(lo)
    return ball


def bezier(p0, p1, p2, n=60):
    t = np.linspace(0, 1, n)[:, None]
    return (1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t ** 2 * p2


def build_scene(scene):
    rnd = random.Random(7)
    world_sky(scene)

    floor = pp.add_plane("Floor", 400.0, 400.0, (0, 0, 0))
    floor.data.materials.append(glossy_floor_mat())

    # Arena walls: glowing rails top and bottom (cyan), dashed midline.
    rail = pp.emission_mat("Rail", CYAN, 9.0)
    rail_dim = pp.emission_mat("RailDim", VIOLET, 3.0)
    for sy in (-1, 1):
        y = sy * (FIELD_H / 2 + 4 * U)
        add_cyl_between("Rail", (-FIELD_W / 2 - 0.4, y, 5 * U), (FIELD_W / 2 + 0.4, y, 5 * U), 2.2 * U, rail)
        # low chrome kerb under the rail
        k = pp.add_box("Kerb", (FIELD_W + 0.8, 10 * U, 4 * U), (0, y + sy * 4 * U, 2 * U), bevel=1 * U)
        k.data.materials.append(pp.metal_mat("KerbMat", (0.04, 0.04, 0.06), 0.2))
    for sx in (-1, 1):   # end posts
        for sy in (-1, 1):
            post = pp.add_box("Post", (14 * U, 14 * U, 30 * U), (sx * (FIELD_W / 2 + 0.4), sy * (FIELD_H / 2 + 4 * U), 15 * U), bevel=2 * U)
            post.data.materials.append(pp.metal_mat("PostMat", (0.05, 0.05, 0.07), 0.15))
            cap = pp.add_box("PostCap", (15 * U, 15 * U, 3 * U), (sx * (FIELD_W / 2 + 0.4), sy * (FIELD_H / 2 + 4 * U), 31 * U))
            cap.data.materials.append(pp.emission_mat("PostCapMat", MAGENTA if sx > 0 else CYAN, 8.0))
    dash = pp.emission_mat("Dash", (0.85, 0.85, 1.0), 1.6)
    y = -FIELD_H / 2 + 14 * U
    while y < FIELD_H / 2 - 10 * U:
        d = pp.add_box("Dash", (3 * U, 18 * U, 0.6 * U), (0, y + 9 * U, 0.3 * U))
        d.data.materials.append(dash)
        y += 36 * U

    # Paddles: the player (cyan) near camera, the opponent (magenta) far.
    paddle3d("Player", CYAN, -PX, 0.0, 7.0)
    paddle3d("Opponent", MAGENTA, PX, 0.7, 8.0)

    # Ball mid-flight with a curving trail from the player's paddle face.
    head = np.array([1.6, 1.6, 30 * U])
    tail = np.array([-PX + 0.2, 0.0, 22 * U])
    ctrl = np.array([-1.4, 1.4, 30 * U])
    trail_mesh("Trail", bezier(tail, ctrl, head), 9 * U, trail_mat(BALL, 9.0))
    ball3d(tuple(head), BALL, 11 * U, 40.0)
    # Split shot: a second, fainter ball curving the other way.
    head2 = np.array([0.2, -1.8, 24 * U])
    ctrl2 = np.array([-2.0, -1.2, 24 * U])
    trail_mesh("Trail2", bezier(tail, ctrl2, head2), 8 * U, trail_mat(BALL, 6.0))
    ball3d(tuple(head2), BALL, 10 * U, 25.0)

    # Hit sparks at the paddle face, flying toward the ball.
    for i in range(70):
        c = CYAN if i % 3 else BALL
        a = rnd.uniform(-1.3, 1.3)
        dist = rnd.uniform(0.08, 1.1) ** 1.3
        p = np.array([tail[0] + math.cos(a) * dist * 0.8, tail[1] + math.sin(a) * dist * 1.2, tail[2] + rnd.uniform(-0.1, 0.35) * dist + 0.05])
        r = rnd.uniform(0.8, 2.2) * U * (1.2 - dist * 0.5)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=max(r, 0.4 * U), location=tuple(p))
        s = bpy.context.active_object
        s.scale = (2.6, 1, 1)
        s.rotation_euler.z = a
        s.data.materials.append(pp.emission_mat("Spark%d" % i, c, rnd.uniform(6, 20)))
    # Hit ring on the floor around the impact point.
    bpy.ops.mesh.primitive_torus_add(major_radius=0.45, minor_radius=0.6 * U, location=(tail[0] - 0.05, tail[1], 1 * U))
    ring = bpy.context.active_object
    ring.data.materials.append(pp.emission_mat("HitRing", CYAN, 5.0))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.75, minor_radius=0.35 * U, location=(tail[0] - 0.05, tail[1], 1 * U))
    bpy.context.active_object.data.materials.append(pp.emission_mat("HitRing2", CYAN, 2.0))

    # Distant towers: dark monoliths with neon edge strips, beyond the far end.
    tower_mat = pp.metal_mat("Tower", (0.015, 0.012, 0.025), 0.3)
    for i in range(60):
        ang = rnd.uniform(-0.9, 3.3)
        dist = rnd.uniform(70, 140)
        x, y = math.cos(ang) * dist, math.sin(ang) * dist
        w = rnd.uniform(2.0, 6.0)
        h = rnd.uniform(2.5, 10) * (dist / 100)
        t = pp.add_box("Tower", (w, w * rnd.uniform(0.6, 1.4), h), (x, y, h / 2))
        t.rotation_euler.z = rnd.uniform(0, math.pi)
        t.data.materials.append(tower_mat)
        col = rnd.choice([CYAN, MAGENTA, VIOLET, VIOLET, ORANGE])
        edge = pp.add_box("TowerEdge", (w * 1.01, 0.18, 0.18), (x, y, h * rnd.uniform(0.55, 1.0)))
        edge.rotation_euler.z = t.rotation_euler.z
        edge.data.materials.append(pp.emission_mat("Edge%d" % i, col, rnd.uniform(3, 8)))
        if rnd.random() < 0.5:
            v = pp.add_box("TowerV", (0.14, 0.14, h * 0.8), (x + w / 2 * math.cos(t.rotation_euler.z), y + w / 2 * math.sin(t.rotation_euler.z), h * 0.4))
            v.data.materials.append(pp.emission_mat("EdgeV%d" % i, col, rnd.uniform(2, 6)))

    # Soft fill so the chrome reads: a big dim violet area light high above.
    ld = bpy.data.lights.new("Fill", "AREA")
    ld.energy = 300.0
    ld.size = 14.0
    ld.color = (0.7, 0.6, 1.0)
    lo = bpy.data.objects.new("Fill", ld)
    lo.location = (-2.0, -3.0, 7.0)
    pp.link(lo)


def setup_render(scene, w, h, transparent=False):
    if "cycles" not in bpy.context.preferences.addons:
        bpy.ops.preferences.addon_enable(module="cycles")
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    scene.cycles.glossy_bounces = 3
    scene.cycles.transparent_max_bounces = 8
    scene.cycles.blur_glossy = 1.0           # tames fireflies from the tiny lights
    scene.cycles.sample_clamp_indirect = 8.0
    scene.render.film_transparent = transparent
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.resolution_x = max(16, int(w * PREVIEW))
    scene.render.resolution_y = max(16, int(h * PREVIEW))
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "OPEN_EXR"
    scene.render.image_settings.color_depth = "32"
    scene.render.image_settings.color_mode = "RGBA"


def set_camera(scene, loc, target, lens, shift_y, w, h):
    from mathutils import Vector
    if scene.camera is None:
        cd = bpy.data.cameras.new("Cam")
        cd.clip_end = 500.0
        cam = bpy.data.objects.new("Cam", cd)
        scene.collection.objects.link(cam)
        scene.camera = cam
    cam = scene.camera
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    cam.data.sensor_width = 36.0
    cam.data.sensor_fit = "HORIZONTAL" if w >= h else "VERTICAL"
    cam.data.sensor_height = 36.0
    cam.data.shift_y = shift_y


def render_float(scene, path):
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    os.remove(path)
    return px.reshape(h, w, 4)[::-1].copy()   # rows top-first, linear, premultiplied


# --------------------------------------------------------------------------
# Post: bloom, tone, colour handling

def bloom(rgb, scale):
    """Neon bloom: blurs of the bright parts, tight to wide, added back."""
    bright = np.clip(rgb - 0.9, 0.0, 6.0)
    out = rgb.copy()
    for sigma, k in ((3, 0.35), (10, 0.3), (28, 0.28), (70, 0.22)):
        out += pp.blur(bright, max(1.0, sigma * scale)) * k
    return out


def tonemap(rgb):
    """Soft shoulder so hot neon cores go white instead of clipping flat."""
    return 1.0 - np.exp(-rgb * 1.15)


def to_srgb(lin):
    lin = np.clip(lin, 0.0, 1.0)
    return np.where(lin <= 0.0031308, lin * 12.92, 1.055 * np.power(lin, 1 / 2.4) - 0.055)


def vignette(h, w, strength=0.45):
    yy, xx = np.mgrid[0:h, 0:w]
    dx = (xx / (w - 1) - 0.5) * 2
    dy = (yy / (h - 1) - 0.5) * 2
    r = np.sqrt(dx * dx * 0.7 + dy * dy * 0.9)
    return (1.0 - strength * np.clip(r - 0.35, 0, None) ** 1.5)[..., None]


# --------------------------------------------------------------------------
# Logo

def font(name):
    return bpy.data.fonts.load(os.path.join(REPO, "fonts", name))


def text_obj(body, fnt, size, loc, extrude, offset, mat, align="CENTER", spacing=1.0):
    cu = bpy.data.curves.new("T_" + body, "FONT")
    cu.body = body
    cu.font = fnt
    cu.size = size
    cu.align_x = align
    cu.align_y = "CENTER"
    cu.extrude = extrude
    cu.offset = offset
    cu.space_character = spacing
    cu.bevel_depth = 0.0
    obj = bpy.data.objects.new("T_" + body, cu)
    obj.location = loc
    pp.link(obj)
    obj.data.materials.append(mat)
    return obj


def build_logo(variant):
    """PADDLE PUNK as neon tubes (Neon Sans, the game's title font) on a
    dark chrome backing that follows the letter shapes. Returns the
    bounding box (x0, y0, x1, y1) in Blender units."""
    neon = font("NeonSans.ttf")
    tube_c = pp.neon_tube_mat("LogoCyan", CYAN, 2.6, 0.22)
    tube_m = pp.neon_tube_mat("LogoMagenta", MAGENTA, 2.8, 0.2)
    back = pp.metal_mat("LogoBack", (0.03, 0.03, 0.045), 0.22, (0.3, 0.1, 0.5), 0.02)
    lines = []
    if variant == "stacked":
        lines = [("PADDLE", 0.0, 0.62, tube_c, 1.0), ("PUNK", 0.0, -0.62, tube_m, 1.0)]
    else:   # one line
        lines = [("PADDLE", -1.95, 0.0, tube_c, 1.0), ("PUNK", 2.42, 0.0, tube_m, 1.0)]
    for body, x, y, mat, s in lines:
        text_obj(body, neon, 1.25 * s, (x, y, 0.0), 0.03, 0.012, mat, spacing=1.08)
        text_obj(body, neon, 1.25 * s, (x, y, -0.06), 0.05, 0.05, back, spacing=1.08)   # backing, fattened
    if variant == "line_tag":
        exo = font("Exo2.ttf")
        tag = pp.emission_mat("Tag", MAGENTA, 3.0)
        text_obj("every point counts  ·  one loss ends the game  ·  come back stronger", exo, 0.36,
                 (0.25, -0.95, 0.0), 0.0, 0.004, tag)
    bpy.context.view_layer.update()
    xs, ys = [], []
    for o in bpy.context.scene.objects:
        if o.type == "FONT":
            for c in o.bound_box:
                v = o.matrix_world @ __import__("mathutils").Vector(c)
                xs.append(v.x); ys.append(v.y)
    return min(xs), min(ys), max(xs), max(ys)


def render_logo(variant, tmp):
    """Transparent RGBA (straight alpha, sRGB, 0-1) of the logo, glow baked in."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    x0, y0, x1, y1 = build_logo("line_tag" if variant == "line_tag" else variant)
    pad = 0.5
    w, h = (x1 - x0) + 2 * pad, (y1 - y0) + 2 * pad
    ppu = 300 if variant != "stacked" else 340       # pixels per unit
    setup_render(scene, w * ppu / PREVIEW * PREVIEW, h * ppu, transparent=True)
    scene.render.resolution_x = int(w * ppu * PREVIEW)
    scene.render.resolution_y = int(h * ppu * PREVIEW)
    cd = bpy.data.cameras.new("Cam")
    cd.type = "ORTHO"
    cd.ortho_scale = max(w, h)
    cam = bpy.data.objects.new("Cam", cd)
    cam.location = ((x0 + x1) / 2, (y0 + y1) / 2, 20.0)
    scene.collection.objects.link(cam)
    scene.camera = cam
    # Key light from upper left so the chrome backing gets an edge.
    ld = bpy.data.lights.new("Key", "AREA")
    ld.energy = 2500.0
    ld.size = 6.0
    ld.color = (0.75, 0.7, 1.0)
    lo = bpy.data.objects.new("Key", ld)
    lo.location = (x0 - 2, y1 + 3, 6)
    lo.rotation_euler = (math.radians(-35), math.radians(-25), 0)
    pp.link(lo)
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.0
    scene.world = world
    px = render_float(scene, os.path.join(tmp, "_logo_%s.exr" % variant))
    rgb, a = px[..., :3], px[..., 3:4]
    s = scene.render.resolution_x / 2000.0
    bright = np.clip(rgb - 0.9, 0, 6)
    glow = pp.blur(bright, max(1, 6 * s)) * 0.5 + pp.blur(bright, max(1, 22 * s)) * 0.45 + pp.blur(bright, max(1, 55 * s)) * 0.3
    col = rgb + glow
    ga = np.clip(glow.max(axis=2, keepdims=True) * 0.9, 0, 1)
    alpha = np.clip(np.maximum(a, ga), 0, 1)
    col = tonemap(col)
    straight = np.where(alpha > 1e-4, col / np.maximum(alpha, 1e-4), 0)
    out = np.concatenate([to_srgb(np.clip(straight, 0, 1)), alpha], axis=2)
    return out


# --------------------------------------------------------------------------
# Compose and save

def save_rgba(arr, path, size=None):
    from PIL import Image
    os.makedirs(os.path.dirname(path), exist_ok=True)
    mode = "RGBA" if arr.shape[2] == 4 else "RGB"
    im = Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8), mode)
    if size is not None and im.size != size:
        im = im.resize(size, Image.LANCZOS)
    im.save(path, optimize=True)
    print("wrote", path, im.size)


def place_logo(base, logo, cx, cy, wfrac):
    """Alpha-composite logo (sRGB straight RGBA) onto base (sRGB RGB), with a
    soft dark backdrop behind it so it reads on the busy scene."""
    from PIL import Image
    H, W = base.shape[:2]
    lw = int(W * wfrac)
    lh = int(logo.shape[0] * lw / logo.shape[1])
    if lh > H * 0.9:
        lh = int(H * 0.9)
        lw = int(logo.shape[1] * lh / logo.shape[0])
    im = Image.fromarray((logo * 255).astype(np.uint8), "RGBA").resize((lw, lh), Image.LANCZOS)
    lg = np.asarray(im).astype(np.float32) / 255.0
    x0 = int(cx * W - lw / 2)
    y0 = int(cy * H - lh / 2)
    # backdrop: blurred logo alpha, darkens the scene behind
    mask = np.zeros((H, W), np.float32)
    ys0, ys1 = max(0, y0), min(H, y0 + lh)
    xs0, xs1 = max(0, x0), min(W, x0 + lw)
    mask[ys0:ys1, xs0:xs1] = lg[ys0 - y0:ys1 - y0, xs0 - x0:xs1 - x0, 3]
    shade = np.clip(pp.blur(mask[..., None], max(2, lw * 0.03))[..., 0] * 1.6, 0, 0.75)
    out = base * (1 - shade[..., None])
    a = lg[ys0 - y0:ys1 - y0, xs0 - x0:xs1 - x0, 3:4]
    out[ys0:ys1, xs0:xs1] = out[ys0:ys1, xs0:xs1] * (1 - a) + lg[ys0 - y0:ys1 - y0, xs0 - x0:xs1 - x0, :3] * a
    return out


_scene_ready = False
_logos = {}


def get_logo(variant, tmp):
    if variant not in _logos:
        _logos[variant] = render_logo(variant, tmp)
    return _logos[variant]


def render_format(key, out_dir, tmp):
    global _scene_ready
    f = FORMATS[key]
    if "logo_only" in f:
        variant, (w, h) = f["logo_only"]
        logo = get_logo(variant, tmp)
        canvas = np.zeros((int(h * PREVIEW), int(w * PREVIEW), 4), np.float32)
        H, W = canvas.shape[:2]
        from PIL import Image
        lw = int(W * 0.94)
        lh = int(logo.shape[0] * lw / logo.shape[1])
        if lh > H * 0.94:
            lh = int(H * 0.94); lw = int(logo.shape[1] * lh / logo.shape[0])
        im = Image.fromarray((logo * 255).astype(np.uint8), "RGBA").resize((lw, lh), Image.LANCZOS)
        y0, x0 = (H - lh) // 2, (W - lw) // 2
        canvas[y0:y0 + lh, x0:x0 + lw] = np.asarray(im).astype(np.float32) / 255.0
        for path, s in f["out"]:
            save_rgba(canvas, os.path.join(out_dir, path))
        return
    if not _scene_ready:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        build_scene(bpy.context.scene)
        _scene_ready = True
    scene = bpy.context.scene
    w, h = f["size"]
    setup_render(scene, w, h)
    set_camera(scene, w=w, h=h, **f["cam"])
    px = render_float(scene, os.path.join(tmp, "_scene_%s.exr" % key))
    rgb = px[..., :3]
    scale = rgb.shape[1] / 1920.0
    rgb = bloom(rgb, scale)
    rgb = tonemap(rgb) * vignette(*rgb.shape[:2])
    if f.get("dim"):
        # Page backgrounds sit behind text: darker, a little desaturated.
        lum = rgb.mean(axis=2, keepdims=True)
        rgb = (rgb * 0.75 + lum * 0.25) * f["dim"]
    img = to_srgb(rgb)
    if f["logo"]:
        variant, cx, cy, wf = f["logo"]
        img = place_logo(img, get_logo(variant, tmp), cx, cy, wf)
    for path, s in f["out"]:
        size = (int(w * s), int(h * s)) if PREVIEW >= 1.0 else None
        save_rgba(img, os.path.join(out_dir, path), size)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    out = os.path.abspath(argv[0] if argv else "key_art_out")
    keys = argv[1:] or list(FORMATS)
    tmp = os.path.join(out, "_tmp")
    os.makedirs(tmp, exist_ok=True)
    # Logos first: each renders in a fresh scene, the arena is built once after.
    for k in keys:
        f = FORMATS[k]
        v = f["logo_only"][0] if "logo_only" in f else (f["logo"][0] if f["logo"] else None)
        if v:
            get_logo(v, tmp)
    for k in keys:
        render_format(k, out, tmp)
    try:
        os.rmdir(tmp)
    except OSError:
        pass


if __name__ == "__main__":
    main()
