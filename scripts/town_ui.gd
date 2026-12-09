extends "res://scripts/minigames_ui.gd"
func show_building(data: Dictionary) -> void:
    _open();_label(str(data.name).to_upper())
    _label(str(data.description))
    var activities: Dictionary={"moonbean":"Order drinks or food, talk to Mina, and recharge.","recruitment_office":"Meet Grace, practice interviews, and find a paid student shift.","research_lab":"Solve research exercises and build Knowledge.","finance_club":"Play chess, draw poker or timed arithmetic.","recreation":"Visit the gym, lounge and study areas.","lecture_hall":"Attend an interactive lesson.","classroom":"Work through class questions.","computer_lab":"Try programming and research exercises.","library":"Study and answer a learning exercise.","cafeteria":"Choose a meal or drink from the menu.","residence":"Rest or study in student housing.","apartment":"Sleep, cook, study, shower or use your wardrobe.","bank_office":"Practice finance questions and discuss careers.","firm_office":"Use the trading terminal, complete work or challenge a trader.","tech_office":"Meet an engineer and try technical work."}
    _label(activities.get(data.get("destination",""),"Explore the grounds and meet people inside."))
    _label("Head to the front entrance and press E to go inside.")
    if world.player.position.distance_to(Vector2(data.door[0],data.door[1]))<55:
        _button("Enter now",func():
            _close()
            for p in world.places:
                if p.id==data.id:world.call("_interact",p);break)
    _button("Walk to entrance",func():_close();world.call("walk_to_building",data))
    _button("Back to town",func():_close())
func show_build_palette() -> void:
    if not world.town.visible:return
    _open();_label("MAKE THE TOWN YOURS")
    _label("Place a decoration on empty grass. Roads, paths and entrances stay clear. Left click places; right click or Esc finishes. F5 saves your changes.")
    for kind in ["tree","bench","flowerbed","path"]:
        var choice: String=kind
        _button(choice.capitalize()+" · $"+str(world.town.PRICES[choice]),func():_close();world.town.placement=choice;world.call("_say","Click empty grass to place "+choice+". Esc finishes."))
    _label("This phase supports decorations and paths. Existing buildings have fixed plots.")
    _button("Return",func():_close())
func show_pause() -> void:
    super.show_pause()
    _button("Daily goals [Q]",func():show_goals())
    _button("Character & wardrobe",func():show_wardrobe())
    if world.town.visible:_button("Decorate town [B]",func():show_build_palette())

func show_town_prop(data: Dictionary) -> void:
    _open();_label("A MOMENT IN TOWN")
    _label("Take a seat and watch the town go by." if data.kind=="bench" else "The fountain brings a quiet rhythm to the square.")
    _button("Sit for 15 minutes · +5 Energy, -3 Stress" if data.kind=="bench" else "Take a break · 10 minutes, -2 Stress",func():
        if data.kind=="bench":
            world.player.position=Vector2(data.door[0],data.door[1])
            world.player.sitting=true;world.player.facing=Vector2.DOWN
            GameState.energy=mini(100,GameState.energy+5)
        GameState.stress=maxi(0,GameState.stress-(3 if data.kind=="bench" else 2))
        GameState.advance_time(15 if data.kind=="bench" else 10)
        _close();world.call("_say","A short break in the town square."))
    _button("Keep exploring",func():_close())

var editing_name:=""
var editing_gender:="male"
var editing_outfit:="original"
func setup(owner: Node2D) -> void:
    super.setup(owner)
    var goals:=Button.new()
    goals.text="Daily goals [Q]"
    goals.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    goals.position=Vector2(-500,12)
    goals.size=Vector2(140,40)
    goals.pressed.connect(func():show_goals() if GameState.started else show_start())
    add_child(goals)
func show_wardrobe() -> void:
    editing_name=GameState.player_name
    editing_gender=GameState.player_gender
    editing_outfit=GameState.player_outfit
    _wardrobe_screen()
func _wardrobe_screen() -> void:
    _open();_label("YOUR CHARACTER & WARDROBE")
    _portrait(editing_gender,editing_name,editing_outfit)
    var input:=LineEdit.new()
    input.text=editing_name;input.placeholder_text="Your name";input.max_length=24
    input.text_changed.connect(func(value):editing_name=value)
    column.add_child(input)
    _button("Male"+(" · selected" if editing_gender=="male" else ""),func():editing_gender="male";_wardrobe_screen())
    _button("Female"+(" · selected" if editing_gender=="female" else ""),func():editing_gender="female";_wardrobe_screen())
    var options:=OptionButton.new()
    for outfit in GameState.OUTFITS:options.add_item(str(outfit).capitalize())
    options.selected=GameState.OUTFITS.find(editing_outfit)
    options.item_selected.connect(func(index):editing_outfit=GameState.OUTFITS[index];_wardrobe_screen())
    column.add_child(options)
    _label("Change your jacket colour while keeping the same character. Your stats and progress stay with you.")
    _button("Apply appearance",func():
        GameState.set_identity(editing_name,editing_gender,editing_outfit)
        _close();world.call("_say","Appearance updated for "+GameState.player_name+". F5 saves your changes."))
    _button("Cancel changes",func():_close())
func show_goals() -> void:
    _open();_label("DAILY GOALS · DAY %d"%GameState.day)
    _label("Complete activities around town, then collect each reward here. A new set starts with each game day.")
    for goal in GameState.goal_definitions():
        var key: String=goal.key
        var claimed: bool=GameState.goal_claimed(key)
        var ready: bool=GameState.goal_ready(key)
        _label(("COLLECTED · " if claimed else "READY · " if ready else "TO DO · ")+str(goal.title))
        _label(str(goal.help))
        var button:=Button.new()
        button.text="Collected" if claimed else "Collect $%d"%goal.reward
        button.disabled=claimed or not ready
        button.pressed.connect(func():GameState.claim_goal(key);show_goals())
        column.add_child(button)
    _button("View town map",func():show_world_map())
    _button("Return to game",func():_close())
