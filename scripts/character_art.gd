extends RefCounted
const SHEET=preload("res://art/people-v5.webp")
static var frames: Array=[]
static func region(gender: String,facing: Vector2,step_time: float,moving: bool) -> Rect2:
    if frames.is_empty():frames=JSON.parse_string(FileAccess.get_file_as_string("res://art/people-v5-frames.json"))
    var row:=0
    if absf(facing.x)>absf(facing.y):row=1
    elif facing.y<0:row=2
    if gender=="female":row+=3
    var frame:=1
    if moving:frame=[0,1,2,1][int(step_time*.65)%4]
    var a: Array=frames[row][frame]
    return Rect2(a[0],a[1],a[2],a[3])
static func portrait(gender: String) -> Texture2D:
    var atlas:=AtlasTexture.new()
    atlas.atlas=load("res://art/portraits-v5.webp")
    var portraits: Array=JSON.parse_string(FileAccess.get_file_as_string("res://art/portraits-v5-frames.json"))
    var a: Array=portraits[1 if gender=="female" else 0]
    atlas.region=Rect2(a[0],a[1],a[2],a[3])
    return atlas
static func draw_actor(node: Node2D,gender: String,facing: Vector2,step_time: float,moving: bool,sitting: bool=false) -> void:
    var source:=region(gender,facing,step_time,moving)
    var height:=49.0 if sitting else 72.0
    var width:=height*source.size.x/source.size.y
    node.draw_set_transform(Vector2(0,10),0,Vector2(1,.32))
    node.draw_circle(Vector2.ZERO,12,Color(.05,.1,.12,.23))
    var mirror: bool=absf(facing.x)>absf(facing.y) and facing.x<0
    node.draw_set_transform(Vector2.ZERO,0,Vector2(-1 if mirror else 1,1))
    node.draw_texture_rect_region(SHEET,Rect2(-width/2,12-height,width,height),source)
    node.draw_set_transform(Vector2.ZERO)

const OUTFITS=["original","navy","teal","burgundy","charcoal"]
static var materials: Dictionary={}
static func outfit_material(outfit: String) -> ShaderMaterial:
    if materials.has(outfit):return materials[outfit]
    var mat:=ShaderMaterial.new()
    mat.shader=load("res://scripts/outfit.gdshader")
    var colors: Dictionary={"navy":Color("243c61"),"teal":Color("236d72"),"burgundy":Color("792b48"),"charcoal":Color("42434a")}
    mat.set_shader_parameter("enabled",colors.has(outfit))
    mat.set_shader_parameter("outfit_color",colors.get(outfit,Color.WHITE))
    materials[outfit]=mat
    return mat
