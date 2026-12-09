extends Node2D
var location := "city"
var layouts: Dictionary = {}
var places: Array = []
var textures: Dictionary = {}
var door_states: Dictionary = {}
var markers_enabled := true
var time := 0.0
var player: Node2D
func _ready() -> void:
    layouts = JSON.parse_string(FileAccess.get_file_as_string("res://data/layouts.json"))
    places = JSON.parse_string(FileAccess.get_file_as_string("res://data/places.json"))
    for layout in layouts.values():
        var asset: String = layout.asset
        if not textures.has(asset): textures[asset] = load("res://art/" + asset + ".webp")
func _process(delta: float) -> void:
    time += delta
    queue_redraw()
func _draw() -> void:
    if not layouts.has(location): return
    var layout: Dictionary = layouts[location]
    var size := Vector2(layout.size[0],layout.size[1])
    var source: Array = layout.region
    var texture: Texture2D = textures[layout.asset]
    if layout.get("kind","") not in ["room","town"]:
        draw_texture_rect_region(texture,Rect2(-size/2,size),Rect2(source[0],source[1],source[2],source[3]))
    # A toggled door has the exact same segment in the renderer and physics.
    for door in layout.get("doors",[]):
        var a := Vector2(door.a[0],door.a[1])
        var b := Vector2(door.b[0],door.b[1])
        var is_open: bool = door_states.get(door.id,false)
        if is_open:
            draw_line(a,a+Vector2(0,-(b-a).length()),Color("80613f"),5)
        else:
            draw_line(a,b,Color("6b452a"),9)
            draw_line(a+Vector2(0,-2),b+Vector2(0,-2),Color("bd9662"),2)
            draw_circle(b-Vector2(9,0),2,Color("f7d78a"))
    if not markers_enabled: return
    for place in places:
        if place.location != location: continue
        var p := Vector2(place.door[0],place.door[1])
        var radius := 9.0 if location == "city" else 6.0
        if layout.get("kind","")!="town" and place.action=="enter" and is_instance_valid(player) and player.position.distance_to(p)<450:
            var title: String=place.name.split("·")[0].strip_edges()
            var font:=ThemeDB.fallback_font
            var text_width:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
            var shift: float=-36.0 if abs(place.id.hash())%2==0 else -58.0
            draw_rect(Rect2(p.x-text_width/2-6,p.y+shift-14,text_width+12,20),Color("173c41"))
            draw_string(font,p+Vector2(-text_width/2,shift),title,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("ffebba"))
        draw_circle(p,radius+sin(time*2)*1.2,Color(0.07,0.2,0.21,0.8))
        draw_arc(p,radius,0,TAU,24,Color("edcb83"),1.5)
        draw_string(ThemeDB.fallback_font,p+Vector2(-3,4),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("fff2d4"))
