# Paddle Punk — Game Design Doc

Nov 19, 2026 · @Dave · updated Nov 25, 2026 (status refreshed Nov 30; economy rework, third batch of upgrades and meta shop added Nov 30): milestone 7 status, information-visibility rules, pre-polish design (8 floors, Shop-or-Elite fork, 20-opponent bank, boss pools, difficulty ramp); second pass with approvals and a draft of new upgrades. Working title was "Rogue Pong"; renamed to **Paddle Punk** because Pong is an Atari trademark.

**2.0 (Dec 11, 2026) changes the game's shape: read "2.0: incremental redesign" first.** Sections below it describe 1.x; where they disagree, 2.0 wins. Map, shop, between-match picks, map events and the meta shop are gone.

## 2.0: incremental redesign (Dec 11, approved by Dave, built)

Dave's call (Dec 11): less roguelike, much more incremental. Proposal doc with his answers: https://claude.ai/artifact/Y7AvxwFGtASbdPsExuXnJz.

**One game.** One life, arcade loops and the score chase stay (see "Arcade loops"). Each loop is **3 floors**; each floor is **2 normal matches, 1 Elite, 1 boss** (12 matches a loop). Clearing floor 3's boss loops to floor 1 at heat + 1, with a loop twist pick as before. Floor bands: floor 1 = group A, floor 2 = groups B, floor 3 = group C; boss pools: floor 1 batch I, floor 2 batches II–III (The Fortress can only be a floor 2 boss), floor 3 batch IV. Elite bosses: heat 4 on floor 3, heat 5 everywhere.

**The wheel** (`wheel.gd`) replaces the map. Each stop shows a horizontal reel of 6 cards (the Elite stop its Elite versions; the boss stop the floor's boss pool). It spins on its own; press Space / Enter / click to stop it (it rolls at least 2 more cards and slows down), or it stops by itself after **7 seconds** (Dave). Then Fight. Respin (charges from the tree, per game) spins again; Nudge (tree, once a floor) moves it one card left or right. The Rival (from the second loop, 20% a normal stop, once a floor) and the Arcade Cabinet (12% a normal stop, once a loop) survive as wheel cards. No pickups between matches.

**Two currencies, both kept between games:**
- **Coins**, the old Spark formula: 1 per match won, 3 per floor cleared, 5 per loop cleared, all × (1 + heat / 2). Lucky Coin +10% a level; The Bounty and the Gold Paddle pay more; The Leech and Tax Man take some. Banked as you earn them. Coins buy most tree levels.
- **Sparks**, from bosses only: 3 / 5 / 8 on floors 1 / 2 / 3, × (1 + heat / 2), × 1.5 for an Elite boss, +10 the first time you ever beat that boss; Boss Hunter +10% a level. Sparks buy the biggest nodes (Rare techniques, Split Shot / Stasis / Rewind, slots 5–6, the Legend slot and Legendaries, Boss Hunter, combos).
- Old saves: unspent Sparks plus the Sparks spent in the old meta shop come back as coins; 1.x high scores are archived (`high_scores_v1`) because 2.0 scores aren't comparable.

**The skill tree** (`tree.gd` data, `skill_tree.gd` screen; Dave's rule): every permanent upgrade, slot and combo is one tree. A new save shows **one node, Long Paddle**. Buying levels reveals children (a node appears when its parent reaches a level and its gate is met); nodes you can't buy yet are never shown. 7 branches: Paddle, Ball, Economy and loadout (open from the start); Defense and Actives (beat a boss); Tricks (clear a loop); Legends (reach heat 2). Some nodes also need a specific boss beaten (Split Shot = The Juggler, Barrier = The Fortress, Stasis = The Conductor, Rewind = The Collector, Match Point = The Champion, Twin Paddle = The Architect, Afterimage = The Hydra, Magnet = a floor 2 boss).
- **Basics** (always on, player only): Long Paddle +4% height, Quick Feet +4% speed, Heavy Hit +3% return speed (10 levels each), Edge Master +0.01 s side-save window (5), Wide Angle (3).
- **Techniques** need a slot: 2 to start, slots 3–6 in the tree. A technique's level = its stacks in the match. **Actives**: one slot; level 1 unlocks it, each level after cuts its cooldown 10%. **Legendaries** (Second Wind, Match Point, Twin Paddle, Overtime) need the Legend slot.
- **Combos** are tree nodes (Sparks): one appears when both halves are at max level; it's on in a game when you own it and both halves are equipped. Compound Interest is gone with the coin upgrades.
- Cut (no longer fit): Rally Pay, Interest, Bounty Hunter, Insurance, Allowance, Flawless, the Inflation twist, map events except the Rival and Arcade Cabinet, the meta shop, free rerolls, Sprint (every game is now 3-floor loops).

**Menus (Dave):** after a game, **Restart** (a new game at once with the same loadout) or **Menu**. The title and the pre-game screen have a **Skill tree** button with two tabs: Upgrades (the tree) and Loadout (Active, techniques, Legendary, starting paddle). A technique, Active or Legendary bought for the first time goes into the loadout if there's room.

**Daily run (2.0):** one seeded loop, the same for everyone that day: the wheel's landing is seeded, and the day gives a fixed loadout (basics at level 3, one random Active, three random techniques at max level, every combo on). It ends after the loop's floor 3 boss. One scored try a day, off the high-score table, as before.

**2.0.1 (Dec 11, Dave's first play):** the wheel spins at 16 cards a second (was 7) and, once pressed, slows down gradually to a full stop over about 4 seconds (cubic ease, no jump in speed; the 7-second autostop starts the same slowdown). The tree screen starts centred on Long Paddle and branches go out in every direction: Paddle west, Ball east, Economy north, Legends north-east, Defense south, Actives south-west, Tricks south-east; combos sit beside their halves. Related upgrades moved together (Boss Hunter under Bargain, Drag under Serve Control, Comeback under Aftershock). **6 Spark gates (approved by Dave):** Paddle Core 10 (Stretch, Tracer, Afterimage), Ball Core 10 (Ricochet, Off-Speed, Late Break, Magnet), Guard Core 10 (Aftershock, Comeback), Active Core 15 (every Active after Dash), Overdrive 15 (Long Paddle, Quick Feet, Heavy Hit past level 5), Trick Core 20 (Jinx, Shrink Ray, Ghost Ball, Decoy). Nodes behind a gate stay hidden until it's bought. **Zoom (Dave):** mouse wheel over the tree, +/- keys, gamepad shoulders or the -/+ buttons (40%–160%); drag empty space to pan. **Descriptions (Dave: an incremental game needs them):** every node now has a short, precise line, always shown (design-info setting no longer hides it): what it does at your level and what the next level gives ("Now: +20% paddle height · Next: +24% paddle height"); Actives show their cooldown at your level.

**2.0.2 (Dec 12, Dave: uncluster the tree):** Long Paddle, Quick Feet and Heavy Hit are no longer 10-level nodes behind Overdrive. Each is two nodes of 5 at the old prices: part I near the root, part II deeper in its branch and later in progression, shown once part I is at max. **Quick Feet II** follows Stretch (after Paddle Core, first boss); **Heavy Hit II** follows Late Break and needs a floor 2 boss; **Long Paddle II** follows Aftershock and needs a cleared loop. Both parts add up (0–10 levels, same effect per level). Overdrive is gone (5 Spark gates now); old saves move levels past 5 to part II and get Overdrive's 15 Sparks back. Wider gaps between tree nodes. Buying a level updates the tree in place instead of rebuilding it, so the view no longer jumps back on every purchase. **Gamepad (Dave):** A presses menu buttons and B goes back (Godot 4.7's default ui_accept / ui_cancel have no pad buttons, so pads could only move focus); tree zoom moved from the shoulders to holding L2 / R2 (speed follows the trigger).

Tests: `scripts/loop_test.gd` (tree, gates, wheel slowdown, one loop, coins and Sparks), `scripts/daily_test.gd`. Length target (Dave: "seems right"): about 40–50 games to fill the tree.

## Pitch and pillars

**Paddle Punk is classic paddle-and-ball where one lost match ends the game, and every game feeds a permanent skill tree (2.0).** Before 2.0: every match won earned an upgrade, runs of 8 floors, about 50–70 minutes, with mid-run saves, simple controls, and build-crafting depth from stacking upgrades that change how the ball and paddle behave.

- **Readable chaos.** Upgrades can stack into wild effects, but the player always sees where the ball is going.
- **Every point is a choice.** Points and matches feed decisions: which upgrade, which path, which risk.
- **One more run.** Deaths feel fair, each run shows the player something new, and every run (win or lose) moves meta progress forward.
- **Learn by playing.** The finished game explains little; players discover how things work through play (see "Information shown: design build vs. finished game").

## Information shown: design build vs. finished game

**Dec 17, 2.0.14 (Dave): the Design info switch is gone.** Everyone sees the same thing: short one-line descriptions on skill tree nodes, combos and loop twist cards (like any incremental game), and names only for opponents and bosses (no twist text, tier, Phase 2 text or borrowed / copied upgrades). The table above is history. (Ported to 3D Dec 17; in 3D, Big Guns, Cramped and Wobble say "wider", "narrower" and "side to side", since the paddles run across the screen.)

**The current build shows as much information as possible on purpose: exact numbers, twists, phases, unlock conditions and tuning values.** That makes playtesting and balancing fast. **The finished product will remove a lot of it.** Players should discover and learn through gameplay: what an opponent does, how upgrades combine, when a boss changes phase, what unlocks what.

Working rules for the finished game (to refine during milestone 8 polish):

- **Readability still wins.** Hiding information never means hiding the ball or making a loss feel unfair. The player always sees the ball, their paddle, the score and their cooldown.
- **Show names, not descriptions.** Opponents, bosses, upgrades and starting paddles show only their names; players learn what they do by playing (decided Nov 25, replacing name + hint and plain-word upgrade text). The map hints in the group tables are kept here in case they come back.
- **Let surprises happen in play.** Boss phase 2, synergies, The Gambler's swaps and The Mirror's copies are things the player notices, not things a tooltip announces in advance.
- **Unlocks stay mysterious.** Locked paddles and upgrades show as "???" or a vague hint until earned.
- **Remember what was learned.** A compendium (or run history) can fill in details once the player has seen them, so discovered knowledge isn't lost.
- **Debug stays available.** God Mode and the detailed readouts stay in the build behind a developer flag, off in release builds.

| Information | Design build (now) | Finished game (plan) |
| --- | --- | --- |
| Opponent twist on the map | Full twist text, extra twist listed | Name only |
| Opponent numbers (speed, aim, tier) | In code and doc | Hidden |
| Boss phase 2 | Banner names the change | Happens in play; banner optional |
| Upgrade text | Exact values (20%, 0.2 s, cooldowns) | Name only (type, rarity and stacks stay) |
| Stack counts / caps | Shown (e.g. 2/5) | To decide |
| Synergies | Listed in doc | Discovered |
| Unlock conditions | Shown while locked | Hint or "???" |
| Heat tiers | Tier table | Heat number only |
| God Mode | F1 on map | Developer flag only |

**Release information pass (built Dec 1):** release exports without the `playtest` feature tag (the new Steam presets) always run with design info HIDDEN: no Design info switch in Settings or on the pre-run screen, no A/B assignment and no "Copy run summary" button; God Mode was already debug-only. The Web and Windows playtest presets now carry the `playtest` tag, so playtest builds keep the A/B test and the toggles. A debug build can preview release behaviour with `-- --release` on the command line. Still open: stack counts in the finished game, and the compendium / "remember what was learned" idea.

## Build status

Built in Godot 4 (GDScript, no physics engine: everything is drawn with `_draw()` and moved by hand so bounce rules are easy to read and tweak).

| Milestone | Status |
| --- | --- |
| 1. Setup | Done |
| 2. Plain Pong (neon look, gamepad) | Done |
| 3. Game feel pass | Done |
| 4. Upgrade system + 4 Commons | Done |
| 5. Floor 1 run loop, map, The Gatekeeper | Done |
| 6. All 15 upgrades, shop, floors 2–3, opponents and bosses | Done (Nov 19) |
| 7. Meta-progression | Parts 1–3 done (Nov 23): save file, pre-run screen, heat unlocks, run history, boss-locked upgrades, starting paddles |
| **Pre-polish design** | **Now:** built (Nov 25): 8-floor run, 6-stop map with the Shop-or-Elite fork, bands, all 20 opponents and 12 bosses with Elite versions, boss pools, 8-floor ramp, Pro tier, mid-run save. 29 upgrades. Next: playtest round 1 |
| 8. Polish and Steam | Started Nov 25: title, pause and settings menus; music; art pass rounds 1–2 |

**Versus (built Dec 1; removed from Paddle Punk 3D on Dec 17, Dave: online 2-player maybe later):** local 2-player versus from the title screen ("Versus (2 players)"). No upgrades, coins, saves or unlocks; first to 3, 5 (default, remembered), 7 or 11. Player 1 is left (W/S or the first gamepad), player 2 right (arrows or the second gamepad). Each match uses a random floor's colours and music. Rematch or back to title at the end; pausing works as in a run, and a saved run is left untouched.

**Sprint (built Dec 1):** a 3-floor run from the pre-run screen ("Sprint (3 floors)", next to Start run), about 15–20 minutes, for itch.io visitors and short sessions. Same map, opponents, upgrades, shops and heat as a full run; it ends at the floor 3 boss. A Sprint win doesn't unlock heats, free rerolls or the run-win achievements, and pays Sparks for floors cleared only (no win bonus). Boss-locked upgrades and coin unlocks still unlock. Sprint runs save and continue like full runs and are marked in the run history and run summary.

**Polish pass (Dec 1):** mouse and touch control in solo play (the paddle follows the pointer at its normal top speed, so Quick Feet and Dash still matter; left click or a second finger fires the Active; any key or stick takes control back; the cursor hides during play); smooth motion on 120/144 Hz screens (balls and paddles are drawn between the last two 60 Hz physics steps); fonts: Orbitron for titles and headings, Exo 2 for all other text, Exo 2 extra-bold for the score digits (both SIL Open Font License, in `fonts/`).

**1.0 fixes (Dec 3):** pausing (Esc, Start or switching away) now also works in the short wait after a match, before the upgrade pick or a Second Wind replay; that wait stops while paused, and quitting to title during a Second Wind wait saves the replay at 0–0 with Second Wind spent. In solo play only one gamepad steers: the last one to press a button or push its stick past 60%, else the first connected, so a drifting second pad can't nudge the paddle. **Reduce flashing** setting (off by default): no full-field goal flash, goal edges and hit flashes at about a third of their brightness, The Conductor's beat pulse softened, and The Blinker's fast flicker before a hop becomes a slow 2 Hz pulse.

**Hook pass (Dec 3):** every opponent and boss has its own paddle mark (bricks for The Wall, a scope for The Sniper, teeth for The Leech, a keyhole for The Gatekeeper…; bosses also wear gold spikes on their back edge), so players learn who is who by sight while info stays names-only. Screen changes (map, shop, upgrade pick, match) uncover the new screen with a quick wipe in the floor's colour. Run over / run won is a results panel: big title, who ended the run (or was beaten), floor, matches, heat and build, then each unlock and reward revealed on its own line; a won run adds fireworks. Until the player first uses an Active, each match opens with how to use it ("press Space, left click or gamepad A… it recharges after each use"). The Fortress is never the floor 1 boss (it can still be floor 2's), because it was the hardest first boss in the bot sweep.

**Menus (built Nov 25):** the game opens on a title screen (Play, Settings, Quit; no Quit in the web build). Esc or gamepad Start pauses during a match or on the map, and switching away from the window pauses too. The pause menu offers Resume, Settings, Save and quit to title, and Quit game. Settings are master, sound effects and music volume, screen shake strength, fullscreen, reduce flashing and a controls list (the design info switch was removed Dec 17), all saved. Esc on the pre-run screen goes back to the title.

**1.3.1 map polish (Dec 10, PR 13):** names-only map cards with live opponent previews (`map_icon.gd`); 2.0 reuses the previews on the wheel's cards.

**Testing tool:** God Mode (F1 on the run map; 4 columns since the third batch) sets any upgrade loadout and heat and starts a match against any opponent or boss, on any floor (1–8), base or Elite. The loadout carries into new runs until cleared; the header shows GOD MODE. God Mode runs don't unlock anything.

### Code map

| File | Role |
| --- | --- |
| `main.gd` | Game loop, ball physics, scoring, run flow, juice, applying upgrade effects |
| `upgrades.gd` | Upgrade data, effect constants, rarity weights, shop prices, boss-locked upgrades |
| `opponents.gd` | Opponents, bosses, heat tiers, floor scaling, extra twists |
| `scoring.gd` | Arcade score: base values, multiplier, number format |
| `paddles.gd` | Starting paddles and their unlocks |
| `save_data.gd` | JSON save file (`user://save.json`): best heat, unlocks, high scores, run history (last 30), Sparks and meta boosts |
| `meta.gd`, `meta_shop.gd` | Meta shop boosts and prices; its screen |
| `run_setup.gd` | Pre-run screen: best heat and score, starting paddle, unlocks, high scores, recent games (heat picker in God Mode only) |
| `run_map.gd` | Floor map (pick an opponent or a shop) |
| `upgrade_picker.gd` | Pick 1 of 3 after a won match, with free rerolls |
| `compendium.gd` | Compendium screen (title screen) |
| `marks.gd` | Opponent paddle marks, drawn in matches and in the compendium |
| `twists.gd`, `twist_picker.gd` | Loop twists and their pick screen |
| `events.gd`, `event_screen.gd` | Map events and their screen |
| `shop.gd` | Shop screen (buy, reroll, leave) |
| `god_mode.gd` | Testing tool |
| `ball.gd`, `paddle.gd` | Ball and paddle objects |
| `sfx.gd` | Procedural synth: every sound generated at startup |
| `ui_style.gd` | Shared neon card/button styling |
| `steam.gd`, `achievements.gd` | Steam achievements via GodotSteam (no-op without it); the achievement list |
| `fonts/` | Neon Sans (titles and headings), Orbitron (small neon labels under 24 px), Exo 2 (all other text); OFL licences alongside; set up in `ui_style.gd` |

## Core gameplay

**A match is first to 3 points against one AI paddle; the player is on the left.** Field is 1152×648; paddles are 16×100.

- **Controls:** W/S or arrow keys; gamepad stick. Active upgrade on Space, Shift, or gamepad A/RB. One Active slot; a new Active replaces the old one.
- **Ball speed:** starts at 630 px/s, ×1.06 per paddle hit, capped at 1,425 (+50% in 2.0.4 after a playtester found the start too slow; 2.0.3 doubled them, which was too fast; see docs/BALL-SPEED.md) (Heavy Hit can pass the cap). Resets after each point.
- **Aiming:** where the ball hits the paddle (up to ~40°) plus paddle movement at the hit (up to ~34°), capped at ~57°.
- **Side hits:** catching the ball on the paddle's edge within 0.04 s of it passing the face gives a steep save (~65°); later edge contact only deflects.
- **One loss ends the run**, unless Second Wind is unused. Matches are first to 3 (was 5; changed Nov 19 after playtesting).
- **Coins (changed Nov 30, built Dec 1):** winning a match pays 1 coin per point of margin (3–0 = 3, 3–2 = 1). Points no longer pay coins by themselves; that's what Lucky Coin is for. (Before: 1 per point scored plus the margin bonus.)

## Run structure

**A run is 8 floors; each floor is 6 map stops ending in a boss. Beating the floor 8 boss wins the run** (about 32–40 matches, 50–70 minutes). Built Nov 25.

| Stop | 1 | 2 | 3 | 4 | 5 | 6 |
| --- | --- | --- | --- | --- | --- | --- |
| Content | Match (2 cards) | Match (2 cards) | **Fork: Shop or Elite** | Match (2 cards) | Shop | Boss |

- **Stops per floor:** 6 for now; the final number is decided after playtest round 1 (alternative: 7 stops with a fourth match).
- **Fork:** the Elite is a harder fight that pays a Rare-or-better pick plus 3 bonus coins; the Shop is a second shop on that floor. On floors 1–4 the fork's Elite has its Elite twist and 1 upgrade (2 at heat 4+). On floors 5–8, where everyone is already Elite, it gets one more upgrade ("Elite+"). If fewer than 3 Rare or Legendary upgrades are left, the pick is topped up from the normal pool.
- **Random shop card:** any match stop has a 2% chance that one card is a shop instead; picking it skips that match and its upgrade pick.
- **Opponents:** floors 1–4 draw base opponents by band, floors 5–8 their Elite versions (see "Opponent bank"). No opponent repeats in a run; an Elite version counts as a different opponent from its base version. Cards shown but not picked can come back later.
- **Fallbacks:** when a floor's bands run out, cards come from other bands; when every opponent (or boss) has been used, the one met longest ago comes back. With the whole bank built (Nov 25) these are rare edge cases.
- **Bosses:** each floor draws one boss from its 2-floor batch's pool; no boss repeats in a run (see "Boss pools").
- **After a won match:** pick 1 of 3 upgrades (free rerolls: one per heat you've won at).
- **Lost match:** run over, or Second Wind replays it once.
- **Mid-run save:** the run is saved at every map stop, after each shop purchase, between points (score, shields, walls included) and when a match is won (its upgrade choices are rolled then, so quitting can't reroll them). It's deleted when the run ends. Quitting mid-match resumes at the same score; a rally in progress is replayed from the serve. The pre-run screen shows "Continue run" when a saved run exists; starting a new run replaces it.
- **Floor scaling:** +4% paddle speed and −6% aim error per floor past the first, bosses too (see "Difficulty ramp for 8 floors").

## Arcade loops (Dec 4, built)

**One life is one game. Every game starts at heat 0; beating the final boss clears the run, adds 1 heat and sends you back to floor 1 with your build, until you lose a match. The arcade score is what you chase.** Dave approved the structure and all 9 unlock moves on Dec 4 (proposal doc: https://claude.ai/artifact/6hi9nv4UHGfzp45ctmpy18). Built in `scoring.gd` and `main.gd`; smoke test `scripts/loop_test.gd`.

- **Loop clear:** a "RUN N CLEARED · HEAT N NEXT" banner, the loop bonus, the usual upgrade pick, then floor 1 at heat + 1. Upgrades, coins, Active, combos and an unused Second Wind carry over. The no-repeat lists (opponents and bosses) reset each loop. Floor scaling starts over at floor 1; heat sets the tier as before.
- **Past heat 5:** heat has no cap. Heat 6 plays Master on floors 1–4 and Grandmaster on 5–8, heat 7 Grandmaster/Legend, heat 8+ Legend all run (`HEAT_TIER_MAX` = 7).
- **Score:** every event is its base × the multiplier. Multiplier = (1 + heat) + 0.1 per point won in a row (counting up to 10 points, so +1.0 at most). Conceding a point resets the streak; Second Wind doesn't save it. Coins are unchanged.

  | Event | Base |
  | --- | --- |
  | Point you score | 100 |
  | Match won | 100 per point of margin |
  | Flawless match (3–0) | +200 |
  | Elite beaten (fork's, or floors 5–8) | +300 |
  | Boss beaten | 1,000 |
  | Run (loop) cleared | 5,000 |

  The bot test (every point won, so the streak always maxed) scores about 92,000–100,000 for the first full loop; real players will land lower. Numbers to tune after playtests.
- **HUD:** "SCORE 12,340 ×2.4" under the point digits. **Game over** screen: GAME OVER, score, "NEW HIGH SCORE!" or its rank, who beat you, runs cleared and heat.
- **High scores:** top 10 per mode (full games and Sprint kept apart, `high_scores` / `high_scores_sprint` in the save), not in God Mode. The pre-run screen shows the top 10 (two columns of 5), the Sprint best, and the last 5 games, one line each.
- **Sprint** loops every 3 floors on its own table and still unlocks no heat, paddles by heat or score, shop or rerolls.
- **Sparks** are paid per loop at that loop's heat (clearing pays the full run's floors, bosses and win bonus), and at game over for the floors cleared in the loop you lost on.
- **Mid-run save** also keeps the score, streak, Sparks so far and runs cleared.
- **Open, to decide after playtests (Dec 4):** whether later loops should be shorter than 8 floors; whether the build should carry over or each loop start fresh; the score values and streak bonus.

## Loop twists (Dec 9, built)

**Each loop clear offers 1 of 3 twists, or Skip. A twist lasts the rest of the game, only makes it harder, and adds +0.5 to the score multiplier.** Dave approved all 15 and the rules on Dec 9 (doc "Paddle Punk loop twists and map events", https://claude.ai/artifact/Gk2sEE2mHUzsBcKyJMc67N): each card shows the twist's one-line description (Dave, Dec 17; was names only), skippable, offered from the first clear on. Data in `twists.gd`, picker `twist_picker.gd`; held twists show on the HUD build line, in the run summary and the saved run.

| Twist | Effect |
| --- | --- |
| Double Trouble | Every serve launches one more ball; the first one in scores |
| Overclock | Serves at 900 px/s instead of 630 |
| Redline | Rally speed cap 1,725 instead of 1,425 |
| Deuce | Matches must be won by 2 |
| Long Game | First to 4 (Overtime makes it 3) |
| Big Guns | Opponent paddles 15% taller |
| Fast Hands | Opponent paddles 15% faster |
| Headwind | Your returns 10% slower |
| Cramped | Your paddle 10% shorter |
| Inflation | Shop prices +2, rerolls +1 |
| Tax Man | Each point conceded costs 1 coin |
| Bodyguard | Every boss gets one extra AI upgrade |
| Wobble | The ball's path wobbles gently up and down |
| Cold Start | Each match's first serve comes at you at 1,050 px/s |
| Lockdown | Your Active's cooldown is 50% longer |

**Double Trouble check (Dave asked):** bot sweep (`PP_TWISTS=double_trouble scripts/balance_sweep.gd`, 30 matches each, average bot, 17 opponents) won 22% of matches with it against 28% without, and matches got about 35% shorter. Hardest hit were bosses: The Gatekeeper 33% to 10%, The Hydra 13% to 0%. Harder, not broken; it's the strongest twist, so watch it in playtests.

## Map events (Dec 9, built)

**Once per floor, one of the three match stops (chosen at random) shows a "?" card in place of its second card. Picking it skips that match and its upgrade pick for an event; no event repeats in a loop.** All 12 approved by Dave on Dec 9, one "?" per floor to start. The card says only "?"; the event screen says what each choice does. Every event has Walk away. Data in `events.gd`, screen `event_screen.gd`.

| Event | What happens |
| --- | --- |
| Training Room | A free upgrade pick (1 of 3) |
| Back-alley Deal | Give up one upgrade stack (or your Active); get a random upgrade one rarity higher |
| Scrapyard | Sell one stack for its base shop price |
| Workshop | +1 stack to an upgrade you hold that isn't maxed, 3 coins |
| Wager | Bet 3, 6 or all your coins; win the next match without conceding for double back |
| Slot Machine | 3 coins a pull for a random upgrade. The first pull wins 75% of the time, each pull after 10 points less (down to 5%); reset at each machine (Dave's note) |
| Blood Pact | A random Legendary now; your paddle 10% shorter for the rest of the game (stacks) |
| Rematch | A boss beaten earlier this loop, at this floor's scaling: Rare-or-better pick + 3 coins |
| Mystery Opponent | A random Elite from any band you haven't fought this loop: double coins + Rare-or-better pick |
| The Rival | Plays like one opponent drawn at the start of each game, named "The Rival", in gold. Each meeting adds an AI upgrade and multiplies its coins by the meetings so far; the third win pays a Legendary-first pick |
| Repair Bay | Only when Second Wind is used: 12 coins to get it back |
| Arcade Cabinet | A rally of up to 20 s against a wall that returns everything: each return scores 50 × the multiplier; a miss ends the rally early (Dave, Dec 11: no risk, but skill should matter) and costs nothing else |

Fights from events are normal matches: losing one ends the game. Conditions: Repair Bay needs a used Second Wind, Rematch a boss beaten this loop, Back-alley and Scrapyard something to give, Workshop something below its cap, Blood Pact a Legendary left. On a daily run the "?" stop and event are seeded like everything else. Smoke test: `scripts/events_test.gd`.

## Daily run (Dec 9, built)

**One seeded game a day, the same for everyone: a Sprint (3-floor loops) on the Standard Paddle with no meta boosts, no free rerolls and every boss-locked upgrade in the pool.** "Daily run" on the pre-run screen. Dave picked it from the Dec 9 "what to build next" doc.

- **Seeding:** the UTC date seeds every content draw (map cards, the boss, upgrade picks, shop stock and rerolls), keyed by loop, floor, map stop and draw number, so the same path gives the same choices to every player. Match play (serves, AI aim, twists) stays random. Smoke test: `scripts/daily_test.gd`.
- **One scored try a day**, counted from the start (quitting doesn't give another); later tries that day are practice. The scored game is kept in `save.data.daily` (last 30 days), not on the high-score tables. A day streak counts days in a row with a scored try.
- **Like a Sprint** it unlocks no heat, paddles by heat or score, meta shop or rerolls; boss unlocks, combos and the compendium still count. Pays Sparks like a Sprint.
- **Later (Steam):** a daily leaderboard through GodotSteam.

## Compendium (Dec 9, built)

**A "Compendium" on the title screen remembers everything met, taken, found and unlocked**, in five tabs: opponents (each with its Elite version), bosses, upgrades, combos and paddles, with "N% discovered". Unseen entries are "???". Seen ones show the name and counts (beaten / lost for opponents, times taken for upgrades), opponents and bosses with their paddle mark; combos show their two halves once found. **No descriptions**: info stays names-only, the compendium only remembers what you've seen. Counts live in `save.data.codex`; old saves start with the bosses already beaten. God Mode doesn't count.

**Combo marks (Dec 9):** upgrade cards in the picker and shop show "◆ Combo name" in gold for every combo you've already found that the upgrade is half of.

## Upgrades

**After each match won, pick 1 of 3 random upgrades; the shop sells more for coins.** Rarity weights: Common 60, Uncommon 28, Rare 10, Legendary 2. Maxed upgrades, your current Active and a used Second Wind are never offered.

| Upgrade | Type | Rarity | Max | What it does |
| --- | --- | --- | --- | --- |
| Long Paddle 🔒 | Paddle | Common | 5 | Paddle 20% taller. Unlocked by beating The Gatekeeper |
| Quick Feet | Paddle | Common | 5 | Paddle moves 20% faster |
| Heavy Hit | Ball | Common | 5 | Your returns are 15% faster (added on top of rally speed, not compounding) |
| Lucky Coin | Economy | Common | 3 | +1 coin per point you score (capped at 3 stacks Nov 30; was uncapped). With the base payout now margin-only, it's the only per-point income |
| Curveball | Ball | Uncommon | 3 | Side spin: the ball's path arcs back against your movement; spin fades over ~3 s (stronger setting since Nov 23) |
| Dash | Active | Uncommon | — | ×2.5 paddle speed for 0.25 s. Cooldown 4 s |
| Pulse Shot | Active | Uncommon | — | Press within 0.2 s of your hit (before or after): that return flies at double speed. Cooldown 8 s |
| Shield Wall | Survival | Uncommon | 2 | Blocks the first goal against you each match (one per stack) |
| Ricochet | Ball | Uncommon | 3 | Balls you hit last gain 5% speed off top/bottom walls, up to 130% of max rally speed |
| Split Shot 🔒 | Active | Rare | — | Splits every ball in play in two at right angles to its path (up to 6 balls). Cooldown 12 s. Halves can come back at your own goal. Unlocked by beating The Juggler |
| Twin Paddle 🔒 | Paddle | Rare | 1 | Half-height second paddle at mid-field, mirroring yours top-to-bottom. Its front face returns the ball; your own shots pass through from behind; its edges knock the ball away. Unlocked by beating The Architect |
| Magnet | Paddle | Rare | 3 | Pulls nearby balls toward your paddle's centre |
| Ghost Ball | Ball | Rare | 1 | Your shots turn invisible to the opponent for 0.4 s after mid-field (you see a pale outline) |
| Second Wind | Survival | Rare | 1 | Once per run, a lost match is replayed |
| Overtime | Rule-bender | Legendary | 1 | You win matches at 2 points instead of 3 |

**Shop:** a map step before every boss, one side of each floor's Shop-or-Elite fork, and rarely (2%) offered in place of a match (built: pre-boss shop and a 5% card). 3 upgrades per visit; prices Common 4, Uncommon 6, Rare 9, Legendary 14. Reroll costs 2 coins after any free rerolls.

### New upgrades (built Nov 25)

**An 8-floor run needs more upgrades.** It gives about 32–40 picks plus 2 shops per floor. The 15 current upgrades hold only about 30 stacks without Lucky Coin and the Actives, so picks would run dry around floor 5. These 14 add about 25 stacks and 2 Actives, for 29 upgrades in all. Built Nov 25 as drafted; numbers are first guesses to tune in playtests.

| Upgrade | Type | Rarity | Max | What it does |
| --- | --- | --- | --- | --- |
| Wide Angle | Paddle | Common | 3 | Hit-spot tilt +15% per stack: tip hits leave steeper |
| Rally Pay | Economy | Common | 3 | +1 coin for each point you win after a rally of 8+ hits |
| Sweet Spot | Ball | Uncommon | 3 | Hits on the middle third of your paddle leave 10% faster |
| Edge Master | Paddle | Uncommon | 2 | Side-hit save window +0.03 s per stack |
| Drag | Ball | Uncommon | 3 | The opponent's returns are 6% slower per stack |
| Interest | Economy | Uncommon | 3 | Entering a shop pays +1 coin per 5 coins held, up to +2 per stack |
| Bargain | Economy | Uncommon | 2 | Shop prices −1 per stack (min 2); rerolls −1 (min 0) |
| Barrier | Active | Uncommon | — | A thin wall covers your goal for 0.8 s. Cooldown 10 s |
| Comeback | Survival | Uncommon | 1 | At the opponent's match point, your paddle is 25% taller and 15% faster |
| Jinx | Rule-bender | Rare | 2 | The opponent's paddle is 10% shorter per stack |
| Bounty Hunter | Economy | Rare | 1 | Elite wins (fork and floors 5–8) pay +3 coins |
| Decoy | Ball | Rare | 1 | The opponent sees a fake ball on a mirrored path for 0.3 s after your hit (you see a pale outline) |
| Stasis | Active | Rare | — | Every ball in play slows to 40% for 0.6 s. Cooldown 10 s |
| Match Point | Rule-bender | Legendary | 1 | Your first point each match counts double |

- **AI pool:** Wide Angle, Sweet Spot, Drag and Jinx joined The Gambler's pool (and the random Elite picks). The Mirror doesn't copy the economy ones or Decoy. Decoy is like Ghost Ball: it only fools the AI.
- **Boss locks:** Barrier (beat The Fortress), Stasis (beat The Conductor), Match Point (beat The Champion).
- **AI use of the new Actives:** an AI holding Barrier or Stasis (The Usurper, Elite Mirror) uses it like Dash: when a ball is about to get past it.
- **Details settled while building:** Interest pays once per map stop, when you enter the shop. Rally Pay counts every paddle hit in the point, both sides. Wide Angle also raises the steepest return by about 3° per stack. Bounty Hunter counts Elite bosses too.
- **Synergies to aim for:** Wide Angle + Mountain paddle, Drag + Stasis, Interest + Bargain, Bounty Hunter + taking the Elite fork.

**Type colours:** Paddle cyan, Ball yellow, Economy green, Active orange, Survival violet, Rule-bender red.

**Synergy:** Split Shot + Curveball makes every split ball curve. Opponents can own upgrades too (The Gambler, The Mirror, The Sniper).

**Later ideas:** Pulse Shot variants (shorter cooldown, curving version, charges only when you score).

## Economy rework (Nov 30, built Dec 1)

**Problem found in playtesting:** players could buy every upgrade before the end of a run. Each won match paid about 5 coins (1 per point + margin bonus); about 36 wins plus Elite bonuses gave ~200 coins a run, ~30 purchases on top of ~36 free picks, against a pool of only ~55 stacks.

**Changes:**
- **Base payout is the win margin only:** 1 coin per point of margin (3–0 = 3, 3–2 = 1). Roughly 75–95 coins a run with the Elite bonuses, or 12–14 purchases. The Bounty's ×2 / ×3 still applies to it.
- **Lucky Coin is the per-point upgrade:** +1 coin per point you score per stack, **capped at 3 stacks**. Stays Common. The Gold Paddle still starts with it.
- **More upgrades** (below) so a run sees about half to two-thirds of the pool.
- **Watch in playtests:** Interest (pays on coins held, so weaker now), Bargain (flat discount, relatively stronger), and the Gold Paddle unlock (hold 20 coins at once, harder now).

### Third batch of upgrades (Nov 30, built Dec 1)

15 new upgrades: about 28 more stacks plus 2 Actives, for **44 upgrades and ~85 stacks** in all. Several are weaker player versions of opponent twists, so what an opponent teaches becomes a tool. Numbers are first guesses, open to change after playtests.

| Upgrade | Type | Rarity | Max | What it does |
| --- | --- | --- | --- | --- |
| Recoil | Paddle | Common | 3 | After your hit, your paddle is 15% faster for 0.6 s |
| Hot Streak | Ball | Common | 3 | Each point you win in a row makes your returns 4% faster; resets when you concede |
| Insurance | Economy | Common | 3 | +1 coin for each point you concede |
| Allowance | Economy | Common | 3 | +2 coins at the start of each floor |
| Tracer | Survival | Common | 1 | After each opponent hit, a short line shows the ball's path up to its first bounce |
| Stretch | Paddle | Uncommon | 2 | Your paddle grows 6% per hit in the current rally (max +30%), resets each point |
| Off-Speed | Ball | Uncommon | 2 | Your returns alternate slow (×0.9) and fast (×1.15) |
| Late Break | Ball | Uncommon | 3 | Your returns speed up 10% after crossing mid-field |
| Aftershock | Survival | Uncommon | 2 | When Shield Wall or Barrier blocks a goal, the ball flies back 30% faster |
| Flawless | Economy | Uncommon | 2 | Winning a match without conceding pays +2 coins |
| Serve Control | Rule-bender | Uncommon | 1 | You serve every point and aim the serve with your movement |
| Blink | Active | Uncommon | — | Teleport up to 150 px toward the incoming ball. Cooldown 6 s |
| Afterimage | Paddle | Rare | 1 | After your hit, a faint copy of your paddle stays for 0.8 s and can return one ball |
| Shrink Ray | Rule-bender | Rare | 2 | Each of your hits shrinks the opponent's paddle 4% until the point ends (max −20%) |
| Rewind | Active | Rare | — | Every ball jumps back to where it was 0.5 s ago. Cooldown 14 s |

**Pairs with opponents:** Off-Speed (The Changeup), Late Break (The Lobber), Shrink Ray (The Shrinker), Blink (The Blinker).
**Synergies:** Aftershock + Shield Wall / Barrier, Stretch + Long Paddle, Hot Streak + Flawless, Insurance + Comeback.
**Decided while building (Dec 1, open to change):**
- **The Gambler's pool** (and random Elite picks) adds Recoil, Stretch, Off-Speed, Late Break and Shrink Ray.
- **The Mirror doesn't copy** Insurance, Allowance, Flawless, Tracer or Serve Control; it copies the rest.
- **Boss locks:** Afterimage (beat The Hydra), Rewind (beat The Collector).
- **AI use of Blink and Rewind** (The Usurper, Elite Mirror): like Dash, when a ball is about to get past it. Blink hops toward where it thinks the ball is going.
- **Hot Streak** counts points won in a row across matches for the whole run (a conceded point resets it), capped at 5 points (+20% per stack), so it can't snowball forever.
- **Off-Speed's 2nd stack** widens both sides of the swing: ×0.8 slow, ×1.3 fast. Every return counts, side saves included; the first return each match is the slow one.
- **Insurance and Flawless** aren't multiplied by The Bounty (only scored points and the margin are). Allowance pays when each new floor starts, including the floor you just reached by beating its boss.
- **Tracer** draws a dotted line from the ball to its first wall bounce (or your goal line if it gets there first); it's recomputed every frame, so curve and gravity show up in it.
- **Serve Control:** the ball still starts at centre; your paddle's movement when it launches aims it, up to ~34°.
- **Blink** jumps toward the next ball coming at you, or the nearest ball if none is.
- **Rewind** restores each ball's position, direction and spin from 0.5 s ago.
- **Afterimage:** one per side at a time; left by face hits and edge saves of your main paddle.

## Opponents and bosses

**Each opponent is an AI paddle with one twist, shown on the map before the match.** The full design is in "Opponent bank", the group A–C details and "Boss pools"; this section is the summary.

- **20 base opponents, each with an Elite version** (40 encounters). All 20 are built (Nov 25), each with its Elite version. Elite Mirror copies your Active (AI Actives, Nov 25).
- **Bands:** floor 1 draws from Band A, floor 2 from A+B, floor 3 from B+C, floor 4 from C. Floors 5–8 repeat this with Elite versions.
- **Elite versions:** same opponent with an extra twist, upgrades, a name prefix and a new colour. 1 upgrade on floors 5–6, 2 on floors 7–8, +1 at heat 4+. Elite fights on the floor 1–4 fork are scaled to that floor and heat.
- **No repeats:** a run never shows the same opponent twice. Base and Elite versions count separately, so The Wall on floor 1 and Elite Wall on floor 5 can both appear.
- **Bosses:** 12 bosses in 4 batches of 2 floors (3 per batch); each floor draws one from its batch, and the map shows it from the start of the floor. Phase 2 starts when you're one point from winning. All 12 are built (Nov 25), with their Elite versions.
- **Elite bosses:** at heat 4, bosses on floors 5–8 are Elite; at heat 5, every boss is.
- **Replaced rule:** the old "extra twist from floor 3" rule (corners, 40% taller or 20% faster) is replaced by Elite versions.

The Rookie is no longer an opponent; "Rookie" is now the lowest AI difficulty tier (Nov 23).

## Meta-progression (built)

**Changed Dec 4 by arcade loops: heat is no longer picked; it counts runs cleared in one game. Unlocks below that say "heat" now mean the best heat reached in one game.** Up to heat 2, progress between runs unlocks variety, not raw power, so skill stays the main way to win. Past heat 2, a small, capped meta shop lets players buy permanent stat boosts so high heat stays winnable (Nov 30, see "Meta shop").**

- **Save file:** heat unlocked, heats won, unlocked upgrades and paddles, run history (last 30 runs).
- **Pre-run screen:** choose heat and starting paddle, see unlocks and the last 5 runs.
- **Boss-locked upgrades:** Long Paddle (The Gatekeeper), Split Shot (The Juggler), Twin Paddle (The Architect). Announced on the win screen. Bosses now come from pools, so meeting a given boss is luck of the draw. That's intended, as in most roguelikes (Nov 25).
- **Starting paddles:**

  | Paddle | Effect | Unlock |
  | --- | --- | --- |
  | Standard | No perks, no drawbacks | Always |
  | Glass | Starts with 2× Heavy Hit; 20% shorter | Win a match without conceding a point |
  | Brick | 40% taller; 20% slower | Beat The Wall |
  | Gold | Starts with Lucky Coin and 5 coins | Hold 20 coins at once |
  | Mountain | Bulging face: tip hits fly off steeper (×1.6 tilt, up to ~66°) | Clear a run (was: unlock heat 1) |
  | Bowl | Hollow face: off-centre hits bend back to the middle (tilt reversed, ×0.6) | Score 100,000 in one full game (was: unlock heat 2; old saves that had heat 2 keep it) |

- **Heat 0–5 (arcade loops since Dec 4):** heat starts at 0 every game and goes up 1 per run cleared (God Mode can still pick it). Free rerolls per pick and shop visit = the best heat you've reached in one game, at most 5 (was: one per heat won). Steam achievements WIN_HEAT_N now mean "reach heat N in one game"; WIN_RUN means "clear a run". Heat sets the AI difficulty tier:

  | Tier | Paddle speed | Aim error | Misreads | Heat |
  | --- | --- | --- | --- | --- |
  | Rookie | ×0.85 | ×1.5 | 25% | 0 |
  | Intermediate | ×0.92 | ×1.25 | 12% | 1–2 |
  | Advanced | ×1.0 | ×1.0 | — | 2–3 |
  | Expert | ×1.08 | ×0.8 | — | 3–4 |
  | Pro | ×1.16 | ×0.6 | — | 4–5 |
  | Master | ×1.25 | ×0.4 | — | 5 |
  | Grandmaster | ×1.35 | ×0.25 | — | The Bounty only |
  | Legend | ×1.45 | ×0.15 | — | Elite Bounty only |

  **2.0.5 (Dave, Dec 14): opponents play two heats higher than the real heat** (tiers, Elite upgrades, Elite bosses; `Opponents.HEAT_SHIFT`), so heat 0 now plays Intermediate on floors 1–2 and Advanced on floor 3, and a no-upgrade run usually ends in the first loop. Score, Sparks and unlocks still use the real heat. The rule below is in terms of that shifted heat.
  Heat 0 plays the whole run at Rookie, heat 1 at Intermediate. From heat 2, floors 1–4 play the lower tier and floors 5–8 the higher one. Floor scaling applies on top. The "Elite" tier was renamed "Pro" (Nov 25) so it isn't confused with Elite opponents.

  **Tiers above Master (Nov 25, to playtest):** The Bounty plays 1 tier above the run and Elite Bounty 2 above. Grandmaster and Legend exist only for this, so The Bounty still plays harder at heat 5. Check in playtests whether they're too much.

### Meta shop (Nov 30, approved for playtest, built Dec 1)

**A permanent stat shop, unlocked by clearing your first run (reaching heat 1 in a game; Dec 4, was: winning a run at heat 2)** (the same win that unlocks heat 3), just before the expected difficulty wall at heat 3–4. Open to change after playtests.

- **Meta currency (working name: Sparks):** earned on every run, win or lose: 1 per floor cleared, 2 per boss beaten, 5 for winning, all × (1 + heat ÷ 2). A heat-2 win pays about 58. Sparks are earned from the first run but stay hidden until the shop unlocks, so the first visit already has some to spend.
- **Stat boosts, 5 levels each, costing 20 / 40 / 70 / 110 / 160 Sparks:**

  | Boost | Per level | At level 5 |
  | --- | --- | --- |
  | Paddle size | +3% | +15% |
  | Paddle speed | +3% | +15% |
  | Return speed | +2% | +10% |
  | Edge-save window | +0.01 s | +0.05 s |
  | Starting coins | +2 | +10 |

- **One-off boosts:** +1 free reroll per run (3 levels); start each run with a random Common upgrade (1 level).
- **Can be switched off** on the pre-run screen, for players who want pure runs.
- **The AI is not changed for now** (Nov 30). If high heat still can't be won, revisit the AI (e.g. a reaction delay or reach limit) later.
- **Built Dec 1** (`meta.gd` data, `meta_shop.gd` screen). Details settled while building, all open to change:
  - The shop is a "Meta shop · N Sparks" button on the pre-run screen, next to a "Boosts: ON / OFF (pure run)" switch and the design-info button; both appear once a run is won at heat 2 or higher. The run-over screen shows "+N Sparks (total)" from then on, and "META SHOP UNLOCKED" the first time.
  - One-off prices (not in the draft): extra rerolls 30 / 60 / 100 Sparks, Head start (random Common at run start) 80.
  - "+1 free reroll per run" is a run-wide pool, used after a pick's or shop visit's own free rerolls and before paying coins.
  - Boost levels are fixed when a run starts (buying more, or switching boosts off, only affects new runs; a saved run keeps its own).
  - Stat boosts touch only your main paddle and your returns. God Mode runs earn no Sparks. The meta shop shows its numbers even with design info HIDDEN, since it's a stat shop.
  - Run history entries record the Sparks earned and whether boosts were on; the run summary lists the boost levels.

## Pre-polish design (built Nov 25)

**Goal: more enemy diversity and a longer, better-paced run before milestone 8.**

### Decided (Nov 25)

- **Run length: 8 floors is the base** (many roguelikes use 8–12).
- **No repetition:** the player shouldn't face the same opponent twice in a run.
- **No floor shows the whole bank:** each floor draws from a subset of opponents, so a floor never shows every possible enemy.
- **Keep all 7 proposed new opponents** (alongside the 5 current ones = 12 regular opponents):

  | Opponent | Family | Twist |
  | --- | --- | --- |
  | The Spinner | Ball | Every return it hits curves |
  | The Changeup | Ball | Alternates slow and fast returns |
  | The Blinker | Movement | Teleports in short hops instead of sliding |
  | The Tide | Field | Gravity pulls the ball toward the top or bottom wall, flipping each serve |
  | The Leech | Economy | Steals a coin each time it scores |
  | The Shrinker | Pressure | Each of its hits shrinks your paddle until the point ends |
  | The Phantom | Information | Its own paddle fades out while the ball is on your side (the ball stays visible) |

- **Floor length:** 6 map stops per floor including the pre-boss shop (see map shape below).
- **Elite versions on floors 5–8:** floors 1–4 use base opponents, floors 5–8 use their Elite versions (same opponent + an extra twist + upgrades, new name/colour). Elite difficulty stays proportional to the floor and the heat, not a flat jump at floor 5.
- **The fork is Shop or Elite** (Nov 25). Reason: with too few shops, players stockpile coins and buy a pile of upgrades at one stop.
- **The random shop card stays, at lower odds** (2%, was 5%; approved Nov 25).
- **Run time of ~50–70 min is fine**, but **the game saves progress mid-run** so players can quit and resume.
- **Boss pools per batch of floors:** 4 batches of 2 floors, 3 bosses each for early access; floors 5–8 have their own bosses; Elite bosses from heat 4 (floors 5–8) and heat 5 (all floors); floor 8 uses the pool for now.
- **Readjust the per-floor difficulty ramp for 8 floors** (below).

### Decided (Nov 25, second pass)

- **Approved to build:** the mid-run save, the 8-floor difficulty ramp, Elite scaling, the 2% random shop card, and renaming the "Elite" heat tier to "Pro".
- **Map shape:** 6 stops per floor for now. Playtest it before the final call; the 7-stop alternative stays on the table.
- **Elite versions don't count as their base opponent** for the no-repeat rule.
- **The Bounty** gets made-up tiers above Master (Grandmaster, Legend) so it stays harder at high heat; check them in playtests.
- **The Eclipse never affects your paddle**, in any phase.
- **Boss-locked upgrades depend on which bosses you draw**, as in most roguelikes.
- **More upgrades are needed** for 8 floors (draft list under "Upgrades").

### Map shape per floor (6 stops for now; playtest before the final call)

| Stop | 1 | 2 | 3 | 4 | 5 | 6 |
| --- | --- | --- | --- | --- | --- | --- |
| Content | Match (2 cards) | Match (2 cards) | **Fork: Shop or Elite** | Match (2 cards) | Shop | Boss |

- Taking the Elite: 5 matches on that floor including the boss, reward is a Rare-or-better pick plus bonus coins. Taking the Shop: 4 matches and two shops.
- On floors 5–8, where everyone is already Elite, the fork's Elite gets one more upgrade ("Elite+").
- Any match stop has a 2% chance that one card is a shop instead.
- Alternative if every floor must always have 5 matches: 7 stops (Match › Match › Fork › Match › Match › Shop › Boss).

### Mid-run save (approved)

- The run is saved at every map stop and between points (score included), and removed when the run ends.
- Quitting mid-match resumes at the same score, so quitting can't be used to escape a losing match.
- The pre-run screen shows "Continue run" when a saved run exists.

### Difficulty ramp for 8 floors (approved)

- **Floor scaling:** +4% paddle speed and −6% aim error per floor past the first (was +12% / −15% over 3 floors).

  | Floor | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
  | --- | --- | --- | --- | --- | --- | --- | --- | --- |
  | Speed | ×1.00 | ×1.04 | ×1.08 | ×1.12 | ×1.16 | ×1.20 | ×1.24 | ×1.28 |
  | Aim error | ×1.00 | ×0.94 | ×0.88 | ×0.82 | ×0.76 | ×0.70 | ×0.64 | ×0.58 |

- **Heat tiers** (opponents use heat + 2 since 2.0.5): heat 0 = Rookie all run, heat 1 = Intermediate all run. From heat 2, floors 1–4 play the lower tier and floors 5–8 the higher one.
- **Elite scaling:** extra twist from floor 5; 1 upgrade on floors 5–6, 2 on floors 7–8; +1 upgrade at heat 4+.
- **Rename the "Elite" heat tier to "Pro"** so it isn't confused with Elite opponents.
- The old "extra twist from floor 3" rule is replaced by the Elite rule.

## Opponent bank (draft, Nov 25)

**Target: 20 base opponents, each with an Elite version** (40 encounters). A run needs 12 base matches (floors 1–4), up to 4 Elite forks on floors 1–4, and 12–16 Elite matches on floors 5–8, with 2 unseen cards per step. An Elite fought early is used up. Elite versions count separately from their base version: beating The Wall doesn't remove Elite Wall. If the pool ever runs dry at a step, the map shows one card (rare edge case).

**Bands:** each opponent belongs to one band. Floor 1 draws from Band A, floor 2 from A+B, floor 3 from B+C, floor 4 from C. Floors 5–8 repeat this with Elite versions. Each floor draws from 6–13 opponents, never the whole bank.

| # | Opponent | Status | Family | Twist | Band |
| --- | --- | --- | --- | --- | --- |
| 1 | The Wall | Built | Paddle | Tall paddle (×1.6), slow | A |
| 2 | The Sniper | Built | Aim | Aims at your corners; Heavy Hit ×3 | A |
| 3 | The Spinner | Built | Ball | Every return it hits curves | A |
| 4 | The Changeup | Built | Ball | Alternates slow and fast returns | A |
| 5 | The Leech | Built | Economy | Steals a coin each time it scores; its paddle grows with each coin stolen | A |
| 6 | **The Pendulum** | Built | Movement | Paddle never stops: it sweeps up and down and can only change speed, not stand still | A |
| 7 | **The Bounty** | Built | Reward | Plays sharper than its band (+1 tier) but pays double coins | A |
| 8 | The Twins | Built | Paddle | Two 60% paddles, one per half | B |
| 9 | The Blinker | Built | Movement | Teleports in short hops instead of sliding | B |
| 10 | The Tide | Built | Field | Gravity pulls the ball toward the top or bottom wall, flipping each serve | B |
| 11 | The Shrinker | Built | Pressure | Each of its hits shrinks your paddle until the point ends | B |
| 12 | **The Lobber** | Built | Ball | Its returns leave slow, then speed up sharply after mid-field | B |
| 13 | **The Bruiser** | Built | Pressure | Its heavy hits jolt your paddle: you move 30% slower for 0.5 s after returning one | B |
| 14 | The Gambler | Built | Upgrades | Random upgrade swapped before every serve | C |
| 15 | The Mirror | Built | Upgrades | Copies your upgrades at match start (moved from floors 1 and 3 to Band C, where you own more to copy) | C |
| 16 | The Phantom | Built | Information | Its paddle fades out while the ball is on your side (ball stays visible) | C |
| 17 | **The Saboteur** | Built | Upgrades | Switches off one of your upgrades at random each point (shown greyed out) | C |
| 18 | **The Jammer** | Built | Active | Your Active cooldown runs 50% slower; each of its hits adds 0.5 s to it | C |
| 19 | **The Repeller** | Built | Field | Your paddle pushes the ball away from its centre, toward your tips (reverse Magnet) | C |
| 20 | **The Squeeze** | Built | Field | Top and bottom walls close in a little on every hit, reset each point | C |

Design notes on the new drafts:
- **Pendulum** teaches anticipation: read where the sweep will be, not where the paddle is.
- **Bounty** is a risk/reward card on the map: a harder fight for a bigger payout, which feeds the shop-or-elite economy.
- **Lobber** punishes reacting late; the slow first half is a fake-out.
- **Bruiser** rewards positioning early instead of last-second saves.
- **Saboteur, Jammer** are build checks for Band C: they hit players who lean on one upgrade or one Active.
- **Repeller** makes centre hits unreliable and edge saves more common.
- **Squeeze** builds rally tension; long rallies get cramped and steep.

Elite versions: name prefix (e.g. "Elite Lobber") and a new colour; extra twist and upgrades per the Elite scaling rule. Each opponent's Elite twist can be hand-picked later to suit it (e.g. Elite Twins + Ricochet, Elite Phantom + Ghost Ball for the AI).

## Group A details (Nov 25)

Floors 1–2; Elite versions on floors 5–6. Numbers are the Advanced-tier baseline (player paddle speed is 520); heat tiers and floor scaling apply on top.

| Opponent | Behaviour (tunable) | Teaches | Counterplay |
| --- | --- | --- | --- |
| The Wall | Speed 250, paddle ×1.6 | Angles beat size | Curveball, Mountain paddle, tip hits |
| The Sniper | Speed 340, aims at your corners, Heavy Hit ×3 | Recover to centre | Long Paddle, Quick Feet, Dash, Shield Wall |
| The Spinner | Speed 330; every return gets Curveball ×2 spin, bending away from your paddle | Read the curve, not the launch angle | Magnet, Long Paddle, meet the ball early |
| The Changeup | Speed 330; returns alternate slow (×0.7) and fast (×1.35) | Learn the rhythm, pre-position for the fast one | Quick Feet, Dash, Heavy Hit |
| The Leech | Speed 340; steals 1 coin per point it scores (if you have any); its paddle grows 10% per coin stolen this match (max +50%). **Stolen coins are gone for good** | Don't concede cheap points; carrying coins is a risk | Shield Wall, Overtime, spend coins before facing it |
| The Pendulum | Top speed 420; always moving at ≥40% speed; reversing takes 0.3 s | Hit where it's moving away from | Aimed returns, Curveball, Pulse Shot |
| The Bounty | Plain paddle, +1 difficulty tier above the run; pays double coins (points and win bonus) | Risk vs. reward on the map | Strong build; pick it when confident |

| Elite version | Extra twist | Upgrade |
| --- | --- | --- |
| Elite Wall | Shield Wall (blocks your first goal) | Heavy Hit |
| Elite Sniper | Its corner shots curve | Heavy Hit (4 total) |
| Elite Spinner | Spin ×3 | Ricochet |
| Elite Changeup | Random fast/slow (~1 in 3) instead of strict alternation | Heavy Hit |
| Elite Leech | Steals 2 coins per point | Shield Wall |
| Elite Pendulum | A second small paddle sweeps the opposite way | Quick Feet |
| Elite Bounty | +2 difficulty tiers, triple coins | Random from The Gambler's pool |

**Finished-game map hints:** Wall "Big. Slow. Stubborn." · Sniper "Never misses the corner." · Spinner "Nothing it hits flies straight." · Changeup "Fast, slow, fast…" · Leech "Sticky fingers." · Pendulum "Never stands still." · Bounty "Worth a fortune. Hits like it."

## Batch I boss details: floors 1–2 (Nov 25)

| Boss | Behaviour | Phase 2 | Teaches | Counterplay |
| --- | --- | --- | --- | --- |
| The Gatekeeper | Grows 50% taller per point you score | Stops growing, moves 20% faster | Score early, finish with angles | Curveball, tip hits, Overtime |
| The Fortress | A column of 8 blocks on its goal line behind its paddle (speed 300). A ball that gets past the paddle breaks a block and bounces back; you only score through a hole | Broken blocks regrow once | Pick a lane and work it open | Split Shot, Ricochet, Heavy Hit |
| The Hive | Main paddle (speed 320) plus 3 drone mini-paddles (30 px) drifting around its half at 80 px/s. A drone's front returns the ball to you; hitting one from behind knocks the ball toward its goal | 5 drones at 140 px/s | Shoot through gaps, use the chaos | Curveball around drones, Split Shot |

**Elite versions (heat 5 only for this batch):** Gatekeeper grows 70% per point and has Shield Wall · Fortress has two columns of blocks · Hive starts with 5 drones, 7 in phase 2.

**Finished-game map hints:** Gatekeeper "Every goal makes it bigger." · Fortress "Break in." · Hive "Never alone."

**To watch in playtests:** The Fortress may make matches long; if so, let your direct shots break blocks too.

## Group B details (Nov 25)

Floors 2–3; Elite versions on floors 6–7 (1 upgrade on floor 6, 2 on floor 7 — the second upgrade is picked per run from the opponent's list).

| Opponent | Behaviour (tunable) | Teaches | Counterplay |
| --- | --- | --- | --- |
| The Twins | Two 60% paddles at speed 330, one per half, slight overlap in the middle | Fast flat shots to the far edges beat split coverage | Split Shot, Ricochet, Heavy Hit |
| The Blinker | No sliding: every 0.35 s it can teleport up to 120 px toward its target, with a 0.1 s flicker before each jump | Hit right after it jumps, during its wait | Heavy Hit, Pulse Shot, Ghost Ball (it jumps to its old guess) |
| The Tide | Gravity pulls the ball toward the top or bottom wall (250 px/s²), flipping each serve | Aim against the pull; read the arc | Curveball against the pull, Magnet |
| The Shrinker | Each of its hits shrinks your paddle 12% until the point ends (min 50%) | End rallies fast | Long Paddle, Heavy Hit, Pulse Shot |
| The Lobber | Its returns leave at ×0.6 speed, then speed up to ×1.5 over 0.3 s after mid-field | Commit on the angle, not the speed | Magnet, Long Paddle, early positioning |
| The Bruiser | Heavy Hit ×2; returning one of its shots slows your paddle 30% for 0.5 s | Be in position early | Quick Feet, Dash (ignores the slow), Twin Paddle |

| Elite version | Extra twist | Upgrade |
| --- | --- | --- |
| Elite Twins | Three paddles | Long Paddle |
| Elite Blinker | Jumps every 0.25 s, up to 160 px | Heavy Hit |
| Elite Tide | Gravity flips on every paddle hit, 320 px/s² | Ricochet |
| Elite Shrinker | 18% per hit, min 40% | Magnet |
| Elite Lobber | Its returns also carry spin | Curveball |
| Elite Bruiser | Slows you 45% for 0.7 s | Heavy Hit (3 total) |

**Finished-game map hints:** Twins "Two of them. Half the size." · Blinker "Never where you left it." · Tide "Everything falls." · Shrinker "The longer it lasts, the less of you there is." · Lobber "Slow… then not." · Bruiser "Every hit hurts."

The Blinker's flicker is a learnable tell: kept in the finished game, never explained.

## Batch II boss details: floors 3–4 (Nov 25)

| Boss | Behaviour | Phase 2 | Teaches | Counterplay |
| --- | --- | --- | --- | --- |
| The Juggler | 2 balls from the first serve | 3 balls | Handle the nearest threat first | Long Paddle, Twin Paddle, Shield Wall |
| The Architect | Mid-field walls that break after 3 hits; 1 wall, +1 per serve up to 2 | Up to 3 walls | Use walls as bank shots | Split Shot, Ricochet, Heavy Hit |
| The Conductor | Ball speed pulses on a beat: ×0.75 / ×1.3, switching every 2 s, shown by pulsing field lines and the music | Beat every 1 s | Timing | Pulse Shot on the fast beat, Magnet |

**Elite versions (heat 5 only for this batch):** Juggler 3 balls, 4 in phase 2 · Architect walls take 5 hits, up to 3 walls (4 in phase 2) · Conductor swings ×0.6 / ×1.5 and times its returns to land on the fast beat (built as: each of its returns starts a fast beat).

**Built (Nov 25):** the beat follows the music: tempo switches land on its bar lines (half-bars in phase 2), and floors 3–4 play at 120 BPM so a bar is exactly 2 s. Pulsing field lines (its colour on the fast beat) and a tick mark each switch. Every point starts on a slow beat; Elite flips the current bar to fast when it returns the ball.

**Finished-game map hints:** Juggler "Watch both." · Architect "It builds while you play." · Conductor "Keep the beat."

## Group C details (Nov 25)

Floors 3–4; Elite versions on floors 7–8 (2 upgrades). Group C checks your build more than your reflexes.

| Opponent | Behaviour (tunable) | Teaches | Counterplay |
| --- | --- | --- | --- |
| The Gambler | Speed 360; random upgrade swapped in before every serve | Adapt point to point | A well-rounded build |
| The Mirror | Speed 380; copies your upgrades at match start (not Lucky Coin, Second Wind, Ghost Ball or your Active) | Your build can be turned on you | Actives, Ghost Ball, one-sided upgrades |
| The Phantom | Speed 360; its paddle fades out over 0.2 s while the ball is on your half and returns when the ball crosses toward it | Remember where it was heading | Fast returns, Curveball |
| The Saboteur | Speed 360; switches off one of your upgrades at random each point (greyed out; can hit your Active) | Don't rely on one upgrade | A wide build |
| The Jammer | Speed 360; your Active recharges at 50% speed, and each of its hits adds 0.5 s | Play without leaning on your Active | Passive upgrades |
| The Repeller | Speed 360; within 200 px of your paddle the ball is pushed from its centre toward your tips (400 px/s²) | Edge saves, angled paddle play | Magnet (one stack cancels it), Long Paddle, Bowl paddle |
| The Squeeze | Speed 350; top and bottom walls move in 12 px on every hit, reset each point (min half height) | End long rallies; steep angles | Heavy Hit, Pulse Shot, Long Paddle |

| Elite version | Extra twist | Upgrades |
| --- | --- | --- |
| Elite Gambler | Two random upgrades at once | Quick Feet, Heavy Hit |
| Elite Mirror | Also copies your Active | Shield Wall, Heavy Hit |
| Elite Phantom | Invisible until the ball reaches the last quarter of the field before its goal | Heavy Hit, Magnet |
| Elite Saboteur | Switches off two upgrades | Quick Feet, Heavy Hit |
| Elite Jammer | Recharge at 25% speed; +1 s per hit | Heavy Hit, Curveball |
| Elite Repeller | 600 px/s² push (beats one Magnet stack) | Ricochet, Heavy Hit |
| Elite Squeeze | 18 px per hit | Ricochet, Quick Feet |

**Finished-game map hints:** Gambler "Feeling lucky?" · Mirror "Looks familiar." · Phantom "Where did it go?" · Saboteur "Something's broken." · Jammer "Static on the line." · Repeller "Your paddle doesn't want it." · Squeeze "Running out of room."

## Batch III boss details: floors 5–6 (Nov 25)

| Boss | Behaviour | Phase 2 | Teaches | Counterplay |
| --- | --- | --- | --- | --- |
| The Vortex | A spinning zone at mid-field (140 px radius) bends any ball passing through it | A second vortex spinning the other way, one above the other | Use the spin to bend your shots | Heavy Hit (less time inside), Curveball |
| The Usurper | Uses Dash itself whenever it would otherwise miss | Takes your Active for the rest of the match (returned after); if you have none, it gets Pulse Shot | Have a plan B | Passive builds, Ghost Ball (it Dashes to an old guess) |
| The Hydra | Each point you score splits its paddle into one more piece (1 → 2 → 3), each 70% height | Pieces move independently | Aim for the gaps that open | Split Shot, Curveball |

**Elite versions (heat 4+):** Vortex: vortices drift slowly, three in phase 2 · Usurper: takes your Active from the start and uses it at half cooldown in phase 2 · Hydra: pieces 80% height, starts with 2.

**Finished-game map hints:** Vortex "Mind the drain." · Usurper "What's yours is mine." · Hydra "Cut it, and it grows."

The Hydra and The Gatekeeper both react to your goals (one grows, one splits). Kept as is (Nov 25): they play differently.

## Batch IV boss details: floors 7–8 (Nov 25)

| Boss | Behaviour | Phases | Teaches | Counterplay |
| --- | --- | --- | --- | --- |
| The Champion | Plays like a player: speed 420, Heavy Hit ×2, uses Dash | After your 1st point: adds Pulse Shot. At your match point: gets a Shield Wall | Everything at once | A complete build |
| The Collector | Uses one twist from each opponent you beat this run, switching each serve | Two twists at once | Remember what each opponent taught you | Whatever beat them the first time |
| The Eclipse | The field goes dark; the ball always glows and your paddle stays lit; its paddle lights up only when the ball is within 300 px of it | Its paddle never lights up | Read its movement from the ball's bounces | Fast returns, Curveball |

**Elite versions (heat 4+):** Champion at the Master tier with a Shield Wall from the start · Collector two twists at once, three in phase 2 · Eclipse also darkens the field lines.

**Finished-game map hints:** Champion "Everything you can do." · Collector "It remembers everyone you beat." · Eclipse "Lights out."

**The Collector's own pool (Nov 25):** it only borrows twists from a dedicated list:

- Can borrow: Wall (tall paddle), Sniper (corner aim), Spinner, Changeup, Pendulum, Blinker, Tide, Shrinker, Lobber, Bruiser, Phantom, Saboteur, Jammer, Repeller, Squeeze.
- Never borrows: Twins (paddle layout), Mirror, Gambler (upgrade copying/swapping), Bounty (reward rule), Leech (economy).
- When using two at once, only one movement twist (Pendulum or Blinker) at a time.
- If you've beaten fewer pool opponents than it needs, it fills in at random from the pool.

**To playtest (Nov 25):** The Eclipse and The Phantom both hide the opponent's paddle. Playtest both before deciding whether to keep, rework (hide the field instead of the paddle) or replace The Eclipse.

## Build requirements found during design (do not build yet)

- **Economy rework (Nov 30):** margin-only base payout; Lucky Coin capped at 3 stacks. **Built Dec 1.**
- **Third batch of upgrades (Nov 30):** 15 upgrades, including 2 new Actives (Blink, Rewind; the AI would need rules for them if The Usurper or Elite Mirror can use them). **Built Dec 1**, 44 upgrades in all.
- **Meta shop (Nov 30):** Sparks earned per run and saved, the shop screen (unlocked by a heat-2 win), stat boosts applied at run start, an on/off switch on the pre-run screen. **Built Dec 1.**

- **AI Actives:** built Nov 25. The AI Dashes when a ball is under 0.5 s away and it can't reach it at normal speed; it fires Pulse Shot or Split Shot right after its own hit; cooldowns are the same as yours. Used by The Usurper, The Champion and Elite Mirror (which now copies your Active).
- **Upgrade switch-off:** built Nov 25 for The Saboteur (switched-off upgrades show "(OFF)"; Second Wind is never switched off).
- **Field effects:** built Nov 25: The Tide (gravity), The Vortex (spin zones), The Repeller (push near your paddle), The Squeeze (moving walls).
- **New paddle behaviours:** built Nov 25: The Pendulum (always moving), The Blinker (teleport hops), The Hydra (splitting pieces), The Hive (drones), The Fortress (breakable goal blocks).
- **Visibility:** built Nov 25. The Phantom and The Eclipse fade the opponent's paddle; The Eclipse dims the field lines (Elite: hides them) and each ball casts a soft light. The ball and your paddle are never hidden.
- **Twist list for The Collector:** built Nov 25. Twists are the opponents' own data fields, borrowed each serve.
- **Run length:** 8 floors, the new map shape and fork, Elite versions, boss pools, the new difficulty ramp and mid-run saves (see Pre-polish design). Built Nov 25.
- **Bounty tiers:** Grandmaster and Legend AI tiers, used only by The Bounty and Elite Bounty.
- **New upgrades:** built Nov 25 (Barrier and Stasis are new Actives; Drag, Jinx and Decoy act on the opponent).

## Boss pools (draft, Nov 25)

**Decided (Nov 25):**
- **4 batches of 2 floors** (1–2, 3–4, 5–6, 7–8). Each floor draws one boss from its batch's pool; no boss repeats in a run.
- **3 bosses per batch for early access** (12 bosses); pools can grow after launch.
- **Floors 5–8 have their own bosses**, not Elite versions of earlier ones.
- **Elite bosses are reserved for high heat:** at heat 4, bosses on floors 5–8 are Elite; at heat 5, every boss is Elite. Elite bosses get an extra twist and a tougher phase 2.
- **Floor 8 draws from the pool like the others** for now; a fixed final boss may be revisited.

| Boss | Status | Batch | Idea | Phase 2 (one point from your win) |
| --- | --- | --- | --- | --- |
| The Gatekeeper | Built | I (1–2) | Grows 50% taller each time you score | Stops growing, moves 20% faster |
| **The Fortress** | Built | I (1–2) | Rows of breakable blocks guard its goal; you have to knock holes through to score | Blocks regrow once |
| **The Hive** | Built | I (1–2) | Small drone paddles drift around its half and return balls | Drones speed up and multiply |
| The Juggler | Built | II (3–4) | 2 balls from the first serve | Three balls |
| The Architect | Built | II (3–4) | Builds mid-field walls that break after 3 hits | Up to 3 walls |
| **The Conductor** | Built | II (3–4) | Ball speed pulses on a beat (fast/slow every 2 s), synced to the music | Tempo doubles |
| **The Vortex** | Built | III (5–6) | A spinning vortex in mid-field bends any ball that passes near it | Second vortex, spinning the other way |
| **The Usurper** | Built | III (5–6) | Plays normally, with a strong Active of its own (Dash) | Steals your Active for the rest of the match and uses it |
| **The Hydra** | Built | III (5–6) | Every point you score splits its paddle into one more piece (1 → 2 → 3) | Pieces move independently |
| **The Champion** | Built | IV (7–8) | A "player-like" AI with a full build: Dash, Pulse Shot, Shield Wall | Three phases: adds Pulse Shot, then Shield Wall refills |
| **The Collector** | Built | IV (7–8) | Uses one twist from each opponent you beat this run, rotating each serve | Uses two at once |
| **The Eclipse** | Built | IV (7–8) | The field goes dark except a glow around the ball and paddles; its paddle only lights up when the ball is close | Its paddle never lights up (the ball and your paddle always stay lit) |

Notes:
- Boss-locked upgrades stay tied to their boss, not the floor: Long Paddle (Gatekeeper), Split Shot (Juggler), Twin Paddle (Architect). New bosses can lock future upgrades.
- The Eclipse must pass the readability rule: the ball and your paddle always glow. The Eclipse never affects your paddle, in any phase (Nov 25).

## Playtest plan (Nov 25)

**Friends playtest through a private itch.io page. Two rounds: a rough one right after the pre-polish build, and a full one after milestone 8.**

### Rounds

| Round | When | Build | Main goal |
| --- | --- | --- | --- |
| 1 — Design test | After the pre-polish build (8 floors, new opponents and bosses), before milestone 8 | Design build (all info shown, with an option to hide it) | Test the big decisions while they're cheap to change |
| 2 — Release test | After milestone 8 | Release-like build (info hidden, menus, art, music) | Test the finished experience and the learn-by-playing approach |

**Round 1 questions to answer:**
- Is an 8-floor run (~50–70 min) the right length? Do people use the mid-run save?
- Does the difficulty ramp feel fair across 8 floors and the heat levels? Is first to 3 with one-loss runs too hard?
- Does the Shop-or-Elite fork create a real choice, and does it stop coin stockpiling?
- Does the no-repeat rule keep runs varied, and does each floor feel different?
- Which opponents and bosses feel unfair, confusing or boring?
- The Eclipse vs. The Phantom overlap: keep, rework or replace The Eclipse.
- Which Elite versions feel like a new fight rather than a repeat?

**Round 2 questions to answer:**
- With information hidden, do players figure out opponents, bosses and synergies on their own? What stays confusing?
- Do the map hints give enough to make a choice?
- Does the game feel finished: menus, settings, art, music, controls?

**Information A/B test (both rounds):** half the testers play with full information shown and half with it hidden, then compare what they understood and how they felt about it.

### Distribution (itch.io)

- **Restricted project page with a password**, sent as a link with the password built in so friends don't type it. Restricted pages are hidden from itch.io search and not indexed by search engines. Download keys are the alternative if access needs to be tracked per person.
- **Browser build (HTML5) as the main way to play**, so friends just click Play. Export from Godot with thread support off (single-threaded, Godot 4.3+), which avoids needing SharedArrayBuffer and fixes issues on Macs. Check the synth audio carefully; if it crackles, export with threads on and tick "SharedArrayBuffer support" on itch.io instead.
- **Windows download as a backup** for browsers that struggle (the game is timing-sensitive).
- **Upload with butler** (itch.io's command-line uploader) so each new build is pushed in one step.

### Feedback

- Collect feedback on **Discord or a short form**, not the itch.io page (restricted-page discussion boards may not be visible to testers).
- Same fixed questions every session: how far did you get, what ended the run, which opponent felt unfair, what didn't you understand, would you play another run?
- **Run summary export:** a "copy run summary" button on the run-over screen (floor reached, opponents faced, upgrades, heat, what ended the run) so testers can paste exact data. Uses the existing run history.

### Build needs for playtesting (do not build yet)

- Godot export presets: Web (single-threaded) and Windows. **Built Nov 25** (`export_presets.cfg`; Web uses the Compatibility renderer). Exporting needs Godot's export templates installed (4.7.2 installed Nov 25). First export Nov 25: Web build 39 MB (mostly the engine's .wasm), Windows .exe 109 MB; the Web build boots and plays in Firefox (WebGL 2, single-threaded). Audio checked by ear in a browser Nov 25: no crackle, so the single-threaded Web export stays.
- A setting to show or hide design-build information (for the A/B test). **Built Nov 25:** each new player is assigned FULL or HIDDEN at random on first launch; the pre-run screen shows it and can switch it. HIDDEN shows names only for opponents, bosses, upgrades and starting paddles (no twists, hints or descriptions), no AI tiers, no opponent upgrade list, phase 2 banners without the change, no Collector announcements, "???" for unlock conditions and heat without tiers.
- "Copy run summary" button. **Built Nov 25:** on the run-over and run-won screens. It copies the version, date, heat, paddle, info mode, result, floor reached, upgrades and every match played (floor, opponent, score). The build's version is set in project.godot (`0.9.0-playtest1`).
- God Mode hidden behind a developer flag in playtest builds. **Built Nov 25:** F1 works only in debug builds (the editor and debug exports); release exports have no God Mode.
- A butler upload script. **Built Nov 25:** `scripts/playtest_build.sh` exports both builds to `build/`; with `--push` it uploads them with butler to the itch.io project named in `ITCH_TARGET` or a local, git-ignored `.itch_target` file (channels `html5` and `windows`), tagged with the version from project.godot. butler 15.32.0 installed Nov 25. **First upload Nov 25:** 0.9.0-playtest1 to the restricted itch.io page, channels html5 and windows. The Windows build ships as PaddlePunk.exe + PaddlePunk.pck (not one embedded .exe), so later updates only re-send the small .pck.
- **Public web page (Dec 3):** the itch.io page is now public, web play only (no download), to get feedback from strangers. 0.9.4-playtest1 for it: PR #3 polish (smooth motion, mouse/touch, fonts, Sprint), new players start with design info HIDDEN instead of the random A/B split (the switch stays in Settings and on the pre-run screen), the first match adds "Esc to pause · lose one match and the run is over", the Active's HUD prompt names the button in use (Space, Click or 2nd finger), and a first-time player's pre-run screen focuses Sprint with a "New here? Try a Sprint first" line.
- **Web sound fix (0.9.5, Dec 3):** the web build had been silent since the music was added. Godot's web default plays sounds as browser "samples", which stayed silent for this game's sounds and music made in code. `project.godot` now sets `audio/general/default_playback_type.web=0` (Stream), so the web build mixes audio the same way the desktop does. Checked in headless Chromium: output level was 0 before and is audible after. Listen for crackle on slower machines; if it crackles, the fallback is a threaded web export with SharedArrayBuffer on itch.
- **Uploading from GitHub (Dec 3):** `.github/workflows/itch-web.yml` ("Upload web build to itch.io", run by hand from the Actions tab) exports the Web preset with Godot 4.7.2 and pushes only the html5 channel with butler, tagged with the version from project.godot. It needs the repository secret `BUTLER_API_KEY` and the repository variable `ITCH_TARGET` (yourname/paddle-punk). It works from any computer, so the work computer needs no Godot or butler. `scripts/playtest_build.sh --push-web` still works at home.
- **Version:** the game is at 1.0.0 (Dec 3): 0.9.1 menus and names-only info, 0.9.2 music and art round 1, 0.9.3 art round 2, 0.9.4 public-page polish, 0.9.5 web sound fix, 1.0.0 pause and gamepad fixes plus Reduce flashing. See `docs/ROADMAP-1.0.md` and `docs/BALANCE-1.0.md`.

## Art, audio and feel

**Neon-on-black, minimal shapes.**

- **Built juice:** screen shake on fast hits, freeze-frame on goals, hit-stop on saves and shield blocks, ball squash, speed-scaled trail, flashes, sparks.
- **Audio (built):** procedural synth for every effect; pitch rises with ball speed.
- **Music (built Nov 25):** generated in code like the sound effects, no audio files. A calm title track (84 BPM) and an 8-bar synthwave loop per floor (96–128 BPM, its own key and chords, busier on later floors: drums, octave bass, pad, arpeggio). Tracks render a little each frame (3 ms during a match, 10 ms on menus); the next floor's renders in the background. A lost run fades to silence. Music volume in Settings.
- **Art pass, first round (Nov 25):** soft radial glows (generated gradients, no image files) on the ball, paddles, walls and blocks, with a pale core line down each paddle; a ball glow that grows with speed and a tapered streak for a trail; glowing top and bottom walls; a faint background grid and a vignette, drawn behind the labels. Each pair of floors has its own tint for the grid and walls: 1–2 cyan, 3–4 violet, 5–6 amber, 7–8 red. The Eclipse hides the grid and dims the walls (Elite: no walls).
- **Art pass, second round (Nov 25):** an attract mode, a silent AI-vs-AI rally behind the title and pre-run screens (no score, no saves, no shake; your run is untouched). Glowing score digits that pop when they change. Goals flash the field in the scorer's colour with a shockwave ring and more sparks. Each paddle hit sends out a ring that grows with ball speed.
- **Blender arena floor (2.0.6, Dec 16):** a dark metal-tile floor rendered in Blender (`tools/blender/paddle_punk_sprites.py`, `arena_floor`), drawn under the code grid, walls and midline, which keep each floor's tint. Kept dark so the ball stays the brightest thing on screen; The Eclipse dims it to 15%. Art lab "Arena floor" switches back to the classic black. Art direction (Dave, Dec 16): backgrounds, menu art and store art come from Blender; paddles and the ball stay code-drawn (Blender test renders of them are in `tools/blender/renders/`); sound and music come from packs.
- **Blender match art (2.0.7, Dec 16):** Dave (Dec 16): "do the entire game" in Blender. `tools/blender/match_art.py` renders into `assets/art/`: a floor per floor (1 metal tiles, 2 hex armour plates, 3 circuit board), chrome rails for the top and bottom walls, every opponent's paddle with its mark cut into chrome or raised in amber/white trim (all 32 + plain; Pendulum, Tide and Vortex animate), armoured blocks for Architect walls and Fortress blocks, a shockwave ring and a starburst nova for hits and goals, and streak sparks. Lit parts are rendered as grey "light" layers the game multiplies by the paddle's colour, so one render serves base, Elite and floor colours, and tubes read as their colour instead of white. `match_art.gd` draws them (3-slice so tall and short paddles keep crisp ends). Art lab rows: Arena floor, Opponents, Effects (Blender on by default) and Your paddle & ball (Classic by default; Blender is an option, since code-drawn reads better at play size).
- **Blender menu and HUD art (2.0.8, Dec 16):** `tools/blender/ui_art.py` renders into `assets/art/ui/`: chamfered chrome button and card frames with a neon tube rim (normal / lit / pressed; 9-slice, white, tinted per button in `ui_style.gd`), a title marquee with both paddles and the ball (title screen and pre-run screen), a menu backdrop (tiled floor to a neon ring on the horizon, drawn at each screen's old dim strength so the attract rally shows through), chrome corner brackets on every menu, chrome sliders, a rule under screen titles, and glass plates behind the HUD text (`hud_plate.gd`). Text stays code-drawn. Pause keeps the match visible (frame only). Art lab "Menus and HUD": Chrome and neon (default) or Classic flat.
- **Blender opponent previews (2.0.9, Dec 16):** the wheel's live opponent previews (`map_icon.gd`) and the Compendium's swatches draw the 2.0.7 Blender paddles (`match_art.gd`) instead of the code-drawn ones, still moving as in a match. They follow the Art lab's "Opponents" row (`MapIcon.art`, set in `main.gd _apply_settings`).
- **Sound packs, round 2 (2.0.11, Dec 16):** Dave: "add all of them to the game". Art lab "Game sounds" gains **Neon Arcade Synth** (Nightknot) and "Menu sounds" gains it too; the JDSherbert menu pack is now the FULL version. New sound moments in every pack (synth included): the wheel ticks as each card passes and plays a sound when it lands; a boss being picked and a boss beaten (in place of the win sound) have their own sounds; every 5 hits in a point a rally sound plays, one step higher each time (Neon Arcade uses its combo 2–12 files, other packs pitch one sound up a pentatonic scale). Menu screens (skill tree, settings, compendium, pause, twist picker, God Mode) play an open and close sound with a menu pack on. Music packs can have a skill-tree track and results tracks for a won or lost game: Circuit Neon plays shop_glow, victory_loop and game_over; packs without them keep the title music in the skill tree and fade results to silence. Loudness evened as before (loudest 50 ms to about -12 dBFS for game sounds; menu sounds quieter; music loops to the same mean as the pack's others).
- **Art lab removed, art and sound fixed (2.0.12, Dec 16):** Dave picked the final set from the Art lab and asked to remove it: Circuit Neon game sounds, Neon Arcade Synth menu sounds, Janevo music, and Blender art everywhere (arena, opponents, effects, your paddle and ball, menus and HUD). `main.gd ART` holds them and is written over saved settings on every load. Unused pack files are gone (JDSherbert, Circuit Neon music, the unused Neon Arcade sounds). The synth, original music and classic art code stay as fallbacks and for screenshots.
- **Crispness pass (2.0.13, Dec 16):** 2D MSAA 4x smooths the edges of code-drawn shapes; the Blender art renders at 3x (was 2x) and is imported with mipmaps, drawn with the Linear Mipmap filter so it shrinks cleanly in a small window and stays sharp full screen up to 1440p; the floors and menu backdrop are lossless WebP instead of JPEG; Neon Sans is an MSDF font, so big and animated titles stay sharp at any scale; the halo behind Blender paddles is tighter (16 px, was 22). Cost: the art grew from 3.7 MB to 18 MB.
- **Readability rule:** effects never hide the ball from the player.

## Roadmap ahead

1. **Pre-polish design:** done. Designed and built Nov 25 (8 floors, fork, 20 opponents, 12 bosses, Elite versions, 29 upgrades).
2. **Milestone 8 — Polish and Steam (in progress):** done so far: title, pause and settings menus; music; art pass rounds 1–2; names-only hidden info (0.9.3-playtest1); the release information pass and the Steam code (Dec 1, see `STEAM.md`): GodotSteam achievements that switch on only when GodotSteam and Steam are present, a draft list of 20 achievements, Steam export presets and `scripts/steam_build.sh`. Still to do (Dave): Steamworks account ($100 fee) and App ID, installing GodotSteam, confirming and entering the achievements on Steamworks, the SteamPipe upload, the store page.
3. **Bonus mode:** local 2-player versus with no upgrades. Built Dec 1.
4. **Playtests on itch.io:** round 1 next, on the current playtest build; round 2 after milestone 8 (see Playtest plan).

## Decisions log

- Single-player roguelike runs, plus a bonus local 2-player versus mode with no upgrades. Must not use the name "Pong" or copy the original's look and sounds.
- One lost match ends the run, no hearts. Second Wind is the only way to survive a loss.
- Matches are first to 3 (was 5), Nov 19.
- Win bonus of +1 coin per point of margin, Nov 19.
- Neon minimal art style.
- v1 runs: 3 floors of 3 matches plus a boss (12 matches, ~15–25 min). **Replaced Nov 25 by 8 floors.**
- Active upgrades on a cooldown, one slot.
- Ghost Ball hides the ball from the AI only.
- Nov 23 (after playtesting): Curveball is real side spin at the stronger setting; Split Shot is an Active and its halves can hurt you; Twin Paddle lets your shots through from behind; The Sniper has Heavy Hit ×3; Heavy Hit and Quick Feet cap at 5; Lucky Coin stays uncapped; Pulse Shot unchanged.
- Nov 23: The Rookie becomes a difficulty tier. Floor lineup Wall 1–2, Sniper 1–2, Twins 2–3, Gambler 2–3, Mirror 1 and 3. Shop moved to a map step before each boss, plus a 5% chance to replace a match.
- **Nov 25: 6 map stops per floor with a Shop-or-Elite fork and a pre-boss shop; Elite versions on floors 5–8, scaled to floor and heat; random shop card kept at lower odds; mid-run save; boss pools of 3 per 2-floor batch (12 bosses for early access, Elite bosses on floors 5–8 at heat 4 and on every floor at heat 5, floor 8 from the pool for now); difficulty ramp retuned for 8 floors.**
- **Nov 25: runs are 8 floors (base); no opponent repeats in a run; no floor shows the whole enemy bank; the 7 new opponents (Spinner, Changeup, Blinker, Tide, Leech, Shrinker, Phantom) are in.**
- **Nov 25: group A opponents and batch I bosses detailed. The Leech's stolen coins are not returned when you beat it (no false consequence).**
- **Nov 25: group B opponents and batch II bosses detailed.**
- **Nov 25: group C opponents and batch III–IV bosses detailed. The Collector uses its own twist pool. Eclipse vs. Phantom overlap to be settled by playtesting. Hydra/Gatekeeper similarity is fine. AI Actives and other build needs recorded; no code yet.**
- **Nov 25: playtest plan: friends test through a restricted, password-protected itch.io page with a browser build; round 1 after the pre-polish build, round 2 after milestone 8; feedback via Discord or a form; information A/B test.**
- **Nov 25: the design build shows as much information as possible; the finished game will hide much of it so players discover and learn through play.**
- **Nov 25 (second pass): mid-run save, 8-floor ramp, Elite scaling, 2% shop card and the "Pro" tier rename approved to build. 6 stops per floor kept until playtested. Elite versions count separately for no-repeat. The Bounty gets made-up tiers above Master (Grandmaster, Legend), to playtest. The Eclipse never affects your paddle. Boss-locked upgrades depend on the boss draw. More upgrades needed for 8 floors.**
- **Nov 30 (after playtesting): economy rework: base payout is the win margin only; Lucky Coin is the per-point upgrade, capped at 3 stacks. 15 more upgrades approved (44 in all). Meta shop with permanent stat boosts, bought with Sparks and unlocked by a heat-2 win, approved for playtest. The progression pillar is amended: variety up to heat 2, small capped stat boosts after. The AI is not changed for now.**
- **Dec 3: upgrade combos.** 12 pairs, each approved by Dave, switch on a new rule once you hold both halves at max stacks (player only; a Saboteur switch-off of either half turns it off). A banner names the combo when it switches on (plus its effect with design info on), the HUD build line and run summary list it, and discovered combos are kept in the save (`combos_found`) for a future compendium. No picker marks for combo pieces yet. Table in `upgrades.gd` (`COMBOS`): Bank Shot, Bulwark, Pinpoint, Smoke and Mirrors, Wither, Momentum, Knuckleball, Compound Interest, Double Vision, Last Stand, Locked In, Heat Check.
- **Dec 4: arcade loops.** One life = one game; clearing the run loops to floor 1 at heat + 1 with your build; score × (1 + heat + streak) is the chase, with high-score tables. Heat picker removed. Moved unlocks: Mountain = clear a run, Bowl = 100,000 in one game, meta shop = first cleared run, free rerolls = best heat (max 5), Sparks per loop, heat achievements = reach heat N, Sprint loops on its own table. Loop length, build carry-over and score numbers to be tested before a final call.
- **Dec 9: all 15 loop twists and 12 map events approved** (names-only twist cards, skippable, from the first clear; one "?" per floor to start; Slot Machine odds start at 75% and fall each pull). Double Trouble to watch in playtests.
- **Dec 9: compendium, combo marks and daily run approved** (Dave picked all four of the "what to build next" doc's top picks; loop twists and map events wait for his approval of their lists).
- **Dec 11: 2.0 incremental redesign** (see its section): no map, shop or between-match picks; spinning wheel; 3 floors of 2 normal, Elite, boss; coins (old Spark formula) and boss-only Sparks; one skill tree starting at Long Paddle with hidden, gated branches and combos as nodes; Restart or Menu after a game; Skill tree button with Upgrades and Loadout tabs.
- Name "Paddle Punk" checked Nov 19 on Steam, CIPO and USPTO: no conflicts.

## Open questions

- 2.0: are the tree prices and the coin / Spark payouts right for about 40–50 games to fill the tree? Needs playtesting.
- 2.0: is the wheel's spin and stop timing fun, or should it land faster?
- 2.0: does a loop of 12 matches feel too short or too long with no pickups between matches?
- Is first-to-3 with one-loss games too hard?
- Are the Grandmaster and Legend tiers (The Bounty only) too much? Needs a playtest.
- Which stack counts and numbers, if any, stay visible in the finished game?
- If heat 4–5 is still unwinnable with a full tree, does the AI need a hard limit?
