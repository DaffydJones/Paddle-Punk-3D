# Paddle Punk 1.0 checklist

Dec 3, 2026 · drafted from the repo at 0.9.5-playtest1 and the Dec 1 polish ideas doc.

**What 1.0 means here:** the public itch.io web build stops being a playtest. A stranger can open the page, understand the game, finish a Sprint, and tell us what they thought, and the balance has been checked against real feedback. Steam is a separate milestone after 1.0 (see `STEAM.md`).

Effort is rough: S is under half a day, M is one to two days, L is three or more. Nothing here is built yet. Tick items off in this file as they land.

## 1. Must have for 1.0

These block calling it 1.0. Status as of Dec 3.

- [x] **Fix pause in the wait after a match** (Dec 3). The upgrade-pick and Second Wind waits can be paused and stop while paused.
- [x] **Solo play reads one gamepad** (Dec 3). A drifting second pad can't nudge the paddle.
- [x] **Reduce flashing option** (Dec 3). In Settings; the page text points to it.
- [x] **GIF and screenshots for the page** (Dec 3). In `docs/itch-page/`.
- [x] **Balance pass** (Dec 3). Bot sweep of all 52 opponents plus the economy math; no numbers changed. See `docs/BALANCE-1.0.md` for what to watch in feedback.
- [x] **Version 1.0.0** in `project.godot` (Dec 3). The web preset keeps the `playtest` tag, so "Copy run summary" stays for the feedback form.
- [ ] **itch page** (Dave, about 20 min). Text, media, settings and steps are in the "Paddle Punk itch page kit" doc in the Claude project (https://claude.ai/artifact/6kJX9VtJDPFpGCpasYHkjv). Claude can't edit itch pages.
- [ ] **Feedback form** (Dave, about 10 min). Turn on itch comments and make the Google Form from the same doc; its link goes in the page text.
- [ ] **Browser check on real machines** (Dave, about 10 min). Done in the cloud: the web build loads in about 8 s in Chromium, sound plays, and saves survive a reload. Not possible there: frame rate and crackle on real hardware, Firefox, Safari. Play one Sprint match in Firefox, Safari (or an iPhone/iPad) and the slowest laptop you can find, listening for crackle and watching for stutter.
- [ ] **Upload 1.0.0** with the "Upload web build to itch.io" workflow once this branch is merged, then set Release status to Released on itch.

## 2. Should have

Make a first visit feel finished. Do as many as time allows before 1.0.

- [ ] **Teach the Active when you first get one** (S). One prompt on the next serve plus a cooldown ring on the paddle.
- [ ] **First-floor map legend** (S). One line under the first Shop-or-Elite fork explaining Elite.
- [ ] **Screen transitions** (S). A short wipe or fade in the floor colour between map, shop, picker and match.
- [ ] **Boss intro card** (S). The boss's name slams in before the first serve.
- [ ] **Run-end results panel** (M). Result first, then each unlock, heat and Sparks on its own line, instead of one crowded label.
- [ ] **Smaller web build** (M). A custom export template without 3D and unused modules; the web build is about 39 MB today, and load time is where browser players drop off.
- [ ] **Shareable result line** (S). A one-line result players can copy and post (floor reached, what beat them, score).
- [ ] **Small random pitch on hit sounds** (S). Removes the machine-gun feel in long rallies.

## 3. After 1.0

Good ideas that don't block the release.

- Rebindable controls (move movement keys to input actions first), UI scale, assist game speed, colour-blind check.
- More juice: slow motion on deciding points, directional shake, paddle recoil, near-miss callout, rally counter, coins flying to the counter, card reveal, gamepad rumble, victory screen.
- Music that reacts to match point and boss phase 2; a distinct look per opponent; a drawn title logo.
- Compendium, local stats screen, screenshot key.
- Split `main.gd` (about 3,500 lines) when it's next touched.
- Steam release: account, App ID, GodotSteam, achievements, store page (`STEAM.md`).

**Decided Dec 3:** upgrade cards stay names-only in HIDDEN mode. Dave dropped the idea of showing their descriptions unless many players complain about exactly that.

Already done from the polish doc: smooth motion on high-refresh screens, mouse and touch, fonts, Sprint mode, first-match "one loss ends the run" hint, web audio fix.
