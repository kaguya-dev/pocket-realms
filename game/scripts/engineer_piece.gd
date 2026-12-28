class_name EngineerPiece
extends Node3D
## How something an Engineer built looks: toy parts, a few meshes each, shared by all of a kind. The rules are in Engineer.
## Marks on the ground are FriendMarks. A friend's piece looks the same, its marks are fainter.

const CORK := Color("dba268")
const TEAL := Color("2fc3c9")
const DEEP := Color("1f8f9c")
const CREAM := Color("fff4dc")
const TIN := Color("b9cbdc")
const GOLD := Color("ffc53d")
const WOOD := Color("b57f4a")
const NAVY := Color("3b3f6b")
const LEAF := Color("7fd65a")
const COMES := 0.28
const GOES := 0.3

var owner_id := 0
var slot := 0
var kind := ""
var _world: Node
var _reach := 1.0
var _left := 1.0
var _time := 0.0
var _wound := 0.0
var _jolt := 0.0
var _going := -1.0
var _body := Node3D.new()      # all of it, for hops and wobbles
var _head: Node3D              # what turns or bounces
var _key: Node3D
var _springs: Array[Node3D] = []
var _turn := 0.0
var _sign: GadgetFx.Sign
var _mark: FriendMark

## d: [number, owner, slot, kind, spot, yaw, seconds left, how far it reaches, seconds it is still wound up]
func _init(world: Node, d: Array) -> void:
	_world = world
	owner_id = d[1]
	slot = d[2]
	kind = d[3]
	position = d[4]
	rotation.y = d[5]
	_left = d[6]
	_reach = d[7]
	_wound = d[8]

func _ready() -> void:
	add_child(_body)
	match kind:
		"turret":
			_put("eng_stand", _stand, _body)
			_head = _joint(Vector3(0, 0.78, 0), _body)
			_put("eng_gun", _gun, _head)
			_wind_key(Vector3(0, 0.34, -0.62), 0.0, _head)
		"spring_wall":
			# Two padded boards with springs in between, as long as it is wide.
			for side: float in [-1.0, 1.0]:
				var board := _put(["eng_board", _reach], _board.bind(_reach), _body)
				board.position.z = side * 0.3
				board.rotation.y = 0.0 if side > 0.0 else PI
				_springs.append(board)
			_put(["eng_coils", _reach], _coils.bind(_reach), _body)
			_wind_key(Vector3(_reach / 2.0 + 0.1, 0.75, 0), PI / 2.0, _body)
		"oil_post":
			_put("eng_post", _post, _body)
			_head = _joint(Vector3(0, 1.32, 0), _body)
			_put("eng_can", _can, _head)
			_wind_key(Vector3(0, 0.75, -0.42), 0.0, _body)
	_body.scale = Vector3.ONE * 0.01
	Fx.dust(_world, global_position, CREAM, 10, 0.36)
	var player: Player = _world.players.get(owner_id)
	if player == null:
		return
	var strength := 1.0 if player.is_local else FriendMark.FRIEND
	if kind == "oil_post":
		_mark = FriendMark.ring(_world, position, _reach, player.cls, _left, strength)
	elif kind == "turret" and player.is_local:
		_mark = FriendMark.ring(_world, position, _reach, player.cls, 1.4, 0.8)
	if player.is_local and player.weapon == "wrench":
		_sign = GadgetFx.Sign.new("Bonk it!", "attack", self, 2.5)
		_sign.near = 3.6
		_sign.until = func(): return _going < 0.0 and _wound <= 0.0 and not player.has_meta("wound_once")
		_world.add_child(_sign)

# --- What happens to it ---------------------------------------------------------------------------

func fire(dir: Vector3) -> void:
	_turn = atan2(dir.x, dir.z) - rotation.y
	_jolt = 1.0

func kick() -> void:
	_jolt = 1.0
	Sound.play("ability_spring_wall", global_position, 0.5)

func wind(by: int, seconds: float) -> void:
	_wound = seconds
	_jolt = 1.0
	Sound.play("ability_overwind", global_position, 1.0 if by == Net.my_id() else 0.4)
	Fx.burst(_world, _world.bent(global_position) + Vector3.UP * 1.2, 1.0, GOLD)
	if _world.players.has(by):
		_world.players[by].set_meta("wound_once", true)

func go(why: String) -> void:
	if _going >= 0.0:
		return
	_going = 0.0
	if is_instance_valid(_mark) and _mark.is_inside_tree():
		_mark.finish()
	Fx.dust(_world, global_position, CREAM if why == "time" else TIN, 9, 0.34)

func _process(delta: float) -> void:
	_time += delta
	_left -= delta
	_wound = maxf(_wound - delta, 0.0)
	_jolt = maxf(_jolt - delta * (5.0 if kind == "turret" else 3.0), 0.0)
	# The host says when it goes. If that never arrives, it goes by itself.
	if _going < 0.0 and (_left < -2.0 or _world.over or not _world.players.has(owner_id)):
		_world.engineer.pieces.erase(_world.engineer.pieces.find_key(self))
		go("wreck")
	if _going >= 0.0:
		_going += delta
		var part := minf(_going / GOES, 1.0)
		_body.scale = Vector3(1.0 + part * 0.3, 1.0 - part, 1.0 + part * 0.3) * maxf(1.0 - part * 0.5, 0.01) + Vector3.ONE * 0.001
		if part >= 1.0:
			queue_free()
		return
	var come := minf(_time / COMES, 1.0) - 1.0
	var up := 1.0 + 2.7 * come * come * come + 1.7 * come * come
	var tired := clampf(2.0 - _left, 0.0, 1.0)      # in its last two seconds it runs down
	var buzz := sin(_time * 38.0) * 0.03 if _wound > 0.0 else 0.0
	_body.scale = Vector3(1.0 + buzz, 1.0 - buzz, 1.0 + buzz) * maxf(up, 0.01)
	_body.rotation.z = sin(_time * 21.0) * 0.07 * tired
	if _key:
		_key.rotate_object_local(Vector3.BACK, delta * (16.0 if _wound > 0.0 else 3.0 * (1.0 - 0.7 * tired)))
	match kind:
		"turret":
			_head.rotation.y = lerp_angle(_head.rotation.y, _turn if _jolt > 0.0 or _time < 1.0 else _turn + sin(_time * 1.6) * 0.35, 1.0 - exp(-22.0 * delta))
			_head.position.z = 0.0
			_head.scale = Vector3(1.0 + 0.12 * _jolt, 1.0 + 0.08 * _jolt, 1.0 - 0.25 * _jolt)
		"spring_wall":
			var push := sin(_jolt * PI * 3.0) * _jolt * 0.22
			_springs[0].position.z = -0.3 - push
			_springs[1].position.z = 0.3 + push
		"oil_post":
			var beat := fmod(_time, 1.0 / (Engineer.FASTER if _wound > 0.0 else 1.0))
			_head.rotation.x = 0.3 * maxf(1.0 - beat * 3.0, 0.0)

# --- Shapes ------------------------------------------------------------------------------------------

func _joint(at: Vector3, parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node

static func shape(key: Variant, sculpt: Callable) -> Mesh: return UltProp.shape(key, sculpt)

func _put(key: Variant, sculpt: Callable, parent: Node3D) -> MeshInstance3D: return LevelKit.place(parent, shape(key, sculpt))

func _wind_key(at: Vector3, turn: float, parent: Node3D) -> void:
	_key = Toy.wind_up_key(GOLD)
	_key.scale = Vector3.ONE * 0.85
	_key.position = at
	_key.rotation.y = PI + turn
	parent.add_child(_key)

## A cotton reel on three clothes pegs.
static func _stand(kit: LevelKit) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + PI
		kit.at(LevelPlan.toward(a) * 0.36 + Vector3.UP * 0.24, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.62)).box(Vector3(0.17, 0.66, 0.12), Vector3.ZERO, WOOD, 0.04)
		kit.at(LevelPlan.toward(a) * 0.6 + Vector3.UP * 0.05).box(Vector3(0.24, 0.1, 0.24), Vector3.ZERO, NAVY, 0.03)
	kit.at(Vector3.ZERO).lathe([[0.0, 0.44, TIN], [0.34, 0.44, TIN], [0.36, 0.52, CREAM], [0.2, 0.56, TEAL], [0.2, 0.72, CREAM], [0.34, 0.76, TIN], [0.32, 0.84, TIN], [0.0, 0.84, TIN]], 14)

## A round tin with a barrel, two big eyes and the next cork in its mouth.
static func _gun(kit: LevelKit) -> void:
	kit.ball(0.5, Vector3(0, 0.36, -0.06), TEAL, 16, Vector3(1.0, 0.86, 1.02))
	kit.at(Vector3(0, 0.34, 0), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.25, 0.3, DEEP], [0.23, 0.72, GOLD], [0.31, 0.76, GOLD], [0.31, 0.92, GOLD], [0.2, 0.93, NAVY], [0.17, 0.86, CORK], [0.17, 1.0, CORK], [0.0, 1.02, CORK]], 14)
	kit.at(Vector3(0, 0.62, -0.08)).lathe([[0.36, 0.0, CREAM], [0.3, 0.12, CREAM], [0.0, 0.2, CREAM]], 14)
	kit.at(Vector3(0, 0.8, -0.08)).ball(0.1, Vector3.ZERO, GOLD, 9)
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 0.24, 0.54, 0.3)).ball(0.155, Vector3.ZERO, CREAM, 11)
		kit.at(Vector3(side * 0.23, 0.55, 0.43)).ball(0.07, Vector3.ZERO, NAVY, 9)
	kit.at(Vector3.ZERO)

## A padded board with buttons, seen from its front.
static func _board(kit: LevelKit, wide: float) -> void:
	kit.box(Vector3(wide, 1.05, 0.14), Vector3(0, 0.72, 0), LEAF, 0.06)
	kit.box(Vector3(wide + 0.1, 0.14, 0.2), Vector3(0, 1.26, 0), WOOD, 0.04)
	kit.box(Vector3(wide + 0.1, 0.14, 0.2), Vector3(0, 0.18, 0), WOOD, 0.04)
	var many := maxi(roundi(wide / 0.75), 3)
	for i in many:
		var x := (i + 0.5) / many * wide - wide / 2.0
		for y: float in [0.48, 0.96]:
			kit.ball(0.085, Vector3(x + (0.0 if y < 0.7 else 0.16), y, 0.09), CREAM, 8, Vector3(1, 1, 0.5))

static func _coils(kit: LevelKit, wide: float) -> void:
	var many := maxi(roundi(wide / 1.1), 3)
	for i in many:
		var x := (i + 0.5) / many * wide - wide / 2.0
		for k in 3:
			kit.at(Vector3(x, 0.72, -0.2 + k * 0.2), Basis(Vector3.RIGHT, PI / 2.0 + 0.16)).lathe([[0.2, -0.04, TIN], [0.27, 0.0, TIN], [0.2, 0.04, TIN], [0.15, 0.0, TIN], [0.2, -0.04, TIN]], 10)
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * (wide / 2.0 - 0.08), 0, 0)).lathe([[0.0, 0.0, WOOD], [0.2, 0.0, WOOD], [0.17, 1.42, GOLD], [0.2, 1.5, GOLD], [0.0, 1.62, GOLD]], 10)
	kit.at(Vector3.ZERO)

## A bottle cap for a foot, a post with a shield of tin on it, and an oil can that nods.
static func _post(kit: LevelKit) -> void:
	kit.lathe([[0.0, 0.0, GOLD], [0.62, 0.0, [GOLD, CREAM]], [0.55, 0.2, GOLD], [0.18, 0.26, WOOD], [0.14, 1.3, WOOD], [0.26, 1.34, TIN], [0.0, 1.38, TIN]], 16)
	kit.at(Vector3(0, 0.78, 0.17)).box(Vector3(0.52, 0.56, 0.1), Vector3.ZERO, Color("6fd0f0"), 0.09)
	kit.box(Vector3(0.13, 0.42, 0.06), Vector3(0, 0, 0.06), CREAM, 0.02)
	kit.box(Vector3(0.36, 0.13, 0.06), Vector3(0, 0.05, 0.06), CREAM, 0.02)
	kit.at(Vector3.ZERO)

static func _can(kit: LevelKit) -> void:
	kit.lathe([[0.0, 0.0, TEAL], [0.44, 0.0, GOLD], [0.44, 0.1, TEAL], [0.42, 0.42, GOLD], [0.4, 0.5, TEAL], [0.13, 0.78, TIN], [0.1, 0.9, TIN], [0.0, 0.92, TIN]], 16)
	kit.at(Vector3(0, 0.56, 0.2), Basis(Vector3.RIGHT, 0.95)).lathe([[0.1, 0.0, TIN], [0.05, 0.72, TIN], [0.08, 0.76, GOLD], [0.0, 0.8, GOLD]], 9)
	for i in 7:      # the handle behind
		var a := lerpf(-1.3, 1.3, i / 6.0)
		kit.at(Vector3(0, 0.34 + sin(a) * 0.28, -0.38 - cos(a) * 0.22), Basis(Vector3.RIGHT, a)).box(Vector3(0.1, 0.17, 0.08), Vector3.ZERO, WOOD, 0.02)
	kit.at(Vector3.ZERO)

## A cork, as long as it is wide, that flies along +z.
static func cork(size: float) -> Mesh:
	return shape(["eng_cork", size], func(kit: LevelKit):
		kit.at(Vector3.ZERO, Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.0, -size, CORK.darkened(0.12)], [size * 0.62, -size, CORK], [size * 0.8, size * 0.7, CORK.lightened(0.12)], [size * 0.7, size, CORK.lightened(0.25)], [0.0, size, CORK.lightened(0.25)]], 12)
		kit.at(Vector3.ZERO))

## One of each while the iris is closed, see Warmup.
static func warm(stage: Node3D) -> void:
	for made: Mesh in [shape("eng_stand", _stand), shape("eng_gun", _gun), shape(["eng_board", 4.5], _board.bind(4.5)), shape(["eng_coils", 4.5], _coils.bind(4.5)), shape("eng_post", _post), shape("eng_can", _can), cork(0.17), cork(0.6)]:
		LevelKit.place(stage, made)

# --- The Cork Popper ------------------------------------------------------------------------------------

## A handful of corks out of the barrel, one mesh for all of them. Only looks; who is hit the host decides.
class Handful extends MultiMeshInstance3D:
	var _reach := 8.0
	var _speed := 26.0
	var _arc := 0.5
	var _time := 0.0
	var _wait := 0.0
	func _init(player: Player, move: Dictionary, reach: float, wait: float) -> void:
		_reach = reach
		_speed = move.bolt
		_arc = deg_to_rad(move.arc)
		_wait = wait
		var ahead := LevelPlan.toward(player.visual.rotation.y)
		position = player.global_position + Vector3.UP * 1.0 + ahead * 0.9
		rotation.y = player.visual.rotation.y
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = EngineerPiece.cork(0.17)
		multimesh.instance_count = int(move.fan)
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-reach, -2, -1), Vector3(reach * 2.0, 4, reach + 2.0))
		_place()
	func _process(delta: float) -> void:
		_time += delta
		if (_time - _wait) * _speed > _reach + 0.6:
			queue_free()
		else:
			_place()
	func _place() -> void:
		var far := maxf(_time - _wait, 0.0) * _speed
		var many := multimesh.instance_count
		for i in many:
			var turn := _arc * 0.86 * (float(i) / maxi(many - 1, 1) - 0.5)
			var way := LevelPlan.toward(turn)
			var goes := far * (1.0 - 0.07 * (i % 2))
			var size := clampf(minf(far / 0.6, (_reach + 0.6 - far) / 0.8), 0.01, 1.0)
			multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, _time * 9.0 + i) * Basis.from_scale(Vector3.ONE * size), way * goes + Vector3.UP * (0.12 * (i % 3 - 1) - far * far * 0.008)))
