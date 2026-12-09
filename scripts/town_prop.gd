extends Node2D
var kind:="tree"
var time:=0.0
const SHEET=preload("res://art/props-v5.webp")
var frames: Array=[]
const INDEX={"tree":0,"bench":1,"flowerbed":2,"lamp":3,"fountain":4,"signal":5}
func _process(delta: float) -> void:
    if not GameState.input_locked:time+=delta
    if kind in ["fountain","lamp","signal"]:queue_redraw()
func _draw() -> void:
    if kind=="noticeboard":
        draw_rect(Rect2(-26,-34,5,38),Color("71543e"));draw_rect(Rect2(21,-34,5,38),Color("71543e"))
        draw_rect(Rect2(-36,-69,72,42),Color("73553d"));draw_rect(Rect2(-31,-64,62,32),Color("e0caa0"))
        draw_string(ThemeDB.fallback_font,Vector2(-23,-51),"DAILY",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("24464b"))
        draw_string(ThemeDB.fallback_font,Vector2(-23,-36),"GOALS",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("24464b"))
        return
    if not INDEX.has(kind):return
    if frames.is_empty():frames=JSON.parse_string(FileAccess.get_file_as_string("res://art/props-v5-frames.json"))
    var a: Array=frames[INDEX[kind]]
    var source:=Rect2(a[0],a[1],a[2],a[3])
    var extent:=Vector2.ZERO
    if kind in ["tree","lamp","signal"]:
        extent.y=110 if kind=="tree" else 90
        extent.x=extent.y*source.size.x/source.size.y
    else:
        extent.x=56 if kind=="bench" else 50 if kind=="flowerbed" else 74
        extent.y=extent.x*source.size.y/source.size.x
    draw_set_transform(Vector2(3,1),0,Vector2(1,.3))
    draw_circle(Vector2.ZERO,extent.x*.35,Color(.08,.13,.11,.16))
    draw_set_transform(Vector2.ZERO)
    draw_texture_rect_region(SHEET,Rect2(-extent.x/2,-extent.y+5,extent.x,extent.y),source)
    if kind=="fountain":
        draw_set_transform(Vector2(0,-10),0,Vector2(1,.4))
        draw_arc(Vector2.ZERO,17+sin(time*2)*2,0,TAU,32,Color(.7,.9,.91,.55),1)
        draw_set_transform(Vector2.ZERO)
    if kind=="signal":
        var red: bool=int(Time.get_ticks_msec()/6000)%2==0
        draw_circle(Vector2(-.5,-75),3.9,Color("e05743") if red else Color("492a28"))
        draw_circle(Vector2(-.5,-62),3.9,Color("24473a") if red else Color("77c878"))
