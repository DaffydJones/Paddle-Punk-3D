# Paddle Punk devlog

Dec 14, 2026 (updated Dec 16) · by Dave, written with Claude

Paddle Punk went from a 3-floor roguelike paddle game to a one-life incremental arcade game in about four weeks, through 19 pull requests and about a dozen uploads to itch.io. Dave designs, playtests and decides; Claude, an AI assistant, writes most of the code and docs, drafts proposals and builds what Dave approves. This devlog goes version by version and says who proposed each thing, what Dave approved or dropped, and what Claude did without being asked.

**How to read the labels**

- **Dave:** an idea, request or rule that came from Dave.
- **Claude:** something Claude proposed or decided.
- **Approved / Dropped:** what Dave said yes or no to.
- **On its own:** something Claude did without being asked.
- **Unsourced:** the record doesn't show who made the call.

| Version | Date | What changed |
| --- | --- | --- |
| 3D menus and end screens | Dec 17 | Local versus and the Design info option removed; twist descriptions; skill tree, Compendium, Settings, match won and daily run won each get their own camera shot |
| 3D goal laser | Dec 17 | A thin laser on each goal line zaps the ball on a goal (replaces the gate and the light wall) |
| 3D opponents and menus | Dec 17 | All 32 opponents checked in 3D (Eclipse goes dark, Squeeze and Shield Wall stand up); the wheel turns on a drum over the arena; game-over crane shot |
| 3D art pass 4 | Dec 17 | Blender goal gate over the far end, lit in the opponent's colour; sky tinted per floor |
| 3D art pass 3 | Dec 17 | Hit sparks fly up in 3D, goal light walls, opponents' marks on their paddle ends |
| 3D art pass 2 | Dec 17 | Closer, detailed skyline; Blender Architect walls and Fortress blocks; chrome lighting |
| 3D art pass | Dec 17 | Blender sky and skyline, Blender rails and posts, paddle housings, ball glow, floor reflections, 3D title tag |
| 3D 3.0.0-dev | Dec 17 | Paddle Punk 3D: the game played from the itch cover's camera angle (new repo) |
| 2.0.13 | Dec 16 | Crispness pass: MSAA, 3x art, lossless floors, MSDF titles |
| 2.0.12 | Dec 16 | Art lab removed: the final art and sound |
| 2.0.11 | Dec 16 | Three sound packs: Neon Arcade Synth, JDSherbert FULL, more Circuit Neon |
| 2.0.10 | Dec 16 | WASD moves around the menus |
| 2.0.9 | Dec 16 | Blender paddles on the wheel, map and Compendium |
| 2.0.8 | Dec 16 | Blender art for the menus and HUD |
| 2.0.7 | Dec 16 | Blender art for everything in a match |
| 2.0.6 | Dec 16 | Blender-rendered arena floor |
| 2.0.2 | Dec 12–14 | Neon Sans, Art lab, split basics, gamepad menus, new itch page |
| 2.0.1 | Dec 11 | Faster wheel, radial tree, Spark gates, node descriptions |
| 2.0.0 | Dec 11 | Incremental pivot: wheel, skill tree, coins and boss Sparks |
| 1.3.1 | Dec 10 | Map polish (Dave's own session) |
| 1.3.0 | Dec 9 | Loop twists and map events |
| 1.2.0 | Dec 9 | Compendium, combo marks, daily run |
| 1.1.0 | Dec 4 | One-life arcade loops and high scores |
| Hook pass | Dec 3 | Opponent marks, screen wipes, results, 12 combos |
| 1.0.0 | Dec 3 | Pause and gamepad fixes, Reduce flashing, balance sweep |
| 0.9.4–0.9.5 | Dec 3 | Public web page, first-impression pass, web sound fix |
| Unnumbered | Dec 1 | Economy rework, 44 upgrades, meta shop, versus, Steam code, polish |
| 0.9.0–0.9.3 | Nov 19–25 | 8-floor roguelike, 20 opponents, 12 bosses, menus, music, art |

## Origins: the roguelike build (Nov 19–30)

By Nov 25 the game was a full 8-floor roguelike with 20 opponents, 12 bosses, 29 upgrades, menus, procedural music and two art passes (0.9.3). This era happened in an older chat project whose conversations aren't available any more, so attribution here comes only from the design doc's decision log and the git history.

**What the record shows**

- **Dave:** owns the design doc (it opens `Nov 19 · @Dave`). The working title was "Rogue Pong"; it was renamed Paddle Punk because Pong is an Atari trademark, and the name was checked on Steam, CIPO and USPTO on Nov 19.
- **Dave (playtesting, Nov 23):** after playing, Curveball became real side spin, Split Shot became an Active whose halves can hurt you, Heavy Hit and Quick Feet were capped at 5, and the shop moved to a stop before each boss.
- **Approved Nov 25:** 8 floors instead of 3, a 6-stop map with a Shop-or-Elite fork, no repeat opponents, 7 new opponents, Elite versions on floors 5–8, mid-run saves, a retuned difficulty ramp, and renaming the "Elite" heat tier to "Pro". The 7-stop map stayed on the table until playtesting.
- **Approved Nov 25:** the finished game shows names only, not descriptions, so players learn opponents and upgrades by playing. This rule comes back several times below.
- **Claude:** wrote the detailed opponent and boss designs into DESIGN.md (3 commits under Claude's name), plus the playtest plan: a password-protected itch page for friends, two rounds, and a full-info versus hidden-info A/B test.
- **Unsourced:** the Nov 25 code commits (opponents, bosses, menus, music, art) were made from Dave's home computer, so the log can't say how the code was written.
- **Approved Nov 30 (after playtesting):** an economy rework (a win pays only its margin, Lucky Coin capped at 3), 15 more upgrades (44 in all), and a meta shop paid in Sparks. Claude wrote these into DESIGN.md that day.

## Road to 1.0 (Dec 1–3)

In three days the game got every feature left in the design doc, went public as a web-only itch page, and shipped 1.0.0.

### Building what was designed (Dec 1, PR 2)

- **Dave:** "build what's designed but not built yet."
- **Claude:** built the economy rework, the 15 new upgrades, the meta shop, the release info pass, local 2-player versus and the Steam code, one commit each.
- **Claude, on its own:** built versus before the Steam work so achievements could cover it, and drafted a list of 20 achievements.
- **Claude's calls where the doc was silent:** Afterimage unlocks by beating The Hydra and Rewind by beating The Collector; Hot Streak stops growing at 5; meta shop rerolls cost 30/60/100 Sparks and Head start 80; versus can go to 3, 5, 7 or 11. **Approved:** Dave said "I approve your calls" and "good start for the achievements".
- **Dave:** Steam waits until the February Steam event; for now he's building a name through game jams.

### Polish (Dec 1, PR 3)

- **Claude:** a list of about 40 polish ideas, with 5 to do first.
- **Approved:** smooth motion on 120/144 Hz screens, mouse and touch control, real fonts (Orbitron and Exo 2), and a 3-floor Sprint mode.
- **Dropped:** one-line descriptions on upgrade cards (Dave skipped it), and a daily run ("no daily run, just the sprint mode"). Both come back later.

### Going public (Dec 3, 0.9.4 and 0.9.5)

- **Dave:** made the itch page public and web-only, "to get more feedback without giving the game away". He asked for a cover image and a next step.
- **Claude:** made two cover images in the game's colours with taglines. **Dave:** remove the taglines, keep the rest.
- **Claude:** recommended shipping the polish first, then fixing the first 60 seconds: a controls line in the first match, Sprint highlighted for new players, and design info hidden by default instead of the random A/B split. **Approved:** "start with 1 to 3".
- **Dave:** set a hard rule: he works from two computers and the GitHub repo is the only link, so everything must be saved there.
- **Claude, on its own:** instead of installing tools on the work computer, it added a GitHub Actions workflow that builds the web version and uploads it to itch from any computer. Dave added the secrets; uploads have run this way ever since.
- **Dave:** reported that the web build had no sound, and guessed correctly that it broke when the music was added. **Claude:** found the cause (Godot's web audio default) and fixed it with one setting in 0.9.5. Dave confirmed the music and sounds work.

### 1.0.0 (Dec 3, PR 7)

- **Claude:** drafted a 1.0 checklist in the repo.
- **Dave, item by item:** itch page text as a doc for him to paste; fix the two bugs now (no pause right after a match, a second gamepad moving your paddle); add Reduce flashing ("good idea"); test browsers after the rest; do the balance pass now instead of waiting for feedback.
- **Dropped:** upgrade-card descriptions again: "No, unless a lot of players complain specifically about that. You can forget the notion altogether."
- **Dropped:** a feedback form on the itch page: "not organic enough to my liking". Feedback comes only from itch comments.
- **Claude:** wrote `scripts/balance_sweep.gd`, a bot that played all 52 opponents about 4,700 times. **Claude's call:** change no numbers, because the bot can't aim and isn't fooled by curves. It flagged The Fortress (no bot beat it) and two Elites that were easier than their base versions.
- **Dave:** "merge and upload". 1.0.0 went live on Dec 3.

## Hook pass and upgrade combos (Dec 3, PR 8)

Ten minutes after 1.0 went live, Dave asked "where is the game lacking?" and set the goal that drives everything after it: make the game more hooking and less stale.

**Claude's list of weak spots, and Dave's answers**

| Claude's point | Dave's answer |
| --- | --- |
| Every opponent uses the same paddle | Yes, but keep names-only info |
| Big moments are flat (instant screen swaps, a one-line win) | Yes |
| New players aren't taught much | Add instructions when the first Active is picked up |
| The Fortress may stop new players on floor 1 | Take it out of the floor 1 pool |
| The web build is slow to load (39 MB) | Fine for testing; the end goal is Steam |
| Little reason to come back | "That's my whole point": more hooking, less stale |
| Controls can't be rebound | Not a problem for a game this simple |

- **Claude:** built a mark for every opponent's paddle (bricks, a scope, teeth, a keyhole) and gold spikes for bosses, screen wipes in the floor's colour, a results screen with fireworks for a won run, the Active lesson, and The Fortress off floor 1.
- **Claude:** offered three ways to fight staleness (upgrade combos, map events, a compendium) and recommended combos, with the example Curveball + Split Shot.
- **Dave:** picked combos, **dropped** the example ("your example is bad"), and set two rules: he approves every combo before it's built, and a combo only kicks in when both upgrades are at their max stacks.
- **Claude:** drafted 12 combos in a doc with a Decision column; **Approved:** all 12. Claude built them with a banner when one kicks in and saved found combos for a future compendium.
- **Claude, on its own:** left out marks on upgrade cards for combo pieces you've found, and offered it instead. It shipped later in 1.2.0.

## 1.1: one-life arcade loops (Dec 4, PR 9)

1.1 turned each game into one life: clear the 8 floors and you loop back to floor 1 at a higher heat, keeping your build, and chase a high score.

- **Dave:** the idea. He wanted the game "more addicting and more in the spirit of old school games, one life one run", with heat counting runs completed and a score multiplier, and heat-locked unlocks moved.
- **Claude:** asked one framing question on a card: does heat count runs cleared in one life, or across all your games? Claude recommended one life. **Approved:** one-life arcade loops. **Dropped:** the lifetime count.
- **Claude:** wrote the proposal with every heat-gated unlock in a Decision dropdown: the score values (100 a point, +1,000 a boss, +5,000 a cleared run), the multiplier (1 + heat + 0.1 per point won in a row, up to +1.0), and top-10 tables.
- **Claude, on its own:** started building the loop and the score as soon as Dave picked one life, and waited for his marks only on the unlock moves.
- **Approved:** all 9 unlock moves (for example, the Mountain paddle for clearing a run, the Bowl for 100,000 points in one game).
- **Dave:** left 3 questions open until playtesting: loop length, whether the build carries over, and the score numbers. They stayed as proposed.
- **Dave:** "merge and upload". 1.1.0 went live on Dec 4.

## 1.2 and 1.3: more variety between games (Dec 9, PRs 10 and 11)

Both versions shipped the same afternoon and added four reasons to play again: a compendium, a daily run, loop twists and map events.

- **Dave:** "what can we do to make the game better and more complete?"
- **Claude:** a "what to build next" doc. Its diagnosis: plenty of content, but every floor has the same shape and later loops just replay it harder. Top 4: loop twists, map events, a daily run, and a compendium with combo marks on upgrade cards. Claude said it had left out everything Dave had already turned down.
- **Approved:** "all 4". That brought back the daily run Dave had skipped on Dec 1.
- **Claude, on its own:** built the compendium, combo marks and daily run straight away and listed its choices at the end of the doc without waiting for sign-off: the daily is a seeded Sprint with the Standard Paddle, no boosts, no free rerolls and every boss-locked upgrade in the pool, with one scored try a day. The compendium shows names, marks and counts, but no descriptions.
- **Claude:** drafted 15 twists and 12 events, each with a Decision cell. **Approved:** every row, plus Dave's notes: names-only twist cards, skippable, offered from the first clear, one "?" per floor.
- **Dave's Slot Machine rule:** the first pull wins 75% of the time and each pull after that is less likely. Dave wrote the note on the Blood Pact row; **Claude read it as** meaning the Slot Machine and set it to drop 10 points a pull, down to 5%, then asked Dave to say if he meant otherwise.
- **Dave:** asked for Double Trouble (two balls every serve) to be checked for game-breaking. **Claude:** a bot sweep over 510 matches: 22% wins with it, 28% without. Harder, not broken, and the twist to watch.
- **Dave:** "merge and upload" for each. 1.2.0 and 1.3.0 both went live on Dec 9.

## 1.3.1: map polish (Dec 10, PRs 12 and 13)

1.3.1 is the one version Dave drove entirely from his own computer, outside this project's threads.

- **Dave:** playtest feedback on the floor map, worked through in his own session at home (the PR notes say it was made with Claude Code there). It made hidden info names-only everywhere on the map, added a neon glow font to the cards, and gave every map card a live preview of its opponent moving the way it moves in a match.
- **Dave:** also committed some files that 1.2 and 1.3 had left out, and uploaded 1.3.1 with the GitHub workflow himself.
- **Claude (Dec 10):** at Dave's request, compared the repo with the design doc. The code matched; the doc was stale in places. Claude listed next steps (play it yourself, finish the itch page, tune loops) and the open questions, and offered a docs refresh. **Dropped:** Dave declined. He had "a whole new idea" in another thread, which became 2.0.

## 2.0: the incremental pivot (Dec 11, PRs 14 and 15)

2.0 dropped the roguelike layer. There's no map, no shop and no pickups between matches: a spinning wheel picks each opponent, and everything you earn goes into one permanent skill tree.

### The pivot (2.0.0)

- **Dave:** the whole direction. "I'm not sure about the roguelike nature of the game anymore." Remove the map and the shop, pick enemies with a horizontal spinning wheel, 3 floors of 2 normal enemies, an Elite and a boss, no pickups between rounds, fitting upgrades move into the Spark shop, Sparks only from bosses, and the best upgrades behind them.
- **Claude:** a proposal doc. **Claude's reading:** each floor is 2 normals, then an Elite, then a boss (12 matches a loop). It put basics always on, techniques in 2–6 slots, Actives, and 4 Legendaries in their own slot; cut the 8 coin upgrades and 10 of the 12 map events; and kept the Rival and the Arcade Cabinet as wheel cards.
- **Dave corrected the economy:** two currencies, not one. Coins use the old Spark formula and buy normal upgrades; Sparks drop only from bosses and buy the biggest ones. **Claude:** reworked the doc, and Lucky Coin and Bargain came back as coin boosts.
- **Dave's answers and new rules:** Rare techniques also cost Sparks; the wheel stops by itself after 7 seconds; and one skill tree that starts with a single node, Long Paddle, where buying reveals children, some branches are gated by progress, players never see nodes they can't buy yet, and combos become tree nodes bought with Sparks once both halves are maxed.
- **Dave:** after a game, choose Restart (same loadout) or Menu, and the menu gets a Skill tree button with Upgrades and Loadout tabs.
- **Claude:** estimated about 40–50 games to fill the tree. **Approved:** "seems good".
- **Claude, while building:** Sprint was removed because every game is now a 3-floor loop, and the daily run became one seeded loop with a fixed loadout. Old saves turn their Sparks into coins. Dave merged and uploaded it the same day.

### First play (2.0.1)

- **Dave played it** and sent notes: the wheel is too slow at top speed and stops too abruptly; the tree should start in the middle and branch out in every direction with related upgrades together; and some advanced upgrades should sit behind a Spark purchase so players have to beat bosses to progress.
- **Claude:** proposed 6 Spark gates on a card (Paddle, Ball and Guard Core at 10 Sparks, Active Core and Overdrive at 15, Trick Core at 20). **Approved:** all 6.
- **Claude's calls on the layout:** Paddle west, Ball east, Economy north, and so on; Boss Hunter moved under Bargain, Drag under Serve Control, Comeback under Aftershock. The wheel now spins at 16 cards a second and coasts to a stop over about 4 seconds.
- **Dave:** asked to zoom the tree, and said that "since we are in an incremental game now, upgrades shall have a short and precise description". This reverses the names-only rule for upgrades that he set on Dec 3; opponents stay names-only.
- 2.0.1 went live on Dec 11.

## 2.0.2: art pass, tree fixes and a new itch page (Dec 11–14, PRs 16–20)

2.0.2 brought the first outside assets into a game that was drawn and scored entirely in code, plus fixes from Dave's play, and went live on Dec 14.

### Art pass (PR 16)

- **Dave:** look at itch.io assets that fit the cyberpunk/Tron look.
- **Claude:** a shortlist of 32 packs with price, licence and what each would replace, and a \~$19 first round. **Claude's screening rules, on its own:** commercial use only (Steam is the goal); no packs with AI-made art or audio, because Steam asks games to disclose AI content players see or hear; no pixel art, which would clash with the glow.
- **Dave:** picked Neon Sans for titles and 14 packs to test, saying the final game will probably mix them. **Claude:** re-sorted the list in build order, cheapest first.
- **Claude, on its own:** suggested an "Art lab" in Settings to switch packs while playing instead of hard-swapping them, and built it with sound and music switches. It kept small labels in Orbitron because Neon Sans blurred under 24 px, and started a credits file, since one pack requires a visible credit.
- **Dave:** keep the original procedural music as an option ("I kinda like what you made"). **Dropped:** a music pack that turned out not to be truly free.
- **Dave:** asked what the Arcade Cabinet wheel card is, then ruled that a miss should end its bonus rally: "no risk is ok, but skill shall be relevant".

### Tree and controls (PRs 17 and 18)

These two came from Dave's own sessions at home, outside this project's threads.

- **Dave:** uncluster the tree by splitting the 10-level basics into two nodes of 5 spread through progression, and stop the tree view jumping back on every purchase. That removed the Overdrive gate he'd approved on Dec 11, and refunded its Sparks on old saves.
- **Dave:** on a controller, only moving around menus worked. The fix maps A to press and B to go back, and holding L2/R2 zooms the tree.

### The itch page (Dec 14, PR 19)

- **Dave:** more screenshots, a GIF, a full description, an AI disclosure and every missing field.
- **Claude:** ran the game in the cloud to capture 8 new screenshots and a 13-second GIF (a bot steers the paddle), with a script to redo them; rewrote the page kit; and recommended disclosing AI for Code and Text, since the graphics and audio are drawn and synthesized by code.
- **Dave:** asked for a plain-text statement of AI usage, and capped the tagline at 120 characters. Claude cut it to 116.
- **Dave:** "merge and push to itch". 2.0.2 went live on Dec 14.
- **Dave:** asked for a banner and a background image for the page. **Claude:** drew both in code in the game's neon style (960×300 banner with the logo, 1920×1080 background that keeps the page column dark) and added them to the kit (PR 20).
- **Dave:** keep this devlog updated as work happens, from now on.

## After 2.0.2: fixes (Dec 14)

### The Juggler's third ball (PR 23)

- **Dave:** in The Juggler's second phase, where the extra ball starts can hand out an instant point win or loss; the third ball should be aimed like a proper serve.
- **Claude:** found the cause. Two balls were served the same way at the same speed, from different heights and at random angles, so they could reach the paddle up to 560 px apart at the same moment. Now any later ball served the same way flies at the spot where the first one will land, a quarter slower, so it arrives about half a second later. The Elite Juggler (4 balls) and the Double Trouble twist get the same fix.
- **Claude, on its own:** added `scripts/serve_test.gd`, which serves 300 times per case and checks that same-way balls land together and one after the other (before the fix: up to 618 px apart).
- **Dave:** "merge and push". Merged and uploaded to itch on Dec 14.

### Ball twice as fast (PR 25, 2.0.3)

- **Dave:** a playtester said the ball starts too slow; asked how much shorter the game gets with the base ball speed 50%, 100%, 150% or 200% faster. A measurement, no change to the game.
- **Claude:** added a ball speed setting to the balance sweep and played about 5,800 bot matches. A match drops from 27.9 s to 19.7 / 15.3 / 12.3 / 10.3 s (29 / 45 / 56 / 63% shorter); one 12-match loop from about 7.3 min to 5.6 / 4.7 / 4.1 / 3.7 min with the wheel and pauses. Results and the bot's limits are in `docs/BALL-SPEED.md`.
- **On its own:** moved the sweep to the 2.0 floors (it still used the 8-floor layout) and fixed a sweep bug where the after-match wheel started stray matches, which had been adding instant 0–0 losses to the results.
- **Dave:** "let's push the 100% faster version with the adjusted cap". **Claude:** doubled the serve (420 to 840 px/s) and the cap (950 to 1,900) as 2.0.3.
- **On its own:** doubled the speeds tied to them (Overclock, Redline, Cold Start, screen-shake threshold), and slowed The Juggler's extra same-way ball to x0.6 (from x0.75) because at double speed it arrived only 0.16 s behind the first, undoing PR 23's fix; it's 0.37 s now. Merged and uploaded to itch on Dec 14.

### Ball back down to +50% (PR 26, 2.0.4)

- **Dave:** after playing 2.0.3, "That was too much speed finally, reduce by 50%".
- **Claude:** read that as the +50% row of the measurement rather than halving back to the original: serve 630 px/s, cap 1,425 (a match about 29% shorter than 2.0.2 for the bot).
- **On its own:** set Overclock, Redline, Cold Start and the shake threshold to +50% too, and re-tuned The Juggler's extra same-way ball to x0.65 so it still lands 0.38 s after the first.

### Opponents two heats harder (PR 27, 2.0.5)

- **Dave:** after 2.0.4 the opponents felt too slow; he nearly reached heat 3 on a fresh save with no upgrades, which defeats the incremental side of the game.
- **Claude:** added AI speed and heat settings to the bot sweep and played about 6,700 matches with a strong no-upgrade bot. It cleared loop 1 about 90% of the time on 2.0.4 and 84% at the old 2.0.2 ball speed, so the start was already too easy; faster AI paddles (x1.5) only brought it to 81%. Proposed three options: AI paddles x1.5, one tier harder, or two tiers harder (recommended).
- **Dave:** asked how often heat 0 opponents would still misread the ball (12% on floors 1–2, none on floor 3, down from 25% everywhere), then picked two tiers harder.
- **Claude:** opponents now play as if the heat were 2 higher (tiers, Elite upgrades, Elite bosses); score, Sparks and unlocks keep the real heat. The same bot now clears loop 1 29% of the time.

## 2.0.6: a Blender-rendered arena floor (Dec 16, PR 28)

- **Dave:** having learned about Blender on another project, asked whether it could replace bought visual assets (everything except sound and music), and whether it can turn 3D models into 2D sprites.
- **Claude:** explained there is no one-click converter, but an orthographic camera on a transparent background does the same job, and offered test renders. **Dave:** "Let's try".
- **Claude:** scripted Blender (5.3.1, run without a window) to build and render a player paddle, a ball with a 12-frame spin sheet, The Hydra with a pulse sheet and a 6-frame paddle hit flash, and an arena background, all from primitives and procedural shaders (no outside or AI-made art). It showed them next to in-game screenshots and gave its verdict: up close the 3D detail wins, but at play size a 16 px paddle mostly reads as a glowing bar, so Blender pays off most for backgrounds, menu art and store art.
- **Dave approved:** backgrounds, menu art and store art come from Blender; paddles and the ball stay code-drawn; sound and music still come from packs. Then "yes" to a darker arena background in the game.
- **Claude:** rendered a dark metal-tile floor with grooves on the game's 48 px grid and bolts, lit by a soft pool in the middle, and drew it under the existing grid, walls and midline, so each floor keeps its colour. About twice as bright as the old near-black, still well under the ball.
- **On its own:** left the coloured grid, walls and midline code-drawn (not baked into the image) so the floor tints and The Eclipse keep working; dimmed the floor to 15% during The Eclipse; added an Art lab switch ("Arena floor": Metal tiles or Classic grid); saved the floor as a 150 KB JPEG to keep the web build small; kept the Blender scripts and test renders in `tools/blender/` (hidden from Godot) so Dave's home computer can re-render them.

## Blender store and key art (Dec 16)

- **Dave:** "do the entire game" in Blender, UI and everything, split across threads. This thread's part: the itch page art and the Steam capsule set.
- **Claude:** scripted one Blender scene (`tools/blender/paddle_punk_key_art.py`): the view from behind the player's cyan paddle down a neon-grid arena, a split shot of two balls with trails flying off the paddle in a burst of sparks, the magenta opponent at the far end, glowing rails, a wet reflective floor and a skyline of dark towers. The logo is Neon Sans, the game's title font, as neon tubes (PADDLE cyan, PUNK magenta) on a dark chrome backing. All built from primitives, procedural shaders and the game's own fonts; no outside or AI-made art.
- **Claude:** rendered 13 files from it: the itch cover (630 x 500 and 2x), banner (960 x 300 and 2x, with the tagline) and page background, and Steam's header, small, main, vertical and library capsules, the 3840 x 1240 library hero (no logo, as Steam asks), the transparent library logo and the optional page background. In `docs/store-art/` and the project files.
- **On its own:** drew the arena 28% shorter than the game's so the far paddle reads at capsule size; dimmed and desaturated the two page backgrounds so text stays readable on them; put a soft dark halo behind the logo on the busy formats; added Steam's optional page background, which wasn't on the list.

## 2.0.7: Blender art for everything in a match (Dec 16, PR 29)

- **Dave:** "that's what we are doing from now on", then "do the entire game … UI everything", "merge and push". The work was split: this thread did everything inside a match; other threads took menus and store art.
- **Claude:** scripted `tools/blender/match_art.py` to render a different floor for each floor (metal tiles, hex armour plates, circuit board), chrome rails for the walls, all 32 opponent paddles with their marks in chrome, amber and white trim (bosses keep their crown), armoured blocks for The Architect's walls and The Fortress, and new hit, goal and spark effects. All made from primitives and procedural shaders, no outside or AI-made art.
- **Claude:** kept Dave's earlier call that your paddle and the ball stay code-drawn, since that reads best at play size, but added a Blender paddle and ball as an Art lab option ("Your paddle & ball"), off by default.
- **On its own:** fixed the notes from the first test: tubes are now their own colour all over instead of white-hot, and the gold trim is a darker amber, not yellow. Rendered the lit parts as grey layers that the game tints, so one render works for magenta, Elite orange and every floor colour. Added Art lab switches for Opponents and Effects (Blender by default, Classic keeps the old look), a screenshot script (`scripts/shot_match_art.gd`), and kept the art at about 3 MB for the web build.

## Paddle Punk 3D: versus out, every screen staged (Dec 17, PR 8)

- **Claude:** listed what was left for the 3D game, including that local 2-player versus still used the 2D controls and camera.
- **Dave:** "2 will be removed. Maybe do an online mode for 2 players later". Approved staging the other menus and the match-won and run-won screens.
- **Claude:** removed local versus (title button, setup screen, controls, its achievement). Each screen now has its own camera shot: the skill tree looks up at the sky over the skyline, the Compendium dollies along the rail, Settings sits close and low by your paddle, a match win swings the camera down beside your paddle, and a won daily run circles high over the arena. Menus dim the arena less so it shows through.
- **Dave (same PR):** "remove the design info options entirely, keep the description in the skill tree like any incrementals, and give small short precise description for the twists choices at the end of a loop. In both versions."
- **Claude:** removed the Design info switch from Settings and the pre-run screen, and everything it unlocked (opponent twists and AI tiers on the HUD, boss phase-2 text, combo text, the Collector's banner, wheel card notes). The skill tree keeps its descriptions; each loop twist now shows a one-line description, e.g. "Two balls every serve; the first goal counts".
- **On its own:** the score display also steps aside behind the flat menus (title, pre-run screen, twist picker).
- **On its own:** fixed the won daily run's results saying "GAME OVER" and "Beaten by" (now "RUN COMPLETE!" and "Beat … on floor N"). Updated the move controls text to A/D and the arrows. The screen behind Settings now steps aside while Settings is open.

## Paddle Punk 3D: the goal laser (Dec 17, PR 7)

- **Dave:** merged PR 6 but didn't like the goal: "a small lazer on the floor that zaps the ball would be more clean less clunky and feel on brand".
- **Claude:** removed the far goal gate and the goal light walls. A thin laser now lies on each goal line in the defender's colour, fed by small Blender emitters at both ends. On a goal it fires a jagged bolt where the ball crossed and two pulses run out along the line, in the scorer's colour.
- **On its own:** read "the goal" as both the gate and the light wall, since both were the goal effects. Kept the zap softer at your own end, under the camera.

## Paddle Punk 3D: opponents and menus in 3D (Dec 17, PR 6)

- **Claude:** offered four next steps: an itch upload to playtest, checking every opponent's trick in 3D, camera feel, and 3D menus.
- **Dave:** picked the opponent check and 3D menus. He kept camera feel for later, to test at home.
- **Claude:** captured all 32 opponents from the 3D camera. Most tricks read as they are. Three needed work: The Eclipse now really puts the lights out (grid, sky, gate and lights all dim, not just the field). The Squeeze's closing walls and the Shield Wall now stand up as walls of light instead of lines on the floor. The opponent wheel now turns on a drum standing over the arena, with the camera facing it and dark bands top and bottom so the title reads. On game over the camera cranes slowly up and back over the field.
- **On its own:** the score HUD steps aside while the wheel or the game-over screen is up. Added scripts/shot_opponents_3d.gd (one shot per opponent).

## Paddle Punk 3D: fourth art pass (Dec 17, PR 5)

- **Dave:** merged PR 4 and asked Claude to continue the art pass.
- **Claude:** picked a set piece and floor mood. A Blender gate now stands over the far goal line: chrome pylons, braces and a beam with a chevron sign, lit in the opponent's colour. It flares white-hot when you score. The sky leans slightly toward each floor's colour, using a small sky shader in place of the stock panorama material.
- **On its own:** left out a matching gate at your own end, because it would sit across the bottom of the screen right under the camera.

## Paddle Punk 3D: third art pass (Dec 17, PR 4)

- **Dave:** asked to merge PR 3 and keep going with the art pass, leaving the next pieces to Claude under the Blender rule.
- **Claude:** picked hit effects, goal effects and opponent marks. Hit sparks now fly up off the floor and fall back in 3D, using the Blender spark sprite, with a faint glint left on the floor. A goal raises a scanlined light wall on that goal line in the scorer's colour. Opponents' paddles show their 2D marks on the end face you look at, so you can tell who you're playing from behind your paddle.
- **On its own:** kept the light wall at your own goal much softer, since it sits right under the camera. The sparks' lift comes from their own speed rather than new random numbers, so the game's random sequence (and the daily run) is unchanged. Added effect shots to scripts/shot_3d.gd.

## Paddle Punk 3D: second art pass (Dec 17, PR 3)

- **Dave:** picked all three of Claude's follow-ups: a closer, more detailed skyline, and Blender art for the Architect walls and the Fortress blocks.
- **Claude:** the Blender sky now has a near city 150 to 300 m out, ahead of you and to the sides. It has stepped towers with window grids, neon rims and edges, vertical signs, antennas with red beacons and a few skybridges, in front of the far ring. The Architect's wall is a Blender armoured slab with ribs, rivets, a lit seam and a lit spine. The Fortress block is a chrome brick with a lit slot and glowing end caps. Both glow in their colour, dimmer as a wall cracks and brighter when hit, and both reflect in the floor.
- **On its own:** kept the near city low so it never climbs behind the score. Fixed the panorama facing the wrong way (the denser side now faces down the field). Added a dim violet key light and a cyan fill so the chrome kerbs, posts and armour read.

## Paddle Punk 3D: first art pass (Dec 17, PR 2)

- **Dave:** asked to merge PR 1 and start an art pass. He also heard the wheel ticking after the match had started in the first clip.
- **Claude:** that sound was Claude's own mistake when editing the video (the sound track started 6.7 s early), not a game bug, so the clip was re-cut. The art pass followed Dave's Blender rule: tools/blender/arena3d_art.py renders a dusk panorama (stars, a magenta horizon glow and a ring of neon towers fading into haze) and models the chrome kerbs, rail tubes and end posts as glTF. Paddles and the ball stay code-drawn: paddles now have a dark chrome housing with a neon lip and a lit foot strip, and the ball has a soft halo that grows with speed. The floor is slightly see-through over mirrored copies of everything on it, so paddles, balls and rails reflect. The title has a magenta "3D" tag.
- **On its own:** the old code-built towers were replaced by the panorama, and the far floor now fades into the panorama's horizon colour.

## Paddle Punk 3D: the cover's camera angle (Dec 17, new repo, PR 1)

- **Dave:** started a new repo, paddle-punk-3d, to import the base game and play it from the same angle as the itch.io cover (behind and above your paddle, looking down a neon arena). The original repo stays as it is.
- **Claude:** imported the whole base game with its git history (2.0.13) and kept every rule, opponent and system the same. Only the presentation changed: the field is drawn as before but laid on a 3D floor, paddles, Architect walls and Fortress blocks stand up as glowing slabs whose tops show the old drawing (so marks and flashes carry over), balls are glowing spheres, and around it are the cover's grid floor, neon rails, end posts, distant towers and dusk sky, with bloom. The camera matches the cover's (2.7 m up, 7.6 m back, the field shortened in depth by the same 0.72 so the far paddle reads).
- **Claude:** steering now goes left and right on screen (A/D, the arrows, the stick's x and the d-pad; W/S and up/down still work). The mouse steers by its left / right position. No gameplay rule changed.
- **On its own:** renamed the project to "Paddle Punk 3D" (so its save file is separate from the 2D game's), set the version to 3.0.0-dev, made the floor grid brighter so it reads like the cover, moved screen shake to the camera, added scripts/shot_3d.gd for screenshots and docs/3D.md.
- **Dave:** will make a dedicated itch page for the 3D game and added the BUTLER_API_KEY secret; asked Claude to finish what was missing before an art pass.
- **Claude:** the ball's streak now flies with it in 3D (a camera-facing ribbon; the floor keeps a faint copy like a reflection). Menus drop the painted backdrop: the live 3D arena with the demo rally shows through a lighter dim, and the camera drifts slowly around it on menus, gliding back behind your paddle when a match starts. The itch workflow takes the page in its Run box (or an ITCH_TARGET variable) and refuses the 2D game's page, as does scripts/playtest_build.sh. Export names are now "Paddle Punk 3D".

## 2.0.13: crispness pass (Dec 16)

- **Dave:** "what else can we do to make it look more crisp", then "do all of them" to Claude's list of five.
- **Claude:** turned on 2D MSAA (4x), re-rendered all the Blender art at 3x with mipmaps and a Linear Mipmap filter, switched the floors and menu backdrop from JPEG to lossless WebP, made Neon Sans an MSDF font, and tightened the glow behind paddles. Before / after at 1920x1080: `docs/ui-art/crisp-before-after.png`.
- **Claude:** kept the 9-slice menu frames at their old scale (their pixel size sets their on-screen size). Flagged the cost: the art grew from 3.7 MB to 18 MB, so the web build downloads more.

## 2.0.12: the final art and sound, Art lab removed (Dec 16)

- **Dave:** sent a screenshot of the Art lab set the way he wants it: "that the setting I want for the game, you can get rid of the art lab and implement this".
- **Claude:** fixed those choices in `main.gd` (Circuit Neon game sounds, Neon Arcade Synth menu sounds, Janevo music, Blender art for everything including your paddle and ball), removed the Art lab screen from Settings, and deleted the pack files nothing plays any more. The Retrowave Arcade music PR (#35) was closed unmerged, since Janevo is the music.

## 2.0.11: three sound packs (Dec 16)

- **Dave:** put three packs in Downloads (Circuit Neon Audio Pack, JDSherbert Sci-Fi UI SFX Pack FULL, Neon Arcade Synth SFX) and said "add all of them to the game".
- **Claude:** added **Neon Arcade Synth** as a game-sound and menu-sound choice in the Art lab, moved the menu pack to JDSherbert's FULL version (adds menu open / close sounds), and brought in Circuit Neon's three unused loops: shop_glow plays in the skill tree, victory_loop and game_over on the results screen. Loudness matched to the sounds already in the game.
- **Claude:** used the packs' new kinds of sound on moments that had none: the wheel ticks as cards pass and lands with a sound, a boss gets an entrance and a defeat sound, and long rallies get a rising sound every 5 hits. Every pack has these, the built-in synth too, so nothing goes quiet when you switch.
- **On its own:** kept the defaults as they were (Synth sounds, menu sounds off, original music); only the files the game uses are in `assets/`. Checked every pack loads its files and the loop, daily and serve tests still pass. Not listened to: pick favourites in the Art lab.

## 2.0.10: WASD moves around the menus (Dec 16)

- **Dave:** "a and d ain't program": A and D should work as left and right in the menus.
- **Claude:** added W, A, S and D to Godot's ui_up / ui_left / ui_down / ui_right in `main.gd _add_active_input` (by physical key), so WASD does everything the arrow keys do in menus: moving focus, sliders, the heat picker and versus setup. The game has no text fields, so no letters are lost. Matches still read W/S directly for the paddle.

## 2.0.9: Blender paddles on the wheel, map and Compendium (Dec 16)

- **Dave:** "continue the art update with Blender. The preview on the spinning wheel are still in the old art."
- **Claude:** the wheel's live opponent previews (`map_icon.gd`) now draw the same Blender paddles as a match (`match_art.gd`): chrome, the lit tube in the opponent's colour, its mark, the animated Pendulum, Tide and Vortex, boss spikes and Elite orange. They still move the way the opponent moves (Twins in their zones, Hydra pieces, Blinker hops, Phantom fades). No new renders: it reuses the 2.0.7 paddle art.
- **On its own:** did the same for the Compendium's opponent and boss swatches, which were the last old paddles on screen. Both follow the Art lab's "Opponents" row, so Classic brings back the flat look everywhere at once. Added `scripts/shot_wheel.gd` for before / after screenshots (`docs/ui-art/wheel-previews-before-after.png`).

## 2.0.8: Blender art for the menus and HUD (Dec 16, PR 30)

- **Dave:** "do the entire game … UI everything", "merge and push". This thread took the menus and HUD; the match art (2.0.7) and store art were other threads.
- **Claude:** scripted `tools/blender/ui_art.py` to render chamfered chrome button and card frames with a neon tube round the edge (normal, lit and pressed), a title marquee with both paddles and the ball, a menu backdrop (a tiled floor running to a neon ring on the horizon, between cyan and magenta light rails), chrome corner brackets for every menu screen, chrome sliders, a rule under screen titles and dark glass plates behind the HUD text. The frames are rendered white and tinted in game, so every button keeps its colour. Text stays code-drawn so it's crisp. All from primitives and procedural shaders, no outside or AI-made art.
- **Claude:** kept the Neon Sans titles and every layout as they were; the pause menu keeps the match visible behind it (frame only, no backdrop).
- **On its own:** added an Art lab switch "Menus and HUD" (Chrome and neon by default, Classic flat brings back the old look, and the Art lab redraws at once to compare), a screenshot script for all 13 menu screens (`scripts/shot_ui.gd`), and kept the backdrop dim so the attract rally and the text still read.

## Decision ledger

Every sourced decision in one place, oldest first. **From** is who proposed it; **Outcome** is where it stands today.

| Date | Decision | From | Outcome |
| --- | --- | --- | --- |
| Nov 19 | Rename "Rogue Pong" to Paddle Punk (Pong is a trademark) | Unsourced | Built |
| Nov 23 | Playtest changes: Curveball spin, Split Shot as an Active, caps on Heavy Hit and Quick Feet | Dave | Built |
| Nov 25 | 8-floor runs, Shop-or-Elite fork, mid-run save | Unsourced | Replaced later |
| Nov 25 | Finished game shows names only, no descriptions | Unsourced | Replaced later |
| Nov 25 | Friends-only itch page, feedback on Discord or a form | Claude | Replaced later |
| Nov 30 | Economy rework, 15 more upgrades, meta shop | Unsourced | Built |
| Dec 1 | Versus built before Steam, 20 draft achievements | Claude | Built |
| Dec 1 | Unlocks and prices the doc left open | Claude | Built |
| Dec 1 | Steam waits for the February Steam event | Dave | Still open |
| Dec 1 | Smooth motion, mouse and touch, fonts, Sprint | Claude | Built |
| Dec 1 | One-line descriptions on upgrade cards | Claude | Dropped |
| Dec 1 | Daily run (first offer) | Claude | Dropped |
| Dec 3 | Public, web-only itch page | Dave | Built |
| Dec 3 | Taglines on the cover image | Claude | Dropped |
| Dec 3 | Hidden info by default, first-match hint, Sprint for newcomers | Claude | Built |
| Dec 3 | The repo is the only link between Dave's two computers | Dave | Standing rule |
| Dec 3 | Upload to itch from GitHub Actions | Claude | Built |
| Dec 3 | Upgrade descriptions on the 1.0 checklist | Claude | Dropped |
| Dec 3 | Feedback form on the itch page | Claude | Dropped |
| Dec 3 | Balance pass now (Dave), with no number changes (Claude) | Both | Built |
| Dec 3 | Opponent marks, screen wipes, results screen, Active lesson | Claude | Built |
| Dec 3 | The Fortress off the floor 1 boss pool | Both | Built |
| Dec 3 | Key rebinding and a smaller web build | Claude | Dropped |
| Dec 3 | Example combo Curveball + Split Shot | Claude | Dropped |
| Dec 3 | Combos need both halves maxed; Dave approves each one | Dave | Standing rule |
| Dec 3 | 12 upgrade combos | Claude | Built |
| Dec 4 | One-life arcade loops with a score chase | Dave | Built |
| Dec 4 | Heat counts loops in one life, not a lifetime total | Claude | Built |
| Dec 4 | Score formula and 9 unlock moves | Claude | Built |
| Dec 4 | Loop length, build carry-over and score values | Dave | Still open |
| Dec 9 | Loop twists, map events, daily run, compendium | Claude | Built |
| Dec 9 | Daily run settings, chosen without sign-off | Claude | Built |
| Dec 9 | Slot Machine odds start at 75% and fall | Dave | Built |
| Dec 10 | Map polish (1.3.1) | Dave | Built |
| Dec 10 | Design doc refresh | Claude | Dropped |
| Dec 11 | Incremental pivot: wheel, 3 floors, no map, shop or pickups | Dave | Built |
| Dec 11 | Sparks as the only currency | Claude | Dropped |
| Dec 11 | Two currencies: coins for normal upgrades, boss-only Sparks | Dave | Built |
| Dec 11 | One skill tree from Long Paddle, hidden nodes, combos as nodes | Dave | Built |
| Dec 11 | Restart or Menu after a game; Skill tree button | Dave | Built |
| Dec 11 | Sprint removed | Claude | Built |
| Dec 11 | 6 Spark gates | Claude | Built |
| Dec 11 | Short, precise upgrade descriptions | Dave | Built |
| Dec 11 | Asset rules: commercial use, no AI-made assets, no pixel art | Claude | Standing rule |
| Dec 11 | Art lab switches instead of hard swaps | Claude | Built |
| Dec 11 | Keep the original procedural music | Dave | Built |
| Dec 11 | Arcade Cabinet rally ends on a miss | Dave | Built |
| Dec 12 | Split basics into two nodes; Overdrive gate removed | Dave | Built |
| Dec 13 | Gamepad A and B in menus, L2/R2 tree zoom | Dave | Built |
| Dec 14 | New itch page kit, media and AI disclosure | Both | Built |
| Dec 14 | itch banner and background | Dave asked, Claude drew | Built |
| Dec 14 | Devlog kept up to date as work happens | Dave | Ongoing |
| Dec 14 | The Juggler's extra ball served at the first ball's landing spot, a beat later | Dave asked, Claude designed | Built |
| Dec 14 | Ball twice as fast, cap doubled too (2.0.3) | Dave asked, Claude measured | Replaced later |
| Dec 14 | Ball +50% instead (serve 630, cap 1,425; 2.0.4) | Dave | Built |
| Dec 14 | Opponents play two heats higher (2.0.5) | Dave asked, Claude proposed | Built |
| Dec 16 | Art direction: Blender for backgrounds, menu and store art; paddles and ball stay code-drawn | Dave asked, Claude tested and recommended | Approved |
| Dec 16 | Blender arena floor in the game, with an Art lab switch (2.0.6) | Dave | Built |
| Dec 16 | Blender-rendered itch art and Steam capsule set | Dave asked, Claude designed | Built, waiting on Dave's review |
| Dec 16 | Blender art for everything in a match (floors, rails, opponent paddles, blocks, effects); Blender paddle and ball as an option | Dave | Built |

## What's next

The biggest gap is playtesting: 2.0 has had one first play by Dave and 1.1 to 1.3 none at all, so the open numbers are still guesses.

- **Still open from Dave's playtests:** skill tree prices and coin and Spark payouts (aimed at 40–50 games to fill the tree), the wheel's timing, and whether a 12-match loop feels right with no pickups.
- **Still open from 1.x:** whether first-to-3 with one life is too hard, which numbers stay visible in the finished game, and whether the AI needs a cap at high heat.
- **Art pass:** more packs from Dave's test list are still to come into the Art lab before he picks the final mix.
- **Steam:** waiting for the February Steam event; the itch page is the testing phase, and itch comments are the only feedback channel.

## Sources

- This project's threads and chat, Nov 30 to Dec 14, 2026.
- The repo's [pull requests](https://github.com/DaffydJones/Paddle-Punk/pulls?q=is%3Apr) 2–21, git history and `DESIGN.md` decision log.
- Proposal docs: [one-life arcade loops](https://claude.ai/artifact/6hi9nv4UHGfzp45ctmpy18), [upgrade combos](https://claude.ai/artifact/7GeEDkqPTkGA5SDGBL36Nq), [what to build next](https://claude.ai/artifact/Y5EchAy3sLtAm3qss8fheu), [loop twists and map events](https://claude.ai/artifact/Gk2sEE2mHUzsBcKyJMc67N), [incremental redesign](https://claude.ai/artifact/Y7AvxwFGtASbdPsExuXnJz).
- The chats from before Nov 30 weren't available, so that era relies on the design doc alone.
