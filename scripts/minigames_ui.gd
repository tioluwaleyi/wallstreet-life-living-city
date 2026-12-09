extends "res://scripts/life_ui.gd"
var active_game:=""
var chess: RefCounted
var chess_view: Control
var selected:=Vector2i(-1,-1)
var chess_message: Label
var chess_busy:=false
var poker: RefCounted
var math_label: Label
var math_question: Label
var math_feedback: Label
var math_entry: LineEdit
var math_start:=0
var math_score:=0
var math_attempts:=0
var math_expected:=0
var market_question: Dictionary={}
var market_round:=0
var market_score:=0
var npc_score:=3
var market_answered:=false
func _open() -> void:
    active_game=""
    super._open()
func _process(_delta: float) -> void:
    if active_game=="math" and modal_open:
        var remaining:=maxi(0,60-int((Time.get_ticks_msec()-math_start)/1000))
        math_label.text="%d seconds · Correct %d · Attempts %d"%[remaining,math_score,math_attempts]
        if remaining==0:_finish_math()
func show_chess_board() -> void:
    if chess==null:chess=load("res://scripts/chess_rules.gd").new()
    if chess.turn==-1 and not chess.finished():chess.computer_move()
    _open();active_game="chess"
    _label("CHESS · WHITE vs LOCAL CLUB COMPUTER")
    _label("Click a piece, then a highlighted square. Castling and en passant are supported; promotion is to a queen.")
    chess_message=Label.new();chess_message.text=chess.status();column.add_child(chess_message)
    var center:=CenterContainer.new();column.add_child(center)
    chess_view=Control.new();chess_view.set_script(load("res://scripts/chess_board.gd"));chess_view.model=chess
    chess_view.custom_minimum_size=Vector2(320,320);center.add_child(chess_view)
    chess_view.chosen.connect(_chess_click)
    _button("Start a new chess game",func():chess.reset();selected=Vector2i(-1,-1);chess_busy=false;show_chess_board())
    _button("Leave board",func():_close();active_game="")
func _chess_click(square: Vector2i) -> void:
    if active_game!="chess" or chess_busy or chess.turn!=1 or chess.finished():return
    if selected.x>=0 and square in chess.legal(selected):
        chess.move(selected,square)
        selected=Vector2i(-1,-1)
        chess_view.selected=selected;chess_view.legal=[];chess_view.queue_redraw()
        chess_message.text=chess.status()
        if chess.finished():_chess_reward();return
        chess_busy=true
        await get_tree().create_timer(.35).timeout
        if active_game!="chess" or not modal_open:chess_busy=false;return
        chess.computer_move()
        chess_busy=false
        chess_message.text=chess.status()
        chess_view.queue_redraw()
        if chess.finished():_chess_reward()
    elif chess.piece(square)>0:
        selected=square;chess_view.selected=square;chess_view.legal=chess.legal(square);chess_view.queue_redraw()
    else:
        selected=Vector2i(-1,-1);chess_view.selected=selected;chess_view.legal=[];chess_view.queue_redraw()
func _chess_reward() -> void:
    if chess.status().contains("You win") and GameState.claim_daily("chess_win",0,2):
        GameState.advance_time(20)
        _label("First win today: +2 Knowledge.")
func show_draw_poker() -> void:
    _open();active_game="poker"
    _label("FIVE-CARD DRAW · YOU vs LOCAL NPC")
    _label("Practice chips only. Both players ante 5 chips. Hold any cards, then draw once. Best five-card hand wins the 10-chip pot.")
    _label("Your practice chips: %d"%int(GameState.progress.get("poker_chips",200)))
    if poker==null or poker.settled:
        if poker!=null and poker.settled:
            _label(poker.result+" · You: "+poker.evaluate(poker.player).name+" · NPC: "+poker.evaluate(poker.opponent).name)
            _cards(poker.opponent,false,"NPC hand")
            _cards(poker.player,false,"Your hand")
        _button("Deal next hand · ante 5",func():_poker_deal())
    else:
        _label("NPC hand: five face-down cards")
        _cards(poker.player,true,"Your hand · click to hold")
        _button("Draw replacements and show hands",func():_poker_draw())
    if int(GameState.progress.get("poker_chips",200))<5:_button("Reset practice chips to 200",func():GameState.progress.poker_chips=200;show_draw_poker())
    _button("Leave table",func():
        if poker!=null and not poker.settled:poker.settled=true;poker.result="Hand folded; ante spent"
        active_game="";_close())
func _cards(hand: Array,can_hold: bool,title: String) -> void:
    _label(title)
    var row:=HBoxContainer.new();column.add_child(row)
    for i in range(hand.size()):
        var card:=Button.new();card.text=poker.label(hand[i]);card.custom_minimum_size=Vector2(83,72)
        card.add_theme_font_size_override("font_size",26)
        if int(hand[i][1]) in [1,2]:card.add_theme_color_override("font_color",Color("f3a6a0"))
        row.add_child(card)
        if can_hold:
            var index:=i
            card.toggle_mode=true;card.button_pressed=poker.held[i]
            card.toggled.connect(func(value):poker.held[index]=value;card.text=poker.label(hand[index])+("\nHOLD" if value else ""))
func _poker_deal() -> void:
    if poker!=null and not poker.settled:return
    var chips: int=int(GameState.progress.get("poker_chips",200))
    if chips<5:return
    GameState.progress.poker_chips=chips-5
    poker=load("res://scripts/poker_model.gd").new();poker.deal();show_draw_poker()
func _poker_draw() -> void:
    if poker==null or poker.settled:return
    var result: Dictionary=poker.draw()
    var winnings:=10 if int(result.winner)>0 else 5 if int(result.winner)==0 else 0
    GameState.progress.poker_chips=int(GameState.progress.get("poker_chips",0))+winnings
    GameState.advance_time(10)
    show_draw_poker()
func show_arithmetic() -> void:
    _open()
    _label("MENTAL ARITHMETIC · ZETAMAC-STYLE PRACTICE")
    _label("A 60-second round of addition, subtraction, multiplication and exact division. Type an answer and press Enter. Game-world time pauses during the round.")
    _label("Personal best: %d correct"%int(GameState.progress.get("best_math",0)))
    _button("Start 60-second round",func():_start_math())
    _button("Return to club",func():_close())
func _start_math() -> void:
    _open();active_game="math";math_start=Time.get_ticks_msec();math_score=0;math_attempts=0
    _label("MENTAL ARITHMETIC")
    math_label=Label.new();column.add_child(math_label)
    math_question=Label.new();math_question.add_theme_font_size_override("font_size",36);column.add_child(math_question)
    math_entry=LineEdit.new();math_entry.placeholder_text="Answer, then Enter";column.add_child(math_entry)
    math_entry.text_submitted.connect(_submit_math)
    math_feedback=Label.new();column.add_child(math_feedback)
    _button("End practice early (no daily reward)",func():_finish_math(false))
    _new_math_question();math_entry.grab_focus()
func _new_math_question() -> void:
    var kind:=randi()%4
    var a:=randi_range(2,49);var b:=randi_range(2,20)
    match kind:
        0:math_expected=a+b;math_question.text="%d + %d = ?"%[a,b]
        1:
            var hi:=maxi(a,b);var lo:=mini(a,b)
            math_expected=hi-lo;math_question.text="%d − %d = ?"%[hi,lo]
        2:a=randi_range(2,12);b=randi_range(2,12);math_expected=a*b;math_question.text="%d × %d = ?"%[a,b]
        3:math_expected=b;math_question.text="%d ÷ %d = ?"%[a*b,a]
func _submit_math(answer: String) -> void:
    if active_game!="math" or Time.get_ticks_msec()-math_start>=60000:return
    if not answer.strip_edges().is_valid_int():return
    math_attempts+=1
    if int(answer)==math_expected:
        math_score+=1;math_feedback.text="Correct!";_new_math_question()
    else:math_feedback.text="Try again."
    math_entry.clear();math_entry.grab_focus()
func _finish_math(completed: bool=true) -> void:
    if active_game!="math":return
    active_game=""
    GameState.progress.best_math=maxi(int(GameState.progress.get("best_math",0)),math_score)
    var rewarded: bool=completed and math_score>0 and GameState.claim_daily("math_round",0,2)
    if completed:
        GameState.advance_time(15)
        GameState.record_activity("arithmetic")
    _open();_label("ARITHMETIC RESULTS")
    _label("Correct %d · Attempts %d · Personal best %d"%[math_score,math_attempts,GameState.progress.best_math])
    if rewarded:_label("First completed round today: +2 Knowledge.")
    _button("Practice again",func():show_arithmetic())
    _button("Return to club",func():_close())
func show_market_challenge() -> void:
    _open()
    _label("TRADER CHALLENGE · FIVE ROUNDS")
    _label("Compete with Riley, a local NPC trader. Answer varied fictional market questions about bid, ask, spread, value and P&L. This is offline practice.")
    _label("Each answer costs 2 Energy and ten game minutes. The first challenge win each day earns $20 in game cash and 2 Knowledge.")
    _button("Begin challenge",func():
        if GameState.energy<10:_label("You need 10 Energy to start.");return
        market_round=0;market_score=0;npc_score=randi_range(2,4);_market_next())
    _button("Return to room",func():_close())
func _market_next() -> void:
    _open();active_game="market";market_answered=false
    if market_round>=5:
        var won: bool=market_score>npc_score
        var reward: bool=won and GameState.claim_daily("trader_challenge",20,2)
        _label("RESULT · You %d / 5 · Riley (NPC) %d / 5"%[market_score,npc_score])
        _label("You beat Riley!" if won else "A tie." if market_score==npc_score else "Riley wins this round. Review the explanations and try again.")
        if reward:_label("First win today: +$20 and +2 Knowledge.")
        _button("New challenge",func():show_market_challenge())
        _button("Return to room",func():_close())
        return
    market_question=_make_market_question(market_round)
    _label("ROUND %d / 5 · You %d correct · Riley target %d"%[market_round+1,market_score,npc_score])
    _label(market_question.question)
    for i in range(market_question.choices.size()):
        var answer:=i
        _button(str(market_question.choices[i]),func():_market_submit(answer))
    _button("Leave challenge",func():active_game="";_close())
func _make_market_question(kind: int) -> Dictionary:
    var bid:=randi_range(20,120);var spread:=randi_range(2,6);var ask:=bid+spread
    var quantity:=randi_range(2,9);var difference:=randi_range(2,10)
    var prompt:="";var correct:=0;var explanation:=""
    match kind%5:
        0:prompt="Market $%d bid / $%d ask. What price does a market BUY pay?"%[bid,ask];correct=ask;explanation="A market buy executes at the ask."
        1:prompt="Market $%d bid / $%d ask. What is the spread?"%[bid,ask];correct=spread;explanation="Spread = ask - bid."
        2:prompt="Buy %d shares at $%d, sell at $%d. Profit before fees?"%[quantity,bid,bid+difference];correct=quantity*difference;explanation="Profit = number of shares × price change."
        3:prompt="You own %d shares priced at $%d. Market value?"%[quantity,bid];correct=quantity*bid;explanation="Market value = quantity × current price."
        4:prompt="Market $%d bid / $%d ask. What price does a market SELL receive?"%[bid,ask];correct=bid;explanation="A market sell executes at the bid."
    var choices: Array=[correct,correct+spread+1,maxi(0,correct-spread-1)]
    choices.shuffle()
    return {"question":prompt,"choices":choices,"answer":choices.find(correct),"explanation":explanation}
func _market_submit(answer: int) -> void:
    if market_answered or active_game!="market":return
    market_answered=true
    var correct: bool=answer==int(market_question.answer)
    if correct:market_score+=1
    GameState.energy=maxi(0,GameState.energy-2);GameState.advance_time(10)
    market_round+=1
    _open();_label("Correct!" if correct else "Review the answer.")
    _label(market_question.explanation+" Answer: "+str(market_question.choices[market_question.answer]))
    _button("Next round / results",func():_market_next())

func show_poker() -> void:show_draw_poker()
func show_chess() -> void:show_chess_board()
func show_market_game() -> void:show_market_challenge()
