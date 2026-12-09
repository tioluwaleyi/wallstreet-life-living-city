extends Node2D
var layout: Dictionary = {}
var texture:=preload("res://art/objects-v6.webp")
var key_material: ShaderMaterial
func _ready() -> void:
    var shader:=Shader.new()
    shader.code="shader_type canvas_item; void fragment(){ vec4 c=texture(TEXTURE,UV); if(distance(c.rgb,vec3(0.98,0.96,0.91))<0.13) c.a=0.0; COLOR=c; }"
    key_material=ShaderMaterial.new()
    key_material.shader=shader
func show_layout(data: Dictionary) -> void:
    layout=data
    for child in get_children():child.queue_free()
    visible=data.get("kind","")=="room"
    if not visible:return
    for item in data.get("objects",[]):
        var atlas:=AtlasTexture.new()
        atlas.atlas=texture
        var a: Array=item.source
        atlas.region=Rect2(a[0],a[1],a[2],a[3])
        var sprite:=Sprite2D.new()
        sprite.texture=atlas
        var r: Array=item.rect
        sprite.position=Vector2(r[0]+r[2]/2,r[1]+r[3]/2)
        sprite.scale=Vector2(r[2]/a[2],r[3]/a[3])
        sprite.material=key_material
        sprite.z_index=5
        add_child(sprite)
    var detail:=Node2D.new()
    detail.set_script(load("res://scripts/room_details.gd"))
    detail.set("title",str(data.title))
    detail.z_index=7
    add_child(detail)
    queue_redraw()
func _draw() -> void:
    if not visible or layout.is_empty():return
    var size:=Vector2(layout.size[0],layout.size[1])
    draw_rect(Rect2(-size/2,size),Color("dcc6a4"))
    for x in range(int(-size.x/2),int(size.x/2),96):
        for y in range(int(-size.y/2),int(size.y/2),64):
            draw_texture_rect_region(texture,Rect2(x,y,minf(96,size.x/2-x),minf(64,size.y/2-y)),Rect2(780,641,78,69))
    draw_rect(Rect2(-130,-20,260,160),Color("365e6d"))
    draw_rect(Rect2(-126,-16,252,152),Color("c0a56f"),false,3)
    draw_rect(Rect2(-119,-9,238,138),Color("799b9b"),false,2)
    for rx in range(-100,110,30):
        for ry in range(9,120,30):
            draw_line(Vector2(rx,ry-4),Vector2(rx+4,ry),Color("8da8a3"),1)
            draw_line(Vector2(rx+4,ry),Vector2(rx,ry+4),Color("8da8a3"),1)
    draw_rect(Rect2(-size/2,Vector2(size.x,38)),Color("efe0bf"))
    draw_rect(Rect2(-size.x/2,-size.y/2,12,size.y),Color("a08869"))
    draw_rect(Rect2(size.x/2-12,-size.y/2,12,size.y),Color("a08869"))
    draw_rect(Rect2(-size.x/2,size.y/2-12,size.x,12),Color("a08869"))
    draw_rect(Rect2(-40,size.y/2-15,80,15),Color("446b6c"))
    var font:=ThemeDB.fallback_font
    var width:=font.get_string_size(layout.title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
    draw_rect(Rect2(-width/2-16,-size.y/2+6,width+32,29),Color("244e52"))
    draw_string(font,Vector2(-width/2,-size.y/2+27),layout.title,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("ffe4ae"))
