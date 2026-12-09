# Wall Street Life Sim: Design and Godot Starter

Oct 29, 2026 · @Tiolu

## Concept

A 2D life sim where you climb from college to the top of a Wall Street firm, starting either at an Ivy League school or at a casual college where you grind from the bottom.

- Every week is a trade-off between time, energy, money and reputation.
- Your starting path changes which doors open and how hard the climb is.
- Real finance runs the late game: a market simulator you can trade against.
- Small and finishable: one playable college year before anything else.

## Core loop: the weekly turn

The game runs in weeks: you spend seven day-slots on actions, then the week resolves.

1. Events fire at the start of the week (an exam, a recruiter email, a rumour, a market move).
2. You spend seven day-slots on actions: study, network, internship, gig work, trade, socialise or rest.
3. Each action changes your stats.
4. The week ends: the market ticks, bills are charged and a stress check runs.
5. Thresholds on skill, network and reputation unlock the next stage.

| Stat | Goes up with | Goes down with |
| --- | --- | --- |
| Skill | Study, internships, trading | Burnout, skipped weeks |
| Network | Networking, socialising | Neglect, scandals |
| Reputation | Good results, mentors | Failed trades, bad events |
| Energy | Rest, sleep | Every action |
| Cash | Gigs, internships, trading wins | Rent, tuition, bad trades |
| Stress | Overwork, losses | Rest, socialising |

## Ivy vs casual paths

The starting path changes your starting stats, your debt and which recruiters reach you. The values below are first guesses to tune in play.

| Attribute | Ivy | Casual |
| --- | --- | --- |
| Starting debt | High (about $60k) | Low (about $15k) |
| Starting network | High | Low |
| Starting skill | Medium | Medium |
| Recruiting | Top firms visit campus | You cold-email and compete for referrals |
| Pressure | Stress builds fast | Money stress builds fast |
| Ceiling | Fast early climb | Slower, but the climb feels earned |

An Ivy start should be easy to enter and hard to keep up, with debt and pressure attached. A casual start should feel slow at first, with a skill and grit path that can catch up by the analyst stage.

## Career ladder and market sim

The ladder has six stages, each unlocked by thresholds on stats and results.

| Stage | Role | Unlocked by | Main mechanic |
| --- | --- | --- | --- |
| 1 | College (4 years) | Start | Study, network, pick internships |
| 2 | Intern | GPA and network | Prove yourself in a summer |
| 3 | Analyst | Return offer | Long hours, models, small risk limit |
| 4 | Associate | Skill and reputation | Own a book, manage juniors |
| 5 | VP / Director | Track record | Bigger risk limits, office politics |
| 6 | Top dog | Reputation and P&L | Run the firm, take big decisions |

The market runs on a simple random-walk price model, so trading has real consequences. A stock moves each week by:

```latex
S_{t+1} = S_t \exp\left((\mu - \tfrac{1}{2}\sigma^2)\Delta t + \sigma \sqrt{\Delta t}\, Z\right), \quad Z \sim N(0,1)
```

Later, add events that change volatility (a crisis, a rate move), risk limits that fire you on a big drawdown, and an options desk that could use your VolEdge pricer.

## Godot project structure and starter code

Keep game state in autoload scripts, content in data files and scenes thin. Written for Godot 4 (GDScript).

```text
res://
  autoload/   GameState.gd  Market.gd
  data/       events.json  paths.json  careers.json
  scenes/     Main.tscn  HUD.tscn  ActionMenu.tscn
  scripts/    ui scripts for each scene
```

Add `GameState.gd` and `Market.gd` under Project > Project Settings > Globals (Autoload). `GameState.gd` holds the stats and the weekly turn:

```gdscript
extends Node

signal week_advanced(week: int)
signal stats_changed

var week := 1
var path := "casual"   # "ivy" or "casual"
var slots_left := 7
var stats := {"skill": 10, "network": 5, "reputation": 5, "energy": 100, "cash": 500, "stress": 0}

const ACTIONS := {
	"study":   {"skill": 3, "energy": -10, "stress": 2},
	"network": {"network": 3, "energy": -8, "cash": -20},
	"gig":     {"cash": 120, "energy": -15},
	"rest":    {"energy": 20, "stress": -4},
}

func start(chosen_path: String) -> void:
	path = chosen_path
	if path == "ivy":
		stats.network += 10
		stats.cash -= 300

func do_action(action: String) -> void:
	if slots_left <= 0 or not ACTIONS.has(action):
		return
	for key in ACTIONS[action]:
		stats[key] += ACTIONS[action][key]
	stats.energy = clampi(stats.energy, 0, 100)
	stats.stress = clampi(stats.stress, 0, 100)
	slots_left -= 1
	stats_changed.emit()

func end_week() -> void:
	stats.cash -= 150   # living costs
	Market.tick()
	week += 1
	slots_left = 7
	week_advanced.emit(week)
	stats_changed.emit()
```

`Market.gd` is a random-walk price that moves once a week:

```gdscript
extends Node

var price := 100.0
var mu := 0.08
var sigma := 0.2
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 42

func tick(dt := 1.0 / 52.0) -> void:
	price *= exp((mu - 0.5 * sigma * sigma) * dt + sigma * sqrt(dt) * rng.randfn())
```

Build the first screen from a `Control` scene with a Label for each stat, one Button per action and an End week button. Connect each button's `pressed` signal to `GameState.do_action(...)` and `GameState.end_week()`, and refresh the labels on `stats_changed`.

Put events in a data file so you can add content without touching code:

```json
[
  {"id": "recruiter_email", "text": "A recruiter emails you about a spring week.", "requires": {"network": 10}, "effects": {"reputation": 2}},
  {"id": "midterm", "text": "Midterm week.", "requires": {}, "effects": {"stress": 8}}
]
```

## Build order and scope

Finish one playable college year before designing the later career stages. Times assume evenings and weekends, so adjust them around Maven and your other deadlines.

1. Stats, actions and the weekly turn in a plain text interface (about a week).
2. Ivy vs casual start screen and 10 events loaded from the data file (about a week).
3. Save and load, plus a year-end result: GPA and an internship offer or none (about a week).
4. Market simulator and a one-stock trading screen (about a week).
5. 2D map, characters and art. Consider 3D only after the 2D version is fun.

The gate at each step is the same: can you play it start to finish and lose or win? If not, don't add content yet.
