extends RefCounted
## File handling for the save profile.
## Writes are atomic (temp file, read-back check, rename). Before a save replaces an existing
## file, a valid file is copied to "<name>.bak.json" and a damaged file to
## "<name>.damaged-<unix time>.json", so a damaged save is never silently overwritten.

static func read_text(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {"exists": false, "text": "", "error": ""}
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {"exists": true, "text": "", "error": "The save file could not be opened (error %d)." % FileAccess.get_open_error()}
    var text := file.get_as_text()
    file.close()
    return {"exists": true, "text": text, "error": ""}

static func backup_path(path: String) -> String:
    return path.get_basename() + ".bak.json"

static func damaged_path(path: String) -> String:
    var stamp := int(Time.get_unix_time_from_system())
    var candidate := path.get_basename() + ".damaged-%d.json" % stamp
    var n := 1
    while FileAccess.file_exists(candidate):
        candidate = path.get_basename() + ".damaged-%d-%d.json" % [stamp, n]
        n += 1
    return candidate

## is_valid: Callable(text: String) -> bool, used to decide whether the current file is damaged.
## Returns {"ok": bool, "error": String, "damaged_copy": String}.
static func write_atomic(path: String, text: String, is_valid: Callable) -> Dictionary:
    var result := {"ok": false, "error": "", "damaged_copy": ""}
    var dir := path.get_base_dir()
    if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK:
        result.error = "The save folder could not be created."
        return result
    var temp := path + ".tmp"
    var file := FileAccess.open(temp, FileAccess.WRITE)
    if file == null:
        result.error = "The save file could not be written (error %d)." % FileAccess.get_open_error()
        return result
    file.store_string(text)
    file.close()
    if FileAccess.get_file_as_string(temp) != text:
        DirAccess.remove_absolute(temp)
        result.error = "The save file could not be verified after writing."
        return result
    var existing := read_text(path)
    if existing.exists:
        if is_valid.call(existing.text):
            DirAccess.copy_absolute(path, backup_path(path))
        else:
            var copy := damaged_path(path)
            if DirAccess.copy_absolute(path, copy) != OK:
                DirAccess.remove_absolute(temp)
                result.error = "The existing save looks damaged and could not be preserved, so it was not replaced."
                return result
            result.damaged_copy = copy
    if DirAccess.rename_absolute(temp, path) != OK:
        DirAccess.remove_absolute(temp)
        result.error = "The save file could not be replaced."
        return result
    result.ok = true
    return result
