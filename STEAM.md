# Steam setup

What's in the repo, and what only Dave can do. The game runs the same with or without any of this: Steam features switch on only when GodotSteam is installed and the game starts through Steam.

## In the repo

- **`steam.gd`**: starts Steam through GodotSteam if it's there (not in web or itch.io playtest builds), runs its callbacks, unlocks achievements, and on startup catches up on progress already in the save file (heats won, bosses beaten, paddles).
- **`achievements.gd`**: the achievement list (API names plus suggested display names and descriptions). **A first draft to confirm**, 20 in all:
  - Win a run; win at heat 1, 2, 3, 4 and 5.
  - Beat each of the 12 bosses.
  - Unlock every starting paddle.
  - Finish a versus match.
- **Hooks in `main.gd`**: bosses on a match win, run wins and heats in `_finish_run`, paddles after unlocks, versus at the end of a versus match. God Mode never unlocks achievements.
- **Release builds**: export presets "Windows Desktop (Steam)" and "Linux (Steam)" (no `playtest` feature tag, so design info is always hidden; see DESIGN.md "Information shown"), and `scripts/steam_build.sh` to export both into `build/steam/`.
- **`steam/app_id`** in `project.godot` (0 for now). `steam_appid.txt` is git-ignored for local testing.

## Steps that need Dave

1. **Steamworks account**: sign up as a Steamworks partner and pay the $100 app fee. Steam gives the game an **App ID** and depot IDs.
2. **App ID**: set `steam/app_id` in `project.godot` (Project Settings > Steam > App Id) for testing from the editor, or put the number in a `steam_appid.txt` next to an exported build. Builds launched from the Steam client get it from Steam.
3. **GodotSteam**: install the GodotSteam GDExtension build that matches the Godot version (the Asset Library has "GodotSteam GDExtension 4.x", or download it from the GodotSteam releases on GitHub) so that `addons/godotsteam/` exists. Commit it or keep it local; the game works either way.
4. **Achievements**: confirm or change the list in `achievements.gd`, then create each one on the Steamworks site (App Admin > Stats & Achievements) with the **same API name**, plus icons, and publish the changes.
5. **Builds**: install Godot's export templates, run `scripts/steam_build.sh`, then upload `build/steam/windows` and `build/steam/linux` with SteamPipe (`steamcmd` and an app build script naming the depots). The upload script can be added here once the App ID and depot IDs exist.
6. **Store page**: capsule art, screenshots, trailer, description, tags and price on the Steamworks site.

## Testing without Steam

Everything is a no-op when the `Steam` singleton doesn't exist, so the editor, the web build, the itch.io playtest builds and the headless tests are unaffected. With GodotSteam installed and the Steam client running, launch from the editor with the App ID set: achievements unlock against the real app (they can be reset from the Steamworks site, or with `Steam.resetAllStats(true)`).
