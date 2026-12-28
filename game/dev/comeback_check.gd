extends "res://dev/net_check.gd"
## Development only: players who crash or leave during a mission and come back, with real processes.
## Its scene has the same root name as net_check, whose guests it uses.
##   tools/run --headless res://dev/comeback_check.tscn -- --autopilot= --port=42100

const ANA := TOKEN
const RUI := "ffeeddccbbaa99887766554433221100"
const NOBODY := "12345678123456781234567812345678"

func _init() -> void: case = "comeback"

func bring(token: String) -> int: return start(["--role=guest", "--token=" + token])

func at(token: String) -> int: return Net.comeback.peer_with(token)

## Somebody new sits on this save's place.
func again(token: String, before: int) -> bool: return at(token) != before and plays(token)

func sheet(token: String) -> Dictionary: return Net.world.sheets.get(at(token), {})

func plays(token: String) -> bool:
	return at(token) != 0 and views.get(at(token), {}).get("scene") == "World" and not Net.comeback.is_loading(at(token)) and not sheet(token).is_empty()

## The words a refused player reads.
func answer(token: String) -> String:
	var file := note_of(token)
	return FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else ""

func refused(token: String, words: String, what: String) -> void:
	DirAccess.remove_absolute(note_of(token))
	bring(token)
	await until("%s is told: %s" % [what, words], func(): return answer(token).contains(words), 25.0)
	DirAccess.remove_absolute(note_of(token))

func _comeback() -> void:
	await _open()
	var ana := bring(ANA)
	var rui := bring(RUI)
	await until("two friends join", func(): return at(ANA) and at(RUI) and views.size() == 2, 30.0)
	Mission.wanted = {"helper": true, "who": "pop", "lock": "", "surprise": "rain", "surprise_at": 4}
	get_tree().current_scene.start()
	await until("a mission of three", func(): return Net.world != null and plays(ANA) and plays(RUI), 40.0)
	var w := Net.world
	var m: Mission = w.mission
	for id in w.sheets:
		w.sheets[id].safe_until = 1e9
	ok(views.values().all(func(v): return not v.leak), "nobody gets anybody's token")

	print("--- a guest pays, everybody gets the helper")
	var place: int = m.state.spots.find_custom(func(one): return one.kind != "stall")
	var price: int = m.state.spots[place].price
	for id in [at(ANA), at(RUI)]:
		order.rpc_id(id, "rich", [price - 20])
		order.rpc_id(id, "go", [m.spots.view(place).stand_at() + Vector3(0.4 if id == at(ANA) else -0.4, 0.1, 0)])
	await until("two guests pay together", func(): return m.state.spots[place].done, 20.0)
	await until("exactly the price is gone", func(): return views[at(ANA)].purse + views[at(RUI)].purse == price - 40, 4.0)
	await until("and see the helper where it is", func(): return is_instance_valid(m.helper) and [ANA, RUI].all(func(t): return views[at(t)].helper != null and views[at(t)].helper.distance_to(m.helper.global_position) < 1.0), 8.0)
	m.state.goals[0].merge({"done": false, "lost": false, "gold": 50, "gems": 0}, true)
	var gold: int = views[at(ANA)].gold
	m.goals._finish(m.state.goals[0])
	await until("a goal pays guests, too", func(): return views[at(ANA)].gold == gold + 50 and views[at(RUI)].gold >= 50, 4.0)

	print("--- crash")
	var slot: int = Net.players[at(ANA)].slot
	sheet(ANA).merge({"hp": 31.0, "ult": 0.4, "revived": 1}, true)
	w.tally.put(at(ANA), {"crates": 7.0})
	var old := at(ANA)
	crash(ana)
	ana = bring(ANA)
	await until("a crashed player is back, long before the old line times out", func(): return again(ANA, old) and w.sheets.size() == 3, 30.0)
	ok(is_equal_approx(sheet(ANA).hp, 31.0) and is_equal_approx(sheet(ANA).ult, 0.4) and sheet(ANA).revived == 1, "as hurt and as charged as before: %s" % [[sheet(ANA).hp, sheet(ANA).ult, sheet(ANA).revived]])
	ok(Net.players[at(ANA)].slot == slot and w.tally.of(at(ANA), "crates") >= 7.0, "in the same place, and what was done still counts")
	await until("and sees that, too", func(): return is_equal_approx(views.get(at(ANA), {}).get("hp", 0.0), 31.0), 5.0)
	ok(not views[at(ANA)].leak, "still no tokens around")

	print("--- strangers and doubles")
	await refused(NOBODY, "on a mission", "a stranger")
	await refused(ANA, "already playing", "a second window with the same save")
	await refused(Profile.account.token, "already playing", "a copy of the host")
	ok(Net.players.size() == 3 and plays(ANA) and plays(RUI), "and nobody was disturbed")

	print("--- down, and a clean leave")
	sheet(RUI).safe_until = 0.0
	w._host_lose_hp(at(RUI), 9999.0)
	sheet(RUI).revived = 2
	order.rpc_id(at(RUI), "leave", [])
	await until("a player leaves", func(): return at(RUI) == 0, 5.0)
	OS.kill(rui)
	rui = bring(RUI)
	await until("and comes back", func(): return plays(RUI), 30.0)
	ok(sheet(RUI).down and sheet(RUI).revived == 2 and w.is_out(at(RUI)), "still out: leaving is no way around falling")

	print("--- gone while loading")
	var gone := at(ANA)
	crash(ana)
	ana = bring(ANA)
	await until("the welcome", func(): return at(ANA) != gone and at(ANA) and Net.comeback.is_loading(at(ANA)), 30.0)
	var loading := at(ANA)
	crash(ana)
	await refused(ANA, "try again in a few seconds", "who crashes while loading and is too quick")
	await wait(9.0)
	ana = bring(ANA)
	await until("gone again while loading, and back again", func(): return again(ANA, loading), 60.0)
	ok(is_equal_approx(sheet(ANA).hp, 31.0), "still the same health: %s" % sheet(ANA).hp)

	print("--- two at once, and the checkpoint in between")
	crash(ana)
	crash(rui)
	await until("both are gone", func(): return w.sheets.size() == 1, 45.0)
	await _to_boss()
	ok(m.state.rested, "the party rested meanwhile")
	for id in w.sheets:
		w.sheets[id].safe_until = 1e9
	ana = bring(ANA)
	rui = bring(RUI)
	await until("both come back at once, in the boss fight", func(): return plays(ANA) and plays(RUI), 45.0)
	ok(not sheet(RUI).down and sheet(RUI).revived == 0 and sheet(ANA).hp == sheet(ANA).stats.max_hp, "the checkpoint helped them, too: %s" % [[sheet(RUI).down, sheet(RUI).revived, sheet(ANA).hp, sheet(ANA).stats.max_hp, sheet(ANA).own]])
	await until("they stand in the arena", func(): return [ANA, RUI].all(func(t): return m.plan.inside(m.plan.arena, sheet(t).pos, -1.0)), 5.0)
	await until("and see the boss", func(): return [ANA, RUI].all(func(t): return views[at(t)].state.boss == m.state.boss), 5.0)

	print("--- the end")
	crash(rui)
	await until("one misses the end", func(): return w.sheets.size() == 2, 45.0)
	w.host_finish(true)
	await until("the others see the results", func(): return views[at(ANA)].results and views[at(ANA)].wins == 1, 10.0)
	rui = bring(RUI)
	await until("who missed it gets results and win afterwards", func(): return plays(RUI) and views[at(RUI)].results and views[at(RUI)].wins == 1, 30.0)
	var first := at(ANA)
	crash(ana)
	ana = bring(ANA)
	await until("who had it already only sees it", func(): return again(ANA, first) and views[at(ANA)].results, 30.0)
	ok(views[at(ANA)].wins == 0, "it doesn't count twice")
	Net.return_to_lobby()
	await until("all go to the lobby", func(): return [ANA, RUI].all(func(t): return at(t) and views[at(t)].scene == "Lobby"), 20.0)
	bring(NOBODY)
	await until("where anybody may join", func(): return Net.players.size() == 4, 25.0)
