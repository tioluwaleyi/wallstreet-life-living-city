extends Node2D
@onready var player: CharacterBody2D = $Player
@onready var info: Label = $HUD/TopPanel/Info
@onready var prompt: Label = $HUD/BottomPanel/Prompt
@onready var notice: Label = $HUD/BottomPanel/Notice
var places: Array = []
var visual: Node2D
var geometry: Node2D
var npcs: Array[Node2D] = []
var cars: Array[Node2D] = []
var ui: CanvasLayer
var message_timer := 0.0
var layouts: Dictionary = {}
var return_stack: Array = []
var doors: Dictionary = {}
var seated := false
var navigator: RefCounted
var actor_data: Array=[]
var town: Node2D
var lighting: CanvasModulate
var room_visual: Node2D

func _ready() -> void:
    lighting=CanvasModulate.new()
    add_child(lighting)
    places = JSON.parse_string(FileAccess.get_file_as_string("res://data/places.json"))
    visual = Node2D.new()
    visual.set_script(load("res://scripts/city_visuals.gd"))
    add_child(visual)
    move_child(visual, 0)
    geometry = Node2D.new()
    geometry.set_script(load("res://scripts/city_geometry.gd"))
    add_child(geometry)
    layouts = JSON.parse_string(FileAccess.get_file_as_string("res://data/layouts.json"))
    navigator=load("res://scripts/floor_navigation.gd").new()
    actor_data=JSON.parse_string(FileAccess.get_file_as_string("res://data/actors.json"))
    room_visual=Node2D.new()
    room_visual.set_script(load("res://scripts/room_visuals.gd"))
    room_visual.z_index=-1
    player.z_index=20
    add_child(room_visual)
    town=Node2D.new()
    town.set_script(load("res://scripts/town_scene.gd"))
    add_child(town)
    ui = CanvasLayer.new()
    ui.layer = 4
    ui.set_script(load("res://scripts/town_ui.gd"))
    add_child(ui)
    ui.call("setup", self)
    GameState.finance_notice.connect(_say)
    if GameState.started:
        restore_location()
    else:
        ui.call("show_start")
    _say("Welcome to Wallstreet Life. Study, work, and grow your career!")

func _process(delta: float) -> void:
    _update_camera()
    _update_lighting()
    if not GameState.started: return
    _refresh_hud()
    if ui.get("modal_open"): return
    GameState.tick(delta)
    GameState.player_position = player.global_position
    if Input.is_action_just_pressed("save_game"):
        _remember_navigation()
        _say(ui.call("save_message",GameState.save_game()))
    if Input.is_action_just_pressed("load_game"):
        var loaded: bool=GameState.load_game()
        if loaded: restore_location()
        _say(ui.call("load_message",loaded))
    var nearby := _nearest_place()
    if Input.is_action_just_pressed("interact") and not nearby.is_empty():
        _interact(nearby)
    if message_timer > 0.0:
        message_timer -= delta
        if message_timer <= 0.0: notice.text = ""

func _nearest_place() -> Dictionary:
    var closest: Dictionary = {}
    var best := 55.0 if GameState.location == "city" else 44.0
    for p in places:
        if p["location"] != GameState.location: continue
        var d: Array = p["door"]
        var target := Vector2(d[0],d[1])
        var dist := player.global_position.distance_to(target)
        if dist < best:
            best = dist
            closest = p
    for actor in npcs:
        if not is_instance_valid(actor):continue
        var distance: float=player.global_position.distance_to(actor.global_position)
        if distance<minf(best,65.0):
            best=distance
            closest={"id":actor.details.id,"name":"Talk to "+actor.details.name,"location":GameState.location,"door":[actor.position.x,actor.position.y],"action":"talk","role":actor.details.role,"gender":actor.details.gender,"outfit":actor.details.outfit,"hours":[0,24]}
    if town.visible:
        for data in town.interactable_props():
            var at:=Vector2(data.at[0],data.at[1])+Vector2(0,24)
            var distance:=player.position.distance_to(at)
            if distance<minf(best,45):
                best=distance
                closest={"id":"town_"+data.kind,"name":"Rest on bench" if data.kind=="bench" else "Visit fountain","door":[at.x,at.y],"action":"town_prop","kind":data.kind,"hours":[0,24]}
    return closest

func _interact(p: Dictionary) -> void:
    player.walk_route.clear()
    var action: String = p["action"]
    if action == "enter":
        _enter(p)
        return
    if action == "exit":
        _leave()
        return
    if action == "door":
        if geometry.call("toggle_door",p.door_id,player.global_position+Vector2(0,5)):
            doors = geometry.get("door_states").duplicate()
            visual.set("door_states",doors)
            _say("Door opened." if doors.get(p.door_id,false) else "Door closed.")
        else: _say("Step away from the doorway before closing it.")
        _remember_navigation()
        return
    if not GameState.is_open(p):
        _say("Closed! Opens %02d:00–%02d:00." % [p["hours"][0],p["hours"][1]])
        return
    match action:
        "town_prop":ui.call("show_town_prop",p)
        "talk":ui.call("show_conversation",p)
        "cafe_menu":ui.call("show_cafe_menu")
        "recruiter":ui.call("show_recruiter")
        "gym":ui.call("show_gym")
        "lesson":ui.call("show_lesson","class")
        "library_activity":ui.call("show_lesson","library")
        "research_activity":ui.call("show_lesson","research")
        "work_activity":ui.call("show_work_menu")
        "social":ui.call("show_conversation",{"id":"club_peer","name":"Club member","role":"student"})
        "dorm_rest":ui.call("show_residence")
        "draw_poker":ui.call("show_draw_poker")
        "chess_board":ui.call("show_chess_board")
        "arithmetic":ui.call("show_arithmetic")
        "market_challenge":ui.call("show_market_challenge")
        "office_work": _shift()
        "campus_info": ui.call("show_campus_info")
        "campus_network":
            GameState.network = mini(100,GameState.network+2)
            GameState.advance_time(30)
            _say("Met classmates: +2 Network, 30 minutes.")
        "fitness":
            GameState.stress = maxi(0,GameState.stress-10)
            GameState.energy = maxi(0,GameState.energy-5)
            GameState.advance_time(30)
            _say("Fitness session: -10 Stress, -5 Energy.")
        "shower", "wash":
            GameState.stress = maxi(0,GameState.stress-5)
            GameState.advance_time(15 if action == "shower" else 5)
            _say("Freshened up: -5 Stress.")
        "poker": ui.call("show_poker")
        "chess_game": ui.call("show_chess")
        "market_game": ui.call("show_market_game")
        "neighbor": _say("A neighbor lives here. Your own apartment is private.")
        "wardrobe":ui.call("show_wardrobe")
        "goals":ui.call("show_goals")
        "home_study":
            player.global_position = Vector2(p.door[0],p.door[1])
            player.set("sitting",true)
            player.set("facing",Vector2.UP)
            if GameState.energy >= 8:
                GameState.energy -= 8
                GameState.knowledge += 1
                GameState.advance_time(45)
                _say("Studied at home: +1 Knowledge, -8 Energy.")
            else: _say("Too tired to study.")
        "cook":
            if GameState.money >= 4:
                GameState.money -= 4
                GameState.energy = mini(100,GameState.energy+20)
                GameState.advance_time(30)
                _say("Cooked a meal: -$4, +20 Energy.")
            else: _say("Need $4 for ingredients.")
        "sleep":
            # Home utilities are a bill, so sleeping is never blocked by low cash.
            GameState.pay_bill(5)
            GameState.energy = 100
            GameState.stress = maxi(0,GameState.stress-25)
            GameState.advance_time(480)
            if GameState.is_overdrawn(): _say("Slept 8 hours: full Energy, -25 Stress. $5 utilities charged to your overdraft ($%d)." % GameState.money)
            else: _say("Slept 8 hours: full Energy, -25 Stress, $5 utilities.")
        "librarian": _say("Librarian: Study for GPA, build your network, then find an internship.")
        "study":
            if GameState.energy < 10: _say("Too tired to study.")
            else:
                GameState.energy -= 10
                GameState.stress = clampi(GameState.stress + (8 if GameState.path == "ivy" else 4), 0, 100)
                GameState.knowledge += 1
                GameState.advance_time(60)
                _say("Studied! +1 Knowledge, -10 Energy, +1 hour.")
        "rest":
            if GameState.money < 5: _say("Rest costs $5 for utilities. Earn a shift first.")
            else:
                GameState.money -= 5
                GameState.energy = mini(100,GameState.energy + 35)
                GameState.stress = maxi(0,GameState.stress - 18)
                GameState.advance_time(120)
                _say("Rested: $5 utilities, +35 energy, -18 stress.")
        "coffee":
            if GameState.money < 8: _say("Not enough cash for coffee.")
            else:
                GameState.money -= 8
                GameState.energy = mini(100,GameState.energy + 15)
                _say("Coffee: -$8, +15 energy.")
        "recruit": _career_check()
        "internship": _internship()
        "shift": _shift()
        "trade": ui.call("show_trading")
        "class":
            if GameState.energy < 12: _say("Too tired for class.")
            else:
                GameState.energy -= 12
                GameState.knowledge += 2
                GameState.stress = mini(100, GameState.stress + (7 if GameState.path == "ivy" else 4))
                GameState.advance_time(90)
                _say("Class completed: +2 Knowledge, -12 Energy.")
        "tech_job":
            _shift()
            _say("Technology district: completed a paid software shift.")
        "research":
            if GameState.energy >= 12:
                GameState.energy -= 12
                GameState.knowledge += 2
                GameState.reputation = mini(100,GameState.reputation+1)
                GameState.advance_time(90)
                _say("AI research session: +2 Knowledge, +1 Reputation.")
            else:_say("Too tired for research.")
        "chess":
            GameState.stress = maxi(0,GameState.stress-12)
            GameState.advance_time(60)
            _say("Recreation: -12 Stress, +1 hour.")
        "coffee_chat":
            if GameState.money >= 10:
                GameState.money -= 10
                GameState.network = mini(100,GameState.network+4)
                GameState.advance_time(45)
                _say("Coffee chat: -$10, +4 Network.")
            else:_say("Need $10 for a coffee chat.")
        "groceries":
            if GameState.money >= 12:
                GameState.money -= 12
                GameState.energy = mini(100,GameState.energy+20)
                _say("Groceries: -$12, +20 Energy.")
            else:_say("Need $12 for groceries.")

func _career_check() -> void:
    if GameState.semester <= 8:
        _say("Finish eight semesters of college before the analyst ladder.")
    elif GameState.career == "Intern" and GameState.knowledge >= 8 and GameState.reputation >= 12 and GameState.gpa >= 2.5:
        GameState.career = "Analyst"
        GameState.money += 150
        _say("Promoted to Analyst! +$150 bonus.")
    elif GameState.career in ["Analyst", "Junior Analyst"] and GameState.knowledge >= 15 and GameState.reputation >= 30 and GameState.network >= 25:
        GameState.career = "Associate"
        GameState.money += 400
        _say("Promoted to Associate! +$400 bonus.")
    else: _say("Analyst: GPA 2.5, Knowledge 8, Rep 12. Associate: Knowledge 15, Rep 30, Network 25.")

func _internship() -> void:
    if GameState.semester <= 8 or GameState.gpa < 2.5 or GameState.network < 12:
        _say("Internship needs graduation, GPA 2.5 and Network 12.")
    elif GameState.career == "College Student":
        GameState.career = "Intern"
        GameState.reputation += 5
        GameState.money += 75
        _say("Internship secured! +$75, +5 reputation.")
    else: _shift()

func _shift() -> void:
    if GameState.energy < 15: _say("Need 15 energy to work a shift.")
    else:
        GameState.energy -= 15
        GameState.money += 45 if GameState.career == "College Student" else 80
        GameState.reputation = mini(100, GameState.reputation + 2)
        GameState.network = mini(100, GameState.network + (3 if GameState.path == "ivy" else 2))
        GameState.stress = mini(100, GameState.stress + 5)
        GameState.advance_time(240)
        GameState.record_activity("shift")
        _say("Shift complete! Paid wages, +2 reputation, +2 network.")

func _move_to(next: String, at: Vector2) -> void:
    GameState.location = next
    GameState.player_position = at
    _remember_navigation()
    restore_location()
    _say(str(layouts[next].get("description","Entered "+str(layouts[next].title)+". Walk to E markers or people to interact.")))
    GameState.visited[next]=true

func restore_location() -> void:
    if not layouts.has(GameState.location): GameState.location = "apartment"
    return_stack = GameState.navigation.get("stack",[]).duplicate(true)
    doors = GameState.navigation.get("doors",{}).duplicate()
    town.call("configure",GameState.location,player)
    if layouts[GameState.location].get("kind","")=="town":
        layouts[GameState.location]=town.collision_layout
        geometry.layouts[GameState.location]=town.collision_layout
    player.walk_route=PackedVector2Array()
    geometry.set("door_states",doors.duplicate())
    geometry.call("rebuild", GameState.location)
    visual.set("location", GameState.location)
    visual.set("door_states",doors.duplicate())
    player.global_position = GameState.player_position
    room_visual.call("show_layout",layouts[GameState.location])
    navigator.build(layouts[GameState.location],doors)
    _spawn_people()
    visual.set("player",player)
    player.set("sitting",false)
    _update_camera()
    player.get_node("Camera2D").reset_smoothing()
    _refresh_hud()
    # A loaded profile may carry an unread semester report.
    ui.call_deferred("show_pending_summary")

func _update_camera() -> void:
    if not layouts.has(GameState.location): return
    var camera: Camera2D = player.get_node("Camera2D")
    var layout: Dictionary = layouts[GameState.location]
    var outdoors: bool=layout.get("kind","")=="town"
    camera.position = Vector2.ZERO if outdoors else -player.position
    player.z_index=201+int((player.position.y+float(layout.size[1])/2)/4) if outdoors else 20
    var zoom_value: float = GameState.settings.get("city_zoom",1.0) if GameState.location == "city" else float(layout.zoom)
    camera.zoom = Vector2.ONE*zoom_value
    if outdoors:
        var half := Vector2(layout.size[0],layout.size[1])/2
        camera.limit_left = -int(half.x)
        camera.limit_right = int(half.x)
        camera.limit_top = -int(half.y)
        camera.limit_bottom = int(half.y)
    else:
        camera.limit_left = -100000
        camera.limit_right = 100000
        camera.limit_top = -100000
        camera.limit_bottom = 100000
    player.move_speed = float(GameState.settings.get("move_speed",170))
    visual.set("markers_enabled",GameState.settings.get("markers",true))

func _remember_navigation() -> void:
    GameState.navigation = {"stack":return_stack.duplicate(true),"doors":doors.duplicate()}

func _enter(p: Dictionary) -> void:
    return_stack.append({"location":GameState.location,"at":p.door})
    _remember_navigation()
    var dest: String = p.destination
    var spawn: Array = layouts[dest].spawn
    _move_to(dest,Vector2(spawn[0],spawn[1]))

func _leave() -> void:
    if return_stack.is_empty():
        _remember_navigation()
        var fallback: Array = layouts.city.spawn
        for entrance in places:
            if entrance.location == "city" and entrance.get("destination","") == GameState.location:
                fallback = entrance.door
                break
        _move_to("city",Vector2(fallback[0],fallback[1]))
        return
    var destination: Dictionary = return_stack.pop_back()
    _remember_navigation()
    _move_to(destination.location,Vector2(destination.at[0],destination.at[1]))

func _refresh_hud() -> void:
    var cash: String = ("OVERDRAWN $%d" if GameState.is_overdrawn() else "$%d") % GameState.money
    info.text = "DAY %d  %s  %s  Energy %d/100  Stress %d\n%s | GPA %.2f | Knowledge %d | Network %d | Rep %d" % [GameState.day, GameState.display_time(), cash, GameState.energy, GameState.stress, GameState.career, GameState.gpa, GameState.knowledge, GameState.network, GameState.reputation]
    var nearby := _nearest_place()
    prompt.text = "[E] " + str(nearby.name) + " | Esc: settings" if not nearby.is_empty() else "WASD: move | E: enter / talk | Click: building | B: decorate | M: map"
    ui.call("set_location_title",layouts.get(GameState.location,{}).get("title","Wallstreet Life"))

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo: return
    if event.physical_keycode == KEY_B and GameState.started and not ui.get("modal_open") and town.visible:
        ui.call("show_build_palette")
        get_viewport().set_input_as_handled()
    elif event.physical_keycode == KEY_ESCAPE:
        if town.visible and not town.placement.is_empty():
            town.placement=""
            town.queue_redraw()
            get_viewport().set_input_as_handled()
            return
        if ui.get("modal_open") and GameState.started: ui.call("_close")
        elif GameState.started: ui.call("show_pause")
        get_viewport().set_input_as_handled()
    elif event.physical_keycode == KEY_Q and GameState.started and not ui.get("modal_open"):
        ui.call("show_goals")
        get_viewport().set_input_as_handled()
    elif event.physical_keycode == KEY_J and GameState.started and not ui.get("modal_open"):
        ui.call("show_journal")
        get_viewport().set_input_as_handled()
    elif event.physical_keycode == KEY_M and GameState.started and not ui.get("modal_open"):
        ui.call("show_world_map")
        get_viewport().set_input_as_handled()

func _say(msg: String) -> void:
    notice.text = msg
    message_timer = 7.0


func _spawn_people() -> void:
    for actor in npcs:
        actor.queue_free()
    npcs.clear()
    for data in actor_data:
        if data.location!=GameState.location:continue
        var actor:=CharacterBody2D.new()
        actor.set_script(load("res://scripts/npc_actor.gd"))
        add_child(actor)
        actor.call("setup",data,navigator)
        npcs.append(actor)

func town_changed() -> void:
    geometry.layouts[GameState.location]=town.collision_layout
    geometry.call("rebuild",GameState.location)
    layouts[GameState.location]=town.collision_layout
    navigator.build(town.collision_layout,doors)
    _say("Decoration placed. F5 saves your town.")
func walk_to_building(data: Dictionary) -> void:
    player.walk_route=navigator.route(player.position,Vector2(data.door[0],data.door[1]))
    _say("Walking to "+str(data.name)+". Press E at its door to enter.")
func _unhandled_input(event: InputEvent) -> void:
    if not GameState.started or ui==null or ui.get("modal_open") or not town.visible:return
    if event is InputEventMouseButton and event.pressed:
        if event.button_index==MOUSE_BUTTON_RIGHT:
            town.placement="";town.queue_redraw()
        elif event.button_index==MOUSE_BUTTON_LEFT:
            if not town.placement.is_empty():town.call("place",town.placement,town.world_tile(get_global_mouse_position()))
            else:
                var building: Dictionary=town.call("building_at",get_global_mouse_position())
                if not building.is_empty():ui.call("show_building",building)

func _update_lighting() -> void:
    var outdoors: bool=layouts.get(GameState.location,{}).get("kind","")=="town"
    var hour: float=GameState.minutes/60
    var daylight:=1.0
    if hour<6 or hour>=21:daylight=0.0
    elif hour<8:daylight=(hour-6)/2
    elif hour>18:daylight=(21-hour)/3
    lighting.color=Color("687992").lerp(Color.WHITE,daylight) if outdoors else Color.WHITE
