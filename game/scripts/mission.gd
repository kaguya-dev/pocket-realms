class_name Mission
extends Node3D
## Runs a mission, the same way in every world: fights, gates, chests, checkpoint and boss.
## The host decides everything in _host_tick; `state` is plain data that is sent to everyone
## whenever it changes, and is enough on its own for a player who joins midway.

const TICK := 0.2
const ARRIVE := 3.6          ## how far onto an island you walk to count as being in the room
const LEAVE := 2.2           ## and how close to the rim before you don't any more
## By difficulty: the chance that a small foe becomes a cleverer one, and champions per wave.
const TOUGHER := [0.0, 0.0, 0.15, 0.25, 0.35]
const CHAMPIONS := [0.0, 0.0, 0.6, 1.0, 1.6]
const SHRINE := {"foot": "8a5a86", "step": "fff0d2", "top": "ff7eb0", "key": "ffc53d"}
const CONFETTI := [Color("ff7eb0"), Color("ffc53d"), Color("2bb8ae"), Color("fff0d2")]

## Dev scenes may ask for what is otherwise left to chance: {goals, helper, who, lock, surprise, surprise_at, champion}.
static var wanted := {}

var world: Node
var plan: LevelPlan
## text, goal, boss, stage, stages and waiting are for the HUD; every PC writes `text` in its own
## language from `say`, [format, values...]. `next` = room the party has to beat or reach,
## `at` = island to appear on, `fight` = island being fought on or -1, `visited` = islands someone
## has set foot on, `closed` = gates, `opened`/`locked` = chests, `broken` = crates. `goals`, `spots` and
## `awards` belong to Goals, CoinSpots and Awards, `film` to BossFilms, `eggs` to Eggs.
var state := {"text": "", "say": [], "goal": null, "boss": -1, "stage": 0, "stages": LevelPlan.FIGHTS + 1, "next": 1, "at": 0, "fight": -1,
	"waiting": null, "fallen": false, "visited": [0], "guarded": false, "bots": false,
	"wave": 0, "waves": 0, "closed": [], "opened": [], "locked": [], "broken": [], "rested": false,
	"goals": [], "spots": [], "awards": {}, "weather": "", "rival": Rival.blank(), "star": -1, "film": {},
	"eggs": {"done": [], "awake": [], "at": {}, "steps": {}}}

var goals := Goals.new()
var spots := CoinSpots.new()
var surprises := Surprises.new()
var hands := BossHands.new()
var weather := Weather.new()
var scenes := StoryScenes.new()
var rival := Rival.new()
var films := BossFilms.new()
var vote := SkipVote.new()
var eggs := Eggs.new()
var helper: HelperBot          ## the found one, once it was wound up

var _gates: Array[LevelGate] = []
var _chests: Array[LevelChest] = []
var _crates: Array[LevelCrate] = []
var _shrine: Node3D
var _seen_state := false
var _boss_music := false
var _outlines: Array[PackedVector2Array] = []      ## for the map
var _here := 0                ## the last room the local player stood in

# Host only.
var _running := false
var _tick := 0.0
var _queue: Array = []        ## still to appear in this wave: [kind, mark (see Champion)]
var _spawn_wait := 0.0
var _between := 0.0           ## pause before the next wave
var _foes := {}               ## id -> true: this fight's enemies
var _guards := {}             ## the same for the treasure island
var _still := {}              ## id -> [position, health, seconds without change]
var _astray := {}             ## player id -> seconds spent outside a running fight
var _in_room := {}            ## player id -> true: standing in the room that is next
var _beyond := {}             ## player id -> seconds spent somewhere still locked
var _later: Array = []        ## [seconds, callable]
var _last_acts := {}          ## player id -> when they last swung or used a gadget

func setup(the_world: Node) -> void:
	world = the_world
	plan = world.realm.plan
	films.finish = func():      # the defeat makes way for the story, and that for the results
		_send()
		_in(0.4, func(): scenes.after(world.host_finish.bind(true)))
	for part: Node in [goals, spots, surprises, hands, weather, scenes, rival, films, eggs, vote]:
		part.set("mission", self)
		part.set("world", world)
		add_child(part)
	if Modifiers.current() == "dark":
		var night := LightsOut.new()
		night.world = world
		add_child(night)
	for info in plan.gates:
		_gates.append(LevelGate.new(info, plan.world.gate))
		add_child(_gates[-1])
	for info in plan.chests:
		_chests.append(LevelChest.new(info, plan.world.chest))
		add_child(_chests[-1])
	for info in plan.crates:
		_crates.append(LevelCrate.new(info, LevelDressing.of(plan.world), plan.world.get("crate_dust", LevelCrate.DUST)))
		add_child(_crates[-1])
	_build_shrine()
	# Ways onward stay shut until the room before them is beaten.
	for i in plan.gates.size():
		if plan.gates[i].onward:
			state.closed.append(i)
	for island in plan.islands:
		var outline := PackedVector2Array()
		for i in 48:
			var p: Vector3 = island.center + LevelPlan.rim(island, TAU * i / 48.0)
			outline.append(Vector2(p.x, p.z))
		_outlines.append(outline)
	for i in plan.chests.size():
		if plan.chests[i].grand:
			state.locked.append(i)
	_say("Follow the path to %s", [plan.islands[1].name])
	state.goal = _goal(1)
	_show_state(true)

## The big key of the checkpoint. It winds up fast when the party arrives.
func _build_shrine() -> void:
	var island: Dictionary = plan.islands[plan.rest]
	_shrine = Node3D.new()
	_shrine.position = island.center + island.shrine
	add_child(_shrine)
	var foot := _shrine_color("foot")
	var step := _shrine_color("step")
	var gold := _shrine_color("key")
	LevelKit.new().lathe([[1.75, 0.0, foot], [1.75, 0.3, foot.lightened(0.2)], [1.45, 0.36, step], [1.45, 0.62, step], [1.25, 0.68, _shrine_color("top")], [0.5, 0.74, gold], [0.0, 0.74, gold]], 14).node(_shrine)
	var key := Toy.wind_up_key(gold)
	key.name = "Key"
	key.rotation.x = PI / 2.0
	key.scale = Vector3.ONE * 5.0
	key.position.y = 2.7
	var turn := Node3D.new()
	turn.name = "Turn"
	_shrine.add_child(turn)
	turn.add_child(key)

## A world may bring its own colours ("shrine" in data/worlds).
func _shrine_color(part: String) -> Color:
	return Color(plan.world.get("shrine", {}).get(part, SHRINE[part]))

func _process(delta: float) -> void:
	_shrine.get_node("Turn").rotate_y(0.8 * delta)
	Sound.heat(heat())

## How wild it is right now, for the music: 0 on a walk, more with every wave, and with every third of its
## health that the boss has lost. Everybody works it out from what they see, so a guest hears the same.
func heat() -> float:
	if world.over:
		return 0.0
	if state.boss != -1:
		var boss: Enemy = world.enemies.get(state.boss)
		if boss == null or boss.is_dead() or films.is_playing():
			return 0.0
		var left := boss.hp / boss.max_hp
		return 1.0 if left <= 0.335 else 0.6 if left <= 0.665 else 0.0
	if state.fight != -1:
		return lerpf(0.65, 1.0, float(state.wave) / maxf(state.waves, 1.0)) if plan.islands[state.fight].kind == "fight" else 0.0
	return 0.8 if state.rival.get("duel", -1) != -1 or state.guarded and not state.locked.is_empty() else 0.0

# --- For world.gd ----------------------------------------------------------------------------

func spawn_point(slot: int) -> Vector3:
	return plan.islands[state.at].arrivals[slot % plan.islands[state.at].arrivals.size()] + Vector3.UP * 0.1

func host_start() -> void:
	state.bots = not Bots.ids().is_empty()      # stays, also when a person takes the place of the last one
	_running = true
	goals.host_pick()
	surprises.host_pick()
	weather.host_pick()
	rival.host_pick()
	spots.host_place()
	_show_state(true)

func host_enemy_died(enemy: Enemy) -> void:
	_foes.erase(enemy.id)
	_guards.erase(enemy.id)
	surprises.host_enemy_died(enemy)
	rival.host_enemy_died(enemy)
	eggs.host_enemy_died(enemy)
	if enemy.id == state.boss:
		_win()

func apply_state(new_state: Dictionary) -> void:
	var first := not _seen_state
	_seen_state = true
	state = new_state
	_write_text()
	_note_secret()
	_show_state(first and not Net.is_host())
	scenes.greet()
	# Someone who joins midway was placed at the start before this message arrived.
	if first and not Net.is_host() and state.at > 0 and world.local_player():
		_move_player(world.local_player(), spawn_point(Net.players[Net.my_id()].slot))

func on_event(kind: String, data: Array) -> void:
	match kind:
		"mission_wave":
			if data[0] > 1:
				Sound.play("wave_start")
		"mission_room": Sound.play("room_start")
		"mission_wait": Sound.play("room_wait")
		"mission_foe":
			Sound.play("foe_spawn", data[0])
			Fx.dust(world, data[0], Color("d8c4f0"), 12, 0.5)
		"mission_clear": _celebrate(data[0])
		"mission_rest": _show_rest()
		"mission_crate": _crates[data[0]].smash()
		"mission_goal": goals.pay_out(data[0])
		"mission_paid": spots.on_paid(data[0], data[1], data[2], data[3], data[4])
		"mission_bought": _show_bought(data[0])
		"mission_hands": hands.show_hands(data[0], data[1], data[2])
		"mission_helper":
			if is_instance_valid(helper):
				helper.on_show(data[0], data[1])
		"mission_foe_special": _greet_special(data[0], data[1])
		"mission_words": if not films.is_playing(): world.hud.show_last_words(tr(plan.world.last_words[data[0]]), tr(GameData.enemies()[plan.world.boss].name))
		"mission_piggy", "mission_rain", "mission_present", "mission_gems": surprises.on_event(kind, data)
		"mission_rival": rival.on_event(data)
		"mission_scene": scenes.on_event(data)
		"mission_vote": vote.on_event(data)
		"mission_egg": eggs.on_event(data)
		"mission_guards": world.hud.toast(tr("The treasure is guarded!"))
		"mission_pull":
			if world.players.has(data[0]):
				_move_player(world.players[data[0]], data[1])

# --- Everyone: words and map -------------------------------------------------------------------

func _say(format: String, values := []) -> void:
	state.say = [format] + values
	_write_text()

func _write_text() -> void:
	if state.waiting != null:
		var count := [state.waiting.here, state.waiting.need]
		state.text = (tr("Help your fallen friend up first: %d of %d here") if state.fallen else tr("Waiting for everyone: %d of %d here")) % count
	elif state.say:
		var values: Array = state.say.slice(1).map(func(v): return tr(v) if v is String else v)
		state.text = tr(state.say[0]) % values if values else tr(state.say[0])

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and plan:
		_write_text()

## Everything the map shows. Guests know the layout from the seed and the rest from `state`.
func map() -> Dictionary:
	var me: Player = world.local_player()
	if me:
		for i in plan.islands.size():
			if plan.inside(i, me.global_position):
				_here = i
	var rooms := []
	for i in plan.islands.size():
		var status := _room_status(i)
		rooms.append({"center": plan.islands[i].center, "outline": _outlines[i], "kind": plan.islands[i].kind,
			"name": tr(_room_name(i)) if status != "unknown" else "", "status": "here" if i == _here else status,
			"paths": plan.islands[i].paths, "colors": plan.islands[i].colors})
	var bridges := []
	for b in plan.bridges:
		bridges.append({"from": b.from, "to": b.to, "open": not state.closed.any(func(g):
			return plan.gates[g].island in [b.a, b.b] and plan.gates[g].to in [b.a, b.b])})
	var chests := []
	for i in plan.chests.size():
		if plan.chests[i].island in state.visited:
			chests.append({"pos": plan.chests[i].pos, "opened": i in state.opened or rival.has_taken(i)})
	for spot in state.spots:
		if spot.kind == "chest" and spot.island in state.visited:
			chests.append({"pos": spot.pos, "opened": spot.done})
	return {"rooms": rooms, "bridges": bridges, "chests": chests, "goal": state.goal}

func _room_name(island: int) -> String:
	return plan.islands[island].name if plan.islands[island].name else "Start"

func _room_status(island: int) -> String:
	if island == plan.side:
		var host: int = plan.islands[island].exits[0].to
		if state.guarded and state.locked.is_empty():
			return "beaten"
		return "open" if host < state.next else "locked" if host == state.next else "unknown"
	if island < state.next or state.stage == state.stages:
		return "beaten"
	# While a room is being fought in, the one behind it is the next one: seen, but shut.
	if island == state.next:
		return "open"
	return "locked" if island == state.next + 1 and state.fight == state.next else "unknown"

# --- Everyone: showing the state ----------------------------------------------------------------

func _show_state(instant: bool) -> void:
	for i in _gates.size():
		_gates[i].set_closed(i in state.closed, instant)
	for i in _chests.size():
		_chests[i].set_locked(i in state.locked, instant)
		if i in state.opened:
			_chests[i].open(instant)
	for i in state.broken:
		if is_instance_valid(_crates[i]):
			_crates[i].smash(instant)
	spots.show_state(instant)
	rival.show_state(instant)
	films.show_state()
	if instant:
		eggs.show_state.call_deferred()      # they are placed once the mission stands
	if state.boss != -1 and not _boss_music:
		_boss_music = true
		Sound.music(plan.world.boss_music)
		if GameData.variants().has(plan.world.boss) and not films.is_playing():
			world.hud.toast(GameData.variants()[plan.world.boss].text)

func _celebrate(island: int) -> void:
	world.hud.toast(tr("%s is clear!") % tr(plan.islands[island].name))
	for i in plan.gates.size():
		if plan.gates[i].island != island:
			continue
		for j in 8:
			var burst: Vector3 = plan.gates[i].pos + Vector3(randf_range(-2, 2), randf_range(1, 3), randf_range(-2, 2))
			get_tree().create_timer(j * 0.07).timeout.connect(func(): Fx.dust(world, burst, CONFETTI[j % CONFETTI.size()], 9, 0.26))

func _show_rest() -> void:
	Sound.play("checkpoint", _shrine.global_position)
	world.hud.toast(tr("All wound up again!"))
	Fx.ring(world, _shrine.global_position, 7.0, _shrine_color("top"))
	Fx.star(world, _shrine.global_position + Vector3.UP * 3.0, 4.5, _shrine_color("key"))
	var turn: Node3D = _shrine.get_node("Turn")
	turn.create_tween().tween_property(turn.get_node("Key"), "rotation:z", TAU * 3.0, 2.2).as_relative().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in 10:
		var pos := _shrine.global_position + LevelPlan.toward(i * 0.63) * 2.4
		get_tree().create_timer(i * 0.08).timeout.connect(func(): Fx.sparkle(world, pos, CONFETTI[i % CONFETTI.size()]))

func _move_player(player: Player, pos: Vector3) -> void:
	Fx.dust(world, player.global_position, Color("fff0d2"), 14, 0.5)
	Fx.dust(world, pos, Color("ffc53d"), 14, 0.4)
	if player.moves_here():
		player.global_position = pos
		player.velocity = Vector3.ZERO
		player._safe_pos = pos
	if player.is_local:
		world.camera.snap()

# --- Host: the flow --------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _running or world.over or not Net.is_host() or scenes.on != "":
		return
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] -= delta
		if _later[i][0] <= 0.0:
			var act: Callable = _later.pop_at(i)[1]
			act.call()
	films.host_tick(delta)
	_watch_swings()
	_release_foes(delta)
	_tick += delta
	if _tick >= TICK:
		_tick -= TICK
		_host_tick()

## Something worth a look has come into the fight.
func _greet_special(mark: int, pos: Vector3) -> void:
	if mark == Champion.GOLDEN:
		world.hud.toast(tr(Champion.KINDS[mark].name))
		Sound.play("item_rare")
	else:
		Fx.pop_text(world, world.bent(pos) + Vector3.UP * 0.8, Champion.KINDS[mark].name, Champion.color(mark), 84)

func _show_bought(index: int) -> void:
	var spot: Dictionary = state.spots[index]
	match spot.kind:
		"helper": world.hud.toast(tr("%s joins the party!") % GameData.helpers()[spot.who].name)
		"pad": world.hud.toast(tr("Hold on tight!"))
	Sound.play("ui_buy")

func _send() -> void:
	Net.mission_state.rpc(state)

func _in(seconds: float, act: Callable) -> void:
	_later.append([seconds, act])

func _goal(island: int) -> Vector3:
	# Far enough in that a whole party gathered around the marker counts as being in the room.
	var spot: Vector3 = plan.islands[island].arrivals[0].lerp(plan.islands[island].arrivals[1], 0.5)
	while not plan.inside(island, spot, ARRIVE + 2.6) and spot.distance_to(plan.islands[island].center) > 0.5:
		spot = spot.move_toward(plan.islands[island].center, 0.5)
	return spot

func _host_tick() -> void:
	_forget_lost(_foes)
	_forget_lost(_guards)
	_touch_chests()
	_note_visits()
	if state.fight == -1:
		_guard_locked_rooms()
		_watch_room()
	else:
		_bring_back_strays()
		_run_waves()
	_watch_guards()
	_unstick(_foes, state.fight)

func _anyone_on(island: int, margin: float) -> bool:
	return world.people_targets().any(func(t): return t.pos.y > -1.0 and plan.inside(island, t.pos, margin))

## Everyone: the treasure island is this world's secret room.
func _note_secret() -> void:
	if plan.side in state.visited and plan.side != -1:
		Profile.found_secret(Net.mission.world)

func _note_visits() -> void:
	for i in plan.islands.size():
		if not i in state.visited and _anyone_on(i, 1.0):
			state.visited.append(i)
			_send()

## A fight begins only when every connected player stands in the room. The checkpoint, which
## heals and revives, is happy with anyone.
func _watch_room() -> void:
	if plan.islands[state.next].kind == "rest":
		if _anyone_on(state.next, ARRIVE):
			_arrive(state.next)
		return
	var newcomers := false
	var who: Array = world.people()      # bots hop after them
	var need := who.size()
	var fallen := false
	for id in who:
		var s: Dictionary = world.sheets[id]
		if world.is_out(id):
			_in_room.erase(id)
			need -= 1      # nobody can help this one; the checkpoint will
			continue
		fallen = fallen or s.down
		var there: bool = not s.down and s.pos.y > -1.0 and plan.inside(state.next, s.pos, LEAVE if _in_room.has(id) else ARRIVE)
		if there and not _in_room.has(id):
			_in_room[id] = true
			newcomers = true
		elif not there:
			_in_room.erase(id)
	for id in _in_room.keys():
		if not world.sheets.has(id):
			_in_room.erase(id)
	var here := _in_room.size()
	if here == need and need > 0 and world.crew.may_shut(state.next):
		_in_room.clear()
		state.waiting = null
		state.fallen = false
		_arrive(state.next)
		return
	var waiting: Variant = {"here": here, "need": need} if here > 0 and here < need else null
	if waiting != state.waiting or fallen != state.fallen:
		state.waiting = waiting
		state.fallen = fallen
		_write_text()
		_send()
		if newcomers:
			Net.world_event.rpc("mission_wait", [])

## The party voted not to wait any longer: whoever is still elsewhere comes to the others.
func host_fetch() -> void:
	if state.fight != -1 or state.waiting == null or state.fallen or world.over:
		return
	for id in world.sheets:
		if not _in_room.has(id) and not world.sheets[id].down:
			var pos := _goal(state.next) + Vector3(0.7, 0, 0).rotated(Vector3.UP, Net.players[id].slot * TAU / 6.0) + Vector3.UP * 0.1
			world.sheets[id].pos = pos
			Net.world_event.rpc("mission_pull", [id, pos])

## The gates already stop people. This makes sure that whatever trick gets somebody past one,
## they end up back with the party.
func _guard_locked_rooms() -> void:
	for id in world.sheets:
		var pos: Vector3 = world.sheets[id].pos
		var wrong := _past_shut_gate(pos)
		for i in plan.islands.size():
			if plan.inside(i, pos) and (i > state.next if i != plan.side else _room_status(i) in ["locked", "unknown"]):
				wrong = true
		_beyond[id] = _beyond.get(id, 0.0) + TICK if wrong and pos.y > -3.0 else 0.0
		if _beyond[id] > 0.3:
			_beyond[id] = 0.0
			_pull_in(id)

func _past_shut_gate(pos: Vector3) -> bool:
	for i in state.closed:
		var gate: Dictionary = plan.gates[i]
		var off: Vector3 = pos - gate.pos
		var out := LevelPlan.toward(gate.angle)
		if off.dot(out) > 0.4 and off.dot(out) < 9.0 and absf(off.dot(out.cross(Vector3.UP))) < 1.7:
			return true
	return false

func _arrive(island: int) -> void:
	state.at = island
	match plan.islands[island].kind:
		"fight":
			state.fight = island
			state.wave = 0
			state.waves = plan.islands[island].waves.size()
			goals.host_fight_began()
			state.goal = null
			rival.host_stop()
			_shut_room()
			_next_wave(1.2)
		"rest":
			state.next = plan.arena
			state.rested = true
			_open_room(island)
			_say("The boss waits ahead. Ready?")
			state.goal = _goal(plan.arena)
			for id in world.sheets:
				world.sheets[id].revived = 0
				if world.sheets[id].down:
					_pull_in(id)
					world._host_revive(id, 1.0)
				else:
					world.host_heal(id, 9999.0, false, 0, "checkpoint")
			if is_instance_valid(helper) and not helper.is_dead():
				helper.hp = helper.max_hp
			Net.world_event.rpc("mission_rest", [])
		"arena":
			goals.host_boss_began()
			surprises.host_stop()
			weather.host_stop()
			rival.host_stop()
			state.fight = island
			state.goal = null
			_say("Here it comes!")
			_shut_room()
			_in(0.6, func(): scenes.before(films.host_entrance))
	_send()

func _shut_room() -> void:
	for i in plan.gates.size():
		if plan.gates[i].island == state.fight and not i in state.closed:
			state.closed.append(i)
	_astray.clear()
	Net.world_event.rpc("mission_room", [state.fight])

func _open_room(island: int) -> void:
	state.closed = state.closed.filter(func(i): return plan.gates[i].island != island)

## Once a fight runs, anyone who ends up outside it for a while is brought back in.
func _bring_back_strays() -> void:
	for id in world.sheets:
		var pos: Vector3 = world.sheets[id].pos
		# The rim is part of the room; only being off the island counts.
		if plan.inside(state.fight, pos, -0.3) and pos.y > -3.0 and not _past_shut_gate(pos):
			_astray.erase(id)
			continue
		_astray[id] = _astray.get(id, 0.0) + TICK
		if _astray[id] > 2.0:
			_pull_in(id)

func _pull_in(id: int) -> void:
	_astray.erase(id)
	var pos := spawn_point(Net.players[id].slot)
	world.sheets[id].pos = pos
	Net.world_event.rpc("mission_pull", [id, pos])

# --- Host: waves -------------------------------------------------------------------------------------

func _next_wave(pause: float) -> void:
	state.wave += 1
	_between = pause
	_queue = _wave_kinds(plan.islands[state.fight].waves[state.wave - 1])
	var gold := surprises.host_golden(_queue)
	if gold >= 0:
		_queue[gold][1] = Champion.GOLDEN
	_say("Beat the toys! Wave %d of %d", [state.wave, state.waves])
	Net.world_event.rpc("mission_wave", [state.wave, state.waves])

## Bigger parties face more small foes. From the third difficulty on some of them turn into tougher
## ones, and champions lead them. Returns [kind, mark] for each.
func _wave_kinds(letters: String) -> Array:
	var kinds := []
	for c in letters:
		kinds.append(plan.world.kinds[c])
	var big := Balance.big(world.party().x)
	var extra := roundi(kinds.size() * (GameData.for_party("crowd", world.party().x, world.party().y) - 1.0 + Balance.BIG_CROWD * big))
	for i in extra:
		kinds.append(plan.world.kinds.r if i % 3 == 2 else plan.world.kinds.m)
	kinds = Modifiers.thin(kinds)
	var hard := int(Net.mission.difficulty)
	for i in kinds.size():
		if kinds[i] == plan.world.kinds.m and randf() < TOUGHER[hard] + Balance.BIG_TOUGHER * big:
			kinds[i] = plan.world.kinds.d if i % 2 else plan.world.kinds.r
	_mix_in(kinds)
	var out := kinds.map(func(kind): return [kind, Champion.NONE])
	var champions: int = floori(CHAMPIONS[hard]) + (1 if randf() < fmod(CHAMPIONS[hard], 1.0) else 0)
	for i in mini(champions, out.size()):
		out[i * 2 % out.size()][1] = wanted.get("champion", randi_range(Champion.QUICK, Champion.MENDER))
	return out

## A world may have a fifth kind ("t"). It comes in place of every other thrower and every fourth runner.
func _mix_in(kinds: Array) -> void:
	if not plan.world.kinds.has("t"):
		return
	var seen := {plan.world.kinds.d: 1, plan.world.kinds.r: 1}
	for i in kinds.size():
		if seen.has(kinds[i]):
			var kind: String = kinds[i]
			seen[kind] += 1
			if seen[kind] % (2 if kind == plan.world.kinds.d else 4) == 1:
				kinds[i] = plan.world.kinds.t

func _release_foes(delta: float) -> void:
	if _queue.is_empty() or state.fight == -1:
		return
	_between -= delta
	_spawn_wait -= delta
	var cap := mini(10 + 2 * world.party().x + ceili(world.party().y / 2.0), 18)
	if _between <= 0.0 and _spawn_wait <= 0.0 and _foes.size() < cap:
		_spawn_wait = 0.16
		_foes[_spawn(_queue.pop_front(), state.fight).id] = true

func _spawn(entry: Array, island: int) -> Enemy:
	var pos := _foe_spot(island)
	Net.world_event.rpc("mission_foe", [pos])
	if entry[1] != Champion.NONE:
		Net.world_event.rpc("mission_foe_special", [entry[1], pos])
	return world.spawn_enemy(entry[0], pos + Vector3.UP * 0.1, {"mark": entry[1]})

## A random spot on solid ground, away from players, the rim, gates and props.
func _foe_spot(island: int) -> Vector3:
	var info: Dictionary = plan.islands[island]
	var targets: Array = world.host_targets()
	var best: Vector3 = info.center
	var best_room := -INF
	for i in 40:
		var p := LevelPlan.rim(info, randf() * TAU, sqrt(randf()))
		if LevelPlan.depth(info, p) < 2.4 or not LevelPlan.is_clear(info, p, 0.75):
			continue
		if info.exits.any(func(e): return p.distance_to(LevelPlan.rim(info, e.angle)) < 3.6):
			continue
		var room := INF
		for t in targets:
			room = minf(room, t.pos.distance_to(info.center + p))
		if room > 6.5 and room < 13.0:
			return info.center + p
		if minf(room, 13.0) > best_room:
			best_room = minf(room, 13.0)
			best = info.center + p
	return best

func _run_waves() -> void:
	if plan.islands[state.fight].kind != "fight" or not _queue.is_empty():
		return
	if state.wave < state.waves:
		# The next wave overlaps the last stragglers, so there is always something to hit.
		if _foes.size() <= 2:
			_next_wave(1.2 if _foes.is_empty() else 0.6)
			_send()
	elif _foes.is_empty() and not rival.host_wants_duel(state.fight):
		_clear_island()

func _clear_island() -> void:
	var done: int = state.fight
	state.fight = -1
	state.stage += 1
	_open_room(done)
	state.next = done + 1
	state.goal = _goal(state.next)
	_say("Take a breather at %s" if state.next == plan.rest else "On to %s", [plan.islands[state.next].name])
	_astray.clear()
	Net.world_event.rpc("mission_clear", [done])
	goals.host_island_cleared()
	surprises.host_island_cleared(done)
	weather.host_island_cleared(done)
	rival.host_island_cleared(done)
	_send()

## Enemies that vanished without telling us must not hold up a fight.
func _forget_lost(group: Dictionary) -> void:
	for id in group.keys():
		if not world.enemies.has(id) or world.enemies[id].is_dead():
			group.erase(id)

## Moves enemies that have been standing far away, stuck or off the island, back into the fight.
func _unstick(group: Dictionary, island: int) -> void:
	for id in _still.keys():
		if not group.has(id):
			_still.erase(id)
	for id in group:
		var foe: Enemy = world.enemies[id]
		var pos := foe.global_position
		var was: Array = _still.get(id, [pos, foe.hp, 0.0])
		if was[0].distance_to(pos) > 0.6 or was[1] != foe.hp:
			_still[id] = [pos, foe.hp, 0.0]
			continue
		was[2] += TICK
		_still[id] = was
		var target: Dictionary = world.host_nearest_target(pos)
		var far: bool = target.is_empty() or pos.distance_to(target.pos) > 5.0
		var lost: bool = not plan.inside(island, pos, -0.5)
		if (lost and was[2] > 3.0) or (far and was[2] > (14.0 if foe.kind == plan.world.kinds.d else 7.0)):
			var spot := _foe_spot(island)
			Net.world_event.rpc("mission_foe", [spot])
			foe.global_position = spot + Vector3.UP * 0.1
			_still.erase(id)

# --- Host: boss -----------------------------------------------------------------------------------------

func _call_boss() -> void:
	Net.world_event.rpc("mission_foe", [plan.boss_spot])
	var boss: Enemy = world.spawn_enemy(plan.world.boss, plan.boss_spot + Vector3.UP * 0.1)
	state.boss = boss.id
	_say("Defeat %s", [boss.data.name])
	_send()

func _win() -> void:
	state.stage = state.stages
	_say("You did it!")
	films.host_defeat(films.host_mood(world.sheets.keys().reduce(func(sum, id): return sum + world.tally.of(id, "downs"), 0.0)))
	# Everyone gets to see the ending: friends stand up, leftover foes fall over.
	for id in world.sheets:
		if world.sheets[id].down:
			world._host_revive(id, 0.5)
	var wait := 0.5
	for foe: Enemy in world.enemies.values():
		if not foe.is_dead() and foe.id != state.boss:
			var id := foe.id           # may be gone by then
			_in(wait, func(): if world.enemies.has(id) and not world.enemies[id].is_dead(): world.enemies[id]._host_die())
			wait += 0.12
	var lines: Array = plan.world.get("last_words", [])
	if lines:
		_in(1.8, func(): Net.world_event.rpc("mission_words", [int(Net.mission.seed) % lines.size()]))

## Everybody gets a title for the results.
func host_closing() -> void:
	var awards := Awards.hand_out(world.tally, world.people(), world.sheets.keys().filter(Bots.is_id))
	for id in awards:
		state.awards[int(Net.players[id].slot)] = awards[id]
	var star := Awards.star(world.tally, world.people())
	state.star = int(Net.players[star].slot) if Net.players.has(star) else -1
	_send()

# --- The found helper ------------------------------------------------------------------------------------

func host_wake_helper(index: int) -> void:
	var spot: Dictionary = state.spots[index]
	_make_helper(spot.who, spot.pos + Vector3.UP * 0.1)

func _make_helper(who: String, pos: Vector3) -> void:
	helper = HelperBot.new()
	helper.world = world
	helper.setup(HelperBot.ID, who, pos)
	add_child(helper)
	for i in state.spots.size():
		if state.spots[i].kind == "helper":
			spots.view(i).hand_over()
	Fx.star(world, world.bent(pos) + Vector3.UP, 3.0, UiKit.GOLD)

func host_helper_gone() -> void: _in(2.0, func(): if is_instance_valid(helper): helper.queue_free())

## The same as in World.host_targets(), as a list of one or none.
func helper_target() -> Array:
	return [{"id": HelperBot.ID, "pos": helper.global_position, "hp": helper.hp}] if is_instance_valid(helper) and not helper.is_dead() else []

func hurt_helper(amount: float, from: Vector3) -> void:
	if is_instance_valid(helper):
		helper.hurt(amount * Modifiers.value("taken"), from)

## A helper counts as one more pair of hands, within the same limit as friends.
func helper_near(pos: Vector3) -> int:
	return 1 if is_instance_valid(helper) and helper.can_wind(pos) else 0

func helper_may_wind(id: int) -> bool:
	return Modifiers.current() != "no_revive" and world.sheets[id].revived < int(GameData.combat().revives)

## Like a player's row in the snapshot.
func helper_row() -> Array:
	if not is_instance_valid(helper):
		return []
	var p := helper.global_position
	return [world.HELPER_SLOT, p.x, p.y, p.z, helper.visual.rotation.y, helper.state, helper.hp, helper.max_hp, 0, 0, 0, 0]

func show_helper(row: PackedFloat32Array) -> void:
	var pos := Vector3(row[1], row[2], row[3])
	if not is_instance_valid(helper):
		var who: Array = state.spots.filter(func(s): return s.kind == "helper" and s.done)
		if who.is_empty() or int(row[5]) == Enemy.State.DEAD:
			return
		_make_helper(who[0].who, pos)
	helper.max_hp = row[7]
	helper.apply(pos, row[4], int(row[5]), row[6])

# --- Host: the spring that skips an island -------------------------------------------------------------------

func host_skip_room() -> void:
	rival.host_moved_on()
	var skipped: int = state.next
	_open_room(skipped)
	state.next += 1
	state.stage += 1
	state.at = state.next
	state.goal = _goal(state.next)
	_say("On to %s", [plan.islands[state.next].name])
	_send()
	for id in world.sheets:
		_pull_in(id)

# --- Host: treasure ---------------------------------------------------------------------------------------

func _touch_chests() -> void:
	for i in _chests.size():
		if i in state.opened or i in state.locked or rival.has_taken(i):
			continue
		var info: Dictionary = plan.chests[i]
		if not world.people_targets().any(func(t): return t.pos.distance_to(info.pos) < (2.5 if info.grand else 2.0)):
			continue
		state.opened.append(i)
		_send()
		world.tally.add(_nearest(info.pos), "grand" if info.grand else "chests")
		for n in 2 if info.grand else 1:
			_in(0.4 + n * 0.5, func(): world.host_give_loot(info.pos + Vector3.UP * 0.5, func(stats): return Loot.from_chest(world.level, stats, 0.0, info.grand)))

func _watch_guards() -> void:
	if plan.side == -1 or (state.guarded and state.locked.is_empty()):
		return
	if not state.guarded:
		if state.fight == -1 and _anyone_on(plan.side, 2.6):
			state.guarded = true
			Net.world_event.rpc("mission_guards", [])
			for entry in _wave_kinds(plan.islands[plan.side].waves[0]):
				_guards[_spawn(entry, plan.side).id] = true
	elif _guards.is_empty():
		state.locked = []
		_send()

func _nearest(pos: Vector3) -> int: return world.host_nearest_target(pos, world.people_targets()).get("id", 0)

## Crates are not enemies, so watch for swings, dodges and flying shots near them.
func _watch_swings() -> void:
	for id in world.people():
		var s: Dictionary = world.sheets[id]
		var acted: float = s.next_attack + s.ready_at[0] + s.ready_at[1]
		if acted != _last_acts.get(id, 0.0):
			_last_acts[id] = acted
			_in(0.14, func(): _smash_near(s.pos + LevelPlan.toward(s.yaw) * 1.1, 2.0, id))
		if s.state == Player.State.DODGE:
			_smash_near(s.pos, 1.35, id)
	for shot: Shot in world._shots.values():
		if shot._opts.get("team", "") == "player" and not Bots.is_id(int(shot._opts.get("owner", 0))) and shot.global_position.y < 2.2:
			_smash_near(shot.global_position, 0.9, int(shot._opts.get("owner", 0)))

func _smash_near(pos: Vector3, reach: float, id := 0) -> void:
	rival.host_struck(pos, reach)
	eggs.host_hit(pos, reach, id)
	for i in _crates.size():
		if i in state.broken or ((plan.crates[i].pos - pos) * Vector3(1, 0, 1)).length() > reach:
			continue
		state.broken.append(i)
		world.tally.add(id if id > 0 else _nearest(pos), "crates")
		Net.world_event.rpc("mission_crate", [i])
		var lucky := randf() < 0.07
		world.host_give_loot(plan.crates[i].pos, func(_stats):
			return {"gold": randi_range(1, 4), "xp": 0, "items": [], "consumables": [Loot.consumable()] if lucky else []})
