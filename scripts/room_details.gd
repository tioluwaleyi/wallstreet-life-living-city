extends Node2D
var title:=""
func _draw() -> void:
    var font:=ThemeDB.fallback_font
    if title.contains("Mind Sports"):
        for y in range(8):
            for x in range(8):draw_rect(Rect2(-275+x*7,-80+y*7,7,7),Color("f3deb3") if (x+y)%2==0 else Color("375c5d"))
        for pos in [Vector2(-264,-70),Vector2(-250,-63),Vector2(-237,-42),Vector2(-225,-35)]:draw_circle(pos,3,Color("202f3b"))
        draw_rect(Rect2(179,-83,80,49),Color("276454"))
        for i in range(3):
            draw_rect(Rect2(194+i*15,-70,11,19),Color("fff0d2"))
            draw_circle(Vector2(199+i*15,-61),2,Color("ac5749"))
        for i in range(4):draw_circle(Vector2(249+i%2*5,-43-i*4),3,Color("b77943"))
        for label in [["CHESS",Vector2(-270,20)],["POKER",Vector2(190,20)],["ARITHMETIC",Vector2(-75,-60)]]:
            draw_string(font,label[1],label[0],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("f4e1ae"))
    if title.contains("Cafe") or title.contains("Cafeteria"):
        if title=="Moonbean Cafe":draw_set_transform(Vector2(-365,-10))
        draw_rect(Rect2(15,-204,130,91),Color("263f3d"))
        draw_rect(Rect2(19,-200,122,83),Color("294e48"))
        for i in range(4):draw_string(font,Vector2(29,-180+i*17),["MENU","Espresso   $4","Latte          $7","Tea             $3"][i],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("f9e4b5"))
        draw_set_transform(Vector2.ZERO)
        draw_rect(Rect2(-145,-164,49,37),Color("47636b"))
        draw_rect(Rect2(-140,-157,39,13),Color("b2c7c2"))
        draw_line(Vector2(-120,-139),Vector2(-120,-128),Color("293d43"),4)
        draw_rect(Rect2(-127,-127,15,9),Color("f6e8cb"))
    if title.contains("Exchange"):
        draw_rect(Rect2(-126,-240,252,60),Color("142e41"))
        draw_string(font,Vector2(-112,-218),"FICTIONAL MARKET · LIVE QUOTE",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("f9e4b5"))
        draw_string(font,Vector2(-105,-196),"SHARE  $%.2f  |  POS %d"%[GameState.stock_price,GameState.shares],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("9cd3ae"))
