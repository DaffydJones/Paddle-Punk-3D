"""Paddle Punk: Blender-rendered menu and HUD art.

Renders the pieces the menus are built from (Dave, Dec 16 2026: visuals
come from Blender; text stays code-drawn so it's crisp):

    ui_panel.png, ui_panel_hot.png, ui_panel_press.png
        9-slice card / button frames: chamfered gunmetal plate, chrome
        bevel, a white neon tube round the edge, bright corner notches.
        White so the game tints them per button (StyleBoxTexture modulate).
        Normal / hover-focus / pressed.
    ui_hud.png      9-slice dark glass plate with a chrome rim (HUD labels)
    ui_slider.png   9-slice slider track (a groove with a lit strip)
    ui_grabber.png, ui_grabber_hot.png   slider knob
    ui_rule.png     a short neon rail with chrome end caps (under titles)
    title_plate.png the marquee behind "PADDLE PUNK" (two paddles, a ball)
    menu_backdrop.webp 3456 x 1944: a metal floor running to a neon horizon
    menu_frame.png  1152 x 648 overlay: chrome corner brackets and rails

Run (Blender 4.2+, or `pip install bpy` with Python 3.13):
    blender -b -P tools/blender/ui_art.py -- assets/art/ui [part ...]
    python tools/blender/ui_art.py assets/art/ui [part ...]
Parts: panel hud slider rule title backdrop frame (default: all).
The backdrop takes a minute or two on 4 cores; the rest take seconds.

Uses the helpers in paddle_punk_sprites.py. Everything is built from
primitives and procedural shaders: no outside or AI-made assets.
The 9-slice margins the game uses are in ui_style.gd (ART_* constants):
change PANEL_PAD / PANEL_CORNER here and there together.
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy          # noqa: E402
import bmesh        # noqa: E402
import numpy as np  # noqa: E402

import paddle_punk_sprites as S   # noqa: E402

WHITE = (1.0, 1.0, 1.0)
PANEL = 72            # panel body size (game px); the game stretches the middle
PANEL_PAD = 10        # glow room round the body (StyleBoxTexture expand margin)
PANEL_CORNER = 9      # chamfer size


# --------------------------------------------------------------------------
# Geometry

def chamfer_outline(w, h, c):
    """Corners of a w x h rectangle with c-sized 45 degree corner cuts,
    centred on the origin, counter-clockwise."""
    x, y = w / 2.0, h / 2.0
    return [(-x + c, -y), (x - c, -y), (x, -y + c), (x, y - c),
            (x - c, y), (-x + c, y), (-x, y - c), (-x, -y + c)]


def chamfer_plate(name, w, h, c, depth, z=0.0, bevel=1.2):
    """An extruded chamfered plate, top face at z."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    top = [bm.verts.new((px, py, z)) for px, py in chamfer_outline(w, h, c)]
    bot = [bm.verts.new((px, py, z - depth)) for px, py in chamfer_outline(w, h, c)]
    bm.faces.new(top)
    bm.faces.new(list(reversed(bot)))
    n = len(top)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([bot[i], bot[j], top[j], top[i]])
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    S.link(obj)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
        mod.limit_method = "ANGLE"
    for p in obj.data.polygons:
        p.use_smooth = False
    return obj


def tube_path(name, points, radius, z, closed=True):
    """A round neon tube along a polyline (a bevelled curve)."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = radius
    cu.bevel_resolution = 4
    sp = cu.splines.new("POLY")
    sp.points.add(len(points) - 1)
    for i, (px, py) in enumerate(points):
        sp.points[i].co = (px, py, z, 1.0)
    sp.use_cyclic_u = closed
    obj = bpy.data.objects.new(name, cu)
    S.link(obj)
    return obj


def brushed_metal(name, base=(0.05, 0.05, 0.07), rough=0.35, glow=0.0):
    """Dark gunmetal with fine brushed streaks; `glow` lifts it (the
    pressed state, tinted in game)."""
    mat = S.metal_mat(name, base, rough)
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (0.04, 1.2, 1.0)
    nt.links.new(tc.outputs["Object"], mp.inputs[0])
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 1.5
    noise.inputs["Detail"].default_value = 10.0
    nt.links.new(mp.outputs[0], noise.inputs["Vector"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.12
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs[0], bsdf.inputs["Normal"])
    if glow > 0.0:
        bsdf.inputs["Emission Color"].default_value = (1.0, 1.0, 1.0, 1.0)
        bsdf.inputs["Emission Strength"].default_value = glow
    return mat


def ui_lights(scene, size):
    """Studio light for small UI pieces: a soft box overhead and a key from
    the top left (the bevels catch it), scaled to the piece."""
    box = S.add_plane("Softbox", size * 4, size * 4, (0, 0, size * 3))
    box.rotation_euler = (math.pi, 0, 0)
    box.data.materials.append(S.emission_mat("SoftboxMat", (0.55, 0.55, 0.7), 0.25))
    box.visible_camera = False
    key = bpy.data.lights.new("Key", "AREA")
    key.energy = 60.0 * size * size
    key.size = size
    ko = bpy.data.objects.new("Key", key)
    ko.location = (-size * 1.4, size * 1.4, size * 2.0)
    ko.rotation_euler = (math.radians(-35), math.radians(-35), 0)
    S.link(ko)


def straight_alpha_png(px, path):
    S.save_png(px, path)


def outer_glow(px, spread, strength, inside=0.12):
    """S.add_glow, but the halo mostly falls outside the solid parts, so a
    panel's face stays dark (the game stretches it; text sits on it)."""
    g = S.add_glow(px, spread, strength)
    solid = px[..., 3:4]
    out = g.copy()
    out[..., :3] = px[..., :3] + (g[..., :3] - px[..., :3]) * (1.0 - solid * (1.0 - inside))
    return out


# --------------------------------------------------------------------------
# Parts

def render_panel(out):
    """Three 9-slice frames: normal, hot (hover / focus) and pressed."""
    S.SCALE = 1.0
    total = PANEL + 2 * PANEL_PAD
    for name, tube_glow, notch, plate_glow, glow_amt in (
            ("ui_panel", 1.4, 2.2, 0.0, 0.55),
            ("ui_panel_hot", 2.6, 3.5, 0.01, 0.95),
            ("ui_panel_press", 3.2, 4.0, 0.035, 1.2)):
        scene = S.reset_scene()
        scene.cycles.samples = 64
        ui_lights(scene, total)
        plate = chamfer_plate("Plate", PANEL, PANEL, PANEL_CORNER, 5.0, z=0.0, bevel=2.2)
        plate.data.materials.append(S.metal_mat("Chrome", (0.42, 0.42, 0.5), 0.22))
        # A recessed inner field, so the frame reads as a raised rim.
        inner = chamfer_plate("Inner", PANEL - 14, PANEL - 14, PANEL_CORNER - 3, 1.2, z=-0.9, bevel=0.5)
        inner.data.materials.append(brushed_metal("Field", (0.012, 0.012, 0.018), 0.55, plate_glow))
        cut = chamfer_plate("Cut", PANEL - 14, PANEL - 14, PANEL_CORNER - 3, 2.0, z=0.5, bevel=0.0)
        S.boolean_cut(plate, cut)
        # The neon tube round the rim.
        ring = chamfer_outline(PANEL - 6.0, PANEL - 6.0, PANEL_CORNER - 1.2)
        tube = tube_path("Tube", ring, 1.1, 0.6)
        tube.data.materials.append(S.neon_tube_mat("TubeMat", WHITE, tube_glow, 0.6))
        # Corner notches: bright pins in the top-left and bottom-right cuts.
        notch_mat = S.emission_mat("Notch", WHITE, notch)
        for sx, sy in ((-1, 1), (1, -1)):
            d = PANEL / 2.0 - PANEL_CORNER * 0.42
            pin = S.add_box("Notch", (PANEL_CORNER * 0.9, 1.8, 1.0), (sx * d, sy * d, 0.6), bevel=0.4, segments=2)
            pin.rotation_euler.z = math.radians(-45 if sx == sy else 45)
            pin.data.materials.append(notch_mat)
        S.camera(scene, total, total)
        px = S.render_rgba(scene, os.path.join(out, "_raw_%s.png" % name))
        straight_alpha_png(outer_glow(px, 9.0, glow_amt), os.path.join(out, name + ".png"))


def render_hud(out):
    """A dark glass plate with a chrome rim, behind the HUD labels."""
    S.SCALE = 1.0
    w, pad = 48, 6
    scene = S.reset_scene()
    ui_lights(scene, w)
    rim = chamfer_plate("Rim", w, w, 6, 3.0, bevel=0.9)
    rim.data.materials.append(S.metal_mat("Chrome", (0.35, 0.35, 0.42), 0.18))
    cut = chamfer_plate("Cut", w - 5, w - 5, 4.6, 2.5, z=1.0, bevel=0.0)
    S.boolean_cut(rim, cut)
    glass = chamfer_plate("Glass", w - 5, w - 5, 4.6, 1.0, z=-0.6, bevel=0.0)
    gm = bpy.data.materials.new("Glass")
    gm.use_nodes = True
    b = gm.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.01, 0.01, 0.02, 1.0)
    b.inputs["Roughness"].default_value = 0.08
    b.inputs["Alpha"].default_value = 0.72
    glass.data.materials.append(gm)
    S.camera(scene, w + 2 * pad, w + 2 * pad)
    px = S.render_rgba(scene, os.path.join(out, "_raw_hud.png"))
    straight_alpha_png(px, os.path.join(out, "ui_hud.png"))


def render_slider(out):
    """Slider track (9-slice, 64 x 16) and the knob (normal, hot)."""
    S.SCALE = 1.0
    scene = S.reset_scene()
    ui_lights(scene, 64)
    track = chamfer_plate("Track", 60, 10, 3, 3.0, bevel=0.8)
    track.data.materials.append(S.metal_mat("Chrome", (0.3, 0.3, 0.36), 0.2))
    groove = chamfer_plate("Groove", 54, 4.4, 1.6, 6.0, z=4.0, bevel=0.0)
    S.boolean_cut(track, groove)
    strip = S.add_box("Strip", (52, 2.0, 0.6), (0, 0, -1.6))
    strip.data.materials.append(S.emission_mat("Strip", WHITE, 0.9))
    S.camera(scene, 64, 16)
    px = S.render_rgba(scene, os.path.join(out, "_raw_slider.png"))
    straight_alpha_png(S.add_glow(px, 5.0, 0.4), os.path.join(out, "ui_slider.png"))
    for name, glow in (("ui_grabber", 1.6), ("ui_grabber_hot", 3.2)):
        scene = S.reset_scene()
        ui_lights(scene, 28)
        bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=8.0, depth=5.0, location=(0, 0, 0))
        knob = bpy.context.active_object
        mod = knob.modifiers.new("Bevel", "BEVEL")
        mod.width = 1.6
        mod.segments = 4
        bpy.ops.object.shade_smooth()
        knob.data.materials.append(S.metal_mat("KnobChrome", (0.45, 0.45, 0.52), 0.15))
        bpy.ops.mesh.primitive_torus_add(major_radius=4.6, minor_radius=1.0, location=(0, 0, 2.6))
        ring = bpy.context.active_object
        bpy.ops.object.shade_smooth()
        ring.data.materials.append(S.neon_tube_mat("Ring", WHITE, glow, 0.6))
        S.camera(scene, 28, 28)
        px = S.render_rgba(scene, os.path.join(out, "_raw_%s.png" % name))
        straight_alpha_png(S.add_glow(px, 6.0, 0.8), os.path.join(out, name + ".png"))


def render_rule(out):
    """A neon rail with chrome end caps, set under screen titles (white,
    tinted in game). 2x size."""
    S.SCALE = 2.0
    w, h = 320, 14
    scene = S.reset_scene()
    ui_lights(scene, w * 0.4)
    tube = S.add_capsule("Rail", w - 30, 1.6, (0, 0, 0))
    tube.rotation_euler.z = math.pi / 2
    tube.data.materials.append(S.neon_tube_mat("RailMat", WHITE, 1.6, 0.6))
    chrome = S.metal_mat("Chrome", (0.5, 0.5, 0.58), 0.15)
    for sx in (-1, 1):
        cap = chamfer_plate("Cap", 14, 8, 2.5, 3.0, z=2.0, bevel=0.6)
        cap.location.x = sx * (w / 2.0 - 12)
        cap.data.materials.append(chrome)
        pin = S.add_box("Pin", (3, 3, 1), (sx * (w / 2.0 - 12), 0, 2.4), bevel=0.5, segments=2)
        pin.data.materials.append(S.emission_mat("Pin", WHITE, 3.0))
    S.camera(scene, w, h)
    px = S.render_rgba(scene, os.path.join(out, "_raw_rule.png"))
    straight_alpha_png(S.add_glow(px, 6.0, 0.9), os.path.join(out, "ui_rule.png"))


def render_title(out):
    """The marquee behind PADDLE PUNK: a long chamfered chrome bar with a
    recessed dark face, a cyan paddle on the left, a magenta one on the
    right and a warm ball. The title text is drawn by the game on top. 2x."""
    S.SCALE = 2.0
    W, H = 760, 150
    scene = S.reset_scene()
    S.studio_lights(scene, 260)
    bar = chamfer_plate("Bar", W - 60, 104, 22, 8.0, bevel=2.2)
    bar.data.materials.append(S.metal_mat("BarChrome", (0.1, 0.1, 0.13), 0.25))
    face_cut = chamfer_plate("FaceCut", W - 120, 80, 14, 5.0, z=1.0, bevel=0.0)
    S.boolean_cut(bar, face_cut)
    face = chamfer_plate("Face", W - 120, 80, 14, 1.0, z=-3.0, bevel=0.0)
    face.data.materials.append(brushed_metal("Face", (0.018, 0.016, 0.03), 0.45))
    # Thin rails along the top and bottom edges of the face.
    for sy, col in ((1, S.COLOR_PLAYER), (-1, (1.0, 0.25, 0.75))):
        rail = S.add_capsule("FaceRail", W - 170, 1.3, (0, sy * 36.0, -1.6))
        rail.rotation_euler.z = math.pi / 2
        rail.data.materials.append(S.neon_tube_mat("FaceRailMat", col, 0.9, 0.35))
    # Paddles at the ends (the game's own paddle build), ball near the right one.
    pl, _, _ = S.build_paddle(S.COLOR_PLAYER, "P1", 1.2, 0.35)
    pl.location = (-(W / 2.0 - 22), 0, 2.0)
    for o in bpy.data.objects:
        if o.name.startswith("P1") and o is not pl:
            o.location.x += pl.location.x
            o.location.z += 2.0
    ai, _, _ = S.build_paddle((1.0, 0.25, 0.75), "P2", 1.2, 0.35)
    ai.location = (W / 2.0 - 22, 0, 2.0)
    for o in bpy.data.objects:
        if o.name.startswith("P2") and o is not ai:
            o.location.x += ai.location.x
            o.location.z += 2.0
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=7.0, location=(W / 2.0 - 58, 26, 6.0))
    ball = bpy.context.active_object
    bpy.ops.object.shade_smooth()
    ball.data.materials.append(S.neon_tube_mat("Ball", S.COLOR_BALL, 1.6, 0.5))
    # Bolts on the bar's ends.
    bolt = S.metal_mat("Bolt", (0.55, 0.55, 0.62), 0.2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=2.6, depth=1.5,
                    location=(sx * (W / 2.0 - 58), sy * 44.0, 0.6))
            bpy.context.active_object.data.materials.append(bolt)
    S.camera(scene, W, H)
    scene.cycles.samples = 64
    px = S.render_rgba(scene, os.path.join(out, "_raw_title.png"))
    straight_alpha_png(outer_glow(px, 16.0, 1.0, 0.3), os.path.join(out, "title_plate.png"))


def render_backdrop(out):
    """Full-screen menu backdrop: the arena's metal floor running away to
    a violet horizon, a cyan and a magenta light rail along the floor's
    edges, a ring gate on the horizon. Kept dark (text goes on top).
    Rendered at 3x (S.SCALE), so it stays sharp full screen."""
    S.SCALE = 3.0
    scene = S.reset_scene()
    scene.render.film_transparent = False
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.004, 0.002, 0.01, 1.0)
    floor = S.add_plane("Floor", 4000, 9000, (0, 3500, 0))
    floor.data.materials.append(S.floor_mat(glow_seams=True))
    # Edge rails running to the horizon.
    for sx, col in ((-1, S.COLOR_PLAYER), (1, (1.0, 0.25, 0.75))):
        rail = S.add_capsule("Rail", 9000, 3.0, (sx * 300, 3500, 3.0))
        rail.data.materials.append(S.neon_tube_mat("RailMat", col, 1.6, 0.2))
        housing = S.add_box("RailHousing", (16, 9000, 6), (sx * 300, 3500, 1.0), bevel=2.0)
        housing.data.materials.append(S.metal_mat("RailMetal", (0.1, 0.1, 0.13), 0.25))
    # Pylons: dark posts with lit tops, every 400 units along each rail.
    post_mat = S.metal_mat("Post", (0.12, 0.12, 0.15), 0.3)
    for i in range(14):
        for sx, col in ((-1, S.COLOR_PLAYER), (1, (1.0, 0.25, 0.75))):
            y = 200 + i * 450
            post = S.add_box("Post", (14, 14, 90), (sx * 360, y, 45), bevel=2.0)
            post.data.materials.append(post_mat)
            cap = S.add_box("PostLight", (16, 16, 6), (sx * 360, y, 93), bevel=1.0)
            cap.data.materials.append(S.emission_mat("PostLight", col, 3.0))
    # The gate: a lit ring standing on the horizon.
    bpy.ops.mesh.primitive_torus_add(major_radius=520, minor_radius=9, location=(0, 7600, 360),
            rotation=(math.pi / 2, 0, 0), major_segments=128)
    gate = bpy.context.active_object
    gate.data.materials.append(S.neon_tube_mat("Gate", S.FLOOR_TINT, 2.2, 0.15))
    # Horizon glow: a wide strip far away, brightest at the floor line and
    # fading upward (a gradient on its own coordinates).
    glow = S.add_plane("Horizon", 16000, 1400, (0, 8200, 690))
    glow.rotation_euler.x = math.pi / 2
    hm = bpy.data.materials.new("Horizon")
    hm.use_nodes = True
    nt = hm.node_tree
    nt.nodes.clear()
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (0.32, 0.1, 0.62, 1.0)
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    ramp = nt.nodes.new("ShaderNodeValToRGB")      # Y 0 = bottom edge (the floor line)
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0.22, 0.22, 0.22, 1.0)
    ramp.color_ramp.elements[1].position = 0.35
    ramp.color_ramp.elements[1].color = (0.0, 0.0, 0.0, 1.0)
    nt.links.new(sep.outputs["Y"], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], em.inputs["Strength"])
    see_through = nt.nodes.new("ShaderNodeBsdfTransparent")   # the sky shows above the glow
    add = nt.nodes.new("ShaderNodeAddShader")
    nt.links.new(em.outputs[0], add.inputs[0])
    nt.links.new(see_through.outputs[0], add.inputs[1])
    nt.links.new(add.outputs[0], o.inputs[0])
    glow.data.materials.append(hm)
    # Light pool on the near floor.
    spot = bpy.data.lights.new("Pool", "SPOT")
    spot.energy = 6.0e6
    spot.spot_size = math.radians(80)
    spot.spot_blend = 1.0
    spot.color = (0.7, 0.65, 1.0)
    sp = bpy.data.objects.new("Pool", spot)
    sp.location = (0, 900, 900)
    sp.rotation_euler = (math.radians(-20), 0, 0)
    S.link(sp)
    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 24
    cam_data.clip_end = 20000
    cam = bpy.data.objects.new("Cam", cam_data)
    cam.location = (0, -260, 170)
    cam.rotation_euler = (math.radians(84), 0, 0)
    S.link(cam)
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = int(S.FIELD[0] * S.SCALE), int(S.FIELD[1] * S.SCALE)
    scene.cycles.samples = 96
    px = S.render_rgba(scene, os.path.join(out, "_raw_backdrop.png"))
    px[..., 3] = 1.0
    px = S.add_glow(px, 18.0, 0.5)
    px[..., 3] = 1.0
    path = os.path.join(out, "menu_backdrop.png")
    S.save_png(px, path)
    # Opaque: ship it as lossless WebP (the PNG is only a step).
    img = bpy.data.images.load(path)
    img.file_format = "WEBP"
    scene.render.image_settings.file_format = "WEBP"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.image_settings.quality = 100
    img.save_render(os.path.join(out, "menu_backdrop.webp"), scene=scene)
    os.remove(path)
    print("wrote", os.path.join(out, "menu_backdrop.webp"))


def render_frame(out):
    """Screen overlay: chrome brackets in the four corners with lit pins,
    and thin rails along the top and bottom edges. Transparent elsewhere."""
    S.SCALE = 1.0
    W, H = S.FIELD
    scene = S.reset_scene()
    S.studio_lights(scene, 400)
    chrome = S.metal_mat("Chrome", (0.3, 0.3, 0.37), 0.2)
    tube = S.neon_tube_mat("Tube", (0.2, 0.95, 1.0), 1.4, 0.45)
    tube2 = S.neon_tube_mat("Tube2", (1.0, 0.25, 0.75), 1.4, 0.45)
    arm, th = 120, 8
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * (W / 2.0 - 14), sy * (H / 2.0 - 14)
            a = S.add_box("ArmX", (arm, th, 4), (cx - sx * arm / 2.0, cy, 2), bevel=1.2)
            b = S.add_box("ArmY", (th, arm * 0.7, 4), (cx, cy - sy * arm * 0.35, 2), bevel=1.2)
            for o in (a, b):
                o.data.materials.append(chrome)
            mat = tube if sx < 0 else tube2
            lx = S.add_capsule("LX", arm - 24, 1.4, (cx - sx * (arm / 2.0 + 4), cy, 4.6))
            lx.rotation_euler.z = math.pi / 2
            lx.data.materials.append(mat)
            ly = S.add_capsule("LY", arm * 0.7 - 24, 1.4, (cx, cy - sy * (arm * 0.35 + 4), 4.6))
            ly.data.materials.append(mat)
            pin = S.add_box("Pin", (7, 7, 2), (cx, cy, 4.5), bevel=1.0, segments=2)
            pin.data.materials.append(S.emission_mat("Pin", (1.0, 1.0, 1.0), 3.0))
    for sy in (-1, 1):
        line = S.add_capsule("EdgeLine", W - 360, 0.8, (0, sy * (H / 2.0 - 14), 2))
        line.rotation_euler.z = math.pi / 2
        line.data.materials.append(S.emission_mat("EdgeLine", (0.65, 0.4, 1.0), 0.5))
    S.camera(scene, W, H)
    px = S.render_rgba(scene, os.path.join(out, "_raw_frame.png"))
    straight_alpha_png(S.add_glow(px, 12.0, 0.8), os.path.join(out, "menu_frame.png"))


PARTS = {"panel": render_panel, "hud": render_hud, "slider": render_slider, "rule": render_rule,
         "title": render_title, "backdrop": render_backdrop, "frame": render_frame}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    out = os.path.abspath(argv[0] if argv else "ui_out")
    os.makedirs(out, exist_ok=True)
    for name in (argv[1:] or list(PARTS)):
        PARTS[name](out)
    for f in os.listdir(out):
        if f.startswith("_raw_"):
            os.remove(os.path.join(out, f))


if __name__ == "__main__":
    main()
