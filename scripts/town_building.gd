extends Node2D
var definition: Dictionary
var texture: Texture2D
var source:=Rect2()
var footprint:=Rect2()
var visual_rect:=Rect2()
var selected:=false
var player: Node2D
var world_height:=2304.0
func setup(data: Dictionary, sheet: Texture2D, frames: Array, actor: Node2D,height: float) -> void:
    definition=data;texture=sheet;player=actor;world_height=height
    var a: Array=data.rect
    footprint=Rect2(a[0],a[1],a[2],a[3])
    position=Vector2(footprint.get_center().x,footprint.end.y)
    var frame: Array=frames[int(data.style)]
    source=Rect2(frame[0],frame[1],frame[2],frame[3])
    var width: float=footprint.size.x+26
    var sprite_height:=width*source.size.y/source.size.x
    visual_rect=Rect2(-width/2,-sprite_height,width,sprite_height)
    z_index=200+int((position.y+world_height/2)/4)
    queue_redraw()
func _process(_delta: float) -> void:
    if not is_instance_valid(player):return
    var local:=player.global_position-global_position
    var behind: bool=local.y<-15 and visual_rect.grow(15).has_point(local)
    modulate.a=.58 if behind else 1.0
    queue_redraw()
func _draw() -> void:
    if texture==null:return
    # The building has its own sprite, footprint, name and entrance.
    draw_set_transform(Vector2(0,-5),0,Vector2(1,.25))
    draw_circle(Vector2.ZERO,footprint.size.x*.52,Color(0.07,.16,.16,.22))
    draw_set_transform(Vector2.ZERO)
    draw_texture_rect_region(texture,visual_rect,source)
    if selected:draw_rect(Rect2(-footprint.size.x/2,-footprint.size.y,footprint.size.x,footprint.size.y),Color("f0cf7c"),false,3)
    var font:=ThemeDB.fallback_font
    var text: String=definition.name
    var font_size:=11
    var width:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
    draw_rect(Rect2(-width/2-7,38,width+14,20),Color("20474b"))
    draw_string(font,Vector2(-width/2,52),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("ffe9b8"))
    draw_rect(Rect2(-10,-9,20,15),Color("b8d9c7"),false,1)
func contains(point: Vector2) -> bool:
    return visual_rect.has_point(point-global_position)
