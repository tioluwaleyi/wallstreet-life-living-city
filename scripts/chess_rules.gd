extends RefCounted
# Signed pieces: pawn=1, knight=2, bishop=3, rook=4, queen=5, king=6.
var board: Array=[]
var turn:=1
var castle: Dictionary={"wk":true,"wq":true,"bk":true,"bq":true}
var ep:=Vector2i(-1,-1)
var halfmove:=0
var history: Dictionary={}
var last_move: Array=[]
func _init() -> void:
    reset()
func reset() -> void:
    board=[]
    for y in range(8):board.append([0,0,0,0,0,0,0,0])
    var back: Array=[4,2,3,5,6,3,2,4]
    for x in range(8):
        board[0][x]=-back[x];board[1][x]=-1
        board[6][x]=1;board[7][x]=back[x]
    turn=1;ep=Vector2i(-1,-1);halfmove=0;last_move=[]
    castle={"wk":true,"wq":true,"bk":true,"bq":true};history={}
    history[key()]=1
func key() -> String:
    return str(board)+str(turn)+str(castle)+str(ep)
func inside(p: Vector2i) -> bool:return p.x>=0 and p.x<8 and p.y>=0 and p.y<8
func piece(p: Vector2i) -> int:return int(board[p.y][p.x]) if inside(p) else 0
func attacked(square: Vector2i,by_side: int) -> bool:
    for y in range(8):
        for x in range(8):
            var p:=Vector2i(x,y)
            var value:=piece(p)
            if value*by_side<=0:continue
            var kind:=absi(value)
            var diff:=square-p
            if kind==1 and diff.y==-by_side and absi(diff.x)==1:return true
            if kind==2 and Vector2i(absi(diff.x),absi(diff.y)) in [Vector2i(1,2),Vector2i(2,1)]:return true
            if kind==6 and maxi(absi(diff.x),absi(diff.y))==1:return true
            if kind in [3,4,5]:
                var diagonal: bool=absi(diff.x)==absi(diff.y) and diff.x!=0
                var straight: bool=(diff.x==0)!=(diff.y==0)
                if not ((diagonal and kind in [3,5]) or (straight and kind in [4,5])):continue
                var direction:=Vector2i(signi(diff.x),signi(diff.y))
                var cursor:=p+direction
                while inside(cursor):
                    if cursor==square:return true
                    if piece(cursor)!=0:break
                    cursor+=direction
    return false
func in_check(side: int) -> bool:
    for y in range(8):
        for x in range(8):
            if int(board[y][x])==6*side:return attacked(Vector2i(x,y),-side)
    return true
func pseudo(from: Vector2i) -> Array[Vector2i]:
    var moves: Array[Vector2i]=[]
    var value:=piece(from)
    if value==0:return moves
    var side:=signi(value)
    var kind:=absi(value)
    if kind==1:
        var next:=from+Vector2i(0,-side)
        if inside(next) and piece(next)==0:
            moves.append(next)
            var two:=from+Vector2i(0,-side*2)
            if from.y==(6 if side==1 else 1) and piece(two)==0:moves.append(two)
        for dx in [-1,1]:
            var target:=from+Vector2i(dx,-side)
            if inside(target) and ((piece(target)*side<0 and absi(piece(target))!=6) or target==ep):moves.append(target)
    elif kind in [2,6]:
        var deltas: Array=[Vector2i(1,2),Vector2i(2,1),Vector2i(-1,2),Vector2i(-2,1),Vector2i(1,-2),Vector2i(2,-1),Vector2i(-1,-2),Vector2i(-2,-1)] if kind==2 else [Vector2i(1,1),Vector2i(1,0),Vector2i(1,-1),Vector2i(0,1),Vector2i(0,-1),Vector2i(-1,1),Vector2i(-1,0),Vector2i(-1,-1)]
        for delta in deltas:
            var target: Vector2i=from+delta
            if inside(target) and piece(target)*side<=0 and absi(piece(target))!=6:moves.append(target)
        if kind==6 and from==Vector2i(4,7 if side==1 else 0) and not in_check(side):
            var y:=from.y
            var prefix:="w" if side==1 else "b"
            if castle.get(prefix+"k",false) and piece(Vector2i(7,y))==side*4 and piece(Vector2i(5,y))==0 and piece(Vector2i(6,y))==0 and not attacked(Vector2i(5,y),-side) and not attacked(Vector2i(6,y),-side):moves.append(Vector2i(6,y))
            if castle.get(prefix+"q",false) and piece(Vector2i(0,y))==side*4 and piece(Vector2i(1,y))==0 and piece(Vector2i(2,y))==0 and piece(Vector2i(3,y))==0 and not attacked(Vector2i(3,y),-side) and not attacked(Vector2i(2,y),-side):moves.append(Vector2i(2,y))
    else:
        var directions: Array=[]
        if kind in [3,5]:directions.append_array([Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)])
        if kind in [4,5]:directions.append_array([Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)])
        for direction in directions:
            var target: Vector2i=from+direction
            while inside(target):
                var other:=piece(target)
                if other*side>0 or absi(other)==6:break
                moves.append(target)
                if other!=0:break
                target+=direction
    return moves
func legal(from: Vector2i) -> Array[Vector2i]:
    var result: Array[Vector2i]=[]
    var side:=signi(piece(from))
    if side==0:return result
    for target in pseudo(from):
        var old_board:=board.duplicate(true)
        var old_castle:=castle.duplicate()
        var old_ep:=ep
        var old_half:=halfmove
        apply(from,target)
        if not in_check(side):result.append(target)
        board=old_board;castle=old_castle;ep=old_ep;halfmove=old_half
    return result
func apply(from: Vector2i,to: Vector2i) -> void:
    var value:=piece(from)
    var side:=signi(value)
    var captured:=piece(to)
    halfmove=0 if absi(value)==1 or captured!=0 else halfmove+1
    if absi(value)==1 and to==ep and captured==0:board[from.y][to.x]=0
    if absi(value)==6:
        var prefix:="w" if side==1 else "b"
        castle[prefix+"k"]=false;castle[prefix+"q"]=false
        if absi(to.x-from.x)==2:
            var rook_from:=7 if to.x==6 else 0
            var rook_to:=5 if to.x==6 else 3
            board[from.y][rook_to]=board[from.y][rook_from];board[from.y][rook_from]=0
    for origin in [from,to]:
        if origin==Vector2i(0,7):castle.wq=false
        if origin==Vector2i(7,7):castle.wk=false
        if origin==Vector2i(0,0):castle.bq=false
        if origin==Vector2i(7,0):castle.bk=false
    board[to.y][to.x]=value
    board[from.y][from.x]=0
    if absi(value)==1 and to.y in [0,7]:board[to.y][to.x]=5*side
    ep=Vector2i(from.x,(from.y+to.y)/2) if absi(value)==1 and absi(to.y-from.y)==2 else Vector2i(-1,-1)
func all_moves(side: int) -> Array:
    var result: Array=[]
    for y in range(8):
        for x in range(8):
            var from:=Vector2i(x,y)
            if piece(from)*side<=0:continue
            for to in legal(from):result.append([from,to])
    return result
func move(from: Vector2i,to: Vector2i) -> bool:
    if piece(from)*turn<=0 or to not in legal(from):return false
    apply(from,to)
    last_move=[from,to]
    turn=-turn
    var state:=key()
    history[state]=int(history.get(state,0))+1
    return true
func status() -> String:
    var moves:=all_moves(turn)
    if moves.is_empty():return "Checkmate. You win!" if in_check(turn) and turn==-1 else "Checkmate. Club computer wins." if in_check(turn) else "Draw by stalemate."
    if halfmove>=100:return "Draw by fifty-move rule."
    if int(history.get(key(),0))>=3:return "Draw by repetition."
    var non_kings: Array=[]
    for row in board:
        for value in row:
            if absi(value) not in [0,6]:non_kings.append(absi(value))
    if non_kings.is_empty() or (non_kings.size()==1 and non_kings[0] in [2,3]):return "Draw: insufficient mating material."
    return "Your move · White" if turn==1 else "Club computer · Black"
func finished() -> bool:
    var message:=status()
    return message.begins_with("Checkmate") or message.begins_with("Draw")
func computer_move() -> bool:
    if turn!=-1 or finished():return false
    var moves:=all_moves(-1)
    var best: Array=[]
    var best_score:=-INF
    var values: Array=[0,1,3,3,5,9,100]
    for choice in moves:
        var from: Vector2i=choice[0]
        var to: Vector2i=choice[1]
        var score:=float(values[absi(piece(to))])*10+randf()
        var old_board:=board.duplicate(true);var old_castle:=castle.duplicate();var old_ep:=ep;var old_half:=halfmove
        var moving:=absi(piece(from))
        apply(from,to)
        if attacked(to,1):score-=float(values[moving])*5
        if in_check(1):score+=2
        board=old_board;castle=old_castle;ep=old_ep;halfmove=old_half
        if score>best_score:best_score=score;best=choice
    return move(best[0],best[1]) if not best.is_empty() else false
