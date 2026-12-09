# Godot Project Audit — Wallstreet Life (Living City v6)

Audit date: this session. Phase 0, read-only. No existing project file was modified. The only additions to the project folder are the five audit reports. All test and probe runs were done on a disposable copy in `%TEMP%\wl_audit\project` with an isolated `APPDATA`, so no real save, settings file or `.godot` cache was touched.

## 1. Version control status

- `git status` in the project folder returns `fatal: not a git repository`. **The project has no Git history.** No history was created or inferred.
- `.gitignore` (ignores `.godot/`, `/android/`) and `.gitattributes` (`* text=auto eol=lf`) exist, so the folder was prepared for Git but never initialised.
- `README.md` says the project was delivered as a ZIP. `docs/FILE_HASHES.json` holds per-file hashes from that delivery.

## 2. Engine and configuration

| Item | Value | Evidence |
| --- | --- | --- |
| Engine | Godot 4.7.2 stable (`ed1daf0bf`) | `config/features=("4.7","GL Compatibility")`; local binary `Godot_v4.7.2-stable_win64_console.exe --version` → `4.7.2.stable.official.ed1daf0bf` |
| Renderer | GL Compatibility (desktop and mobile) | `project.godot [rendering]` |
| Main scene | `res://scenes/world/world.tscn` | `run/main_scene` |
| Autoloads | `GameState` → `res://scripts/game_state.gd` (the only one) | `[autoload]` |
| Window | 1280×720, mode 3 (fullscreen), stretch `canvas_items`/`expand` | `[display]` |
| Input actions | move_left/right/up/down (WASD + arrows), interact (E), save_game (F5), load_game (F9) | `[input]` |
| Hard-coded keys | B (decorate), Esc (pause), Q (goals), J (journal), M (map) | `world.gd::_unhandled_key_input`, not input actions |
| Plugins / GDExtensions / C# | None | No `addons/`, no `.csproj`, no `.gdextension` |
| Export presets | None | No `export_presets.cfg` |
| Audio | **None.** No audio files and no `AudioStreamPlayer` anywhere | File inventory; grep |

The local machine has a Godot 4.7.2 binary at `C:\Users\olaju\Downloads\Godot_v4.7.2-stable_win64.exe\` (that name is a folder containing the executables).

## 3. Structure

```
project.godot, icon.svg
verify*.gd (6)            headless regression suites (extends SceneTree)
scenes/world/             world.tscn + world.gd   (main scene and gameplay controller)
scenes/player/            player.tscn + player.gd
scripts/ (23 .gd, 1 .gdshader)  state, UI, town, navigation, minigames, rendering helpers
data/                     actors.json, layouts.json, places.json, towns.json
art/                      11 .webp atlases + 5 frame-index JSON files
docs/                     design notes, art prompts, previous verification log, hashes
.godot/                   import cache (generated, ignored)
```

Only two `.tscn` scenes exist. Every other node (UI, town, buildings, NPCs, props, cars, colliders) is built in code at runtime.

## 4. Accurate size

Counted with PowerShell `Get-Content` line counts. Excludes `.godot/`, `.import` and `.uid` files, art binaries and docs.

| Category | Files | Physical lines | Non-blank lines | Bytes |
| --- | ---: | ---: | ---: | ---: |
| Runtime GDScript (`scenes/` + `scripts/`) | 25 | 2,535 | 2,462 | ~129 KB |
| of which unused (`city_car.gd`, `pedestrian.gd`, `game_clock.gd`) | 3 | 46 | 42 | |
| Shader (`outfit.gdshader`) | 1 | 17 | 17 | |
| Test GDScript (`verify*.gd`) | 6 | 641 | 637 | ~35 KB |
| Scenes (`.tscn`) | 2 | 82 | 68 | |
| Content data (`data/*.json`, pretty-printed) | 4 | 6,594 | 6,594 | ~107 KB |
| **Hand-written code total (GDScript + shader + tests)** | **32** | **3,193** | **3,116** | |

Art: 11 `.webp` atlases, 7.29 MB total. Docs: 7 files.

Many lines are very dense: several exceed 700 characters (`game_state.gd` 788, `life_ui.gd` 802, `town_ui.gd` 921), with multiple statements joined by `;`. Measured in bytes, the code is about 30–40% larger than the line count suggests.

Largest files: `world.gd` 437, `game_ui.gd` 341, `game_state.gd` 269, `minigames_ui.gd` 212, `life_ui.gd` 178, `chess_rules.gd` 173, `town_scene.gd` 158.

## 5. Architecture

### Runtime composition (built in `world.gd::_ready`)

```
World (Node2D, world.gd)                — input, interactions, travel, HUD, camera, lighting
├─ CanvasModulate                       — outdoor day/night tint
├─ city_visuals.gd (Node2D)             — illustrated room background, doors, E markers
├─ city_geometry.gd (Node2D)            — StaticBody2D colliders from layouts.json
├─ room_visuals.gd (Node2D)             — procedural "room" interiors from objects-v6 atlas
├─ town_scene.gd (Node2D)               — TileMapLayer terrain, buildings, props, cars, decoration
├─ town_ui.gd (CanvasLayer)             — all menus (see inheritance chain below)
├─ Player (player.tscn)                 — CharacterBody2D + Camera2D
├─ GameClock (game_clock.gd)            — unused 3-line wrapper
├─ HUD (CanvasLayer)                    — two labels, rebuilt every frame
└─ npc_actor.gd × N (CharacterBody2D)   — spawned per location
floor_navigation.gd (RefCounted)        — AStarGrid2D per location (20 px cells)
GameState (autoload)                    — all persistent state, time, semester, market, save/load, goals
```

### UI inheritance chain

`town_ui.gd` → `minigames_ui.gd` → `life_ui.gd` → `game_ui.gd` → `CanvasLayer`

All screens (start, pause, settings, map, trading, cafe, gym, lessons, recruiter, work, residence, journal, chess, poker, arithmetic, trader challenge, building inspector, decoration palette, wardrobe, goals) share one modal card. Each screen rebuilds its controls with `_open()`, `_label()` and `_button()`. The chain is 825 lines spread over 4 classes, linked by `extends "res://..."`.

### Data model

- `layouts.json`: 21 environments (3 `town`, 7 procedural `room`, 11 illustrated rooms), with size, spawn, obstacles, doors, zoom, art region.
- `places.json`: 92 interaction points (32 `enter`, 20 `exit`, 40 activities). 90 of 92 are open 0–24h.
- `actors.json`: 35 NPCs with id, name, role, location, anchor, gender, outfit.
- `towns.json`: 3 outdoor maps (city 96×72 tiles with 18 buildings; two 48×38 campuses with 6 buildings each), with roads, paths and props.

### System dependency map

```
GameState ◄── everything (direct global field writes from world.gd, all UI files, town_scene, npc_actor, player)
world.gd ──► layouts/places/actors JSON, city_geometry, city_visuals, room_visuals, town_scene, floor_navigation, ui
ui (game_ui…town_ui) ──► world (calls world._shift, _internship, _career_check, _interact, walk_to_building, reads world.notice.text)
town_scene ──► towns.json, layouts.json, GameState.progress.town_decor, get_parent()._say / town_changed
npc_actor ──► floor_navigation, get_parent().layouts, get_parent().player
```

Coupling is high and runs both ways. World and UI call each other's private (`_`-prefixed) methods. Children reach into `get_parent()`. Every system mutates `GameState` fields directly, with no validation or events. `GameState.changed` is emitted on every time tick, but nothing connects to it.

## 6. How the audit was done

1. Read every runtime script, both scenes, all four data files (summarised with a script), `project.godot`, the README, CHANGELOG and docs.
2. Copied the project to `%TEMP%\wl_audit\project`, pointed `APPDATA` at a temp folder, ran `--headless --import`, then each of the 6 suites. Re-ran `verify_living` 5 times and the others twice.
3. Ran the main scene headless for 600 frames. Ran a windowed capture script on the copy and inspected 10 screenshots (start, apartment, city at noon and night, Moonbean, Northbridge, Investment Bank, goals, map, chess).
4. Ran an audit-only probe script on the copy to check suspected defects at runtime (results in `BUGS_AND_TECHNICAL_DEBT.md`).

Details: `TEST_BASELINE.md`.

## 7. Overall assessment

- The game is a small, coherent, working 2D prototype: 21 walkable environments, 35 wandering NPCs, a full set of minigames, daily goals, town decoration and a stable save format.
- The playable loop covers college life well. Career, economy and property are thin: a flat wage, display-only debt, one stock, no rent and no salary.
- The code works and has unusually good regression coverage for its size (about 190 assertions). It is also dense, globally coupled and data-light for game rules: actions and rewards are hard-coded in a 100-line `match` in `world.gd`.
- **Suitability for expansion: suitable, after a foundation phase.** It is small enough to restructure safely without a rewrite. Git, test isolation, the confirmed bug fixes, and splitting `GameState` and the world/UI action handling should all come before new systems are layered on. See `EXPANSION_ROADMAP.md`.
