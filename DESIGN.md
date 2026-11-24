# Paddle Punk — Game Design Doc

Nov 19, 2026 · @Dave · updated Nov 23, 2026 with milestone 6 details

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
- **Points as currency:** each point scored drops 1 coin, spent in the shop. Winning a match also pays a bonus of 1 coin per point of winning margin (3–0 pays +3, 3–2 pays +1).

## Run structure

**A run is 3 floors; each floor is 3 matches, a shop and a boss, and beating the floor 3 boss wins the run.** Before each match the player picks the next opponent from 2 choices on a small map (Match 1 › Match 2 › Match 3 › Shop › Boss). Each match step has a 5% chance that one of the two cards is a shop instead: picking it skips that match (and its upgrade pick) to go shopping.

&#91;embedded content: run loop · one match at a time\]

Wins feed the upgrade pick and shop. A lost match ends the run (Second Wind grants one replay), and progress toward unlocks carries into the next run.

## Upgrades

**After each match won, the player picks 1 of 3 random upgrades; the shop sells more for coins.** Upgrades stack, and certain pairs combine into stronger effects. This is the starter list of 15 to build and test first.

| Upgrade | Type | Rarity | Max | What it does |
| --- | --- | --- | --- | --- |
| Long Paddle | Paddle | Common | 5 | Paddle 20% taller |
| Quick Feet | Paddle | Common | 5 | Paddle moves 20% faster |
| Heavy Hit | Ball | Common | 5 | Your returns are 15% faster (on top of the rally speed, without compounding) |
| Lucky Coin | Economy | Common | — | +1 coin per point scored |
| Curveball | Ball | Uncommon | 3 | Moving while hitting puts side spin on the ball: its path arcs back *against* your movement (move up → leaves aimed up, bends back down). The spin fades over about 3 s |
| Dash | Active | Uncommon | — | Short burst of paddle speed (×2.5 for 0.25 s). Cooldown 4 s |
| Pulse Shot | Active | Uncommon | — | Press within 0.2 s of hitting the ball (before or after): that return flies at double speed. Cooldown 8 s |
| Shield Wall | Survival | Uncommon | 2 | Blocks the first goal against you each match (one block per stack) |
| Ricochet | Ball | Uncommon | 3 | Balls you hit last gain 5% speed off the top and bottom walls, up to 130% of the max rally speed |
| Split Shot | Active | Rare | — | Splits every ball in play in two, flying off at right angles to its path (up to 6 balls). Cooldown 12 s, the longest of the Actives. The halves can come back at your own goal |
| Twin Paddle | Paddle | Rare | 1 | A second, half-height paddle at mid-field that mirrors your paddle top-to-bottom. Its front face returns the ball (aimed by your movement); your own shots pass through it from behind; its top and bottom edges knock the ball away |
| Magnet | Paddle | Rare | 3 | Paddle pulls nearby balls slightly toward its centre |
| Ghost Ball | Ball | Rare | 1 | Your shots turn invisible to the opponent for 0.4 s after crossing mid-field (you see it as a pale outline) |
| Second Wind | Survival | Rare | 1 | Once per run, a lost match is replayed instead of ending the run |
| Overtime | Rule-bender | Legendary | 1 | You win matches at 2 points instead of 3 |

**Stacking:** upgrades stack (each copy adds the bonus again) up to the Max column; a maxed upgrade is no longer offered. Actives don't stack: you hold one at a time, and a new one replaces the old.

**Rarity:** picks and shop stock are rolled with weights Common 60, Uncommon 28, Rare 10, Legendary 2.

**Shop:** a step on the run map, always right before the boss, and now and then (5%) offered in place of a match. It stocks 3 upgrades per step, priced by rarity (Common 4, Uncommon 6, Rare 9, Legendary 14 coins); a reroll costs 2 coins, after any free rerolls (one per heat won). Leaving the shop moves on to the next step.

**Pulse Shot variants to unlock later:** a shorter cooldown, a version that also curves the ball, or one that charges up only when you score.

**Example synergy:** Split Shot + Curveball makes every split ball curve too.

## Opponents and bosses

**Each opponent is an AI paddle with one twist; the twist is shown before the match starts.** Later floors draw tougher opponents and can stack two twists.

| Opponent | Floor | Twist |
| --- | --- | --- |
| The Wall | 1–2 | Tall paddle, slow movement |
| The Sniper | 1–2 | Aims returns at the corners; has Heavy Hit ×3 |
| The Twins | 2–3 | Two small paddles |
| The Gambler | 2–3 | Random upgrade swapped in each point |
| The Mirror | 1, 3 | Copies your current upgrades |

- **The Twins** play two small paddles (60% height) at the goal line, one guarding each half of the goal; the halves overlap a little in the middle.
- **The Gambler** gets one random upgrade, swapped for another before every serve. Its pool is limited to upgrades that work for the AI and keep the ball visible: Long Paddle, Quick Feet, Heavy Hit, Curveball, Ricochet, Magnet, Shield Wall, Twin Paddle (no Actives, coins, Ghost Ball or rule-benders).
- **The Mirror** copies your upgrades when the match starts (on floor 1 that's often little or nothing), except Lucky Coin, Second Wind and Ghost Ball. It doesn't copy your Active.
- **Floor scaling:** opponents get +12% paddle speed and −15% aim error per floor past the first (bosses too).
- **Second twist:** from floor 3, regular opponents roll one extra twist on top of their own: aims at your corners, a 40% taller paddle, or a 20% faster paddle.

**Bosses** close each floor and have phases. Phase 2 starts when you're one point from winning, announced with a banner before the next serve.

- **Floor 1 — The Gatekeeper:** a paddle that grows 50% taller each time you score (it stops growing at your match point).
- **Floor 2 — The Juggler:** plays with 2 balls from the first serve. Phase 2: three balls.
- **Floor 3 — The Architect:** builds walls in mid-field that the ball bounces off; walls break after 3 hits. It starts with 1 wall and adds one per serve, up to 2. Phase 2: up to 3 walls. Walls never block the serve spot.

## Meta-progression

**Progress between runs unlocks variety, not raw power, so skill stays the main way to win.**

- **Unlock pool:** some upgrades start locked and enter the random pool (picks and shop) for good once you beat their boss: Long Paddle (The Gatekeeper), Split Shot (The Juggler), Twin Paddle (The Architect). The unlock is announced on the win screen; the pre-run screen lists what's unlocked. God Mode runs don't unlock anything.
- **Paddles as characters:** starting paddles, chosen on the pre-run screen. God Mode can pick any of them.

  | Paddle | Effect | Unlock |
  | --- | --- | --- |
  | Standard | No perks, no drawbacks | Always available |
  | Glass | Starts with 2× Heavy Hit; paddle 20% shorter | Win a match without conceding a point |
  | Brick | Paddle 40% taller; moves 20% slower | Beat The Wall |
  | Gold | Starts with Lucky Coin and 5 coins | Hold 20 coins at once |
  | Mountain | Face bulges out: hits near the tips fly off steeper (hit-spot tilt ×1.6, up to ~66°) | Unlock heat 1 |
  | Bowl | Face dips in: off-centre hits bend back toward the middle (hit-spot tilt reversed, ×0.6); aim with your movement | Unlock heat 2 |
- **Heat levels:** after the first win, players can raise the heat (0–5). Heat sets how well every opponent's AI plays, through six difficulty tiers:

  | Tier | Paddle speed | Aim error | Misreads the ball | Heat |
  | --- | --- | --- | --- | --- |
  | Rookie | ×0.85 | ×1.5 | 25% | 0 (first runs) |
  | Intermediate | ×0.92 | ×1.25 | 12% | 1–2 |
  | Advanced | ×1.0 | ×1.0 | — | 2–3 |
  | Expert | ×1.08 | ×0.8 | — | 3–4 |
  | Elite | ×1.16 | ×0.6 | — | 4–5 |
  | Master | ×1.25 | ×0.4 | — | 5 |

  Heat 0 plays the whole run at Rookie and heat 1 at Intermediate. From heat 2 the AI ramps up during the run: floor 1 plays the lower tier, floors 2–3 the higher one (heat 2 = Intermediate → Advanced, up to heat 5 = Elite → Master). Each opponent's own numbers are its Advanced level; floor scaling applies on top. Built: the tiers (heat 0 in normal runs, any heat in God Mode). To build in milestone 7: unlocking and choosing heat, saved between runs.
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

**Progress:** milestones 1–6 are done (as of Nov 23, 2026); next is milestone 7.

**Testing tool:** God Mode (F1 on the run map) sets any upgrade loadout and heat, and starts a match against any opponent, floor and extra twist. The loadout carries into new runs until cleared, and the header shows GOD MODE while it's on.

A free playtest build after milestone 5 (e.g. on itch.io) is a good early check that the idea works.

## Open questions for the designer

- [x] Check "Paddle Punk" for conflicts on Steam and in the CIPO and USPTO trademark databases before going public.

  Checked 2026-11-19: no conflicts found.

- [ ] Design more opponents and extend runs (more floors and/or matches per floor) before milestone 8.
- [ ] Once there are more opponents and longer runs, stop the map from offering an opponent you've already beaten on the same floor. Deferred on Nov 23, 2026: with only 3 opponents on floors 1 and 3 it would leave the last match with a single choice.

**Decided:** single-player roguelike runs, plus a bonus local 2-player versus mode with no upgrades. It must not use the name "Pong" or copy the original's look and sounds.

**Decided:** one lost match ends the run, with no hearts. Second Wind stays as the only way to survive a loss. Revisit if playtests show it's too hard.

**Decided:** neon minimal art style, as described in Art, audio and feel.

**Decided:** version 1 runs are 3 floors of 3 matches plus a boss (12 matches, about 15–25 minutes).

**Decided:** add Active upgrades on a cooldown, starting with Pulse Shot (your idea) and Dash. One Active slot at a time.

**Decided (Nov 23, 2026, after playtesting):** Curveball is real side spin that arcs against your movement, at the stronger setting. Split Shot is an Active rather than a passive, and its halves can hurt you. Twin Paddle lets your own shots through from behind. The Sniper hits hard (Heavy Hit ×3). Heavy Hit and Quick Feet cap at 5 stacks; Lucky Coin stays uncapped. Pulse Shot is fine as is.

**Decided (Nov 23, 2026):** The Rookie is no longer an opponent; "Rookie" is now the AI difficulty tier for first runs (heat 0), the lowest of six tiers driven by heat. Floor lineup: Wall 1–2, Sniper 1–2, Twins 2–3, Gambler 2–3, Mirror 1 and 3 (taken off floor 2 the same day). The shop moved from a map button to a map step before each boss, plus a 5% chance to replace a match.

**Decided:** working title is **Paddle Punk**, replacing "Rogue Pong" (Pong is an Atari trademark).
