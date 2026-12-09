extends CharacterBody2D

@export var move_speed: float = 130.0
var facing := Vector2.DOWN
var step_time := 0.0
var sitting := false
var shown_outfit:=""
var walk_route:=PackedVector2Array()

func _ready() -> void:
    motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
    queue_redraw()

func _physics_process(delta: float) -> void:
    if shown_outfit!=GameState.player_outfit:
        shown_outfit=GameState.player_outfit
        material=ART.outfit_material(shown_outfit)
    if not GameState.started or GameState.input_locked:
        velocity = Vector2.ZERO
        return
    var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    if direction.length_squared()>0:
        walk_route.clear()
    elif not walk_route.is_empty():
        while not walk_route.is_empty() and position.distance_to(walk_route[0])<5:walk_route.remove_at(0)
        if not walk_route.is_empty():direction=(walk_route[0]-position).normalized()
    if direction.length_squared() > 0: sitting = false
    velocity = direction * move_speed
    move_and_slide()
    if direction.length_squared() > 0.01:
        facing = direction
        step_time += delta * 11.0
    else:
        step_time = 0.0
    queue_redraw()

const ART=preload("res://scripts/character_art.gd")
func _draw() -> void:
    ART.draw_actor(self,GameState.player_gender,facing,step_time,velocity.length_squared()>1,sitting)
