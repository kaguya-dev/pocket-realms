extends Node
## Swapping one thing for one thing between two friends in the lobby.
##
## The host passes everything on and decides, but each side checks its own half against its own save.
## A swap happens in three steps, so that nothing is ever lost or doubled, whoever crashes:
##   1. both agree to exactly what they see -> the host asks each side for a promise;
##   2. each side saves its promise (Profile.promise_trade) and says yes;
##   3. the host saves the decision (Profile.decide_trade), then tells both, who save what they got.
## A side that hears nothing after step 2 keeps its thing locked and asks that host again when they
## meet. A host that remembers no decision never made one, so the answer is no.

signal changed                              ## `deal` is different now
signal over(why: String, who: String)       ## it ended: see ENDS

const ENDS := {"done": "", "no": "%s doesn't want to swap right now.", "none": "%s has no swaps left until the next mission is won.",
	"busy": "%s is swapping with somebody else.", "left": "%s left, so nothing was swapped.", "stop": "%s stopped the swap.", "mission": "The mission starts, so nothing was swapped.",
	"changed": "Something changed on the way, so nothing was swapped.", "half": "The connection broke at the last moment. Your thing is locked until you meet the same host again; then the swap is settled."}
const PROMISE_LIMIT := 10000                ## ms to answer when the host asks for a promise
const ASK_AGAIN := 4000                     ## ms before somebody who said no can be asked again

## The trade in front of me, or {}: {with, name, asked: they want an answer from me, open: both are at the
## table, mine, theirs: things or {}, yes, they_yes: who agreed, closing: too late to stop}
var deal := {}

var _deals: Array[Dictionary] = []          # host: {who: [a, b], names, open, items: {id: thing}, yes: {id: bool}, tickets: {id: ticket}, promised: {id: true}, until}
var _no_until := {}                         # host: "a>b" -> when a may ask b again
var _ask_timer := 0.0

func _ready() -> void:
	Net.players_changed.connect(_who_is_left)
	Profile.changed.connect(_still_mine)
	look_back()

## Swaps this PC was deciding when it stopped. None of them was decided, or it would be in the same save.
func look_back() -> void:
	for ticket in Profile.account.trading.keys():
		if Profile.account.trading[ticket].host == Profile.trader_id():
			Profile.settle_trade(ticket, false)

# --- For the trade window --------------------------------------------------------------------------

func ask(id: int) -> void:
	if deal.is_empty() and Profile.trades_left() > 0:
		ask_for.rpc_id(1, id)

func answer(yes: bool, why := "no") -> void: answer_to.rpc_id(1, yes, why)

## Lays one of my things on the table, or takes it back with "".
func put(uid: String) -> void:
	var item := Profile.find(uid)
	if _is_open() and (uid == "" or Profile.can_trade(item)):
		put_down.rpc_id(1, _clean(item))

func agree(yes: bool) -> void:
	if _is_open():
		agree_to.rpc_id(1, key(deal.mine, deal.theirs) if yes else "")

func stop() -> void:
	if not deal.is_empty() and not deal.closing:
		stop_it.rpc_id(1)

func _is_open() -> bool: return not deal.is_empty() and deal.open and not deal.closing

## Exactly these two things, from my side of the table.
static func key(mine: Dictionary, theirs: Dictionary) -> String: return str([mine, theirs]).md5_text()

static func _clean(raw: Variant) -> Dictionary:
	var item := Loadout.any_item(raw)
	if not item.is_empty() and raw.get("traded") is bool and raw.traded:
		item["traded"] = true
	return item

## My thing on the table was sold, put on or fused, or I play another toy now: take it off the table.
func _still_mine() -> void:
	if _is_open() and not deal.mine.is_empty():
		var now := Profile.find(deal.mine.uid)
		if not Profile.can_trade(now) or _clean(now) != deal.mine:
			put("")

# --- The host at work ------------------------------------------------------------------------------

func _deal_of(id: int) -> Dictionary:
	for one in _deals:
		if id in one.who:
			return one
	return {}

func _other(one: Dictionary, id: int) -> int: return one.who[1] if one.who[0] == id else one.who[0]

## Everything that comes from a player goes through here first.
func _may(id: int) -> bool: return Net.is_host() and Net.phase == "lobby" and Net.players.has(id)

func _show(one: Dictionary) -> void:
	for id in one.who:
		var they := _other(one, id)
		show_deal.rpc_id(id, {"with": they, "name": Net.players[they].name, "asked": not one.open and id == one.who[1], "open": one.open,
			"mine": one.items[id], "theirs": one.items[they], "yes": one.yes[id], "they_yes": one.yes[they], "closing": not one.tickets.is_empty()})

## `who` made it end; the others hear their name.
func _end(one: Dictionary, why: String, who := 0, who_name := "") -> void:
	_deals.erase(one)
	for id in one.who:
		if one.tickets.has(id) and Net.players.has(id) and why != "done":
			verdict.rpc_id(id, one.tickets[id], false)
	for id in one.who:
		if Net.players.has(id):
			var name: String = who_name if who_name != "" else Net.players[who].name if Net.players.has(who) else ""
			ended.rpc_id(id, "" if id == who else why, name)

@rpc("any_peer", "call_local", "reliable")
func ask_for(to: int) -> void:
	var id := Net._sender()
	if not _may(id) or not Net.players.has(to) or Bots.is_id(to) or to == id or not _deal_of(id).is_empty():
		return
	var name: String = Net.players[to].name
	if not _deal_of(to).is_empty():
		ended.rpc_id(id, "busy", name)
	elif Time.get_ticks_msec() < _no_until.get("%d>%d" % [id, to], 0):
		ended.rpc_id(id, "no", name)
	else:
		_deals.append({"who": [id, to], "names": {id: Net.players[id].name, to: name}, "open": false, "items": {id: {}, to: {}}, "yes": {id: false, to: false}, "tickets": {}, "promised": {}, "until": 0})
		_show(_deals[-1])

@rpc("any_peer", "call_local", "reliable")
func answer_to(yes: bool, why: String) -> void:
	var id := Net._sender()
	var one := _deal_of(id)
	if not _may(id) or one.is_empty() or one.open or one.who[1] != id:
		return
	if yes:
		one.open = true
		_show(one)
	else:
		_no_until["%d>%d" % one.who] = Time.get_ticks_msec() + ASK_AGAIN
		_end(one, why if why in ["no", "none"] else "no", id)

@rpc("any_peer", "call_local", "reliable")
func put_down(raw: Dictionary) -> void:
	var id := Net._sender()
	var one := _deal_of(id)
	if not _may(id) or one.is_empty() or not one.open or one.tickets:
		return
	var item := _clean(raw)
	one.items[id] = {} if item.get("traded", false) else item
	for who in one.who:
		one.yes[who] = false          # nobody agreed to this
	_show(one)

@rpc("any_peer", "call_local", "reliable")
func agree_to(what: String) -> void:
	var id := Net._sender()
	var one := _deal_of(id)
	if not _may(id) or one.is_empty() or not one.open or one.tickets:
		return
	var mine: Dictionary = one.items[id]
	var theirs: Dictionary = one.items[_other(one, id)]
	one.yes[id] = not mine.is_empty() and not theirs.is_empty() and what == key(mine, theirs) and Profile.fair_trade(mine, theirs)
	if not one.yes.values().all(func(yes): return yes):
		_show(one)
		return
	one.until = Time.get_ticks_msec() + PROMISE_LIMIT
	for who in one.who:
		one.tickets[who] = Crypto.new().generate_random_bytes(16).hex_encode()
	_show(one)
	for who in one.who:
		if _deals.has(one):          # the host's own answer comes at once, and may be no
			ask_promise.rpc_id(who, one.tickets[who], one.items[who], one.items[_other(one, who)], Profile.trader_id())

@rpc("any_peer", "call_local", "reliable")
func stop_it() -> void:
	var id := Net._sender()
	var one := _deal_of(id)
	if _may(id) and not one.is_empty() and one.tickets.is_empty():
		_end(one, "stop", id)

@rpc("any_peer", "call_local", "reliable")
func promised(ticket: String, yes: bool) -> void:
	var id := Net._sender()
	if not _may(id):
		return
	var one := _deal_of(id)
	if one.is_empty() or one.tickets.get(id, "") != ticket:
		_remind(id, ticket)          # too late, or a repeated message
		return
	if not yes:
		_end(one, "changed")
		return
	one.promised[id] = true
	if one.promised.size() == 2:
		_decide(one)

func _decide(one: Dictionary) -> void:
	var others: Array = one.who.filter(func(id): return id != Net.my_id()).map(func(id): return one.tickets[id])
	if not Profile.decide_trade(others, one.tickets.get(Net.my_id(), "")):
		_end(one, "changed")          # the disk is full, for example
		return
	for id in one.who:
		if id != Net.my_id():
			verdict.rpc_id(id, one.tickets[id], true)
	_end(one, "done")

## Says how a swap ended to somebody who missed it.
func _remind(id: int, ticket: String) -> void:
	verdict.rpc_id(id, ticket, Profile.account.trade_log.has(ticket))

@rpc("any_peer", "call_local", "reliable")
func settled(ticket: String) -> void:
	if Net.is_host():
		Profile.forget_trade(ticket)

## A guest who came back asks about a promise. Only the host who made that ticket knows.
@rpc("any_peer", "call_local", "reliable")
func how_did_it_end(ticket: String, host: String) -> void:
	var id := Net._sender()
	if Net.is_host() and Net.players.has(id) and host == Profile.trader_id() and not _deals.any(func(one): return ticket in one.tickets.values()):
		_remind(id, ticket)

## Host only: the mission starts now.
func stop_all() -> void:
	for one in _deals.duplicate():
		_end(one, "mission")

func _who_is_left() -> void:
	if not Net.is_host():
		return
	for one in _deals.duplicate():
		var gone: Array = one.who.filter(func(id): return not Net.players.has(id))
		if gone:
			_end(one, "left", 0, one.names[gone[0]])

# --- On every PC, from the host ------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func show_deal(view: Dictionary) -> void:
	deal = {"with": int(view.get("with", 0)), "name": Net.clean_name(str(view.get("name", ""))), "asked": view.get("asked") == true, "open": view.get("open") == true,
		"mine": _clean(view.get("mine")), "theirs": _clean(view.get("theirs")), "yes": view.get("yes") == true, "they_yes": view.get("they_yes") == true, "closing": view.get("closing") == true}
	if deal.asked and Profile.trades_left() <= 0:
		answer(false, "none")
		return
	changed.emit()
	_still_mine()

@rpc("authority", "call_local", "reliable")
func ended(why: String, who: String) -> void:
	deal = {}
	over.emit(why if ENDS.has(why) else "", Net.clean_name(who))

## Only for exactly what I agreed to, and only if it is still mine to give.
@rpc("authority", "call_local", "reliable")
func ask_promise(ticket: String, give: Dictionary, get_back: Dictionary, host: String) -> void:
	var fine: bool = not deal.is_empty() and deal.yes and give == deal.mine and get_back == deal.theirs and _clean(Profile.find(str(give.get("uid", "")))) == give \
		and ticket.length() == 32 and host.length() == 32
	promised.rpc_id(1, ticket, fine and Profile.promise_trade(ticket, give.uid, get_back, host))

@rpc("authority", "call_local", "reliable")
func verdict(ticket: String, yes: bool) -> void:
	if Profile.account.trading.has(ticket) and not Profile.settle_trade(ticket, yes):
		return                        # not saved, so the host has to remember it for me
	if yes:
		settled.rpc_id(1, ticket)

func _process(delta: float) -> void:
	if not Net.active:
		_left_the_party()
		return
	if Net.is_host():
		for one in _deals.duplicate():
			if one.tickets and Time.get_ticks_msec() > one.until:
				_end(one, "changed")
		return
	_ask_timer -= delta
	if _ask_timer <= 0.0 and Net.players.has(Net.my_id()):
		_ask_timer = 2.0
		for ticket in Profile.account.trading:
			how_did_it_end.rpc_id(1, ticket, Profile.account.trading[ticket].host)

func _left_the_party() -> void:
	if not _deals.is_empty():
		_deals.clear()
		look_back()
	_no_until.clear()
	if not deal.is_empty():
		var half: bool = deal.closing and not Profile.account.trading.is_empty()
		var name: String = deal.name
		deal = {}
		over.emit("half" if half else "left", name)
