extends RefCounted
var deck: Array=[]
var player: Array=[]
var opponent: Array=[]
var held: Array[bool]=[false,false,false,false,false]
var settled:=false
var result:=""
func deal() -> void:
    deck=[]
    for suit in range(4):
        for rank in range(2,15):deck.append([rank,suit])
    deck.shuffle()
    player=[];opponent=[]
    for i in range(5):player.append(deck.pop_back());opponent.append(deck.pop_back())
    held=[false,false,false,false,false];settled=false;result=""
func label(card: Array) -> String:
    var rank: String={11:"J",12:"Q",13:"K",14:"A"}.get(int(card[0]),str(card[0]))
    return rank+["♠","♥","♦","♣"][int(card[1])]
func evaluate(hand: Array) -> Dictionary:
    var ranks: Array=[];var suits: Array=[];var counts: Dictionary={}
    for card in hand:
        ranks.append(int(card[0]));suits.append(int(card[1]));counts[int(card[0])]=int(counts.get(int(card[0]),0))+1
    ranks.sort();ranks.reverse()
    var flush: bool=suits.all(func(s):return s==suits[0])
    var unique: Array=counts.keys();unique.sort()
    var straight:=0
    if unique.size()==5:
        if unique==[2,3,4,5,14]:straight=5
        elif int(unique[4])-int(unique[0])==4:straight=int(unique[4])
    var groups: Array=[]
    for rank in counts:groups.append([int(counts[rank]),int(rank)])
    groups.sort_custom(func(a,b):return a[0]>b[0] or (a[0]==b[0] and a[1]>b[1]))
    var category:=0;var kickers: Array=[]
    if flush and straight>0:category=8;kickers=[straight]
    elif groups[0][0]==4:category=7
    elif groups[0][0]==3 and groups[1][0]==2:category=6
    elif flush:category=5;kickers=ranks
    elif straight>0:category=4;kickers=[straight]
    elif groups[0][0]==3:category=3
    elif groups[0][0]==2 and groups[1][0]==2:category=2
    elif groups[0][0]==2:category=1
    if kickers.is_empty():
        for group in groups:kickers.append(group[1])
    var score:=category
    for i in range(5):score=score*15+(int(kickers[i]) if i<kickers.size() else 0)
    return {"score":score,"name":["High card","One pair","Two pair","Three of a kind","Straight","Flush","Full house","Four of a kind","Straight flush"][category]}
func draw() -> Dictionary:
    if settled:return {}
    for i in range(5):
        if not held[i]:player[i]=deck.pop_back()
    var counts: Dictionary={}
    for card in opponent:counts[card[0]]=int(counts.get(card[0],0))+1
    if int(evaluate(opponent).score)/(15*15*15*15*15)<4:
        for i in range(5):
            if counts[opponent[i][0]]==1:opponent[i]=deck.pop_back()
    var a:=evaluate(player);var b:=evaluate(opponent)
    var winner:=signi(int(a.score)-int(b.score))
    settled=true
    result="You win" if winner>0 else "NPC wins" if winner<0 else "Split pot"
    return {"winner":winner,"player":a.name,"opponent":b.name}
