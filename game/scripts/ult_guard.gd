class_name UltGuard
## The Tin Guard's ultimates: square and solid. A castle, a parade in step, a magnet that comes down.

static func show(id: String, world: Node, player: Player, pos: Vector3, ahead: Vector3) -> void:
	match id:
		"guard":
			player.visual.once("Block_Attack", 0.9)
			UltProp.put(Castle.new(), world, player, "guard", pos, 8.3)
		"guard_parade":
			player.visual.once("1H_Melee_Attack_Chop", 0.9)
			UltProp.put(Parade.new(), world, player, "guard", pos, 3.1, atan2(ahead.x, ahead.z))
			FriendMark.lane(world, pos + ahead * 0.8, pos + ahead * (Ultimates.PARADE + 0.8), 3.9, "guard", 2.2, 1.0 if player.is_local else FriendMark.FRIEND)
		"guard_magnet":
			player.visual.once("Block_Attack", 1.1)
			UltProp.put(Magnet.new(), world, player, "guard", pos, 2.2)
			FriendMark.ring(world, pos, 5.0, "guard", 1.3, 1.0 if player.is_local else FriendMark.FRIEND)

## Toy blocks fall into place around you, the four roofs last. The side toward the camera stays low.
class Castle extends UltProp:
	const WALLS := 16
	const DONE := 0.62
	var _parts: Array[Node3D] = []       # in the order they land
	var _homes: Array[Vector3] = []
	var _roofs := 0                      # where the roofs begin in there
	func build() -> void:
		for n in WALLS:
			var angle := GameCamera.YAW + TAU * (n + 0.5) / WALLS
			var front := cos(angle - GameCamera.YAW) > 0.35
			_land("low wall" if front else "wall %d" % (n % 2), _wall.bind(front, n % 2), LevelPlan.toward(angle) * Ultimates.FORT, angle)
		for a: float in [0.62, -0.62, 2.1, -2.1]:
			_land("tower", _tower, LevelPlan.toward(GameCamera.YAW + PI + a) * (Ultimates.FORT + 0.15), GameCamera.YAW)
		_roofs = _parts.size()
		for a: float in [0.62, -0.62, 2.1, -2.1]:
			_land("roof", _roof, LevelPlan.toward(GameCamera.YAW + PI + a) * (Ultimates.FORT + 0.15) + Vector3.UP * 2.25, GameCamera.YAW)
	func _land(key: String, sculpt: Callable, home: Vector3, yaw: float) -> void:
		var one := add(key, sculpt, home)
		one.rotation.y = yaw
		_parts.append(one)
		_homes.append(home)
	static func _wall(kit: LevelKit, low: bool, odd: int) -> void:
		var one: Color = Color("4fb8ff") if odd else CREAM
		var two: Color = CREAM if odd else Color("2f86d6")
		kit.box(Vector3(1.72, 0.62, 0.66), Vector3(0, 0.31, 0), one, 0.07)
		if low:
			return
		for side: float in [-0.44, 0.44]:
			kit.box(Vector3(0.84, 0.6, 0.62), Vector3(side, 0.93, 0), two, 0.07)
		kit.box(Vector3(0.62, 0.42, 0.6), Vector3(0, 1.44, 0), one, 0.07)
	static func _tower(kit: LevelKit) -> void:
		kit.lathe([[0.0, 0.0, CREAM], [0.86, 0.0, CREAM], [0.86, 0.7, Color("4fb8ff")], [0.8, 0.74, Color("4fb8ff")], [0.8, 1.5, CREAM], [0.92, 1.56, CREAM], [0.92, 2.25, CREAM], [0.0, 2.25, CREAM]], 14)
		kit.box(Vector3(0.3, 0.62, 0.1), Vector3(0, 1.1, 0.79), NAVY, 0.04)
	static func _roof(kit: LevelKit) -> void:
		kit.lathe([[0.0, 0.0, NAVY], [1.12, 0.0, Color("2f86d6")], [1.06, 0.12, Color("2f86d6")], [0.06, 1.5, GOLD], [0.0, 1.5, GOLD]], 14)
		kit.box(Vector3(0.05, 0.8, 0.05), Vector3(0, 1.85, 0), WOOD, 0.01)
		for out: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
			kit.tri(Vector3(0, 2.24, 0), Vector3(0, 1.8, 0), Vector3(0.62, 2.02, 0), GOLD, out)
	func act(delta: float) -> void:
		if time - delta > DONE + 0.3 and time < 7.55:
			return      # it only stands there
		for i in _parts.size():
			var roof := i >= _roofs
			var begin := (0.3 + 0.03 * (i - _roofs)) if roof else 0.018 * i
			var fall := part(begin, begin + 0.3)
			var go := part(7.6 + 0.02 * (_parts.size() - i), 7.85 + 0.02 * (_parts.size() - i))
			_parts[i].visible = fall > 0.0 and go < 1.0
			_parts[i].position = _homes[i] + Vector3.UP * ((1.0 - fall * fall) * 6.0 + sin(go * PI) * 0.9) + _homes[i] * go * 0.12
			var press := sin(part(begin + 0.3, begin + 0.45) * PI) * 0.18
			_parts[i].scale = Vector3(1.0 + press * 0.5, 1.0 - press, 1.0 + press * 0.5) * maxf(1.0 - go * go, 0.001)
		if past(DONE, delta):
			kick(-9.0)
			shake(0.12)
			for i in range(_roofs - 4, _roofs):
				dust(global_position + _homes[i], CREAM, 6, 0.3)

## Nine tin soldiers behind a flag. They move in steps, not smoothly; at the end they salute, and fall over
## one row after the other because their springs have run out.
class Parade extends UltProp:
	const STEPS := 8
	const START := 0.35
	const MARCH := 1.7
	var _men: Array[Node3D] = []
	func build() -> void:
		for i in 9:
			_men.append(add("soldier", _soldier))
		_men.append(add("standard bearer", _bearer))
	static func _soldier(kit: LevelKit) -> void:
		for side: float in [-0.14, 0.14]:
			kit.box(Vector3(0.2, 0.42, 0.24), Vector3(side, 0.21, 0), CREAM, 0.03)
			kit.box(Vector3(0.14, 0.42, 0.2), Vector3(side * 2.6, 0.72, 0), Color("4fb8ff"), 0.03)
		kit.box(Vector3(0.54, 0.54, 0.38), Vector3(0, 0.68, 0), Color("2f86d6"), 0.05)
		kit.box(Vector3(0.56, 0.1, 0.4), Vector3(0, 0.6, 0), GOLD, 0.02)
		kit.box(Vector3(0.12, 0.44, 0.4), Vector3(0, 0.74, 0), CREAM, 0.02)
		kit.ball(0.24, Vector3(0, 1.14, 0), Color("ffd9b0"), 10)
		kit.lathe([[0.25, 1.24, NAVY], [0.23, 1.72, NAVY], [0.0, 1.76, NAVY]], 10)
		kit.box(Vector3(0.2, 0.18, 0.08), Vector3(0, 1.46, 0.23), GOLD, 0.03)
		kit.ball(0.1, Vector3(0, 1.84, 0), CREAM, 7)
		kit.box(Vector3(0.08, 1.1, 0.08), Vector3(0.36, 1.06, 0.14), WOOD, 0.02)
	static func _bearer(kit: LevelKit) -> void:
		_soldier(kit)
		kit.box(Vector3(0.08, 2.9, 0.08), Vector3(-0.38, 1.6, 0.2), WOOD, 0.02)
		kit.ball(0.12, Vector3(-0.38, 3.1, 0.2), GOLD, 8)
		for out: Vector3 in [Vector3.RIGHT, Vector3.LEFT]:
			kit.quad(Vector3(-0.38, 3.0, 0.16), Vector3(-0.38, 2.1, 0.16), Vector3(-0.38, 2.1, -1.0), Vector3(-0.38, 3.0, -1.0), Color("4fb8ff"), out)
			kit.quad(Vector3(-0.38 + out.x * 0.02, 2.7, 0.16), Vector3(-0.38 + out.x * 0.02, 2.4, 0.16), Vector3(-0.38 + out.x * 0.02, 2.4, -1.0), Vector3(-0.38 + out.x * 0.02, 2.7, -1.0), CREAM, out)
	func act(delta: float) -> void:
		var t := part(START, START + MARCH) * STEPS
		var step := floorf(t)
		var into := smoothstep(0.0, 0.7, t - step)
		var front := (step + into) / STEPS * Ultimates.PARADE
		var walking := t > 0.0 and t < STEPS
		for i in _men.size():
			var row := i / 3 if i < 9 else -1
			var spot := Vector3((i % 3 - 1) * 1.12, 0, front - 1.05 * row) if i < 9 else Vector3(0, 0, front + 1.05)
			var falls := part(2.4 + 0.09 * (row + 1), 2.62 + 0.09 * (row + 1))
			_men[i].position = spot + Vector3.UP * (sin(into * PI) * 0.26 if walking else 0.0)
			_men[i].scale = size_of(snap(0.03 * (row + 1), 0.25 + 0.03 * (row + 1)) * (1.0 - part(2.85, 3.05)) * 1.12)
			var lean := (0.13 if int(step) % 2 else -0.13) * float(walking)
			var salute := sin(part(2.08, 2.38) * PI) * -0.2
			_men[i].rotation = Vector3(falls * falls * PI / 2.0 + salute, 0, lean)
		if walking and int(t) != int(part(START, START + MARCH - delta) * STEPS) and int(step) % 2 == 0:
			shake(0.04)
		if past(2.72, delta):
			dust(to_global(Vector3(0, 0, Ultimates.PARADE)), CREAM, 12, 0.35)

## A horseshoe magnet hangs over you while iron filings stream along its field lines. Then it drops, its
## two feet beside you, and everything it held is flung away.
class Magnet extends UltProp:
	const DROP := 0.92
	const LINES := 10
	const EACH := 5
	var _arch: Node3D
	var _iron: MultiMesh
	func build() -> void:
		rotation.y = GameCamera.YAW
		_arch = add("magnet", _magnet)
		_iron = crowd(white("filing", func():
			var bar := BoxMesh.new()
			bar.size = Vector3(0.09, 0.09, 0.46)
			return bar), LINES * EACH, [NAVY, Color("6f86a6"), TIN])
	static func _magnet(kit: LevelKit) -> void:
		var bend := 14
		for i in bend + 1:
			var a := PI * i / bend
			kit.at(Vector3(cos(a) * 1.45, 1.5 + sin(a) * 1.35, 0), Basis(Vector3.BACK, a)).box(Vector3(0.72, 0.4, 0.72), Vector3.ZERO, Color("2f86d6"), 0.05)
		kit.at(Vector3.ZERO)
		for side: float in [-1.45, 1.45]:
			kit.box(Vector3(0.72, 0.9, 0.72), Vector3(side, 1.1, 0), Color("2f86d6"), 0.05)
			kit.box(Vector3(0.78, 0.7, 0.78), Vector3(side, 0.35, 0), TIN, 0.08)
	func act(delta: float) -> void:
		var fall := part(DROP - 0.1, DROP)
		var up := part(1.7, 2.1)
		if time < DROP:
			position = player.global_position
		_arch.position.y = lerpf(3.1 + sin(time * 24.0) * 0.05, 0.0, fall * fall) + up * up * 5.0
		_arch.rotation.z = sin((time - DROP) * 26.0) * 0.1 * (1.0 - part(DROP, 1.6)) * float(time > DROP)
		_arch.scale = size_of(snap(0.0, 0.25) * (1.0 - up * up)) * lerpf(big(), 1.0, fall)
		if past(DROP, delta):
			kick(16.0)
			shake(0.32)
			player.visual.squash(-0.8)
			for side: float in [-1.45, 1.45]:
				dust(to_global(Vector3(side, 0, 0)), CREAM, 12, 0.4)
		_stream()
	## Filings bow outward on their way in, and fly straight out after the drop.
	func _stream() -> void:
		var burst := part(DROP, DROP + 0.4)
		for i in LINES * EACH:
			var line := i / EACH
			var angle := TAU * line / LINES + 0.2
			var out := LevelPlan.toward(angle)
			var k := fposmod(time * 1.5 + float(i % EACH) / EACH + line * 0.13, 1.0)
			var at := _field(out, k)
			var ahead := _field(out, minf(k + 0.05, 1.0)) - at
			var thin := sin(k * PI) * part(0.1, 0.3)
			if burst > 0.0:
				var far := lerpf(1.6, 6.0 - (i % EACH) * 0.7, ease(burst, 0.4))
				at = out.rotated(Vector3.UP, (i % EACH) * 0.12) * far + Vector3.UP * 0.5
				ahead = out
				thin = 1.0 - burst
			if thin <= 0.01 or (not yours and i % 2):
				_iron.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
			else:
				_iron.set_instance_transform(i, Transform3D(Basis.looking_at(ahead.normalized(), Vector3.UP if absf(ahead.normalized().y) < 0.95 else Vector3.RIGHT) * thin, at))
	func _field(out: Vector3, k: float) -> Vector3:
		return out * lerpf(6.5, 1.3, k) + Vector3.UP * (0.3 + 3.0 * k * k + sin(k * PI) * 0.9)
