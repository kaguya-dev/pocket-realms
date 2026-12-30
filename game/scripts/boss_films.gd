class_name BossFilms
extends Node
## The films around a boss fight: its entrance with a name card, and how it winds down.
## The host decides when one starts and when it is over, and while one runs nobody can be hurt and
## neither can the boss. `state.film` tells everybody: {} or {n, kind, full, left, over, mood}.
## Every PC shows it from its own copy of the arena, or doesn't: the setting `scenes`.
## Works for any boss: its size is measured, and the camera keeps all of it in the picture (FilmBody, FilmFrame).
## "film" in its data may say {"near": 1.0 (less is closer), "text": what the name card says}.

const GATHER := 8.6          ## how far from the boss the party lines up
const LEAD := 2.0            ## full entrance: looking at the empty arena
const ARRIVAL := 3.6         ## game seconds from calling a boss until it fights
const LANDS := 1.65          ## and until it stands on the floor
const FULL := [1.3, 2.2, 2.2, 2.8]     ## the defeat: last hit, winding down, the key, the party
const SHORT := [1.0, 2.2]
const SLOW := 0.22           ## how slow the last hit is
const HOLD := 0.6            ## people hammer their buttons when a fight ends
const MOODS := {
	"first": "The first time is the sweetest.",
	"close": "That was close. Very close.",
	"clean": "And nobody fell. Not even once.",
	"golden": "Even the golden toy is out of breath.",
	"again": "Another one wound down."}
const INSIDE := 13.0         ## the camera stays between the lamps around the arena
const SPREAD := 0.2          ## of its height: floor that is always seen around the boss
const ROOM := 3.6            ## metres the fallen boss may reach toward the winners, who stand at 5.2

var mission: Mission
var world: Node
## Host: what comes after the defeat. The story may put a scene of its own before the results.
var finish := func() -> void: world.host_finish(true)

var _film: Cinema
var _shown := -1              ## number of the last film this PC heard of
var _slow := 1.0              ## what this PC's clock is multiplied with right now
var _boss: Enemy
var _key: Node3D
var _tall := 5.6              ## of the boss, in metres
var _near := 1.0
var _ahead := Vector3.ZERO   ## from the fallen boss to the winners
var _fell_at := Vector3.ZERO
var _watched := Vector3.ZERO  ## smoothed, so a tumbling key doesn't make anybody seasick

# Host only.
var _count := 0
var _called := false          ## the boss of this entrance is there

static func blank() -> Dictionary: return {}

# --- Host ------------------------------------------------------------------------------------

## Nobody hurts anybody now.
func holding() -> bool: return mission != null and not mission.state.film.is_empty()

## The party stands in the arena.
func host_entrance() -> void:
	var full := _is_new("in")
	var lead := LEAD if full else 1.0
	_called = false
	if full:
		_host_show("entrance", full, lead + ARRIVAL)
	mission._in(lead, func():
		if not _called:
			_host_call(full))

func _host_call(told: bool) -> void:
	_called = true
	if not told:
		_host_show("entrance", false, ARRIVAL)
	mission._call_boss()

## The boss is beaten. Ends the mission when everybody has seen enough.
func host_defeat(mood: String) -> void:
	var full := _is_new("out")
	var long: Array = FULL if full else SHORT
	var left: float = long.reduce(func(a, b): return a + b)
	if Cinema.wanted() == "off":
		left = 6.0
	_host_show("defeat", full, left, mood)

## Full once per boss, if the host wants to see films at all.
func _is_new(which: String) -> bool:
	return Cinema.wanted() == "full" and Profile.saw_scene("%s_%s" % [which, world.realm.plan.world.boss])

func _host_show(kind: String, full: bool, left: float, mood := "") -> void:
	_count += 1
	mission.state.film = {"n": _count, "kind": kind, "full": full, "left": left, "over": false, "mood": mood}
	mission._send()

func host_tick(delta: float) -> void:
	if not holding():
		return
	var film: Dictionary = mission.state.film
	# An entrance keeps the boss's time, a defeat real time: it slows the game down itself.
	film.left -= delta if film.kind == "entrance" else delta / _slow
	if film.kind == "defeat":
		if film.left <= 0.0:
			_host_finish()
		return
	var boss: Enemy = world.enemies.get(int(mission.state.boss))
	if _called and (boss == null or boss.is_dead() or not boss.get("_safe")):
		mission.state.film = {}
		mission._send()

## Everybody stays safe until the results.
func _host_finish() -> void:
	mission.state.film.left = INF
	mission.state.film.over = true
	finish.call()

## The party has seen enough, see SkipVote. The boss still needs its feet on the ground.
func host_skip() -> void:
	if not Net.is_host() or not holding() or mission.state.film.over:
		return
	if mission.state.film.kind == "defeat":
		_host_finish()
		return
	if not _called:
		_host_call(true)
	var boss: Enemy = world.enemies.get(int(mission.state.boss))
	if boss:
		var end := maxf(boss._clock, LANDS) + 0.5
		for step in boss._plan:
			step[0] = minf(step[0], end)
	mission.state.film.over = true
	mission._send()

## How the run went, for the last line.
func host_mood(downs: float) -> String:
	if int(Profile.account.medals.get(world.realm.plan.world.boss, 0)) == 0 and int(Profile.account.beaten.get(Net.mission.world, 0)) == 0:
		return "first"
	if world.sheets.values().all(func(s): return s.down or s.hp < s.stats.max_hp * 0.25):
		return "close"
	if downs == 0.0 and int(Net.mission.difficulty) > 0:
		return "clean"
	return "golden" if Net.players.values().any(func(p): return p.loadout.get("golden", false)) else "again"

# --- Everyone --------------------------------------------------------------------------------

## `state` has changed. Somebody who comes back in the middle joins in for what is left.
func show_state() -> void:
	var film: Dictionary = mission.state.get("film", {})
	if film.is_empty() or film.over:
		close()
		return
	if int(film.n) == _shown:
		return
	_shown = int(film.n)
	if film.kind == "entrance":
		_gather(Cinema.wanted() == "off")
	if Cinema.wanted() == "off" or film.left < 1.2 or not world.local_player():
		return
	_play(film)

func _play(film: Dictionary) -> void:
	_let_go()
	_boss = world.enemies.get(int(mission.state.boss))
	var shots := _entrance(film) if film.kind == "entrance" else _defeat(film)
	if shots.is_empty():
		return
	_control(false)
	for shot: Dictionary in shots:
		shot.inside = [mission.plan.boss_spot, INSIDE]
	_film = Cinema.play(world, shots)
	_film.hold = HOLD
	_film.vote = mission.vote
	_film.to_results = film.kind == "defeat"
	_film.done.connect(func(_skipped):
		BossLook.ceiling = INF
		_let_go()
		_show_toys(true)
		_control(true))

## Back to the game, or on to the results.
func close() -> void:
	if is_instance_valid(_film):
		_film.finish(false)
	_film = null

func is_playing() -> bool: return is_instance_valid(_film) and not _film._ending

func _control(on: bool) -> void:
	var me: Player = world.local_player()
	if me:
		me.controls_enabled = on and not world.over and not world.hud.pause_menu.visible

func _exit_tree() -> void:
	BossLook.ceiling = INF
	_let_go()

# --- Slow motion -------------------------------------------------------------------------------

func _slow_down(to: float) -> void:
	Engine.time_scale *= to / _slow
	_slow = to

func _let_go() -> void: _slow_down(1.0)


# --- Where everybody stands ----------------------------------------------------------------------

static func _flat(way: Vector3, otherwise: Vector3) -> Vector3:
	way.y = 0.0
	return way.normalized() if way.length() > 0.5 else otherwise

static func _screen_way() -> Vector3: return LevelPlan.toward(GameCamera.YAW)

## From the boss's spot toward the gate everybody came through.
func _gate_way() -> Vector3:
	var arena: Dictionary = mission.plan.islands[mission.plan.arena]
	return _flat(arena.arrivals[0] - mission.plan.boss_spot, _screen_way())

## Your own toy joins the row in front of the boss; friends do the same on their PCs. Without a film
## it only makes room.
func _gather(only_if_close: bool) -> void:
	var me: Player = world.local_player()
	var spot: Vector3 = mission.plan.boss_spot * Vector3(1, 0, 1)
	if me and not (only_if_close and me.global_position.distance_to(spot) > 5.5):
		_stand(spot + _gate_way() * GATHER, -_gate_way())

## A gentle arc around `middle`, everybody looking along `ahead`.
func _stand(middle: Vector3, ahead: Vector3) -> void:
	var me: Player = world.local_player()
	var slots: Array = Net.players.values().map(func(p): return int(p.slot))
	slots.sort()
	var place: float = slots.find(me.slot) - (slots.size() - 1) / 2.0
	var side := ahead.cross(Vector3.UP)
	me.global_position = middle + side * place * 1.55 + ahead * absf(place) * 0.35 + Vector3.UP * 0.1
	me.velocity = Vector3.ZERO
	me.visual.rotation.y = atan2(ahead.x, ahead.z)

# --- The entrance ----------------------------------------------------------------------------------

func _entrance(film: Dictionary) -> Array:
	var info: Dictionary = GameData.enemies()[world.realm.plan.world.boss]
	var own: Dictionary = info.get("film", {})
	_tall = 5.6
	_near = own.get("near", 1.0)
	_boss = null
	var pace := Engine.time_scale
	var at: Vector3 = mission.plan.boss_spot * Vector3(1, 0, 1)
	var gate := _gate_way()
	var front := _screen_way()
	var middle := at + Vector3.UP * _tall * 0.5
	# Toward the side where nobody stands in the picture.
	var free := -1.0 if front.rotated(Vector3.UP, 0.6).dot(gate) > front.rotated(Vector3.UP, -0.6).dot(gate) else 1.0
	var wide := front.rotated(Vector3.UP, 0.6 * free)
	var lands := {"from": [at + wide * 10.5 + Vector3.UP * 0.9, at + Vector3.UP * _tall * 0.62, 46.0],
		"to": [at + wide * 9.6 + Vector3.UP * 1.0, at + Vector3.UP * _tall * 0.55, 44.0], "time": LANDS / pace, "ease": false, "do": _show_toys.bind(false), "keep": _all_of_it(true)}
	var hero := {"follow": _watch_hero.bind(at, front, free), "time": 6.0, "do": _show_toys.bind(false), "keep": _all_of_it(true), "side": -1.0, "card": [info.name, own.get("text", info.get("text", ""))]}
	if film.left < ARRIVAL - 1.0:
		return [hero]
	if not film.full or film.left < ARRIVAL + 0.5:
		return [lands, hero]
	var side := gate.cross(Vector3.UP)
	return [{"from": [at + gate * (GATHER + 6.2) + side * 1.6 + Vector3.UP * 3.0, middle, 40.0],
		"to": [at + gate * (GATHER + 4.4) + side * 1.0 + Vector3.UP * 2.3, middle + Vector3.UP * 0.4, 38.0], "time": LEAD / pace}, lands, hero]

## The boss on the right, its name on the left. By now it is there, so its real size counts.
func _watch_hero(k: float, at: Vector3, front: Vector3, free: float) -> Array:
	if _boss == null:
		_boss = world.enemies.get(int(mission.state.boss))
		if _boss:
			_tall = _measure(_boss)
	var from := front.rotated(Vector3.UP, lerpf(0.45, 0.1, k) * free)
	var away := _tall * lerpf(2.0, 1.8, k) * _near
	var look := at + Vector3.UP * _tall * 0.52 + from.cross(Vector3.UP) * away * 0.3
	return [look + from * away - Vector3.UP * _tall * 0.16, look, 38.0]

## How high it reaches.
func _measure(boss: Enemy) -> float: return clampf(FilmBody.new([boss]).top(), 3.5, 9.0)

## What the camera keeps in the picture. The boss may still be on its way when the film starts.
## `high`: how far up its arms fly while it falls apart; the camera makes room for them beforehand.
func _all_of_it(arrives := false, high := 1.0) -> FilmBody:
	var body := FilmBody.new(func(): return [_boss if _boss else world.enemies.get(int(mission.state.boss))])
	body.arrives = arrives
	body.spread = SPREAD      # more would leave a small boss on a big empty floor
	body.stretch = 1.06 if arrives else high
	return body

func _loser_and_key() -> FilmBody:
	var body := FilmBody.new(func(): return [_boss, _key] if is_instance_valid(_key) and _key.is_inside_tree() else [_boss])
	body.lid = _tall * 1.2
	body.stretch = 0.72      # whoever lived inside may still pop up
	return body

func _everybody() -> Array: return world.players.values() + [_boss]

# --- The defeat ------------------------------------------------------------------------------------

func _defeat(film: Dictionary) -> Array:
	var home: Vector3 = mission.plan.boss_spot * Vector3(1, 0, 1)
	if not is_instance_valid(_boss):      # we have only just come back
		_stand(home + _screen_way() * 5.2, _screen_way())
		return [_party(home + _screen_way() * 5.2, _screen_way(), film.mood)]
	_boss._dead_for = 60.0      # stays where it fell
	var own: Dictionary = _boss.data.get("film", {})
	_tall = _measure(_boss)
	var near: float = own.get("near", 1.0)
	var at := _boss.global_position * Vector3(1, 0, 1)
	var face := _flat(_boss.visual.global_basis.z, _screen_way())
	# Rather from the middle of the arena than from among the lamps at its rim.
	var free := 1.0 if face.rotated(Vector3.UP, 0.5).dot(home - at) >= face.rotated(Vector3.UP, -0.5).dot(home - at) else -1.0
	_key = _boss.visual.key
	BossLook.ceiling = _tall * 1.05
	_watched = at + Vector3.UP * _tall * 0.6
	var last_hit := {"to": [at + (face + _screen_way() * 0.4).normalized() * _tall * 2.1 + Vector3.UP * _tall * 0.95, at + Vector3.UP * _tall * 0.5, 36.0],
		"time": (FULL if film.full else SHORT)[0], "do": _last_hit, "keep": _all_of_it()}
	var words := _last_words()
	if not film.full:
		return [last_hit, {"to": [at + face.rotated(Vector3.UP, 0.35 * free) * _tall * 2.0 + Vector3.UP * _tall * 0.6, at + Vector3.UP * _tall * 0.4, 36.0], "time": 8.0, "ease": false, "do": _let_go, "keep": _all_of_it()}]
	var close := [at + face.rotated(Vector3.UP, 0.55 * free) * _tall * 1.65 * near + Vector3.UP * _tall * 0.4, at + Vector3.UP * _tall * 0.45, 38.0]
	var closer := [at + face.rotated(Vector3.UP, 0.15 * free) * _tall * 1.5 * near + Vector3.UP * _tall * 0.5, at + Vector3.UP * _tall * 0.36, 36.0]
	var out := _flat(home - at, _screen_way()) if at.distance_to(home) > 3.0 else _screen_way()
	var group := at + out * 5.2
	_ahead = out
	_fell_at = at
	var party := _party(group, out, film.mood)
	if film.left < FULL[3] + 0.5:
		_stand(group, out)
		return [party]
	return [last_hit, {"from": close, "to": closer, "time": FULL[1], "say": words, "keep": _all_of_it(false, 1.08), "do": func():
			_let_go()
			_stand(group, out)
			_show_toys(false)},
		{"follow": _watch_key.bind(at, face.rotated(Vector3.UP, 0.8 * free)), "time": FULL[2], "do": _let_key_fall, "keep": _loser_and_key()}, party]

## A long boss that toppled forward would lie in front of the winners. The picture has just changed, so nobody
## sees it being moved back.
func _make_room() -> void:
	if _ahead == Vector3.ZERO or not is_instance_valid(_boss):
		return
	var reach := 0.0
	for bones: Skeleton3D in _boss.visual.find_children("*", "Skeleton3D", true, false):
		for i in bones.get_bone_count():
			reach = maxf(reach, (bones.global_transform * bones.get_bone_global_pose(i).origin - _fell_at).dot(_ahead) + 0.8)
	for mesh: MeshInstance3D in _boss.visual.find_children("*", "MeshInstance3D", true, false):
		if mesh.is_visible_in_tree() and mesh.mesh and mesh.skin == null:
			reach = maxf(reach, (mesh.global_transform * mesh.get_aabb().get_center() - _fell_at).dot(_ahead) + 0.5)
	if reach > ROOM:
		_boss.visual.global_position -= _ahead * (reach - ROOM)

## Nothing lies in the air. The picture has just changed, so nobody sees it come down.
func _settle() -> void:
	if is_instance_valid(_boss):
		_boss.visual.global_position.y -= BossLook.gap(_boss.visual, _fell_at.y if _ahead != Vector3.ZERO else 0.0)

## Hats, bows and blades that came down among the winners or before the camera are out of the picture.
func _clear_stage() -> void:
	if _ahead == Vector3.ZERO:
		return
	var group := _fell_at + _ahead * 5.2
	for piece: Node3D in get_tree().get_nodes_in_group("boss_piece"):
		var off := (piece.global_position - group) * Vector3(1, 0, 1)
		if off.dot(_ahead) > -2.2 and absf(off.dot(_ahead.cross(Vector3.UP))) < 9.0:
			piece.visible = false

## Everybody together, with what is left of the boss behind them.
func _party(group: Vector3, out: Vector3, mood: String) -> Dictionary:
	var away := 5.6 + 0.6 * Net.players.size()
	return {"from": [group + out * (away + 1.2) + Vector3.UP * 1.5, group + Vector3.UP * 0.95, 40.0], "to": [group + out * away + Vector3.UP * 1.4, group + Vector3.UP * 0.95, 40.0],
		"time": 9.0, "ease": false, "card": ["You did it!", MOODS.get(mood, MOODS.again)], "do": _cheer, "keep": FilmBody.new(_everybody)}

func _last_words() -> Array:
	var lines: Array = mission.plan.world.get("last_words", [])
	return [_boss.data.name, lines[int(Net.mission.seed) % lines.size()]] if lines else []

func _last_hit() -> void:
	_slow_down(SLOW)
	if is_instance_valid(_film):
		_film.shake(0.35)

## Most bosses throw their key away as they fall apart. Those that don't still lose it here.
func _let_key_fall() -> void:
	_settle()
	await get_tree().create_timer(0.55).timeout
	if is_instance_valid(_boss) and is_instance_valid(_key) and _boss.is_ancestor_of(_key):
		var at := _boss.global_position * Vector3(1, 0, 1)
		BossLook.fling(_key, world, at + _flat(_boss.visual.global_basis.z, _screen_way()).rotated(Vector3.UP, 0.9) * 4.2 + Vector3.UP * 0.8, minf(_tall * 0.5 + 1.2, 4.0), 1.2)      # any higher and only sky is in the picture

## The key and what it fell from, always seen from the same side.
func _watch_key(k: float, at: Vector3, from: Vector3) -> Array:
	if is_instance_valid(_key) and _key.is_inside_tree():
		_watched = _key.global_position if k < 0.05 else _watched.lerp(_key.global_position, 1.0 - exp(-5.0 * get_process_delta_time() / Engine.time_scale))
	var look := (at + Vector3.UP * _tall * 0.3).lerp(_watched, 0.5)
	return [look + from * _tall * 1.3 + Vector3.UP * 0.5, look, 42.0]

## Close-ups are about the boss; nobody's hat should be in front of the camera.
func _show_toys(on: bool) -> void:
	for player: Player in world.players.values():
		player.visible = on
	if is_instance_valid(mission.helper):
		mission.helper.visible = on

func _cheer() -> void:
	_show_toys(true)
	_settle()
	_make_room()
	_clear_stage()
	for player: Player in world.players.values():
		if player.state != Player.State.DOWN:
			player.visual.once("Cheer", 1.5 + 0.12 * player.slot)
			player.visual.feel("joy", 6.0)
