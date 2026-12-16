# Blender art for Paddle Punk

Started Dec 16 2026 as a test of pre-rendered 3D art. Dave's call after the
test: backgrounds, menu art and store art come from Blender; paddles and the
ball stay code-drawn.

**In the game:** `assets/art/arena_floor.jpg`, the arena floor, drawn under the
code grid (main.gd `_draw_background`; Art lab "Arena floor" turns it off).
Re-render it with:

    blender -b -P tools/blender/paddle_punk_sprites.py -- assets/art arena_floor

`ARENA_LIGHT` sets its brightness. Keep it dark: the ball must stay the
brightest thing on screen.

**Match art (2.0.7):** `match_art.py` renders everything else in a match into
`assets/art/` (floors 2 and 3) and `assets/art/match/` (rails, all opponent
paddles with their marks, Architect/Fortress blocks, hit and goal effects,
sparks, and the optional Blender paddle and ball). `match_art.gd` draws them.

    python tools/blender/match_art.py assets/art                 # all (~8 min on 4 cores)
    python tools/blender/match_art.py assets/art paddles hydra    # one mark
    python tools/blender/match_art.py assets/art floors 2 fx      # floor 2 + effects

Lit parts come as two PNGs: `_metal` (chrome and trim, drawn as is) and
`_light` (the tube in greys, tinted by the game), so one render covers every
paddle colour. Then run `godot --headless --path . --import` and
`scripts/shot_match_art.gd` for screenshots.

**Test only** (in `renders/`, not used by the game): the sprites and the
brighter background below. `tools/.gdignore` keeps Godot from importing them.

## What it renders

`paddle_punk_sprites.py` builds everything from primitives and procedural
shaders (no outside or AI-made assets), with a top-down orthographic camera
on a transparent background, then bakes the game's neon glow into the PNG.

| File | What |
|---|---|
| `paddle_player.png` | Player paddle: chrome housing, lit cyan tube, end caps |
| `paddle_player_hit_sheet.png` | 6-frame hit flash |
| `ball.png`, `ball_spin_sheet.png` | Ball, 12-frame spin (the band shows the spin) |
| `opponent_hydra.png`, `opponent_hydra_pulse_sheet.png` | The Hydra: orange tube, forked-heads mark cut in, gold crown spikes; 8-frame pulse |
| `background_arena.png` | 1152 x 648 arena floor: metal tiles on the 48 px grid, bolts, glowing rails, midline |

PNGs are 2x game size. Each sheet is one row of frames with a `.json` giving
frame size and fps.

## Run it

Blender 4.2+ (tested with 5.3.1):

    blender -b -P tools/blender/paddle_punk_sprites.py -- tools/blender/renders
    blender -b -P tools/blender/paddle_punk_sprites.py -- tools/blender/renders ball   # one part

Or without installing Blender: `pip install bpy` (Python 3.13) and
`python tools/blender/paddle_punk_sprites.py tools/blender/renders`.
Sprites take a few seconds; the background takes about 3 minutes on 4 CPU
cores. `PP_SCALE=1` renders at game size for quick previews.

To change the look, edit the colour constants at the top, `neon_tube_mat`
(the `core` value is how white-hot the tube centre is), `build_paddle`, or
`BG_LIGHT` for the floor brightness.

`compare_mockup.py` (needs Pillow) builds the comparison images in
`renders/` from an in-game screenshot.

## Menus and HUD (2.0.8)

`ui_art.py` renders the menu and HUD art into `assets/art/ui/` (uses the
helpers in `paddle_punk_sprites.py`):

    python tools/blender/ui_art.py assets/art/ui            # all, ~1.5 min
    python tools/blender/ui_art.py assets/art/ui panel      # one part

Parts: `panel` (button / card 9-slice frames: normal, hot, pressed),
`hud`, `slider`, `rule`, `title`, `backdrop`, `frame`. Frames are white and
tinted in game (ui_style.gd); if you change PANEL_PAD or PANEL_CORNER, change
ART_PAD / ART_MARGIN in ui_style.gd too. Art lab "Menus and HUD" switches
back to the classic flat look. `scripts/shot_ui.gd` screenshots every menu.
