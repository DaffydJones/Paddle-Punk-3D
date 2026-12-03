# Balance pass for 1.0

Dec 3, 2026. Done before any player feedback, at Dave's request, so it leans on a bot and on the economy math. **No numbers were changed.** The bot can't judge the things that make this game hard for people, so nothing it showed was strong enough to retune on its own. It did find a short list of opponents to watch in player comments.

## How it was tested

`scripts/balance_sweep.gd` plays every opponent headless: all 20 regular opponents on their usual floor (band A on floor 1, B on 3, C on 4), their Elite versions on floor 6, and all 12 bosses on their first floor. Heat 0, Standard Paddle, no upgrades, no Second Wind, 30 matches each at three skill levels. The bot steers like a mouse player: it predicts where the ball will cross its paddle and misses by a random error (spread 60, 90 or 120 px for "good", "average" and "weak"). About 4,700 matches in all.

What the bot can't do: aim its returns, get fooled by a curve (it re-reads the ball every frame), or react late. So twists that punish slow reading (curves, speed changes) look easier to it than to a person, and twists that need aiming (blocks, tall paddles) look harder.

## What it found

- **Base opponents on floors 1–4 sit in a tight band.** For the "average" bot, every one wins 10–40% of matches against a player with no upgrades, and most sit at 13–27%. No base opponent stands out as a wall. Spinner is the easiest (40%).
- **The Fortress (floor 1 boss) is the one to watch.** None of the three bot levels beat it (0 of 90), and the average bot scored 0.1 points a match, while the other two floor 1 bosses lost 13–17% of the time to that bot. A strong defender wins 83% (aim error 30 px), so it's beatable; it's a defence check, because every block sends the ball back for another return. Six blocks instead of 8, or a slower paddle (260 or 220 instead of 300), didn't change it for the bot. Sprint players meet it on 1 floor-1 run in 3.
- **Some Elites are easier than their base version.** Elite Lobber (93% bot win), Elite Sniper (70%) and Elite Tide (47%) beat the base Lobber (27%), Sniper (20%) and Tide (23%). Lobber and Sniper get curving returns as Elites, and curving returns made every opponent that has them easier for the bot. For a person a curve may well be harder, so this needs players' comments on which opponents felt unfair.
- **Hardest:** Elite Bounty (0% for every bot level; it's optional, plays a tier above the run and pays double), Elite Wall (0–3% for the average and weak bots), and among bosses The Hydra (3–17%) and The Champion (3–33%).
- **Matches last about 25 seconds** for the average bot, 40–45 s against curving opponents and about twice that against The Fortress for a good player.

## Economy

The coin math still lands on the Nov 30 target. A winning full run has about 38 wins (3 matches, the fork and the boss on each of 8 floors, minus skipped forks). At an average margin of about 2 coins a win, plus 3 per fork Elite, that's roughly 80–100 coins, or 12–14 purchases at 4–9 coins each. A Sprint pays about a third of that. Sparks: a heat-2 win pays 58, so the first meta boost (20) comes after one run and the whole shop (about 2,700 Sparks) takes several dozen runs, which suits a long-term unlock.

## What to watch in feedback

Player comments on the itch page (how far they got, what ended the run, what felt unfair) answer these:

1. Does The Fortress end lots of first runs? If yes: let a ball that breaks a block keep going into the goal on floors 1–2 (fewer blocks or a slower paddle made no difference to the bot).
2. Do players call Elite Lobber or Elite Sniper easy? If yes: give them a different Elite twist than curving returns.
3. Does Elite Bounty get picked and then end runs? It's optional, so that may be fine.
4. The DESIGN.md open questions still need people: first-to-3, 6 or 7 map stops, the new upgrades' numbers.

## Results

Bot win %, out of 30 matches each, for aim error 60 / 90 / 120 px (good / average / weak). Higher means the opponent is easier.

| Opponent | Version | Floor | Bot win % (good / average / weak) |
| --- | --- | --- | --- |
| Spinner | base | 1 | 77 / 40 / 47 |
| Leech | base | 1 | 47 / 23 / 10 |
| Wall | base | 1 | 60 / 20 / 17 |
| Sniper | base | 1 | 57 / 20 / 27 |
| Changeup | base | 1 | 43 / 17 / 20 |
| Pendulum | base | 1 | 43 / 13 / 7 |
| Bounty | base | 1 | 27 / 13 / 13 |
| Twins | base | 3 | 47 / 33 / 23 |
| Blinker | base | 3 | 47 / 33 / 37 |
| Lobber | base | 3 | 47 / 27 / 13 |
| Tide | base | 3 | 43 / 23 / 17 |
| Bruiser | base | 3 | 47 / 20 / 13 |
| Shrinker | base | 3 | 27 / 17 / 10 |
| Saboteur | base | 4 | 53 / 17 / 17 |
| Jammer | base | 4 | 50 / 17 / 10 |
| Phantom | base | 4 | 40 / 13 / 10 |
| Repeller | base | 4 | 53 / 13 / 7 |
| Squeeze | base | 4 | 33 / 13 / 7 |
| Gambler | base | 4 | 50 / 10 / 13 |
| Mirror | base | 4 | 43 / 10 / 17 |
| Gatekeeper | boss | 1 | 43 / 17 / 20 |
| Hive | boss | 1 | 40 / 13 / 7 |
| Fortress | boss | 1 | 0 / 0 / 0 |
| Architect | boss | 3 | 17 / 20 / 7 |
| Juggler | boss | 3 | 63 / 17 / 17 |
| Conductor | boss | 3 | 47 / 13 / 17 |
| Usurper | boss | 5 | 63 / 27 / 23 |
| Vortex | boss | 5 | 37 / 13 / 10 |
| Hydra | boss | 5 | 17 / 10 / 3 |
| Collector | boss | 7 | 43 / 20 / 10 |
| Eclipse | boss | 7 | 33 / 10 / 7 |
| Champion | boss | 7 | 33 / 3 / 7 |
| Lobber | elite | 6 | 100 / 93 / 70 |
| Sniper | elite | 6 | 80 / 70 / 47 |
| Tide | elite | 6 | 67 / 47 / 30 |
| Spinner | elite | 6 | 50 / 27 / 27 |
| Twins | elite | 6 | 30 / 27 / 7 |
| Blinker | elite | 6 | 27 / 23 / 10 |
| Bruiser | elite | 6 | 53 / 23 / 10 |
| Gambler | elite | 6 | 33 / 20 / 10 |
| Repeller | elite | 6 | 43 / 20 / 10 |
| Leech | elite | 6 | 33 / 17 / 17 |
| Shrinker | elite | 6 | 37 / 17 / 7 |
| Phantom | elite | 6 | 40 / 17 / 3 |
| Jammer | elite | 6 | 53 / 17 / 10 |
| Squeeze | elite | 6 | 33 / 17 / 10 |
| Pendulum | elite | 6 | 20 / 13 / 7 |
| Saboteur | elite | 6 | 47 / 13 / 10 |
| Changeup | elite | 6 | 23 / 10 / 10 |
| Mirror | elite | 6 | 33 / 7 / 0 |
| Wall | elite | 6 | 20 / 0 / 3 |
| Bounty | elite | 6 | 3 / 0 / 0 |
