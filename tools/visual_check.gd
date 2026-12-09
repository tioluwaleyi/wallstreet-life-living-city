extends SceneTree
## Windowed launch check: renders key screens to PNG files in an isolated profile.
## Run through tools/run_tests.ps1 -Visual, or directly:
##   godot --path . --windowed --script res://tools/visual_check.gd -- --wl-shots=<folder>
var guard := preload("res://tests/test_guard.gd").new()
var world: Node
var state: Node
var shots := ""

func _initialize() -> void:
    call_deferred("run")

func shot(label: String) -> void:
    for i in range(20): await process_frame
    var img: Image = root.get_viewport().get_texture().get_image()
    img.save_png(shots.path_join(label + ".png"))
    print("SHOT ", label, " ", img.get_size())

func run() -> void:
    if not guard.begin(self, "visual"): return
    shots = OS.get_temp_dir().path_join("wallstreet_life_shots")
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--wl-shots="): shots = arg.trim_prefix("--wl-shots=")
    DirAccess.make_dir_recursive_absolute(shots)
    state = root.get_node("GameState")
    state.settings.fullscreen = false
    DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
    world = load("res://scenes/world/world.tscn").instantiate()
    root.add_child(world)
    await shot("00_start_screen")
    world.ui.call("_start", "casual")
    await shot("01_apartment")
    world.call("_move_to", "city", Vector2(-544, 382))
    state.minutes = 12 * 60
    await shot("02_city_noon")
    state.minutes = 22 * 60
    await shot("03_city_night")
    state.money = -42
    state.minutes = 12 * 60
    await shot("04_hud_overdrawn")
    state.money = 250
    state.semester_days = 13
    state.minutes = 23 * 60
    world.ui.call("show_residence")
    world.ui.call("_close")
    state.advance_time(120)
    await shot("05_semester_summary")
    world.ui.call("_close")
    world.ui.call("show_journal")
    await shot("06_journal")
    world.ui.call("_close")
    world.ui.call("show_chess_board")
    await shot("07_chess")
    world.ui.call("_close")
    print("VISUAL RESULT: 0 failures")
    guard.finish(self, 0)
