# Paddle Punk — Game Design Doc

Nov 19, 2026 · @Dave

## Pitch and pillars

**Paddle Punk is classic paddle-and-ball where every point won earns an upgrade, and one lost match ends the run.** Short runs (15–25 minutes), simple controls, and build-crafting depth come from stacking upgrades that change how the ball and paddle behave.

- **Readable chaos.** Upgrades can stack into wild effects, but the player always sees where the ball is going.
- **Every point is a choice.** Points and matches feed decisions: which upgrade, which path, which risk.
- **One more run.** Runs are short, deaths feel fair, and each run shows the player something new.

## Core gameplay

**A match is first to 3 points against one AI paddle; the player is on the left.** The ball speeds up a little on each paddle hit and resets to base speed after a point.

- **Controls:** W/S or arrow keys to move; gamepad stick supported. One action button triggers your Active upgrade. You hold one Active at a time; picking a new one replaces it.
- **Paddle angle:** where the ball hits the paddle sets its bounce angle, so aiming is a skill.
- **One loss ends the run:** losing any match ends the run, unless Second Wind is still unused. Matches go to 3 points to keep runs short (changed from 5 after playtesting on 2026-11-19). Revisit after playtesting if it's too hard.
- **Points as currency:** each point scored drops 1 coin, spent in the shop between matches. Winning a match also pays a bonus of 1 coin per point of winning margin (3–0 pays +3, 3–2 pays +1).

## Run structure

**A run is 3 floors; each floor is 3 matches and a boss, and beating the floor 3 boss wins the run.** Between floors, the player picks the next opponent from 2 choices shown on a small map.

&#91;embedded content: run loop · one match at a time\]

Wins feed the upgrade pick and shop. A lost match ends the run (Second Wind grants one replay), and progress toward unlocks carries into the next run.

## Upgrades

**After each match won, the player picks 1 of 3 random upgrades; the shop sells more for coins.** Upgrades stack, and certain pairs combine into stronger effects. This is the starter list of 15 to build and test first.

| Upgrade | Type | Rarity | What it does |
| --- | --- | --- | --- |
| Long Paddle | Paddle | Common | Paddle 20% taller (max 5 stacks) |
| Quick Feet | Paddle | Common | Paddle moves 20% faster |
| Heavy Hit | Ball | Common | Your returns are 15% faster |
| Lucky Coin | Economy | Common | +1 coin per point scored |
| Curveball | Ball | Uncommon | Moving while hitting curves the ball |
| Dash | Active | Uncommon | Short burst of paddle speed. Cooldown 4 s |
| Pulse Shot | Active | Uncommon | Press within 0.2 s of hitting the ball: that return flies at double speed. Cooldown 8 s |
| Shield Wall | Survival | Uncommon | Blocks the first goal against you each match |
| Ricochet | Ball | Uncommon | Ball gains speed off the top and bottom walls |
| Split Shot | Active | Rare | Splits every ball in play in two, flying off at right angles to its path. Cooldown 12 s (the longest of the Actives) |
| Twin Paddle | Paddle | Rare | A second small paddle guards mid-field |
| Magnet | Paddle | Rare | Paddle pulls the ball slightly toward its centre |
| Ghost Ball | Ball | Rare | Ball turns invisible for a moment mid-flight |
| Second Wind | Survival | Rare | Once per run, a lost match is replayed instead of ending the run |
| Overtime | Rule-bender | Legendary | You win matches at 2 points instead of 3 |

**Pulse Shot variants to unlock later:** a shorter cooldown, a version that also curves the ball, or one that charges up only when you score.

**Example synergy:** Split Shot + Curveball makes every split ball curve too.

## Opponents and bosses

**Each opponent is an AI paddle with one twist; the twist is shown before the match starts.** Later floors draw tougher opponents and can stack two twists.

| Opponent | Floor | Twist |
| --- | --- | --- |
| The Rookie | 1 | Slow, sometimes misreads the ball |
| The Wall | 1–2 | Tall paddle, slow movement |
| The Sniper | 2 | Aims returns at the corners; has Heavy Hit ×3 |
| The Twins | 2–3 | Two small paddles |
| The Gambler | 2–3 | Random upgrade swapped in each point |
| The Mirror | 3 | Copies your current upgrades |

**Bosses** close each floor and have phases:

- **Floor 1 — The Gatekeeper:** a paddle that grows each time you score.
- **Floor 2 — The Juggler:** plays with 2 balls from the first serve.
- **Floor 3 — The Architect:** builds walls in mid-field that the ball bounces off; walls break after 3 hits.

## Meta-progression

**Progress between runs unlocks variety, not raw power, so skill stays the main way to win.**

- **Unlock pool:** new upgrades enter the random pool by reaching milestones (e.g. "beat The Juggler" unlocks Split Shot).
- **Paddles as characters:** unlockable starting paddles, each with a perk and a drawback (e.g. *Glass Paddle*: starts with Heavy Hit, paddle 20% shorter).
- **Heat levels:** after the first win, optional difficulty modifiers for players who want more challenge.
- **Run history:** a log of each run's upgrades and how it ended.

## Art, audio and feel

**Neon-on-black, minimal shapes: it looks great, honours original Pong, and needs no artist to start.**

- **Visuals:** glowing paddles and ball, a colour per upgrade type, particle trails that grow with ball speed.
- **Juice:** screen shake on fast hits, a brief freeze-frame on a goal, a ball that squashes on impact. These cheap effects make the game feel good.
- **Audio:** a synth "blip" whose pitch rises with ball speed, plus a synthwave music loop per floor. Free and paid asset packs both work.
- **Readability rule:** effects never hide the ball.

## Build roadmap

**Build in Godot 4 with Claude Code, one playable milestone at a time; playtest after each before moving on.**

1. **Setup:** install Godot 4, Claude Code and a Godot MCP; create the project folder.
2. **Plain Pong:** paddles, ball, scoring, one AI opponent, first to 5.
3. **Game feel pass:** paddle angle, ball speed-up, screen shake, sounds. Tune until it's fun with no upgrades.
4. **Upgrade system:** pick 1 of 3 after a match; build the 4 Common upgrades first.
5. **Run loop:** coins, floor 1 map with 3 matches and The Gatekeeper.
6. **Content:** remaining upgrades, opponents, floors 2–3 and their bosses, shop.
7. **Meta-progression:** unlocks, starting paddles, run history, save file.
8. **Polish and Steam:** menus, settings, art pass, Steamworks account ($100 fee), store page, GodotSteam for achievements.

A free playtest build after milestone 5 (e.g. on itch.io) is a good early check that the idea works.

## Open questions for the designer

- [x] Check "Paddle Punk" for conflicts on Steam and in the CIPO and USPTO trademark databases before going public.

  Checked 2026-11-19: no conflicts found.

**Decided:** single-player roguelike runs, plus a bonus local 2-player versus mode with no upgrades. It must not use the name "Pong" or copy the original's look and sounds.

**Decided:** one lost match ends the run, with no hearts. Second Wind stays as the only way to survive a loss. Revisit if playtests show it's too hard.

**Decided:** neon minimal art style, as described in Art, audio and feel.

**Decided:** version 1 runs are 3 floors of 3 matches plus a boss (12 matches, about 15–25 minutes).

**Decided:** add Active upgrades on a cooldown, starting with Pulse Shot (your idea) and Dash. One Active slot at a time.

**Decided:** working title is **Paddle Punk**, replacing "Rogue Pong" (Pong is an Atari trademark).
