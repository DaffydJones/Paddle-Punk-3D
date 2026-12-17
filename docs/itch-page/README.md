# itch.io page media

Captured from the 2.0.12 game (Blender art) at 1152×648 on Dec 16, 2026, with `scripts/shot_itch.gd`
(a bot steers the player paddle). The page text, settings and step-by-step
instructions are in the "Paddle Punk itch page kit" doc in the Claude project
(https://claude.ai/artifact/6kJX9VtJDPFpGCpasYHkjv).

- `paddle-punk-gameplay.gif`: goes in the page description, under the first paragraph.
- `paddle-punk-gameplay.mp4`: a longer cut with sound, for social posts.
- `01-…png` to `08-…png`: the itch Screenshots section, in file-name order.

## Capturing again

```
# screenshots
PADDLE_PUNK_SAVE=/tmp/pp_itch.json xvfb-run -a godot --path . --rendering-driver opengl3 \
  --resolution 1152x648 -s scripts/shot_itch.gd -- shots /tmp/shots
# clip (PNG frames + f.wav at 30 fps)
PADDLE_PUNK_SAVE=/tmp/pp_itch.json xvfb-run -a godot --path . --rendering-driver opengl3 \
  --resolution 1152x648 --write-movie /tmp/clip/f.png --fixed-fps 30 -s scripts/shot_itch.gd -- clip
# GIF: pick the frame ranges worth keeping, then
ffmpeg -framerate 30 -i /tmp/clip/f%08d.png -vf "select='between(n\,95\,202)+between(n\,210\,500)',\
setpts=N/30/TB,fps=15,scale=640:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=96:stats_mode=diff[p];\
[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" paddle-punk-gameplay.gif
```

Use a throwaway `PADDLE_PUNK_SAVE` file: the script fills the save with a
made-up tree, compendium and high score.

## Theme images (`theme/`)

- `paddle-punk-banner.png` (960×300): Edit theme > Banner. `@2x` is a sharper spare.
- `paddle-punk-background.png` (1920×1080): Edit theme > Background, no repeat, top centre,
  background colour `#05030D` so it fades into the page. The middle stays dark for the page column.
- `banner-background-source.html` draws both on a canvas (`?k=banner` or `?k=bg`, `&s=2` for 2x);
  put `NeonSans.ttf` and `Exo2.ttf` from `fonts/` next to it.
