class_name UltBrawler
## The Spring Brawler's ultimates: coils and roundness. A slinky, a humming top, a glove in a box.

static func show(id: String, world: Node, player: Player, pos: Vector3, ahead: Vector3) -> void:
	match id:
		"brawler":
			UltProp.put(Slinky.new(), world, player, "brawler", pos, 5.0)
		"brawler_top":
			player.visual.once("2H_Melee_Attack_Spinning", 0.5)
			UltProp.put(Top.new(), world, player, "brawler", pos, 6.7)
		"brawler_punch":
			player.visual.once("Unarmed_Melee_Attack_Punch_A", 1.0)
			UltProp.put(Punch.new(), world, player, "brawler", pos, 1.75, atan2(ahead.x, ahead.z))
			FriendMark.line(world, pos + ahead * 2.4, pos + ahead * 10.0, "brawler", 0.7, 1.0 if player.is_local else FriendMark.FRIEND)

static func ring_mesh() -> Mesh:
	return UltProp.white("coil", func():
		var ring := TorusMesh.new()
		ring.inner_radius = 0.42
		ring.outer_radius = 0.56
		ring.rings = 18
		ring.ring_segments = 6
		return ring)

## You stand on a spring. Every jump leaves a slinky that arcs from where you were to where you landed
## and gathers itself there. At the end the spring jumps off your feet.
class Slinky extends UltProp:
	const FOOT := 7
	const ARC := 16
	const HIGH := 2.6
	var _foot: MultiMesh
	var _arc: MultiMesh
	var _from := Vector3.ZERO
	var _to := Vector3.ZERO
	var _jump := -9.0         # when the last one began
	var _jump_long := 0.3
	var _jumps := 0
	func build() -> void:
		add_to_group("slinky")
		_foot = crowd(UltBrawler.ring_mesh(), FOOT, [tone, CREAM], true)
		_arc = crowd(UltBrawler.ring_mesh(), ARC, [tone, CREAM, tone, GOLD], true)
		_from = player.global_position
		_to = _from
	func jump(to: Vector3, seconds: float) -> void:
		_from = player.global_position
		_to = to
		_jump = time
		_jump_long = seconds
		_jumps += 1
	func landed(at: Vector3) -> void:
		dust(at, CREAM, 6, 0.3)
		shake(0.1)
		player.visual.squash(1.0)
	func act(_delta: float) -> void:
		var since := time - _jump
		var k := clampf(since / _jump_long, 0.0, 1.0)
		var over := _jumps > 0 and since > _jump_long + 0.25
		var lift := sin(k * PI) * HIGH + 0.45 if not over else 0.0
		player.visual.position.y = lift
		var here := player.global_position
		# The spring under the feet stretches with the height and is pressed flat on landing.
		var off := clampf((since - _jump_long - 0.25) / 0.45, 0.0, 1.0) if over else 0.0
		for i in FOOT:
			var y := lerpf(lift * 0.55 * i / FOOT, lift, float(i) / (FOOT - 1)) if not over else sin(off * PI) * 2.6 + i * 0.12
			var at := here + Vector3.UP * (y + 0.05) + UltProp.RIGHT * off * 1.6
			_foot.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, off * 9.0).scaled(Vector3.ONE * maxf(0.85 - off * 0.85, 0.001)), at))
		for i in ARC:
			var spread := float(i) / (ARC - 1)
			var tail := clampf((since - 0.08) / (_jump_long + 0.16), 0.0, 1.0)
			var u := clampf(maxf(tail * tail, spread * clampf(k * 1.1, 0.0, 1.0)), 0.0, 1.0)
			var at := _from.lerp(_to, u) + Vector3.UP * (sin(u * PI) * HIGH * 0.85 + 0.15)
			var way := (_to - _from) * Vector3(1, 0, 1)
			var pitch := cos(u * PI) * 1.1
			var gone := _jumps == 0 or tail >= 1.0 or way.length() < 0.5
			var turn := Basis(way.normalized().cross(Vector3.UP), PI / 2 - pitch) if not gone else Basis.IDENTITY
			_arc.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * (0.001 if gone else 0.8 * strength() + 0.2)), at))
		if off >= 1.0 or (_jumps == 0 and time > 0.8):
			time = long
	func _exit_tree() -> void:
		if is_instance_valid(player):
			player.visual.position.y = 0.0

## A wide humming top with you on its lid. It draws curls on the ground like a drawing toy; for the last
## second it wobbles more and more, then it throws you off, dizzy.
class Top extends UltProp:
	const LASTS := 6.0
	const PEN := 72
	var _top: Node3D
	var _hum: Array[Node3D] = []
	var _pen: MultiMesh
	var _next := 0
	var _wait := 0.0
	func build() -> void:
		_top = add("top", _shape)
		for i in 2:
			var line := MeshInstance3D.new()
			line.mesh = Fx._once(["slash", 2.5, 130.0, false, -0.06, 0.0], Fx._slash_mesh.bind(2.5, 130.0, false, -0.12, 0.0))
			line.material_override = Toy.flat(Color(CREAM, 0.75 * strength()))
			line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(line)
			_hum.append(line)
		_pen = crowd(white("pen", func():
			var bar := BoxMesh.new()
			bar.size = Vector3(0.09, 0.02, 0.34)
			return bar), PEN, [CREAM], true)
		FriendMark.ring(world, player.global_position, 3.0, cls, 1.4, strength()).follow(player)
		kick(-10.0)
	static func _shape(kit: LevelKit) -> void:
		var stripes := [Color("ff8a5c"), CREAM, Color("4cc3b5"), CREAM]
		kit.lathe([[0.0, 0.0, WOOD], [0.12, 0.2, stripes], [1.05, 0.62, GOLD], [1.32, 0.74, stripes], [1.32, 0.88, GOLD], [1.12, 0.98, CREAM], [0.72, 1.04, WOOD], [0.0, 1.04, WOOD]], 20)
	func act(delta: float) -> void:
		var here := player.global_position
		position = here
		var up := snap(0.0, 0.25)
		var tired := part(LASTS - 1.1, LASTS)
		var fallen := part(LASTS, LASTS + 0.3)
		var tilt := (0.05 + 0.24 * tired) * (1.0 - fallen) + fallen * 1.1
		_top.basis = Basis(Vector3(sin(time * 7.0), 0, cos(time * 7.0)), tilt) * Basis(Vector3.UP, time * (24.0 - 12.0 * tired))
		_top.scale = size_of(up * (1.0 - part(LASTS + 0.35, LASTS + 0.6)))
		if fallen <= 0.0:
			player.visual.position.y = 1.02 * up
			player.visual.rotation.y += delta * (13.0 - 6.0 * tired)
		else:
			player.visual.position.y = lerpf(1.02, 0.0, fallen * fallen)
		if past(LASTS, delta):
			player.visual.squash(0.9)
			FoeLook.dizzy(player, 1.4, 2.7)
			dust(here, CREAM, 10)
		for i in 2:
			_hum[i].visible = fallen <= 0.0 and time > 0.25
			_hum[i].rotation = Vector3(0.08, -time * 11.0 + i * PI, 0)
			_hum[i].position.y = 0.75 + i * 0.5
		_draw_curl(here, delta, fallen <= 0.0)
	## One little line at a time, along a curl around the way you go.
	func _draw_curl(here: Vector3, delta: float, writing: bool) -> void:
		_wait -= delta
		while writing and _wait <= 0.0:
			_wait += 0.032
			var a := time * 9.0
			var at := here + LevelPlan.toward(a) * 0.95 + Vector3.UP * 0.06
			_pen.set_instance_transform(_next, Transform3D(Basis(Vector3.UP, a + PI / 2) * (0.55 + 0.45 * strength()), at))
			_next = (_next + 1) % PEN
			# The oldest ones fade out just ahead of the pen.
			for k in 8:
				var old := (_next + k) % PEN
				var was := _pen.get_instance_transform(old)
				_pen.set_instance_transform(old, Transform3D(was.basis.scaled(Vector3.ONE * 0.8), was.origin))
	func _exit_tree() -> void:
		if is_instance_valid(player):
			player.visual.position.y = 0.0

## A present that rattles, a glove on a spring that fills the screen for a blink, and a spring that then
## hangs limp and has to be reeled in.
class Punch extends UltProp:
	const HIT := 0.55
	const REACH := 8.4
	const COILS := 16
	var _box: Node3D
	var _lid: Node3D
	var _crank: Node3D
	var _fist: Node3D
	var _coils: MultiMesh
	func build() -> void:
		_box = joint(Vector3(0, 0, 1.5))
		add("surprise box", _present, Vector3.ZERO, _box)
		_lid = add("surprise lid", _cover, Vector3(0, 0.62, 0.62), _box)
		_crank = add("surprise crank", _handle, Vector3(0.72, 0.62, 0), _box)
		_fist = add("glove", _glove)
		_coils = crowd(UltBrawler.ring_mesh(), COILS, [TIN, Color("8fa3ba")])
	static func _present(kit: LevelKit) -> void:
		kit.box(Vector3(1.3, 1.3, 1.2), Vector3(0, 0.65, 0), Color("4cc3b5"), 0.08)
		for y: float in [0.1, 1.2]:
			kit.box(Vector3(1.4, 0.2, 1.3), Vector3(0, y, 0), CREAM, 0.05)
		for side: float in [-0.66, 0.66]:
			kit.ball(0.24, Vector3(side, 0.65, 0), GOLD, 10, Vector3(0.3, 1, 1))
	static func _cover(kit: LevelKit) -> void:
		kit.box(Vector3(1.2, 1.1, 0.1), Vector3.ZERO, Color("ff8a5c"), 0.04)
		kit.ball(0.3, Vector3(0, 0, 0.06), CREAM, 10, Vector3(1, 1, 0.3))
	static func _handle(kit: LevelKit) -> void:
		kit.box(Vector3(0.3, 0.1, 0.1), Vector3(0.1, 0, 0), TIN, 0.02)
		kit.box(Vector3(0.1, 0.5, 0.1), Vector3(0.24, 0.2, 0), TIN, 0.02)
		kit.ball(0.13, Vector3(0.34, 0.42, 0), GOLD, 8)
	static func _glove(kit: LevelKit) -> void:
		kit.ball(1.25, Vector3(0, 0, 0.55), Color("ff8a5c"), 16, Vector3(1.05, 0.95, 1.05))
		kit.ball(0.52, Vector3(-0.95, 0.35, 0.35), Color("ffa27c"), 10, Vector3(0.8, 0.85, 1.35))
		kit.at(Vector3(0, 0, -0.9), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.72, 0.0, CREAM], [0.86, 0.1, CREAM], [0.86, 0.5, GOLD], [0.78, 0.56, GOLD]], 14)
		kit.at(Vector3.ZERO)
	func act(delta: float) -> void:
		var out := ease(part(HIT - 0.06, HIT + 0.03), 0.35) * (1.0 - smoothstep(0.0, 1.0, part(0.9, 1.3)))
		var rattle := part(0.2, HIT - 0.06) * float(time < HIT)
		var gone := part(1.5, 1.7)
		_box.scale = size_of(snap(0.0, 0.2) * (1.0 - gone * gone)) * Vector3(1.0 + rattle * 0.08, 1.0 - rattle * 0.14, 1.0)
		_box.rotation = Vector3(sin(time * 61.0), sin(time * 47.0) * 0.6, sin(time * 53.0)) * 0.07 * rattle
		_box.position.z = 1.5 - sin(part(HIT, 0.9) * PI) * 0.35
		_crank.rotation.x = -time * 14.0 if time < HIT else -HIT * 14.0
		_lid.rotation.x = 0.2 * rattle * sin(time * 40.0) - 2.4 * snap(HIT - 0.08, HIT) * (1.0 - part(1.3, 1.42))
		_lid.position = Vector3(0, 0.62, 0.62).lerp(Vector3(0, 1.4, 0.75), float(out > 0.0 or (time > HIT and time < 1.36)))
		_fist.visible = out > 0.02
		var limp := part(0.72, 1.0) * out
		var pressed := sin(part(HIT + 0.02, HIT + 0.2) * PI)
		_fist.scale = Vector3(1.0 + pressed * 0.3, 1.0 + pressed * 0.25, 1.0 - pressed * 0.4) * lerpf(0.35, 1.35 if yours else 1.2, clampf(out * 1.6, 0.0, 1.0))
		_fist.position = Vector3(0, 1.0 - 0.15 * limp, 1.7 + REACH * out)
		_fist.rotation.x = 0.5 * limp
		for i in COILS:
			var u := (i + 0.5) / COILS
			var at := Vector3(0, 0.75 + 0.25 * u - sin(u * PI) * 0.75 * limp, 1.6 + (REACH * out - 0.9) * u)
			_coils.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2 + (0.16 if i % 2 else -0.16)).scaled(Vector3.ONE * (0.95 if out > 0.12 else 0.001)), at))
		if past(HIT, delta):
			kick(26.0)
			shake(0.34)
			dust(to_global(Vector3(0, 0, REACH + 1.5)), CREAM, 14, 0.45)
			_waves()
	## The air in front of the glove: three thin bows running away from it.
	func _waves() -> void:
		for i in 3:
			var bow := MeshInstance3D.new()
			bow.mesh = Fx._once(["bow", i], Fx._slash_mesh.bind(2.4 + i * 0.7, 100.0 - i * 14.0, false, -0.13, 0.0))
			var mat := Toy.flat(Color(CREAM, strength()))
			bow.material_override = mat
			bow.position = Vector3(0, 1.1, REACH + 0.4)
			add_child(bow)
			var tw := bow.create_tween()
			tw.tween_interval(i * 0.05)
			tw.tween_property(bow, "position:z", REACH + 1.8 + i * 0.4, 0.22).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_method(func(a: float): mat.set_shader_parameter("tint", Color(CREAM, a)), strength(), 0.0, 0.24)
			tw.tween_callback(bow.queue_free)
