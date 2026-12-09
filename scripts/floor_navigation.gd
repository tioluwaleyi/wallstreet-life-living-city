extends RefCounted
var grid := AStarGrid2D.new()
var layout: Dictionary
func build(data: Dictionary, doors: Dictionary = {}) -> void:
    layout=data
    var size:=Vector2(data.size[0],data.size[1])
    grid.region=Rect2i(Vector2i.ZERO,Vector2i(ceili(size.x/20),ceili(size.y/20)))
    grid.cell_size=Vector2(20,20)
    grid.offset=-size/2+Vector2(10,10)
    grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    grid.update()
    for y in range(grid.region.size.y):
        for x in range(grid.region.size.x):
            var id:=Vector2i(x,y)
            var point:=grid.get_point_position(id)+Vector2(0,5)
            var solid:=false
            for a in data.obstacles:
                if Rect2(a[0],a[1],a[2],a[3]).grow(11).has_point(point):solid=true;break
            if not solid:
                for vertices in data.get("polygons",[]):
                    var poly:=PackedVector2Array()
                    for v in vertices:poly.append(Vector2(v[0],v[1]))
                    if Geometry2D.is_point_in_polygon(point,poly):solid=true;break
            for door in data.get("doors",[]):
                if not doors.get(door.id,false) and Rect2(door.a[0],door.a[1]-5,door.b[0]-door.a[0],10).grow(11).has_point(point):solid=true
            grid.set_point_solid(id,solid)
func nearest(at: Vector2) -> Vector2i:
    var base:=Vector2i((at-grid.offset)/20)
    for radius in range(35):
        for dy in range(-radius,radius+1):
            for dx in range(-radius,radius+1):
                var id:=base+Vector2i(dx,dy)
                if grid.is_in_boundsv(id) and not grid.is_point_solid(id):return id
    return Vector2i.ZERO
func position(at: Vector2) -> Vector2:
    return grid.get_point_position(nearest(at))
func route(start: Vector2,end: Vector2) -> PackedVector2Array:
    return grid.get_point_path(nearest(start),nearest(end))
