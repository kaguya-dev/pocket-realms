class_name UltEngineer
## The Engineer's ultimates: machines out of the toolbox. A walker of tin to ride in, a belt that brings little
## turrets, a crane with a magnet on its hook. The rules are in EngineerUlts.

const TEAL := EngineerPiece.TEAL
const DEEP := EngineerPiece.DEEP

static func show(id: String, world: Node, player: Player, pos: Vector3, aim: Vector3, ahead: Vector3) -> void:
	var strength := 1.0 if player.is_local else FriendMark.FRIEND
	match id:
		"engineer":
			player.visual.once("Jump_Full_Short", 0.5)
			UltProp.put(Walker.new(), world, player, "engineer", pos, EngineerUlts.WALK + 0.7)
			FriendMark.ring(world, pos, EngineerUlts.STOMP, "engineer", EngineerUlts.WALK, strength).follow(player)
		"engineer_line":
			player.visual.once("Use_Item", 0.8)
			UltProp.put(Line.new(), world, player, "engineer", pos + ahead * EngineerUlts.AHEAD, EngineerUlts.LINE + 0.8, atan2(ahead.x, ahead.z))
		"engineer_crane":
			player.visual.once("Cheer", 1.0)
			var spot := EngineerUlts.crane_spot(player, pos, aim)
			UltProp.put(Crane.new(), world, player, "engineer", spot, 3.0)
			FriendMark.ring(world, spot, EngineerUlts.WIDE, "engineer", EngineerUlts.LIFTS, strength)
			FriendMark.ring(world, spot, EngineerUlts.HEAP, "engineer", EngineerUlts.DROPS + 0.3, strength)

## You stand in a tin tub on two long legs. It walks where you walk; each foot comes down hard, one after the
## other. At the end it bows down, and you step out.
class Walker extends UltProp:
	const HIGH := 1.55
	var _tub: Node3D
	var _legs: Array[Node3D] = []
	var _feet: Array[Node3D] = []
	var _key: Node3D
	func build() -> void:
		_tub = add("walker tub", _bowl)
		for side: float in [-1.0, 1.0]:
			_legs.append(add("walker leg", _leg))
			_feet.append(add(["walker foot", side], _foot.bind(side)))
		_key = Toy.wind_up_key(GOLD)
		_key.position = Vector3(0, 0.42, -1.0)
		_key.rotation.y = PI
		_key.scale = Vector3.ONE * 1.5
		_tub.add_child(_key)
		kick(-8.0)
	static func _bowl(kit: LevelKit) -> void:
		kit.lathe([[0.0, -0.1, DEEP], [0.5, -0.06, DEEP], [0.86, 0.2, TEAL], [0.98, 0.52, CREAM], [0.98, 0.7, GOLD], [0.9, 0.74, GOLD], [0.82, 0.6, NAVY], [0.6, 0.18, NAVY], [0.0, 0.12, NAVY]], 18)
		for side: float in [-1.0, 1.0]:
			kit.at(Vector3(side * 0.38, 0.42, 0.82)).ball(0.2, Vector3.ZERO, CREAM, 12, Vector3(1, 1, 0.8))
			kit.at(Vector3(side * 0.37, 0.43, 0.98)).ball(0.09, Vector3.ZERO, NAVY, 9)
			kit.at(Vector3(side * 0.9, 0.12, 0)).ball(0.22, Vector3.ZERO, TIN, 11)
		for i in 5:      # a smile of rivets
			var a := lerpf(-0.5, 0.5, i / 4.0)
			kit.at(Vector3(sin(a) * 0.86, 0.17 + a * a * 0.2, cos(a) * 0.86)).ball(0.05, Vector3.ZERO, GOLD, 7)
		kit.at(Vector3.ZERO)
	static func _leg(kit: LevelKit) -> void:      # one long, hung at its hip
		kit.lathe([[0.0, -1.0, TIN], [0.13, -1.0, TIN], [0.13, -0.56, GOLD], [0.18, -0.54, GOLD], [0.18, -0.44, TIN], [0.11, -0.42, TIN], [0.11, 0.0, TIN], [0.0, 0.0, TIN]], 10)
	static func _foot(kit: LevelKit, _side: float) -> void:
		kit.box(Vector3(0.56, 0.2, 0.86), Vector3(0, 0.12, 0.1), TEAL, 0.08)
		kit.box(Vector3(0.62, 0.08, 0.92), Vector3(0, 0.04, 0.1), NAVY, 0.03)
		kit.ball(0.15, Vector3(0, 0.26, 0), GOLD, 10)
	func act(delta: float) -> void:
		var up := snap(0.05, 0.35) * (1.0 - part(EngineerUlts.WALK - 0.25, EngineerUlts.WALK + 0.1))
		var end := part(EngineerUlts.WALK + 0.15, EngineerUlts.WALK + 0.6)
		position = player.global_position
		rotation.y = player.visual.rotation.y
		var beat := time / EngineerUlts.STEP
		var into := beat - floorf(beat)
		var walks := 1.0 if player.state == Player.State.RUN else 0.35
		var high := HIGH * maxf(up, 0.0)
		var bob := absf(sin(beat * PI)) * 0.12
		_tub.position.y = high + bob * up
		_tub.rotation.z = sin(beat * PI) * 0.07 * up
		_tub.scale = size_of(minf(time / 0.2, 1.0) * (1.0 - end))
		_key.rotate_object_local(Vector3.BACK, delta * 9.0)
		player.visual.position.y = (high + bob * up + 0.12) * float(time < EngineerUlts.WALK + 0.1)
		for i in 2:
			var side := -1.0 if i == 0 else 1.0
			var mine := int(beat) % 2 == i
			var lift := sin(into * PI) * 0.5 * walks if mine else 0.0
			var ahead := (lerpf(-0.42, 0.42, into) if mine else lerpf(0.42, -0.42, into)) * walks
			var foot := Vector3(side * 0.72, lift * up, ahead)
			var hip := Vector3(side * 0.88, _tub.position.y + 0.12, 0)
			_feet[i].position = foot
			_feet[i].scale = size_of(minf(time / 0.2, 1.0) * (1.0 - end))
			var long := maxf(hip.distance_to(foot + Vector3.UP * 0.26), 0.05)
			var down := (foot + Vector3.UP * 0.26 - hip).normalized()
			_legs[i].transform = Transform3D(Basis(Quaternion(Vector3.DOWN, down)) * Basis.from_scale(Vector3(1.0, long, 1.0) * maxf(1.0 - end, 0.001)), hip)
		if up > 0.9 and int(beat) != int((time - delta) / EngineerUlts.STEP):
			dust(to_global(Vector3(0.72 if int(beat) % 2 == 0 else -0.72, 0, 0.4)), CREAM, 7, 0.34)
			shake(0.09)
			player.visual.squash(0.25)
	func _exit_tree() -> void:
		if is_instance_valid(player):
			player.visual.position.y = 0.0

## A conveyor belt drops out of nowhere and rolls five little turrets into their places. They hop when they shoot.
class Line extends UltProp:
	var _belt: Node3D
	var _wheels: MultiMesh
	var _guns: Array[Node3D] = []
	var _jolt := PackedFloat32Array()
	var _aim := PackedFloat32Array()
	func build() -> void:
		add_to_group("eng_belts")
		_belt = add("belt", _band)
		_wheels = crowd(UltProp.white("belt_wheel", func():
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.2
			wheel.bottom_radius = 0.2
			wheel.height = 0.86
			wheel.radial_segments = 8
			return wheel), 8, [TIN, CREAM])
		for i in EngineerUlts.GUNS:
			_guns.append(add("small gun", _small))
		_jolt.resize(EngineerUlts.GUNS)
		_aim.resize(EngineerUlts.GUNS)
	static func _band(kit: LevelKit) -> void:
		var wide := EngineerUlts.GUNS * EngineerUlts.APART + 0.5
		kit.box(Vector3(wide, 0.1, 0.76), Vector3(0, 0.5, 0), NAVY, 0.04)
		for i in 12:
			kit.box(Vector3(0.1, 0.05, 0.74), Vector3((i - 5.5) * wide / 12.5, 0.56, 0), DEEP, 0.01)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(wide + 0.1, 0.2, 0.1), Vector3(0, 0.5, side * 0.44), GOLD, 0.03)
			for x: float in [-0.42, 0.42]:
				kit.box(Vector3(0.16, 0.44, 0.12), Vector3(x * wide, 0.22, side * 0.44), WOOD, 0.03)
	static func _small(kit: LevelKit) -> void:
		kit.lathe([[0.0, 0.0, GOLD], [0.26, 0.0, GOLD], [0.2, 0.14, TIN], [0.0, 0.16, TIN]], 12)
		kit.ball(0.27, Vector3(0, 0.36, 0), TEAL, 13)
		kit.at(Vector3(0, 0.36, 0), Basis(Vector3.RIGHT, PI / 2.0)).lathe([[0.13, 0.2, DEEP], [0.12, 0.46, GOLD], [0.17, 0.48, GOLD], [0.17, 0.58, GOLD], [0.0, 0.57, NAVY]], 11)
		for side: float in [-1.0, 1.0]:
			kit.at(Vector3(side * 0.14, 0.52, 0.16)).ball(0.09, Vector3.ZERO, CREAM, 9)
			kit.at(Vector3(side * 0.14, 0.53, 0.235)).ball(0.042, Vector3.ZERO, NAVY, 7)
		kit.at(Vector3.ZERO)
	func fire(from: Vector3, dir: Vector3) -> bool:
		for i in EngineerUlts.GUNS:
			if _place(i).distance_to((from - dir * 0.4) * Vector3(1, 0, 1) + Vector3.UP * position.y) < 0.6:
				_jolt[i] = 1.0
				_aim[i] = atan2(dir.x, dir.z) - rotation.y
				return true
		return false
	func _place(i: int) -> Vector3: return EngineerUlts.gun_at(position - LevelPlan.toward(rotation.y) * EngineerUlts.AHEAD, LevelPlan.toward(rotation.y), i)
	func act(delta: float) -> void:
		var end := part(EngineerUlts.LINE, EngineerUlts.LINE + 0.6)
		_belt.position.y = (1.0 - part(0.0, 0.18)) * 3.0
		_belt.scale = Vector3(1.0, 1.0 - end, 1.0) * maxf(1.0 - end * 0.6, 0.001) + Vector3.UP * 0.001
		if past(0.18, delta):
			kick(8.0)
			dust(global_position, CREAM, 14, 0.4)
		for i in 8:
			_wheels.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, time * 6.0) * maxf(1.0 - end, 0.001), Vector3((i - 3.5) * 0.78, 0.3 + _belt.position.y, 0)))
		for i in EngineerUlts.GUNS:
			var x := to_local(_place(i)).x
			var comes := smoothstep(0.0, 1.0, part(0.15 + 0.1 * i, 0.55 + 0.1 * i))
			_jolt[i] = maxf(_jolt[i] - delta * 5.0, 0.0)
			var gun := _guns[i]
			gun.position = Vector3(lerpf(3.6 if x >= 0.0 else -3.6, x, comes), 0.58 + sin(_jolt[i] * PI) * 0.22 + end * 1.6, 0)
			gun.rotation = Vector3(-end * 4.0, lerp_angle(gun.rotation.y, _aim[i], 1.0 - exp(-20.0 * delta)), 0)
			gun.scale = size_of(minf(comes * 3.0, 1.0) * (1.0 - end)) * Vector3(1, 1, 1.0 - 0.25 * _jolt[i])

## A toy crane leans in from behind, a magnet on its thread. What it has caught hangs below it, until it lets go.
class Crane extends UltProp:
	const TOP := 7.0
	var _arm: Node3D
	var _hook: Node3D
	var _thread: Node3D
	var _iron: MultiMesh
	func build() -> void:
		_arm = joint(AWAY * 5.0)
		_arm.rotation.y = GameCamera.YAW
		add("crane mast", _mast, Vector3.ZERO, _arm)
		_thread = add("crane thread", _line)
		_hook = add("crane magnet", _magnet)
		_hook.rotation.y = GameCamera.YAW
		_iron = crowd(white("crane_spark", func():
			var bar := BoxMesh.new()
			bar.size = Vector3(0.08, 0.5, 0.08)
			return bar), 24, [Color("8feff2"), CREAM])
	static func _mast(kit: LevelKit) -> void:
		kit.box(Vector3(2.2, 0.5, 2.0), Vector3(0, 0.25, 0), NAVY, 0.1)
		kit.box(Vector3(1.5, 1.3, 1.4), Vector3(0, 1.1, 0), TEAL, 0.14)
		kit.box(Vector3(1.0, 0.6, 0.1), Vector3(0, 1.3, 0.7), CREAM, 0.06)
		for i in 9:      # a ladder of slats that leans over the middle
			var k := i / 8.0
			var at := Vector3(0, 1.8 + k * (TOP - 1.7), k * 5.0)
			for side: float in [-1.0, 1.0]:
				kit.at(at + Vector3(side * 0.34, 0, 0), Basis(Vector3.RIGHT, 0.76)).box(Vector3(0.16, 0.98, 0.16), Vector3.ZERO, GOLD, 0.03)
			kit.at(at, Basis(Vector3.RIGHT, 0.76) * Basis(Vector3.BACK, 0.7 if i % 2 else -0.7)).box(Vector3(0.1, 0.92, 0.1), Vector3.ZERO, WOOD, 0.02)
		kit.at(Vector3(-0.4, TOP + 0.1, 5.0), Basis(Vector3.BACK, -PI / 2.0)).lathe([[0.0, 0.0, TIN], [0.34, 0.0, TIN], [0.26, 0.1, NAVY], [0.26, 0.7, TIN], [0.34, 0.8, TIN], [0.0, 0.8, TIN]], 14)
		kit.at(Vector3.ZERO)
	static func _line(kit: LevelKit) -> void: kit.box(Vector3(0.07, 1.0, 0.07), Vector3(0, -0.5, 0), CREAM, 0.01)
	static func _magnet(kit: LevelKit) -> void:      # a disc, so nobody takes it for the Guard's horseshoe
		kit.lathe([[0.0, -0.34, TIN], [1.0, -0.34, TIN], [1.12, -0.2, DEEP], [1.12, 0.06, TEAL], [0.8, 0.26, TEAL], [0.3, 0.36, GOLD], [0.16, 0.6, GOLD], [0.0, 0.62, GOLD]], 20)
		for i in 6:
			kit.ball(0.1, LevelPlan.toward(TAU * i / 6.0) * 0.98 + Vector3.UP * 0.18, GOLD, 8)
	func act(delta: float) -> void:
		var come := snap(0.0, 0.4)
		var go := part(2.35, 2.95)
		var drops := part(EngineerUlts.DROPS, EngineerUlts.DROPS + 0.12) * (1.0 - part(EngineerUlts.DROPS + 0.3, 2.4))
		_arm.scale = size_of(come * (1.0 - go * go))
		_arm.rotation.x = (1.0 - come) * -0.7 - go * 0.5
		var low := lerpf(TOP - 0.6, EngineerUlts.HIGH + 1.9, smoothstep(0.0, 1.0, part(0.2, EngineerUlts.LIFTS)))
		var high := lerpf(low, TOP - 0.7, maxf(go, 0.0)) + drops * 0.45
		var swing := sin(time * 5.0) * 0.12 * (1.0 - go)
		_hook.position = Vector3(swing, high, 0) * Vector3(1, maxf(come, 0.0), 1)
		_hook.rotation.z = swing * 0.8
		_hook.scale = size_of(come * (1.0 - go))
		_thread.position = Vector3(0, TOP, 0)
		_thread.scale = Vector3(1, maxf(TOP - high - 0.5, 0.05), 1) * maxf(1.0 - go, 0.001) * minf(come + 0.001, 1.0)
		var pulls := part(EngineerUlts.LIFTS - 0.1, EngineerUlts.LIFTS + 0.2) * (1.0 - part(EngineerUlts.DROPS - 0.05, EngineerUlts.DROPS + 0.05))
		for i in 24:
			var k := fposmod(time * 1.7 + i * 0.29, 1.0)
			var out := LevelPlan.toward(i * 2.4) * lerpf(EngineerUlts.WIDE * 0.55, 0.7, sqrt(k))
			var size := sin(k * PI) * pulls * (1.0 if yours or i % 2 == 0 else 0.0)
			_iron.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), out + Vector3.UP * lerpf(0.4, high - 0.5, k)))
		if past(EngineerUlts.DROPS + 0.18, delta):
			kick(18.0)
			shake(0.34)
			dust(global_position, CREAM, 22, 0.55)
			FriendMark.ring(world, global_position, EngineerUlts.HEAP, "engineer", 0.6, strength())
