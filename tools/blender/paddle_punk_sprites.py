"""Paddle Punk: Blender test renders (paddle, ball, opponent, background).

A TEST of pre-rendered 3D art next to the code-drawn look. Nothing in the
game uses these files yet.

Run with Blender 4.2+ (tested on 5.3.1), no window needed:
    blender -b -P tools/blender/paddle_punk_sprites.py -- <out dir> [what ...]
or with the `bpy` module from PyPI (pip install bpy):
    python tools/blender/paddle_punk_sprites.py <out dir> [what ...]
`what` picks parts to render: paddle ball opponent background (default: all),
or arena_floor, the floor the game uses (render it into assets/art/).

Every sprite is rendered top-down with an orthographic camera on a
transparent background, then given the game's neon glow in numpy (so the
glow lives in the PNG's alpha and sits on any background). Sizes follow the
game: 1 Blender unit = 1 game pixel, PNGs are SCALE x the game size.
Animations are packed into horizontal sprite sheets (one row of frames)
plus a .json with the frame size, ready for Godot's AnimatedSprite2D or an
AtlasTexture.

Colours are copied from main.gd / opponents.gd. All art here is made from
primitives and procedural shaders in this file: no outside or AI assets.
"""

import json
import math
import os
import sys

import bpy
import numpy as np

SCALE = float(os.environ.get("PP_SCALE", 3))   # PNG pixels per game pixel (3 = sharp up to 1440p, fine at 4K)
SAMPLES = 48              # Cycles samples per frame (denoised)
BG_LIGHT = 1.8e7          # background key light, W (raise or lower if the floor is too dark or bright)

# Palette (main.gd)
COLOR_BG = (0.02, 0.01, 0.05)
COLOR_PLAYER = (0.2, 0.95, 1.0)      # cyan
COLOR_BALL = (1.0, 0.95, 0.55)       # warm yellow
COLOR_HYDRA = (1.0, 0.45, 0.15)      # The Hydra's orange (as drawn in game)
COLOR_GOLD = (1.0, 0.85, 0.3)        # boss crown
FLOOR_TINT = (0.65, 0.4, 1.0)        # floors 3-4 tint (violet)

# Game sizes (main.gd / paddle.gd)
FIELD = (1152, 648)
PADDLE = (16, 100)
BALL = 14


# --------------------------------------------------------------------------
# Scene setup

def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "cycles" not in bpy.context.preferences.addons:
        bpy.ops.preferences.addon_enable(module="cycles")
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"   # keep the neon saturated (AgX greys it)
    scene.view_settings.look = "None"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    world = bpy.data.worlds.new("World")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (*COLOR_BG, 1.0)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    scene.world = world
    return scene


def camera(scene, width, height, center=(0.0, 0.0)):
    """Top-down orthographic camera framing width x height game pixels."""
    cam_data = bpy.data.cameras.new("Cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = max(width, height)
    cam_data.clip_end = 2000.0
    cam = bpy.data.objects.new("Cam", cam_data)
    cam.location = (center[0], center[1], 500.0)
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.resolution_x = int(width * SCALE)
    scene.render.resolution_y = int(height * SCALE)
    scene.render.resolution_percentage = 100
    return cam


def studio_lights(scene, size=200.0):
    """A soft box above (only seen in reflections) and a key light from the
    top left, so metal edges catch a highlight."""
    box = add_plane("Softbox", size * 3, size * 3, (0, 0, 300))
    box.rotation_euler = (math.pi, 0, 0)           # face down
    box.data.materials.append(emission_mat("SoftboxMat", (0.55, 0.5, 0.75), 1.2))
    box.visible_camera = False
    key = bpy.data.lights.new("Key", "AREA")
    key.energy = 900000.0
    key.size = size
    key_obj = bpy.data.objects.new("Key", key)
    key_obj.location = (-size * 1.5, size * 1.5, 400)
    key_obj.rotation_euler = (math.radians(-35), math.radians(-30), 0)
    scene.collection.objects.link(key_obj)


# --------------------------------------------------------------------------
# Meshes and materials

def link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def add_plane(name, w, h, loc):
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (w, h, 1.0)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)   # object coords = game px
    return obj


def add_box(name, size, loc, bevel=0.0, segments=4):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.limit_method = "NONE"
    bpy.ops.object.shade_smooth()
    return obj


def add_capsule(name, length, radius, loc, segments=32):
    """A tube along Y with round ends (the lit core of a paddle)."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=16, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    # Stretch the middle ring outward: move every vertex past the equator.
    half = (length - 2 * radius) / 2.0
    for v in obj.data.vertices:
        v.co.y += half if v.co.y > 1e-4 else (-half if v.co.y < -1e-4 else 0.0)
    bpy.ops.object.shade_smooth()
    return obj


def boolean_cut(target, cutter):
    mod = target.modifiers.new("Cut_" + cutter.name, "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.object = cutter
    mod.solver = "EXACT"
    cutter.hide_render = True
    cutter.hide_viewport = True


def emission_mat(name, color, strength):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1.0)
    em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs[0], out.inputs[0])
    return mat


def neon_tube_mat(name, color, strength=1.0, core=0.55):
    """A lit tube: white-hot where it faces the camera, its own colour at
    the edges (the code-drawn paddle's pale core line, in 3D)."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.5
    inv = nt.nodes.new("ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1.0
    nt.links.new(lw.outputs["Facing"], inv.inputs[1])
    pw = nt.nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = 6.0
    nt.links.new(inv.outputs[0], pw.inputs[0])
    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = core
    nt.links.new(pw.outputs[0], mul.inputs[0])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.inputs["A"].default_value = (*color, 1.0)
    mix.inputs["B"].default_value = (1.0, 1.0, 1.0, 1.0)
    nt.links.new(mul.outputs[0], mix.inputs["Factor"])
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = strength
    nt.links.new(mix.outputs["Result"], em.inputs["Color"])
    nt.links.new(em.outputs[0], out.inputs[0])
    mat["strength_node"] = em.name
    return mat


def metal_mat(name, color=(0.06, 0.06, 0.09), rough=0.25, tint=None, tint_strength=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = 1.0
    bsdf.inputs["Roughness"].default_value = rough
    if tint is not None:
        bsdf.inputs["Emission Color"].default_value = (*tint, 1.0)
        bsdf.inputs["Emission Strength"].default_value = tint_strength
    return mat


def gold_mat(name, glow=0.6):
    return metal_mat(name, COLOR_GOLD, 0.2, COLOR_GOLD, glow)


def set_strength(mat, value):
    mat.node_tree.nodes[mat["strength_node"]].inputs["Strength"].default_value = value


# --------------------------------------------------------------------------
# Rendering and the neon glow

def render_rgba(scene, path):
    """Renders the scene, returns premultiplied float RGBA (rows top-first)."""
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    px = px.reshape(h, w, 4)[::-1]           # Blender stores rows bottom-first
    px[..., :3] *= px[..., 3:4]              # straight -> premultiplied
    return px


def _box_blur(a, r, axis):
    if r < 1:
        return a
    pad = [(0, 0)] * a.ndim
    pad[axis] = (r + 1, r)
    c = np.cumsum(np.pad(a, pad), axis=axis)
    n = a.shape[axis]
    hi = np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis=axis)
    lo = np.take(c, np.arange(0, n), axis=axis)
    return (hi - lo) / (2 * r + 1)


def blur(a, sigma):
    """Gaussian-ish blur: three box blurs along each axis."""
    r = max(1, int(round(sigma * 0.85)))
    for _ in range(3):
        a = _box_blur(a, r, 0)
        a = _box_blur(a, r, 1)
    return a


def add_glow(px, spread_game_px=22.0, strength=1.4):
    """The game's neon glow (main.gd _draw_glow_rect: ~22 px soft halo),
    baked in: two blurs (tight + wide) of the bright parts, added on top.
    The glow raises alpha too, so it stays visible on any background."""
    rgb = px[..., :3]
    bright = np.clip(rgb - 0.15, 0.0, None)
    s = spread_game_px * SCALE
    glow = blur(bright, s * 0.18) * 0.6 + blur(bright, s * 0.45) * 0.9
    glow *= strength
    out = px.copy()
    out[..., :3] = rgb + glow * (1.0 - px[..., 3:4] * 0.5)
    glow_a = np.clip(glow.max(axis=2) * 1.3, 0.0, 1.0)
    out[..., 3] = np.clip(np.maximum(px[..., 3], glow_a), 0.0, 1.0)
    return out


def save_png(px, path):
    """Writes premultiplied float RGBA (rows top-first) as a straight-alpha PNG."""
    h, w = px.shape[:2]
    a = px[..., 3:4]
    straight = px.copy()
    straight[..., :3] = np.where(a > 1e-4, px[..., :3] / np.maximum(a, 1e-4), 0.0)
    straight = np.clip(straight, 0.0, 1.0)
    img = bpy.data.images.new(os.path.basename(path), w, h, alpha=True)
    img.pixels.foreach_set(straight[::-1].ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    print("wrote", path)


def save_sheet(frames, path, fps):
    """Packs frames left to right into one PNG, plus a .json for Godot."""
    sheet = np.concatenate(frames, axis=1)
    save_png(sheet, path)
    h, w = frames[0].shape[:2]
    meta = {"frame_width": w, "frame_height": h, "frames": len(frames), "fps": fps,
            "scale": SCALE, "note": "One row, left to right. Size is in PNG pixels; divide by scale for game pixels."}
    with open(os.path.splitext(path)[0] + ".json", "w") as f:
        json.dump(meta, f, indent=2)


# --------------------------------------------------------------------------
# The pieces

def build_paddle(color, name, tube_strength=1.0, core=0.3):
    """A main paddle: a dark chrome housing with a lit tube set in it and
    caps on both ends. Same footprint as the game's 16 x 100 rect."""
    w, h = PADDLE
    housing = add_box(name + "Housing", (w, h, 6.0), (0, 0, 0), bevel=2.5)
    housing.data.materials.append(metal_mat(name + "Chrome", tint=color, tint_strength=0.04))
    # Channel the tube sits in.
    channel = add_box(name + "Channel", (w - 5.0, h - 14.0, 10.0), (0, 0, 4.0), bevel=2.0)
    boolean_cut(housing, channel)
    tube_mat = neon_tube_mat(name + "Tube", color, tube_strength, core)
    tube = add_capsule(name + "Tube", h - 15.0, (w - 6.0) / 2.0, (0, 0, 2.0))
    tube.scale.z = 0.8
    tube.data.materials.append(tube_mat)
    # Caps: small bright pins at each end, like the tube's electrodes.
    for sgn in (-1, 1):
        cap = add_box(name + "Cap", (w - 6.0, 3.0, 2.0), (0, sgn * (h / 2.0 - 3.5), 3.2), bevel=0.8, segments=2)
        cap.data.materials.append(metal_mat(name + "CapMat", (0.5, 0.5, 0.55), 0.15))
    return housing, tube, tube_mat


def render_paddle(out):
    scene = reset_scene()
    studio_lights(scene)
    build_paddle(COLOR_PLAYER, "Player")
    camera(scene, 64, 160)
    px = render_rgba(scene, os.path.join(out, "_raw_paddle.png"))
    save_png(add_glow(px), os.path.join(out, "paddle_player.png"))
    # Hit flash: brighter tube, wider glow (main.gd flash brightens toward white).
    frames = []
    tube_mat = bpy.data.materials["PlayerTube"]
    for k in [1.0, 0.75, 0.5, 0.3, 0.15, 0.0]:
        set_strength(tube_mat, 1.0 + 1.5 * k)
        px = render_rgba(scene, os.path.join(out, "_raw_paddle_hit.png"))
        frames.append(add_glow(px, 22.0 + 12.0 * k, 1.4 + 0.8 * k))
    save_sheet(frames, os.path.join(out, "paddle_player_hit_sheet.png"), 30)


def render_ball(out):
    """The ball: a glowing sphere, white-hot centre, with a dark band that
    turns with spin (main.gd draws a rotating stripe). 12-frame spin sheet."""
    scene = reset_scene()
    studio_lights(scene, 60.0)
    r = BALL / 2.0
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=r, location=(0, 0, 0))
    ball = bpy.context.active_object
    bpy.ops.object.shade_smooth()
    mat = neon_tube_mat("Ball", COLOR_BALL, 1.0, core=0.25)
    # Dark band: where |object z| is small the emission is cut.
    nt = mat.node_tree
    em = nt.nodes[mat["strength_node"]]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Object"], sep.inputs[0])
    ab = nt.nodes.new("ShaderNodeMath")
    ab.operation = "ABSOLUTE"
    nt.links.new(sep.outputs["Z"], ab.inputs[0])
    band = nt.nodes.new("ShaderNodeMapRange")
    band.inputs["From Min"].default_value = r * 0.12
    band.inputs["From Max"].default_value = r * 0.28
    band.inputs["To Min"].default_value = 0.15
    band.inputs["To Max"].default_value = 1.0
    nt.links.new(ab.outputs[0], band.inputs["Value"])
    nt.links.new(band.outputs[0], em.inputs["Strength"])
    ball.data.materials.append(mat)
    camera(scene, 48, 48)

    # Plain ball (no spin): band turned edge-on to the camera is hidden in the
    # bright centre, so render with the band facing away instead.
    ball.rotation_euler = (0, 0, 0)
    band.inputs["To Min"].default_value = 1.0
    px = render_rgba(scene, os.path.join(out, "_raw_ball.png"))
    save_png(add_glow(px, 18.0, 1.0), os.path.join(out, "ball.png"))

    band.inputs["To Min"].default_value = 0.15
    frames = []
    n = 12
    for i in range(n):
        a = 2 * math.pi * i / n
        ball.rotation_mode = "XYZ"                        # tilt first, then turn about the view axis
        ball.rotation_euler = (math.radians(75), 0, a)   # band seen at a tilt, turning
        px = render_rgba(scene, os.path.join(out, "_raw_ball_spin.png"))
        frames.append(add_glow(px, 18.0, 1.0))
    save_sheet(frames, os.path.join(out, "ball_spin_sheet.png"), 24)


def render_opponent(out):
    """The Hydra (boss): orange paddle with its mark (forked heads) cut into
    it and a gold crown of spikes on the back edge (marks.gd). 8-frame
    pulse sheet."""
    scene = reset_scene()
    studio_lights(scene)
    housing, tube, tube_mat = build_paddle(COLOR_HYDRA, "Hydra", 1.0, 0.12)
    w, h = PADDLE
    # The mark: three grooves fanning from the back to the face.
    for sgn in (-1.0, 0.0, 1.0):
        x0, y0 = w / 2.0 - 3.0, 0.0                  # back (the AI's back is +x)
        x1, y1 = -w / 2.0 + 2.0, sgn * h * 0.3       # face
        length = math.hypot(x1 - x0, y1 - y0) + 2.0
        cut = add_box("Groove", (length, 2.4, 12.0), ((x0 + x1) / 2, (y0 + y1) / 2, 4.0))
        cut.rotation_euler.z = math.atan2(y1 - y0, x1 - x0)
        boolean_cut(tube, cut)
        groove_h = add_box("GrooveH", (length, 2.4, 12.0), ((x0 + x1) / 2, (y0 + y1) / 2, 4.0))
        groove_h.rotation_euler.z = cut.rotation_euler.z
        boolean_cut(housing, groove_h)
    # Crown: five gold spikes off the back edge.
    gold = gold_mat("Gold")
    for i in range(5):
        y = -h / 2.0 + h * (i + 0.5) / 5.0
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=4.0, radius2=0.0, depth=8.0,
                                        location=(w / 2.0 + 3.5, y, 0.5))
        spike = bpy.context.active_object
        spike.rotation_euler = (0, math.radians(90), 0)
        spike.scale.y = 1.0
        spike.data.materials.append(gold)
    camera(scene, 72, 160)
    px = render_rgba(scene, os.path.join(out, "_raw_hydra.png"))
    save_png(add_glow(px), os.path.join(out, "opponent_hydra.png"))
    frames = []
    n = 8
    for i in range(n):
        p = 0.5 - 0.5 * math.cos(2 * math.pi * i / n)   # 0 -> 1 -> 0
        set_strength(tube_mat, 0.85 + 0.6 * p)
        gold.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 0.4 + 1.2 * p
        px = render_rgba(scene, os.path.join(out, "_raw_hydra_pulse.png"))
        frames.append(add_glow(px, 22.0, 0.8 + 0.4 * p))
    save_sheet(frames, os.path.join(out, "opponent_hydra_pulse_sheet.png"), 12)


def floor_mat(glow_seams=True):
    """Dark metal floor tiles on the game's 48 px grid, with faint glowing
    seams in the floor tint, and a little per-tile roughness change.
    glow_seams=False: the seams are dark grooves instead (the game draws its
    own grid on top, in each floor's colour)."""
    mat = bpy.data.materials.new("Floor")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.012, 0.01, 0.022, 1.0)
    bsdf.inputs["Metallic"].default_value = 0.85
    tc = nt.nodes.new("ShaderNodeTexCoord")
    # Seam mask from object coordinates (game pixels): distance to the
    # nearest grid line, centred on the field like main.gd's grid.
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Object"], sep.inputs[0])

    def seam(axis_out, offset):
        add = nt.nodes.new("ShaderNodeMath")
        add.operation = "ADD"
        add.inputs[1].default_value = offset
        nt.links.new(axis_out, add.inputs[0])
        pp = nt.nodes.new("ShaderNodeMath")
        pp.operation = "PINGPONG"
        pp.inputs[1].default_value = 24.0                 # half the 48 px step
        nt.links.new(add.outputs[0], pp.inputs[0])
        return pp

    sx = seam(sep.outputs["X"], 24.0)    # lines at x = 24 + 48k (main.gd)
    sy = seam(sep.outputs["Y"], 0.0)     # lines through the centre row
    mn = nt.nodes.new("ShaderNodeMath")
    mn.operation = "MINIMUM"
    nt.links.new(sx.outputs[0], mn.inputs[0])
    nt.links.new(sy.outputs[0], mn.inputs[1])
    line = nt.nodes.new("ShaderNodeMapRange")              # 1 on a seam, 0 off it
    line.inputs["From Min"].default_value = 0.4
    line.inputs["From Max"].default_value = 1.2
    line.inputs["To Min"].default_value = 1.0
    line.inputs["To Max"].default_value = 0.0
    nt.links.new(mn.outputs[0], line.inputs["Value"])
    em_mul = nt.nodes.new("ShaderNodeMath")
    em_mul.operation = "MULTIPLY"
    em_mul.inputs[1].default_value = 0.07
    nt.links.new(line.outputs[0], em_mul.inputs[0])
    bsdf.inputs["Emission Color"].default_value = (*FLOOR_TINT, 1.0)
    nt.links.new(em_mul.outputs[0], bsdf.inputs["Emission Strength"])
    # Per-tile roughness: a cell noise snapped to the grid.
    shift = nt.nodes.new("ShaderNodeVectorMath")         # tiles line up with the seams
    shift.operation = "ADD"
    shift.inputs[1].default_value = (24.0, 0.0, 0.0)
    nt.links.new(tc.outputs["Object"], shift.inputs[0])
    vm = nt.nodes.new("ShaderNodeVectorMath")
    vm.operation = "SCALE"
    vm.inputs["Scale"].default_value = 1.0 / 48.0
    nt.links.new(shift.outputs[0], vm.inputs[0])
    vor = nt.nodes.new("ShaderNodeTexWhiteNoise")
    snap = nt.nodes.new("ShaderNodeVectorMath")
    snap.operation = "FLOOR"
    nt.links.new(vm.outputs[0], snap.inputs[0])
    nt.links.new(snap.outputs[0], vor.inputs["Vector"])
    rough = nt.nodes.new("ShaderNodeMapRange")
    rough.inputs["To Min"].default_value = 0.2
    rough.inputs["To Max"].default_value = 0.55
    nt.links.new(vor.outputs["Value"], rough.inputs["Value"])
    nt.links.new(rough.outputs[0], bsdf.inputs["Roughness"])
    # ...and a slightly different shade of metal per tile.
    shade = nt.nodes.new("ShaderNodeMix")
    shade.data_type = "RGBA"
    shade.inputs["A"].default_value = (0.03, 0.025, 0.05, 1.0)
    shade.inputs["B"].default_value = (0.08, 0.065, 0.12, 1.0)
    nt.links.new(vor.outputs["Value"], shade.inputs["Factor"])
    nt.links.new(shade.outputs["Result"], bsdf.inputs["Base Color"])
    if not glow_seams:
        for lk in list(bsdf.inputs["Emission Strength"].links):
            nt.links.remove(lk)
        bsdf.inputs["Emission Strength"].default_value = 0.0
        groove = nt.nodes.new("ShaderNodeMix")
        groove.data_type = "RGBA"
        groove.inputs["B"].default_value = (0.004, 0.003, 0.008, 1.0)
        nt.links.new(line.outputs[0], groove.inputs["Factor"])
        nt.links.new(shade.outputs["Result"], groove.inputs["A"])
        nt.links.new(groove.outputs["Result"], bsdf.inputs["Base Color"])
    # Fine brushed scratches for the metal.
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 0.6
    noise.inputs["Detail"].default_value = 8.0
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (0.05, 1.0, 1.0)
    nt.links.new(tc.outputs["Object"], mp.inputs[0])
    nt.links.new(mp.outputs[0], noise.inputs["Vector"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.08
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs[0], bsdf.inputs["Normal"])
    return mat


def render_background(out):
    """The arena floor, 1152 x 648: tiles, bolts at every other crossing,
    glowing rails top and bottom, an inlaid midline. Lit from above with a
    soft pool of light in the centre (the vignette comes from the light)."""
    scene = reset_scene()
    scene.render.film_transparent = False
    W, H = FIELD
    floor = add_plane("Floor", W, H, (0, 0, 0))
    floor.data.materials.append(floor_mat())
    # Bolts.
    bolt_mat = metal_mat("Bolt", (0.5, 0.48, 0.6), 0.25)
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=2.6, depth=1.6, location=(0, 0, -100))
    bolt_src = bpy.context.active_object
    bolt_src.data.materials.append(bolt_mat)
    x0 = -W / 2.0 + 24.0
    for i in range(0, 24, 2):
        for j in range(-6, 7, 2):
            b = bolt_src.copy()
            b.location = (x0 + i * 48.0, j * 48.0, 0.5)
            link(b)
    bpy.data.objects.remove(bolt_src)
    # Rails: dark housings with a lit strip (the walls the ball bounces off).
    rail_tube = neon_tube_mat("Rail", FLOOR_TINT, 1.0, core=0.25)
    for sgn in (-1, 1):
        y = sgn * (H / 2.0 - 5.0)
        housing = add_box("Rail", (W + 20, 12.0, 6.0), (0, y, 3.0), bevel=2.0)
        housing.data.materials.append(metal_mat("RailMetal", tint=FLOOR_TINT, tint_strength=0.03))
        strip = add_capsule("RailStrip", W + 10, 2.5, (0, y, 6.0))
        strip.rotation_euler.z = math.pi / 2
        strip.data.materials.append(rail_tube)
    # Midline: a thin inlaid strip, dim like the game's 12% white line.
    mid = add_box("Midline", (2.0, H - 20, 0.6), (0, 0, 0.3))
    mid.data.materials.append(emission_mat("MidlineMat", (0.92, 0.92, 0.98), 0.1))
    # Light: a soft key from above, strongest in the middle.
    spot = bpy.data.lights.new("Pool", "SPOT")
    spot.energy = BG_LIGHT
    spot.spot_size = math.radians(95)
    spot.spot_blend = 1.0
    spot.shadow_soft_size = 200.0
    spot.color = (0.85, 0.8, 1.0)
    sp = bpy.data.objects.new("Pool", spot)
    sp.location = (0, 0, 650)
    link(sp)
    box = add_plane("Softbox", W * 0.8, H * 0.8, (0, 0, 400))
    box.rotation_euler = (math.pi, 0, 0)
    box.data.materials.append(emission_mat("SoftboxMat", (0.5, 0.45, 0.8), 0.35))
    box.visible_camera = False
    camera(scene, W, H)
    scene.cycles.samples = 64
    px = render_rgba(scene, os.path.join(out, "_raw_background.png"))
    px[..., 3] = 1.0
    # Neon bleed from the rails and seams, as in the game.
    save_png(add_glow(px, 14.0, 0.6), os.path.join(out, "background_arena.png"))


ARENA_LIGHT = 7.0e6        # the in-game floor: dimmer than the test background


def render_arena_floor(out):
    """The floor the game draws under its grid (main.gd _draw_background):
    tiles, grooves and bolts only, kept dark so the ball stays the brightest
    thing on screen. No rails, midline or coloured seams: the game draws
    those itself in the floor's colour. Saved as lossless WebP."""
    scene = reset_scene()
    scene.render.film_transparent = False
    W, H = FIELD
    floor = add_plane("Floor", W, H, (0, 0, 0))
    floor.data.materials.append(floor_mat(glow_seams=False))
    bolt_mat = metal_mat("Bolt", (0.35, 0.33, 0.42), 0.3)
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=2.2, depth=1.4, location=(0, 0, -100))
    bolt_src = bpy.context.active_object
    bolt_src.data.materials.append(bolt_mat)
    x0 = -W / 2.0 + 24.0
    for i in range(0, 24, 2):
        for j in range(-6, 7, 2):
            b = bolt_src.copy()
            b.location = (x0 + i * 48.0, j * 48.0, 0.5)
            link(b)
    bpy.data.objects.remove(bolt_src)
    spot = bpy.data.lights.new("Pool", "SPOT")
    spot.energy = ARENA_LIGHT
    spot.spot_size = math.radians(95)
    spot.spot_blend = 1.0
    spot.shadow_soft_size = 200.0
    spot.color = (0.8, 0.78, 1.0)
    sp = bpy.data.objects.new("Pool", spot)
    sp.location = (0, 0, 650)
    link(sp)
    box = add_plane("Softbox", W * 0.8, H * 0.8, (0, 0, 400))
    box.rotation_euler = (math.pi, 0, 0)
    box.data.materials.append(emission_mat("SoftboxMat", (0.5, 0.45, 0.8), 0.2))
    box.visible_camera = False
    camera(scene, W, H)
    scene.cycles.samples = 64
    scene.render.image_settings.file_format = "WEBP"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.image_settings.quality = 100       # 100 = lossless WebP (no JPEG noise in the dark tiles)
    scene.render.filepath = os.path.join(out, "arena_floor.webp")
    bpy.ops.render.render(write_still=True)
    print("wrote", scene.render.filepath)


PARTS = {"arena_floor": render_arena_floor, "paddle": render_paddle, "ball": render_ball, "opponent": render_opponent, "background": render_background}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    out = os.path.abspath(argv[0] if argv else "blender_out")
    os.makedirs(out, exist_ok=True)
    for name in (argv[1:] or [p for p in PARTS if p != "arena_floor"]):
        PARTS[name](out)
    for f in os.listdir(out):
        if f.startswith("_raw_"):
            os.remove(os.path.join(out, f))


if __name__ == "__main__":
    main()
