# Test Baseline

## Environment

- Godot `4.7.2.stable.official.ed1daf0bf`, console binary at `C:\Users\olaju\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`
- Windows, Intel UHD Graphics 620, OpenGL 3.3 (Compatibility)
- All runs used a **copy** at `%TEMP%\wl_audit\project`, with `APPDATA` redirected to `%TEMP%\wl_audit\appdata*`. The real project, its `.godot` cache, and the real `%APPDATA%\Godot\app_userdata\…` folders were not touched.
- Command per suite: `godot --headless --path <copy> --script res://<suite>.gd`
- Before running, I checked the real user data: `Wallstreet Life - Living City v6` contains only logs and caches (no save or settings). No `Wallstreet Life - Realistic v5` folder exists.

## Results (first full run)

| Suite | Exit | Time | Assertions passed | Result |
| --- | ---: | ---: | ---: | --- |
| `--import` | 0 | | | OK, no errors |
| `verify.gd` (spawns, reachability, travel, save/load, menus, textures) | 0 | 20 s | silent-pass style; 21 `CHECKED` lines | 0 failures |
| `verify_appearance.gd` | 0 | 1 s | 32 | 0 failures |
| `verify_gameplay.gd` | 0 | 3 s | 34 | 0 failures |
| `verify_living.gd` | **1** | 2 s | 27 of 28 | **1 failure**: "playable sprite uses selected outfit material" |
| `verify_movement.gd` | 0 | 1 s | 12 | 0 failures |
| `verify_town.gd` | 0 | 5 s | 39 | 0 failures |
| Main scene headless, 600 frames | 0 | | | No errors or warnings |

## Stability reruns

| Suite | Runs | Passed |
| --- | ---: | ---: |
| `verify_living.gd` | 5 | 1 of 5 (runs 1, 2, 3, 5 fail the same check) |
| `verify_appearance.gd` | 2 | 2 of 2 |
| `verify_gameplay.gd` | 2 | 2 of 2 |
| `verify_movement.gd` | 2 | 2 of 2 |
| `verify_town.gd` | 2 | 2 of 2 |

**Baseline: 5 of 6 suites are stable green. `verify_living` is flaky because of a test timing bug (B-01), not a gameplay defect.** The screenshots show the outfit material does apply in play.

## Visual check (windowed, capture script on the copy)

10 screenshots at 1262×673: start screen, apartment, city at noon, city at 22:00, Moonbean, Northbridge, Investment Bank, goals, map, chess. All rendered without errors. Observations: night tint works, the illustrated rooms are detailed, the procedural "room" interiors (e.g. Moonbean) are sparse, and the map labels are truncated.

## Runtime probes (`audit_probe.gd`, temp copy only)

| Probe | Observed |
| --- | --- |
| P1 semester ends during residence sleep | Summary replaced by the Residence screen (B-03) |
| P2 13 NPC chats in one day | Network 5 → 31 (B-04) |
| P3 5 days from $0 | Cash −$30 (B-06) |
| P4 30 idle days | Debt unchanged; semester 4; GPA 1.954 |
| P5 buy 3 shares | Message says "Bought 1 share"; `cost_basis` 0.0 (B-07) |
| P6 graduation → internship → career review | Intern, then Analyst; Associate correctly blocked by Network 20 < 25 |
| P7 Q during chess | Goals screen replaces chess (B-08) |
| P8 load save with malformed `town_decor` | SCRIPT ERROR in `town_scene.gd:66`; process still exits 0 (B-05, B-14) |

## Coverage gaps (no automated test)

Career ladder (`_career_check`, `_internship`), `trade()` buy/sell rules, semester and GPA rollover, living-cost deduction, apartment sleep/cook/shower effects, bench/fountain effects, journal, map contents, Esc/Q/J/M key handling, opening hours, save-file corruption handling, performance budgets.

## Requirements for future tests

1. Tests must never touch real user data. Either run them through a runner script that sets `APPDATA` to a temp folder, or make `GameState` take a save directory override (e.g. a `--save-dir` user arg) that tests always pass.
2. Provide a single runner (`run_tests.ps1`) that runs every suite, fails on any non-zero exit **or** any `SCRIPT ERROR` in the output, and enforces a timeout.
3. Fix B-01 by awaiting two physics frames, or by applying the material when the outfit changes, and assert on the specific outfit.
4. Every new system phase adds a dedicated `verify_<system>.gd` with logic-level tests and at least one end-to-end interaction test, and extends save/load round-trip checks.
5. The suites must be green 3 runs in a row before a phase is accepted.
