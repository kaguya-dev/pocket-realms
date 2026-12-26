class_name UltTinker
## The Spark Tinker's ultimates: things you build. A battery of rockets, a railway, a tower of tin.

static var bloom := 2.9      ## how wide the fireworks open; smaller while the last battery was a friend's
## What they are made of. No red, orange or pink: those mean danger when they come down.
const PAPER := [Color("fff27a"), Color("7ff0cf"), Color("b9a2ff"), Color("8fd4ff")]

static func show(id: String, world: Node, player: Player, pos: Vector3, aim: Vector3, ahead: Vector3) -> void:
	var strength := 1.0 if player.is_local else FriendMark.FRIEND
	match id:
		"tinker":
			player.visual.once("Use_Item", 0.9)
			UltProp.put(Battery.new(), world, player, "tinker", pos, 3.9).set("goal", pos + aim)
			FriendMark.ring(world, pos + aim, 5.0, "tinker", 3.6, strength)
		"tinker_train":
			player.visual.once("Cheer", 1.0)
			UltProp.put(Express.new(), world, player, "tinker", Ultimates.track(pos, ahead), 3.1, atan2(ahead.x, ahead.z))
		"tinker_coil":
			player.visual.once("Use_Item", 0.8)
			UltProp.put(Tower.new(), world, player, "tinker", pos + aim.limit_length(8.0), 9.7)
			FriendMark.ring(world, pos + aim.limit_length(8.0), Ultimates.COIL, "tinker", 2.2, strength)

## A paper firework where a rocket came down. `kind` picks one of three figures.
static func burst(world: Node, pos: Vector3, size: float, kind: int) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Fx._once(["firework", kind % 12], _figure.bind(kind % 3, kind % 4))
	node.material_override = Toy.shared_flat(Color.WHITE)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)
	node.global_position = pos + Vector3.UP * size * 0.55
	node.global_basis = world.camera.global_basis * 0.1
	var full: Basis = world.camera.global_basis * size
	var tw := node.create_tween()
	tw.tween_property(node, "basis", full.rotated(full.z.normalized(), 0.35), 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "basis", (full * 0.72).rotated(full.z.normalized(), 0.5), 0.22)
	tw.parallel().tween_property(node, "position:y", node.position.y - size * 0.3, 0.22).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "basis", full * 0.01, 0.12)
	tw.tween_callback(node.queue_free)

## Drawn flat, about one metre across: a dandelion, two wreaths, or a pinwheel.
static func _figure(kind: int, paint: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var color: Color = PAPER[paint]
	var other: Color = PAPER[(paint + 1) % 4]
	for layer in 2:
		var grow := 0.028 if layer == 0 else 0.0
		var z := 0.004 * layer
		var tint := func(c: Color) -> Color: return Fx.INK if layer == 0 else c
		match kind:
			0:
				for i in 12:
					var dir := Vector2.from_angle(TAU * i / 12.0)
					var far := 0.5 if i % 2 else 0.4
					_stroke(st, dir * 0.12, dir * far, 0.014 + grow, tint.call(color), z)
					_dot(st, dir * far, 0.052 + grow, tint.call(other if i % 2 else UltProp.CREAM), z + 0.001)
			1:
				for i in 14:
					_dot(st, Vector2.from_angle(TAU * i / 14.0) * 0.46, 0.05 + grow, tint.call(color), z)
				for i in 7:
					_dot(st, Vector2.from_angle(TAU * i / 7.0) * 0.23, 0.045 + grow, tint.call(other), z)
			2:
				for arm in 5:
					for i in 7:
						_dot(st, Vector2.from_angle(TAU * arm / 5.0 + i * 0.2) * (0.1 + i * 0.066), 0.022 + i * 0.005 + grow, tint.call(color if arm % 2 else other), z)
	return st.commit()

static func _dot(st: SurfaceTool, at: Vector2, r: float, color: Color, z: float) -> void:
	for i in 14:
		st.set_color(color)
		for p: Vector2 in [at, at + Vector2.from_angle(TAU * i / 14.0) * r, at + Vector2.from_angle(TAU * (i + 1) / 14.0) * r]:
			st.add_vertex(Vector3(p.x, p.y, z))

static func _stroke(st: SurfaceTool, a: Vector2, b: Vector2, half: float, color: Color, z: float) -> void:
	var side := (b - a).normalized().orthogonal() * half
	st.set_color(color)
	for p: Vector2 in [a - side, b - side, b + side, a - side, b + side, a + side]:
		st.add_vertex(Vector3(p.x, p.y, z))

## A crooked spark from one spot to another: ink around, light inside, gone in a blink.
static func arc(world: Node, from: Vector3, to: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side: Vector3 = (to - from).cross(world.camera.global_basis.z).normalized()
	var spots: Array[Vector3] = []
	var turns := 7
	for i in turns + 1:
		var edge := 0.0 if i == 0 or i == turns else 1.0
		spots.append(from.lerp(to, float(i) / turns) + side * (0.42 if i % 2 else -0.42) * randf_range(0.5, 1.2) * edge)
	for layer in 2:
		var half := 0.21 if layer == 0 else 0.11
		var lift: Vector3 = world.camera.global_basis.z * 0.05 * layer
		st.set_color(Fx.INK if layer == 0 else Color("fff27a"))
		for i in turns:
			var a := spots[i] + lift
			var b := spots[i + 1] + lift
			var wide := side * half * (1.0 - 0.5 * float(i) / turns)
			for p: Vector3 in [a - wide, b - wide, b + wide, a - wide, b + wide, a + wide]:
				st.add_vertex(p)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = Toy.shared_flat(Color.WHITE)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)
	var tw := node.create_tween()
	tw.tween_interval(0.1)
	tw.tween_property(node, "visible", false, 0.0)
	tw.tween_interval(0.04)
	tw.tween_property(node, "visible", true, 0.0)
	tw.tween_interval(0.09)
	tw.tween_callback(node.queue_free)

## The little rocket itself, nose down, as Shot shows it.
static func rocket() -> Mesh:
	return UltProp.shape("rocket", func(kit: LevelKit):
		kit.lathe([[0.0, -0.62, Color("fff27a")], [0.17, -0.26, UltProp.CREAM], [0.17, 0.3, Color("4cc3b5")], [0.12, 0.42, Color("4cc3b5")], [0.0, 0.42, UltProp.NAVY]], 10)
		for i in 3:
			var out := LevelPlan.toward(TAU * i / 3.0)
			kit.box(Vector3(0.06, 0.34, 0.06), out * 0.22 + Vector3.UP * 0.3, UltProp.NAVY, 0.01)
		kit.box(Vector3(0.05, 0.8, 0.05), Vector3(0, 0.75, 0), UltProp.WOOD, 0.01))

## A crate full of launching tubes behind you. The rockets hiss up one by one, come down where you pointed,
## and one last flower opens high above the place.
class Battery extends UltProp:
	const SHOTS := 9
	var goal := Vector3.ZERO
	var _crate: Node3D
	var _rockets: Array[Node3D] = []
	func build() -> void:
		UltTinker.bloom = 2.9 if yours else 1.9
		_crate = add("battery", _tubes, AWAY * 1.7 + RIGHT * 0.5)
		_crate.rotation.y = GameCamera.YAW
		for i in SHOTS:
			var one := LevelKit.place(self, UltTinker.rocket(), _crate.position)
			one.rotation.x = PI
			_rockets.append(one)
	static func _tubes(kit: LevelKit) -> void:
		kit.box(Vector3(1.7, 0.5, 1.3), Vector3(0, 0.25, 0), WOOD, 0.06)
		for i in 9:
			var at := Vector3((i % 3 - 1) * 0.5, 0.45, (i / 3 - 1) * 0.38)
			kit.lathe([[0.18, 0.0, [CREAM, Color("4cc3b5")][i % 2]], [0.18, 0.75, NAVY], [0.12, 0.75, NAVY], [0.12, 0.5, NAVY], [0.0, 0.5, NAVY]], 9, at)
		kit.box(Vector3(1.2, 0.3, 0.06), Vector3(0, 0.25, 0.66), Color("fff27a"), 0.02)
	func act(delta: float) -> void:
		_crate.scale = size_of(snap(0.0, 0.22) * (1.0 - part(3.2, 3.45))) * big()
		var kicks := 0.0
		for i in SHOTS:
			var begin := 0.12 + i * 0.14
			var fly := part(begin, begin + 0.5)
			var tube := Vector3((i % 3 - 1) * 0.5, 1.1, (i / 3 - 1) * 0.38).rotated(Vector3.UP, GameCamera.YAW) * big()
			_rockets[i].visible = fly > 0.0 and fly < 1.0
			_rockets[i].position = _crate.position + tube + Vector3.UP * fly * fly * 13.0 + LevelPlan.toward(i * 2.4) * fly * 0.8
			kicks = maxf(kicks, sin(part(begin, begin + 0.12) * PI))
			if _rockets[i].visible and (yours or i % 2 == 0):
				Fx.puff(world, _rockets[i].global_position + Vector3.DOWN * 0.6, CREAM, 0.13)
		_crate.scale.y *= 1.0 - kicks * 0.14
		if past(3.3, delta):
			UltTinker.burst(world, goal + Vector3.UP * 3.2, 3.9 if yours else 2.6, 4)
			kick(10.0)

## The rails are laid sleeper by sleeper between two cardboard tunnels, the train runs from one into the
## other blowing smoke rings, and the set folds itself away.
class Express extends UltProp:
	const HALF := Ultimates.TRACK / 2.0
	const PIECES := 13
	const GO := 0.55
	const RUN := 1.3
	var _rails: Array[Node3D] = []
	var _hills: Array[Node3D] = []
	var _cars: Array[Node3D] = []
	var _tall := 1.0             # lower when the tunnel would stand between you and the camera
	var _key: Node3D
	var _smoke := 0.0
	func build() -> void:
		_tall = 0.66 if basis.z.dot(AWAY) < -0.5 else 1.0
		# Seen from the side a tunnel is only a slab of card, so both mouths turn a little to the camera.
		var eye := basis.inverse() * -AWAY
		var turn := clampf((Vector3.BACK if eye.z >= 0.0 else Vector3.FORWARD).signed_angle_to(eye, Vector3.UP) * 0.45, -0.6, 0.6)
		for i in PIECES:
			_rails.append(add("rails", _piece, Vector3(0, 0, -HALF + 1.0 + i * 2.0)))
		for side: float in [-1.0, 1.0]:
			_hills.append(add("tunnel", _tunnel, Vector3(0, 0, side * (HALF - 0.4))))
			_hills[-1].rotation.y = turn
		for i in 4:
			var paint: Color = [Color("fff27a"), Color("4cc3b5"), CREAM, Color("8f9ff0")][i]
			_cars.append(add("engine", _engine) if i == 0 else add(["wagon", i], _wagon.bind(paint)))
			var sculpted := CraftThings.dyed("toy_ult_wagon", paint)
			if i > 0 and sculpted: _cars[i].mesh = sculpted
		_key = Toy.wind_up_key(GOLD)
		_key.position = Vector3(0, 1.5, -1.95)
		_key.scale = Vector3.ONE * 2.0
		_cars[0].add_child(_key)
	static func _piece(kit: LevelKit) -> void:
		for side: float in [-0.6, 0.6]:
			kit.box(Vector3(0.11, 0.12, 2.0), Vector3(side, 0.14, 0), TIN, 0.02)
		for z: float in [-0.66, 0.0, 0.66]:
			kit.box(Vector3(1.7, 0.09, 0.28), Vector3(0, 0.05, z), WOOD, 0.02)
	## A round hill cut out of card with a dark arch in it.
	static func _tunnel(kit: LevelKit) -> void:
		var steps := 16
		for i in steps:
			for z: float in [-0.35, 0.35]:
				var a := PI * i / steps
				var b := PI * (i + 1) / steps
				var hole := Vector3(1.25, 2.2, 0)
				var hill := Vector3(2.5, 3.3, 0)
				var p := func(angle: float, size: Vector3) -> Vector3: return Vector3(cos(angle) * size.x, sin(angle) * size.y, z)
				kit.quad(p.call(a, hole), p.call(b, hole), p.call(b, hill), p.call(a, hill), [Color("4cc3b5"), Color("43b0a3")][i % 2], Vector3(0, 0, z))
				kit.quad(p.call(a, hole * 0.99), p.call(b, hole * 0.99), p.call(b, hole * 1.12), p.call(a, hole * 1.12), CREAM, Vector3(0, 0, z))
				kit.tri(Vector3(0, 0, z * 0.2), p.call(a, hole) * Vector3(1, 1, 0.2), p.call(b, hole) * Vector3(1, 1, 0.2), NAVY, Vector3(0, 0, z))
			var one := Vector3(cos(PI * i / steps) * 2.5, sin(PI * i / steps) * 3.3, 0)
			var two := Vector3(cos(PI * (i + 1) / steps) * 2.5, sin(PI * (i + 1) / steps) * 3.3, 0)
			kit.quad(one + Vector3.BACK * 0.35, two + Vector3.BACK * 0.35, two + Vector3.FORWARD * 0.35, one + Vector3.FORWARD * 0.35, CREAM, one + two)
	static func _wheels(kit: LevelKit) -> void:
		for z: float in [-0.75, 0.75]:
			for side: float in [-1.0, 1.0]:
				kit.at(Vector3(side * 0.6, 0.42, z), Basis(Vector3.BACK, -side * PI / 2)).post(0.38, 0.2, Vector3.ZERO, GOLD, 12)
		kit.at(Vector3.ZERO)
	static func _engine(kit: LevelKit) -> void:
		_wheels(kit)
		kit.box(Vector3(1.4, 0.3, 2.6), Vector3(0, 0.68, 0), NAVY)
		kit.box(Vector3(1.35, 1.4, 0.95), Vector3(0, 1.45, -0.75), Color("4cc3b5"), 0.08)
		kit.box(Vector3(1.6, 0.2, 1.2), Vector3(0, 2.22, -0.75), CREAM)
		kit.at(Vector3(0, 1.34, -0.2), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.58, 0.0, Color("fff27a")], [0.58, 0.5, CREAM], [0.58, 0.66, Color("fff27a")], [0.58, 1.4, NAVY], [0.5, 1.6, NAVY], [0.0, 1.6, NAVY]], 14)
		kit.at(Vector3.ZERO).lathe([[0.16, 1.8, NAVY], [0.16, 2.2, NAVY], [0.32, 2.55, CREAM], [0.2, 2.55, NAVY], [0.0, 2.4, NAVY]], 10, Vector3(0, 0, 0.85))
		kit.ball(0.2, Vector3(0, 1.34, 1.46), CREAM, 10)
		for side: float in [-0.35, 0.35]:
			kit.at(Vector3(side, 0.4, 1.5), Basis(Vector3.UP, side)).box(Vector3(0.8, 0.36, 0.14), Vector3.ZERO, CREAM, 0.04)
		kit.at(Vector3.ZERO)
	static func _wagon(kit: LevelKit, color: Color) -> void:
		_wheels(kit)
		kit.box(Vector3(1.35, 0.8, 2.1), Vector3(0, 1.05, 0), color, 0.08)
		kit.box(Vector3(1.45, 0.14, 2.2), Vector3(0, 1.45, 0), CREAM, 0.04)
		for i in 3:
			kit.ball(0.34, Vector3(-0.2 + 0.2 * i, 1.68, 0.6 - 0.6 * i), [Color("fff27a"), Color("8fd4ff"), Color("b9a2ff")][i], 9)
	func act(delta: float) -> void:
		for i in PIECES:
			var down := snap(0.02 * i, 0.02 * i + 0.16) * (1.0 - part(gone(i * 2.0 + 2.0), gone(i * 2.0 + 2.0) + 0.14))
			_rails[i].scale = Vector3(maxf(down, 0.001), maxf(down, 0.001), 1.0)
			_rails[i].visible = down > 0.01
		for i in 2:
			var fold := part(gone(26.0 * i + 1.0), gone(26.0 * i + 1.0) + 0.25)
			var up := snap(0.05 + 0.15 * i, 0.35 + 0.15 * i) * (1.0 - fold * fold)
			_hills[i].scale = Vector3(1.0, maxf(up * _tall, 0.001), 1.0)
			_hills[i].visible = up > 0.01
		var front := -HALF + Ultimates.TRACK * (time - GO) / RUN
		for i in 4:
			var z := front - i * 2.6
			_cars[i].visible = z > -HALF + 1.0 and z < HALF - 1.2
			_cars[i].position = Vector3(0, absf(sin(time * 24.0 + i * 1.3)) * 0.09, z)
			_cars[i].rotation.z = sin(time * 19.0 + i * 1.7) * 0.05
		_key.rotation.z += delta * 14.0
		if _cars[0].visible:
			shake(0.1)
			_smoke -= delta
			if _smoke <= 0.0:
				_smoke = 0.13
				_smoke_ring(to_global(_cars[0].position + Vector3(0, 2.8, 0.85)))
		if past(GO, delta):
			kick(12.0)
	## When the last wagon has left this spot, in metres from the start: everything folds up behind the train.
	static func gone(along: float) -> float: return GO + RUN * (along + 9.0) / Ultimates.TRACK
	func _smoke_ring(at: Vector3) -> void:
		var one := MeshInstance3D.new()
		one.mesh = UltBrawler.ring_mesh()
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(one)
		one.global_position = at
		one.scale = Vector3.ONE * 0.6
		var tw := one.create_tween().set_parallel()
		tw.tween_property(one, "position:y", at.y + 1.6, 0.6).set_ease(Tween.EASE_OUT)
		tw.tween_property(one, "scale", Vector3(1.5, 0.7, 1.5) * big(), 0.4)
		tw.tween_property(one, "scale", Vector3.ONE * 0.01, 0.2).set_delay(0.42)
		tw.chain().tween_callback(one.queue_free)

## Three pieces of tin click onto each other and a glass ball lights up on top. The lamps around its foot
## show how much is left; when the last one is out the tower sags.
class Tower extends UltProp:
	const LASTS := 9.05
	const LAMPS := 6
	var _floors: Array[Node3D] = []
	var _ball: Node3D
	var _lamps: Array[Node3D] = []
	func build() -> void:
		rotation.y = GameCamera.YAW
		for i in 3:
			_floors.append(add(["tower", i], [_foot, _coil, _neck][i]))
		_ball = add("tower ball", _globe)
		_ball.material_override = LevelKit.tinted(false, 0.0, 0.55)
		for i in LAMPS:
			var lamp := MeshInstance3D.new()
			lamp.mesh = Fx._once(["lamp", 0.13], func(): return Fx.ball(0.13, null))
			lamp.material_override = Toy.shared_flat(Color("fffbd0"))
			lamp.position = LevelPlan.toward(TAU * (i + 0.5) / LAMPS) * 0.98 + Vector3.UP * 0.28
			add_child(lamp)
			_lamps.append(lamp)
	static func _foot(kit: LevelKit) -> void:
		kit.lathe([[1.0, 0.0, NAVY], [1.0, 0.14, Color("fff27a")], [0.92, 0.4, NAVY], [0.6, 0.5, TIN], [0.5, 0.62, TIN], [0.0, 0.62, TIN]], 14)
	static func _coil(kit: LevelKit) -> void:
		var rows := [[0.3, 0.6, TIN]]
		for i in 5:
			rows.append_array([[0.52 - i * 0.03, 0.66 + i * 0.2, Color("d9a05c")], [0.52 - i * 0.03, 0.78 + i * 0.2, NAVY], [0.34, 0.8 + i * 0.2, NAVY]])
		kit.lathe(rows, 14)
	static func _neck(kit: LevelKit) -> void:
		kit.lathe([[0.3, 1.6, TIN], [0.22, 2.1, TIN], [0.62, 2.16, Color("fff27a")], [0.62, 2.28, NAVY], [0.0, 2.3, NAVY]], 14)
	static func _globe(kit: LevelKit) -> void:
		kit.ball(0.5, Vector3.ZERO, Color("fff27a"), 14)
		kit.at(Vector3.ZERO, Basis(Vector3.RIGHT, 0.5)).lathe([[0.66, -0.05, TIN], [0.72, 0.0, TIN], [0.66, 0.05, TIN], [0.6, 0.0, TIN], [0.66, -0.05, TIN]], 16)
	func act(delta: float) -> void:
		var sag := part(LASTS, LASTS + 0.35)
		for i in 3:
			var fall := part(0.1 * i, 0.1 * i + 0.16)
			_floors[i].visible = fall > 0.0
			_floors[i].position.y = (1.0 - fall * fall) * 3.0
		_ball.scale = size_of(snap(0.36, 0.55) * (1.0 + 0.09 * sin(time * 13.0)) * (1.0 - 0.5 * sag))
		_ball.position = Vector3(0, 2.76, 0)
		_ball.rotation.y = time * 5.0
		scale = Vector3(1.0 + sag * 0.12, 1.0 - sag * 0.45, 1.0 + sag * 0.12) * maxf(1.0 - part(LASTS + 0.4, LASTS + 0.6), 0.001)
		rotation.z = sag * 0.25
		for i in LAMPS:
			_lamps[i].visible = time > 0.4 and time < LASTS - (LAMPS - 1 - i) * (LASTS - 0.5) / LAMPS
		if past(0.36, delta):
			kick(8.0)
			dust(global_position, CREAM, 8, 0.3)
