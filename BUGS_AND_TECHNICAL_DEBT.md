# Bugs and Technical Debt

Severity: **High** means it can lose user data or invalidates verification. **Medium** means a gameplay-visible defect or exploit. **Low** means cosmetic or minor.

"Reproduced" means I triggered it at runtime this session on the temporary copy (probe script `audit_probe.gd` or suite reruns). "Code review" means it was found by reading the code and not run.

## Bugs

| ID | Sev | Status | Description | Evidence |
| --- | --- | --- | --- | --- |
| B-01 | High | Reproduced | **The `verify_living` suite is flaky.** It failed 4 of 5 runs on "playable sprite uses selected outfit material". The player sets its material inside `_physics_process`, and the test checks right after `await physics_frame`, which resumes before node physics runs that tick. So `docs/VERIFICATION_V6.txt`'s "0 failures" is not reproducible. The check is also weak: every outfit, including "original", yields a `ShaderMaterial`. | `logs/living_reruns.txt`: runs 1, 2, 3, 5 fail; run 4 passes |
| B-02 | High | Code review | **Running the suites against real user data is destructive.** Every suite calls `save_game()` on the real `user://wallstreet_living_save.json`. `verify_living` also writes a fake save to the real v5 folder (`…/Wallstreet Life - Realistic v5/wallstreet_realistic_save.json`) and **deletes the current v6 save** with `DirAccess.remove_absolute`. The code comment says it uses an "isolated user-data directory"; it does not. Today no v6 or v5 save exists on this machine, so nothing was lost. | `verify_living.gd` final block; `game_state.gd::previous_save_path` |
| B-03 | Medium | Reproduced | **The semester summary is overwritten.** `semester_finished` fires inside `advance_time()`. Screens that call `advance_time()` and then redraw themselves (residence sleep, lessons, gym, cafe, trader challenge, chess reward) replace the summary immediately. `pending_summary` is stored but never shown again. | Probe P1: semester 1→2, the visible screen is "STUDENT RESIDENCE" |
| B-04 | Medium | Reproduced | **Network farming.** The chat reward is keyed `chat_<npc id>` per day, so each of the 35 NPCs pays +2 Network daily. | Probe P2: Network 5→31 from 13 chats in one day |
| B-05 | Medium | Reproduced | **Malformed save data crashes town building.** `load_game` accepts `progress` without validation. A `town_decor` entry without `tile` raises `SCRIPT ERROR: Invalid access to property or key 'tile'` in `town_scene.configure` and aborts the town setup. | Probe P8 log |
| B-06 | Medium | Reproduced | Cash goes negative from daily living costs with no warning or consequence. Debt never changes. | Probe P3 (−$30), P4 (debt 1200 after 30 days) |
| B-07 | Low | Reproduced | The trade message always says "1 share" whatever the quantity. `cost_basis` is saved and loaded but never updated. | Probe P5 |
| B-08 | Low | Reproduced | Q and J open Goals or Journal over any open modal (including chess mid-game and the semester summary). `_unhandled_key_input` checks `modal_open` for B and M only. | Probe P7 |
| B-09 | Low | Code review | Dead migration: `load_game` returns false unless the version is 8 or 9, so the version-1 and version-≤2 migration blocks can never run. | `game_state.gd::load_game` |
| B-10 | Low | Shot | Map labels are truncated ("Moonbea", "Residen", "Trading fir"). When there is no return stack, the map dot uses interior coordinates on the city map. | Shot 08 |
| B-11 | Low | Code review | The campus info screen says teaching runs 08:00–19:00, but only the two `lesson` markers have hours. Library, lab, research, work and NPC lessons are available 24h. | `places.json` hours: 90 of 92 are 0–24 |
| B-12 | Low | Shot | The Moonbean wall menu lists 3 items. The actual menu has 5. | Shot 04; `room_details.gd` vs `life_ui.gd::show_cafe_menu` |
| B-13 | Low | Code review | GPA is computed from cumulative lifetime Knowledge and Network, so it drifts up with no coursework. Any Knowledge of 18 or more gives a 4.0 term. | `_finish_semester` |
| B-14 | Low | Code review | Test harness weakness: the suites only `quit(1)` on assertion failures. A script error inside the `test()` coroutine stops it before `quit()`, which can hang the run, and Godot still exits 0 in the probe case. | Probe P8 exit 0 despite SCRIPT ERROR |

## Technical debt

### Architecture
- **TD-01 God-object state.** `GameState` (269 lines) holds identity, time, semester, career, economy, market, settings, save/load, goals and RNG. All systems write its fields directly. `changed` is emitted every frame and has no listeners.
- **TD-02 Hard-coded action dispatcher.** `world.gd::_interact` is a 100-line `match` with inline stat effects. 17 of its branches (`study`, `rest`, `coffee`, `class`, `tech_job`, `research`, `chess`, `coffee_chat`, `groceries`, `poker`, `chess_game`, `market_game`, `office_work`, `shift`, `fitness`, `neighbor`, `librarian`) are referenced by no place in `places.json`.
- **TD-03 UI inheritance chain.** Four classes (`game_ui` → `life_ui` → `minigames_ui` → `town_ui`) form one 825-line CanvasLayer. All screens share one modal, built in code, with no scenes or Theme resource. `game_ui.gd` still contains superseded poker, chess and market screens (`_deal_poker`, `_chess_answer`, `_market_answer`) that `minigames_ui` overrides.
- **TD-04 Bidirectional coupling.** UI calls world private methods (`world.call("_shift")`) and reads the result from `world.notice.text`. Children use `get_parent()`. Calls go through string-based `call()`/`get()`/`set()`, so the parser can't type-check them.
- **TD-05 Duplicate data loading.** `layouts.json` (49 KB) is parsed separately in `world.gd`, `city_geometry.gd`, `city_visuals.gd`, `town_scene.gd` and on every `load_game`. `places.json` is parsed twice. `towns.json` is parsed every time the map opens.
- **TD-06 Rules not data-driven.** Prices, rewards, thresholds, career stages, curriculum and dialogue live in GDScript literals. Only geometry and actors are data.

### Unused code
- `scripts/city_car.gd` (21 lines), `scripts/pedestrian.gd` (22) and `scripts/game_clock.gd` (3) are not used by gameplay. `GameClock` is a node in `world.tscn` that nothing calls. The first two refer to the old "maple"/"wall" districts.

### Performance (fine at current scale; matters for expansion)
- The HUD string and `_nearest_place()` (92 places, NPCs and props) are recomputed twice per frame.
- `city_visuals`, every `town_building` (30), `town_prop` and car call `queue_redraw()` every frame.
- `town_scene.configure` decompresses and resizes the terrain atlas and rebuilds a 6,912-cell TileMap on every city entry. `verify.gd` takes about 20 s, mostly in town rebuilds.
- `floor_navigation.build` does an O(cells × obstacles) solidity pass on every location change.

### Code style
- Dense one-line code with `;` chains and lines up to 921 characters. Mixed tab/space style. Little static typing on `call()` boundaries.
- `.editorconfig` only sets the charset.

### Content
- 13 placeholder NPC names. Duplicate campus NPC names. Two base character models.
- No audio. No UI theme. A single shared residence interior for 4 city houses and both campus dorms. A single shared library interior for 4 entrances.

### Process
- No Git repository. No CI. No single test runner. The tests depend on the real user-data folder (B-02).
- `docs/VERIFICATION_V6.txt` claims results that I could not fully reproduce (B-01).

## Risks for expansion

1. Adding systems to `GameState` and the `_interact` match will grow both god objects, increase coupling, and make saves fragile.
2. Every new save field needs migration code, and the existing migration path is dead (B-09). A versioned, per-module save schema is needed before economy and property data are added.
3. Without Git and isolated tests, a regression or a test run can destroy work or saves.
4. Real-time, single-modal UI will not scale to banking, property and job screens without a screen stack.
