extends RefCounted
## Cash rules used by GameState. Pure functions with no side effects, so tests can call them directly.
##
## Bills (daily living costs, home utilities) are always charged. If cash cannot cover a bill,
## the balance may go overdrawn down to OVERDRAFT_LIMIT. Any amount beyond that is added to debt.
## Discretionary purchases (food, gym, decorations, shares) still require cash on hand.

const OVERDRAFT_LIMIT := -200
const OVERDRAWN_STRESS := 4          # per day that starts overdrawn
const ARREARS_DAYS := 3              # consecutive overdrawn days before reputation suffers
const ARREARS_REPUTATION := 1        # reputation lost per day once in arrears
const MAX_SHARES := 10

static func living_cost(path: String) -> int:
    return 12 if path == "ivy" else 6

## Returns {"money": int, "debt": int, "to_debt": int}.
static func charge_bill(money: int, debt: int, amount: int) -> Dictionary:
    var balance := money - maxi(0, amount)
    var to_debt := 0
    if balance < OVERDRAFT_LIMIT:
        to_debt = OVERDRAFT_LIMIT - balance
        balance = OVERDRAFT_LIMIT
    return {"money": balance, "debt": debt + to_debt, "to_debt": to_debt}

## Effects for a day that starts with the given balance.
## Returns {"days_overdrawn": int, "stress": int, "reputation": int, "message": String}.
static func overdraft_day(money: int, days_overdrawn: int) -> Dictionary:
    if money >= 0:
        var cleared := "Your account is back in credit." if days_overdrawn > 0 else ""
        return {"days_overdrawn": 0, "stress": 0, "reputation": 0, "message": cleared}
    var days := days_overdrawn + 1
    var reputation := -ARREARS_REPUTATION if days >= ARREARS_DAYS else 0
    var message := "Overdrawn ($%d): bills are unpaid. +%d Stress." % [money, OVERDRAWN_STRESS]
    if reputation < 0:
        message = "Overdrawn %d days in a row ($%d): -%d Reputation, +%d Stress. Work a shift to clear it." % [days, money, ARREARS_REPUTATION, OVERDRAWN_STRESS]
    return {"days_overdrawn": days, "stress": OVERDRAWN_STRESS, "reputation": reputation, "message": message}

static func can_afford(money: int, cost: int) -> bool:
    return cost <= 0 or money >= cost

static func _shares(n: int) -> String:
    return "%d share%s" % [n, "" if n == 1 else "s"]

## Returns {"ok": bool, "message": String, "money": int, "shares": int, "cost_basis": float}.
static func trade(quantity: int, money: int, shares: int, price: float, cost_basis: float) -> Dictionary:
    var result := {"ok": false, "message": "", "money": money, "shares": shares, "cost_basis": cost_basis}
    if quantity == 0:
        result.message = "Choose Buy or Sell."
        return result
    if quantity > 0:
        var cost := int(ceil(price * quantity))
        if shares + quantity > MAX_SHARES:
            result.message = "Trade rejected: you can hold at most %d shares (you own %d)." % [MAX_SHARES, shares]
        elif not can_afford(money, cost):
            result.message = "Trade rejected: %s cost $%d and you have $%d." % [_shares(quantity), cost, money]
        else:
            result.ok = true
            result.money = money - cost
            result.shares = shares + quantity
            result.cost_basis = cost_basis + cost
            result.message = "Bought %s at $%.2f for $%d. Holdings %d/%d." % [_shares(quantity), price, cost, result.shares, MAX_SHARES]
        return result
    var count := -quantity
    if count > shares:
        result.message = "Cannot sell %s: you own %d." % [_shares(count), shares]
        return result
    var proceeds := int(floor(price * count))
    var released := cost_basis * float(count) / float(shares)
    result.ok = true
    result.money = money + proceeds
    result.shares = shares - count
    result.cost_basis = 0.0 if result.shares == 0 else maxf(0.0, cost_basis - released)
    result.message = "Sold %s at $%.2f for $%d (P&L %+d). Holdings %d/%d." % [_shares(count), price, proceeds, int(round(proceeds - released)), result.shares, MAX_SHARES]
    return result
