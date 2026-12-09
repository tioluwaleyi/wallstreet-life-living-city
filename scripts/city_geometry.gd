extends Node2D
var layouts: Dictionary = {}
var building_colliders: Array[StaticBody2D] = []
var door_bodies: Dictionary = {}
var door_states: Dictionary = {}
var location := ""
func _ready() -> void:
    layouts = JSON.parse_string(FileAccess.get_file_as_string("res://data/layouts.json"))
func _add_wall(rect: Rect2) -> StaticBody2D:
    var body := StaticBody2D.new()
    body.collision_layer = 2
    body.collision_mask = 0
    var collider := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = rect.size
    collider.shape = shape
    body.position = rect.position+rect.size/2
    body.add_child(collider)
    add_child(body)
    building_colliders.append(body)
    return body
func _clear_collisions() -> void:
    for body in building_colliders:
        body.collision_layer = 0
        body.queue_free()
    building_colliders.clear()
    door_bodies.clear()
func rebuild(next: String) -> void:
    location = next
    _clear_collisions()
    if not layouts.has(location): return
    for a in layouts[location].obstacles:
        _add_wall(Rect2(a[0],a[1],a[2],a[3]))
    for vertices in layouts[location].get("polygons",[]):
        var body := StaticBody2D.new()
        body.collision_layer = 2
        body.collision_mask = 0
        var poly := CollisionPolygon2D.new()
        var points := PackedVector2Array()
        for v in vertices: points.append(Vector2(v[0],v[1]))
        poly.polygon = points
        body.add_child(poly)
        add_child(body)
        building_colliders.append(body)
    for door in layouts[location].get("doors",[]):
        var a := Vector2(door.a[0],door.a[1])
        var b := Vector2(door.b[0],door.b[1])
        var body := _add_wall(Rect2(a-Vector2(0,4),Vector2(b.x-a.x,8)))
        door_bodies[door.id] = body
        body.collision_layer = 0 if door_states.get(door.id,false) else 2
func toggle_door(id: String, feet: Vector2) -> bool:
    if not door_bodies.has(id): return false
    var body: StaticBody2D = door_bodies[id]
    # Prevent closing a door across the player's feet.
    if door_states.get(id,false) and feet.distance_to(body.position) < 22: return false
    door_states[id] = not door_states.get(id,false)
    body.collision_layer = 0 if door_states[id] else 2
    return true
