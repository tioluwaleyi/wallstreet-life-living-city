extends Node2D
var towns: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/towns.json"))
var bases: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/layouts.json"))
var key: String=""
var definition: Dictionary={}
var ground: TileMapLayer
var building_nodes: Array=[]
var traffic: Array=[]
var actor: Node2D
var placement: String=""
var ghost:=Vector2i.ZERO
var collision_layout: Dictionary={}
const PRICES={"tree":8,"bench":12,"flowerbed":3,"path":1}
const SHEET=preload("res://art/real-buildings-v5.webp")
var frames: Array=JSON.parse_string(FileAccess.get_file_as_string("res://art/real-buildings-v5-frames.json"))
func tile_point(tile: Vector2i) -> Vector2:
    return (Vector2(tile)+Vector2(.5,.5)-Vector2(definition.width,definition.height)/2)*32
func world_tile(at: Vector2) -> Vector2i:
    return Vector2i((at/32+Vector2(definition.width,definition.height)/2).floor())
func terrain(tile: Vector2i) -> int:
    if key=="city" and tile.y>=68 and (tile.x<47 or tile.x>49):return 4
    for x in definition.vertical_roads:
        if absi(tile.x-int(x))<=1:return 2
    for y in definition.horizontal_roads:
        if absi(tile.y-int(y))<=1:return 2
    for x in definition.vertical_roads:
        if absi(tile.x-int(x))==2:return 1
    for y in definition.horizontal_roads:
        if absi(tile.y-int(y))==2:return 1
    for path in definition.get("paths",[]):
        if Rect2i(path[0],path[1],path[2],path[3]).has_point(tile):return 1
    for b in definition.buildings:
        var r: Array=b.tile_rect
        var mid:=int(r[0]+r[2]/2)
        if tile.x>=mid-1 and tile.x<=mid and tile.y>=r[1]+r[3] and tile.y<=r[1]+r[3]+4:return 1
    return 0
func configure(next: String, player: Node2D) -> void:
    for child in get_children():remove_child(child);child.queue_free()
    building_nodes.clear();traffic.clear();placement="";key=next;actor=player
    visible=towns.has(key)
    if not visible:return
    definition=towns[key];collision_layout=bases[key].duplicate(true)
    ground=TileMapLayer.new();ground.z_index=-100;ground.position=-Vector2(definition.width,definition.height)*16
    var tile_set:=TileSet.new();tile_set.tile_size=Vector2i(32,32)
    var atlas:=TileSetAtlasSource.new();atlas.texture_region_size=Vector2i(32,32)
    var img:=Image.create(160,32,false,Image.FORMAT_RGBA8)
    var source_image: Image=load("res://art/terrain-v6.webp").get_image()
    if source_image.is_compressed():source_image.decompress()
    source_image.convert(Image.FORMAT_RGBA8)
    for t in range(5):
        var width:=int(source_image.get_width()/5)
        var tile_image:=source_image.get_region(Rect2i(t*width,0,width,source_image.get_height()))
        tile_image.resize(32,32,Image.INTERPOLATE_LANCZOS)
        img.blit_rect(tile_image,Rect2i(0,0,32,32),Vector2i(t*32,0))
    atlas.texture=ImageTexture.create_from_image(img)
    for t in range(5):atlas.create_tile(Vector2i(t,0))
    tile_set.add_source(atlas,0);ground.tile_set=tile_set;add_child(ground)
    for y in range(int(definition.height)):
        for x in range(int(definition.width)):ground.set_cell(Vector2i(x,y),0,Vector2i(terrain(Vector2i(x,y)),0))
    for b in definition.buildings:
        var node:=Node2D.new();node.set_script(load("res://scripts/town_building.gd"));add_child(node)
        node.call("setup",b,SHEET,frames,actor,float(definition.height)*32);building_nodes.append(node)
    for data in definition.props:_add_prop(data)
    var saved: Array=GameState.progress.get("town_decor",{}).get(key,[])
    for data in saved:
        var tile:=Vector2i(data.tile[0],data.tile[1]);var at:=tile_point(tile)
        if data.kind=="path":ground.set_cell(tile,0,Vector2i(1,0))
        else:
            _add_prop({"kind":data.kind,"at":[at.x,at.y]})
            _decor_obstacle(data.kind,at)
    if key=="city":
        _add_traffic()
        for x in definition.vertical_roads:
            for y in definition.horizontal_roads:
                var at:=tile_point(Vector2i(x,y))+Vector2(66,-66)
                _add_prop({"kind":"signal","at":[at.x,at.y]})
    queue_redraw()
func _add_prop(data: Dictionary) -> void:
    var node:=Node2D.new();node.set_script(load("res://scripts/town_prop.gd"));node.kind=data.kind
    node.position=Vector2(data.at[0],data.at[1]);node.z_index=200+int((node.position.y+definition.height*16)/4)
    add_child(node)
func _decor_obstacle(kind: String, at: Vector2) -> void:
    if kind=="tree":collision_layout.obstacles.append([at.x-7,at.y-5,14,12])
    elif kind=="bench":collision_layout.obstacles.append([at.x-23,at.y-8,46,16])
func _add_traffic() -> void:
    var xs: Array=[];var ys: Array=[]
    for x in definition.vertical_roads:xs.append(tile_point(Vector2i(x,0)).x)
    for y in definition.horizontal_roads:ys.append(tile_point(Vector2i(0,y)).y)
    for i in range(10):
        var node:=Node2D.new();node.set_script(load("res://scripts/town_car.gd"))
        var left: float=xs[i%2]+18;var right: float=xs[2]-18
        var top: float=ys[0]+18;var bottom: float=ys[1+i%2]-18
        node.route=PackedVector2Array([Vector2(left,top),Vector2(right,top),Vector2(right,bottom),Vector2(left,bottom)])
        node.style_index=i%6
        node.distance=float(i)*227;node.speed=65+i*4;node.road_x=xs;node.road_y=ys
        node.color=Color(["caa764","728c9e","c27462","c2c7b1","547f7b"][i%5]);add_child(node);traffic.append(node)
func building_at(at: Vector2) -> Dictionary:
    var chosen: Dictionary={};var depth: float=-INF
    for node in building_nodes:
        if node.call("contains",at) and node.position.y>depth:chosen=node.definition;depth=node.position.y
    return chosen
func placement_error(kind: String,tile: Vector2i) -> String:
    if not PRICES.has(kind):return "Choose a decoration first."
    if tile.x<2 or tile.y<2 or tile.x>=definition.width-2 or tile.y>=definition.height-5:return "Keep clear of the town edge and river."
    if terrain(tile)!=0:return "Place on empty grass, away from roads and paths."
    var at:=tile_point(tile);var box:=Rect2(at-Vector2(30,30),Vector2(60,60))
    for rect in collision_layout.obstacles:
        if box.intersects(Rect2(rect[0],rect[1],rect[2],rect[3])):return "Leave room around buildings and objects."
    for b in definition.buildings:
        if at.distance_to(Vector2(b.door[0],b.door[1]))<85:return "Keep the building entrance clear."
    for p in definition.props:
        if at.distance_to(Vector2(p.at[0],p.at[1]))<48:return "That spot is occupied."
    for p in GameState.progress.get("town_decor",{}).get(key,[]):
        if tile==Vector2i(p.tile[0],p.tile[1]):return "That spot is occupied."
    if GameState.money<int(PRICES[kind]):return "You need $%d."%PRICES[kind]
    return ""
func place(kind: String,tile: Vector2i) -> bool:
    var error:=placement_error(kind,tile)
    if not error.is_empty():get_parent().call("_say",error);return false
    if not GameState.progress.has("town_decor"):GameState.progress.town_decor={}
    if not GameState.progress.town_decor.has(key):GameState.progress.town_decor[key]=[]
    GameState.progress.town_decor[key].append({"kind":kind,"tile":[tile.x,tile.y]})
    GameState.money-=int(PRICES[kind]);var at:=tile_point(tile)
    if kind=="path":ground.set_cell(tile,0,Vector2i(1,0))
    else:_add_prop({"kind":kind,"at":[at.x,at.y]});_decor_obstacle(kind,at)
    get_parent().call("town_changed");return true
func _process(_delta: float) -> void:
    if not visible:return
    if not placement.is_empty():ghost=world_tile(get_global_mouse_position());queue_redraw()
func _draw() -> void:
    if not visible or definition.is_empty():return
    var half:=Vector2(definition.width,definition.height)*16
    for x in definition.vertical_roads:
        var px:=tile_point(Vector2i(x,0)).x
        for y in range(-int(half.y)+16,int(half.y),48):draw_line(Vector2(px,y),Vector2(px,y+23),Color("eddaad"),2)
    for y in definition.horizontal_roads:
        var py:=tile_point(Vector2i(0,y)).y
        for x in range(-int(half.x)+16,int(half.x),48):draw_line(Vector2(x,py),Vector2(x+23,py),Color("eddaad"),2)
    for x in definition.vertical_roads:
        for y in definition.horizontal_roads:
            var center:=tile_point(Vector2i(x,y))
            for s in range(-2,3):
                draw_line(center+Vector2(s*12,-73),center+Vector2(s*12,-52),Color("ddd6b6"),6)
                draw_line(center+Vector2(s*12,52),center+Vector2(s*12,73),Color("ddd6b6"),6)
    if not placement.is_empty():
        var good:=placement_error(placement,ghost).is_empty()
        draw_rect(Rect2(tile_point(ghost)-Vector2(16,16),Vector2(32,32)),Color(.4,.9,.6,.6) if good else Color(.9,.3,.2,.6))
        draw_string(ThemeDB.fallback_font,tile_point(ghost)+Vector2(20,-16),placement.capitalize()+" · $"+str(PRICES[placement]),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)

func interactable_props() -> Array:
    var list: Array=[]
    for p in definition.get("props",[]):
        if p.kind in ["bench","fountain"]:list.append(p)
    for p in GameState.progress.get("town_decor",{}).get(key,[]):
        if p.kind=="bench":
            var at:=tile_point(Vector2i(p.tile[0],p.tile[1]))
            list.append({"kind":"bench","at":[at.x,at.y]})
    return list
