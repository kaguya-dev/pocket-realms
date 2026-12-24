class_name UltMaker
## The Music Maker's ultimates: soft and round, and they keep out of the fight. A gramophone with its music
## written in the air, a drum with banners, a moon from over the cradle.

const MINT := Color("7ff0cf")
const ROSE := Color("ff9cc4")

static func show(id: String, world: Node, player: Player, pos: Vector3) -> void:
	var strength := 1.0 if player.is_local else FriendMark.FRIEND
	match id:
		"maker":
			player.visual.once("Cheer", 1.2)
			UltProp.put(Concert.new(), world, player, "maker", pos, 8.6)
			FriendMark.ring(world, pos, Ultimates.CONCERT, "maker", 8.0, strength).follow(player)
		"maker_march":
			player.visual.once("Cheer", 1.0)
			var mark := FriendMark.ring(world, pos, Ultimates.CONCERT, "maker", 10.0, strength).follow(player)
			UltProp.put(March.new(), world, player, "maker", pos, 10.5).set("mark", mark)
			for friend: Player in world.players.values():
				friend.visual.add_child(Pennant.new(friend))
		"maker_lullaby":
			player.visual.once("Spellcast_Long", 1.4)
			UltProp.put(Cradle.new(), world, player, "maker", pos, 5.4)
			FriendMark.ring(world, pos, Ultimates.CURTAIN, "maker", 2.0, strength)

static func note(kit: LevelKit, color: Color, pair: bool) -> void:
	for side: float in ([-0.2, 0.2] if pair else [0.0]):
		kit.ball(0.15, Vector3(side - 0.08, 0.0, 0), color, 9, Vector3(1.15, 0.85, 0.6))
		kit.box(Vector3(0.06, 0.62, 0.06), Vector3(side + 0.06, 0.32, 0), color, 0.01)
	if pair:
		kit.box(Vector3(0.46, 0.14, 0.07), Vector3(0.06, 0.6, 0), color, 0.02)
	else:
		kit.box(Vector3(0.24, 0.12, 0.06), Vector3(0.17, 0.56, 0), color, 0.02)

## The horn of a gramophone behind you. Five lines of music unroll around you and the notes ride on them,
## hopping with the beat. At the last bar they fly up and away.
class Concert extends UltProp:
	const LASTS := 8.0
	const NOTES := 9
	var _horn: Node3D
	var _disc: Node3D
	var _staff: MeshInstance3D
	var _notes: Array[Node3D] = []
	func build() -> void:
		_horn = joint(AWAY * 1.9)
		_horn.rotation.y = GameCamera.YAW
		add("gramophone", _case, Vector3.ZERO, _horn)
		_disc = add("record", _record, Vector3(0, 0.82, 0), _horn)
		add("horn", _trumpet, Vector3(0, 1.0, -0.35), _horn)
		_staff = MeshInstance3D.new()
		_staff.mesh = Fx._once(["staff"], _lines)
		_staff.material_override = Toy.flat(Color(1, 1, 1, 0.9 * strength()))
		_staff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_staff)
		for i in NOTES:
			var paint: Color = [UltMaker.MINT, CREAM, UltMaker.ROSE][i % 3]
			_notes.append(add(["note", i % 3, i % 2], UltMaker.note.bind(paint, i % 2 == 0)))
	static func _case(kit: LevelKit) -> void:
		kit.box(Vector3(1.5, 0.7, 1.3), Vector3(0, 0.38, 0), Color("a5644a"), 0.08)
		kit.box(Vector3(1.64, 0.12, 1.44), Vector3(0, 0.76, 0), CREAM, 0.04)
		kit.box(Vector3(0.7, 0.24, 0.06), Vector3(0, 0.38, 0.66), UltMaker.MINT, 0.03)
	static func _record(kit: LevelKit) -> void:
		kit.lathe([[0.0, 0.0, NAVY], [0.6, 0.0, NAVY], [0.6, 0.06, [NAVY, NAVY, Color("565c94")]], [0.2, 0.07, UltMaker.ROSE], [0.0, 0.07, UltMaker.ROSE]], 18)
	static func _trumpet(kit: LevelKit) -> void:
		kit.lathe([[0.09, 0.0, GOLD], [0.09, 0.9, GOLD]], 8)
		var petals := [UltMaker.ROSE, Color("ffc3da")]
		kit.at(Vector3(0, 0.85, 0), Basis(Vector3.RIGHT, 0.95)).lathe([[0.1, 0.0, GOLD], [0.2, 0.5, petals], [0.42, 1.0, petals], [0.95, 1.45, petals], [1.3, 1.55, CREAM], [1.26, 1.62, CREAM], [0.9, 1.5, UltMaker.ROSE.darkened(0.12)], [0.3, 0.9, UltMaker.ROSE.darkened(0.35)], [0.0, 0.8, NAVY]], 16)
		kit.at(Vector3.ZERO)
	## Five thin lines around the toy that rise and fall like a ribbon.
	static func _lines() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for line in 5:
			for i in 72:
				var a := TAU * i / 80.0
				var b := TAU * (i + 1) / 80.0
				for layer in 2:
					var half := 0.05 if layer == 0 else 0.026
					var r := 2.5 + 0.004 * layer
					st.set_color(Color(Fx.INK, 0.7) if layer == 0 else CREAM)
					var one := Concert.on_staff(a, line, r)
					var two := Concert.on_staff(b, line, r)
					for p: Vector3 in [one + Vector3.UP * half, two + Vector3.UP * half, two + Vector3.DOWN * half, one + Vector3.UP * half, two + Vector3.DOWN * half, one + Vector3.DOWN * half]:
						st.add_vertex(p)
		return st.commit()
	static func on_staff(angle: float, line: float, r := 2.5) -> Vector3:
		return LevelPlan.toward(angle) * r + Vector3.UP * (0.55 + line * 0.17 + sin(angle * 3.0) * 0.22)
	func act(delta: float) -> void:
		position = player.global_position
		var beat := absf(sin(time * TAU))
		var leave := part(LASTS, LASTS + 0.5)
		var up := snap(0.0, 0.3) * (1.0 - leave * leave)
		_horn.scale = Vector3(1.0 + 0.05 * beat, 1.0 - 0.06 * beat, 1.0 + 0.05 * beat) * maxf(up, 0.001) * big()
		_disc.rotation.y = time * 5.0
		_staff.rotation.y = time * 0.55
		_staff.scale = Vector3(1.0, 1.0, 1.0) * maxf(ease(part(0.1, 0.5), 0.4) * (1.0 - leave), 0.001)
		for i in NOTES:
			var a := TAU * i / 10.0 + 0.3
			var turn := a + time * 0.55
			var hop := maxf(sin(time * TAU + i * 1.4), 0.0) * 0.16
			var at := Concert.on_staff(a, i % 5).rotated(Vector3.UP, time * 0.55)
			_notes[i].position = at + Vector3.UP * (hop + leave * 3.0) + LevelPlan.toward(turn) * leave * 1.5
			_notes[i].rotation = Vector3(0, GameCamera.YAW, sin(time * 3.0 + i) * 0.15)
			_notes[i].scale = size_of(snap(0.35 + i * 0.05, 0.6 + i * 0.05) * (1.0 - leave * leave) * (1.0 if yours else 0.7))
			_notes[i].visible = yours or i % 2 == 0
		if past(0.3, delta):
			kick(6.0)

## A big drum between two banners. Two sticks beat it in turn, and the seam around you walks one stitch
## further with every beat.
class March extends UltProp:
	const LASTS := 10.0
	const BEAT := 0.5
	var mark: FriendMark
	var _set: Node3D
	var _drum: Node3D
	var _sticks: Array[Node3D] = []
	var _banners: Array[Node3D] = []
	func build() -> void:
		_set = joint(AWAY * 1.9)
		_set.rotation.y = GameCamera.YAW
		_drum = add("bass drum", _skin, Vector3(0, 1.25, 0), _set)
		for side: float in [-1.0, 1.0]:
			_sticks.append(add("beater", _beater, Vector3(side * 1.0, 2.7, 0.75), _set))
			_banners.append(add(["banner", side], _banner.bind(side), Vector3(side * 1.9, 0, -0.2), _set))
	static func _skin(kit: LevelKit) -> void:
		kit.at(Vector3(0, 0, -0.45), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.0, 0.0, CREAM], [1.12, 0.0, GOLD], [1.16, 0.14, [UltMaker.ROSE, CREAM]], [1.16, 0.78, GOLD], [1.12, 0.92, CREAM], [0.34, 0.93, UltMaker.MINT], [0.0, 0.93, UltMaker.MINT]], 18)
		kit.at(Vector3.ZERO)
		for side: float in [-0.7, 0.7]:
			kit.box(Vector3(0.22, 0.5, 0.8), Vector3(side, -1.0, 0), WOOD, 0.05)
	static func _beater(kit: LevelKit) -> void:
		kit.box(Vector3(0.1, 0.1, 1.2), Vector3(0, 0, 0.6), WOOD, 0.03)
		kit.ball(0.22, Vector3.ZERO, CREAM, 10)
	static func _banner(kit: LevelKit, side: float) -> void:
		kit.box(Vector3(0.1, 4.2, 0.1), Vector3(0, 2.1, 0), WOOD, 0.02)
		kit.ball(0.16, Vector3(0, 4.3, 0), GOLD, 8)
		kit.box(Vector3(1.15, 0.09, 0.09), Vector3(side * 0.5, 3.95, 0), WOOD, 0.02)
		for out: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
			var left := side * 0.5 - 0.48
			var right := side * 0.5 + 0.48
			kit.quad(Vector3(left, 3.9, 0), Vector3(right, 3.9, 0), Vector3(right, 2.2, 0), Vector3(left, 2.2, 0), UltMaker.MINT, out)
			kit.quad(Vector3(left, 3.45, out.z * 0.02), Vector3(right, 3.45, out.z * 0.02), Vector3(right, 3.2, out.z * 0.02), Vector3(left, 3.2, out.z * 0.02), CREAM, out)
			kit.tri(Vector3(left, 2.2, 0), Vector3((left + right) / 2.0, 2.2, 0), Vector3(left, 1.8, 0), UltMaker.MINT, out)
			kit.tri(Vector3(right, 2.2, 0), Vector3((left + right) / 2.0, 2.2, 0), Vector3(right, 1.8, 0), UltMaker.MINT, out)
	func act(delta: float) -> void:
		position = player.global_position
		var leave := part(LASTS, LASTS + 0.4)
		_set.scale = size_of(snap(0.0, 0.3) * (1.0 - leave * leave)) * big()
		var t := time / BEAT
		var into := t - floorf(t)
		var thump := exp(-into * 7.0) * float(time > 0.4 and leave <= 0.0)
		_drum.scale = Vector3(1.0 + thump * 0.1, 1.0 + thump * 0.1, 1.0 - thump * 0.25)
		for i in 2:
			var mine := int(t) % 2 == i
			var swing := (exp(-into * 5.0) if mine else 0.0) + (smoothstep(0.7, 1.0, into) * -0.35 if not mine else 0.0)
			_sticks[i].rotation = Vector3(-0.35 + swing * 0.9, (0.45 if i == 0 else -0.45), 0)
			_sticks[i].position.z = 0.95 - swing * 0.3
			_banners[i].rotation.z = sin(time * PI / BEAT + i * PI) * 0.05
		if is_instance_valid(mark):
			mark.rotation.y = (floorf(t) + smoothstep(0.0, 0.35, into)) * FriendMark.step(Ultimates.CONCERT)
		if past(0.4, delta):
			kick(6.0)

## A little flag on the back of everybody who marches along.
class Pennant extends Node3D:
	var _player: Player
	var _time := 0.0
	func _init(player: Player) -> void: _player = player
	func _ready() -> void:
		position = Vector3(0.28, 1.0, -0.5)
		LevelKit.place(self, UltProp.shape("pennant", func(kit: LevelKit):
			kit.box(Vector3(0.05, 1.9, 0.05), Vector3(0, 0.95, 0), UltProp.WOOD, 0.01)
			for out: Vector3 in [Vector3.RIGHT, Vector3.LEFT]:
				kit.tri(Vector3(0, 1.88, 0), Vector3(0, 1.36, 0), Vector3(0, 1.62, -0.8), UltMaker.MINT, out)))
		hide()
	func _process(delta: float) -> void:
		_time += delta
		visible = _player.buffs & Player.MARCH != 0 and not _player.is_down()
		rotation = Vector3(-0.2, sin(_time * 7.0) * 0.25, 0)
		if _time > 11.0:
			queue_free()

## A cradle's mobile: a sleeping moon, stars and clouds on threads, turning slower and slower. Nothing
## shakes, nothing flashes.
class Cradle extends UltProp:
	const LASTS := 5.0
	var _frame: Node3D
	var _hung: Array[Node3D] = []
	var _next := 0.4
	func build() -> void:
		_frame = joint()
		add("mobile", _cross, Vector3.ZERO, _frame)
		for i in 6:
			_hung.append(add(["hung", i % 2], [_star, _cloud][i % 2], LevelPlan.toward(TAU * i / 6.0) * 2.5, _frame))
		_hung.append(add("moon", _moon, Vector3.ZERO, _frame))
	static func _cross(kit: LevelKit) -> void:
		for i in 3:
			kit.at(Vector3.ZERO, Basis(Vector3.UP, i * PI / 3)).box(Vector3(0.12, 0.12, 5.0), Vector3.ZERO, WOOD, 0.03)
		kit.at(Vector3.ZERO).ball(0.24, Vector3.ZERO, CREAM, 10)
		kit.box(Vector3(0.05, 5.0, 0.05), Vector3(0, 2.6, 0), CREAM, 0.01)
	static func _star(kit: LevelKit) -> void:
		kit.box(Vector3(0.03, 1.0, 0.03), Vector3(0, -0.5, 0), CREAM, 0.005)
		for out: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
			for i in 5:
				var a := TAU * i / 5.0
				var tip := Vector3(sin(a), cos(a), 0) * 0.46 + Vector3.DOWN * 1.4
				var middle := Vector3(0, -1.4, out.z * 0.14)
				for side: float in [-1.0, 1.0]:
					var dent := Vector3(sin(a + side * TAU / 10), cos(a + side * TAU / 10), 0) * 0.22 + Vector3.DOWN * 1.4
					kit.tri(tip, dent, middle, Color("ffe08a"), out)
	static func _cloud(kit: LevelKit) -> void:
		kit.box(Vector3(0.03, 0.7, 0.03), Vector3(0, -0.35, 0), CREAM, 0.005)
		for one: Array in [[-0.34, 0.24], [0.0, 0.36], [0.36, 0.26]]:
			kit.ball(one[1], Vector3(one[0], -0.95 + one[1] * 0.3, 0), Color("dfe6ff"), 9, Vector3(1, 0.85, 0.7))
	static func _moon(kit: LevelKit) -> void:
		kit.box(Vector3(0.03, 0.6, 0.03), Vector3(0, -0.3, 0), CREAM, 0.005)
		# Cut from thick card: between a big circle and a smaller one beside it, with a ridge in the middle.
		var steps := 22
		for i in steps:
			var ring := []
			for k: float in [float(i) / steps, float(i + 1) / steps]:
				var a := lerpf(0.72, TAU - 0.72, k)
				var b := lerpf(1.25, TAU - 1.25, k)
				var out := Vector3(cos(a) * 1.25, sin(a) * 1.25 - 1.5, 0)
				var hollow := Vector3(cos(b) * 0.9 + 0.66, sin(b) * 0.88 - 1.5, 0)
				ring.append([out, hollow, out.lerp(hollow, 0.5)])
			for face: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
				var ridge := face * 0.3
				kit.quad(ring[0][0], ring[1][0], ring[1][2] + ridge, ring[0][2] + ridge, Color("ffe08a"), face)
				kit.quad(ring[0][2] + ridge, ring[1][2] + ridge, ring[1][1], ring[0][1], Color("ffd36b"), face)
		kit.ball(0.1, Vector3(-0.72, -1.3, 0.3), NAVY, 8, Vector3(1.6, 0.4, 0.5))
	func act(delta: float) -> void:
		position = player.global_position + AWAY * 0.8
		var come := smoothstep(0.0, 1.0, part(0.0, 0.7))
		var go := part(LASTS - 0.1, LASTS + 0.35)
		_frame.position.y = lerpf(9.5, 5.4, come) + go * go * 4.5
		_frame.scale = size_of(big() * (1.0 - go * go))
		# It runs down like a music box.
		_frame.rotation.y = GameCamera.YAW + 4.2 * (1.0 - pow(1.0 - minf(time / LASTS, 1.0), 2.0))
		for i in _hung.size():
			_hung[i].rotation.z = sin(time * 1.7 + i * 1.1) * 0.09
			_hung[i].rotation.y = GameCamera.YAW - _frame.rotation.y + sin(time * 0.9 + i) * 0.4
		_next -= delta
		if _next <= 0.0 and time < LASTS - 0.8:
			_next = 0.3 if yours else 0.6
			Fx.puff(world, position + LevelPlan.toward(randf() * TAU) * randf_range(1.5, 6.0) + Vector3.UP * randf_range(1.5, 3.2), Color("ffe08a"), 0.09)
