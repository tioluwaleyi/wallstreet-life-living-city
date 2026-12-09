extends SceneTree
var world: Node
var state: Node
var failures: Array[String]=[]
var guard := preload("res://tests/test_guard.gd").new()
func _initialize() -> void:call_deferred("test")
func check(ok: bool,message: String) -> void:
    print("PASS " if ok else "FAIL ",message)
    if not ok:failures.append(message)
func test() -> void:
    if not guard.begin(self,"gameplay"):return
    state=root.get_node("GameState")
    world=load("res://scenes/world/world.tscn").instantiate();root.add_child(world)
    await process_frame
    world.ui.call("_start","casual")
    var ui: Node=world.ui
    world.call("_move_to","recruitment_office",Vector2(0,200))
    await physics_frame
    await physics_frame
    check(world.npcs.size()==1,"recruiter is a live character")
    var actor: CharacterBody2D=world.npcs[0]
    var start: Vector2=actor.position
    actor.idle_time=0
    for i in range(80):await physics_frame
    check(actor.position.distance_to(start)>4,"NPC walks on a computed floor route")
    world.player.position=actor.position+Vector2(20,0)
    var nearest: Dictionary=world.call("_nearest_place")
    check(nearest.action=="talk","nearby moving NPC is interactable")
    world.call("_interact",nearest)
    check(ui.modal_open,"NPC conversation opens")
    ui.call("show_recruiter")
    var money: int=state.money
    ui.call("show_work_menu");world.call("_shift")
    check(state.money==money+45,"student work before graduation pays wages")
    ui.call("show_cafe_menu")
    money=state.money
    ui.call("_order",["Latte",7,15,0])
    check(state.money==money-7 and state.progress.last_order=="Latte","chosen coffee purchase and receipt")
    state.money=1
    ui.call("_order",["Espresso",4,8,2])
    check(state.money==1,"unaffordable order does not charge")
    state.money=200;state.energy=100;state.day=1
    ui.call("_buy_membership")
    check(state.money==170 and state.progress.gym_until==7,"first gym membership is seven days")
    ui.call("_buy_membership")
    check(state.money==170,"active membership is not billed twice")
    ui.call("_workout")
    check(state.energy==92,"active membership allows workout")
    state.day=8
    ui.call("_workout")
    check(state.energy==92,"expired membership blocks workout until renewal")
    state.day=1
    ui.call("show_lesson","research")
    var knowledge: int=state.knowledge
    ui.call("_answer_lesson",int(ui.lesson_data.answer))
    check(state.knowledge==knowledge+2,"research exercise rewards correct answer")
    ui.call("_answer_lesson",int(ui.lesson_data.answer))
    check(state.knowledge==knowledge+2,"one lesson cannot pay twice")
    ui.market_round=0;ui.market_score=0;ui.npc_score=3
    money=state.money
    for i in range(5):
        ui.call("_market_next")
        ui.call("_market_submit",int(ui.market_question.answer))
    ui.call("_market_next")
    check(state.money==money+20 and ui.market_score==5,"five-round NPC trader challenge and first-win reward")
    ui.call("_market_next")
    check(state.money==money+20,"market reward cannot be claimed twice today")
    ui.call("_start_math")
    ui.call("_submit_math",str(ui.math_expected))
    check(ui.math_score==1,"timed arithmetic accepts correct answer")
    ui.math_start=Time.get_ticks_msec()-61000
    ui.call("_process",0.0)
    check(ui.active_game=="" and state.progress.best_math==1,"arithmetic ends at time limit and saves best score")
    ui.poker=null;state.progress.poker_chips=200
    ui.call("_poker_deal")
    check(state.progress.poker_chips==195,"poker ante spends practice chips only")
    var hand: Array=ui.poker.player.duplicate(true)
    for i in range(5):ui.poker.held[i]=true
    ui.call("_poker_draw")
    check(ui.poker.player==hand and ui.poker.settled,"held poker cards remain and hand settles")
    var chips: int=state.progress.poker_chips
    ui.call("_poker_draw")
    check(state.progress.poker_chips==chips,"poker settlement cannot pay twice")
    var poker: RefCounted=load("res://scripts/poker_model.gd").new()
    check(poker.evaluate([[14,0],[2,0],[3,0],[4,0],[5,0]]).name=="Straight flush","ace-low straight flush is recognized")
    check(poker.evaluate([[14,0],[14,1],[14,2],[9,0],[9,1]]).score>poker.evaluate([[13,0],[13,1],[13,2],[8,0],[8,1]]).score,"full-house ranks compare correctly")
    var chess: RefCounted=load("res://scripts/chess_rules.gd").new()
    check(chess.all_moves(1).size()==20,"chess initial position has 20 legal moves")
    var replies:=0
    for move in chess.all_moves(1):
        var branch: RefCounted=load("res://scripts/chess_rules.gd").new()
        branch.move(move[0],move[1]);replies+=branch.all_moves(-1).size()
    check(replies==400,"chess legal move count at depth two is 400")
    chess.move(Vector2i(5,6),Vector2i(5,5));chess.move(Vector2i(4,1),Vector2i(4,3));chess.move(Vector2i(6,6),Vector2i(6,4));chess.move(Vector2i(3,0),Vector2i(7,4))
    check(chess.finished() and chess.in_check(1),"chess recognizes Fool's Mate")
    chess.reset();chess.board[7][5]=0;chess.board[7][6]=0
    check(Vector2i(6,7) in chess.legal(Vector2i(4,7)),"legal castling available with clear safe path")
    chess.move(Vector2i(4,7),Vector2i(6,7))
    check(chess.piece(Vector2i(5,7))==4 and chess.piece(Vector2i(6,7))==6,"castling moves both king and rook")
    chess.reset();chess.move(Vector2i(4,6),Vector2i(4,4));chess.move(Vector2i(0,1),Vector2i(0,2));chess.move(Vector2i(4,4),Vector2i(4,3));chess.move(Vector2i(3,1),Vector2i(3,3))
    check(chess.move(Vector2i(4,3),Vector2i(3,2)) and chess.piece(Vector2i(3,3))==0,"en passant removes captured pawn")
    chess.reset()
    for y in range(8):chess.board[y]=[0,0,0,0,0,0,0,0]
    chess.board[7][4]=6;chess.board[0][4]=-6;chess.board[1][0]=1
    check(chess.move(Vector2i(0,1),Vector2i(0,0)) and chess.piece(Vector2i(0,0))==5,"promotion creates a queen")
    chess.reset()
    for y in range(8):chess.board[y]=[0,0,0,0,0,0,0,0]
    chess.board[7][4]=6;chess.board[0][0]=-6;chess.board[6][4]=4;chess.board[0][4]=-4
    check(Vector2i(5,6) not in chess.legal(Vector2i(4,6)),"pinned rook cannot expose its king")
    chess.board[6][4]=0;chess.board[0][4]=0;chess.board[0][5]=-4;chess.board[7][7]=4
    check(Vector2i(6,7) not in chess.legal(Vector2i(4,7)),"castling through an attacked square is illegal")
    ui.chess=null;ui.call("show_chess_board")
    ui.call("_chess_click",Vector2i(4,6));ui.call("_chess_click",Vector2i(4,4))
    await create_timer(.6).timeout
    check(ui.chess.turn==1 and ui.chess.last_move.size()==2,"board clicks trigger legal move and NPC reply")
    ui.call("_close")
    world.call("_remember_navigation");state.player_position=world.player.position
    check(state.save_game(),"save interactive progress")
    state.progress={}
    check(state.load_game() and state.progress.get("last_order","")=="Latte" and state.progress.get("gym_until",0)==7,"orders, membership and best scores survive load")
    print("GAMEPLAY RESULT: ",failures.size()," failures")
    world.queue_free();await process_frame;guard.finish(self,failures.size())

