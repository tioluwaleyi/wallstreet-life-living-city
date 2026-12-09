extends "res://scripts/game_ui.gd"
var lesson_data: Dictionary={}
var lesson_kind:=""
var lesson_answered:=false
var conversation: Dictionary={}
const CURRICULUM=[
 {"question":"A market is $99 bid / $101 ask. Which price does an immediate buyer pay?","choices":["$99","$100","$101"],"answer":2,"explanation":"A market buy meets the lowest available selling price: the ask."},
 {"question":"You buy at $40 and sell at $46. What is profit before fees?","choices":["$6","$46","$86"],"answer":0,"explanation":"Profit is sale proceeds minus purchase cost: 46 - 40 = 6."},
 {"question":"A loop visits every item once. How does its work grow with n items?","choices":["Constant work","Roughly proportional to n","Always proportional to n squared"],"answer":1,"explanation":"One pass through n items requires roughly n steps."},
 {"question":"Why keep a separate test set when building a predictive model?","choices":["To measure performance on unseen data","To guarantee profitable trading","To make the training sample larger"],"answer":0,"explanation":"Held-out data helps reveal whether a model generalizes beyond its training examples."},
 {"question":"A portfolio has 5 shares at a price of $24. What is its market value?","choices":["$29","$120","$240"],"answer":1,"explanation":"Five shares multiplied by $24 equals $120."}
]
func show_conversation(person: Dictionary) -> void:
    conversation=person
    _open()
    _portrait(person_gender(person),str(person.get("name","Neighbor")),person_outfit(person))
    var role: String=person.get("role","student")
    var speech: String={"barista":"Welcome! What can I make for you?","recruiter":"Let's discuss your experience and the next step in your career.","scientist":"Good research starts with a clear question and an honest test.","professor":"Welcome. Ready to work through a question together?","librarian":"The reading room is open. I can help you find a study topic.","banker":"Technical skills matter, but explain your reasoning clearly.","trader":"I trade this fictional market. Shall we compare our reasoning?","engineer":"Let's solve a short technical problem before a work session.","club":"Welcome to the Mind Sports Club. Pick a board or a mental arithmetic session.","host":"The recreation center has a gym, cafe, lounge and study areas."}.get(role,"Good to see you. How is your semester going?")
    _label(speech)
    match role:
        "barista":_button("Order from the menu",func():show_cafe_menu())
        "recruiter":_button("Talk about jobs and interviews",func():show_recruiter())
        "scientist","engineer":
            _button("Try a research / coding exercise",func():show_lesson("research"))
            _button("Complete a paid work session",func():show_work_menu())
        "professor","librarian":_button("Begin an interactive lesson",func():show_lesson("class" if role=="professor" else "library"))
        "banker":
            _button("Practice a financial modeling question",func():show_lesson("class"))
            _button("Discuss internship requirements",func():show_recruiter())
        "trader":
            _button("Challenge this NPC trader",func():call("show_market_challenge"))
            _button("Open the simulated trading terminal",func():show_trading())
        "club":
            _button("Chess versus the club computer",func():call("show_chess_board"))
            _button("Five-card draw versus an NPC",func():call("show_draw_poker"))
            _button("Timed mental arithmetic",func():call("show_arithmetic"))
        "host":
            _button("Gym membership and workout",func():show_gym())
            _button("Cafe menu",func():show_cafe_menu())
        _:_button("Chat about college and careers",func():_chat(person))
    _button("End conversation",func():_close())
func _chat(person: Dictionary) -> void:
    var outcome: Dictionary=GameState.reward_chat(str(person.get("id","peer")))
    _open()
    _label(str(person.get("name","Classmate"))+": Try a class, visit the lab, then stop by the recruitment office. Come back and tell me how it went.")
    match str(outcome.reason):
        "":_label("+%d Network, 15 minutes. Networking chats left today: %d."%[GameState.CHAT_NETWORK_REWARD,int(outcome.remaining)])
        "already":_label("You already caught up with this person today. More conversation is welcome; their daily network reward has been collected.")
        _:_label("You've had %d networking chats today, the daily limit. Conversations still help your goals; Network grows again tomorrow."%GameState.CHAT_REWARDS_PER_DAY)
    _button("Continue exploring",func():_close())
func show_cafe_menu(receipt: String="") -> void:
    _open()
    _label("CAFE & CAFETERIA MENU · Cash $%d"%GameState.money)
    if receipt!="":_label(receipt)
    for item in [["Espresso",4,8,2],["Latte",7,15,0],["Tea",3,5,-4],["Sandwich",8,20,-2],["Campus meal",12,30,-3]]:
        var product: Array=item.duplicate()
        _button("%s · $%d · Energy +%d"%[product[0],product[1],product[2]],func():_order(product))
    _button("Leave counter",func():_close())
func _order(product: Array) -> void:
    var cost: int=product[1]
    if GameState.money<cost:
        show_cafe_menu("Not enough cash for this order.")
        return
    GameState.money-=cost
    GameState.energy=mini(100,GameState.energy+int(product[2]))
    GameState.stress=clampi(GameState.stress+int(product[3]),0,100)
    GameState.advance_time(10)
    GameState.record_activity("coffee")
    GameState.progress["last_order"]=str(product[0])
    show_cafe_menu("Served %s. Paid $%d; energy restored."%[product[0],cost])
func show_gym(message: String="") -> void:
    _open()
    var active: bool=int(GameState.progress.get("gym_until",0))>=GameState.day
    _label("RECREATION GYM · MEMBERSHIP")
    if message!="":_label(message)
    if active:
        _label("Membership active through day %d."%GameState.progress.gym_until)
        _button("Work out · 30 minutes / 8 Energy",func():_workout())
    else:
        _label("A seven-game-day membership costs $30 in game cash. The gym asks you to renew after expiry; nothing is billed automatically.")
        _button("Buy 7-day membership · $30",func():_buy_membership())
    _button("Leave gym desk",func():_close())
func _buy_membership() -> void:
    if int(GameState.progress.get("gym_until",0))>=GameState.day:return
    if GameState.money<30:show_gym("You need $30 for membership.");return
    GameState.money-=30
    GameState.progress.gym_until=GameState.day+6
    show_gym("Membership activated. You can now use the gym.")
func _workout() -> void:
    if int(GameState.progress.get("gym_until",0))<GameState.day:show_gym("Please renew your membership first.");return
    if GameState.energy<8:show_gym("You need at least 8 Energy.");return
    GameState.energy-=8
    GameState.stress=maxi(0,GameState.stress-12)
    GameState.advance_time(30)
    show_gym("Workout complete: -12 Stress, -8 Energy.")
func show_lesson(kind: String) -> void:
    lesson_kind=kind
    lesson_answered=false
    var available: Array=CURRICULUM.slice(2,4) if kind=="research" else CURRICULUM
    var index: int=int(GameState.progress.get("lesson_index",0))%available.size()
    lesson_data=available[index]
    _open()
    _label("RESEARCH WORKSTATION" if kind=="research" else "INTERACTIVE STUDY SESSION")
    _label("Choose an answer. A session takes 30 minutes and 6 Energy. Correct answers build Knowledge; the first correct session each day also earns Reputation.")
    _label(lesson_data.question)
    for i in range(lesson_data.choices.size()):
        var answer:=i
        _button(lesson_data.choices[i],func():_answer_lesson(answer))
    _button("Leave session",func():_close())
func _answer_lesson(answer: int) -> void:
    if lesson_answered:return
    if GameState.energy<6:_label("You need 6 Energy to complete this session.");return
    lesson_answered=true
    var correct: bool=answer==int(lesson_data.answer)
    GameState.energy-=6
    GameState.knowledge+=2 if correct else 0
    GameState.advance_time(30)
    if correct:GameState.record_activity("lesson")
    GameState.progress.lesson_index=int(GameState.progress.get("lesson_index",0))+1
    GameState.progress.lessons=int(GameState.progress.get("lessons",0))+1
    if correct and GameState.claim_daily("lesson_rep",0,0):GameState.reputation=mini(100,GameState.reputation+1)
    _open()
    _label("Correct. +2 Knowledge." if correct else "Let's review that answer.")
    _label(lesson_data.explanation)
    _label("Session complete: -6 Energy, 30 minutes.")
    _button("Next exercise",func():show_lesson(lesson_kind))
    _button("Return to room",func():_close())
func show_recruiter(message: String="") -> void:
    _open()
    _portrait("female","GRACE · RECRUITER",person_outfit({"id":"grace"}))
    _label("Your GPA %.2f · Knowledge %d · Network %d · Reputation %d"%[GameState.gpa,GameState.knowledge,GameState.network,GameState.reputation])
    if message!="":_label(message)
    _label("Student work is available before graduation. Internships require graduation, GPA 2.5 and Network 12. Analyst and associate promotions use the existing career ladder.")
    _button("Practice an interview question",func():show_lesson("interview"))
    _button("Apply for a student work shift",func():show_work_menu())
    _button("Apply for internship",func():world.call("_internship");show_recruiter("Application reviewed. "+str(world.notice.text)))
    _button("Request career review",func():world.call("_career_check");show_recruiter(str(world.notice.text)))
    _button("End conversation",func():_close())
func show_work_menu(message: String="") -> void:
    _open()
    _label("WORK SESSION")
    if message!="":_label(message)
    _label("A shift uses 15 Energy and four game hours. It pays $45 as a student and $80 after you enter a career. Reputation and Network increase.")
    _button("Accept and work shift",func():world.call("_shift");show_work_menu(str(world.notice.text)))
    _button("Return to room",func():_close())
func show_residence(message: String="") -> void:
    _open()
    _label("STUDENT RESIDENCE")
    if message!="":_label(message)
    _button("Sleep eight hours · $5 utilities",func():
        # Utilities are a bill: charged even when cash is short (overdraft, then debt), so sleep is never blocked.
        GameState.pay_bill(5)
        GameState.energy=100
        GameState.stress=maxi(0,GameState.stress-25)
        GameState.advance_time(480)
        show_residence("Rested: Energy restored and Stress reduced."))
    _button("Study at the desk",func():show_lesson("class"))
    _button("Return to room",func():_close())
func show_journal() -> void:
    _open()
    _label("LIFE & CAREER JOURNAL")
    _portrait(GameState.player_gender,GameState.player_name+" · "+GameState.player_gender.capitalize(),GameState.player_outfit)
    _label("Explore a campus, complete a lesson, meet a recruiter, work a shift, and practice at the Mind Sports Club.")
    _label("Rooms visited: %d · Lessons completed: %d · Arithmetic best: %d · Poker practice chips: %d"%[GameState.visited.size(),int(GameState.progress.get("lessons",0)),int(GameState.progress.get("best_math",0)),int(GameState.progress.get("poker_chips",200))])
    _label("Cash $%d · Debt $%d%s"%[GameState.money,GameState.debt," · OVERDRAWN %d day(s)"%GameState.days_overdrawn if GameState.is_overdrawn() else ""])
    _label("SEMESTER REPORTS")
    if GameState.semester_history.is_empty():_label("No semester completed yet. Each semester lasts 14 game days.")
    for report in GameState.semester_history:_label(str(report.summary))
    _button("Return to game",func():_close())

func person_gender(person: Dictionary) -> String:
    if person.has("gender"):return str(person.gender)
    for actor in world.actor_data:
        if actor.id==person.get("id",""):return str(actor.get("gender","male"))
    return "male"

func person_outfit(person: Dictionary) -> String:
    if person.has("outfit"):return str(person.outfit)
    for actor in world.actor_data:
        if actor.id==person.get("id",""):return str(actor.get("outfit","original"))
    return "original"
