extends RefCounted
## Keeps a verification suite away from the player's real save data.
##
## begin() creates a unique folder under the temp directory (or under --wl-test-root=<dir>),
## points GameState at it, and refuses to continue if any save, settings or legacy path
## still resolves to the production profile. finish() deletes only that folder and quits.
##
## Usage in a suite (extends SceneTree):
##     var guard := preload("res://tests/test_guard.gd").new()
##     if not guard.begin(self, "living"): return
##     ...
##     guard.finish(self, failures.size())

const MARKER := "wl_test_"
const ROOT_ARG := "--wl-test-root="
var dir := ""
var root_dir := ""
var state: Node

func begin(tree: SceneTree, suite: String) -> bool:
    state = tree.root.get_node_or_null("GameState")
    if state == null:
        return _abort(tree, "GameState autoload is missing.")
    root_dir = OS.get_temp_dir().path_join("wallstreet_life_tests")
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with(ROOT_ARG): root_dir = arg.trim_prefix(ROOT_ARG)
    root_dir = root_dir.replace("\\", "/").simplify_path()
    dir = root_dir.path_join("%s%s_%d_%d" % [MARKER, suite, OS.get_process_id(), Time.get_ticks_usec()])
    if DirAccess.make_dir_recursive_absolute(dir) != OK:
        return _abort(tree, "Could not create the test data folder " + dir)
    state.use_data_dir(dir)
    var problem := production_problem()
    if problem != "":
        return _abort(tree, problem)
    print("TEST DATA DIR ", dir)
    return true

## Returns a description of the first unsafe path, or "" when everything is isolated.
func production_problem() -> String:
    if state.is_using_production_data():
        return "GameState is still using the production profile."
    var production_dir := _norm(ProjectSettings.globalize_path("user://"))
    var production_save := _norm(ProjectSettings.globalize_path(state.SAVE_PATH))
    var production_settings := _norm(ProjectSettings.globalize_path(state.SETTINGS_PATH))
    var real_legacy := _norm(OS.get_user_data_dir().get_base_dir().path_join("Wallstreet Life - Realistic v5"))
    var own := _norm(dir)
    var paths := {"save": state.save_path, "settings": state.settings_path, "legacy v5 save": state.previous_save_path()}
    for label in paths:
        var p: String = str(paths[label])
        if p.begins_with("user://") or p.begins_with("res://"):
            return "The %s path is not isolated: %s" % [label, p]
        var full := _norm(p)
        if full == production_save or full == production_settings:
            return "The %s path is the production file: %s" % [label, p]
        if full.begins_with(production_dir + "/") or full.begins_with(real_legacy + "/"):
            return "The %s path is inside a real profile folder: %s" % [label, p]
        if not full.begins_with(own + "/"):
            return "The %s path is outside this test's folder: %s" % [label, p]
    return ""

## Comparable form of a path: forward slashes, no "..", lower case (Windows paths are case-insensitive).
static func _norm(p: String) -> String:
    return p.replace("\\", "/").simplify_path().to_lower()

func _abort(tree: SceneTree, reason: String) -> bool:
    printerr("SAFETY ABORT: ", reason)
    print("SAFETY ABORT: ", reason)
    tree.quit(3)
    return false

## Deletes this suite's folder (and nothing else), then quits with 0 or 1.
func finish(tree: SceneTree, failure_count: int) -> void:
    cleanup()
    tree.quit(0 if failure_count == 0 else 1)

func cleanup() -> void:
    if dir == "" or not dir.get_file().begins_with(MARKER) or not dir.begins_with(root_dir + "/"):
        printerr("Cleanup skipped for unexpected folder: ", dir)
        return
    _remove_tree(dir)
    if DirAccess.dir_exists_absolute(dir): printerr("Cleanup could not remove ", dir)

func _remove_tree(path: String) -> void:
    var access := DirAccess.open(path)
    if access == null: return
    access.include_hidden = true
    for name in access.get_files(): DirAccess.remove_absolute(path.path_join(name))
    for name in access.get_directories(): _remove_tree(path.path_join(name))
    DirAccess.remove_absolute(path)
