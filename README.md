# CLASH

A tactical 1v1 turn-based card fighter built in **Godot 4.7** (GDScript 2.0), featuring simultaneous clash resolution, Momentum lane control, Stamina management, and multiple single-player and local/online multiplayer modes.

## Game Modes
- **The Circuit (Roguelike Run):** Draft upgrades, equipment, sponsors, and events across a 3-tier bracket to become Circuit Champion.
- **Quick Match & Local 2P:** Instant 1P vs AI (with selectable AI personalities including *Adaptive Nemesis*) or 2P couch versus.
- **Arcade Ladder, Gauntlet, Boss Rush & Cup Tournament:** Curated challenges, endless survival, multi-boss gauntlets, and 8-fighter brackets.
- **Sealed Draft Showdown:** 1P 5-bout mini-gauntlet and 2P alternating couch draft.
- **Daily Challenge, Dojo Trials & Training Lab:** Seeded daily runs, tactical puzzles, and custom sandbox testing.
- **Custom Fighter Builder & Online Multiplayer (Beta):** Build/share custom fighters (`CLASH1:...`), watch Fight Tapes (`TAPE1:...`), or battle online via WebSocket.

## Controls
- **Mouse / Touch:** Select cards, navigate menus, inspect fighters
- **Keys `1`–`8`:** Quick-select hand cards in combat
- **`Tab` / `I`:** Toggle Fighter Inspect panel
- **`Space` / `Enter`:** Confirm selection · **`Esc`:** Pause / Back
- **Hub Navigation:** `A` / `D` or Left / Right Arrows · `1`–`5` Profile Tabs

## Running & Testing (Headless CLI)
```powershell
# Automated Combat & Meta Regression Suite
godot --headless --path . Scenes/Tests/CombatRegressionSuite.tscn -- --quit-after-tests

# Scene Smoke & 1026x491 Layout-Bounds Suite
godot --headless --path . Scenes/Tests/SceneSmokeSuite.tscn -- --quit-after-tests
```

## Exporting
Presets are configured in `export_presets.cfg`:
- **Web:** `godot --headless --path . --export-release "Web" "../Web Export/index.html"`
- **Windows Desktop:** `godot --headless --path . --export-release "Windows Desktop" "../Windows Export/CLASH.exe"`
- **Linux Dedicated Server:** `godot --headless --path . --export-release "Linux" "../GodotServer/godot_server.x86_64"` (run with `--headless --server`)

## Credits & Third-Party Licenses
- **Engine:** Godot Engine 4.7 (MIT License — https://godotengine.org)
- **Music & Audio Integration:** Ovani Audio HipHop Vol. 3 & OvaniPlugin
