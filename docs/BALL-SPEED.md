# Ball speed sweep (Dec 14, 2026)

A playtester said the ball starts too slow. Dave asked how much shorter the game gets if the base ball speed is 50%, 100%, 150% or 200% faster. The measurement below was taken at the old speeds (serve 420 px/s, +6% per hit, rally cap 950 px/s).

**Shipped in 2.0.3 (Dave's pick): +100% with the cap raised too.** Serve 840 px/s, cap 1,900. Overclock (1,200), Redline (2,300) and Cold Start (1,400) doubled with it, the screen-shake threshold went from 600 to 1,200, and The Juggler's extra same-way ball now flies x0.6 instead of x0.75 so it still lands about 0.3 s after the first (`scripts/serve_test.gd` passes). Gravity, repel and vortex pulls were not changed, so at the faster speed they bend the ball less than before.

**2.0.4: toned down to +50%.** Dave found 2.0.3 too fast in play. Serve 630 px/s, cap 1,425; Overclock 900, Redline 1,725, Cold Start 1,050, shake threshold 900; The Juggler's extra same-way ball x0.65 (lands 0.38 s after the first).

## How it was measured

`scripts/balance_sweep.gd` played all 32 opponents headless: the 20 regular ones (base and Elite) and the 12 bosses, each on its 2.0 floor, at heat 0, Standard Paddle, no tree nodes, no Second Wind. 16 matches per opponent per speed with the "average" bot (90 px aim error), about 5,800 matches in all. Raw numbers: `docs/data/ball-speed-sweep-2026-12-14.csv`.

"Faster" scales the serve speed and the rally cap together (`PP_BALL_SPEED=1.5` etc.), so the whole speed curve moves up. Scaling only the serve (cap left at 950) gave nearly the same results at +50% and +100% (20.0 s and 15.9 s a match), because most points end within a few hits.

## Results

| Ball speed | Serve (px/s) | Avg match | Shorter by | Time per point | One loop in play | Loop with wheel and pauses | Bot win rate (base / Elite / boss) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Current | 420 | 27.9 s | — | 7.4 s | 5.7 min | ~7.3 min | 25% (28 / 24 / 23) |
| +50% | 630 | 19.7 s | 29% | 5.1 s | 4.0 min | ~5.6 min | 37% (45 / 31 / 33) |
| +100% | 840 | 15.3 s | 45% | 3.9 s | 3.1 min | ~4.7 min | 44% (58 / 36 / 36) |
| +150% | 1,050 | 12.3 s | 56% | 3.2 s | 2.5 min | ~4.1 min | 53% (71 / 39 / 44) |
| +200% | 1,260 | 10.3 s | 63% | 2.7 s | 2.1 min | ~3.7 min | 56% (71 / 44 / 52) |

- **Avg match** includes the 1 s serve delay and goal freezes, but not the wheel or the pause after a match.
- **One loop** = 3 floors of 2 matches, an Elite and a boss (12 matches), each stop weighted by the average of the opponents that can appear there, assuming every match is won.
- **Loop with wheel and pauses** adds about 8 s a match (wheel spin and slow-down, the 1.4 s pick pause, screen wipes). That part doesn't change with ball speed, so the whole loop shrinks less than the matches do.
- Points per match stay about the same (3.8–3.9), so the time saved comes from shorter rallies, not fewer points.

## Read with care: the bot's limits

- **The bot reacts instantly.** It reads where the ball will cross its paddle the moment the ball turns towards it, every frame, and only misses by its aim error. A person needs a few hundred milliseconds to react, so faster balls hurt a person far more than the bot.
- **The AI opponents don't get that pass.** Their paddles have a top speed, so at higher ball speeds they reach fewer balls. That's why the bot's win rate climbs from 25% to 56%. For a real player the game would likely get harder, or at best stay level, not easier; these win rates are not a prediction for people.
- **The Fortress stays at 0 bot wins at every speed** (its blocks send the ball straight back), and was the slowest match at +100% and above.
- No upgrades or tree nodes were used. Speed upgrades (Heavy Hit, Hot Streak, return speed from the tree) start from whatever the base speed is, so they'd stack on top of a faster base.
