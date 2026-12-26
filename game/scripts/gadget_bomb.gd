class_name GadgetBomb
extends Node3D
## The Wind-up Bomb: it flies, bursts on whoever it lands on, and otherwise lies there ticking until its time is
## up, an enemy touches it, or somebody kicks it on. Every PC moves it the same way; only the host's decides.

const FLIGHT := 0.65
const HIGH := 3.0
const LIES := 0.42           ## its own radius
const FAST := 13.0
const DRAG := 1.9
const LEGS_SEE := 8.0

var _world: Node
var _no := 0
var _owner := 0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _radius := 3.8
var _age := 0.0
var _speed := Vector3.ZERO
var _kicks := 0
var _body := Node3D.new()
var _key: Node3D
var _feet: Array[Node3D] = []
var _mark: FriendMark
var _sign: GadgetFx.Sign
var _walks := false
var _landed := false
# Host only
var _n := {}
var _might := 1.0
var _left := 0.0             ## seconds until it goes off
var _rest := 0.0             ## until it can be kicked again
var _look := 0.0

func setup(world: Node, no: int, by: int, from: Vector3, to: Vector3, radius: float) -> void:
	_world = world
	_no = no
	_owner = by
	_from = from
	_to = to
	_radius = radius
	position = from
	_walks = Net.players.has(by) and Gadgets.of_player(by, "bomb").legs > 0.0

static func shape() -> Mesh:
	return GadgetFx.made("gadget_bomb", func(): return Fx.ball(LIES, Toy.solid(Color("4a3a5e"), 0.9)))

func arm(n: Dictionary, might: float) -> void:
	_n = n
	_might = might
	_left = n.fuse

func is_lying() -> bool: return _age >= FLIGHT

func _ready() -> void:
	add_child(_body)
	var ball := MeshInstance3D.new()
	ball.mesh = shape()
	_body.add_child(ball)
	_key = Toy.wind_up_key(Color("ffc53d"))
	_key.position = Vector3(0, LIES + 0.28, 0)
	_key.rotation.x = PI / 2
	_body.add_child(_key)
	if _walks:
		for side: float in [-1.0, 1.0]:
			var foot := MeshInstance3D.new()
			foot.mesh = GadgetFx.made("gadget_foot", func(): return Fx.ball(0.16, Toy.solid(Color("ff6b52"), 0.6)))
			foot.position = Vector3(side * 0.2, 0.12, 0)
			foot.visible = false
			add_child(foot)
			_feet.append(foot)
	Sound.play("bomb_tick", _from)

func _physics_process(delta: float) -> void:
	_age += delta
	if not is_lying():
		var t := _age / FLIGHT
		position = _from.lerp(_to + Vector3.UP * LIES, t) + Vector3.UP * sin(t * PI) * HIGH
		_body.rotation += Vector3(7, 9, 5) * delta
		return
	if not _landed:
		_land()
	_speed *= exp(-DRAG * delta)
	position += _speed * delta
	position.y = _to.y + LIES
	if _speed.length() > 0.4:
		_body.global_rotate(Vector3.UP.cross(_speed).normalized(), _speed.length() * delta / LIES)
	_key.rotate_object_local(Vector3.BACK, delta * 14.0)
	_body.scale = Vector3.ONE * (1.0 + 0.09 * sin(_age * (16.0 + 9.0 * _kicks)) + 0.16 * _kicks)
	for i in _feet.size():
		_feet[i].position.z = sin(_age * 22.0 + i * PI) * 0.2
	if is_instance_valid(_mark):
		_mark.position = Vector3(position.x, _to.y + FriendMark.LIFT, position.z)
	if not _n.is_empty():
		_host_step(delta)
	elif _age > 8.0:
		_end()      # the host's last word got lost with somebody who left

func _land() -> void:
	_landed = true
	position = _to + Vector3.UP * LIES
	_body.rotation = Vector3(0, GameCamera.YAW, 0)      # it scowls at the camera
	for foot in _feet:
		foot.visible = true
	Fx.dust(_world, _to, Color("fff0d2"), 5, 0.25)
	if not _n.is_empty() and (_touches() or not _ground(position)):
		_host_bang()
		return
	var mine := _owner == Net.my_id()
	_mark = FriendMark.ring(_world, _to, 1.1, _class(), 6.0, 1.0 if mine else FriendMark.FRIEND)
	_sign = GadgetFx.Sign.new("Kick!", "", self, 1.5)
	_sign.near = 5.0
	_world.add_child(_sign)

func _class() -> String: return _world.players[_owner].cls if _world.players.has(_owner) else "tinker"

# --- Host ---

func _touches() -> bool: return not _world.gadgets._near(position, Gadgets.TOUCH).is_empty()

func _ground(at: Vector3) -> bool:
	return not _ray(at + Vector3.UP * 0.5, at + Vector3.DOWN * 1.6).is_empty()

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))

func _host_step(delta: float) -> void:
	_left -= delta
	_rest -= delta
	if _left <= 0.0 or _touches():
		_host_bang()
		return
	if _speed.length() > 0.6:
		var ahead := _speed.normalized()
		if not _ground(position + ahead * 0.7) or not _ray(position, position + ahead * 0.8).is_empty():
			host_roll(Vector3.ZERO)
	if _rest <= 0.0 and _kicks < int(_n.kicks):
		for id in _world.sheets:
			var s: Dictionary = _world.sheets[id]
			var off := Gadgets._flat(position - s.pos)
			if not s.down and off.length() < Gadgets.KICK and s.state in [Player.State.RUN, Player.State.DODGE]:
				_host_kick(id, (LevelPlan.toward(s.yaw) * 1.6 + off.normalized()).normalized())
				return
	_look -= delta
	if _n.legs > 0.0 and _look <= 0.0 and _speed.length() < _n.legs * 1.1:
		_look = 0.2
		var foe := AimHelp.nearest(position, LEGS_SEE, Vector3.ZERO)
		var way := Gadgets._flat(foe - position).normalized() * float(_n.legs) if foe.is_finite() else Vector3.ZERO
		if way != Vector3.ZERO and _ground(position + way.normalized() * 0.9):
			host_roll(way)

func _host_kick(id: int, way: Vector3) -> void:
	_kicks += 1
	_rest = 0.35
	_left = maxf(_left, 0.9)
	Net.world_event.rpc("gad_kick", [_no, position, way * FAST, _kicks])
	if _n.potato > 0.0:
		_world.perks.late._wind(id, -1, _n.potato)

func host_roll(speed: Vector3) -> void:
	Net.world_event.rpc("gad_roll", [_no, position, speed, _kicks])

func _host_bang() -> void:
	var n := _n
	_n = {}
	var at := position * Vector3(1, 0, 1) + Vector3.UP * _to.y
	var strong: float = _might * (1.0 + n.kick / 100.0 * _kicks)
	_world.host_blast(at, n.radius, n.damage * strong, _owner, 15.0)
	for i in int(n.pieces):
		_world.spawn_shot({"from": at + Vector3.UP * 0.6, "dir": LevelPlan.toward(TAU * i / n.pieces + 0.5), "speed": 6.0, "life": 0.45, "lob": 1.4, "radius": 0.0,
			"damage": n.piece * strong, "team": "player", "owner": _owner, "push": 6.0, "heavy": true, "look": "bomb", "splash": 2.4})
	Net.world_event.rpc("gad_bang", [_no, at, n.radius])

# --- Everybody ---

func roll(at: Vector3, speed: Vector3, kicks: int, kicked: bool) -> void:
	_age = maxf(_age, FLIGHT)
	if not _landed:      # on a slow line the news comes before the bomb is down here
		_land()
	position = at
	_speed = speed
	_kicks = kicks
	if kicked:
		Fx.star(_world, _world.bent(at) + Vector3.UP * 0.5, 1.5, Color("ffc53d"))
		Fx.dust(_world, at, Color("fff0d2"), 6, 0.28)
		Sound.play("ability_leap", at, 0.5)
		if is_instance_valid(_sign) and kicks >= int(GameData.abilities().bomb.numbers.kicks):
			_sign.queue_free()

func bang(at: Vector3, radius: float) -> void:
	Fx.burst(_world, _world.bent(at) + Vector3.UP * 0.6, radius * 0.85, Color("ff7a45"))
	Fx.ring(_world, at, radius, Color("ff7a45").lightened(0.3))
	Fx.dust(_world, at, Color("fff0d2"), 16, 0.6)
	Sound.play("explode", at)
	_world.mission.eggs.bang(at)
	_world.camera.shake(0.2)
	_end()

func _end() -> void:
	_world.gadgets.bombs.erase(_no)
	queue_free()

func _exit_tree() -> void:
	if is_instance_valid(_mark) and _mark.is_inside_tree(): _mark.finish()
	if is_instance_valid(_sign): _sign.queue_free()
