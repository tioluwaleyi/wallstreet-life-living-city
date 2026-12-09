extends Node2D
var color_body: Color = Color("bd6d60")
var offset: float = 0.0
var lane_y: float = -35.0
var direction: float = 1.0
var active_district: String = "maple"
var distance: float = 0.0

func _process(delta: float) -> void:
    active_district = GameState.location
    distance = fposmod(distance + delta * 65.0, 1150.0)
    position = Vector2((-575.0 + fposmod(distance + offset, 1150.0)) * direction, lane_y)
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(-18, -10, 36, 20), color_body)
    draw_rect(Rect2(-8, -8, 15, 16), Color("a8cad1"))
    draw_rect(Rect2(-13, -12, 7, 3), Color("313948"))
    draw_rect(Rect2(8, -12, 7, 3), Color("313948"))
    draw_rect(Rect2(-13, 9, 7, 3), Color("313948"))
    draw_rect(Rect2(8, 9, 7, 3), Color("313948"))
