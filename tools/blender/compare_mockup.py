"""Builds the comparison images for the Blender test (needs Pillow: pip install pillow).
    python tools/blender/compare_mockup.py <blender out dir> <in-game screenshot of The Hydra> <out dir>
The screenshot comes from scripts/shot_itch.gd (05-hydra.png)."""
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFont
B, shot, out = sys.argv[1], sys.argv[2], sys.argv[3]
S = 2
def sprite(name, frame=None):
    im = Image.open(f"{B}/{name}.png").convert("RGBA")
    if frame is not None:
        n, i = frame
        w = im.width // n
        im = im.crop((i*w, 0, (i+1)*w, im.height))
    return im.resize((im.width//S, im.height//S), Image.LANCZOS)
cur = Image.open(shot).convert("RGBA")
bg = Image.open(f"{B}/background_arena.png").convert("RGBA").resize((1152, 648), Image.LANCZOS)
mock = bg.copy()
def put(im, cx, cy, sx=1.0, sy=1.0):
    if sx != 1.0 or sy != 1.0:
        im = im.resize((int(im.width*sx), int(im.height*sy)), Image.LANCZOS)
    mock.alpha_composite(im, (int(cx - im.width/2), int(cy - im.height/2)))
put(sprite("paddle_player"), 48, 146)
for cy in (100, 241, 403, 551):
    put(sprite("opponent_hydra"), 1104 + 4, cy, 1.0, 0.72)
put(sprite("ball_spin_sheet", (12, 2)), 248, 130)
# HUD text from the real screenshot, lightened on top (skip the paddle columns).
hud = cur.copy()
d = ImageDraw.Draw(hud)
d.rectangle((0, 140, 1152, 600), fill=(0, 0, 0, 255))
d.rectangle((0, 60, 80, 640), fill=(0, 0, 0, 255))
d.rectangle((1070, 50, 1152, 600), fill=(0, 0, 0, 255))
d.rectangle((200, 100, 300, 160), fill=(0, 0, 0, 255))
mock = ImageChops.lighter(mock.convert("RGB"), hud.convert("RGB"))
mock.save(out + "/mock-hydra-blender.png")
# Side by side (stacked), labelled.
font = ImageFont.truetype(__import__("os").path.join(__import__("os").path.dirname(__file__), "..", "..", "fonts", "Exo2.ttf"), 26)
pad = 44
sheet = Image.new("RGB", (1152, 648*2 + pad*2), (12, 10, 20))
dd = ImageDraw.Draw(sheet)
dd.text((14, 8), "NOW: code-drawn (in game, 2.0.5)", fill=(230, 230, 240), font=font)
sheet.paste(cur.convert("RGB"), (0, pad))
dd.text((14, 648 + pad + 8), "TEST: Blender-rendered sprites + background (mock-up)", fill=(230, 230, 240), font=font)
sheet.paste(mock, (0, 648 + pad*2))
sheet.save(out + "/compare-hydra-stacked.png")
# Close-ups at 3x: current crops vs Blender sprites over the same black.
Z = 3
def crop(box):
    c = cur.crop(box).convert("RGB")
    return c.resize((c.width*Z, c.height*Z), Image.NEAREST)
def spr(name, frame=None, size=None):
    im = Image.open(f"{B}/{name}.png").convert("RGBA")
    if frame is not None:
        n, i = frame; w = im.width // n; im = im.crop((i*w, 0, (i+1)*w, im.height))
    canvas = Image.new("RGBA", im.size, (5, 3, 13, 255)); canvas.alpha_composite(im)
    c = canvas.convert("RGB")
    return c.resize((int(c.width*Z/S), int(c.height*Z/S)), Image.LANCZOS)
cols = [("Paddle", crop((16, 66, 80, 226)), spr("paddle_player")),
        ("Ball", crop((224, 106, 272, 154)), spr("ball_spin_sheet", (12, 2))),
        ("Hydra (boss)", crop((1068, 60, 1140, 140)), spr("opponent_hydra"))]
W = sum(max(a.width, b.width) for _, a, b in cols) + 60*(len(cols)+1)
H = 60 + max(a.height for _, a, _ in cols) + 60 + max(b.height for _, _, b in cols) + 20
cl = Image.new("RGB", (W + 140, H), (12, 10, 20))
dc = ImageDraw.Draw(cl)
x = 200
dc.text((14, 70), "NOW", fill=(230,230,240), font=font)
y2 = 60 + max(a.height for _, a, _ in cols) + 60
dc.text((14, y2 + 10), "BLENDER", fill=(230,230,240), font=font)
for name, a, b in cols:
    w = max(a.width, b.width)
    dc.text((x, 14), name, fill=(230,230,240), font=font)
    cl.paste(a, (x + (w - a.width)//2, 60))
    cl.paste(b, (x + (w - b.width)//2, y2))
    x += w + 60
cl.save(out + "/compare-closeups-3x.png")
# Sprite sheets on dark, as-is.
for n in ("ball_spin_sheet", "paddle_player_hit_sheet", "opponent_hydra_pulse_sheet"):
    im = Image.open(f"{B}/{n}.png").convert("RGBA")
    c = Image.new("RGBA", im.size, (5, 3, 13, 255)); c.alpha_composite(im)
    c.convert("RGB").save(f"{out}/preview-{n}.png")
