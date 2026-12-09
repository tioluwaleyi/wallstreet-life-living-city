extends SceneTree
var state: Node
var world: Node
var failures: Array[String]=[]
var guard := preload("res://tests/test_guard.gd").new()
const ART := preload("res://scripts/character_art.gd")
func _initialize() -> void:call_deferred("test")
func check(ok: bool,label: String) -> void:
    print("PASS " if ok else "FAIL ",label)
    if not ok:failures.append(label)
func find_button(node: Node,caption: String) -> Button:
    if node is Button and node.text==caption:return node
    for child in node.get_children():
        var found:=find_button(child,caption)
        if found!=null:return found
    return null
func test() -> void:
    if not guard.begin(self,"living"):return
    state=root.get_node("GameState")
    world=load("res://scenes/world/world.tscn").instantiate();root.add_child(world)
    await process_frame
    world.ui.selected_name="Morgan";world.ui.selected_gender="female";world.ui.selected_outfit="burgundy"
    world.ui.call("_start","casual")
    check(state.player_name=="Morgan" and state.player_gender=="female" and state.player_outfit=="burgundy","new game stores chosen identity and outfit")
    # The player applies its outfit in _physics_process. Wait (bounded) for that state change
    # instead of assuming it happened within one awaited frame.
    var outfit_applied:=false
    for i in range(30):
        if world.player.shown_outfit==state.player_outfit:outfit_applied=true;break
        await physics_frame
    check(outfit_applied and world.player.material==ART.outfit_material("burgundy"),"playable sprite uses selected outfit material")
    var original_money: int=state.money
    var original_day: int=state.day
    world.ui.call("show_wardrobe")
    world.ui.editing_name="Taylor";world.ui.editing_gender="male";world.ui.editing_outfit="navy"
    world.ui.call("_wardrobe_screen")
    find_button(world.ui,"Apply appearance").pressed.emit()
    check(state.player_name=="Taylor" and state.player_gender=="male" and state.player_outfit=="navy","wardrobe apply changes the playable identity")
    check(state.money==original_money and state.day==original_day,"wardrobe preserves career state")
    world.ui.call("show_wardrobe");world.ui.editing_name="Discard me"
    find_button(world.ui,"Cancel changes").pressed.emit()
    check(state.player_name=="Taylor","wardrobe cancel leaves identity unchanged")
    state.set_identity("   ","invalid","invalid")
    check(state.player_name=="Alex" and state.player_gender=="male" and state.player_outfit=="original","invalid and empty identity values are normalized")
    state.set_identity("Taylor","male","charcoal")
    var cash: int=state.money
    check(not state.claim_goal("coffee") and state.money==cash,"unfinished goal cannot pay")
    world.ui.call("_order",["Tea",3,5,-4])
    check(state.goal_ready("coffee"),"a real cafe order completes a daily goal")
    var after_order: int=state.money
    check(state.claim_goal("coffee") and state.money==after_order+5,"finished goal pays its stated reward")
    check(not state.claim_goal("coffee") and state.money==after_order+5,"goal cannot pay twice")
    world.ui.call("show_lesson","class")
    world.ui.call("_answer_lesson",int(world.ui.lesson_data.answer))
    check(state.goal_ready("lesson"),"a correct lesson completes a goal")
    world.ui.call("_chat",{"id":"goals_peer","name":"Classmate"})
    check(state.goal_ready("chat"),"a real conversation completes a goal")
    world.ui.call("show_goals")
    check(world.ui.modal_open,"daily goal screen opens")
    var lesson_claim:=find_button(world.ui,"Collect $15")
    if lesson_claim!=null:lesson_claim.pressed.emit()
    check(state.goal_claimed("lesson") and not state.goal_claimed("chat"),"goal button claims the correct individual objective")
    var chat_claim:=find_button(world.ui,"Collect $5")
    if chat_claim!=null:chat_claim.pressed.emit()
    check(state.goal_claimed("chat"),"second goal button claims its own reward")
    world.ui.call("_close")
    check(state.save_game(),"new identity and goals save")
    state.player_name="lost";state.player_outfit="original";state.progress={}
    check(state.load_game() and state.player_name=="Taylor" and state.player_outfit=="charcoal" and state.goal_claimed("coffee"),"identity and claimed goals survive reload")
    var old_day: int=state.day
    state.advance_time(1440)
    check(state.day==old_day+1 and not state.goal_ready("coffee") and not state.goal_claimed("coffee"),"goals reset when a new day starts")
    state.minutes=23*60+50;state.energy=100
    world.call("_shift")
    check(int(state.progress.daily_actions.day)==state.day and state.goal_ready("shift"),"shift crossing midnight counts on completion day")
    world.call("_move_to","city",Vector2(-544,382));await physics_frame
    var terrain_image: Image=world.town.ground.tile_set.get_source(0).texture.get_image()
    check(terrain_image.get_pixel(16,16).a>0.9,"terrain texture is actually populated")
    var board: Dictionary=world.places.filter(func(p):return p.id=="town_goals")[0]
    world.call("_interact",board)
    check(world.ui.modal_open,"community board opens daily goals")
    world.ui.call("_close")
    var cafe: Dictionary=world.town.definition.buildings.filter(func(p):return p.id=="cafe")[0]
    world.player.position=Vector2(cafe.door[0],cafe.door[1])
    world.ui.call("show_building",cafe)
    var enter:=find_button(world.ui,"Enter now")
    check(enter!=null,"nearby building offers direct entry")
    if enter!=null:enter.pressed.emit()
    check(state.location=="moonbean","direct entry travels to the real interior")
    world.call("_move_to","city",Vector2(-544,382))
    state.minutes=12*60;world.call("_update_lighting");var noon: Color=world.lighting.color
    state.minutes=23*60;world.call("_update_lighting")
    check(world.lighting.color!=noon,"outdoor lighting changes at night")
    world.call("_move_to","moonbean",Vector2(0,130));world.call("_update_lighting")
    check(world.lighting.color==Color.WHITE,"interiors remain lit after dark")
    # Simulate a previous v5 profile. test_guard redirected both paths into this suite's temp folder.
    state.save_game()
    var legacy: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(state.save_path))
    legacy.version=8;legacy.erase("player_name");legacy.erase("player_outfit");legacy.player_gender="female";legacy.money=777
    var old_path: String=state.previous_save_path()
    DirAccess.make_dir_recursive_absolute(old_path.get_base_dir())
    var file:=FileAccess.open(old_path,FileAccess.WRITE);file.store_string(JSON.stringify(legacy));file.close()
    check(guard.production_problem()=="","v5 import test uses only isolated files")
    DirAccess.remove_absolute(state.save_path)
    check(state.has_save() and state.load_game() and state.money==777 and state.player_gender=="female" and state.player_outfit=="original","v5 fallback import preserves old progress and gender")
    check(FileAccess.file_exists(old_path),"import leaves the v5 save intact")
    check(state.save_game() and FileAccess.file_exists(state.save_path),"imported profile saves separately as v6")
    print("LIVING CITY RESULT: ",failures.size()," failures")
    guard.finish(self,failures.size())
