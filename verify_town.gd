extends SceneTree
var world: Node
var state: Node
var failures: Array[String]=[]
var guard := preload("res://tests/test_guard.gd").new()
func _initialize() -> void:call_deferred("test")
func check(ok: bool,message: String) -> void:
    print("PASS " if ok else "FAIL ",message)
    if not ok:failures.append(message)
func test() -> void:
    if not guard.begin(self,"town"):return
    state=root.get_node("GameState")
    world=load("res://scenes/world/world.tscn").instantiate();root.add_child(world)
    await process_frame
    world.ui.call("_start","casual")
    for key in ["city","northbridge","city_campus"]:
        var layout: Dictionary=world.layouts[key]
        var spawn:=Vector2(layout.spawn[0],layout.spawn[1])
        world.call("_move_to",key,spawn)
        await physics_frame;await physics_frame
        check(world.town.ground is TileMapLayer,key+" uses actual terrain cells")
        check(world.town.ground.get_used_cells().size()==int(world.town.definition.width*world.town.definition.height),key+" all ground tiles exist")
        check(world.town.building_nodes.size()==(18 if key=="city" else 6),key+" independent building objects")
        var clear:=true;var reachable:=true
        for b in world.town.definition.buildings:
            var r: Array=b.tile_rect
            for y in range(r[1],r[1]+r[3]):
                for x in range(r[0],r[0]+r[2]):
                    if world.town.terrain(Vector2i(x,y))==2:clear=false
            var route: PackedVector2Array=world.navigator.route(spawn,Vector2(b.door[0],b.door[1]))
            if route.is_empty() or route[-1].distance_to(Vector2(b.door[0],b.door[1]))>30:reachable=false
        check(clear,key+" no building stands in a road")
        check(reachable,key+" every building has an accessible route")
    world.call("_move_to","city",Vector2(-1216,525))
    await physics_frame;await physics_frame
    check(world.town.traffic.size()==10,"ten independent traffic vehicles")
    var before:=[]
    for car in world.town.traffic:before.append(car.distance)
    await create_timer(.3).timeout
    var changed:=false
    for i in range(before.size()):
        if world.town.traffic[i].distance!=before[i]:changed=true
    check(changed,"traffic advances while town runs")
    world.ui.call("show_pause")
    var stopped: float=world.town.traffic[0].distance
    await create_timer(.2).timeout
    check(world.town.traffic[0].distance==stopped,"pause stops traffic")
    world.ui.call("_close")
    var plot: Dictionary=world.town.definition.buildings[10]
    var target:=Vector2(plot.door[0],plot.door[1])
    world.player.position=target+Vector2(100,50)
    world.call("walk_to_building",plot)
    check(not world.player.walk_route.is_empty(),"building action requests a real path")
    await create_timer(1.4).timeout
    check(world.player.position.distance_to(target)<30,"character follows path to usable entrance")
    world.player.set_physics_process(false)
    world.ui.call("show_building",plot)
    check(world.ui.modal_open,"building inspection opens")
    world.ui.call("_close")
    world.ui.call("show_build_palette")
    check(world.ui.modal_open,"decoration palette opens")
    world.ui.call("_close")
    var bench_data: Dictionary={"kind":"bench","action":"town_prop","door":[-380,410],"hours":[0,24]}
    world.ui.call("show_town_prop",bench_data)
    check(world.ui.modal_open,"park bench has a usable interaction")
    world.ui.call("_close")
    var origin:=Vector2i(1,1)
    var valid:=false
    for y in range(4,64):
        for x in range(4,92):
            var tile:=Vector2i(x,y)
            if world.town.placement_error("tree",tile).is_empty():origin=tile;valid=true;break
        if valid:break
    check(valid,"town contains valid decoration plots")
    var money: int=state.money
    check(not world.town.place("tree",Vector2i(20,30)),"roads reject decoration")
    check(not world.town.place("tree",Vector2i(5,69)),"river rejects decoration")
    var building: Dictionary=world.town.definition.buildings[0]
    check(not world.town.place("tree",Vector2i(building.tile_rect[0]+1,building.tile_rect[1]+1)),"building footprints reject decoration")
    check(not world.town.place("tree",world.town.world_tile(Vector2(building.door[0],building.door[1]))),"entrances reject decoration")
    check(state.money==money,"invalid placement does not charge")
    check(world.town.place("tree",origin),"valid decoration can be placed")
    check(state.money==money-8,"placement charges exact price")
    check(not world.town.place("tree",origin),"occupied tile rejects another object")
    var at: Vector2=world.town.tile_point(origin)
    await physics_frame;await physics_frame
    var shape:=RectangleShape2D.new();shape.size=Vector2(8,8)
    var query:=PhysicsShapeQueryParameters2D.new();query.shape=shape;query.transform=Transform2D(0,at);query.collision_mask=2
    check(not world.get_world_2d().direct_space_state.intersect_shape(query).is_empty(),"placed tree has physical collision")
    var count: int=state.progress.town_decor.city.size()
    state.player_position=world.player.position
    check(state.save_game(),"town saves")
    state.progress={};check(state.load_game(),"town save reloads")
    world.restore_location()
    check(state.progress.town_decor.city.size()==count,"decoration survives save and load")
    check(world.town.collision_layout.obstacles.size()>world.town.bases.city.obstacles.size(),"decoration collision rebuilds from save")
    state.money=0
    var another:=Vector2i(origin.x+4,origin.y)
    check(not world.town.place("bench",another),"placement respects available cash")
    check(state.money==0,"placement never makes cash negative")
    print("TOWN RESULT: ",failures.size()," failures")
    guard.finish(self,failures.size())
