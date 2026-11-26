extends RefCounted
## Player settings read across screens (DESIGN.md "Information shown").
## The save file stores them; main.gd sets them after loading.

## true = design build: exact numbers, twists, tiers, unlock conditions.
## false = finished-game style: names, hints and plain words, so players
## learn by playing. Testers are split at random on first launch (A/B test).
static var full_info := true
