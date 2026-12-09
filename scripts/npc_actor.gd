extends CharacterBody2D
var details: Dictionary
var navigator: RefCounted
var route:=PackedVector2Array()
var destination:=Vector2.ZERO
var idle_time:=1.0
var pace:=40.0
var step:=0.0
var facing:=Vector2.DOWN
var wander_index:=0
func setup(data: Dictionary, nav: RefCounted) -> void:
    details=data
    material=ART.outfit_material(str(data.get("outfit","original")))
    navigator=nav
    collision_layer=0
    collision_mask=2
    motion_mode=CharacterBody2D.MOTION_MODE_FLOATING
    var shape:=CollisionShape2D.new()
    var box:=RectangleShape2D.new()
    box.size=Vector2(14,12)
    shape.shape=box
    shape.position=Vector2(0,5)
    add_child(shape)
    position=navigator.position(Vector2(data.at[0],data.at[1]))
    destination=position
    idle_time=1+float(abs(data.id.hash())%30)/10
func _physics_process(delta: float) -> void:
    if not GameState.started or GameState.input_locked:return
    if not route.is_empty():
        var diff: Vector2=route[0]-global_position
        if diff.length()<4:route.remove_at(0)
        else:
            velocity=diff.normalized()*pace
            facing=velocity.normalized()
            move_and_slide()
            step+=delta*9
    else:
        velocity=Vector2.ZERO
        idle_time-=delta
        if idle_time<=0:
            wander_index+=1
            var angle:=float(abs((details.id+str(wander_index)).hash())%628)/100
            var anchor:=Vector2(details.at[0],details.at[1])
            route=navigator.route(position,anchor+Vector2(cos(angle),sin(angle))*65)
            idle_time=3
    var layout: Dictionary=get_parent().layouts.get(GameState.location,{})
    z_index=200+int((position.y+float(layout.get("size",[0,0])[1])/2)/4) if layout.get("kind","")=="town" else 20
    queue_redraw()
const ART=preload("res://scripts/character_art.gd")
func _draw() -> void:
    ART.draw_actor(self,str(details.get("gender","male")),facing,step,velocity.length_squared()>1)
    if global_position.distance_to(get_parent().player.global_position)<150:
        var label: String=details.name
        var width:=ThemeDB.fallback_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
        draw_rect(Rect2(-width/2-4,-81,width+8,16),Color("183a40"))
        draw_string(ThemeDB.fallback_font,Vector2(-width/2,-69),label,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("f6e9ce"))
