extends SceneTree
var world: Node
var state: Node
var failures: Array[String]=[]
var guard := preload("res://tests/test_guard.gd").new()
func _initialize() -> void:call_deferred("test")
func check(ok: bool,message: String) -> void:
    print("PASS " if ok else "FAIL ",message)
    if not ok:failures.append(message)
func find_button(node: Node,caption: String) -> Button:
    if node is Button and node.text==caption:return node
    for child in node.get_children():
        var found:=find_button(child,caption)
        if found!=null:return found
    return null
func test() -> void:
    if not guard.begin(self,"appearance"):return
    state=root.get_node("GameState")
    world=load("res://scenes/world/world.tscn").instantiate();root.add_child(world)
    await process_frame
    check(find_button(world.ui,"Choose Female")!=null,"new game offers a female player")
    find_button(world.ui,"Choose Female").pressed.emit()
    check(world.ui.selected_gender=="female","female selection button works")
    check(find_button(world.ui,"Selected: Female")!=null,"chosen player is visibly selected")
    find_button(world.ui,"Start at City University").pressed.emit()
    check(state.player_gender=="female" and state.started,"chosen female starts the actual game")
    state.money=321
    check(state.save_game(),"female profile saves")
    state.player_gender="male";state.money=1
    check(state.load_game() and state.player_gender=="female" and state.money==321,"save restores appearance and progress")
    world.restore_location()
    var art=load("res://scripts/character_art.gd")
    var male: Rect2=art.region("male",Vector2.DOWN,0,false)
    var female: Rect2=art.region("female",Vector2.DOWN,0,false)
    check(male.position.y!=female.position.y,"male and female use distinct sprite frames")
    for gender in ["male","female"]:
        for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
            var region: Rect2=art.region(gender,direction,1,true)
            check(region.size.x>15 and region.size.y>60,gender+" directional animation frame "+str(direction))
        check(art.portrait(gender) is AtlasTexture,gender+" picture uses new sprite artwork")
    var all_new:=true
    for data in world.actor_data:
        if data.get("gender","") not in ["male","female"]:all_new=false
    check(all_new,"all 35 NPC definitions have a new character appearance")
    world.call("_move_to","moonbean",Vector2(0,130))
    await physics_frame
    var barista: Dictionary=world.actor_data.filter(func(a):return a.id=="mina")[0]
    world.ui.call("show_conversation",barista)
    check(world.ui.person_gender(barista)==barista.gender,"NPC conversation picture matches world appearance")
    world.ui.call("_close")
    world.ui.call("show_start")
    find_button(world.ui,"Choose Male").pressed.emit()
    find_button(world.ui,"Start at Northbridge College").pressed.emit()
    check(state.player_gender=="male" and state.path=="ivy","male choice works with Northbridge route")
    check(state.save_game(),"male profile saves")
    state.player_gender="female"
    check(state.load_game() and state.player_gender=="male","male appearance survives reload")
    for key in ["city","northbridge","city_campus"]:
        var layout: Dictionary=world.layouts[key]
        check(layout.asset=="real-buildings-v5",key+" references realistic building kit")
    for key in ["bank_office","tech_office","lecture_hall","library","recreation","games_lounge"]:
        check(world.layouts[key].asset.ends_with("-v5"),key+" uses cleaned new environment artwork")
    var sheet: Texture2D=load("res://art/people-v5.webp")
    var pixels:=sheet.get_image()
    check(pixels.get_pixel(0,0).a==0,"character atlas has real transparent background")
    print("APPEARANCE RESULT: ",failures.size()," failures")
    guard.finish(self,failures.size())
