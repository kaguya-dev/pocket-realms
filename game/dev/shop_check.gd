extends Node
## Development only: offers, pockets, fusing and trading. Trades run between real separate processes that
## die at the worst moments; afterwards the saves are read, and every thing has to exist exactly once.
##   LIMIT=60 tools/run --headless res://dev/shop_check.tscn -- --autopilot= --port=42500 --only=offers
## The whole takes about 200 s: run it with --autopilot= (none ends it after 140 s, "finished in time") and by its four parts.
##   ... --only=ui         the pages themselves, pressed with real keys and buttons
##   ... --only=trade      every way a trade can go      --only=storm --rounds=12     killed at random moments

const A := "star_hat"            ## a hat; what the one who asks gives
const B := "loaded_die"          ## what the other one gives

var failures := 0
var role := "master"
var act := ""                    ## what an actor does besides trading
var asks := false
var _file := ""
var _pids: Array[int] = []

func _ready() -> void:
	var only := ""
	var rounds := 12
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--role="): role = value
		elif arg.begins_with("--act="): act = value
		elif arg.begins_with("--file="): _file = value
		elif arg.begins_with("--only="): only = value
		elif arg.begins_with("--rounds="): rounds = int(value)
	asks = "--asks" in OS.get_cmdline_user_args()
	await get_tree().process_frame
	get_tree().current_scene = null
	if role != "master":
		_play_along()
		return
	if only in ["", "offers"]:
		_offers()
		_pockets_and_gems()
		_promises()
	if only in ["", "ui"]:
		await _pages()
	if only in ["", "trade"]:
		await _trades()
	if only in ["", "storm"]:
		await _storm(rounds)
	for pid in _pids:
		OS.kill(pid)
	print("SHOP CHECK %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func _path_of(file: String) -> String: return "user://shop_check_%d_%s.json" % [Net.PORT, file]      # several runs at once keep out of each other's files

func _clean() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("shop_check_%d_" % Net.PORT):
			DirAccess.remove_absolute("user://" + file)

func _load(file: String) -> void:
	Profile._path = _path_of(file)
	Profile._backed_up = -Profile.BACKUP_EVERY
	Profile._load()

# --- Offers and prices ---------------------------------------------------------------------------------

func _offers() -> void:
	_clean()
	_load("offers")
	Profile.create_character(0, "tinker", "Ana", {})
	Profile.create_character(1, "guard", "Rui", {})
	Profile.use_character(0)
	Profile.data.level = 12
	var first := str(Offers.deals())
	ok(Offers.deals().size() == 3, "three offers")
	_load("offers")
	ok(Offers.deals()[0].item.uid in first and Offers.deals()[1].item.uid in first, "the same after a restart, without saving on purpose")
	var other := func():
		Profile.use_character(1)
		var theirs := str(Offers.deals())
		Profile.use_character(0)
		return theirs
	var rui: String = other.call()
	ok(not Offers.deals()[0].item.uid in rui and other.call() == rui, "each toy has its own, and switching changes nothing")
	var deal: Dictionary = Offers.deals()[0]
	Profile.data.gold = int(deal.price) - 1
	ok(Offers.why_not(deal) == "gold" and Offers.buy(deal).is_empty(), "not for less")
	Profile.data.gold = int(deal.price)
	var got := Offers.buy(deal)
	ok(not got.is_empty() and Profile.data.gold == 0 and Profile.data.bag[-1].uid == got.uid and Offers.why_not(deal) == "sold", "bought once")
	Profile.data.gold = 99999
	_load("offers")
	ok(Offers.deals()[0].sold and Offers.buy(Offers.deals()[0]).is_empty(), "and still sold after a restart")
	Profile.won("forest", 0)
	ok(not Offers.deals()[0].sold and Offers.deals()[0].item.uid != got.uid, "a won mission brings new ones")
	var kinds := {}
	for i in 300:
		Profile.data.wins += 1
		Profile.data.level = 1 + i % 30
		Profile.data.gold = 999999
		Profile.data.consumables = {}
		Profile.data.bag.resize(3)
		for one in Offers.deals():
			var before: int = Profile.data.bag.size()
			kinds[one.kind] = kinds.get(one.kind, 0) + 1
			var item := Offers.buy(one)
			if one.kind == "item" and (one.price <= Stats.sell_value(item) or one.item.level > 30):
				ok(false, "an offer that pays for itself: %s" % one)
			if one.kind == "crate" and item.rarity < 2 or Profile.data.bag.size() != before + (0 if one.kind == "bundle" else 1):
				ok(false, "a wrong delivery: %s" % one)
	ok(kinds.size() == 3 and kinds.item == 600, "900 offers of every kind, none can be sold for a profit %s" % kinds)
	Profile.data.consumables = {"oil_can": 9, "firecracker": 9, "candy": 9}
	ok(Offers.why_not({"kind": "bundle", "goods": {"candy": 1}, "price": 5, "sold": false}) == "belt", "a bundle that doesn't fit isn't sold")
	Profile.data.offers = {"wins": Profile.data.wins, "deals": [{"kind": "item", "item": {"id": "moon_hammer"}, "price": 5}, 7, {"kind": "bundle", "goods": 3, "price": 1}]}
	ok(Offers.deals().is_empty(), "damaged offers are left out")

func _pockets_and_gems() -> void:
	var bill: int = Prices.POCKETS.reduce(func(sum, p): return sum + Prices.now(p), 0)
	Profile.data.gold = bill + 950
	Profile.data.pockets = 0
	var room := Profile.bag_size()
	while Profile.buy_pocket(): pass
	ok(Profile.data.gold == 950 and Profile.bag_size() == room + 40 and not Profile.buy_pocket(), "four pockets, no more")

# --- Promises, without a network -----------------------------------------------------------------------

func _promises() -> void:
	_clean()
	_make_save("one", A, 10)
	_load("one")
	var mine: String = _thing(A).uid
	var got := Loadout.any_item(Loot.make(B, 2, 11))
	ok(Profile.promise_trade("t1", mine, got, "h") and Profile.promise_trade("t1", mine, got, "h") and Profile.trades_left() == 1, "a promise, also when asked twice")
	Profile.equip(mine)
	ok(not Profile.sell(mine) and not Profile.is_equipped_anywhere(mine) and not Profile.can_trade(_thing(A)) and Profile.sellable(3).all(func(i): return i.uid != mine), "a promised thing can't be sold, put on or given twice")
	_load("one")
	ok(Profile.is_promised(mine) and Profile.trades_left() == 1, "it is saved")
	Profile.use_character(0)
	Profile.create_character(1, "guard", "Other", {})
	Profile.settle_trade("t1", true)
	ok(Profile.account.characters[0].bag.any(func(i): return i.id == B and i.traded) and not Profile.account.characters[1].bag.any(func(i): return i.id == B) and Profile.account.trades == 1, "it reaches the toy that promised, not the one being played")
	Profile.settle_trade("t1", true)
	ok(Profile.account.characters[0].bag.filter(func(i): return i.id == B).size() == 1 and Profile.account.trades == 1, "hearing it twice changes nothing")
	_make_save("full", A, 10)
	_load("full")
	mine = _thing(A).uid
	Profile.promise_trade("t2", mine, got, "h")
	var good := Profile._path
	Profile._path = "user://nowhere/x.json"
	ok(not Profile.decide_trade(["t3"], "t2"), "a full disk means no")
	ok(Profile.is_promised(mine) and not Profile.find(mine).is_empty() and Profile.account.trades == 2 and Profile.account.trade_log.is_empty() and _count(Profile.account, B) == 0, "and everything is as before")
	Profile._path = good
	Profile._dirty = 0.0

# --- The pages -------------------------------------------------------------------------------------------

var _lobby: Node

func _tap(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await wait(0.06)

func _pages() -> void:
	_clean()
	_load("ui")
	Profile.create_character(0, "guard", "Ana", {})
	Profile.use_character(0)
	Profile.data.level = 12
	Profile.data.gold = 9000
	Profile.data.wins = 3
	Profile.account.gems = 7
	Profile.saw_scene("prologue_offer")      # who played before is asked once about the prologue, over whatever page is open (prologue_check)
	for id: String in ["star_hat", "tin_helmet", "acorn_plate"]:
		for level in [9, 11, 10]:
			Profile.data.bag.append(Loot.make(id, 1, level))
	var crown: Array = GameData.looks().parts.hat.filter(func(o): return o[0] == "crown")[0]
	if crown.size() < 3:
		crown.append({"world": "forest", "gems": 6})
	Net.host()
	await wait(1.4)
	_lobby = get_tree().current_scene
	await _shop_page()
	await _gear_page()
	await _swap_boxes()
	Net.leave()
	await wait(0.5)

func _shop_page() -> void:
	_lobby.open_page("shop")
	await wait(0.6)
	var shop: LobbyShop = _lobby._pages.shop
	var gold: int = Profile.data.gold
	shop.pick("candy")
	var had := Profile.count("candy")
	shop._buy.grab_focus(true)
	await _tap(KEY_ENTER)
	ok(Profile.count("candy") == had + 1 and Profile.data.gold == gold - Prices.thing("candy", Profile.data.level), "Enter on the button buys the candy, once")
	shop.pick("spare_key")
	ok(shop._about.find_children("*", "Label", true, false).any(func(l): return l.text == "Only when playing alone"), "the Spare Key says it is for playing alone")
	Profile.data.gold = 3
	shop.pick("candy")
	shop._buy.pressed.emit()
	ok(Profile.data.gold == 3 and Profile.count("candy") == had + 1, "without coins nothing is sold")
	Profile.data.gold = 9000
	var bag: int = Profile.data.bag.size()
	shop.pick("crate")
	shop._buy.pressed.emit()
	await wait(0.3)
	shop._buy.pressed.emit()
	ok(Profile.data.bag.size() == bag + 1, "a second press doesn't buy a second crate")
	shop._skip.pressed.emit()
	await wait(1.3)
	ok(_lobby._popup is LobbyShop.Reveal, "pressing again skips to what is inside")
	var away := InputEventMouseMotion.new()      # an open tooltip would take the Escape
	away.position = Vector2(500, 400)
	Input.parse_input_event(away)
	await wait(0.1)
	await _tap(KEY_ESCAPE)
	await wait(0.3)
	shop.pick("crate")
	shop._buy.pressed.emit()
	await wait(0.3)
	_lobby.open_page("play")
	await wait(3.5)
	ok(Profile.data.bag.size() == bag + 2 and _lobby._popup == null and _lobby.stage.visible, "leaving while it shakes: the thing is in the bag, nothing else opens")
	_lobby.open_page("shop")
	await wait(1.2)              # after her greeting
	ok(shop._side.visible and not shop._skip.visible, "and the stall is ready again")
	shop._quiet = 100.0
	await wait(0.2)
	ok(shop.stall.tic.asleep, "Tic falls asleep")
	await _tap(KEY_SHIFT)
	ok(not shop.stall.tic.asleep, "and any press wakes her")
	shop._tabs.buttons.mirror.pressed.emit()
	await wait(0.3)
	shop._mirror.pick("hat", "crown")
	shop._mirror.pick("hat", "crown")
	ok(Profile.account.gems == 7 and not Profile.owns("hat", "crown"), "trying twice never spends gems")
	shop._mirror._go.pressed.emit()
	ok(Profile.account.gems == 1 and Profile.owns("hat", "crown") and Profile.data.look.hat == "crown", "the button does, and puts it on")

func _gear_page() -> void:
	_lobby.open_page("gear")
	await wait(0.6)
	var gear: LobbyGear = _lobby._pages.gear
	gear.show_corner("bag")
	var hat: Dictionary = Profile.data.bag.filter(func(i): return i.id == "star_hat")[0]
	gear.pick(hat.uid)
	gear._equip.pressed.emit()
	ok(Profile.equipped("hat").uid == hat.uid and Net.players[1].loadout.equip.hat.id == "star_hat", "a hat goes on like anything else")
	gear.show_corner("bench")
	await wait(0.2)
	ok(GearBench.groups()["star_hat:1"].size() == 2 and gear.bench._rows.has("tin_helmet:1"), "worn things stay off the bench, hats can be fused")
	gear.bench.pick("tin_helmet:1")
	var helmets := func() -> int: return Profile.data.bag.filter(func(i): return i.id == "tin_helmet" and i.rarity == 1).size()
	var before_them: int = helmets.call()
	var gold: int = Profile.data.gold
	var price: int = Prices.fuse(gear.bench._two[0], gear.bench._two[1])
	gear.bench._go.pressed.emit()
	gear.bench._go.pressed.emit()
	gear.bench.pick("star_hat:1")
	await wait(2.2)
	var made: Dictionary = gear.bench._made
	ok(made.id == "tin_helmet" and made.rarity == 2 and made.level == 11 and Profile.data.gold == gold - price and not Profile.find(made.uid).is_empty(), "two helmets become one, paid once")
	ok(helmets.call() == before_them - 2, "and only two are gone")
	Profile.data.gold = 0
	gear.bench.pick("star_hat:1")
	ok(gear.bench._go.disabled and gear.bench._why.visible, "without coins the bench says so")
	Profile.data.gold = 9000

func _swap_boxes() -> void:
	Net.players[2] = {"name": "Bia", "slot": 1, "ready": false, "loadout": Loadout.clean({"class": "tinker", "level": 12})}
	Net.players_changed.emit()
	var gear: LobbyGear = _lobby._pages.gear
	gear.show_corner("swap")
	await wait(0.2)
	ok(gear.swap.first_focus() is Button, "a friend can be asked")
	var view := {"with": 2, "name": "Bia", "asked": true, "open": false, "mine": {}, "theirs": {}, "yes": false, "they_yes": false, "closing": false}
	_lobby.popup(LobbyGear.TidyUp.new())
	await wait(0.2)
	Trade.show_deal(view)
	await wait(0.3)
	ok(_lobby._popup is LobbyGear.TidyUp, "a friend's question waits for what is open")
	_lobby._popup.close()
	await wait(0.5)
	ok(_lobby._popup != null and not _lobby._popup is LobbyGear.TidyUp, "and then comes")
	view.asked = false
	view.open = true
	Trade.show_deal(view)
	await wait(0.4)
	ok(_lobby._popup is TradeWindow and _lobby._popup._yes.disabled, "the table opens, with nothing to agree to yet")
	_lobby._popup._press(Profile.equipped("hat").uid)
	ok("You wear it" in _lobby._popup._said, "it says why a worn hat can't go")
	ok(TradeWindow.unfair(Loot.make("star_hat", 1, 9), Loot.make("tiny_top", 2, 9)) != "" and TradeWindow.unfair(Loot.make("star_hat", 1, 9), Loot.make("tiny_top", 1, 13)) != "" and TradeWindow.unfair(Loot.make("star_hat", 1, 9), Loot.make("tiny_top", 1, 12)) == "", "colour and level have to fit")
	Trade.ended("left", "Bia")
	await wait(0.4)
	ok(_lobby._popup == null, "when they leave, the table is put away")

# --- Saves for the actors ------------------------------------------------------------------------------

func _make_save(file: String, gives: String, level: int) -> void:
	Profile._path = ""
	Profile._load()
	Profile._path = _path_of(file)
	var item := Loot.make(gives, 2, level)
	Profile.data.bag.append(item)
	Profile.data.name = file.capitalize()
	Profile.save(true)

func _thing(id: String) -> Dictionary:
	for item in Profile.data.bag:
		if item.id == id:
			return item
	return {}

func _read(file: String) -> Dictionary: return Profile._read(_path_of(file))

func _count(account: Dictionary, id: String) -> int:
	var n := 0
	for hero in account.characters:
		if hero:
			n += hero.bag.filter(func(i): return i.id == id).size()
	return n

# --- An actor: a whole game that joins, trades and quits -------------------------------------------------

func _play_along() -> void:
	get_tree().create_timer(75.0, true, false, true).timeout.connect(func():      # or the whole check would wait for it for ever
		print("[%s] FAIL gave up after 75 s" % _file)
		_quit())
	_load(_file)
	Trade.look_back()
	var mine := A if asks else B
	var state := {"over": "", "said": false}
	Trade.over.connect(func(why, _who): state.over = why if why != "" else "me")
	Trade.changed.connect(func(): _react.call_deferred(mine, state))
	Profile.changed.connect(_maybe_die)
	if role == "host":
		Net.host()
	else:
		await wait(1.0)
		Net.join("127.0.0.1")
	var people := 2
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--people="): people = int(arg.get_slice("=", 1))
	var start := Time.get_ticks_msec()
	while Net.players.size() < people and Time.get_ticks_msec() - start < 20000:
		await get_tree().process_frame
	if act == "meet":
		start = Time.get_ticks_msec()
		while (not Profile.account.trading.is_empty() or Time.get_ticks_msec() - start < 5000) and Time.get_ticks_msec() - start < 12000:
			await get_tree().process_frame
		_quit()
		return
	await wait(1.0)
	if act == "forge":
		_forge()
		await wait(0.5)
	if asks:
		var friends := Net.players.keys().filter(func(id): return id != Net.my_id() and Net.players[id].name.begins_with("Taker"))
		if friends.is_empty():
			print("[%s] nobody to ask, %d players" % [_file, Net.players.size()])
			_quit()
			return
		Trade.ask(friends[0])
	start = Time.get_ticks_msec()
	var limit := 6000 if act == "watch" else 14000
	while state.over == "" and Time.get_ticks_msec() - start < limit:
		await get_tree().process_frame
	print("[%s] %s %s" % [_file, "over:" + state.over, "promised" if Profile.account.trading else ""])
	await wait(1.5 if role != "host" else 2.5)
	_quit()

func _quit() -> void:
	Profile.flush()
	get_tree().quit()

func _react(mine: String, state: Dictionary) -> void:
	var d: Dictionary = Trade.deal
	if d.is_empty():
		return
	if d.asked:
		Trade.answer(act != "refuse")
	elif d.open and d.mine.is_empty() and not state.said:
		state.said = true
		Trade.put(_thing(mine).uid)
	elif d.open and not d.mine.is_empty() and not d.theirs.is_empty() and not d.yes and not d.closing:
		match act:
			"leave": Net.leave()
			"mission": Net.start_mission(0)
			"sell":
				Trade.agree(true)
				Profile.sell(d.mine.uid)
				await wait(1.0)
				Trade.stop()
			"swap_late":     # shows one thing and gives another
				Profile.find(d.mine.uid).level = 9
				Trade.agree_to.rpc_id(1, Trade.key(d.mine, d.theirs))
			_: Trade.agree(true)
	elif act == "late" and d.closing:
		OS.delay_msec(randi() % 160)
		OS.kill(OS.get_process_id())

func _maybe_die() -> void:
	match act:
		"die_promised":
			if Profile.account.trading: OS.kill(OS.get_process_id())
		"die_decided":
			if Profile.account.trade_log: OS.kill(OS.get_process_id())
		"no_disk":                # the promise is saved, what follows isn't
			if Profile.account.trading:
				Profile._path = "user://nowhere/x.json"

## Everything a dishonest guest can send, to the host and to the others.
func _forge() -> void:
	var junk := {"id": "tiny_top", "rarity": INF, "level": NAN, "uid": "u".repeat(100000), "affixes": [{"stat": "power", "value": INF}]}
	for ticket in ["", "x".repeat(100000), "0".repeat(32)]:
		Trade.promised.rpc_id(1, ticket, true)
		Trade.settled.rpc_id(1, ticket)
		Trade.how_did_it_end.rpc_id(1, ticket, ticket)
	Trade.put_down.rpc_id(1, junk)
	Trade.agree_to.rpc_id(1, "x")
	Trade.answer_to.rpc_id(1, true, "zzz")
	Trade.stop_it.rpc_id(1)
	for to in [0, 1, -5, Net.my_id(), 99999]:
		Trade.ask_for.rpc_id(1, to)
	Trade.stop_it.rpc_id(1)
	for id in Net.players:           # only the host may say these
		if id != Net.my_id():
			Trade.verdict.rpc_id(id, "0".repeat(32), true)
			Trade.ask_promise.rpc_id(id, "0".repeat(32), junk, junk, "0".repeat(32))
			Trade.ended.rpc_id(id, "done", "x")

# --- What may happen to a trade ----------------------------------------------------------------------------

func _start(file: String, extra: Array) -> int:
	var args := ["--headless", "--audio-driver", "Dummy", "--path", ProjectSettings.globalize_path("res://"), "res://dev/shop_check.tscn", "--",
		"--autopilot=", "--port=%d" % Net.PORT, "--file=" + file]
	var pid := OS.create_process(OS.get_executable_path(), args + extra)
	_pids.append(pid)
	return pid

func _all_done(limit := 40.0) -> void:
	var start := Time.get_ticks_msec()
	while _pids.any(OS.is_process_running) and Time.get_ticks_msec() - start < limit * 1000:
		await wait(0.1)
	for pid in _pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	_pids.clear()

## Both sides, the host first. `middle`: the host only passes things on.
func _run(host_act: String, guest_act: String, middle := false) -> void:
	var people := "--people=%d" % (3 if middle else 2)
	if middle:
		_start("host", ["--role=host", "--act=watch", people])
		_start("taker", ["--role=guest", "--act=" + host_act, people])
		_start("asker", ["--role=guest", "--asks", "--act=" + guest_act, people])
	else:
		_start("taker", ["--role=host", "--act=" + host_act, people])
		_start("asker", ["--role=guest", "--asks", "--act=" + guest_act, people])
	await _all_done()

func _fresh_saves() -> void:
	_clean()
	_make_save("asker", A, 10)
	_make_save("taker", B, 11)
	_make_save("host", "marble_heart", 5)
	Profile._path = ""
	Profile._load()

func _result() -> String:
	var asker := _read("asker")
	var taker := _read("taker")
	if asker.is_empty() or taker.is_empty():
		return "unreadable"
	var where := [_count(asker, A), _count(asker, B), _count(taker, A), _count(taker, B)]
	var waiting: int = asker.trading.size() + taker.trading.size()
	var word := "swapped" if where == [0, 1, 1, 0] else "kept" if where == [1, 0, 0, 1] else "half" if waiting else "BROKEN"
	return "%s trades %d %d%s" % [word, asker.trades, taker.trades, " waiting" if waiting else ""]

func _expect(want: String, what: String) -> void:
	var got := _result()
	ok(got == want, "%s: %s" % [what, got])

func _trades() -> void:
	_fresh_saves()
	await _run("", "")
	_expect("swapped trades 1 1", "a guest and the host swap")
	ok(_read("taker").trade_log.is_empty(), "and the host needn't remember it")
	_fresh_saves()
	await _run("", "", true)
	_expect("swapped trades 1 1", "two guests swap through the host")
	_fresh_saves()
	await _run("", "forge")
	_expect("swapped trades 1 1", "nonsense changes nothing, and the real trade still works")
	for one in [["refuse", "", "one says no"], ["leave", "", "the host leaves"], ["", "leave", "a guest leaves"], ["mission", "", "the mission starts"],
			["sell", "", "the host sells the thing"], ["", "swap_late", "a guest shows one thing and gives another"], ["die_promised", "", "the host dies with its promise saved"], ["", "die_promised", "a guest dies with its promise saved"]]:
		_fresh_saves()
		await _run(one[0], one[1])
		if one[0] == "sell":
			ok(_count(_read("taker"), B) == 0 and _count(_read("asker"), B) == 0 and _count(_read("asker"), A) == 1, "%s: nobody gets it" % one[2])
			continue
		var first := _result()
		if "waiting" in first:
			await _run("meet", "meet")
		_expect("kept trades 2 2", "%s (%s)" % [one[2], first])
	for one in [["die_decided", "", "the host dies right after deciding"], ["", "no_disk", "a guest can't save what it got"]]:
		_fresh_saves()
		await _run(one[0], one[1])
		var first := _result()
		await _run("meet", "meet")
		_expect("swapped trades 1 1", "%s (%s), and they meet again" % [one[2], first])
		ok(_read("taker").trade_log.is_empty(), "then the host may forget")

## Whoever dies, whenever: once they have met again, both things exist once.
func _storm(rounds: int) -> void:
	var seen := {}
	for i in rounds:
		_fresh_saves()
		var middle := i % 3 == 2
		var both := ["late", ""] if i % 2 else ["", "late"]
		await _run(both[0], both[1], middle)
		var first := _result()
		await _run("meet", "meet", middle)
		var last := _result()
		var fine := last in ["swapped trades 1 1", "kept trades 2 2"]
		seen[first + " -> " + last] = seen.get(first + " -> " + last, 0) + 1
		if not fine:
			ok(false, "round %d: %s -> %s" % [i, first, last])
	ok(true, "%d rounds" % rounds)
	print(seen)
