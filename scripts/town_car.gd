extends Node2D
var route:=PackedVector2Array()
var distance:=0.0
var speed:=85.0
var road_x: Array=[]
var road_y: Array=[]
var color:=Color("c5a263")
var world_height:=2304.0
var moving:=true
var style_index:=0
func _process(delta: float) -> void:
    if route.size()<2:return
    var remaining:=distance
    var point:=route[0]
    var heading:=Vector2.RIGHT
    for i in range(route.size()):
        var a:=route[i];var b:=route[(i+1)%route.size()]
        var length:=a.distance_to(b)
        if remaining<=length:
            heading=(b-a).normalized();point=a+heading*remaining;break
        remaining-=length
    position=point;rotation=heading.angle()
    moving=true
    if absf(heading.x)>.5:
        var red: bool=int(Time.get_ticks_msec()/6000)%2==0
        if red:
            for x in road_x:
                var before: float=(float(x)-point.x)*heading.x
                if before>20 and before<50:moving=false
    else:
        var red: bool=int(Time.get_ticks_msec()/6000)%2==1
        if red:
            for y in road_y:
                var before: float=(float(y)-point.y)*heading.y
                if before>20 and before<50:moving=false
    if moving and GameState.started and not GameState.input_locked:
        var perimeter:=0.0
        for i in range(route.size()):perimeter+=route[i].distance_to(route[(i+1)%route.size()])
        distance=fposmod(distance+delta*speed,perimeter)
    z_index=190+int((position.y+world_height/2)/4)
    queue_redraw()
const SHEET=preload("res://art/cars-v6.webp")
var frames: Array=[]
func _draw() -> void:
    if frames.is_empty():frames=JSON.parse_string(FileAccess.get_file_as_string("res://art/cars-v6-frames.json"))
    var index:=style_index%6
    var a: Array=frames[index]
    var source:=Rect2(a[0],a[1],a[2],a[3])
    var width:=53.0
    var height:=width*source.size.y/source.size.x
    draw_texture_rect_region(SHEET,Rect2(-width/2,-height/2,width,height),source)
