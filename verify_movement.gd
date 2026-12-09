extends SceneTree
var world: Node
var state: Node
var failures: Array[String]=[]
var shape := RectangleShape2D.new()
var guard := preload("res://tests/test_guard.gd").new()
func _initialize() -> void:
    call_deferred("test")
func check(ok: bool, label: String) -> void:
    print("PASS " if ok else "FAIL ",label)
    if not ok:failures.append(label)
func clear_at(at: Vector2) -> bool:
    var q := PhysicsShapeQueryParameters2D.new()
    q.shape=shape
    q.transform=Transform2D(0,at+Vector2(0,5))
    q.collision_mask=2
    return world.get_world_2d().direct_space_state.intersect_shape(q).is_empty()
func walk_to(goal: Vector2) -> bool:
    var start: Vector2 = world.player.global_position
    var step_value:=6.0
    var queue: Array[Vector2i]=[Vector2i.ZERO]
    var head:=0
    var parents: Dictionary={Vector2i.ZERO:Vector2i.ZERO}
    var found:=false
    var destination:=Vector2i.ZERO
    while head<queue.size() and queue.size()<30000:
        var cell: Vector2i=queue[head]
        head+=1
        var at: Vector2=start+Vector2(cell)*step_value
        if at.distance_to(goal)<5:
            found=true
            destination=cell
            break
        for delta in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
            var next: Vector2i=cell+delta
            var point: Vector2=start+Vector2(next)*step_value
            if parents.has(next) or abs(point.x)>490 or abs(point.y)>330:continue
            if not clear_at(point):continue
            parents[next]=cell
            queue.append(next)
    if not found:
        print("No route to ",goal)
        return false
    var route: Array[Vector2]=[goal]
    var cell: Vector2i=destination
    while cell!=Vector2i.ZERO:
        route.append(start+Vector2(cell)*step_value)
        cell=parents[cell]
    route.reverse()
    for target in route:
        var movement: Vector2=target-world.player.global_position
        world.player.move_and_collide(movement)
        if world.player.global_position.distance_to(target)>1:
            print("Blocked at ",world.player.global_position," toward ",target)
            return false
    return world.player.global_position.distance_to(goal)<1
func test() -> void:
    shape.size=Vector2(16,14)
    if not guard.begin(self,"movement"):return
    state=root.get_node("GameState")
    world=load("res://scenes/world/world.tscn").instantiate()
    root.add_child(world)
    await process_frame
    world.ui.call("_start","casual")
    await physics_frame
    await physics_frame
    world.player.set_physics_process(false)
    var seat: Dictionary=world.places.filter(func(p):return p.id=="study_home")[0]
    check(walk_to(Vector2(seat.door[0],seat.door[1])),"CharacterBody walks from entrance into desk space")
    var knowledge: int=state.knowledge
    world.call("_interact",seat)
    check(world.player.sitting and state.knowledge==knowledge+1,"chair seating and study action")
    var bathroom: Dictionary=world.places.filter(func(p):return p.id=="bathroom_door")[0]
    var target:=Vector2(bathroom.door[0],bathroom.door[1])+Vector2(0,22)
    check(walk_to(target),"walk to bathroom outside doorway")
    world.call("_interact",bathroom)
    await physics_frame
    var wash: Dictionary=world.places.filter(func(p):return p.id=="sink")[0]
    check(walk_to(Vector2(wash.door[0],wash.door[1])),"walk through opened bathroom door to sink")
    var stress: int=state.stress
    world.call("_interact",wash)
    check(state.stress<=stress,"bathroom sink action")
    var shower: Dictionary=world.places.filter(func(p):return p.id=="shower")[0]
    check(walk_to(Vector2(shower.door[0],shower.door[1])),"walk to shower")
    check(walk_to(target),"walk back out of bathroom")
    world.call("_interact",bathroom)
    check(not world.doors.bathroom,"close bathroom door from outside")
    # Exercise actual UI signals rather than only opening menus.
    world.ui.call("show_settings")
    var controls: Array=world.ui.column.get_children()
    var old_marker: bool=state.settings.markers
    var toggles:=0
    var sliders:=0
    for control in controls:
        if control is CheckButton and control.text.begins_with("Show entrance"):
            control.button_pressed=not old_marker
            check(state.settings.markers==not old_marker,"settings marker toggle callback")
            control.button_pressed=old_marker
            toggles+=1
        if control is HSlider:
            var original: float=control.value
            control.value=control.min_value
            control.value=original
            sliders+=1
    check(toggles==1 and sliders==2,"visible settings controls wired")
    var saved:=ConfigFile.new()
    check(saved.load(state.settings_path)==OK,"settings reload from file")
    world.ui.call("_close")
    world.player.set_physics_process(true)
    var before: Vector2=world.player.global_position
    Input.action_press("move_left")
    for i in range(8):await physics_frame
    Input.action_release("move_left")
    check(world.player.global_position.x<before.x,"movement input drives player")
    print("MOVEMENT RESULT: ",failures.size()," failures")
    world.queue_free()
    await process_frame
    guard.finish(self,failures.size())


