extends Control
var towns: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/towns.json"))
func _draw() -> void:
    var key: String=GameState.location
    var at:=GameState.player_position
    if not towns.has(key):
        var stack: Array=GameState.navigation.get("stack",[])
        key="city"
        for i in range(stack.size()-1,-1,-1):
            if towns.has(stack[i].location):key=stack[i].location;at=Vector2(stack[i].at[0],stack[i].at[1]);break
    var t: Dictionary=towns[key]
    var scale_xy:=size/Vector2(t.width,t.height)
    draw_rect(Rect2(Vector2.ZERO,size),Color("71986b"))
    for x in t.vertical_roads:draw_rect(Rect2((x-1)*scale_xy.x,0,3*scale_xy.x,size.y),Color("4a5d65"))
    for y in t.horizontal_roads:draw_rect(Rect2(0,(y-1)*scale_xy.y,size.x,3*scale_xy.y),Color("4a5d65"))
    for path in t.get("paths",[]):draw_rect(Rect2(Vector2(path[0],path[1])*scale_xy,Vector2(path[2],path[3])*scale_xy),Color("c7c4ad"))
    if key=="city":
        draw_rect(Rect2(0,68*scale_xy.y,size.x,4*scale_xy.y),Color("477d85"))
        draw_rect(Rect2(47*scale_xy.x,68*scale_xy.y,3*scale_xy.x,4*scale_xy.y),Color("4a5d65"))
    for b in t.buildings:
        var r: Array=b.tile_rect
        var rect:=Rect2(Vector2(r[0],r[1])*scale_xy,Vector2(r[2],r[3])*scale_xy)
        draw_rect(rect,Color("c1a779"));draw_rect(rect,Color("214c51"),false,1)
        var labels: Dictionary={"northbridge_gate":"Northbridge","college_library_city":"Library","bank":"Bank","exchange":"Exchange","firm":"Trading firm","research":"Research","recruitment":"Recruiter","tech":"Technology","apartment":"Your home","cafe":"Moonbean","library":"Library","recreation":"Recreation","finance_club_city":"Mind sports","city_gate":"University"}
        var title: String=labels.get(b.id,b.name)
        if str(b.id).begins_with("town_home"):title="Residence"
        if key!="city":title=str(b.name).replace("Computer Laboratory","Lab").replace("Student Residence","Residence").replace("Lecture Hall","Lecture").replace("Campus Library","Library")
        draw_string(ThemeDB.fallback_font,rect.position+Vector2(2,rect.size.y/2),title,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x-4,7,Color("193a3e"))
    var dot: Vector2=(at/32+Vector2(t.width,t.height)/2)*scale_xy
    draw_circle(dot,5,Color("ffda73"));draw_arc(dot,8,0,TAU,20,Color.WHITE,1.5)
