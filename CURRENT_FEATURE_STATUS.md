# Current Feature Status

Classification key:

- **Working and verified**: exercised by a suite I ran this session (named), and/or confirmed by a screenshot or probe.
- **Partially implemented**: exists and runs, but is shallow or missing obvious parts. Evidence given.
- **Present but broken**: exists and misbehaves. Reproduced this session.
- **Missing**: no code for it.
- **Untested**: code exists, but neither the suites nor my probes exercised it, so I make no claim that it works.

Suite names: `verify` (V), `verify_appearance` (A), `verify_gameplay` (G), `verify_living` (L), `verify_movement` (M), `verify_town` (T). "Probe" means `audit_probe.gd` on the temp copy. "Shot" means a rendered screenshot.

## Core and technical

| Feature | Status | Evidence |
| --- | --- | --- |
| Project opens and imports in Godot 4.7.2 | Working and verified | `--headless --import` exit 0, no errors |
| Main scene runs without script errors | Working and verified | 600 headless frames, exit 0, empty error log; windowed capture with 10 screens, exit 0 |
| Rendering (GL Compatibility, Intel UHD 620) | Working and verified | Shots 00–09 |
| Save / load, single slot (F5/F9, pause menu) | Working and verified | V "save/load stats, interior location, return stack"; G, T, L, A reload checks |
| Save validation (clamping of stats, position bounds) | Partially implemented | `load_game` clamps scalars, but `progress` and `navigation` are accepted unvalidated. Probe P8: a malformed `town_decor` entry raises a SCRIPT ERROR in `town_scene.configure` |
| v5 save fallback (read-only import) | Working and verified | L "v5 fallback import…", "import leaves the v5 save intact" |
| Legacy migrations for save versions 1–2 | Present but broken (dead) | `load_game` rejects any version other than 8 or 9 before the migration code runs, so it can never execute |
| Multiple save slots / autosave | Missing | One `SAVE_PATH`; no autosave timer |
| Settings (fullscreen, markers, zoom, walk speed) persist | Working and verified | M "settings marker toggle callback", "settings reload from file"; V "settings persisted" |
| Menus pause game time | Working and verified | V "… pauses time" for 8 screens; T "pause stops traffic" |
| Audio (music, SFX) | Missing | No audio assets or players |
| Controller / rebinding / accessibility options | Missing | Keyboard and mouse only; B/Q/J/M/Esc hard-coded |
| Export presets / build pipeline | Missing | No `export_presets.cfg` |

## Player, movement, exploration

| Feature | Status | Evidence |
| --- | --- | --- |
| Character creation (gender, name, jacket colour, college route) | Working and verified | A (female/male selection, route), L "new game stores chosen identity and outfit"; shot 00 |
| WASD/arrow movement with collision | Working and verified | M "movement input drives player", "CharacterBody walks…" |
| Apartment doors (open, close, block) | Working and verified | V door checks; M bathroom door sequence |
| 21 environments: clear spawn, every marker reachable | Working and verified | V: 21 `CHECKED` lines, 0 failures |
| Enter / exit travel with return stack and nested campuses | Working and verified | V "enter destination", "return to same door", "leave classroom to correct campus" |
| Click building → inspect / walk route / enter now | Working and verified | T "building action requests a real path", "character follows path…"; L "direct entry travels to the real interior" |
| City / campus map (M) | Partially implemented | Opens (V). Shot 08: labels truncated ("Moonbea", "Residen", "Trading fir"). Shows only outdoor maps |
| Day/night outdoor tint; interiors stay lit | Working and verified | L lighting checks; shots 02/03 |
| Wardrobe (rename, gender, jacket recolour, cancel) | Working and verified | L wardrobe checks |
| Player outfit material applied | Working and verified (the test for it is flaky) | Works in play (shots). L's check fails 4 of 5 runs because of test timing; see bugs B-01 |
| Journal (J) | Partially implemented | Shows 4 counters only. Untested by suites |

## NPCs and living city

| Feature | Status | Evidence |
| --- | --- | --- |
| 35 NPCs spawn per location and wander on A* routes | Working and verified | G "NPC walks on a computed floor route"; A "all 35 NPC definitions…" |
| Talk to nearby NPC; role-based conversation menu | Working and verified | G "nearby moving NPC is interactable", "NPC conversation opens" |
| Dialogue content | Partially implemented | One fixed line per role (`life_ui.gd::show_conversation`), one fixed chat reply. No trees, memory or conditions |
| Daily chat reward | Present but broken (exploit) | Reward is keyed per NPC id. Probe P2: 13 chats in one day raised Network from 5 to 31 |
| NPC schedules / routines | Missing | NPCs exist 24/7 at a fixed anchor and wander within 65 px |
| Relationships / friendship / romance | Missing | No per-NPC state |
| NPC identity | Partially implemented | 13 city NPCs are named "Resident 1" … "Commuter 11". Campus NPC names are duplicated across both campuses. NPC "Alex — Market Dealer" shares the default player name |
| Traffic (10 cars, signals, stop at lights) | Working and verified (decorative) | T "ten independent traffic vehicles", "traffic advances", "pause stops traffic". Cars have no collision. Signals use the real-time clock |
| Opening hours | Partially implemented | Supported by `GameState.is_open`, but only 2 of 92 places have hours (lessons 08–19). All buildings are open 24h |
| Community goals board | Working and verified | L "community board opens daily goals" |
| Town decoration (tree, bench, flowerbed, path) with rules and saved collision | Working and verified | T: 18 placement, cost and persistence checks |
| Benches and fountain interactions | Partially implemented | T "park bench has a usable interaction" only checks that the screen opens. Effects untested |

## Education

| Feature | Status | Evidence |
| --- | --- | --- |
| Two college routes with different starting stats | Working and verified | A route check; values in `new_game` |
| Semester clock (14 days × 8 semesters), GPA, credits | Partially implemented | Probe P4: 30 idle days advanced to semester 4, GPA 1.954. GPA comes from cumulative stats, not from coursework. Credits are never used. Graduation is purely time-based |
| Interactive lessons (5-question curriculum, rotating) | Working and verified | G "research exercise rewards correct answer", "one lesson cannot pay twice"; L lesson goal |
| Semester summary popup | Present but broken | Probe P1: when a semester ends during residence sleep, the Residence screen immediately replaces the summary |
| Courses, majors, exams, attendance | Missing | |

## Career and work

| Feature | Status | Evidence |
| --- | --- | --- |
| Paid student shift ($45, 15 Energy, 4 h) | Working and verified | G "student work before graduation pays wages"; L midnight-crossing check |
| Internship → Analyst → Associate ladder | Partially implemented (untested by suites) | Probe P6: Intern and Analyst promotions work by thresholds. Only 4 of the 6 design stages exist. The "Junior Analyst" title is unreachable |
| Salary / pay schedule / employer | Missing | Any post-college shift pays a flat $80 regardless of rank |
| Job applications, interviews with outcomes, performance reviews | Missing | "Practice interview question" is a generic lesson |

## Economy and finance

| Feature | Status | Evidence |
| --- | --- | --- |
| Cash, daily living cost ($6 or $12) | Partially implemented | Probe P3: cash goes to −$30 with no consequence |
| Student debt | Partially implemented (display only) | Probe P4: debt unchanged after 30 days. No interest, repayment or loan |
| Purchases (cafe menu, gym membership, groceries, utilities) | Working and verified | G cafe and gym checks |
| Stock trading (1 fictional stock, daily seeded random walk, max 10 shares) | Partially implemented | Price model runs (P5). The trade message always says "1 share" (probe: bought 3). `cost_basis` is never updated. No suite tests `trade()` |
| Banking, savings, credit, loans | Missing | |
| Multiple assets, portfolio, market events | Missing | |
| Business ownership | Missing | |

## Property and lifestyle

| Feature | Status | Evidence |
| --- | --- | --- |
| Starter apartment (sleep, cook, study, shower, sink, wardrobe) | Working and verified (study, sink, seating); other actions untested | M seat, study and sink checks |
| Rent, lease, utilities billing | Missing | Only $5 "utilities" per sleep |
| Furniture purchase / interior placement / upgrades | Missing | Decoration exists outdoors only |
| Moving to another home | Missing | Four "Maple Residence" buildings all lead to the shared student residence interior |

## World simulation

| Feature | Status | Evidence |
| --- | --- | --- |
| Continuous game clock (1 game day = 90 real minutes) | Working and verified | L "goals reset when a new day starts" |
| Weekdays / calendar / seasons | Missing | Only a day counter |
| Weather | Missing | |
| Random or scripted events | Missing | The original design calls for data-driven events. None are implemented |
| City changes over time | Missing | |

## Character progression and minigames

| Feature | Status | Evidence |
| --- | --- | --- |
| Stats: Energy, Stress, Knowledge, Network, Reputation | Partially implemented | Stress and Energy only gate actions. Stress 100 and Energy 0 have no consequences. Reputation only gates promotions |
| Daily goals (3 rotating, claim once, expire at midnight) | Working and verified | L: 11 goal checks |
| Chess vs computer (full legal rules, 1-ply AI) | Working and verified | G: 9 rules checks plus a board click and reply |
| Five-card draw poker with practice chips | Working and verified | G: 5 checks |
| 60-second mental arithmetic | Working and verified | G: 2 checks |
| Five-round trader challenge | Working and verified | G: 2 checks |
| Skills system, achievements, meaningful choices | Missing | |
