"""Paddle Punk 3D: art for the 3D arena, rendered / modelled in Blender.

Parts:
  sky  - an equirectangular dusk panorama seen from the arena: black-violet
         sky with stars, a magenta glow on the horizon, a near city (stepped
         towers with window grids, neon rims, signs, antennas, skybridges)
         and a ring of distant neon towers fading into haze. Used as the PanoramaSky in arena_3d.gd.
         -> assets/art/3d/sky.webp
  set  - the arena's set pieces as glTF: a chrome kerb (unit length, scaled
         in game), an end post with a cap, and the rail tube.
         -> assets/art/3d/arena_set.glb
  blocks - The Architect's armoured wall and The Fortress's block, chrome
         with white lit seams (tinted in game).
         -> assets/art/3d/arena_blocks.glb

Run (Blender 4.2+, tested on 5.3.1 via `pip install bpy` on Python 3.13):
    python tools/blender/arena3d_art.py [sky] [set] [blocks]
    PP_PREVIEW=0.25 renders the sky small with few samples.

Axes: Blender +X is the direction you play towards (the far paddle), +Z is up.
In Godot that is -Z forward and +Y up; the glTF exporter converts the set, and
the sky is lined up with sky_rotation in arena_3d.gd.
"""

import math
import os
import random
import subprocess
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import paddle_punk_sprites as pp  # noqa: E402

OUT = os.path.join(REPO, "assets", "art", "3d")
PREVIEW = float(os.environ.get("PP_PREVIEW", 1.0))

CYAN = (0.2, 0.95, 1.0)
MAGENTA = (1.0, 0.25, 0.75)
VIOLET = (0.65, 0.4, 1.0)
ORANGE = (1.0, 0.45, 0.15)
HAZE = (0.16, 0.035, 0.16)     # horizon haze: the colour the far floor fades into
EYE = 2.7                      # camera height in the game, metres


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    return bpy.context.scene


# --------------------------------------------------------------------------
# Sky

def sky_world(scene):
    """Gradient by height, stars above, haze colour below the horizon."""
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
    # Height ramp: z of the view direction, -1..1 -> 0..1.
    remap = N("ShaderNodeMapRange")
    remap.inputs["From Min"].default_value = -1.0
    remap.inputs["From Max"].default_value = 1.0
    L(sep.outputs["Z"], remap.inputs["Value"])
    ramp = N("ShaderNodeValToRGB")
    cr = ramp.color_ramp
    cr.elements[0].position = 0.0
    cr.elements[0].color = (*HAZE, 1)
    cr.elements[1].position = 0.75
    cr.elements[1].color = (0.003, 0.002, 0.01, 1)
    for pos, col in [(0.5, (0.34, 0.07, 0.3)), (0.515, (0.17, 0.035, 0.2)), (0.56, (0.05, 0.012, 0.08))]:
        e = cr.elements.new(pos)
        e.color = (*col, 1)
    L(remap.outputs["Result"], ramp.inputs["Fac"])
    # Stars: sparse bright points, only well above the horizon.
    vor = N("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE" if False else "F1"
    vor.inputs["Scale"].default_value = 420.0
    L(tc.outputs["Generated"], vor.inputs["Vector"])
    star = N("ShaderNodeMapRange")
    star.inputs["From Min"].default_value = 0.06
    star.inputs["From Max"].default_value = 0.0
    L(vor.outputs["Distance"], star.inputs["Value"])
    noise = N("ShaderNodeTexWhiteNoise")
    L(vor.outputs["Position"], noise.inputs["Vector"])
    keep = N("ShaderNodeMath")
    keep.operation = "GREATER_THAN"
    keep.inputs[1].default_value = 0.82        # only some cells get a star
    L(noise.outputs["Value"], keep.inputs[0])
    above = N("ShaderNodeMapRange")
    above.inputs["From Min"].default_value = 0.08
    above.inputs["From Max"].default_value = 0.35
    L(sep.outputs["Z"], above.inputs["Value"])
    m1 = N("ShaderNodeMath"); m1.operation = "MULTIPLY"
    L(star.outputs["Result"], m1.inputs[0]); L(keep.outputs["Value"], m1.inputs[1])
    m2 = N("ShaderNodeMath"); m2.operation = "MULTIPLY"
    L(m1.outputs["Value"], m2.inputs[0]); L(above.outputs["Result"], m2.inputs[1])
    m3 = N("ShaderNodeMath"); m3.operation = "MULTIPLY"; m3.inputs[1].default_value = 0.9
    L(m2.outputs["Value"], m3.inputs[0])
    add = N("ShaderNodeMix")
    add.data_type = "RGBA"
    add.blend_type = "ADD"
    add.inputs["Factor"].default_value = 1.0
    L(ramp.outputs["Color"], add.inputs[6])
    comb = N("ShaderNodeCombineColor")
    for i in range(3):
        L(m3.outputs["Value"], comb.inputs[i])
    L(comb.outputs["Color"], add.inputs[7])
    L(add.outputs[2], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 1.0
    L(bg.outputs[0], out.inputs[0])
    scene.world = world


def hazed(mat_color_node_out, nt, strength=1.0):
    """Mix a shader toward the haze colour with distance from the camera."""
    return mat_color_node_out


def tower_mat(name, haze_start=180.0, haze_end=650.0):
    """Dark chrome that fades into the horizon haze with distance."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    bsdf = N("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (0.012, 0.01, 0.02, 1)
    bsdf.inputs["Metallic"].default_value = 0.7
    bsdf.inputs["Roughness"].default_value = 0.35
    haze = N("ShaderNodeEmission")
    haze.inputs["Color"].default_value = (*HAZE, 1)
    lp = N("ShaderNodeLightPath")
    rng = N("ShaderNodeMapRange")
    rng.inputs["From Min"].default_value = haze_start
    rng.inputs["From Max"].default_value = haze_end
    rng.inputs["To Max"].default_value = 0.92
    L(lp.outputs["Ray Length"], rng.inputs["Value"])
    mix = N("ShaderNodeMixShader")
    L(rng.outputs["Result"], mix.inputs["Fac"])
    L(bsdf.outputs[0], mix.inputs[1])
    L(haze.outputs[0], mix.inputs[2])
    L(mix.outputs[0], out.inputs["Surface"])
    return m


def neon_mat(name, color, strength, haze_start=180.0, haze_end=700.0):
    """Emission that dims into the haze with distance (but keeps a glint)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    em = N("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1)
    lp = N("ShaderNodeLightPath")
    rng = N("ShaderNodeMapRange")
    rng.inputs["From Min"].default_value = haze_start
    rng.inputs["From Max"].default_value = haze_end
    rng.inputs["To Min"].default_value = strength
    rng.inputs["To Max"].default_value = strength * 0.35
    L(lp.outputs["Ray Length"], rng.inputs["Value"])
    L(rng.outputs["Result"], em.inputs["Strength"])
    L(em.outputs[0], out.inputs["Surface"])
    return m


def window_mat(name, lit=(1.0, 0.72, 0.5), cool=(0.35, 0.8, 1.0), haze_start=120.0, haze_end=520.0):
    """Dark chrome tower skin with a grid of windows, some lit warm, a few
    cool, fading into the haze with distance. Windows come from world
    coordinates, so any box gets them at about 1.6 m x 2.4 m."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    tc = N("ShaderNodeTexCoord")
    sep = N("ShaderNodeSeparateXYZ")
    L(tc.outputs["Object"], sep.inputs[0])
    # u = along the face (x + y works for either face direction), v = height.
    u = N("ShaderNodeMath"); u.operation = "ADD"
    L(sep.outputs["X"], u.inputs[0]); L(sep.outputs["Y"], u.inputs[1])
    uv = N("ShaderNodeCombineXYZ")
    su = N("ShaderNodeMath"); su.operation = "DIVIDE"; su.inputs[1].default_value = 1.6
    sv = N("ShaderNodeMath"); sv.operation = "DIVIDE"; sv.inputs[1].default_value = 2.4
    L(u.outputs[0], su.inputs[0]); L(sep.outputs["Z"], sv.inputs[0])
    L(su.outputs[0], uv.inputs["X"]); L(sv.outputs[0], uv.inputs["Y"])
    # Cell id -> random: which windows are lit.
    fl = N("ShaderNodeVectorMath"); fl.operation = "FLOOR"
    L(uv.outputs[0], fl.inputs[0])
    wn = N("ShaderNodeTexWhiteNoise"); wn.noise_dimensions = "3D"
    L(fl.outputs[0], wn.inputs["Vector"])
    # Window shape inside each cell: a rectangle with a frame.
    fr = N("ShaderNodeVectorMath"); fr.operation = "FRACTION"
    L(uv.outputs[0], fr.inputs[0])
    fsep = N("ShaderNodeSeparateXYZ"); L(fr.outputs[0], fsep.inputs[0])
    def band(inp, lo, hi):
        a = N("ShaderNodeMath"); a.operation = "GREATER_THAN"; a.inputs[1].default_value = lo
        b = N("ShaderNodeMath"); b.operation = "LESS_THAN"; b.inputs[1].default_value = hi
        L(inp, a.inputs[0]); L(inp, b.inputs[0])
        c = N("ShaderNodeMath"); c.operation = "MULTIPLY"
        L(a.outputs[0], c.inputs[0]); L(b.outputs[0], c.inputs[1])
        return c.outputs[0]
    shape = N("ShaderNodeMath"); shape.operation = "MULTIPLY"
    L(band(fsep.outputs["X"], 0.18, 0.82), shape.inputs[0]); L(band(fsep.outputs["Y"], 0.3, 0.75), shape.inputs[1])
    lit_sel = N("ShaderNodeMath"); lit_sel.operation = "GREATER_THAN"; lit_sel.inputs[1].default_value = 0.8
    L(wn.outputs["Value"], lit_sel.inputs[0])
    on = N("ShaderNodeMath"); on.operation = "MULTIPLY"
    L(shape.outputs[0], on.inputs[0]); L(lit_sel.outputs[0], on.inputs[1])
    # Warm or cool by another channel of the noise.
    hue = N("ShaderNodeSeparateColor"); L(wn.outputs["Color"], hue.inputs[0])
    cool_sel = N("ShaderNodeMath"); cool_sel.operation = "GREATER_THAN"; cool_sel.inputs[1].default_value = 0.8
    L(hue.outputs[0], cool_sel.inputs[0])
    col = N("ShaderNodeMix"); col.data_type = "RGBA"
    col.inputs[6].default_value = (*lit, 1); col.inputs[7].default_value = (*cool, 1)
    L(cool_sel.outputs[0], col.inputs["Factor"])
    em = N("ShaderNodeEmission"); L(col.outputs[2], em.inputs["Color"])
    stren = N("ShaderNodeMath"); stren.operation = "MULTIPLY"; stren.inputs[1].default_value = 1.6
    L(on.outputs[0], stren.inputs[0]); L(stren.outputs[0], em.inputs["Strength"])
    bsdf = N("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (0.014, 0.012, 0.022, 1)
    bsdf.inputs["Metallic"].default_value = 0.75
    bsdf.inputs["Roughness"].default_value = 0.3
    add = N("ShaderNodeAddShader"); L(bsdf.outputs[0], add.inputs[0]); L(em.outputs[0], add.inputs[1])
    haze = N("ShaderNodeEmission"); haze.inputs["Color"].default_value = (*HAZE, 1)
    lp = N("ShaderNodeLightPath")
    rng = N("ShaderNodeMapRange")
    rng.inputs["From Min"].default_value = haze_start
    rng.inputs["From Max"].default_value = haze_end
    rng.inputs["To Max"].default_value = 0.85
    L(lp.outputs["Ray Length"], rng.inputs["Value"])
    mix = N("ShaderNodeMixShader")
    L(rng.outputs["Result"], mix.inputs["Fac"]); L(add.outputs[0], mix.inputs[1]); L(haze.outputs[0], mix.inputs[2])
    L(mix.outputs[0], out.inputs["Surface"])
    return m


def build_near_city(rnd):
    """The closer ring (150-300 m), mostly ahead and to the sides: stepped
    towers with window grids, neon edges and bands, vertical signs, antennas
    with red beacons, and a few skybridges."""
    skin = window_mat("NearSkin")
    cols = [CYAN, MAGENTA, VIOLET, MAGENTA, ORANGE, CYAN]
    neon = [neon_mat("NearNeon%d" % i, c, 7.0, 120.0, 520.0) for i, c in enumerate(cols)]
    beacon = neon_mat("NearBeacon", (1.0, 0.12, 0.18), 14.0, 120.0, 520.0)
    placed = []
    for i in range(80):
        ang = rnd.uniform(-1.9, 1.9)              # ahead and to the sides, not behind you
        dist = rnd.uniform(150.0, 300.0)
        x, y = math.cos(ang) * dist, math.sin(ang) * dist
        if any(math.hypot(x - px, y - py) < pw for px, py, pw in placed):
            continue
        w = rnd.uniform(7.0, 16.0)
        d = w * rnd.uniform(0.7, 1.3)
        h = rnd.uniform(6.0, 19.0) * (1.5 if rnd.random() < 0.15 else 1.0)
        rot = rnd.uniform(0, math.pi / 2)
        placed.append((x, y, max(w, d) * 0.9))
        c = rnd.randrange(len(cols))
        z0 = -0.5
        tiers = rnd.choice([1, 2, 2, 3])
        tw, td, th = w, d, h / tiers * rnd.uniform(1.1, 1.4)
        for k in range(tiers):
            th_k = th if k < tiers - 1 else max(h - (z0 + 0.5), th * 0.6)
            t = pp.add_box("NearTower", (tw, td, th_k), (x, y, z0 + th_k / 2))
            t.rotation_euler.z = rot
            t.data.materials.append(skin)
            # Neon rim round the top of each tier.
            rim = pp.add_box("Rim", (tw * 1.01, td * 1.01, 0.35), (x, y, z0 + th_k - 0.2))
            rim.rotation_euler.z = rot
            rim.data.materials.append(neon[c])
            z0 += th_k
            tw *= rnd.uniform(0.6, 0.8)
            td *= rnd.uniform(0.6, 0.8)
        top = z0
        cx, cy = math.cos(rot), math.sin(rot)
        # Neon edge strips on two corners of the base tier.
        if rnd.random() < 0.6:
            for sgn in (1, -1):
                ex = x + sgn * ((w / 2) * cx - (d / 2) * cy)
                ey = y + sgn * ((w / 2) * cy + (d / 2) * cx)
                v = pp.add_box("Edge", (0.3, 0.3, th * 0.95), (ex, ey, th * 0.47))
                v.data.materials.append(neon[c])
        # A vertical sign on the face toward the arena.
        if rnd.random() < 0.45:
            sh = rnd.uniform(4.0, 9.0)
            sz = rnd.uniform(4.0, max(4.5, th - sh))
            # the face that looks back toward the arena
            fx, fy = -x / dist, -y / dist
            sx = x + fx * (max(w, d) / 2 + 0.6)
            sy = y + fy * (max(w, d) / 2 + 0.6)
            sign = pp.add_box("Sign", (0.4, 2.2, sh), (sx, sy, sz + sh / 2))
            sign.rotation_euler.z = math.atan2(fy, fx)
            sign.data.materials.append(neon[rnd.randrange(len(cols))])
            for b in range(int(sh / 2.2)):
                bar = pp.add_box("SignBar", (0.45, 1.6, 0.25), (sx, sy, sz + 1.1 + b * 2.2))
                bar.rotation_euler.z = math.atan2(fy, fx)
                bar.data.materials.append(beacon if rnd.random() < 0.2 else neon[c])
        # Antenna with a beacon.
        if rnd.random() < 0.5:
            ah = rnd.uniform(3.0, 8.0)
            a = pp.add_box("Antenna", (0.25, 0.25, ah), (x, y, top + ah / 2))
            a.data.materials.append(skin)
            b = pp.add_box("Beacon", (0.7, 0.7, 0.7), (x, y, top + ah))
            b.data.materials.append(beacon)
    # Skybridges between a few neighbours.
    for _ in range(10):
        if len(placed) < 2:
            break
        a, b = rnd.sample(placed, 2)
        dx, dy = b[0] - a[0], b[1] - a[1]
        span = math.hypot(dx, dy)
        if span > 60.0 or span < 12.0:
            continue
        z = rnd.uniform(5.0, 11.0)
        br = pp.add_box("Bridge", (span, 2.0, 1.4), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z))
        br.rotation_euler.z = math.atan2(dy, dx)
        br.data.materials.append(skin)
        st = pp.add_box("BridgeLight", (span, 2.05, 0.2), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z - 0.6))
        st.rotation_euler.z = math.atan2(dy, dx)
        st.data.materials.append(neon[rnd.randrange(len(cols))])


def build_skyline(rnd):
    body = tower_mat("Tower")
    neon_cols = [CYAN, MAGENTA, VIOLET, VIOLET, MAGENTA, ORANGE]
    neons = {}
    for i, c in enumerate(neon_cols):
        neons[i] = neon_mat("Neon%d" % i, c, 6.0)
    windows = neon_mat("Windows", (1.0, 0.75, 0.55), 2.5)
    for i in range(170):
        # Denser ahead (+X) and behind the far end; fewer directly behind you.
        ang = rnd.gauss(0.0, 1.25) if rnd.random() < 0.7 else rnd.uniform(-math.pi, math.pi)
        dist = rnd.uniform(300, 750)
        x, y = math.cos(ang) * dist, math.sin(ang) * dist
        scale = dist / 300.0
        w = rnd.uniform(6.0, 18.0) * scale
        d = w * rnd.uniform(0.6, 1.4)
        h = rnd.uniform(5.0, 26.0) * scale * (1.5 if rnd.random() < 0.12 else 1.0)
        rot = rnd.uniform(0, math.pi)
        t = pp.add_box("Tower", (w, d, h), (x, y, h / 2 - 1.0))
        t.rotation_euler.z = rot
        t.data.materials.append(body)
        col = rnd.randrange(len(neon_cols))
        # Neon bands round the tower, one to three.
        for k in range(rnd.choice([1, 1, 2, 3])):
            band = pp.add_box("Band", (w * 1.01, d * 1.01, 0.5 * scale), (x, y, h * rnd.uniform(0.35, 0.98)))
            band.rotation_euler.z = rot
            band.data.materials.append(neons[col])
        # Vertical edge strip.
        if rnd.random() < 0.5:
            cx, cy = math.cos(rot), math.sin(rot)
            ex = x + (w / 2) * cx - (d / 2) * cy
            ey = y + (w / 2) * cy + (d / 2) * cx
            v = pp.add_box("Edge", (0.4 * scale, 0.4 * scale, h * 0.85), (ex, ey, h * 0.43))
            v.data.materials.append(neons[col])
        # A grid of lit windows on some towers (thin emissive slabs on the face toward the arena).
        if rnd.random() < 0.35:
            rows = int(h / (2.2 * scale))
            for r in range(2, rows - 1):
                if rnd.random() < 0.55:
                    continue
                z = r * 2.2 * scale
                win = pp.add_box("Win", (w * rnd.uniform(0.3, 0.8), d * 1.005, 0.25 * scale), (x, y, z))
                win.rotation_euler.z = rot
                win.data.materials.append(windows)
        # Rooftop beacon.
        if rnd.random() < 0.3:
            b = pp.add_box("Beacon", (0.8 * scale, 0.8 * scale, 0.8 * scale), (x, y, h + 0.4 * scale))
            b.data.materials.append(neon_mat("Beacon%d" % i, (1.0, 0.15, 0.2), 12.0))
    # The ground: dark chrome running out to the haze, so below the horizon
    # matches the game's own floor fading into the same colour.
    ground = pp.add_plane("Ground", 6000.0, 6000.0, (0, 0, 0))
    ground.data.materials.append(tower_mat("GroundMat", 60.0, 900.0))
    # A low ridge far beyond the city: a long dark wall of rounded hills.
    hills = tower_mat("Hills", 600.0, 1400.0)
    for i in range(48):
        ang = i / 48 * math.tau
        dist = 1100.0
        r = rnd.uniform(80, 160)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=1.0,
                                             location=(math.cos(ang) * dist, math.sin(ang) * dist, -r * 0.55))
        s = bpy.context.active_object
        s.scale = (r * 1.6, r * 1.6, r * rnd.uniform(0.55, 0.9))
        s.data.materials.append(hills)


def render_sky():
    scene = clear()
    rnd = random.Random(11)
    sky_world(scene)
    build_skyline(rnd)
    build_near_city(random.Random(23))
    cam_data = bpy.data.cameras.new("Pano")
    cam_data.type = "PANO"
    cam_data.panorama_type = "EQUIRECTANGULAR"
    cam = bpy.data.objects.new("Pano", cam_data)
    scene.collection.objects.link(cam)
    cam.location = (0.0, 0.0, EYE)
    cam.rotation_euler = (math.radians(90), 0.0, math.radians(-90))   # looking along +X, the far end in the middle
    scene.camera = cam
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24 if PREVIEW >= 1.0 else 12
    scene.cycles.use_denoising = True
    scene.render.resolution_x = int(4096 * PREVIEW)
    scene.render.resolution_y = int(2048 * PREVIEW)
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"
    os.makedirs(OUT, exist_ok=True)
    png = os.path.join("/tmp", "pp3d_sky.png")
    scene.render.filepath = png
    bpy.ops.render.render(write_still=True)
    webp = os.path.join(OUT, "sky.webp")
    subprocess.run(["python3", "-I", "-c",
                    "import sys; from PIL import Image; Image.open(sys.argv[1]).convert('RGB').save(sys.argv[2], quality=92, method=6)",
                    png, webp], check=True)
    print("wrote", webp)


# --------------------------------------------------------------------------
# Set pieces

def chrome(name, tint=(0.05, 0.05, 0.07), rough=0.22):
    return pp.metal_mat(name, tint, rough)


def build_set():
    """Kerb (1 m long, along +X), end post with cap, rail tube (1 m long).
    Emissive parts are white: the game tints them (rails take the floor's
    colour, post caps each side's colour). Units: metres, origin on the floor."""
    U = 0.01
    pieces = []
    # Kerb: a low bevelled chrome strip with a recessed lit groove.
    k = pp.add_box("Kerb", (1.0, 10 * U, 4 * U), (0.0, 0.0, 2 * U), bevel=1.2 * U, segments=3)
    k.data.materials.append(chrome("KerbChrome"))
    pieces.append(k)
    g = pp.add_box("KerbGlow", (1.0, 1.2 * U, 0.6 * U), (0.0, 0.0, 4.1 * U))
    g.data.materials.append(pp.emission_mat("KerbGlowMat", (1, 1, 1), 1.0))
    pieces.append(g)
    # Rail tube: a lit capsule-like cylinder, 1 m along +X.
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=2.2 * U, depth=1.0, location=(0, 0, 0))
    r = bpy.context.active_object
    r.name = "RailTube"
    r.rotation_euler.y = math.radians(90)
    bpy.ops.object.transform_apply(rotation=True)
    bpy.ops.object.shade_smooth()
    r.data.materials.append(pp.emission_mat("RailTubeMat", (1, 1, 1), 1.0))
    pieces.append(r)
    # End post: chrome column with a chamfered top, a cap that glows, and a
    # thin lit ring near the floor.
    p = pp.add_box("Post", (14 * U, 14 * U, 30 * U), (0, 0, 15 * U), bevel=2 * U, segments=3)
    p.data.materials.append(chrome("PostChrome"))
    pieces.append(p)
    c = pp.add_box("PostCap", (15 * U, 15 * U, 3 * U), (0, 0, 31.5 * U), bevel=0.8 * U, segments=2)
    c.data.materials.append(pp.emission_mat("PostCapMat", (1, 1, 1), 1.0))
    pieces.append(c)
    ring = pp.add_box("PostRing", (14.6 * U, 14.6 * U, 1.0 * U), (0, 0, 5 * U))
    ring.data.materials.append(pp.emission_mat("PostRingMat", (1, 1, 1), 1.0))
    pieces.append(ring)
    pieces += build_gate()
    return pieces


def build_gate():
    """The gate over the far goal line: two chrome pylons, a beam with a
    centre sign, braces. Spans Blender Y (across the field); its front (toward
    the camera) is -X. "Gate" is chrome, "GateGlow" is white (tinted in game
    with the opponent's colour, flaring on a goal)."""
    half, top = 3.56, 1.55
    metal = chrome("GateChrome", (0.06, 0.06, 0.08), 0.2)
    glow_m = pp.emission_mat("GateGlowMat", (1, 1, 1), 1.0)
    body, glow = [], []
    for sy in (-1.0, 1.0):
        y = sy * half
        body.append(pp.add_box("Pylon", (0.24, 0.24, top + 0.1), (0, y, (top + 0.1) / 2), bevel=0.025, segments=2))
        body.append(pp.add_box("Foot", (0.38, 0.38, 0.08), (0, y, 0.04), bevel=0.015, segments=2))
        # A brace from pylon to beam, on the inside.
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, y - sy * 0.32, top - 0.3))
        br = bpy.context.active_object
        br.scale = (0.08, 0.06, 0.9)
        br.rotation_euler.x = sy * math.radians(-45)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        body.append(br)
        # Lit strips: up the front of each pylon, and a ring near the foot.
        glow.append(pp.add_box("PylonStrip", (0.02, 0.05, top - 0.25), (-0.125, y, (top - 0.25) / 2 + 0.15)))
        glow.append(pp.add_box("PylonRing", (0.25, 0.25, 0.025), (0, y, 0.22)))
    body.append(pp.add_box("Beam", (0.2, 2 * half + 0.24, 0.17), (0, 0, top + 0.06), bevel=0.02, segments=2))
    body.append(pp.add_box("Sign", (0.08, 1.7, 0.36), (-0.04, 0, top - 0.05), bevel=0.02, segments=2))
    glow.append(pp.add_box("BeamStrip", (0.02, 2 * half - 0.3, 0.025), (-0.105, 0, top - 0.005)))
    glow.append(pp.add_box("BeamUnder", (0.06, 2 * half - 0.3, 0.015), (0, 0, top - 0.03)))
    # Chevrons on the sign, pointing at the goal line below.
    for i in range(-3, 4):
        for side in (-1, 1):
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(-0.085, i * 0.2 + side * 0.045, top - 0.05))
            c = bpy.context.active_object
            c.scale = (0.015, 0.11, 0.025)
            c.rotation_euler.x = side * math.radians(40)
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
            glow.append(c)
    g = _join(body, "Gate")
    g.data.materials.clear()
    g.data.materials.append(metal)
    gl = _join(glow, "GateGlow")
    gl.data.materials.clear()
    gl.data.materials.append(glow_m)
    return [g, gl]


def export_set():
    clear()
    build_set()
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "arena_set.glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True)
    print("wrote", path)

# --------------------------------------------------------------------------
# The Architect's walls and The Fortress's blocks

def _join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    for o in objs:
        for m in o.modifiers:
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    return obj


def build_wall(chrome_m, glow_m):
    """The Architect's wall: an armoured slab 16 x 90 x 26 game px (depth x
    length x height), origin on the floor. Chrome body with a chamfered top,
    three ribs across it, rivets, a lit seam all round near the base and a
    lit spine along the top. Length runs along Blender Y."""
    U = 0.01
    D, Lg, H = 16 * U * 0.72, 90 * U, 26 * U
    parts = []
    body = pp.add_box("WallBody", (D * 0.86, Lg, H * 0.86), (0, 0, H * 0.43), bevel=1.0 * U, segments=2)
    body.data.materials.append(chrome_m)
    parts.append(body)
    cap = pp.add_box("WallCap", (D * 0.6, Lg * 0.97, H * 0.14), (0, 0, H * 0.86 + H * 0.06), bevel=1.2 * U, segments=2)
    cap.data.materials.append(chrome_m)
    parts.append(cap)
    for k in (-1, 0, 1):    # ribs across the slab
        rib = pp.add_box("Rib", (D, 5 * U, H * 0.9), (0, k * Lg * 0.32, H * 0.45), bevel=0.8 * U, segments=2)
        rib.data.materials.append(chrome_m)
        parts.append(rib)
        for side in (-1, 1):
            for z in (0.3, 0.65):
                bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=4, radius=0.9 * U,
                                                     location=(side * D * 0.5, k * Lg * 0.32, H * z))
                r = bpy.context.active_object
                r.data.materials.append(chrome_m)
                parts.append(r)
    seam = pp.add_box("Seam", (D * 0.9, Lg * 1.005, 1.2 * U), (0, 0, H * 0.16))
    seam.data.materials.append(glow_m)
    parts.append(seam)
    spine = pp.add_box("Spine", (D * 0.22, Lg * 0.9, 1.0 * U), (0, 0, H + 0.3 * U))
    spine.data.materials.append(glow_m)
    parts.append(spine)
    for k in (-0.5, 0.5):   # panel slits between the ribs
        sl = pp.add_box("Slit", (D * 0.9, Lg * 0.18, 0.8 * U), (0, k * Lg * 0.32, H * 0.55))
        sl.data.materials.append(glow_m)
        parts.append(sl)
    return _join(parts, "Wall")


def build_fortress_block():
    """The Fortress's block: 10 x 79 x 26 game px, a chrome brick with a lit
    slot down its face and glowing end caps."""
    U = 0.01
    D, Lg, H = 10 * U * 0.72, 79 * U, 26 * U
    chrome_m = bpy.data.materials["ArmourChrome"]
    glow_m = bpy.data.materials["ArmourGlow"]
    parts = []
    body = pp.add_box("BlockBody", (D * 0.9, Lg * 0.94, H * 0.9), (0, 0, H * 0.45), bevel=0.9 * U, segments=2)
    body.data.materials.append(chrome_m)
    parts.append(body)
    top = pp.add_box("BlockTop", (D * 0.7, Lg * 0.9, H * 0.12), (0, 0, H * 0.94), bevel=0.8 * U, segments=2)
    top.data.materials.append(chrome_m)
    parts.append(top)
    slot = pp.add_box("BlockSlot", (D * 0.95, Lg * 0.7, 1.4 * U), (0, 0, H * 0.5))
    slot.data.materials.append(glow_m)
    parts.append(slot)
    for k in (-1, 1):
        endc = pp.add_box("BlockEnd", (D * 0.96, 3 * U, H * 0.96), (0, k * Lg * 0.485, H * 0.48), bevel=0.6 * U, segments=2)
        endc.data.materials.append(glow_m)
        parts.append(endc)
    return _join(parts, "FortressBlock")


def export_blocks():
    clear()
    chrome_m = pp.metal_mat("ArmourChrome", (0.32, 0.32, 0.38), 0.3)
    glow_m = pp.emission_mat("ArmourGlow", (1, 1, 1), 1.0)
    w = build_wall(chrome_m, glow_m)
    f = build_fortress_block()
    f.location.x = 2.0          # side by side in the file; the game reads each mesh by name
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "arena_blocks.glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True)
    print("wrote", path)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    if "--" in sys.argv:
        args = sys.argv[sys.argv.index("--") + 1:]
    parts = args or ["sky", "set", "blocks"]
    if "set" in parts:
        export_set()
    if "blocks" in parts:
        export_blocks()
    if "sky" in parts:
        render_sky()
