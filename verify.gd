extends SceneTree
var world: Node
var state: Node
var failures: Array[String] = []
var shape := RectangleShape2D.new()
var guard := preload("res://tests/test_guard.gd").new()
func _initialize() -> void:
    call_deferred("run_checks")
func check(ok: bool, message: String) -> void:
    if not ok:
        failures.append(message)
        print("FAIL ",message)
func free_at(at: Vector2) -> bool:
    var q := PhysicsShapeQueryParameters2D.new()
    q.shape = shape
    q.transform = Transform2D(0,at+Vector2(0,5))
    q.collision_mask = 2
    return world.get_world_2d().direct_space_state.intersect_shape(q).is_empty()
func flood(layout: Dictionary, step_value: float) -> Dictionary:
    var origin := Vector2(layout.spawn[0],layout.spawn[1])
    var todo: Array[Vector2i] = [Vector2i.ZERO]
    var index := 0
    var seen := {}
    var queued := {Vector2i.ZERO:true}
    var size := Vector2(layout.size[0],layout.size[1])
    var limits := Rect2(-size/2,size)
    while index<todo.size():
        var cell: Vector2i = todo[index]
        index+=1
        var pos := origin+Vector2(cell)*step_value
        if not limits.has_point(pos) or not free_at(pos):continue
        seen[cell]=pos
        for direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
            var next: Vector2i = cell+direction
            if not queued.has(next):
                queued[next]=true
                todo.append(next)
    return seen
func run_checks() -> void:
    shape.size = Vector2(14,12)
    if not guard.begin(self, "verify"): return
    state = root.get_node("GameState")
    world = load("res://scenes/world/world.tscn").instantiate()
    root.add_child(world)
    await process_frame
    world.ui.call("_start","casual")
    await physics_frame
    await physics_frame
    # Closed doors block their passage; opening removes that same body.
    for id in ["bathroom","bedroom"]:
        world.geometry.door_states[id] = false
    world.geometry.call("rebuild","apartment")
    await physics_frame
    await physics_frame
    for id in ["bathroom","bedroom"]:
        var body: StaticBody2D = world.geometry.door_bodies[id]
        check(body.collision_layer==2,id+" initially closed")
        check(bool(world.geometry.call("toggle_door",id,Vector2.ZERO)),id+" can open")
        check(body.collision_layer==0,id+" open passage")
    world.doors = world.geometry.door_states.duplicate()
    world.call("_remember_navigation")
    # Exact walkable targets; prompt proximity alone is insufficient.
    var apt: Dictionary = world.layouts.apartment
    for xy in [Vector2(1035,820),Vector2(1035,850),Vector2(980,330),Vector2(980,205)]:
        var at: Vector2 = (xy-Vector2(768,512))*0.65
        check(free_at(at),"exact apartment floor target "+str(xy))
    for key in world.layouts:
        var layout: Dictionary = world.layouts[key]
        world.call("_move_to",key,Vector2(layout.spawn[0],layout.spawn[1]))
        await physics_frame
        await physics_frame
        check(free_at(world.player.global_position),"spawn clear: "+key)
        var reachable := flood(layout,10 if key!="city" else 18)
        for place in world.places:
            if place.location!=key:continue
            var goal := Vector2(place.door[0],place.door[1])
            var reached := false
            var best := INF
            for pos in reachable.values():
                best=minf(best,pos.distance_to(goal))
                if best<28:
                    reached=true
                    break
            check(reached,"reachable "+place.id+" (closest "+str(snappedf(best,1))+" px)")
        print("CHECKED ",key," | reachable floor cells ",reachable.size())
    # Travel by actual E actions; each entry returns to its original gate.
    var city_entries: Array = world.places.filter(func(p):return p.location=="city" and p.action=="enter")
    for p in city_entries:
        world.return_stack=[]
        world.call("_remember_navigation")
        world.call("_move_to","city",Vector2(p.door[0],p.door[1]))
        await physics_frame
        await physics_frame
        check(free_at(world.player.global_position),"city entrance clear "+p.id)
        world.call("_interact",p)
        await physics_frame
        await physics_frame
        check(free_at(world.player.global_position),"interior arrival clear "+p.id)
        check(state.location==p.destination,"enter destination "+p.id)
        world.call("_leave")
        await physics_frame
        await physics_frame
        check(free_at(world.player.global_position),"return entrance clear "+p.id)
        check(state.location=="city" and world.player.global_position.distance_to(Vector2(p.door[0],p.door[1]))<20,"return to same door "+p.id)
    # Nested university navigation and persisted return stack.
    var gate: Dictionary = city_entries.filter(func(p):return p.id=="city_gate")[0]
    world.call("_interact",gate)
    var lecture: Dictionary = world.places.filter(func(p):return p.id=="city_campus_lecture")[0]
    world.call("_interact",lecture)
    state.player_position=world.player.global_position
    check(state.save_game(),"save write")
    var cash: int = state.money
    state.money=1
    check(state.load_game() and state.money==cash,"save/load stats")
    world.call("restore_location")
    check(state.location=="lecture_hall","save/load interior location")
    check(world.return_stack.size()==2,"save/load return stack")
    world.call("_leave")
    check(state.location=="city_campus","leave classroom to correct campus")
    world.call("_leave")
    check(state.location=="city","leave campus to city")
    for screen in ["show_pause","show_settings","show_world_map","show_trading","show_poker","show_chess","show_market_game","show_campus_info"]:
        world.ui.call(screen)
        await process_frame
        check(world.ui.modal_open,screen+" opens")
        var minutes: float = state.minutes
        await process_frame
        check(is_equal_approx(minutes,state.minutes),screen+" pauses time")
        world.ui.call("_close")
    state.save_settings()
    check(FileAccess.file_exists(state.settings_path),"settings persisted")
    for asset in DirAccess.get_files_at("res://art"):
        if asset.ends_with(".webp"):check(load("res://art/"+asset) is Texture2D,"texture "+asset)
    print("RESULT: ",failures.size()," failures")
    world.queue_free()
    await process_frame
    guard.finish(self, failures.size())

