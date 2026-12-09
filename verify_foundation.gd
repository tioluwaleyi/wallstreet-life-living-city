extends SceneTree
## Phase 1 regression suite: save isolation, damaged saves, chat reward limit,
## semester summaries, overdraft rules and trading messages.
var state: Node
var world: Node
var failures: Array[String]=[]
var guard := preload("res://tests/test_guard.gd").new()
const Finance := preload("res://scripts/finance.gd")
func _initialize() -> void:call_deferred("test")
func check(ok: bool,label: String) -> void:
    print("PASS " if ok else "FAIL ",label)
    if not ok:failures.append(label)
func find_button(node: Node,caption: String) -> Button:
    if node is Button and node.text==caption and not node.is_queued_for_deletion():return node
    for child in node.get_children():
        var found:=find_button(child,caption)
        if found!=null:return found
    return null
func screen_title() -> String:
    for c in world.ui.column.get_children():
        if c is Label and not c.is_queued_for_deletion():return c.text
    return ""
func screen_text() -> String:
    var parts: Array[String]=[]
    for c in world.ui.column.get_children():
        if c is Label and not c.is_queued_for_deletion():parts.append(c.text)
    return "\n".join(parts)
func write_file(path: String,text: String) -> void:
    var f:=FileAccess.open(path,FileAccess.WRITE);f.store_string(text);f.close()
func file_fingerprint(path: String) -> String:
    if not FileAccess.file_exists(path):return "missing"
    return FileAccess.get_md5(path)+":"+str(FileAccess.get_modified_time(path))
func damaged_copies() -> Array:
    var out: Array=[]
    for name in DirAccess.get_files_at(state.save_path.get_base_dir()):
        if name.contains(".damaged-"):out.append(name)
    return out

func test() -> void:
    # Record the production save before anything runs, to prove it is untouched at the end.
    var production_save:=ProjectSettings.globalize_path("user://wallstreet_living_save.json")
    var production_before:=file_fingerprint(production_save)
    if not guard.begin(self,"foundation"):return
    state=root.get_node("GameState")
    check(guard.production_problem()=="","save, settings and v5 paths are isolated in a temp folder")
    check(not state.is_using_production_data() and not state.save_path.begins_with("user://"),"GameState reports test data mode")
    # The guard must recognise production paths. Swap them in memory only (no file access), then restore.
    var isolated:=[state.data_dir_override,state.save_path,state.settings_path]
    state.data_dir_override="";state.save_path=state.SAVE_PATH;state.settings_path=state.SETTINGS_PATH
    var detected: String=guard.production_problem()
    state.data_dir_override=isolated[0];state.save_path=isolated[1];state.settings_path=isolated[2]
    check(detected!="" and guard.production_problem()=="","guard detects production save paths and would abort ("+detected.left(50)+")")
    world=load("res://scenes/world/world.tscn").instantiate();root.add_child(world)
    await process_frame
    world.ui.call("_start","casual")
    await physics_frame
    await test_damaged_saves()
    await test_save_safety()
    test_chat_limit()
    await test_semester()
    test_finance()
    test_trading()
    test_key_guard()
    check(file_fingerprint(production_save)==production_before,"production save file is untouched by this suite")
    print("FOUNDATION RESULT: ",failures.size()," failures")
    world.queue_free();await process_frame
    guard.finish(self,failures.size())

func test_damaged_saves() -> void:
    state.money=4321
    check(state.save_game(),"baseline save written")
    var good: String=FileAccess.get_file_as_string(state.save_path)
    var cases: Dictionary={
        "empty file":"",
        "invalid JSON":"{\"version\": 10, \"money\": ",
        "JSON array":"[1,2,3]",
        "missing version":"{\"day\":1,\"minutes\":600,\"money\":5,\"location\":\"city\"}",
        "newer version":"{\"version\":99,\"day\":1,\"minutes\":600,\"money\":5,\"location\":\"city\"}",
        "too-old version":"{\"version\":3,\"day\":1,\"minutes\":600,\"money\":5,\"location\":\"city\"}",
        "missing core fields":"{\"version\":10,\"player_name\":\"X\"}"}
    for label in cases:
        write_file(state.save_path,cases[label])
        var before:=file_fingerprint(state.save_path)
        state.money=4321
        var loaded: bool=state.load_game()
        check(not loaded and state.money==4321 and state.last_load_error!="","rejects damaged save: "+label+" ("+state.last_load_error.left(60)+")")
        check(file_fingerprint(state.save_path)==before,"damaged save left unchanged on load: "+label)
    # Repairable damage: bad optional values are replaced, the rest loads.
    var data: Dictionary=JSON.parse_string(good)
    data.money="lots";data.energy=500;data.career="CEO";data.location="nowhere"
    data.navigation={"stack":[{"location":"mars","at":[0,0]}],"doors":"open"}
    data.progress.town_decor={"city":[{"kind":"tree"},{"kind":"tree","tile":["a","b"]},{"kind":"castle","tile":[10,10]},{"kind":"tree","tile":[9999,5]},{"kind":"bench","tile":[30,30]},{"kind":"tree","tile":[30,30]}],"atlantis":[{"kind":"tree","tile":[1,1]}]}
    data.progress.rewards="broken";data.progress.poker_chips="many"
    data.semester_history="x"
    write_file(state.save_path,JSON.stringify(data))
    check(state.load_game(),"repairable save loads")
    check(state.money==250 and state.energy==100 and state.career=="College Student" and state.location=="apartment","invalid values replaced with safe defaults")
    check(state.navigation.stack.is_empty() and state.navigation.doors.is_empty(),"malformed navigation reset")
    check(state.progress.town_decor.city.size()==1 and not state.progress.town_decor.has("atlantis"),"only valid decorations kept (1 of 7)")
    check(state.progress.rewards is Dictionary and not state.progress.has("poker_chips") and state.semester_history.is_empty(),"malformed progress values repaired")
    check(state.last_load_warnings.size()>=6,"repairs are reported (%d warnings)"%state.last_load_warnings.size())
    state.location="city";state.player_position=Vector2(-544,382)
    world.call("restore_location")
    await physics_frame
    check(world.town.visible and world.town.building_nodes.size()==18,"town builds from a repaired save without script errors")
    # A version 9 profile (before Phase 1 fields existed) still loads.
    var v9: Dictionary=JSON.parse_string(good)
    v9.version=9;v9.erase("semester_history");v9.erase("days_overdrawn")
    write_file(state.save_path,JSON.stringify(v9))
    check(state.load_game() and state.money==4321 and state.days_overdrawn==0 and state.semester_history.is_empty(),"version 9 save migrates with defaults")
    write_file(state.save_path,good)
    state.load_game()

func test_save_safety() -> void:
    for name in damaged_copies():DirAccess.remove_absolute(state.save_path.get_base_dir().path_join(name))
    var damaged:="{\"version\": 10, \"money\": "
    write_file(state.save_path,damaged)
    check(state.save_game(),"saving over a damaged file succeeds")
    var copies:=damaged_copies()
    check(copies.size()==1 and FileAccess.get_file_as_string(state.save_path.get_base_dir().path_join(copies[0]))==damaged,"damaged save preserved byte-for-byte before being replaced")
    check(state.last_damaged_copy!="" and str(world.ui.call("save_message",true)).contains("damaged"),"player is told a damaged save was preserved")
    check(state.validate_save_text(FileAccess.get_file_as_string(state.save_path)).ok,"replacement save is valid")
    check(state.save_game() and FileAccess.file_exists(state.save_path.get_basename()+".bak.json"),"previous valid save kept as .bak.json")
    check(not FileAccess.file_exists(state.save_path+".tmp"),"no temporary file left after saving")
    check(damaged_copies().size()==1,"a valid save is not reported as damaged")

func test_chat_limit() -> void:
    state.advance_time(1440)
    var start: int=state.network
    var rewarded:=0
    for i in range(8):
        world.ui.call("_chat",{"id":"limit_npc_%d"%i,"name":"Resident"})
        if state.network>start+rewarded*state.CHAT_NETWORK_REWARD:rewarded+=1
    check(state.network==start+state.CHAT_REWARDS_PER_DAY*state.CHAT_NETWORK_REWARD,"8 chats in one day give at most %d rewards (+%d Network)"%[state.CHAT_REWARDS_PER_DAY,state.network-start])
    check(screen_text().contains("daily limit"),"chat screen explains the daily limit")
    var day_network: int=state.network
    world.ui.call("_chat",{"id":"limit_npc_0","name":"Resident"})
    check(state.network==day_network and screen_text().contains("already caught up"),"same NPC cannot reward twice in a day")
    check(state.save_game() and state.load_game() and int(state.progress.chat_rewards.count)==state.CHAT_REWARDS_PER_DAY,"chat limit survives save and load")
    world.ui.call("_chat",{"id":"limit_npc_9","name":"Resident"})
    check(state.network==day_network,"limit still applies after reload")
    state.advance_time(1440)
    world.ui.call("_chat",{"id":"limit_npc_0","name":"Resident"})
    check(state.network==day_network+state.CHAT_NETWORK_REWARD,"limit resets the next day")
    world.ui.call("_close")

func test_semester() -> void:
    # Case 1: semester ends during residence sleep (an open screen redraws after the time jump).
    state.semester=1;state.semester_days=13;state.minutes=23*60;state.money=100;state.semester_history=[]
    world.ui.call("show_residence")
    find_button(world.ui,"Sleep eight hours · $5 utilities").pressed.emit()
    check(state.semester==2 and state.pending_summary!="","semester ends during sleep and a summary is pending")
    check(screen_title()=="STUDENT RESIDENCE","residence screen keeps control after sleeping")
    world.ui.call("_close")
    await process_frame
    check(world.ui.modal_open and screen_title()=="END OF SEMESTER","summary appears when the residence screen closes")
    find_button(world.ui,"Continue").pressed.emit()
    await process_frame
    check(not world.ui.modal_open and state.pending_summary=="","Continue dismisses the summary")
    check(state.semester_history.size()==1 and int(state.semester_history[0].semester)==1,"semester report kept in history")
    world.ui.call("show_journal")
    check(screen_text().contains("Semester 1/8 complete"),"journal shows past semester reports")
    world.ui.call("_close")
    # Case 2: semester ends during a lesson that crosses midnight.
    state.semester_days=13;state.minutes=1439.0;state.energy=100
    world.ui.call("show_lesson","class")
    world.ui.call("_answer_lesson",int(world.ui.lesson_data.answer))
    check(state.semester==3 and screen_title()!="END OF SEMESTER","lesson result stays on screen after the semester ends")
    world.ui.call("_close")
    await process_frame
    check(screen_title()=="END OF SEMESTER","summary appears after the lesson screen closes")
    # Case 3: an unread summary survives save/load and is shown after loading.
    check(state.save_game(),"save with unread summary")
    world.ui.call("_close")
    await process_frame
    check(not world.ui.modal_open and state.pending_summary=="","closing the summary any way (e.g. Esc) marks it read")
    state.semester_history=[]
    check(state.load_game() and state.pending_summary.contains("Semester 2/8") and state.semester_history.size()==2,"unread summary and history survive reload")
    world.call("restore_location")
    await process_frame
    check(world.ui.modal_open and screen_title()=="END OF SEMESTER","loaded unread summary is shown")
    find_button(world.ui,"Continue").pressed.emit()
    await process_frame
    # Case 4: semester ends during home sleep with no menu open: shown immediately.
    state.location="apartment";world.call("restore_location");await process_frame
    state.semester_days=13;state.minutes=23*60
    var bed: Dictionary=world.places.filter(func(p):return p.action=="sleep")[0]
    world.call("_interact",bed)
    check(world.ui.modal_open and screen_title()=="END OF SEMESTER","semester ending in your own bed shows the summary immediately")
    find_button(world.ui,"Continue").pressed.emit()
    await process_frame

func test_finance() -> void:
    state.path="casual";state.money=0;state.debt=1200;state.days_overdrawn=0;state.stress=10;state.reputation=20
    state.semester_days=0
    var notices: Array=[]
    var listener:=func(m):notices.append(m)
    state.finance_notice.connect(listener)
    state.advance_time(1440)
    check(state.money==-6 and state.days_overdrawn==1,"living costs can overdraw cash ($%d)"%state.money)
    check(state.stress==10+1+Finance.OVERDRAWN_STRESS and state.reputation==20,"first overdrawn day adds stress only")
    check(notices.size()==1 and str(notices[0]).contains("Overdrawn"),"player is notified about the overdraft")
    state.advance_time(1440*2)
    check(state.days_overdrawn==3 and state.reputation==19,"three overdrawn days in a row cost reputation")
    var cash: int=state.money
    world.ui.call("_order",["Espresso",4,8,2])
    check(state.money==cash,"discretionary purchases are refused while overdrawn")
    state.energy=10
    var bed: Dictionary=world.places.filter(func(p):return p.action=="sleep")[0]
    state.location="apartment";world.call("restore_location")
    state.minutes=600
    world.call("_interact",bed)
    check(state.energy==100 and state.money==cash-5,"sleeping at home is never blocked; utilities go on the overdraft")
    state.money=Finance.OVERDRAFT_LIMIT+2;var debt_before: int=state.debt
    state.advance_time(1440)
    check(state.money==Finance.OVERDRAFT_LIMIT and state.debt==debt_before+4,"costs beyond the overdraft limit are added to debt")
    check(notices.back().contains("added to your debt"),"player is told when bills move to debt")
    state.money=50
    state.advance_time(1440)
    check(state.days_overdrawn==0 and notices.back().contains("back in credit"),"overdraft clears once cash is positive")
    world.call("_refresh_hud")
    check(not world.info.text.contains("OVERDRAWN"),"HUD shows a normal balance when in credit")
    state.money=-30;world.call("_refresh_hud")
    check(world.info.text.contains("OVERDRAWN $-30"),"HUD marks an overdrawn balance")
    state.days_overdrawn=2
    check(state.save_game() and state.load_game() and state.money==-30 and state.days_overdrawn==2,"overdraft state survives save and load")
    state.finance_notice.disconnect(listener)
    state.money=200;state.days_overdrawn=0

func test_trading() -> void:
    state.money=10000;state.shares=0;state.cost_basis=0.0;state.stock_price=100.0
    var msg: String=state.trade(3)
    check(msg.begins_with("Bought 3 shares at $100.00 for $300") and state.shares==3 and state.money==9700,"buying 3 shares reports 3 shares")
    check(is_equal_approx(state.cost_basis,300.0),"cost basis tracks purchase cost")
    check(state.trade(1).begins_with("Bought 1 share at"),"single share message is singular")
    state.stock_price=110.0
    msg=state.trade(-2)
    check(msg.begins_with("Sold 2 shares at $110.00 for $220 (P&L +20)") and state.shares==2,"selling reports quantity, proceeds and P&L")
    check(is_equal_approx(state.cost_basis,200.0),"cost basis reduced proportionally on sale")
    check(state.trade(9).contains("at most 10") and state.shares==2,"holding limit enforced with a clear message")
    check(state.trade(-5).begins_with("Cannot sell 5 shares") and state.shares==2,"cannot sell more than owned")
    state.money=-10
    check(state.trade(1).contains("you have $-10") and state.shares==2,"cannot buy shares while overdrawn")
    state.trade(-2)
    check(state.shares==0 and state.cost_basis==0.0,"selling everything clears cost basis")
    state.money=200

func test_key_guard() -> void:
    world.ui.call("show_chess_board")
    var title:=screen_title()
    for key in [KEY_Q,KEY_J]:
        var ev:=InputEventKey.new();ev.physical_keycode=key;ev.pressed=true
        world.call("_unhandled_key_input",ev)
    check(screen_title()==title,"Q and J do not replace an open screen")
    world.ui.call("_close")
