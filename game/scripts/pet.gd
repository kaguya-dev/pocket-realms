class_name Pet
extends Node3D
## A small wind-up companion. It runs after its toy, fetches coins that would have flown to you anyway,
## and has feelings about what happens. Only looks: every PC leads each pet by itself, it touches nothing,
## stops nothing, and in a fight it keeps behind its toy, out of sight and out of the line of fire.

const BESIDE := Vector2(0.95, -1.0)   ## where it likes to be: to the side of its toy, and behind it
const NEAR := 0.55                    ## close enough to where it wants to be
const LOST := 9.0                     ## further than this it hops over instead of running
const COINS := 4                      ## it carries this many at once; the rest flies to you
const FETCH := 7.0                    ## and never goes further than this for one
const SEEN := 38.0                    ## from the camera; further away nobody can tell
const DOZE := 28.0                    ## seconds of standing still until it nods off

static var mine: Pet                  ## the pet of the toy played on this PC

var look: PetLook
var sitting := false                  ## on a stand in the lobby
var _toy: CharacterVisual
var _player: Player                   ## null in the lobby
var _side := 1.0
var _coins: Array[Pickup] = []
var _speed := Vector3.ZERO
var _spot := Vector3.INF              ## where it waits while its toy stands still
var _foe: Node3D
var _think := randf() * 0.25
var _air := 0.0                       ## no ground below: it jumps
var _ground := 0.0
var _still := 0.0
var _time := randf() * 9.0
var _mood := ""                       ## the emote of its toy, "down", "won", or ""
var _mood_time := 0.0
var _won := false
var _jump := 0.0                      ## seconds left of a little hop
var _turn := 0.0                      ## what is left of a turn around itself
var _bow := 0.0
var _tilt := 0.0

## The pet a loadout asks for, or null.
static func of(loadout: Dictionary) -> Pet:
	var kind: String = loadout.look.get("pet", "none")
	if not PetLook.KINDS.has(kind):
		return null
	var out := Pet.new()
	out.look = PetLook.new(kind)
	out.add_child(out.look)
	return out

## Runs after a player in a mission.
func follow(player: Player) -> void:
	_player = player
	_toy = player.visual
	_side = 1.0 if player.slot % 2 == 0 else -1.0
	top_level = true
	player.add_child(self)
	global_position = player.global_position + _home()
	_ground = player.global_position.y
	Net.mission_over.connect(func(victory: bool): _won = victory)
	if player.is_local:
		mine = self

## Sits beside a toy in the lobby.
func sit(toy: CharacterVisual, at: Vector3, on: Node3D) -> void:
	_toy = toy
	sitting = true
	position = at
	on.add_child(self)
	hop()

func _exit_tree() -> void:
	if mine == self:
		mine = null

func hop(turn := false) -> void:
	if _jump <= 0.0:
		_jump = 0.42
		look.squash(-0.5)
	if turn:
		_turn = TAU
	_still = 0.0

## Somebody pressed on it.
func tickle() -> void:
	hop(true)
	_still = 0.0

## Will it fetch this coin?
func claim(coin: Pickup, at: Vector3) -> bool:
	_coins = _coins.filter(func(c): return is_instance_valid(c))
	if _coins.size() >= COINS or _mood == "down" or not visible or at.distance_to(_player.global_position) > FETCH:
		return false
	_coins.append(coin)
	return true

func took_coin() -> void:
	look.squash(0.35)

func _process(delta: float) -> void:
	if not is_instance_valid(_toy):
		return
	var camera := get_viewport().get_camera_3d()
	if camera and not sitting and camera.global_position.distance_squared_to(global_position) > SEEN * SEEN and camera.projection == Camera3D.PROJECTION_PERSPECTIVE:
		global_position = _toy.global_position + _home()
		return
	while not _coins.is_empty() and not is_instance_valid(_coins[0]):
		_coins.pop_front()
	if not is_instance_valid(_foe):
		_foe = null
	_time += delta
	_think -= delta
	if _think <= 0.0:
		_think = 0.25
		_look_around()
	_feel(delta)
	if not sitting:
		_run(delta)
	_act(delta)
	look.animate(delta)

# --- What it notices ----------------------------------------------------------------------

func _look_around() -> void:
	_foe = null
	_coins = _coins.filter(func(c): return is_instance_valid(c))
	if sitting or Net.world == null:
		return
	var best := 8.5
	for enemy: Node3D in Net.world.enemies.values():
		var far := enemy.global_position.distance_to(_player.global_position)
		if far < best:
			best = far
			_foe = enemy
	_find_ground()

func _find_ground() -> void:
	var from := global_position + Vector3.UP * 1.4
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.2, 1))
	_air = 0.0 if hit else 1.0
	_ground = hit.position.y if hit else _toy.global_position.y

func _feel(delta: float) -> void:
	var now := ""
	if _toy.emote and not _toy.emote.ending():
		now = _toy.emote.id
	elif _player and _player.is_down():
		now = "down"
	elif _won:
		now = "won"
	if now != _mood:
		_mood = now
		_mood_time = 0.0
		if now != "":
			_still = 0.0
	_mood_time += delta
	_still = 0.0 if _speed.length() > 0.4 or _foe or not _coins.is_empty() else _still + delta

# --- Where it goes -------------------------------------------------------------------------

func _home() -> Vector3: return _toy.global_basis.orthonormalized() * Vector3(BESIDE.x * _side, 0, BESIDE.y)

func _goal() -> Vector3:
	var toy := _toy.global_position
	if _mood == "":
		if not _coins.is_empty():
			return _coins[0].global_position
		if _foe:        # its toy is the best wall there is
			var away := (toy - _foe.global_position) * Vector3(1, 0, 1)
			return toy + away.normalized() * 1.7 + away.normalized().rotated(Vector3.UP, PI / 2.0) * 0.5 * _side
	elif _mood == "won" or _mood == "dance":
		var a := _mood_time * 2.4 * _side
		return toy + Vector3(sin(a), 0, cos(a)) * 1.5
	elif _mood in ["cry", "sleep", "down"]:
		return toy + _toy.global_basis.orthonormalized() * Vector3(1.0 * _side, 0, 0.25)
	elif _mood == "angry":
		return toy + _toy.global_basis.orthonormalized() * Vector3(0.7 * _side, 0, -1.9)
	# A toy that only turns around doesn't send its pet running.
	var gap := _spot.distance_to(toy)
	if _spot == Vector3.INF or gap > 2.0 or gap < 0.75 or _toy.waddle > 0.5:
		_spot = toy + _home()
	return _spot

func _run(delta: float) -> void:
	var goal := _goal()
	var gap := (goal - global_position) * Vector3(1, 0, 1)
	if gap.length() > LOST:
		global_position = _toy.global_position + _home()
		_spot = Vector3.INF
		_speed = Vector3.ZERO
		_find_ground()
		global_position.y = _ground
		hop()
		return
	var fetching := not _coins.is_empty() and _mood == ""
	var want := Vector3.ZERO
	if gap.length() > (0.15 if fetching else NEAR if _speed.length() < 0.5 else 0.2):
		want = gap.normalized() * clampf(gap.length() * 4.5, 1.2, 12.5 if fetching else 10.5)
	_speed = _speed.lerp(want, 1.0 - exp(-9.0 * delta))
	global_position += _speed * delta
	global_position.y = lerpf(global_position.y, _ground, 1.0 - exp(-14.0 * delta))
	look.pace = _speed.length()
	var ahead := _speed
	if _speed.length() < 0.6:
		ahead = (_foe.global_position if _foe else _toy.global_position + _toy.global_basis.z * (3.0 if _mood == "" else 0.0)) - global_position
	ahead.y = 0.0
	if ahead.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(ahead.x, ahead.z), 1.0 - exp(-10.0 * delta))

# --- What it shows --------------------------------------------------------------------------

func _act(delta: float) -> void:
	var bow := 0.0
	var tilt := 0.0
	var sleepy := 0.0
	var every := 0.0                  # seconds between two hops
	match _mood:
		"dance":
			every = Emotes.BEAT * 2.0
			tilt = sin(_time * 6.6) * 0.22
		"wave", "clap": every = 0.8
		"cheer", "won": every = 0.6
		"flex": bow = -0.22           # chest out, like its toy
		"laugh":
			tilt = sin(_time * 9.0) * 0.20
			every = 1.1
		"cry":
			bow = 0.18
			tilt = 0.12 * sin(_time * 2.0)
		"angry": bow = 0.20
		"sleep": sleepy = 1.0
		"down":
			every = 0.9
			bow = 0.14
		_:
			if _foe:
				bow = 0.12 + 0.03 * sin(_time * 9.0)
			elif _still > DOZE:
				sleepy = 1.0
			elif sitting:
				tilt = 0.10 * sin(_time * 0.7) * smoothstep(0.6, 1.0, sin(_time * 0.31))
	if every > 0.0 and fmod(_mood_time + delta, every) < fmod(_mood_time, every):
		hop(_mood in ["dance", "won"] and int(_mood_time / every) % 4 == 3)
	_jump = maxf(_jump - delta, 0.0)
	if _jump > 0.0 and _jump - delta <= 0.0:
		look.squash(0.45)
	var u := 1.0 - _jump / 0.42
	look.hop = lerpf(look.hop, sin(PI * u) * 0.34 if _jump > 0.0 else _air * (0.30 + 0.12 * sin(_time * 8.0)), 1.0 - exp(-22.0 * delta))
	var turned := minf(_turn, delta * 15.0)
	_turn -= turned
	_bow = lerpf(_bow, bow, 1.0 - exp(-8.0 * delta))
	_tilt = lerpf(_tilt, tilt, 1.0 - exp(-10.0 * delta))
	look.sleepy = move_toward(look.sleepy, sleepy, delta * (1.2 if sleepy > 0.0 else 5.0))
	look.lean = Vector3(_bow, -_turn, _tilt)
