extends RefCounted
## Checks a save profile before GameState applies any of it.
## validate() never mutates its input. It returns:
##   {"ok": bool, "error": String, "warnings": Array[String], "data": Dictionary}
## "ok" false means the profile must not be loaded (wrong format, version or missing core data).
## "ok" true means "data" is safe to apply. Bad optional values were replaced and listed in "warnings".

const MIN_VERSION := 8
const CORE_FIELDS := ["day", "minutes", "money", "location"]
const CAREERS := ["College Student", "Intern", "Junior Analyst", "Analyst", "Associate"]
const OUTFITS := ["original", "navy", "teal", "burgundy", "charcoal"]
const DECOR_KINDS := ["tree", "bench", "flowerbed", "path"]

static func validate_text(text: String, current_version: int, layouts: Dictionary, towns: Dictionary) -> Dictionary:
    if text.strip_edges().is_empty():
        return _fail("The save file is empty.")
    var json := JSON.new()
    if json.parse(text) != OK:
        return _fail("The save file is not valid JSON (line %d: %s)." % [json.get_error_line(), json.get_error_message()])
    return validate(json.data, current_version, layouts, towns)

static func validate(raw: Variant, current_version: int, layouts: Dictionary, towns: Dictionary) -> Dictionary:
    if typeof(raw) != TYPE_DICTIONARY:
        return _fail("The save file does not contain a game profile.")
    var d: Dictionary = raw
    if not _is_number(d.get("version")):
        return _fail("The save file has no format version.")
    var version := int(d.version)
    if version > current_version:
        return _fail("This save was made by a newer version of the game (format %d; this build reads up to %d)." % [version, current_version])
    if version < MIN_VERSION:
        return _fail("This save format (%d) is too old for this build (reads %d to %d)." % [version, MIN_VERSION, current_version])
    var missing: Array = []
    for key in CORE_FIELDS:
        if not d.has(key): missing.append(key)
    if not missing.is_empty():
        return _fail("The save file is missing core fields: %s." % ", ".join(missing))
    var w: Array[String] = []
    var out := {"version": version}
    out.player_name = _text(d, "player_name", "Alex", w)
    out.player_gender = "female" if str(d.get("player_gender", "male")) == "female" else "male"
    out.player_outfit = _choice(d, "player_outfit", OUTFITS, "original", w)
    out.path = "ivy" if str(d.get("path", "casual")) == "ivy" else "casual"
    out.started = _flag(d, "started", true, w)
    out.money = _int(d, "money", 250, -1000000, 10000000, w)
    out.debt = _int(d, "debt", 0, 0, 10000000, w)
    out.energy = _int(d, "energy", 75, 0, 100, w)
    out.knowledge = _int(d, "knowledge", 0, 0, 10000, w)
    out.network = _int(d, "network", 5, 0, 100, w)
    out.reputation = _int(d, "reputation", 0, 0, 100, w)
    out.stress = _int(d, "stress", 5, 0, 100, w)
    out.career = _choice(d, "career", CAREERS, "College Student", w)
    out.day = _int(d, "day", 1, 1, 100000, w)
    out.minutes = _float(d, "minutes", 540.0, 0.0, 1439.99, w)
    out.semester = _int(d, "semester", 1, 1, 9, w)
    out.semester_days = _int(d, "semester_days", 0, 0, 13, w)
    out.gpa = _float(d, "gpa", 2.5, 0.0, 4.0, w)
    out.credits = _int(d, "credits", 0, 0, 200, w)
    out.stock_price = _float(d, "stock_price", 100.0, 1.0, 100000.0, w)
    out.shares = _int(d, "shares", 0, 0, 10, w)
    out.cost_basis = _float(d, "cost_basis", 0.0, 0.0, 1000000.0, w)
    out.last_pnl = _float(d, "last_pnl", 0.0, -1000000.0, 1000000.0, w)
    out.price_seed = _int(d, "price_seed", 2048, 1, 2147483647, w)
    out.has_rng_state = _is_number(d.get("rng_state"))
    out.rng_state = int(d.rng_state) if out.has_rng_state else 0
    out.trading_day = clampi(_int(d, "trading_day", out.day, 1, 100000, w), 1, out.day)
    out.pending_summary = _text(d, "pending_summary", "", w, 2000, true)
    out.days_overdrawn = _int(d, "days_overdrawn", 0, 0, 100000, w)
    out.semester_history = _history(d.get("semester_history", []), w)
    # Location and position must refer to a real layout.
    out.location = str(d.location)
    if not layouts.has(out.location):
        w.append("Unknown location '%s'; moved to the apartment." % out.location)
        out.location = "apartment"
    out.player_position = _position(d, layouts[out.location], w)
    out.visited = _visited(d.get("visited", {}), layouts, w)
    out.navigation = _navigation(d.get("navigation", {}), layouts, w)
    out.progress = _progress(d.get("progress", {}), towns, w)
    return {"ok": true, "error": "", "warnings": w, "data": out}

static func _fail(message: String) -> Dictionary:
    return {"ok": false, "error": message, "warnings": [], "data": {}}

static func _is_number(value: Variant) -> bool:
    return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and is_finite(float(value))

static func _int(d: Dictionary, key: String, fallback: int, lo: int, hi: int, w: Array[String]) -> int:
    if not d.has(key): return fallback
    if not _is_number(d[key]):
        w.append("'%s' was not a number; reset to %d." % [key, fallback])
        return fallback
    var value := int(d[key])
    if value < lo or value > hi:
        w.append("'%s' was out of range; clamped." % key)
    return clampi(value, lo, hi)

static func _float(d: Dictionary, key: String, fallback: float, lo: float, hi: float, w: Array[String]) -> float:
    if not d.has(key): return fallback
    if not _is_number(d[key]):
        w.append("'%s' was not a number; reset." % key)
        return fallback
    var value := float(d[key])
    if value < lo or value > hi:
        w.append("'%s' was out of range; clamped." % key)
    return clampf(value, lo, hi)

static func _flag(d: Dictionary, key: String, fallback: bool, w: Array[String]) -> bool:
    if not d.has(key): return fallback
    if typeof(d[key]) != TYPE_BOOL:
        w.append("'%s' was not true/false; reset." % key)
        return fallback
    return d[key]

static func _text(d: Dictionary, key: String, fallback: String, w: Array[String], limit: int = 64, allow_empty: bool = false) -> String:
    if not d.has(key): return fallback
    if typeof(d[key]) != TYPE_STRING:
        w.append("'%s' was not text; reset." % key)
        return fallback
    var value: String = d[key]
    if value.strip_edges().is_empty() and not allow_empty: return fallback
    return value.left(limit)

static func _choice(d: Dictionary, key: String, options: Array, fallback: String, w: Array[String]) -> String:
    if not d.has(key): return fallback
    var value := str(d[key])
    if value not in options:
        w.append("'%s' had an unknown value '%s'; reset." % [key, value.left(32)])
        return fallback
    return value

static func _pair(value: Variant) -> bool:
    return value is Array and value.size() == 2 and _is_number(value[0]) and _is_number(value[1])

static func _position(d: Dictionary, layout: Dictionary, w: Array[String]) -> Vector2:
    var spawn := Vector2(layout.spawn[0], layout.spawn[1])
    if not _is_number(d.get("player_x")) or not _is_number(d.get("player_y")):
        return spawn
    var at := Vector2(float(d.player_x), float(d.player_y))
    var size := Vector2(layout.size[0], layout.size[1])
    if not Rect2(-size / 2, size).has_point(at):
        w.append("Saved position was outside the map; moved to the entrance.")
        return spawn
    return at

static func _visited(raw: Variant, layouts: Dictionary, w: Array[String]) -> Dictionary:
    var out := {}
    if typeof(raw) != TYPE_DICTIONARY:
        w.append("'visited' was malformed; cleared.")
        return out
    for key in raw:
        if layouts.has(str(key)): out[str(key)] = true
    return out

static func _navigation(raw: Variant, layouts: Dictionary, w: Array[String]) -> Dictionary:
    if typeof(raw) != TYPE_DICTIONARY:
        w.append("'navigation' was malformed; reset.")
        return {}
    var out := {}
    var stack: Array = []
    var raw_stack: Variant = raw.get("stack", [])
    var stack_ok: bool = raw_stack is Array
    if stack_ok:
        for entry in raw_stack:
            if typeof(entry) != TYPE_DICTIONARY or not layouts.has(str(entry.get("location", ""))) or not _pair(entry.get("at")):
                stack_ok = false
                break
            stack.append({"location": str(entry.location), "at": [float(entry.at[0]), float(entry.at[1])]})
    if not stack_ok:
        w.append("Saved route home was malformed; reset.")
        stack = []
    out.stack = stack
    var doors := {}
    var raw_doors: Variant = raw.get("doors", {})
    if typeof(raw_doors) == TYPE_DICTIONARY:
        for id in raw_doors:
            if typeof(raw_doors[id]) == TYPE_BOOL: doors[str(id)] = raw_doors[id]
    out.doors = doors
    return out

static func _history(raw: Variant, w: Array[String]) -> Array:
    var out: Array = []
    if not raw is Array:
        w.append("'semester_history' was malformed; cleared.")
        return out
    for entry in raw:
        if typeof(entry) == TYPE_DICTIONARY and _is_number(entry.get("semester")) and typeof(entry.get("summary")) == TYPE_STRING:
            out.append(entry.duplicate(true))
    return out

static func _progress(raw: Variant, towns: Dictionary, w: Array[String]) -> Dictionary:
    if typeof(raw) != TYPE_DICTIONARY:
        w.append("'progress' was malformed; reset.")
        return {}
    # Unknown keys are kept for forward compatibility. Keys the game reads are type-checked.
    var p: Dictionary = raw.duplicate(true)
    for key in ["gym_until", "best_math", "poker_chips", "lessons", "lesson_index"]:
        if p.has(key):
            if _is_number(p[key]): p[key] = clampi(int(p[key]), 0, 1000000)
            else:
                w.append("progress.%s was not a number; removed." % key)
                p.erase(key)
    if p.has("last_order") and typeof(p.last_order) != TYPE_STRING: p.erase("last_order")
    p.rewards = _day_map(p.get("rewards", {}), "progress.rewards", w)
    for key in ["daily_actions", "chat_rewards"]:
        if not p.has(key): continue
        var entry: Variant = p[key]
        if typeof(entry) != TYPE_DICTIONARY or not _is_number(entry.get("day")):
            w.append("progress.%s was malformed; removed." % key)
            p.erase(key)
            continue
        var clean := {"day": int(entry.day)}
        if key == "daily_actions": clean.counts = _day_map(entry.get("counts", {}), "progress.daily_actions.counts", w)
        else: clean.count = clampi(int(entry.count), 0, 1000) if _is_number(entry.get("count")) else 0
        p[key] = clean
    if p.has("town_decor"): p.town_decor = _decor(p.town_decor, towns, w)
    return p

static func _day_map(raw: Variant, label: String, w: Array[String]) -> Dictionary:
    var out := {}
    if typeof(raw) != TYPE_DICTIONARY:
        w.append("%s was malformed; reset." % label)
        return out
    for key in raw:
        if _is_number(raw[key]): out[str(key)] = int(raw[key])
    return out

static func _decor(raw: Variant, towns: Dictionary, w: Array[String]) -> Dictionary:
    var out := {}
    if typeof(raw) != TYPE_DICTIONARY:
        w.append("Saved town decorations were malformed; removed.")
        return out
    var dropped := 0
    for town_key in raw:
        if not towns.has(str(town_key)) or not raw[town_key] is Array:
            dropped += 1
            continue
        var town: Dictionary = towns[str(town_key)]
        var used := {}
        var list: Array = []
        for entry in raw[town_key]:
            if typeof(entry) != TYPE_DICTIONARY or str(entry.get("kind", "")) not in DECOR_KINDS or not _pair(entry.get("tile")):
                dropped += 1
                continue
            var tile := Vector2i(int(entry.tile[0]), int(entry.tile[1]))
            if tile.x < 0 or tile.y < 0 or tile.x >= int(town.width) or tile.y >= int(town.height) or used.has(tile):
                dropped += 1
                continue
            used[tile] = true
            list.append({"kind": str(entry.kind), "tile": [tile.x, tile.y]})
        out[str(town_key)] = list
    if dropped > 0:
        w.append("%d damaged town decoration entr%s removed." % [dropped, "y was" if dropped == 1 else "ies were"])
    return out
