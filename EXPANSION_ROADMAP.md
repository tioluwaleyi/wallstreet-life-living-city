# Expansion Roadmap — WALLSTREET LIFE

## Principles

- Keep the existing identity: the 2D town, two campuses, illustrated interiors, wardrobe, minigames, daily goals and decoration. No template replacement.
- Refactor only where a planned system needs it, and keep the current public behaviour (the existing suites must stay green).
- Content goes into data files and rules into small, testable modules. Scenes stay thin, as the original design doc intended.
- Each phase ends with green suites (3 consecutive runs), a save round-trip test, a playtest note and a Git commit and push, after your approval.

Effort is given in focused working days for one developer with AI assistance. These are estimates, not commitments.

## Phase 0 — Audit (this document set). Done; awaiting approval.

## Phase 1 — Safety and foundation (2–3 days)

**Depends on:** your approval of this plan.

Work:
1. Initialise Git, make a first commit of the untouched v6 baseline, and push to a **private** GitHub repo (only once you approve and provide the remote).
2. Test isolation: add a save-directory override and a `run_tests.ps1` runner that uses a temp `APPDATA`, fails on `SCRIPT ERROR`, and has timeouts (B-02, B-14).
3. Fix the flaky test B-01.
4. Fix the confirmed bugs B-03 (summary queue), B-04 (one daily chat reward, or diminishing returns), B-05 (validate `progress` on load), B-07 (trade message and cost basis) and B-08 (key guards).
5. Decide with you whether to delete the unused `city_car.gd`, `pedestrian.gd`, `game_clock.gd` and the 17 unreachable `match` branches. Nothing gets deleted without approval.

Acceptance: all 6 suites green 3 runs in a row through the runner; new regression tests for each fixed bug; the real user-data folder is unchanged after a test run.

## Phase 2 — Architecture preparation (4–6 days)

**Depends on:** Phase 1.

Work:
1. Split `GameState` into focused modules behind the existing `GameState` API, so no caller breaks: `TimeService` (clock, calendar, day/week signals), `Wallet` (cash and transaction ledger), `Education`, `Career`, `Market`, `Progress`. Keep a single autoload facade or a few autoloads.
2. Add typed signals (`day_started`, `week_started`, `money_changed`, `semester_ended`, …) and connect the HUD to them, replacing per-frame rebuilds.
3. Move action effects out of `world.gd::_interact` into `data/actions.json` plus one `ActionRunner` (cost, energy, time, rewards, requirements, opening hours).
4. Add a UI screen stack with queued notifications to fix the class of bug behind B-03. Introduce a Theme resource. New screens become scenes; existing screens keep working.
5. Versioned per-module save schema (version 10) with a migration from version 9, plus loader validation.
6. Cache JSON data in one `Data` autoload.

Acceptance: behaviour is identical (existing suites green), a v9→v10 migration test passes, `_interact` is under 40 lines, and there are no new `call("_private")` paths from UI to world.

## Phase 3 — Financial core: bills, debt, banking (4–5 days)

**Depends on:** Phase 2 (Wallet, TimeService, screen stack).

Work: weekly bills (rent, utilities, phone, tuition per semester); student loan with interest, minimum payments and missed-payment penalties; a bank building with checking and savings accounts, interest, transaction history and a credit score; overdraft rules and consequences for negative cash (stress, a reputation hit, eviction warnings).

Acceptance: a full 4-week simulated run where the ledger reconciles to the cent; loan amortisation matches a reference calculation; going broke triggers defined consequences; all balances persist through save/load.

Tests: `verify_finance.gd` covering ledger invariants, interest maths, bill scheduling across midnight and multi-day sleeps, and save round-trip.

## Phase 4 — Education and career depth (6–8 days)

**Depends on:** Phases 2–3.

Work: majors and courses with weekly timetables, attendance and exams; GPA from graded work (fixes B-13); credits required to graduate. Then employers (bank, trading firm, tech company, research lab) with job listings, applications, interview minigames that have outcomes, salaries paid on payday, working hours, performance reviews, and promotions through the full ladder (Intern, Analyst, Associate, VP, Director, Managing Director/Partner). Being fired or quitting are valid outcomes.

Acceptance: a scripted playthrough reaches graduation from coursework and gets hired by at least two different employers. Salary arrives on schedule. A promotion and a firing are each reachable by defined rules.

Tests: `verify_career.gd` with deterministic seeds; a timetable and attendance test; GPA calculation; payroll through the ledger.

## Phase 5 — Living city: schedules, relationships, dialogue (6–8 days)

**Depends on:** Phase 2 (TimeService, data loader). Phase 4 makes workplaces meaningful.

Work: per-NPC schedules in `actors.json` (home, work, leisure blocks by hour and weekday) so NPCs move between locations; real names and personalities for the 13 placeholder residents; a relationship score per NPC with gifts, chats and favours (fixes the farming exploit by design); data-driven dialogue with conditions such as stats, relationship, time and career; and opening hours applied to all buildings.

Acceptance: an NPC is at work at 10:00 and at the cafe at 18:00 on a weekday; relationship tiers unlock new dialogue and a career referral; closed buildings refuse entry with their hours.

Tests: schedule resolution unit tests; a relationship persistence round-trip; an NPC-count performance budget for the city (target ≤ 4 ms/frame for NPC logic on this laptop).

## Phase 6 — Property and lifestyle (6–8 days)

**Depends on:** Phase 3 (rent, banking). Phase 5 is optional.

Work: housing listings (starter, shared flat, downtown, luxury) with leases, deposits, rent and moving; furniture shop; furniture placement inside the player's home, reusing the decoration placement and validation code; upgrades with stat effects (a better bed gives more energy, a desk gives a study bonus); utility costs tied to home size.

Acceptance: you can rent, move, furnish, save, reload and find furniture with its collision in place; you cannot afford a home without the matching income and credit; eviction on non-payment works.

Tests: placement validation inside rooms; lease lifecycle; navigation reachability for furnished rooms (extend `verify.gd`).

## Phase 7 — Markets, investing, business (5–7 days)

**Depends on:** Phases 3–4.

Work: multiple fictional tickers plus an index fund; a portfolio with cost basis and realised and unrealised P&L; market and limit orders; dividends; volatility regimes and news events; risk limits for trader careers (from the original design). Business ownership comes later: buy or start a small business (cafe or consultancy) with weekly revenue, costs and staff.

Acceptance: portfolio maths reconciles; seeded price paths are reproducible from a save; a market event visibly changes volatility; a business makes a weekly profit or loss through the ledger.

Tests: GBM statistics sanity checks (mean and variance over many seeded steps); order execution rules; P&L accounting.

## Phase 8 — World simulation (5–7 days)

**Depends on:** Phase 2. Uses Phases 5 and 7 for event effects.

Work: weekday and season calendar; weather states that affect visuals (rain overlay, tint), NPC routing and some activities; a data-driven event system (`events.json` as in the original design) for exams, recruiter emails, market shocks and city festivals; traffic using the game clock, with pedestrian-safe crossings; city changes such as unlocking new buildings with progression.

Acceptance: events fire from data with requirements and effects and are logged in the journal; weather persists through save; traffic signals follow the game clock and pause in menus.

Tests: event eligibility and effect application; weather persistence; a deterministic event schedule under a seed.

## Phase 9 — Character progression (4–6 days)

**Depends on:** Phases 4–8 (they provide the content to reward).

Work: a skills system (finance, coding, communication, fitness) fed by activities, replacing the single "Knowledge" stat over time with a migration; reputation effects on hiring and NPCs; achievements; major decisions with lasting consequences (career branch, risky trades, relationships); stress and burnout consequences; win and lose end states (bankruptcy, burnout, "Top dog").

Acceptance: each skill gates at least one opportunity; achievements persist; a full run can end in a defined win or loss.

## Phase 10 — Polish and release readiness (5–8 days)

**Depends on:** all earlier phases (can be split into smaller pieces earlier).

Work: audio (music and SFX; currently none); a consistent UI theme; multiple save slots and autosave; key rebinding and controller support; accessibility (text size, colour-safe markers); fixes for the per-frame redraw and town rebuild costs; export presets and a Windows build; README and docs updated to match reality.

Acceptance: an exported build runs from a clean folder; a 30-minute playtest without errors; frame time within budget in the city.

## Dependency summary

```
P1 → P2 → P3 → P4 → P7
          P2 → P5
          P3 → P6
          P2 → P8
P4..P8 → P9 → P10
```

Total estimate: about 47–66 working days after approval, including tests.

## Recommended next step

Approve Phase 1. It is small, reversible and protects everything that follows: Git baseline, test isolation and the confirmed bug fixes.
