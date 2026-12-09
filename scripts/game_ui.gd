extends CanvasLayer
var selected_name := "Alex"
var selected_outfit := "original"
var selected_gender := "male"
const CHARACTER_ART=preload("res://scripts/character_art.gd")
var modal_open := false
var summary_showing := false
var backdrop: ColorRect
var card: PanelContainer
var column: VBoxContainer
var world: Node2D
var location_label: Label
var menu_button: Button
var scroll: ScrollContainer

func setup(owner: Node2D) -> void:
    world = owner
    backdrop = ColorRect.new()
    backdrop.color = Color(0.04,0.07,0.12,0.86)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(backdrop)
    card = PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color("234b50")
    style.border_color = Color("cda86b")
    style.set_border_width_all(3)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 14
    style.content_margin_bottom = 14
    card.add_theme_stylebox_override("panel", style)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.add_child(center)
    card.custom_minimum_size = Vector2(530,380)
    center.add_child(card)
    scroll = ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(570,520)
    card.add_child(scroll)
    column = VBoxContainer.new()
    column.custom_minimum_size = Vector2(535,0)
    scroll.add_child(column)
    column.add_theme_constant_override("separation", 10)
    backdrop.visible = false
    var toolbar := HBoxContainer.new()
    toolbar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    toolbar.position = Vector2(-350,12)
    toolbar.size = Vector2(335,40)
    add_child(toolbar)
    var map_button := Button.new()
    map_button.text = "City Map [M]"
    map_button.pressed.connect(func(): show_world_map() if GameState.started else show_start())
    toolbar.add_child(map_button)
    menu_button = Button.new()
    menu_button.text = "Settings / Pause [Esc]"
    menu_button.pressed.connect(func(): show_pause() if GameState.started else show_settings())
    toolbar.add_child(menu_button)
    location_label = Label.new()
    location_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    location_label.position = Vector2(-520,58)
    location_label.size = Vector2(505,30)
    location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    location_label.add_theme_color_override("font_shadow_color",Color("142b2e"))
    location_label.add_theme_constant_override("shadow_outline_size",5)
    add_child(location_label)
    GameState.semester_finished.connect(_semester_summary)

func _open() -> void:
    # Switching from the summary to another screen (e.g. J or the pause menu) also marks it read.
    if summary_showing:
        summary_showing = false
        GameState.acknowledge_summary()
    modal_open = true
    GameState.input_locked = true
    backdrop.visible = true
    for c in column.get_children():
        column.remove_child(c)
        c.queue_free()
    scroll.scroll_vertical = 0

func _close() -> void:
    modal_open = false
    GameState.input_locked = false
    backdrop.visible = false
    # Closing the summary (Continue or Esc) marks it read; it stays in the journal.
    if summary_showing:
        summary_showing = false
        GameState.acknowledge_summary()
    # A semester that ended while another screen was open is shown as soon as that screen closes.
    if GameState.pending_summary != "":
        call_deferred("show_pending_summary")

func _label(message: String) -> void:
    var label := Label.new()
    label.text = message
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(label)

func _button(caption: String, callback: Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.pressed.connect(callback)
    column.add_child(b)

func show_start() -> void:
    _open()
    _label("WALLSTREET LIFE — COLLEGE TO TOP DOG")
    _label("Choose your player")
    _character_choices()
    var name_input:=LineEdit.new()
    name_input.placeholder_text="Your name"
    name_input.text=selected_name
    name_input.max_length=24
    name_input.text_changed.connect(func(value):selected_name=value)
    column.add_child(name_input)
    _button("Outfit: "+selected_outfit.capitalize()+" · change",func():
        selected_outfit=GameState.OUTFITS[(GameState.OUTFITS.find(selected_outfit)+1)%GameState.OUTFITS.size()]
        show_start())
    _label("Choose your college route. Each semester is 14 game days (8 semesters = 4 years).")
    _label("NORTHBRIDGE COLLEGE: $300 cash | $12,000 debt | Network 25 | Reputation 5 | Stress 25 | $12/day living costs | Faster connections")
    _button("Start at Northbridge College",func(): _start("ivy"))
    _label("CITY UNIVERSITY: $250 cash | $1,200 debt | Network 5 | Reputation 0 | Stress 5 | $6/day living costs | Slower start")
    _button("Start at City University",func(): _start("casual"))
    _button("Settings",func(): show_settings())
    if GameState.has_save():
        _button("Load Existing Save" if FileAccess.file_exists(GameState.save_path) else "Load v5 save",func(): _load_existing())

func _start(path: String) -> void:
    GameState.new_game(path,selected_gender,selected_name,selected_outfit)
    world.call("restore_location")
    _close()

func _load_existing() -> void:
    if GameState.load_game():
        world.call("restore_location")
        _close()
    else:
        _label("Could not load: " + GameState.last_load_error)

## Shown by the HUD, pause menu and F5 so save problems are never silent.
func save_message(ok: bool) -> String:
    if not ok: return "Save failed: " + GameState.last_save_error
    if GameState.last_damaged_copy != "": return "Saved. The previous save file was damaged; a copy was kept at " + GameState.last_damaged_copy
    return "Game saved."

func load_message(ok: bool) -> String:
    if not ok: return "Load failed: " + GameState.last_load_error
    if not GameState.last_load_warnings.is_empty(): return "Game loaded with %d repaired value(s): %s" % [GameState.last_load_warnings.size(), GameState.last_load_warnings[0]]
    return "Game loaded."

func show_trading() -> void:
    _open()
    _label("STOCK EXCHANGE — SIMULATED MARKET")
    _label("Share price $%.2f | Owned %d/10 | Cash $%d" % [GameState.stock_price,GameState.shares,GameState.money])
    _label("Last day P&L: $%.2f | Market value: $%.2f" % [GameState.last_pnl,float(GameState.shares)*GameState.stock_price])
    if GameState.shares > 0:
        _label("Average cost $%.2f per share | Unrealised P&L $%+.2f" % [GameState.cost_basis/GameState.shares, float(GameState.shares)*GameState.stock_price-GameState.cost_basis])
    _label("Price changes each new day using a seeded geometric random walk. No short selling or leverage.")
    _button("Buy 1 Share",func(): _execute(1))
    _button("Sell 1 Share",func(): _execute(-1))
    _button("Leave Exchange Screen",func(): _close())

func _execute(qty: int) -> void:
    var result := GameState.trade(qty)
    show_trading()
    _label(result)

func _semester_summary(_summary: String) -> void:
    # If a screen is open (sleep, lesson, shop), that screen keeps control and the
    # summary appears when it closes (see _close). It is never overwritten.
    if not modal_open: show_pending_summary()

func show_pending_summary() -> void:
    if modal_open or GameState.pending_summary == "" or not GameState.started: return
    _open()
    summary_showing = true
    _label("END OF SEMESTER")
    _label(GameState.pending_summary)
    _label("Knowledge %d | Network %d | Reputation %d | Stress %d | Debt $%d" % [GameState.knowledge,GameState.network,GameState.reputation,GameState.stress,GameState.debt])
    if GameState.semester == 9:
        _label("Graduated! Visit the Investment Bank for an internship.")
    _label("All semester reports stay in your Life & career journal [J].")
    _button("Continue",func(): _close())


func show_poker() -> void:
    _open()
    _label("RECREATION CLUB — FIVE-CARD POKER")
    _label("Practice with free chips. No cash bets or payouts.")
    _button("Deal Five Cards",func(): _deal_poker())
    _button("Back to Club",func(): _close())

func _deal_poker() -> void:
    var deck: Array = []
    for suit in ["♠","♥","♦","♣"]:
        for rank in range(2,15): deck.append({"rank":rank,"suit":suit})
    deck.shuffle()
    var hand := deck.slice(0,5)
    var ranks: Array = []
    var suits: Array = []
    var display := ""
    for card in hand:
        ranks.append(card["rank"])
        suits.append(card["suit"])
        display += str(card["rank"]) + str(card["suit"]) + "  "
    ranks.sort()
    var counts: Dictionary = {}
    for r in ranks: counts[r] = int(counts.get(r,0))+1
    var groups: Array = counts.values()
    groups.sort()
    var flush := suits.all(func(a):return a == suits[0])
    var straight: bool = int(ranks[4]) - int(ranks[0]) == 4 and counts.size() == 5
    if ranks == [2,3,4,5,14]: straight = true
    var result := "High card"
    if straight and flush: result = "Straight flush"
    elif groups == [1,4]: result = "Four of a kind"
    elif groups == [2,3]: result = "Full house"
    elif flush: result = "Flush"
    elif straight: result = "Straight"
    elif groups == [1,1,3]: result = "Three of a kind"
    elif groups == [1,2,2]: result = "Two pair"
    elif groups == [1,1,1,2]: result = "One pair"
    show_poker()
    _label("Cards: " + display)
    _label("Hand: " + result)

func show_chess() -> void:
    _open()
    _label("CHESS CLUB — TACTICAL TRAINING")
    _label("White to move: King g1, Queen h5, Bishop c4. Black King g8, pawn f7. What is the best forcing move?")
    _button("Qxf7#",func(): _chess_answer(true))
    _button("Qh8+",func(): _chess_answer(false))
    _button("Bc4-b3",func(): _chess_answer(false))
    _button("Leave Club",func(): _close())

func _chess_answer(correct: bool) -> void:
    show_chess()
    _label("Correct: Qxf7# is checkmate." if correct else "Try again: look for a queen move attacking the king.")
    if correct:
        GameState.stress = maxi(0,GameState.stress-3)

func show_market_game() -> void:
    _open()
    _label("MARKET STRATEGY — BID/ASK CHALLENGE")
    _label("A stock is quoted $99 bid / $101 ask. You buy one share immediately. What price do you pay?")
    _button("$99",func(): _market_answer(false))
    _button("$100",func(): _market_answer(false))
    _button("$101",func(): _market_answer(true))
    _button("Leave Table",func(): _close())

func _market_answer(correct: bool) -> void:
    show_market_game()
    _label("Correct! A market buy executes at the ask. +1 Knowledge." if correct else "Not quite. A market buy crosses to the seller's ask.")
    if correct:
        GameState.knowledge += 1
        GameState.advance_time(15)

func _portrait(gender: String,caption: String="",outfit: String="original") -> void:
    var picture:=TextureRect.new()
    picture.texture=CHARACTER_ART.portrait(gender)
    picture.material=CHARACTER_ART.outfit_material(outfit)
    picture.custom_minimum_size=Vector2(100,110)
    picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    column.add_child(picture)
    if caption!="":_label(caption)
func _character_choices() -> void:
    var row:=HBoxContainer.new()
    row.add_theme_constant_override("separation",20)
    column.add_child(row)
    for gender in ["male","female"]:
        var choice: String=gender
        var box:=VBoxContainer.new()
        box.custom_minimum_size=Vector2(240,0)
        row.add_child(box)
        var picture:=TextureRect.new()
        picture.texture=CHARACTER_ART.portrait(choice)
        picture.material=CHARACTER_ART.outfit_material(selected_outfit)
        picture.custom_minimum_size=Vector2(120,110)
        picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        box.add_child(picture)
        var button:=Button.new()
        button.text=("Selected: " if selected_gender==choice else "Choose ")+choice.capitalize()
        button.pressed.connect(func():selected_gender=choice;show_start())
        box.add_child(button)

func show_world_map() -> void:
    _open()
    _label("CONNECTED CITY MAP")
    _button("Return to game",func(): _close())
    var map_view := Control.new()
    map_view.set_script(load("res://scripts/map_view.gd"))
    map_view.custom_minimum_size = Vector2(530,354)
    column.add_child(map_view)
    _label("Live layout: each block is a separate building. Gold dot: your position or current building entrance. Click buildings in the world for details and a walking route.")
    _label("Northwest: Northbridge College. Southeast: City University. Northeast: Wall Street. Southwest: your apartment. Southeast: recreation and Finance Club.")
    _label("Enter a campus gate to explore its grounds. Visit Lecture Hall, Classrooms, Library, Computer Lab, Cafeteria and Administration.")
    _button("Return to game",func(): _close())

func set_location_title(value: String) -> void:
    if location_label: location_label.text = value

func show_pause() -> void:
    _open()
    _label("PAUSED · WALLSTREET LIFE")
    _button("Resume game",func(): _close())
    _button("Settings",func(): show_settings())
    _button("Life & career journal",func():call("show_journal"))
    _button("Return to room entrance",func():
        var layout: Dictionary=world.layouts[GameState.location]
        world.player.global_position=Vector2(layout.spawn[0],layout.spawn[1])
        _close())
    _button("City map",func(): show_world_map())
    _button("Save game",func():
        GameState.player_position = world.player.global_position
        world.call("_remember_navigation")
        _label(save_message(GameState.save_game())))
    _button("Load game",func():
        if GameState.load_game():
            world.call("restore_location")
            _close()
            world.call("_say",load_message(true))
        else: _label(load_message(false)))
    _label("WASD or arrows: move · E: use / enter · M: city map · Esc: pause/settings · F5: save · F9: load")

func show_settings() -> void:
    _open()
    _label("GAME SETTINGS")
    _button("Back",func(): show_pause() if GameState.started else show_start())
    var fullscreen := CheckButton.new()
    fullscreen.text = "Fullscreen"
    fullscreen.button_pressed = GameState.settings.fullscreen
    fullscreen.toggled.connect(func(value):
        GameState.settings.fullscreen = value
        if DisplayServer.get_name() != "headless":
            DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if value else DisplayServer.WINDOW_MODE_WINDOWED)
        GameState.save_settings())
    column.add_child(fullscreen)
    var markers := CheckButton.new()
    markers.text = "Show entrance and activity markers"
    markers.button_pressed = GameState.settings.markers
    markers.toggled.connect(func(value):
        GameState.settings.markers = value
        GameState.save_settings()
        world.call("_update_camera"))
    column.add_child(markers)
    _slider("City camera zoom",0.75,1.25,0.05,float(GameState.settings.city_zoom),"city_zoom")
    _slider("Walking speed",100,240,10,float(GameState.settings.move_speed),"move_speed")
    _label("Settings save automatically. Time and movement pause while menus are open.")

func _slider(title: String, minimum: float, maximum: float, step_value: float, current: float, key: String) -> void:
    var label := Label.new()
    label.text = title+": "+str(snappedf(current,0.01))
    column.add_child(label)
    var slider := HSlider.new()
    slider.min_value = minimum
    slider.max_value = maximum
    slider.step = step_value
    slider.value = current
    slider.value_changed.connect(func(value):
        GameState.settings[key] = value
        label.text = title+": "+str(snappedf(value,0.01))
        GameState.save_settings()
        world.call("_update_camera"))
    column.add_child(slider)

func show_campus_info() -> void:
    _open()
    _label("CAMPUS ADMINISTRATION")
    _label("Semester %d / 8 · Day %d / 14 · GPA %.2f" % [mini(8,GameState.semester),GameState.semester_days+1,GameState.gpa])
    _label("Lecture Hall and Classroom: attend a class for +2 Knowledge, -12 Energy and 90 minutes. Library: study. Computer Lab: research. Meet peers in the courtyard to build your network.")
    _label("Northbridge College: higher starting debt and stronger connections. City University: lower debt and a slower start. Both campuses are open to explore at any time; teaching activities are available 08:00–19:00.")
    _button("Return to campus",func(): _close())
