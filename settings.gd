extends RefCounted
## Player settings read across screens (DESIGN.md "Information shown").
## The save file stores them; main.gd sets them after loading.

## Release build (DESIGN.md "Information shown"): design info is always off
## and its switches are gone. True in release exports without the
## "playtest" feature tag (the Steam presets); the playtest presets carry
## that tag and keep the A/B test. Debug builds can try it with
## `-- --release` on the command line.
static var release := false

## Reduce flashing (Settings): no full-field goal flash, softer hit and goal
## flashes, and The Blinker's fast flicker becomes a slow pulse.
static var reduce_flashing := false

## Classic Mode (title screen): the original 2D view, seen from above, with
## up / down steering and the 2D menus. Off = the 3D arena (the main game).
## Same save, progress and achievements either way.
static var classic := false
