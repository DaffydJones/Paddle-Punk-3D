# Blender art for Paddle Punk

Started Dec 16 2026 as a test of pre-rendered 3D art. Dave's call after the
test: backgrounds, menu art and store art come from Blender; paddles and the
ball stay code-drawn.

**In the game:** `assets/art/arena_floor.webp`, the arena floor, drawn under the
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

**Scale and format (2.0.13):** everything renders at 3 PNG pixels per game
pixel (`PP_SCALE`, default 3; `match_art.gd SCALE` must match), so the art
stays sharp full screen up to 1440p. Opaque images (floors, menu backdrop)
are lossless WebP, not JPEG. The game imports `assets/art/` with mipmaps and
draws with the Linear Mipmap filter, so the big renders shrink cleanly in a
small window. With the Flatpak Blender, give the scripts full paths:

    flatpak run org.blender.Blender -b -P $PWD/tools/blender/match_art.py -- $PWD/assets/art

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

## Store and key art

`paddle_punk_key_art.py` renders the itch.io page art and the Steam capsule
set from one 3D scene: the view from behind the player's paddle down a
neon-grid arena, a split shot (two balls with trails) flying off the paddle in
a burst of sparks, the opponent at the far end, glowing rails, a wet
reflective floor running to a skyline of dark towers. The PADDLE PUNK logo is
Neon Sans (the game's title font) as neon tubes on a dark chrome backing,
rendered separately on a transparent background and laid over each format.

    python tools/blender/paddle_punk_key_art.py docs/store-art            # everything
    python tools/blender/paddle_punk_key_art.py docs/store-art steam_main # one format
    PP_PREVIEW=0.4 python tools/blender/paddle_punk_key_art.py /tmp/ka    # quick look

| Format key | Files | Size |
|---|---|---|
| `itch_cover` | `itch/paddle-punk-cover.png`, `@2x` | 630 x 500, 1260 x 1000 |
| `itch_banner` | `itch/paddle-punk-banner.png`, `@2x` | 960 x 300, 1920 x 600 |
| `itch_background` | `itch/paddle-punk-background.png` | 1920 x 1080 (dimmed, no logo) |
| `steam_header` | `steam/header_capsule_920x430.png` | 920 x 430 |
| `steam_small` | `steam/small_capsule_462x174.png` | 462 x 174 |
| `steam_main` | `steam/main_capsule_1232x706.png` | 1232 x 706 |
| `steam_vertical` | `steam/vertical_capsule_748x896.png` | 748 x 896 |
| `steam_library_capsule` | `steam/library_capsule_600x900.png` | 600 x 900 |
| `steam_library_hero` | `steam/library_hero_3840x1240.png` | 3840 x 1240 (no logo, as Steam asks) |
| `steam_library_logo` | `steam/library_logo_1280x720.png` | 1280 x 720, transparent |
| `steam_page_background` | `steam/page_background_1438x810.png` | 1438 x 810 (optional, dimmed) |

Each format has its own camera and logo spot in `FORMATS` at the top of the
script. The scene is built in `build_scene` (move the balls, trails and
paddles there); colours are the game's (main.gd). Bloom, tone and the dark
halo behind the logo are done in numpy after the render. The arena is drawn
28% shorter than the game's so the far paddle reads. All 13 files take about
15 minutes on 4 CPU cores.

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
