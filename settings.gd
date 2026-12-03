extends RefCounted
## Player settings read across screens (DESIGN.md "Information shown").
## The save file stores them; main.gd sets them after loading.

## true = design build: exact numbers, twists, tiers, unlock conditions.
## false = finished-game style: names only, no descriptions, so players
## learn by playing. Testers are split at random on first launch (A/B test).
static var full_info := true

## Release build (DESIGN.md "Information shown"): design info is always off
## and its switches are gone. True in release exports without the
## "playtest" feature tag (the Steam presets); the playtest presets carry
## that tag and keep the A/B test. Debug builds can try it with
## `-- --release` on the command line.
static var release := false

## Reduce flashing (Settings): no full-field goal flash, softer hit and goal
## flashes, and The Blinker's fast flicker becomes a slow pulse.
static var reduce_flashing := false
