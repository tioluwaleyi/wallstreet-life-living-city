extends Node
signal changed
signal semester_finished(summary: String)
## Emitted for money events the player should see (overdraft, bills added to debt).
signal finance_notice(message: String)
const SaveValidator := preload("res://scripts/save_validator.gd")
const SaveStore := preload("res://scripts/save_store.gd")
const Finance := preload("res://scripts/finance.gd")
# Production locations. Code should read save_path / settings_path, which tests redirect.
const SAVE_PATH := "user://wallstreet_living_save.json"
const SETTINGS_PATH := "user://wallstreet_settings.cfg"
const DATA_DIR_ARG := "--wl-data-dir="
const VERSION := 10
const DAY_SPEED := 1440.0 / 5400.0
const CHAT_REWARDS_PER_DAY := 3
const CHAT_NETWORK_REWARD := 2
const DEFAULT_SETTINGS := {"markers":true,"city_zoom":1.0,"move_speed":170.0,"fullscreen":true}
var rng := RandomNumberGenerator.new()
var player_name := "Alex"
var player_outfit := "original"
var player_gender := "male"
var path := "casual"
var started := false
var money := 250
var debt := 0
var energy := 75
var knowledge := 0
var network := 0
var reputation := 0
var stress := 0
var career := "College Student"
var day := 1
var minutes := 540.0
var location := "apartment"
var player_position := Vector2(0,40)
var semester := 1
var semester_days := 0
var gpa := 2.5
var credits := 0
var visited: Dictionary = {}
var stock_price := 100.0
var shares := 0
var last_pnl := 0.0
var cost_basis := 0.0
var price_seed := 2048
var trading_day := 1
var pending_summary := ""
var semester_history: Array = []
var days_overdrawn := 0
var input_locked := false
var navigation: Dictionary = {}
var progress: Dictionary = {}
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()
# Where this session reads and writes. Empty data_dir_override means the real user:// profile.
var save_path := SAVE_PATH
var settings_path := SETTINGS_PATH
var data_dir_override := ""
# Results of the last load/save, for UI messages.
var last_load_error := ""
var last_load_warnings: Array = []
var last_save_error := ""
var last_damaged_copy := ""
var _layouts: Dictionary = {}
var _towns: Dictionary = {}

func _ready() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with(DATA_DIR_ARG): data_dir_override = arg.trim_prefix(DATA_DIR_ARG)
    if data_dir_override != "": use_data_dir(data_dir_override)
    else: load_settings()
    if DisplayServer.get_name() != "headless":
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

## Redirects saves, settings and the v5 import location into an absolute folder.
## Used by tests and tools so they never touch the player's real profile.
func use_data_dir(dir: String) -> void:
    data_dir_override = dir
    DirAccess.make_dir_recursive_absolute(dir)
    save_path = dir.path_join("wallstreet_living_save.json")
    settings_path = dir.path_join("wallstreet_settings.cfg")
    load_settings()

func is_using_production_data() -> bool:
    return data_dir_override == ""

func load_settings() -> void:
    settings = DEFAULT_SETTINGS.duplicate()
    var config := ConfigFile.new()
    if config.load(settings_path) == OK:
        for key in settings:
            settings[key] = config.get_value("settings",key,settings[key])
    settings.city_zoom = clampf(float(settings.city_zoom),0.75,1.25)
    settings.move_speed = clampf(float(settings.move_speed),100,240)

func save_settings() -> void:
    var config := ConfigFile.new()
    for key in settings: config.set_value("settings",key,settings[key])
    config.save(settings_path)


func new_game(selected: String,gender: String="male",display_name: String="Alex",outfit: String="original") -> void:
    set_identity(display_name,gender,outfit)
    player_gender = "female" if gender=="female" else "male"
    path = "ivy" if selected == "ivy" else "casual"
    started = true
    money = 300 if path == "ivy" else 250
    debt = 12000 if path == "ivy" else 1200
    energy = 75
    knowledge = 0
    network = 25 if path == "ivy" else 5
    reputation = 5 if path == "ivy" else 0
    stress = 25 if path == "ivy" else 5
    career = "College Student"
    day = 1
    minutes = 540.0
    location = "apartment"
    player_position = Vector2(0,215)
    semester = 1
    semester_days = 0
    gpa = 2.5
    credits = 0
    visited = {}
    stock_price = 100.0
    shares = 0
    cost_basis = 0.0
    last_pnl = 0.0
    price_seed = 2048
    trading_day = 1
    pending_summary = ""
    semester_history = []
    days_overdrawn = 0
    input_locked = false
    navigation = {}
    progress = {"gym_until":0,"rewards":{},"best_math":0,"poker_chips":200,"lessons":0}
    rng.seed = price_seed
    changed.emit()

func display_time() -> String:
    return "%02d:%02d" % [int(minutes) / 60, int(minutes) % 60]

func advance_time(amount: float) -> void:
    var total := minutes + amount
    var elapsed_days := int(total / 1440.0)
    minutes = fposmod(total, 1440.0)
    for i in range(elapsed_days):
        _new_day()
    changed.emit()

func tick(delta: float) -> void:
    advance_time(delta * DAY_SPEED)

func _new_day() -> void:
    day += 1
    semester_days += 1
    var notices: Array[String] = []
    var bill := Finance.charge_bill(money, debt, Finance.living_cost(path))
    money = bill.money
    debt = bill.debt
    if int(bill.to_debt) > 0:
        notices.append("Living costs of $%d were added to your debt (overdraft limit $%d)." % [bill.to_debt, Finance.OVERDRAFT_LIMIT])
    stress = clampi(stress + (3 if path == "ivy" else 1), 0, 100)
    var overdraft := Finance.overdraft_day(money, days_overdrawn)
    days_overdrawn = overdraft.days_overdrawn
    stress = clampi(stress + int(overdraft.stress), 0, 100)
    reputation = clampi(reputation + int(overdraft.reputation), 0, 100)
    if str(overdraft.message) != "": notices.push_front(overdraft.message)
    _prune_daily_rewards()
    var old_value := float(shares) * stock_price
    # Fixed seed makes the price sequence reproducible for a given save state.
    var shock := rng.randfn(0.0, 1.0)
    stock_price = clampf(stock_price * exp((-0.5 * 0.025 * 0.025) + 0.025 * shock), 1.0, 100000.0)
    last_pnl = float(shares) * stock_price - old_value
    trading_day = day
    if not notices.is_empty(): finance_notice.emit(" ".join(notices))
    if semester_days >= 14 and semester <= 8:
        _finish_semester()

## Daily reward claims only matter for the current day, so older entries are dropped.
func _prune_daily_rewards() -> void:
    var rewards: Dictionary = progress.get("rewards",{})
    for key in rewards.keys():
        if int(rewards[key]) < day: rewards.erase(key)

func _finish_semester() -> void:
    var quality := clampf(2.0 + float(knowledge) * 0.11 + float(network) * 0.006 - float(stress) * 0.012, 0.0, 4.0)
    gpa = clampf((gpa * float(semester - 1) + quality) / float(semester), 0.0, 4.0)
    credits += 15 if quality >= 2.0 else 8
    pending_summary = "Semester %d/8 complete! Term GPA %.2f | Cumulative GPA %.2f | Credits %d | Living costs deducted daily." % [semester, quality, gpa, credits]
    semester_history.append({"semester":semester,"day":day,"term_gpa":snappedf(quality,0.01),"gpa":snappedf(gpa,0.01),"credits":credits,"summary":pending_summary})
    semester += 1
    semester_days = 0
    semester_finished.emit(pending_summary)

## Called when the player dismisses the end-of-semester screen. The report stays in semester_history.
func acknowledge_summary() -> void:
    pending_summary = ""

## Bills are always charged: cash first, then overdraft, then debt. Returns Finance.charge_bill's result.
func pay_bill(amount: int) -> Dictionary:
    var bill := Finance.charge_bill(money, debt, amount)
    money = bill.money
    debt = bill.debt
    return bill

func is_overdrawn() -> bool:
    return money < 0

func is_open(place: Dictionary) -> bool:
    var hours: Array = place.get("hours", [0,24])
    return minutes >= float(hours[0]) * 60.0 and minutes < float(hours[1]) * 60.0

func trade(quantity: int) -> String:
    var result := Finance.trade(quantity, money, shares, stock_price, cost_basis)
    if result.ok:
        money = result.money
        shares = result.shares
        cost_basis = result.cost_basis
    return result.message

func _content() -> void:
    if _layouts.is_empty(): _layouts = JSON.parse_string(FileAccess.get_file_as_string("res://data/layouts.json"))
    if _towns.is_empty(): _towns = JSON.parse_string(FileAccess.get_file_as_string("res://data/towns.json"))

func validate_save_text(text: String) -> Dictionary:
    _content()
    return SaveValidator.validate_text(text, VERSION, _layouts, _towns)

func save_game() -> bool:
    var data := {"player_name":player_name,"player_outfit":player_outfit,"player_gender":player_gender,"version": VERSION, "path": path, "started": started, "money": money, "debt": debt, "energy": energy, "knowledge": knowledge, "network": network, "reputation": reputation, "stress": stress, "career": career, "day": day, "minutes": minutes, "location": location, "player_x": player_position.x, "player_y": player_position.y, "semester": semester, "semester_days": semester_days, "gpa": gpa, "credits": credits, "visited": visited, "stock_price": stock_price, "shares": shares, "cost_basis": cost_basis, "last_pnl": last_pnl, "price_seed": price_seed, "rng_state": rng.state, "trading_day": trading_day, "pending_summary": pending_summary, "semester_history": semester_history, "days_overdrawn": days_overdrawn, "navigation": navigation, "progress": progress}
    var result := SaveStore.write_atomic(save_path, JSON.stringify(data, "  "), func(text: String) -> bool: return validate_save_text(text).ok)
    last_save_error = result.error
    last_damaged_copy = result.damaged_copy
    return result.ok

## Loads the profile (or the read-only v5 profile if no current save exists).
## Nothing is applied unless the whole file validates; the file itself is never modified.
func load_game() -> bool:
    last_load_error = ""
    last_load_warnings = []
    var source: String = save_path if FileAccess.file_exists(save_path) else previous_save_path()
    var file := SaveStore.read_text(source)
    if not file.exists:
        last_load_error = "No saved game was found."
        return false
    if file.error != "":
        last_load_error = file.error
        return false
    var check := validate_save_text(file.text)
    if not check.ok:
        last_load_error = str(check.error) + " The file was left unchanged."
        return false
    last_load_warnings = check.warnings
    _apply_save(check.data)
    changed.emit()
    return true

func _apply_save(d: Dictionary) -> void:
    set_identity(d.player_name, d.player_gender, d.player_outfit)
    path = d.path
    started = d.started
    money = d.money
    debt = d.debt
    energy = d.energy
    knowledge = d.knowledge
    network = d.network
    reputation = d.reputation
    stress = d.stress
    career = d.career
    day = d.day
    minutes = d.minutes
    location = d.location
    player_position = d.player_position
    progress = d.progress
    navigation = d.navigation
    semester = d.semester
    semester_days = d.semester_days
    gpa = d.gpa
    credits = d.credits
    visited = d.visited
    stock_price = d.stock_price
    shares = d.shares
    cost_basis = d.cost_basis
    last_pnl = d.last_pnl
    price_seed = d.price_seed
    rng.seed = price_seed
    if d.has_rng_state: rng.state = int(d.rng_state)
    trading_day = d.trading_day
    pending_summary = d.pending_summary
    semester_history = d.semester_history
    days_overdrawn = d.days_overdrawn

func claim_daily(key: String, cash: int = 0, skill: int = 1) -> bool:
    var rewards: Dictionary=progress.get("rewards",{})
    if int(rewards.get(key,0))==day:return false
    rewards[key]=day
    progress["rewards"]=rewards
    money+=cash
    knowledge+=skill
    return true

## One rewarded chat per NPC per day, and at most CHAT_REWARDS_PER_DAY rewarded chats in total.
## Returns {"rewarded": bool, "reason": "" | "already" | "limit", "remaining": int}.
func reward_chat(npc_id: String) -> Dictionary:
    var chat_log: Dictionary=progress.get("chat_rewards",{})
    if int(chat_log.get("day",0))!=day:chat_log={"day":day,"count":0}
    var remaining: int=CHAT_REWARDS_PER_DAY-int(chat_log.get("count",0))
    if int(progress.get("rewards",{}).get("chat_"+npc_id,0))==day:
        return {"rewarded":false,"reason":"already","remaining":remaining}
    if remaining<=0:
        return {"rewarded":false,"reason":"limit","remaining":0}
    claim_daily("chat_"+npc_id,0,0)
    chat_log.count=int(chat_log.get("count",0))+1
    progress["chat_rewards"]=chat_log
    network=mini(100,network+CHAT_NETWORK_REWARD)
    advance_time(15)
    record_activity("chat")
    return {"rewarded":true,"reason":"","remaining":remaining-1}

const OUTFITS=["original","navy","teal","burgundy","charcoal"]
func set_identity(display_name: String,gender: String,outfit: String) -> void:
    player_name=display_name.strip_edges().replace("\n"," ").replace("\r"," ").left(24)
    if player_name.is_empty():player_name="Alex"
    player_gender="female" if gender=="female" else "male"
    player_outfit=outfit if outfit in OUTFITS else "original"
func previous_save_path() -> String:
    if data_dir_override != "":
        return data_dir_override.path_join("legacy_v5/wallstreet_realistic_save.json")
    return OS.get_user_data_dir().get_base_dir().path_join("Wallstreet Life - Realistic v5/wallstreet_realistic_save.json")
func has_save() -> bool:
    return FileAccess.file_exists(save_path) or FileAccess.file_exists(previous_save_path())
func record_activity(key: String) -> void:
    if key not in ["coffee","lesson","shift","chat","arithmetic"]:return
    if int(progress.get("daily_actions",{}).get("day",0))!=day:progress.daily_actions={"day":day,"counts":{}}
    var counts: Dictionary=progress.daily_actions.counts
    counts[key]=mini(100,int(counts.get(key,0))+1)
func goal_definitions() -> Array:
    var definitions: Dictionary={
      "coffee":{"key":"coffee","title":"Order something at a cafe","help":"Visit Moonbean Cafe or a campus cafeteria and buy a drink or meal.","reward":5},
      "lesson":{"key":"lesson","title":"Finish a lesson correctly","help":"Use a lecture hall, classroom, library or research workstation.","reward":15},
      "shift":{"key":"shift","title":"Complete a paid work shift","help":"Talk to Grace in Recruitment, or use a company work session. You need 15 Energy.","reward":20},
      "chat":{"key":"chat","title":"Catch up with someone","help":"Find a student or resident and choose Chat about college and careers.","reward":5},
      "arithmetic":{"key":"arithmetic","title":"Finish a mental arithmetic round","help":"Go to the Mind Sports Club and complete the 60-second round.","reward":10}}
    var schedule: Array=[["coffee","lesson","chat"],["shift","lesson","arithmetic"],["coffee","chat","arithmetic"]]
    var result: Array=[]
    for key in schedule[(day-1)%3]:result.append(definitions[key].duplicate())
    return result
func goal_ready(key: String) -> bool:
    var actions: Dictionary=progress.get("daily_actions",{})
    return int(actions.get("day",0))==day and int(actions.get("counts",{}).get(key,0))>0
func goal_claimed(key: String) -> bool:
    return int(progress.get("rewards",{}).get("goal_"+key,0))==day
func claim_goal(key: String) -> bool:
    for goal in goal_definitions():
        if goal.key==key and goal_ready(key):return claim_daily("goal_"+key,int(goal.reward),0)
    return false
