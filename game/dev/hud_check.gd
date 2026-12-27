extends Node
## Development only: the display of a mission in its busiest moments, on every size of screen, with big and
## small letters, in both languages, for mouse, gamepad and thumbs. Nothing may lie on something else, leave
## the screen or cut its words. And the rules of who may speak when.
##   tools/run --headless res://dev/hud_check.tscn -- --autopilot=none --port=N [--sizes=1280x720,phone] [--moments=boss,down]
const SIZES := {"1280x720": Vector2i(1280, 720), "1366x768": Vector2i(1366, 768), "1920x1080": Vector2i(1920, 1080), "1280x800": Vector2i(1280, 800), "1024x768": Vector2i(1024, 768), "2560x1080": Vector2i(2560, 1080), "phone": Vector2i(2400, 1080), "small phone": Vector2i(1600, 720), "tablet": Vector2i(2000, 1200)}
const HANDS := ["phone", "small phone", "tablet"]

var failures := 0
var seen := 0
var busy: Node               ## hud_busy.gd, which knows how to make things happen
var problems := {}
var hud: Hud

func _ready() -> void:
	var sizes: Array = SIZES.keys()
	var moments := []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sizes="): sizes = Array(arg.get_slice("=", 1).split(","))
		elif arg.begins_with("--moments="): moments = Array(arg.get_slice("=", 1).split(","))
	await get_tree().process_frame
	get_tree().current_scene = null
	busy = load("res://dev/hud_busy.gd").new()
	busy.alone = false
	add_child(busy)
	await busy.open(self)
	hud = Net.world.hud
	if moments.is_empty() or "wave" in moments: await _rules()
	for moment: String in moments if moments else ["wave", "friend", "loot", "coin", "join", "boss", "down"]:
		await busy.play(moment)
		print("  looking over: ", moment)
		for size: String in sizes:
			for ui: String in ["normal", "large"]:
				if size in HANDS and ui == "normal": continue
				# Every pairing would take half an hour; these see each language and each kind of hand.
				for pair: Array in ([["pt_BR", "touch"], ["en", "touch"]] if size in HANDS else [["pt_BR", "mouse"], ["en", "pad"]]):
					await look(moment, size, ui, pair[0], pair[1])
	for problem: String in problems:
		failures += 1
		print("HUD  %s   [%d times, %s]" % [problem, problems[problem].size(), ", ".join(problems[problem].slice(0, 3))])
	print("HUD CHECK %s, %d views, failures=%d" % ["PASS" if failures == 0 else "FAIL", seen, failures])
	get_tree().quit(1 if failures else 0)

func look(moment: String, size: String, ui: String, locale: String, hand: String) -> void:
	get_window().size = SIZES[size]
	Settings.set_value("ui_size", ui)
	Settings.set_value("language", locale)
	use(hand)
	hud._fight_left = 1.0
	hud.news._queue.clear()
	hud.news._now = {}
	hud.news._in = 0.0
	hud.toast(tr("%s needs winding up!") % "Bartholomew Gw", 9.0, HudNews.Rank.DANGER)
	for i in 6: await get_tree().process_frame
	hud.news._in = 1.0
	hud._goal._in = 0.0      # put away at once, like the sign that is here at once
	for i in 2: await get_tree().process_frame
	_gather("%s %s %s %s %s" % [moment, size, ui, locale, hand])
	# The longest tip, and a tag with finds, in the same place.
	hud.news._now = {}
	hud.news.say(tr("Hold attack until your weapon glows, then let go: a big move.") + " " + tr("Close call! You hit 20% harder for two seconds."), HudNews.Rank.GOAL, 9.0)
	hud.news._in = 0.0
	for i in 2: await get_tree().process_frame
	hud.news._in = 1.0
	for i in 2: await get_tree().process_frame
	_gather("%s %s %s %s %s, long" % [moment, size, ui, locale, hand])

func _gather(where: String) -> void:
	seen += 1
	for problem: String in HudAudit.problems(Net.world):
		var short := problem.get_slice(" [P:", 0)
		if not problems.has(short): print("  first seen at %s: %s" % [where, short])
		problems.get_or_add(short, []).append(where)

func use(hand: String) -> void:
	var want: InputMode.Kind = {"mouse": InputMode.Kind.MOUSE, "pad": InputMode.Kind.PAD, "touch": InputMode.Kind.TOUCH}[hand]
	if InputMode.now != want:
		InputMode.now = want
		get_tree().call_group("input_mode", "input_mode_changed")

# --- Who may speak --------------------------------------------------------------------------

func ok(good: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if good else "FAIL", what])
	if not good: failures += 1

func _quiet() -> void:
	hud.news._queue.clear()
	hud.news._now = {}
	hud.news._in = 0.0
	hud.news._silent = 99.0
	await wait(0.1)

func _rules() -> void:
	var news: HudNews = hud.news
	var world: Node = Net.world
	Settings.set_value("hud_show", "normal")
	await wait(1.0)
	busy.foes(3)
	await wait(0.2)
	await _quiet()
	news.say("A tip", HudNews.Rank.TIP)
	news.found(["item", "lucky_coin", 1], "Lucky Coin", "x")
	news.found(["item", "ruler_greatsword", 3], "Ruler Greatsword", "x")
	await wait(0.5)
	ok(not news.is_speaking() and news.waiting().size() == 2, "in a fight finds and tips wait, and finds share a tag")
	news.say("A goal", HudNews.Rank.GOAL)
	await wait(0.4)
	ok(news.said() == tr("A goal"), "a goal is said in a fight")
	news.say("Danger", HudNews.Rank.DANGER)
	await wait(0.6)
	ok(news.said() == tr("Danger") and "A goal" in news.waiting(), "danger comes at once, and the goal again after it")
	news.goal("New goal")
	for foe: Enemy in world.enemies.values(): foe.gone = true
	news._queue = news._queue.filter(func(m): return m.rank < HudNews.Rank.GOAL)
	await wait(6.2)
	ok(news.said() == tr("%d new finds") % 2 or not tr("%d new finds") % 2 in news.waiting(), "finds are told when it is calm")
	await _quiet()
	Settings.set_value("hud_show", "calm")
	news.say("A joke", HudNews.Rank.CHAT)
	ok(news.waiting().is_empty(), "no chatter for those who want it calm")
	Settings.set_value("hud_show", "normal")
	news._queue.append({"text": "Old", "small": "", "rank": HudNews.Rank.GOAL, "stays": 2.0, "pictures": [], "age": 0.0, "waited": 99.0})
	await wait(0.1)
	ok(news.said() != "Old" and news.waiting().is_empty(), "what waited too long is never said")
	await _quiet()
	var friend: HudFriend = hud._friends.get_child(0)
	await wait(4.5)
	ok(not friend._words.visible, "a healthy friend is only a face")
	world.sheets[friend.id].hp = 20.0
	await wait(0.6)
	ok(friend._words.visible and friend._words.modulate.a > 0.9, "a hurt one shows the bar at once")
	world.sheets[friend.id].hp = world.sheets[friend.id].stats.max_hp
	var sign: FriendSign = world.players[friend.id].find_children("*", "FriendSign", true, false)[0]
	var line: ShaderMaterial = world.players[friend.id].visual._materials[0].next_pass
	for foe: Enemy in world.enemies.values(): foe.gone = true
	await wait(3.6)
	ok(not sign.bar.visible and line.get_shader_parameter("color").is_equal_approx(Color(0.19, 0.08, 0.13)), "in peace a healthy friend has a dark line and no bar")
	ok(hud._tray.modulate.a < 0.9 and hud._own.modulate.a < 0.9, "full gadgets and full health step back")
	busy.me.ability_wait[0] = 5.0
	world.sheets[1].hp = 60.0
	await wait(0.6)
	ok(hud._tray.modulate.a > 0.95 and hud._own.modulate.a > 0.95, "and return the moment they matter")
	world.sheets[1].hp = world.sheets[1].stats.max_hp
	busy.foes(3)
	await wait(0.8)
	ok(sign.bar.visible and line.get_shader_parameter("color").is_equal_approx(sign.color), "in a fight the friend's own colour is on the line and the bar")
	ok(sign.over.lift > 0.0, "and the name makes room for the bar")
	var foe: Enemy = world.enemies.values()[0]
	ok(foe._bar.material_override == sign.bar.material_override, "all bars over heads share one material")
	ok(world.players[1].find_children("*", "FriendSign", true, false).is_empty(), "your own toy has none")
	var own: LifeBar = hud._own._life
	own._process(0.0)
	var drawn := [0]
	own.draw.connect(func(): drawn[0] += 1)
	await wait(1.0)
	ok(drawn[0] <= 1, "a bar on which nothing happens is not drawn again (%d times in a second)" % drawn[0])
	for enemy: Enemy in world.enemies.values(): enemy.gone = true

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout
