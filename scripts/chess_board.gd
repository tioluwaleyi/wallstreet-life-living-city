extends Control
signal chosen(square: Vector2i)
var model: RefCounted
var selected:=Vector2i(-1,-1)
var legal: Array=[]
func _ready() -> void:
    custom_minimum_size=Vector2(310,310)
func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
        var cell:=Vector2i(event.position/(size/8))
        if cell.x in range(8) and cell.y in range(8):chosen.emit(cell)
func _draw() -> void:
    if model==null:return
    var cell:=size/8
    var symbols: Array=["","♙","♘","♗","♖","♕","♔"]
    var black: Array=["","♙","♞","♝","♜","♛","♚"]
    for y in range(8):
        for x in range(8):
            var at:=Vector2i(x,y)
            var r:=Rect2(Vector2(at)*cell,cell)
            var color:=Color("ead8b5") if (x+y)%2==0 else Color("5c8880")
            if at==selected:color=Color("d9b66d")
            draw_rect(r,color)
            if at in legal:draw_circle(r.get_center(),5,Color("25464b"))
            var value: int=model.piece(at)
            if value!=0:
                var text: String=symbols[absi(value)] if value>0 else black[absi(value)]
                var font:=ThemeDB.fallback_font
                var font_size:=int(cell.y*.74)
                var width:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
                draw_string(font,Vector2(r.get_center().x-width/2,r.position.y+cell.y*.8),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color("fff7dc") if value>0 else Color("172c37"))
            if y==7:draw_string(ThemeDB.fallback_font,r.position+Vector2(3,cell.y-3),char(97+x),HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("243b40"))
            if x==0:draw_string(ThemeDB.fallback_font,r.position+Vector2(3,10),str(8-y),HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("243b40"))
