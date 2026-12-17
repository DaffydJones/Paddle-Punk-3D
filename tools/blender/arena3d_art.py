"""Paddle Punk 3D: art for the 3D arena, rendered / modelled in Blender.

Parts:
  sky  - an equirectangular dusk panorama seen from the arena: black-violet
         sky with stars, a magenta glow on the horizon and a ring of distant
         neon towers fading into haze. Used as the PanoramaSky in arena_3d.gd.
         -> assets/art/3d/sky.webp
  set  - the arena's set pieces as glTF: a chrome kerb (unit length, scaled
         in game), an end post with a cap, and the rail tube.
         -> assets/art/3d/arena_set.glb

Run (Blender 4.2+, tested on 5.3.1 via `pip install bpy` on Python 3.13):
    python tools/blender/arena3d_art.py [sky] [set]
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
    scene.render.resolution_x = int(3072 * PREVIEW)
    scene.render.resolution_y = int(1536 * PREVIEW)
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
    return pieces


def export_set():
    clear()
    build_set()
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "arena_set.glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True)
    print("wrote", path)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    if "--" in sys.argv:
        args = sys.argv[sys.argv.index("--") + 1:]
    parts = args or ["sky", "set"]
    if "set" in parts:
        export_set()
    if "sky" in parts:
        render_sky()
