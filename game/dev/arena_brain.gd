extends RefCounted
## Development only: hands for somebody who thinks slowly. Asked at every physics step, it moves and presses
## for one toy: it reads the warnings on the floor and what flies about, looks about a second ahead along a
## few ways to walk or roll, and takes the one that hurts least and keeps it near what it wants to hit.
## It knows only what is on the screen, and that a person's delay late: a warning is understood 0.2 to
## 0.35 seconds after it appears, and the moment of the blow is judged a little wrong. No plans of foes, no luck.
## Its numbers were found by a search (stratarena, branch pocket-realms); the best are in arena_champion.json.

## What the numbers mean, with the values it starts from. Metres and seconds.
const USUAL := {
	"stand": 1.4,        ## how close to stand to what it hits, beyond that one's body
	"shy": 0.0,          ## stands this much farther off while it can't roll
	"margin": 0.35,      ## keeps this far from the edge of a warning
	"lead": 0.16,        ## rolls this long before a blow it can't walk away from
	"safe": 0.24,        ## how long it trusts a roll to protect it
	"wait": 0.25,        ## how bad a blow is that a later roll can still answer (0 none, 1 as bad as a hit)
	"roll": 0.12,        ## what a roll costs
	"pull": 0.10,        ## what every metre away from the wanted place costs
	"crowd": 0.10,       ## what every other foe close by costs
	"crowd_far": 2.6,    ## how close that is
	"leave": 0.45,       ## without a roll, it strikes only if a blow is at least this far off
	"stop": 0.6,         ## how much it trusts its own blow to spoil a small foe's
	"near": 1.0,         ## which foe first: per metre
	"weak": 2.0,         ## ... little health left
	"far_kind": 2.0,     ## ... those that shoot
	"big": 0.0,          ## ... the big ones later
	"dizzy": 3.0,        ## ... the dizzy ones
	"helpers": 3.0,      ## ... helpers before the boss
	"heal": 0.45,        ## opens an Oil Can below this share of its health
	"whirl": 2.0,        ## foes close by before it whirls
	"leap": 2.0,         ## foes at the landing before it leaps
	"leap_out": 0.6,     ## above a half: leaps out of danger when it can't roll
	"ult_hp": 0.5,       ## ultimate below this share of its health ...
	"ult_many": 4.0,     ## ... or with so many foes close by
	"dash": 0.2,         ## above a half: rolls toward a foe that is far away
	"lane": 0.35,        ## a strip stays dangerous this long after it is full
	"stream": 0.0,       ## metres it backs away from a foe that pours out bolts, volley after volley; above 0 it also
	                     ## expects the next volley once it has understood the first, and what followed a warning
	                     ## before (a wave after the big circle), as somebody who has seen it once does
	"wind": 0.0,         ## above a half: winds the weapon up while nobody is near
}
const REACT := 0.27               ## seconds until a warning is understood; from 0.07 less to 0.08 more
const SLIP := 0.05                ## how wrong it judges the moment of a blow, unless `slip` says something else
const EVERY := 0.07               ## seconds between two decisions
const PRESS := 0.10               ## seconds between two presses of anything
const AHEAD := 1.1                ## seconds it looks ahead
const STEP := 0.07
const WAYS := 12

var p := USUAL.duplicate()
var react := REACT                ## 0: sees everything at once and judges it right (to know what the delay costs)
var slip := SLIP
var misses := 0.0                 ## share of the warnings it never notices
var every := EVERY                ## seconds between two decisions
var rush := 1.0                   ## how much faster the game's clock runs than a person's (Turbo): hands stay as slow as they are
var nerve := 1.0                  ## below 1 bold, above 1 careful: how bad a hit is
var hits_foes := true             ## false: only stays alive
var saves := false                ## true: leaves belt and ultimate to whoever thinks
var rng := RandomNumberGenerator.new()
var show := false                 ## true: `seen_ways` keeps every way it thought about: [its places, how bad, rolled, chosen]
var seen_ways := []
var presses := {}                 ## what was pressed how often
var _world: Node
var _me: Player
var _foe: Enemy
var _due := {}
var _slip := {}
var _was := {}                    ## thing -> [place, when, speed]
var _lanes := {}                  ## strips that are full: [mark's inverse, length, width, when it is full]
var _habits := {}                 ## warning of a foe -> what came after it last time: [[what, seconds later, speed, reach]]
var _blown := {}                  ## its warnings of the last moments: id -> [name of the warning, place, when it is full]
var _retreat := [Vector2.INF, -9.0]      ## bolts are about to come from here, until then
var _pours := 0                   ## volleys in a row from one place, the place, when the last one came, when it was understood
var _pours_from := Vector2.INF
var _pours_at := -9.0
var _pours_known := 0.0
var _clock := 0.0
var _next := 0.0
var _press_at := 0.0
var _look_at := 0.0
var _way := Vector2.ZERO
var _down_at := {}                ## action -> when to let go
var _stuck := 0.0
var _last := Vector2.ZERO
var _sidestep := Vector2.ZERO
var _sidestep_until := 0.0
var _oil_till := 0.0

func _init(numbers := {}) -> void:
	for key in numbers:
		if p.has(key): p[key] = float(numbers[key])

static func champion() -> Dictionary:
	var file := "res://dev/arena_champion.json"
	return JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else {}

func begin(world: Node, me: Player) -> void:
	_world = world
	_me = me
	_foe = null
	_due.clear(); _slip.clear(); _was.clear(); _lanes.clear()
	_next = 0.0

## For looking into what went wrong: what it knew when something hurt it.
func say() -> String:
	var at := flat(_me.global_position)
	var known := []
	for d: Array in _dangers(at):
		var on: bool = d[2].call(at) if d[0] == "at" else d[1].call(at, 0.0)
		if on: known.append("%s %.2f" % [d[0], d[1] if d[0] == "at" else 0.0])
	var unknown := 0
	for node in _world.get_tree().get_nodes_in_group("foe_things"):
		if _due.get(node.get_instance_id(), 0.0) > _clock: unknown += 1
	return "roll in %.2f busy %.2f way %s known %s unknown %d foes %d hp %d" % [_me.dodge_cooldown, _me._attack_time, _way.snapped(Vector2(0.1, 0.1)), known, unknown, _world.living_enemies(), _me.hp]

func stop() -> void:
	_steer(Vector2.ZERO)
	for action in _down_at.keys(): Autopilot.hold(action, false)
	_down_at.clear()

static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)

## Once per physics step of a fight.
func tick(delta: float) -> void:
	_clock += delta
	for action in _down_at.keys():
		if _clock >= _down_at[action]:
			Autopilot.hold(action, false)
			_down_at.erase(action)
	if _me.is_down():
		_steer(Vector2.ZERO)
		if not saves and Profile.count("spare_key") > 0: _press("belt_4")
		return
	if _clock < _next:
		return
	_next = _clock + every * rush
	_decide()

# --- What it sees ----------------------------------------------------------------------------

func _knows(node: Object) -> bool:
	if react <= 0.0: return true
	var id := node.get_instance_id()
	if not _due.has(id):
		_due[id] = _clock + (react + clampf(rng.randfn(0.0, 0.04), -0.07, 0.08)) * rush if rng.randf() >= misses else INF
		_slip[id] = rng.randfn(0.0, slip * rush)
	return _clock >= _due[id]

## A volley that follows another from the same place within a second is no surprise any more.
func _watch(node: Node3D, what: String, speed: float, reach: float) -> void:
	var id := node.get_instance_id()
	if p.stream <= 0.0 or react <= 0.0 or _due.has(id): return
	var from := flat(node.global_position)
	if _learn(from, what, speed, reach):
		_due[id] = _clock + 0.05
		_slip[id] = rng.randfn(0.0, SLIP * rush)
	if what != "bolts": return
	if _pours_from.distance_to(from) < 2.0 and _clock - _pours_at < 1.0:
		_pours = _pours + 1 if _clock - _pours_at > 0.05 else _pours
		if _clock >= _pours_known and not _due.has(id):
			_due[id] = _clock + 0.1
			_slip[id] = rng.randfn(0.0, SLIP * rush)
	else:
		_pours = 1
		_pours_known = _clock + react * rush
	_pours_from = from
	_pours_at = _clock

## Remembers what came out of a warning. True if that was to be expected.
func _learn(from: Vector2, what: String, speed: float, reach: float) -> bool:
	for id in _blown.keys():
		var one: Array = _blown[id]
		var later: float = _clock - one[2]
		if later > 2.5: _blown.erase(id)
		elif later > -0.1 and one[1].distance_to(from) < 2.0:
			var seen: Array = _habits.get_or_add(one[0], [])
			for old: Array in seen:
				if old[0] == what and (what == "bolts" or absf(old[1] - later) < 0.3): return true
			seen.append([what, maxf(later, 0.0), speed, reach])
	return false

## What will come after this warning, if it is like last time.
func _expect(mark: FoeMark, left: float, out: Array) -> void:
	var foe: Enemy = _world.enemies.get(int(mark.get_meta("owner", -1)))
	if foe == null or _small(foe): return
	var middle := flat(mark.global_position)
	var what := "%s %s %.1f" % [foe.kind, mark._shape, mark._a]
	_blown[mark.get_instance_id()] = [what, middle, _clock + left]
	for old: Array in _habits.get(what, []):
		if old[0] == "bolts":
			_retreat = [middle, _clock + left + 0.8]
			continue
		var from: float = left + old[1]
		var v: float = old[2]
		var reach: float = old[3]
		out.append(["while", func(q: Vector2, t: float) -> bool:
			var r := 1.0 + v * (t - from)
			return t > from and r < reach and absf(q.distance_to(middle) - r) < 0.5 + v * STEP * 0.5, 0.8])

func _off(node: Object) -> float: return _slip.get(node.get_instance_id(), 0.0) if react > 0.0 else 0.0

## Speed of something, from two looks at it.
func _speed(node: Node3D) -> Vector2:
	var id := node.get_instance_id()
	var at := flat(node.global_position)
	var was: Array = _was.get(id, [at, _clock, Vector2.ZERO])
	if _clock - was[1] > 0.04:
		was = [at, _clock, (at - was[0]) / (_clock - was[1])]
	_was[id] = was
	return was[2]

## Everything that can hurt, as small lists the look ahead can check quickly:
##   ["at", time, Callable(place) -> bool, weight]            a blow at one moment
##   ["while", Callable(place, time) -> bool, weight]         something that lasts or moves
func _dangers(at: Vector2) -> Array:
	var out := []
	for key in _lanes.keys():
		var lane: Array = _lanes[key]
		var full: float = lane[3] - _clock
		if full + p.lane <= 0.0: _lanes.erase(key)
		elif p.lane > 0.05: out.append(["while", func(q: Vector2, t: float) -> bool: return t > full + 0.05 and t < full + p.lane and _in_shape("lane", lane[0], lane[1], lane[2], q), 0.7])
	for node in _world.get_tree().get_nodes_in_group("foe_things"):
		if node is FoeMark:
			_painted(node, node, at, out)
		elif node is FoeMarble:
			if is_instance_valid(node._mark): _painted(node._mark, node, at, out)
		elif node is FutureBlock:
			if node._landed or not _knows(node): continue
			var y: float = node.global_position.y
			out.append(["at", maxf(node._wait - node._age + _off(node), 0.02), func(q: Vector2) -> bool: return node.covers(Vector3(q.x, y, q.y)), 1.0])
		elif node is FoeWave:
			_watch(node, "wave", node._speed, node._reach)
			if not _knows(node): continue
			var middle := flat(node.global_position)
			var r: float = node._radius
			var v: float = node._speed
			var reach: float = node._reach
			var rises: float = FoeWave.HOLD - node._held      # it stands still at first
			out.append(["while", func(q: Vector2, t: float) -> bool:
				var at_now := r + v * maxf(t - rises, 0.0)
				return t >= rises and at_now < reach and absf(q.distance_to(middle) - at_now) < 0.5 + v * STEP * 0.5, 0.8])
		elif node is FoeVolley:
			_watch(node, "bolts", node._speed, 0.0)
			if flat(node.global_position).distance_to(at) > 1.6 + node._speed * (node._age + AHEAD) + 9.0 or not _knows(node): continue
			_bolts(node, at, out)
		elif node is FutureSweep:
			if not _knows(node): continue
			var middle := flat(node.global_position)
			var warn: float = node._warn - node._age
			var turn: float = node._turn
			for arm: Node3D in node._beams.map(func(beam): return beam.get_parent()):
				var yaw: float = arm.global_rotation.y
				out.append(["while", func(q: Vector2, t: float) -> bool:
					if t < warn: return false
					var to := q - middle
					var angle := yaw + turn * (t - maxf(warn, 0.0))
					var ahead := Vector2(sin(angle), cos(angle))
					return to.dot(ahead) > 0.3 and absf(to.cross(ahead)) < 0.65 + p.margin * 0.6, 1.0])
		elif node is DesertGlare:
			if not _knows(node): continue
			var middle := flat(node.global_position)
			out.append(["while", func(q: Vector2, _t: float) -> bool: return q.distance_to(middle) < DesertGlare.RADIUS + p.margin, 0.8])
		elif node is BossFlood:      # everywhere but in the holes
			if not _knows(node) or node._done: continue
			var middle := flat(node.global_position)
			var holes: Array = node._holes.map(func(hole): return middle + flat(hole))
			var hole: float = node._hole - p.margin
			var radius: float = node._radius
			out.append(["at", maxf(node._time - node._age + _off(node), 0.02), func(q: Vector2) -> bool:
				return q.distance_to(middle) < radius and holes.all(func(spot): return q.distance_to(spot) > hole), 1.0])
		elif node is Node3D:
			var painted := node.get_children().filter(func(child): return child is FoeMark and not child._done)
			for mark: FoeMark in painted: _painted(mark, node, at, out)
			if painted: continue
			if node.has_method("covers"):      # it can say itself where it hurts right now
				if _knows(node): out.append(["while", func(q: Vector2, _t: float) -> bool: return is_instance_valid(node) and node.covers(Vector3(q.x, 0.1, q.y)), 0.9])
				continue
			var v := _speed(node)      # something else that moves: keep out of its way
			if v.length() > 1.5 and v.length() < 40.0 and _knows(node):
				_moving(out, flat(node.global_position), v, 1.4)
	for shot: Shot in _world._shots.values():
		if shot.is_foes() and shot._lob <= 0.0 and shot.global_position.distance_to(_me.global_position) < 12.0 and _knows(shot):
			_moving(out, flat(shot.global_position), flat(shot._dir) * shot._speed, 0.8)
	for foe: Enemy in _world.enemies.values():
		if foe.is_dead(): continue
		var v := _speed(foe)
		if v.length() > 7.5 and v.length() < 40.0 and foe.state == Enemy.State.ATTACK:
			_moving(out, flat(foe.global_position), v, foe.body_radius + 0.8)
	return out

## One warning on the floor.
func _painted(mark: FoeMark, owner: Node, at: Vector2, out: Array) -> void:
	if mark._done or flat(mark.global_position).distance_to(at) > mark._a + 9.0 or not _knows(mark): return
	var inv := Transform3D(Basis(Vector3.UP, mark.global_rotation.y), mark.global_position * Vector3(1, 0, 1)).affine_inverse()
	var left := maxf(mark._time - mark._age + _off(mark), 0.02)
	var shape := mark._shape
	var a := mark._a
	var b := mark._b
	out.append(["at", left, func(q: Vector2) -> bool: return _in_shape(shape, inv, a, b, q), _weight(mark, left)])
	if p.stream > 0.0 and react > 0.0: _expect(mark, left, out)
	if shape == "lane" and owner == mark: _remember(mark, inv, a, b)

## A strip that is full: something may still run along it.
func _remember(mark: FoeMark, inv: Transform3D, a: float, b: float) -> void:
	_lanes[mark.get_instance_id()] = [inv, a, b, _clock + mark._time - mark._age + _off(mark)]

func _moving(out: Array, from: Vector2, v: Vector2, wide: float) -> void:
	out.append(["while", func(q: Vector2, t: float) -> bool: return q.distance_to(from + v * t) < wide, 0.9])

## Only the bolts that come close. Their flight is regular, so whoever watches knows where they will be.
func _bolts(node: FoeVolley, at: Vector2, out: Array) -> void:
	var middle := flat(node.global_position)
	var age := node._age
	var tracks := []
	for i in node._angles.size():
		if node._gone.has(i): continue
		var track := PackedVector2Array()
		var close := false
		for k in 5:
			node._age = age + AHEAD * k / 4.0
			var q := middle + flat(node._offset(i))
			track.append(q)
			close = close or q.distance_to(at) < 5.0
		if close: tracks.append(track)
	node._age = age
	var left := node._life - age
	for track: PackedVector2Array in tracks:
		out.append(["while", func(q: Vector2, t: float) -> bool:
			if t > left: return false
			var k := t / AHEAD * 4.0
			var n := mini(int(k), 3)
			return q.distance_squared_to(track[n].lerp(track[n + 1], k - n)) < 0.74, 0.6])

func _in_shape(shape: String, inv: Transform3D, a: float, b: float, q: Vector2) -> bool:
	var l := inv * Vector3(q.x, 0, q.y)
	var m: float = p.margin
	match shape:
		"circle": return l.x * l.x + l.z * l.z < (a + m) * (a + m)
		"fan":
			var far := Vector2(l.x, l.z).length()
			return far < a + m and (far < 0.7 + m or absf(atan2(l.x, l.z)) < deg_to_rad(b) / 2.0 + 0.1 + m / maxf(far, 0.7) * 0.7)
		"lane": return l.z > -0.2 - m and l.z < a + 0.1 + m and absf(l.x) < b / 2.0 + 0.1 + m
	return false

## A small foe drops what it is doing when it is hit, so its warning counts less if a blow gets there first.
func _weight(mark: FoeMark, left: float) -> float:
	var foe: Enemy = _world.enemies.get(int(mark.get_meta("owner", -1)))
	if foe == null or not hits_foes or not _small(foe) or left < 0.2 / _me.haste() + _me._attack_time + 0.05: return 1.0
	return 1.0 - p.stop if _in_reach(foe) else 1.0

static func _small(foe: Enemy) -> bool: return float(foe.data.knockback) > 0.6

func _range() -> float:
	var move: Dictionary = _me.moves[0]
	return 9.0 if _shoots() else float(move.range) * (1.0 + _me.stats.range)

func _shoots() -> bool: return _me.moves[0].has("bolt") or Charge.is_bow(_me.weapon)

func _in_reach(foe: Enemy) -> bool:
	return flat(foe.global_position).distance_to(flat(_me.global_position)) < _range() + foe.body_radius - 0.25

# --- What it decides ----------------------------------------------------------------------------

func _choose(foes: Array, at: Vector2) -> void:
	if not is_instance_valid(_foe) or _foe.is_dead(): _foe = null
	if _foe and _clock < _look_at: return
	_look_at = _clock + 0.3
	var best := INF
	var before := _foe
	var kinds: Dictionary = _world.realm.plan.world.kinds
	for foe: Enemy in foes:
		var s: float = p.near * flat(foe.global_position).distance_to(at) + p.weak * foe.hp / foe.max_hp
		if foe.kind == kinds.get("d") or foe.kind == kinds.get("t"): s -= p.far_kind
		if foe.kind == _world.realm.plan.world.boss: s += p.helpers
		elif not _small(foe): s += p.big
		if foe.state == Enemy.State.STAGGER: s -= p.dizzy
		if foe == before: s -= 1.2
		if foe.get("_safe") == true: s += 3.0      # a bubble around it: nothing gets through
		if s < best:
			best = s
			_foe = foe

func _decide() -> void:
	var at := flat(_me.global_position)
	var foes: Array = _world.enemies.values().filter(func(foe): return not foe.is_dead())
	_choose(foes, at)
	var island: Dictionary = _world.realm.plan.islands[_world.mission.state.at]
	var middle := flat(island.center)
	var dangers := _dangers(at)
	var can_roll: float = _me.dodge_cooldown        # seconds
	var busy: float = _me._attack_time
	var ready := can_roll <= 0.0 and _me.is_on_floor() and _me._leap_time <= 0.0
	# Where it wants to be.
	var target := middle
	var want := 0.0
	if _foe:
		target = flat(_foe.global_position)
		want = (6.5 if _shoots() else p.stand) + _foe.body_radius + (p.shy if can_roll > 0.15 else 0.0)
		if not hits_foes: want = 7.0
		if _pours > 1 and _clock - _pours_at < 1.0 and _clock >= _pours_known and _pours_from.distance_to(target) < 2.5: want += p.stream
		elif _clock < _retreat[1] and target.distance_to(_retreat[0]) < 2.5: want += p.stream
	var others: Array = foes.filter(func(foe): return foe != _foe and flat(foe.global_position).distance_to(at) < p.crowd_far + 4.0).map(func(foe): return flat(foe.global_position))
	var bodies := []       # nobody walks or rolls through these
	for foe: Enemy in foes:
		if foe.collision_layer != 0 and flat(foe.global_position).distance_to(at) < 6.0:
			bodies.append([flat(foe.global_position), 0.45 + maxf(foe.body_radius, 0.5)])
	var pace := _me.top_speed() * _me.charge.slow()
	var to_foe := target - at
	var ways := [Vector2.ZERO]
	for i in WAYS: ways.append(Vector2.from_angle(to_foe.angle() + i * TAU / WAYS))
	var best := INF
	var best_way := Vector2.ZERO
	var best_roll := false
	var best_hurt := 0.0
	var still := 0.0
	if show: seen_ways = []
	var rolls: bool = ready and (not dangers.is_empty() or p.dash > 0.5 and to_foe.length() > want + 4.0)
	for how in ([0, 1, 2, 3] if rolls else [0]):      # walk; roll and stand; roll and go on; roll and come back
		var rolled: bool = how > 0
		if how > 1 and dangers.is_empty(): continue
		for way: Vector2 in ways:
			if rolled and way == Vector2.ZERO: continue
			# Follow this way for a moment and see what happens.
			var q := at
			var cost: float = p.roll if rolled else 0.0
			var stop_at := want if way.dot(to_foe) > 0.0 else 0.0
			var spots := PackedVector2Array([at])
			var t := 0.0
			while t < AHEAD:
				var v := pace
				if rolled and t < Player.DODGE_TIME: v = Player.DODGE_SPEED
				elif not rolled and t < busy: v = pace * 0.25
				elif how == 1: v = 0.0
				elif how == 3: v = -pace
				var to := q + way * v * STEP
				var free := stop_at <= 0.0 or to.distance_to(target) >= stop_at or rolled and t < Player.DODGE_TIME
				if free and t < 0.45:
					for body: Array in bodies:
						if to.distance_squared_to(body[0]) < body[1] * body[1] and to.distance_squared_to(body[0]) < q.distance_squared_to(body[0]):
							free = false
							break
				if free: q = to
				t += STEP
				spots.append(q)
			if way != Vector2.ZERO:
				var deep := INF
				for k in [4, 9, spots.size() - 1]:
					deep = minf(deep, LevelPlan.depth(island, Vector3(spots[k].x - middle.x, 0, spots[k].y - middle.y)))
				if deep < 1.0: cost += (1.0 - maxf(deep, -1.0)) * 0.5
				if not LevelPlan.is_clear(island, Vector3(spots[6].x - middle.x, 0, spots[6].y - middle.y), 0.5): cost += 0.35
			var hurt := _hurt(dangers, spots, rolled, can_roll)
			cost += hurt * nerve
			var there := spots[7]
			var off := there.distance_to(target) - want
			cost += p.pull * (off if off > 0.0 else -off * (0.5 + p.shy * 0.2))
			for other: Vector2 in others:
				if there.distance_to(other) < p.crowd_far: cost += p.crowd * (1.0 - there.distance_to(other) / p.crowd_far)
			if way == Vector2.ZERO: still = hurt
			if way == _way and not rolled: cost -= 0.02
			if show: seen_ways.append([spots, cost, rolled])
			if cost < best:
				best = cost
				best_way = way
				best_roll = rolled
				best_hurt = hurt
	_way = best_way
	_unstick(at, best_way)
	if _clock < _sidestep_until and still < 0.3: _way = _sidestep
	if _foe: _me.aim_override = (_foe.global_position - _me.global_position) * Vector3(1, 0, 1)
	_steer(_way)
	if best_roll:
		_press("dodge", true)
		return
	_use_things(foes, at, still, ready)
	if _foe and hits_foes:
		_strike(dangers, at, ready, best_way != Vector2.ZERO and still - best_hurt > 0.3)

## How bad this way is: every blow on it counts, less if a roll can still answer it. A roll helps for a
## moment only, and the next one takes a while, so two blows in a row cost more than two far apart.
func _hurt(dangers: Array, spots: PackedVector2Array, rolled: bool, can_roll: float) -> float:
	var hits := []
	var sum := 0.0
	for d: Array in dangers:
		if d[0] == "at":
			var t: float = d[1]
			if t > AHEAD:      # later than it looks ahead: only worth leaving in time
				if d[2].call(spots[-1]): sum += 0.15 * d[-1] * p.wait
				continue
			if rolled and t > 0.02 and t < p.safe: continue
			var n := mini(int(t / STEP), spots.size() - 2)
			if d[2].call(spots[n].lerp(spots[n + 1], clampf(t / STEP - n, 0.0, 1.0))): hits.append([t, d[-1]])
		else:
			for n in range(1, spots.size()):
				var t := n * STEP
				if rolled and t < p.safe: continue
				if d[1].call(spots[n], t):
					hits.append([t, d[-1], d[1]])
					break
	var again := Player.DODGE_COOLDOWN * _me.dodge_part() if rolled else can_roll      # when it can roll next
	var safe_to := 0.0
	while not hits.is_empty():
		var first := 0
		for i in range(1, hits.size()):
			if hits[i][0] < hits[first][0]: first = i
		var hit: Array = hits.pop_at(first)
		if hit[0] < safe_to:      # rolled through; but what lasts may still be there afterwards
			if hit.size() > 2:
				for n in range(ceili(safe_to / STEP), spots.size()):
					if hit[2].call(spots[n], n * STEP):
						hits.append([maxf(n * STEP, safe_to), hit[1], hit[2]])
						break
			continue
		if again <= hit[0] - 0.05 and (rolled or hit[0] > p.lead):
			var from := maxf(again, hit[0] - p.lead)
			safe_to = from + p.safe
			again = from + Player.DODGE_COOLDOWN * _me.dodge_part()
			sum += hit[1] * p.wait
		else: sum += hit[1]
	return sum

func _strike(dangers: Array, at: Vector2, ready: bool, must_go: bool) -> void:
	var in_reach := _in_reach(_foe)
	var far := flat(_foe.global_position).distance_to(at) - _foe.body_radius
	if _down_at.has("attack"): return
	if Charge.is_bow(_me.weapon):
		if in_reach: _hold("attack", Charge.drawn(_me.haste()) + rng.randfn(0.09, 0.05))
		return
	if _foe.get("_safe") == true: return
	if p.wind > 0.5 and not _shoots() and far > 4.0 and far < 9.0 and dangers.is_empty():
		_hold("attack", _me.charge.ready_at() + 0.12)
		return
	if not in_reach or must_go or _me._attack_time > 0.07: return
	if not ready:      # it couldn't get away in the middle of a swing
		for d: Array in dangers:
			if d[0] == "at" and d[1] < p.leave and d[-1] > 0.7 and d[2].call(at): return
			if p.stream > 0.0 and d[0] == "while" and [0.07, 0.14, 0.21, 0.28, 0.35, 0.42].any(func(t: float) -> bool: return t < p.leave and d[1].call(at, t)): return
	_press("attack")

func _use_things(foes: Array, at: Vector2, still: float, ready: bool) -> void:
	var close := 0
	var boss_near := false
	for foe: Enemy in foes:
		if flat(foe.global_position).distance_to(at) - foe.body_radius < 3.0:
			close += 1
			if foe.kind == _world.realm.plan.world.boss and foe.get("_safe") != true: boss_near = true
	var part: float = _me.hp / _me.max_hp
	if not saves and part < p.heal and _clock >= _oil_till and _me.cans_left > 0 and _press("belt_1"):
		_oil_till = _clock + Healing.OIL_STEPS * Healing.OIL_STEP      # one at a time: the last one is still working
		return
	if not hits_foes: return
	if not saves and _me.ult >= 1.0 and close > 0 and (part < p.ult_hp or close >= p.ult_many) and _press("ultimate"): return
	for i in 2:
		if _me.ability_wait[i] > 0.0: continue
		var key := "ability_%d" % (i + 1)
		match _me.abilities[i]:
			"whirl", "bomb":
				if (close >= p.whirl or boss_near) and _press(key): return
			"leap":
				if p.leap_out > 0.5 and still > 0.8 and not ready:
					var out := _way if _way != Vector2.ZERO else (flat(_world.realm.plan.islands[_world.mission.state.at].center) - at).normalized()
					_me.aim_override = Vector3(out.x, 0, out.y) * 6.0
					if _press(key): return
				elif _foe and still < 0.2:
					var spot := flat(_foe.global_position)
					var there := foes.filter(func(foe): return flat(foe.global_position).distance_to(spot) < 3.0).size()
					if spot.distance_to(at) < 6.5 and there >= p.leap and _press(key): return
			"turret", "spring_wall", "oil_post": continue      # sim_player_check builds, it knows what still stands
			"music_box":
				if part < 0.7 and _press(key): return
			"bubble":
				if (still > 0.3 or close >= 2) and _press(key): return
			_:
				if close > 0 and _press(key): return
	if saves: return
	if boss_near and Profile.count("candy") > 0 and not (_me.buffs & Player.CANDY) and _press("belt_3"): return
	if Profile.count("firecracker") > 0 and _foe and (close >= 4 or boss_near): _press("belt_2")

func _unstick(at: Vector2, way: Vector2) -> void:
	_stuck = _stuck + EVERY if way != Vector2.ZERO and at.distance_to(_last) < 0.08 and _me._attack_time <= 0.0 else 0.0
	_last = at
	if _stuck > 0.45:
		_stuck = 0.0
		_sidestep = way.rotated(PI / 2 if rng.randf() < 0.5 else -PI / 2)
		_sidestep_until = _clock + 0.45

# --- Its hands ----------------------------------------------------------------------------------

func _steer(way: Vector2) -> void:
	var local := Vector3(way.x, 0, way.y).rotated(Vector3.UP, -GameCamera.YAW)
	Autopilot._steer(local.x, local.z)

func _press(action: String, urgent := false) -> bool:
	if _clock < _press_at and not urgent or _down_at.has(action): return false
	_press_at = _clock + PRESS * rush
	_hold(action, 0.05)
	return true

func _hold(action: String, seconds: float) -> void:
	presses[action] = presses.get(action, 0) + 1
	if action == "dodge" and _down_at.has("attack"):      # let go of the weapon first
		Autopilot.hold("attack", false)
		_down_at.erase("attack")
	Autopilot.hold(action, true)
	_down_at[action] = _clock + seconds
