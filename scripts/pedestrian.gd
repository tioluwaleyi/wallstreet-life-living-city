extends Node2D
var outfit: Color = Color("a16e92")
var base_x: float = 0.0
var base_y: float = 0.0
var phase: float = 0.0
var active_district: String = "maple"
var elapsed: float = 0.0

func _process(delta: float) -> void:
    active_district = GameState.location
    elapsed += delta
    var drift := sin(elapsed * 0.55 + phase) * 42.0
    position = Vector2(base_x + drift, base_y if active_district == "wall" else base_y * 1.7)
    queue_redraw()

func _draw() -> void:
    draw_circle(Vector2(0, 9), 7, Color("2d3746", 0.25))
    draw_rect(Rect2(-5, 3, 4, 10), Color("303d53"))
    draw_rect(Rect2(1, 3, 4, 10), Color("303d53"))
    draw_rect(Rect2(-8, -9, 16, 15), outfit)
    draw_rect(Rect2(-6, -20, 12, 12), Color("b98363"))
    draw_rect(Rect2(-7, -22, 14, 5), Color("49394c"))
