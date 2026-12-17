"""Paddle Punk: Blender art for everything in a match.

Renders into assets/art/ (the game loads these; main.gd / marks.gd / fx.gd):

    floors     arena_floor.webp (floor 1, from paddle_punk_sprites.py), arena_floor_2.webp
               (hex plates), arena_floor_3.webp (circuit board); lossless WebP
    rails      match/rail_metal.png + rail_light.png: the top and bottom walls
    paddles    match/paddle_<id>_metal.png + _light.png for every opponent mark
               (marks.gd), plus paddle_plain (no mark: the player and the
               Blender paddle option); animated marks are sheets (+ .json)
    blocks     match/block_metal.png + block_light.png: Architect walls, Fortress blocks
    fx         match/fx_ring.png, fx_nova.png (sheets), fx_spark.png
    ball       match/ball.png + ball_spin_sheet.png (Blender ball option)

Two layers per lit object, so the game can colour them: `_metal` is the
untinted chrome housing (and any gold or white trim), `_light` is the lit
tube in greys, which the game multiplies by the paddle's colour. That keeps
one render per mark for every colour (base magenta, Elite orange, floors),
and the tubes come out in their colour instead of white-hot (Dave's note on
the first test). Effects are white and tinted in game the same way.

Run (Blender 4.2+, or `pip install bpy` with Python 3.13):
    python tools/blender/match_art.py assets/art [part ...]
    blender -b -P tools/blender/match_art.py -- assets/art [part ...]
Parts: floors rails paddles blocks fx ball (default: all). `paddles` also
takes ids: `paddles hydra wall`. Floors take ~3 min each on 4 cores; the rest
under 5 minutes together.

Everything is built from primitives and procedural shaders here: no outside
or AI-made assets.
"""

import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402

import paddle_punk_sprites as pps  # noqa: E402
from paddle_punk_sprites import (add_box, add_capsule, add_plane, blur, camera, emission_mat,  # noqa: E402
                                 link, metal_mat, render_rgba, reset_scene, save_png, studio_lights)

SCALE = pps.SCALE
PW, PH = 16.0, 100.0          # paddle (main.gd PADDLE_SIZE)
PM = 12.0                     # margin around the paddle in its frame (crown, repeller spikes, glow)
FRAME = (PW + 2 * PM, PH + 2 * PM)
GOLD = (0.95, 0.48, 0.1)       # amber: the first test's gold read too yellow
FIELD = pps.FIELD


# --------------------------------------------------------------------------
# Helpers

def gp(x, y, z=0.0):
    """Paddle-local game coords (0..16 left to right, 0..100 top to bottom,
    as marks.gd draws them) -> Blender coords (paddle centred, y up)."""
    return (x - PW / 2.0, PH / 2.0 - y, z)


def grey_tube_mat(name, edge=0.55, strength=1.0):
    """The lit tube for the light layer: 1.0 where it faces the camera,
    `edge` at its sides. The game multiplies it by the paddle colour, so the
    tube is its colour all over, brightest down the middle (no white core)."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.5
    pw = nt.nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = 0.6
    nt.links.new(lw.outputs["Facing"], pw.inputs[0])
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["To Min"].default_value = 1.0
    mr.inputs["To Max"].default_value = edge
    nt.links.new(pw.outputs[0], mr.inputs["Value"])
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = strength
    nt.links.new(mr.outputs[0], em.inputs["Color"])
    nt.links.new(em.outputs[0], out.inputs[0])
    return mat


def gold_mat(name="Gold", glow=0.35):
    return metal_mat(name, GOLD, 0.38, GOLD, glow * 0.5)


def white_mat(name="Lit", strength=1.0):
    return emission_mat(name, (1.0, 1.0, 1.0), strength)


def prism(name, pts, z0, z1, mat=None):
    """A flat polygon (game coords) extruded from z0 to z1."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bottom = [bm.verts.new(gp(x, y, z0)) for x, y in pts]
    top = [bm.verts.new(gp(x, y, z1)) for x, y in pts]
    bm.faces.new(bottom[::-1])
    bm.faces.new(top)
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([bottom[i], bottom[j], top[j], top[i]])
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def seg_pts(a, b, w):
    """A w-wide strip from a to b (game coords), as 4 corners."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    ln = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / ln * w / 2.0, dx / ln * w / 2.0
    return [(a[0] + nx, a[1] + ny), (b[0] + nx, b[1] + ny), (b[0] - nx, b[1] - ny), (a[0] - nx, a[1] - ny)]


def circle_pts(c, r, n=20):
    return [(c[0] + r * math.cos(2 * math.pi * i / n), c[1] + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


class Paddle:
    """One opponent paddle: chrome housing, lit tube, and its mark as
    grooves cut into both (a collection of cutters), plus raised trim."""

    def __init__(self, tube_edge=0.3):
        self.cutters = bpy.data.collections.new("Cutters")
        bpy.context.scene.collection.children.link(self.cutters)
        self.housing = add_box("Housing", (PW, PH, 6.0), (0, 0, 0), bevel=2.5)
        self.housing.data.materials.append(metal_mat("Chrome", (0.07, 0.07, 0.09), 0.28))
        channel = add_box("Channel", (PW - 5.0, PH - 14.0, 10.0), (0, 0, 4.0), bevel=2.0)
        self._cut(self.housing, channel)
        self.tube = add_capsule("Tube", PH - 15.0, (PW - 6.0) / 2.0, (0, 0, 2.0))
        self.tube.scale.z = 0.8
        self.tube.data.materials.append(grey_tube_mat("Tube", tube_edge))
        for sgn in (-1, 1):
            cap = add_box("Cap", (PW - 6.0, 3.0, 2.0), (0, sgn * (PH / 2.0 - 3.5), 3.2), bevel=0.8, segments=2)
            cap.data.materials.append(metal_mat("CapMat", (0.45, 0.45, 0.5), 0.18))
        self.trim = []         # objects in the metal layer that sit above the tube
        self.has_cuts = False

    def _cut(self, target, cutter):
        mod = target.modifiers.new("Cut", "BOOLEAN")
        mod.operation = "DIFFERENCE"
        mod.object = cutter
        mod.solver = "EXACT"
        cutter.hide_render = True

    def finish(self):
        """Marks are cut into the housing only. Over the tube, the cutters
        become holdouts in the light layer (render_layers), so the tube
        goes dark there and the groove in the channel below shows through."""
        if self.has_cuts:
            mod = self.housing.modifiers.new("Mark", "BOOLEAN")
            mod.operation = "DIFFERENCE"
            mod.operand_type = "COLLECTION"
            mod.collection = self.cutters
            mod.solver = "EXACT"
        self.cutters.hide_render = True

    # Mark pieces (game coords). Cuts go 5 px deep, through the tube.
    def cut_poly(self, pts):
        obj = prism("Cutter", pts, -1.5, 12.0)
        bpy.context.scene.collection.objects.unlink(obj)
        self.cutters.objects.link(obj)
        self.has_cuts = True

    def groove(self, a, b, w=2.2):
        self.cut_poly(seg_pts(a, b, w))

    def grooves(self, pts, w=2.2):
        for i in range(len(pts) - 1):
            self.groove(pts[i], pts[i + 1], w)
            self.cut_poly(circle_pts(pts[i + 1], w / 2.0, 8))     # round joints

    def hole(self, c, r):
        self.cut_poly(circle_pts(c, r))

    def raised(self, pts, mat, z=5.0, depth=1.6):
        obj = prism("Trim", pts, z - depth, z, mat)
        self.trim.append(obj)
        return obj

    def lit_line(self, a, b, w=1.6, strength=1.0):
        return self.raised(seg_pts(a, b, w), white_mat("LitLine", strength), 6.0, 1.0)

    def lit_ring(self, c, r, w=1.4, n=24):
        for i in range(n):
            a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            self.lit_line((c[0] + r * math.cos(a0), c[1] + r * math.sin(a0)),
                          (c[0] + r * math.cos(a1), c[1] + r * math.sin(a1)), w)

    def crown(self):
        """Bosses: five gold spikes off the back edge (the AI's back is +x)."""
        g = gold_mat("Crown", 0.25)
        for i in range(5):
            y = PH * (i + 0.5) / 5.0
            self.raised([(PW - 0.5, y - 4.5), (PW + 7.5, y), (PW - 0.5, y + 4.5)], g, 2.5, 3.0)


# --------------------------------------------------------------------------
# The marks (marks.gd draws the classic versions; same shapes, in metal)

def mark_shapes(pad, mid, t):
    """Adds opponent `mid`'s mark to `pad`. `t` (0..1) is the animation
    phase for the animated marks."""
    w, h = PW, PH
    cx, cy = w / 2.0, h / 2.0
    if mid == "wall":
        y = 12.0
        while y < h - 4.0:
            pad.groove((0.0, y), (w, y), 2.0)
            y += 12.0
    elif mid == "sniper":
        pad.lit_ring((cx, cy), w * 0.55, 1.2)
        pad.lit_line((cx, cy - w * 0.9), (cx, cy + w * 0.9), 1.0)
        pad.lit_line((cx - w * 0.3, cy), (cx + w * 0.3, cy), 1.0)
    elif mid == "spinner":
        y2 = -w
        while y2 < h:
            pad.groove((0.0, y2 + w), (w, y2), 2.0)
            y2 += 10.0
    elif mid == "changeup":
        pad.cut_poly([(2.0, cy), (w - 2.0, cy), (w - 2.0, h - 3.0), (2.0, h - 3.0)])
    elif mid == "leech":
        for i in range(6):
            ty = h * (i + 0.5) / 6.0
            pad.cut_poly([(-1.0, ty - 4.0), (5.0, ty), (-1.0, ty + 4.0)])
    elif mid == "pendulum":
        py = cy + math.sin(t * 2 * math.pi) * (h * 0.38)
        pad.hole((cx, py), w * 0.32)
        pad.groove((cx, 4.0), (cx, py), 1.2)               # the rod it swings on
    elif mid == "bounty":
        d = w * 0.45
        pad.raised([(cx, cy - d * 1.6), (cx + d, cy), (cx, cy + d * 1.6), (cx - d, cy)], gold_mat("Bounty", 0.5), 6.0, 2.0)
    elif mid == "twins":
        pad.groove((w * 0.3, 4.0), (w * 0.3, h - 4.0), 2.0)
        pad.groove((w * 0.7, 4.0), (w * 0.7, h - 4.0), 2.0)
    elif mid == "blinker":
        y3 = 8.0
        while y3 < h - 8.0:
            pad.cut_poly([(-1.0, y3), (w + 1.0, y3), (w + 1.0, y3 + 4.0), (-1.0, y3 + 4.0)])
            y3 += 16.0
    elif mid == "tide":
        pts = []
        for i in range(25):
            k = i / 24.0
            pts.append((cx + math.sin(k * 2 * math.pi * 2.0 + t * 2 * math.pi) * w * 0.3, 3.0 + k * (h - 6.0)))
        pad.grooves(pts, 2.0)
    elif mid == "shrinker":
        for sgn in (-1.0, 1.0):
            ay = cy + sgn * h * 0.3
            pad.cut_poly([(2.0, ay), (w - 2.0, ay), (cx, ay - sgn * w * 0.6)])
    elif mid == "lobber":
        for i in range(5):
            pad.hole((cx, h * (i + 0.5) / 5.0), w * 0.18)
    elif mid == "bruiser":
        for i in range(4):
            ky = h * (i * 2 + 1) / 8.0
            pad.cut_poly([(w - 5.0, ky - 3.0), (w + 1.0, ky - 3.0), (w + 1.0, ky + 3.0), (w - 5.0, ky + 3.0)])
            pad.raised([(w - 0.5, ky - 3.5), (w + 3.0, ky - 2.5), (w + 3.0, ky + 2.5), (w - 0.5, ky + 3.5)],
                       metal_mat("Knuckle", (0.4, 0.4, 0.45), 0.2), 3.0, 4.0)
    elif mid == "gambler":
        for px, py in [(-0.25, -0.12), (0.25, -0.04), (-0.25, 0.04), (0.25, 0.12)]:
            pad.hole((cx + px * w * 1.4, cy + py * h), w * 0.14)
    elif mid == "mirror":
        pad.lit_line((1.5, 2.0), (1.5, h - 2.0), 1.8)
        pad.lit_line((w - 1.5, 2.0), (w - 1.5, h - 2.0), 1.8)
    elif mid == "phantom":
        pad.cut_poly([(3.0, 3.0), (w - 3.0, 3.0), (w - 3.0, h - 3.0), (3.0, h - 3.0)])
    elif mid == "saboteur":
        for i in range(3):
            sy = h * (i + 0.5) / 3.0
            k = w * 0.35
            pad.groove((cx - k, sy - k), (cx + k, sy + k), 2.0)
            pad.groove((cx - k, sy + k), (cx + k, sy - k), 2.0)
    elif mid == "jammer":
        zz = [(cx + (w * 0.28 if i % 2 == 0 else -w * 0.28), 4.0 + (h - 8.0) * i / 8.0) for i in range(9)]
        pad.grooves(zz, 2.0)
    elif mid == "repeller":
        m = metal_mat("Spike", (0.75, 0.75, 0.8), 0.15)
        for i in range(4):
            py = h * (i + 0.5) / 4.0
            pad.raised([(0.5, py - 5.0), (-6.5, py), (0.5, py + 5.0)], m, 2.5, 3.0)
    elif mid == "squeeze":
        pad.cut_poly([(-1, 6.0), (w + 1, 6.0), (w + 1, 9.0), (-1, 9.0)])
        pad.cut_poly([(-1, h - 9.0), (w + 1, h - 9.0), (w + 1, h - 6.0), (-1, h - 6.0)])
        pad.cut_poly([(cx - 1.0, 6.0), (cx + 1.0, 6.0), (cx + 1.0, 16.0), (cx - 1.0, 16.0)])
        pad.cut_poly([(cx - 1.0, h - 16.0), (cx + 1.0, h - 16.0), (cx + 1.0, h - 6.0), (cx - 1.0, h - 6.0)])
    # Bosses
    elif mid == "champion":
        g = gold_mat("Belt", 0.35)
        pad.raised([(-0.5, cy - 7.0), (w + 0.5, cy - 7.0), (w + 0.5, cy + 7.0), (-0.5, cy + 7.0)], g, 6.0, 2.5)
        pad.raised([(cx - 2.0, cy - 4.0), (cx + 2.0, cy - 4.0), (cx + 2.0, cy + 4.0), (cx - 2.0, cy + 4.0)],
                   metal_mat("Buckle", (0.05, 0.05, 0.06), 0.3), 6.8, 1.0)
    elif mid == "collector":
        g = gold_mat("Coin", 0.35)
        for i in range(3):
            c = (cx, h * (i + 0.5) / 3.0)
            outer = circle_pts(c, w * 0.36, 20)
            pad.raised(outer, g, 6.0, 2.0)
            pad.raised(circle_pts(c, w * 0.18, 16), metal_mat("CoinHole", (0.04, 0.04, 0.05), 0.4), 6.5, 0.6)
    elif mid == "eclipse":
        pad.cut_poly([(cx, 2.0), (w + 1.0, 2.0), (w + 1.0, h - 2.0), (cx, h - 2.0)])
    elif mid == "vortex":
        pts = []
        for i in range(28):
            a2 = i * 0.5
            rr = 1.0 + i * 0.24
            pts.append((cx + math.cos(a2 + t * 2 * math.pi) * rr, cy + math.sin(a2 + t * 2 * math.pi) * rr))
        pad.grooves(pts, 1.5)
    elif mid == "usurper":
        pad.cut_poly([(2.0, cy), (w - 2.0, cy - 8.0), (w - 2.0, cy + 8.0)])
    elif mid == "hydra":
        for sgn in (-1.0, 0.0, 1.0):
            pad.groove((w - 3.0, cy), (2.0, cy + sgn * h * 0.3), 2.2)
        pad.hole((w - 3.0, cy), 2.2)
    elif mid == "conductor":
        for i in range(5):
            pad.groove((-1.0, cy - 12.0 + i * 6.0), (w + 1.0, cy - 12.0 + i * 6.0), 1.5)
    elif mid == "gatekeeper":
        pad.hole((cx, cy - 4.0), w * 0.25)
        pad.cut_poly([(cx - 2.0, cy - 2.0), (cx + 2.0, cy - 2.0), (cx + 4.0, cy + 10.0), (cx - 4.0, cy + 10.0)])
    elif mid == "fortress":
        for i in range(5):
            fy = h * (i * 2 + 1) / 10.0
            pad.cut_poly([(-1.0, fy - 4.0), (4.0, fy - 4.0), (4.0, fy + 4.0), (-1.0, fy + 4.0)])
    elif mid == "hive":
        for i in range(4):
            hc = (cx + (w * 0.15 if i % 2 == 0 else -w * 0.15), h * (i + 0.5) / 4.0)
            hexa = [(hc[0] + w * 0.3 * math.cos(2 * math.pi * k / 6.0), hc[1] + w * 0.3 * math.sin(2 * math.pi * k / 6.0)) for k in range(7)]
            pad.grooves(hexa, 1.5)
    elif mid == "juggler":
        m = white_mat("JugglerBall", 1.2)
        for sgn in (-1.0, 1.0):
            pad.raised(circle_pts((cx, cy + sgn * h * 0.18), w * 0.28, 20), m, 6.5, 1.5)
    elif mid == "architect":
        pad.groove((cx, 4.0), (cx, h - 4.0), 1.5)
        for i in range(4):
            gy = h * (i + 1) / 5.0
            pad.groove((2.0, gy), (w - 2.0, gy), 1.5)


MARKS = ["plain", "wall", "sniper", "spinner", "changeup", "leech", "pendulum", "bounty", "twins", "blinker", "tide",
         "shrinker", "lobber", "bruiser", "gambler", "mirror", "phantom", "saboteur", "jammer", "repeller", "squeeze",
         "champion", "collector", "eclipse", "vortex", "usurper", "hydra", "conductor", "gatekeeper", "fortress",
         "hive", "juggler", "architect"]
BOSSES = {"champion", "collector", "eclipse", "vortex", "usurper", "hydra", "conductor", "gatekeeper", "fortress",
          "hive", "juggler", "architect"}
# Animated marks: frames, and seconds per loop (marks.gd: pendulum sin(clock*3),
# tide clock*2, vortex clock*3).
ANIMATED = {"pendulum": (12, 2 * math.pi / 3.0), "tide": (12, math.pi), "vortex": (12, 2 * math.pi / 3.0)}


def light_glow(px, spread=6.0, strength=0.9):
    """A tight bloom around the lit tube (the game adds the wide glow)."""
    rgb = px[..., :3]
    s = spread * SCALE
    g = blur(rgb, s * 0.5) * strength
    out = px.copy()
    out[..., :3] = rgb + g * (1.0 - px[..., 3:4])
    out[..., 3] = np.clip(np.maximum(px[..., 3], g.max(axis=2) * 1.2), 0.0, 1.0)
    return out


def render_layers(scene, pad, out, base):
    """Metal layer: everything but the tube. Light layer: the tube alone,
    with everything else as holdout (so cut marks and trim hide it)."""
    tmp = os.path.join(out, "_raw_layer.png")
    pad.tube.hide_render = True
    metal = render_rgba(scene, tmp)
    pad.tube.hide_render = False
    others = [pad.housing] + pad.trim + [o for o in scene.objects if o.name.startswith("Cap")]
    for o in others:
        o.is_holdout = True
    pad.cutters.hide_render = False
    for o in pad.cutters.objects:
        o.hide_render = False
        o.is_holdout = True
    light = render_rgba(scene, tmp)          # no bloom: the game draws the glow behind
    return metal, light


def build_mark(mid, t=0.0):
    scene = reset_scene()
    scene.cycles.samples = 32
    studio_lights(scene)
    pad = Paddle()
    if mid != "plain":
        mark_shapes(pad, mid, t)
    if mid in BOSSES:
        pad.crown()
    pad.finish()
    camera(scene, *FRAME)
    return scene, pad


def render_paddles(out, ids=None):
    os.makedirs(out, exist_ok=True)
    meta = {}
    for mid in ids or MARKS:
        n, period = ANIMATED.get(mid, (1, 1.0))
        metals, lights = [], []
        for i in range(n):
            scene, pad = build_mark(mid, i / n)
            m, l = render_layers(scene, pad, out, mid)
            metals.append(m)
            lights.append(l)
        base = os.path.join(out, "paddle_" + mid)
        save_png(np.concatenate(metals, axis=1), base + "_metal.png")
        save_png(np.concatenate(lights, axis=1), base + "_light.png")
        meta[mid] = {"frames": n, "fps": round(n / period, 3)}
    info = {"frame": list(FRAME), "paddle": [PW, PH], "margin": PM, "scale": SCALE, "marks": meta}
    path = os.path.join(out, "paddles.json")
    if ids and os.path.exists(path):        # re-rendering a few: keep the rest
        with open(path) as f:
            old = json.load(f)
        old["marks"].update(meta)
        info["marks"] = old["marks"]
    with open(path, "w") as f:
        json.dump(info, f, indent=1, sort_keys=True)


# --------------------------------------------------------------------------
# Walls and blocks

def render_blocks(out):
    """An armoured block (The Architect's walls, The Fortress's blocks):
    a chrome case with a lit slot and rivets. 16 x 90, drawn as a 3-slice
    (ends fixed, middle stretched)."""
    scene = reset_scene()
    scene.cycles.samples = 32
    studio_lights(scene)
    w, h = 16.0, 90.0
    case = add_box("Housing", (w, h, 6.0), (0, 0, 0), bevel=1.5)
    case.data.materials.append(metal_mat("Armour", (0.09, 0.085, 0.1), 0.35))
    slot = add_box("Slot", (w - 8.0, h - 22.0, 10.0), (0, 0, 4.0), bevel=1.0)
    mod = case.modifiers.new("Slot", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.object = slot
    mod.solver = "EXACT"
    slot.hide_render = True
    tube = add_box("Tube", (w - 9.0, h - 23.0, 3.0), (0, 0, 0.5), bevel=1.2)
    tube.data.materials.append(grey_tube_mat("BlockTube", 0.5))
    trim = []
    rivet = metal_mat("Rivet", (0.5, 0.5, 0.55), 0.2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bpy.ops.mesh.primitive_uv_sphere_add(radius=1.4, location=(sx * (w / 2 - 3.2), sy * (h / 2 - 4.5), 3.0))
            r = bpy.context.active_object
            r.data.materials.append(rivet)
            trim.append(r)
    camera(scene, w + 4.0, h + 4.0)
    tmp = os.path.join(out, "_raw_block.png")
    tube.hide_render = True
    metal = render_rgba(scene, tmp)
    tube.hide_render = False
    for o in [case] + trim:
        o.is_holdout = True
    light = light_glow(render_rgba(scene, tmp), 4.0, 0.7)
    save_png(metal, os.path.join(out, "block_metal.png"))
    save_png(light, os.path.join(out, "block_light.png"))


def render_rails(out):
    """The top and bottom walls: a chrome rail with a lit strip along its
    inner edge. Drawn in the floor's colour by the game. 1152 x 12; the game
    places its centre on the field edge, so half of it shows."""
    scene = reset_scene()
    scene.cycles.samples = 32
    studio_lights(scene, 400.0)
    W = FIELD[0]
    housing = add_box("Housing", (W + 40.0, 12.0, 5.0), (0, 0, 0), bevel=1.5)
    housing.data.materials.append(metal_mat("Rail", (0.08, 0.075, 0.1), 0.3))
    groove = add_box("Groove", (W + 60.0, 4.0, 8.0), (0, -1.5, 3.0), bevel=1.0)
    mod = housing.modifiers.new("Groove", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.object = groove
    mod.solver = "EXACT"
    groove.hide_render = True
    strip = add_capsule("Strip", W + 50.0, 1.8, (0, -1.5, 0.8), 24)
    strip.rotation_euler.z = math.pi / 2
    strip.data.materials.append(grey_tube_mat("RailTube", 0.6))
    # Bolts every 96 px, between the grid lines.
    bolt = metal_mat("Bolt", (0.45, 0.45, 0.5), 0.25)
    bolts = []
    for i in range(13):
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=1.6, depth=1.0, location=(-W / 2 + 48 * (2 * i), 3.2, 2.6))
        b = bpy.context.active_object
        b.data.materials.append(bolt)
        bolts.append(b)
    camera(scene, W, 12.0)
    tmp = os.path.join(out, "_raw_rail.png")
    strip.hide_render = True
    metal = render_rgba(scene, tmp)
    strip.hide_render = False
    for o in [housing] + bolts:
        o.is_holdout = True
    light = light_glow(render_rgba(scene, tmp), 4.0, 0.8)
    # The rail sits on the top edge as rendered (lit side down, toward the
    # field). The game flips it for the bottom wall.
    save_png(metal, os.path.join(out, "rail_metal.png"))
    save_png(light, os.path.join(out, "rail_light.png"))


# --------------------------------------------------------------------------
# Effects (white, tinted and faded in game)

def fx_scene(size):
    scene = reset_scene()
    scene.cycles.samples = 16
    scene.cycles.use_denoising = False
    camera(scene, size, size)
    return scene


def render_fx(out):
    """fx_ring: a shockwave ring with shards flying off it (paddle hits,
    Ghost, Blink). fx_nova: a starburst with rays and a double ring (goals,
    fireworks). fx_spark: one hot shard (the sparks). 128 x 128 game px frames,
    the ring's outer radius at full size is 60 px (the game scales it)."""
    rnd = random.Random(7)
    size = 128.0
    shards = [(rnd.uniform(0, 2 * math.pi), rnd.uniform(0.7, 1.15), rnd.uniform(0.6, 1.2)) for _ in range(14)]
    frames = []
    n = 10
    for i in range(n):
        t = (i + 0.5) / n
        scene = fx_scene(size)
        ease = 1.0 - (1.0 - t) ** 2.2
        r = 8.0 + 52.0 * ease
        thick = 5.0 * (1.0 - t) + 0.8
        bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=thick / 2.0, major_segments=64, minor_segments=8)
        ring = bpy.context.active_object
        ring.scale.z = 0.2
        ring.data.materials.append(white_mat("Ring", 1.0))
        for a, sp, ln in shards:
            d = r * sp
            L = (4.0 + 6.0 * ln) * (1.0 - 0.6 * t)
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(math.cos(a) * d, math.sin(a) * d, 0.0))
            c = bpy.context.active_object
            c.scale = (L, 1.6 * (1.0 - 0.5 * t), 0.5)          # a shard pointing outward
            c.rotation_euler.z = a
            c.data.materials.append(white_mat("Shard", 1.0))
        px = render_rgba(scene, os.path.join(out, "_raw_fx.png"))
        frames.append(pps.add_glow(px, 8.0, 0.9))
    sheet(frames, os.path.join(out, "fx_ring.png"), 30)

    rays = [(rnd.uniform(0, 2 * math.pi), rnd.uniform(0.5, 1.0)) for _ in range(18)]
    frames = []
    n = 14
    for i in range(n):
        t = (i + 0.5) / n
        scene = fx_scene(size)
        ease = 1.0 - (1.0 - t) ** 2.5
        if t < 0.35:                                         # the flash at the centre
            bpy.ops.mesh.primitive_uv_sphere_add(radius=10.0 * (1.0 - t / 0.35) + 2.0, location=(0, 0, 0))
            bpy.context.active_object.data.materials.append(white_mat("Core", 1.0))
        for k, rr in enumerate((1.0, 0.7)):
            r = (6.0 + 54.0 * ease) * rr
            th = (4.0 if k == 0 else 2.0) * (1.0 - t) + 0.6
            bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=th / 2.0, major_segments=72, minor_segments=8)
            bpy.context.active_object.scale.z = 0.2
            bpy.context.active_object.data.materials.append(white_mat("NovaRing", 1.0))
        for a, ln in rays:
            inner = 6.0 + 40.0 * ease
            L = 24.0 * ln * (1.0 - t) + 2.0
            d = inner + L / 2.0
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(math.cos(a) * d, math.sin(a) * d, 0.0))
            ray = bpy.context.active_object
            ray.scale = (L, 1.2 * (1.0 - 0.6 * t), 0.5)
            ray.rotation_euler.z = a
            ray.data.materials.append(white_mat("Ray", 1.0))
        px = render_rgba(scene, os.path.join(out, "_raw_fx.png"))
        frames.append(pps.add_glow(px, 10.0, 1.0))
    sheet(frames, os.path.join(out, "fx_nova.png"), 30)

    scene = reset_scene()
    scene.cycles.samples = 16
    camera(scene, 16.0, 16.0)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1.0, location=(0, 0, 0), segments=16, ring_count=8)
    s = bpy.context.active_object
    s.scale = (5.0, 1.1, 1.0)                                # a streak along +x (the game rotates it)
    s.data.materials.append(white_mat("Spark", 1.0))
    px = render_rgba(scene, os.path.join(out, "_raw_fx.png"))
    save_png(pps.add_glow(px, 4.0, 1.0), os.path.join(out, "fx_spark.png"))


def sheet(frames, path, fps):
    save_png(np.concatenate(frames, axis=1), path)
    h, w = frames[0].shape[:2]
    with open(os.path.splitext(path)[0] + ".json", "w") as f:
        json.dump({"frame_width": w, "frame_height": h, "frames": len(frames), "fps": fps, "scale": SCALE}, f, indent=1)


# --------------------------------------------------------------------------
# Floors

def hex_floor(out, name):
    """Floor 2: hexagonal armour plates with dark gaps and a bolt in each."""
    scene = reset_scene()
    scene.render.film_transparent = False
    W, H = FIELD
    base = add_plane("Base", W + 40, H + 40, (0, 0, -1.0))
    base.data.materials.append(metal_mat("Gap", (0.008, 0.006, 0.014), 0.6))
    r = 26.0
    plate = metal_mat("Plate", (0.06, 0.05, 0.09), 0.38)
    plate2 = metal_mat("Plate2", (0.085, 0.07, 0.12), 0.3)
    bolt = metal_mat("Bolt", (0.3, 0.28, 0.36), 0.3)
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=r - 2.2, depth=2.0, location=(0, 0, -100))
    src = bpy.context.active_object
    bev = src.modifiers.new("Bevel", "BEVEL")
    bev.width = 1.2
    bev.segments = 2
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=1.8, depth=1.0, location=(0, 0, -100))
    bsrc = bpy.context.active_object
    bsrc.data.materials.append(bolt)
    rnd = random.Random(11)
    dx = r * 1.5
    dy = r * math.sqrt(3.0)
    col = 0
    x = -W / 2 - r
    while x < W / 2 + r:
        y = -H / 2 - r + (dy / 2 if col % 2 else 0.0)
        while y < H / 2 + r:
            p = src.copy()
            p.data = src.data.copy()
            p.data.materials.append(plate if rnd.random() < 0.6 else plate2)
            p.location = (x, y, 0.0)
            p.rotation_euler.z = math.pi / 6.0      # flat top (the cylinder has a point at +y)
            link(p)
            if rnd.random() < 0.5:
                b = bsrc.copy()
                b.location = (x, y, 1.2)
                link(b)
            y += dy
        x += dx
        col += 1
    bpy.data.objects.remove(src)
    bpy.data.objects.remove(bsrc)
    floor_light(scene)
    write_floor(scene, out, name)


def circuit_floor(out, name):
    """Floor 3: a dark circuit board: raised copper-dark traces that turn
    at 45 degrees, pads and chips, on matte board."""
    scene = reset_scene()
    scene.render.film_transparent = False
    W, H = FIELD
    board = add_plane("Board", W + 40, H + 40, (0, 0, 0))
    bm = metal_mat("Board", (0.012, 0.012, 0.02), 0.7)
    bm.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = 0.2
    board.data.materials.append(bm)
    trace = metal_mat("Trace", (0.09, 0.075, 0.11), 0.3)
    pad_m = metal_mat("Pad", (0.32, 0.3, 0.38), 0.25)
    chip_m = metal_mat("Chip", (0.025, 0.025, 0.035), 0.45)
    rnd = random.Random(5)
    G = 24.0
    used = set()

    def seg(a, b, wdt=3.0):
        dx, dy = b[0] - a[0], b[1] - a[1]
        ln = math.hypot(dx, dy)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.6))
        o = bpy.context.active_object
        o.scale = (ln + wdt * 0.5, wdt, 1.0)
        o.rotation_euler.z = math.atan2(dy, dx)
        o.data.materials.append(trace)

    def pad(c, r=4.0):
        bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=r, depth=1.4, location=(c[0], c[1], 0.7))
        bpy.context.active_object.data.materials.append(pad_m)

    dirs = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
    for _ in range(70):
        x = round(rnd.uniform(-W / 2, W / 2) / G) * G
        y = round(rnd.uniform(-H / 2, H / 2) / G) * G
        d = rnd.randrange(8)
        pts = [(x, y)]
        for _ in range(rnd.randint(3, 9)):
            if rnd.random() < 0.35:
                d = (d + rnd.choice((-1, 1))) % 8
            steps = rnd.randint(1, 4)
            nx, ny = x + dirs[d][0] * G * steps, y + dirs[d][1] * G * steps
            if abs(nx) > W / 2 + 20 or abs(ny) > H / 2 + 20:
                break
            key = (round(nx), round(ny))
            if key in used:
                break
            used.add(key)
            seg((x, y), (nx, ny), rnd.choice((2.5, 3.0, 4.0)))
            x, y = nx, ny
            pts.append((x, y))
        if len(pts) > 1:
            pad(pts[0])
            pad(pts[-1])
    for _ in range(9):                                       # chips, kept off the centre lane
        cx = rnd.choice((-1, 1)) * rnd.uniform(140, W / 2 - 60)
        cy = rnd.uniform(-H / 2 + 60, H / 2 - 60)
        cw, ch = rnd.choice(((72, 48), (48, 48), (96, 40)))
        chip = add_box("Chip", (cw, ch, 4.0), (cx, cy, 2.0), bevel=1.0)
        chip.data.materials.append(chip_m)
        for k in range(int(cw // 8)):
            for sgn in (-1, 1):
                pin = add_box("Pin", (2.5, 6.0, 1.0), (cx - cw / 2 + 4 + k * 8, cy + sgn * (ch / 2 + 2.5), 0.6))
                pin.data.materials.append(pad_m)
    floor_light(scene)
    write_floor(scene, out, name)


def floor_light(scene):
    W, H = FIELD
    spot = bpy.data.lights.new("Pool", "SPOT")
    spot.energy = pps.ARENA_LIGHT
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


def write_floor(scene, out, name):
    scene.cycles.samples = 64
    scene.render.image_settings.file_format = "WEBP"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.image_settings.quality = 100       # 100 = lossless WebP (no JPEG noise in the dark tiles)
    scene.render.filepath = os.path.join(out, name)
    bpy.ops.render.render(write_still=True)
    print("wrote", scene.render.filepath)


def render_floors(out, which=None):
    which = which or ["1", "2", "3"]
    if "1" in which:
        pps.render_arena_floor(out)
    if "2" in which:
        hex_floor(out, "arena_floor_2.webp")
    if "3" in which:
        circuit_floor(out, "arena_floor_3.webp")


def render_ball(out):
    """The Blender ball option: paddle_punk_sprites' ball, less white-hot."""
    pps.render_ball(out)


# --------------------------------------------------------------------------

def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    art = os.path.abspath(argv[0] if argv else "assets/art")
    match = os.path.join(art, "match")
    os.makedirs(match, exist_ok=True)
    parts = argv[1:] or ["floors", "rails", "paddles", "blocks", "fx", "ball"]
    i = 0
    while i < len(parts):
        part = parts[i]
        extra = []
        while i + 1 < len(parts) and parts[i + 1] not in ("floors", "rails", "paddles", "blocks", "fx", "ball"):
            extra.append(parts[i + 1])
            i += 1
        if part == "floors":
            render_floors(art, extra)
        elif part == "rails":
            render_rails(match)
        elif part == "paddles":
            render_paddles(match, extra)
        elif part == "blocks":
            render_blocks(match)
        elif part == "fx":
            render_fx(match)
        elif part == "ball":
            render_ball(match)
        i += 1
    for d in (art, match):
        for f in os.listdir(d):
            if f.startswith("_raw_"):
                os.remove(os.path.join(d, f))


if __name__ == "__main__":
    main()
