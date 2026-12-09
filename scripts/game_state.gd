extends Node
signal changed
signal semester_finished(summary: String)
const SAVE_PATH := "user://wallstreet_living_save.json"
const VERSION := 9
const DAY_SPEED := 1440.0 / 5400.0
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
var input_locked := false
var navigation: Dictionary = {}
var progress: Dictionary = {}
var settings: Dictionary = {"markers":true,"city_zoom":1.0,"move_speed":170.0,"fullscreen":true}
const SETTINGS_PATH := "user://wallstreet_settings.cfg"
func _ready() -> void:
    var config := ConfigFile.new()
    if config.load(SETTINGS_PATH) == OK:
        for key in settings:
            settings[key] = config.get_value("settings",key,settings[key])
    settings.city_zoom = clampf(float(settings.city_zoom),0.75,1.25)
    settings.move_speed = clampf(float(settings.move_speed),100,240)
    if DisplayServer.get_name() != "headless":
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
func save_settings() -> void:
    var config := ConfigFile.new()
    for key in settings: config.set_value("settings",key,settings[key])
    config.save(SETTINGS_PATH)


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
    money -= 12 if path == "ivy" else 6
    stress = clampi(stress + (3 if path == "ivy" else 1), 0, 100)
    var old_value := float(shares) * stock_price
    # Fixed seed makes the price sequence reproducible for a given save state.
    var shock := rng.randfn(0.0, 1.0)
    stock_price = clampf(stock_price * exp((-0.5 * 0.025 * 0.025) + 0.025 * shock), 1.0, 100000.0)
    last_pnl = float(shares) * stock_price - old_value
    trading_day = day
    if semester_days >= 14 and semester <= 8:
        _finish_semester()

func _finish_semester() -> void:
    var quality := clampf(2.0 + float(knowledge) * 0.11 + float(network) * 0.006 - float(stress) * 0.012, 0.0, 4.0)
    gpa = clampf((gpa * float(semester - 1) + quality) / float(semester), 0.0, 4.0)
    credits += 15 if quality >= 2.0 else 8
    pending_summary = "Semester %d/8 complete! Term GPA %.2f | Cumulative GPA %.2f | Credits %d | Living costs deducted daily." % [semester, quality, gpa, credits]
    semester += 1
    semester_days = 0
    semester_finished.emit(pending_summary)

func is_open(place: Dictionary) -> bool:
    var hours: Array = place.get("hours", [0,24])
    return minutes >= float(hours[0]) * 60.0 and minutes < float(hours[1]) * 60.0

func trade(quantity: int) -> String:
    if quantity == 0:
        return "Choose Buy or Sell."
    if quantity > 0 and (shares + quantity > 10 or money < int(ceil(stock_price * quantity))):
        return "Trade rejected: maximum 10 shares or insufficient cash."
    if quantity < 0 and shares < -quantity:
        return "Cannot sell more shares than you own."
    if quantity > 0:
        money -= int(ceil(stock_price * quantity))
    else:
        money += int(floor(stock_price * float(-quantity)))
    shares += quantity
    return "%s 1 share at $%.2f. Holdings %d/10." % ["Bought" if quantity > 0 else "Sold", stock_price, shares]

func save_game() -> bool:
    var data := {"player_name":player_name,"player_outfit":player_outfit,"player_gender":player_gender,"version": VERSION, "path": path, "started": started, "money": money, "debt": debt, "energy": energy, "knowledge": knowledge, "network": network, "reputation": reputation, "stress": stress, "career": career, "day": day, "minutes": minutes, "location": location, "player_x": player_position.x, "player_y": player_position.y, "semester": semester, "semester_days": semester_days, "gpa": gpa, "credits": credits, "visited": visited, "stock_price": stock_price, "shares": shares, "cost_basis": cost_basis, "last_pnl": last_pnl, "price_seed": price_seed, "rng_state": rng.state, "trading_day": trading_day, "pending_summary": pending_summary, "navigation": navigation, "progress": progress}
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null: return false
    file.store_string(JSON.stringify(data, "  "))
    file.close()
    return true

func load_game() -> bool:
    var source: String=SAVE_PATH if FileAccess.file_exists(SAVE_PATH) else previous_save_path()
    if not FileAccess.file_exists(source):return false
    var file := FileAccess.open(source, FileAccess.READ)
    if file == null: return false
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    file.close()
    if typeof(parsed) != TYPE_DICTIONARY: return false
    var d: Dictionary = parsed
    var version := int(d.get("version", 0))
    if version not in [8,VERSION]: return false
    set_identity(str(d.get("player_name","Alex")),str(d.get("player_gender","male")),str(d.get("player_outfit","original")))
    player_gender = "female" if str(d.get("player_gender","male"))=="female" else "male"
    if version == 1:
        # v0.6 had two interior flags plus a district, and no college economy.
        var legacy_location := "maple"
        if bool(d.get("inside_library", false)): legacy_location = "library"
        elif bool(d.get("inside_exchange", false)): legacy_location = "exchange"
        elif str(d.get("district", "maple")) == "wall": legacy_location = "wall"
        d["location"] = legacy_location
        d["day"] = d.get("day_count", 1)
        d["path"] = "casual"
        d["started"] = true
        d["semester"] = 9 if str(d.get("career", "")) == "Junior Analyst" else 1
    # v0.7 stored two separate outdoor maps. Convert to global city coordinates.
    if version <= 2:
        var old_loc := str(d.get("location", "maple"))
        if old_loc == "wall":
            d["player_x"] = float(d.get("player_x",0)) + 1120.0
            d["location"] = "city"
        elif old_loc == "maple": d["location"] = "city"
    path = "ivy" if str(d.get("path", "casual")) == "ivy" else "casual"
    started = bool(d.get("started", true))
    money = clampi(int(d.get("money", 250)), -1000000, 10000000)
    debt = clampi(int(d.get("debt", 0)), 0, 10000000)
    energy = clampi(int(d.get("energy", 75)), 0, 100)
    knowledge = clampi(int(d.get("knowledge", 0)), 0, 10000)
    network = clampi(int(d.get("network", 5)), 0, 100)
    reputation = clampi(int(d.get("reputation", 0)), 0, 100)
    stress = clampi(int(d.get("stress", 5)), 0, 100)
    career = str(d.get("career", "College Student"))
    if career not in ["College Student", "Intern", "Junior Analyst", "Analyst", "Associate"]: career = "College Student"
    day = clampi(int(d.get("day", 1)), 1, 100000)
    minutes = clampf(float(d.get("minutes", 540.0)), 0.0, 1439.99)
    location = str(d.get("location", "maple"))
    var layouts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/layouts.json"))
    if not layouts.has(location): location = "apartment"
    var layout: Dictionary = layouts[location]
    var candidate := Vector2(float(d.get("player_x",0)),float(d.get("player_y",0)))
    var size := Vector2(layout.size[0],layout.size[1])
    var limits := Rect2(-size/2,size)
    player_position = candidate if is_finite(candidate.x) and is_finite(candidate.y) and limits.has_point(candidate) else Vector2(layout.spawn[0],layout.spawn[1])
    progress = d.get("progress",{}) if d.get("progress",{}) is Dictionary else {}
    navigation = d.get("navigation",{}) if d.get("navigation",{}) is Dictionary else {}
    semester = clampi(int(d.get("semester", 1)), 1, 9)
    semester_days = clampi(int(d.get("semester_days", 0)), 0, 13)
    gpa = clampf(float(d.get("gpa", 2.5)), 0.0, 4.0)
    credits = clampi(int(d.get("credits", 0)), 0, 200)
    visited = d.get("visited", {}) if typeof(d.get("visited", {})) == TYPE_DICTIONARY else {}
    stock_price = clampf(float(d.get("stock_price", 100.0)), 1.0, 100000.0)
    shares = clampi(int(d.get("shares", 0)), 0, 10)
    cost_basis = maxf(0.0, float(d.get("cost_basis", 0.0)))
    last_pnl = clampf(float(d.get("last_pnl", 0.0)), -1000000.0, 1000000.0)
    price_seed = clampi(int(d.get("price_seed", 2048)), 1, 2147483647)
    rng.seed = price_seed
    if version >= 2: rng.state = maxi(1, int(d.get("rng_state", rng.state)))
    trading_day = clampi(int(d.get("trading_day", day)), 1, day)
    pending_summary = str(d.get("pending_summary", ""))
    changed.emit()
    return true

func claim_daily(key: String, cash: int = 0, skill: int = 1) -> bool:
    var rewards: Dictionary=progress.get("rewards",{})
    if int(rewards.get(key,0))==day:return false
    rewards[key]=day
    progress["rewards"]=rewards
    money+=cash
    knowledge+=skill
    return true

const OUTFITS=["original","navy","teal","burgundy","charcoal"]
func set_identity(display_name: String,gender: String,outfit: String) -> void:
    player_name=display_name.strip_edges().replace("\n"," ").replace("\r"," ").left(24)
    if player_name.is_empty():player_name="Alex"
    player_gender="female" if gender=="female" else "male"
    player_outfit=outfit if outfit in OUTFITS else "original"
func previous_save_path() -> String:
    return OS.get_user_data_dir().get_base_dir().path_join("Wallstreet Life - Realistic v5/wallstreet_realistic_save.json")
func has_save() -> bool:
    return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(previous_save_path())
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
