class_name ArcherFx
## How the Archer's rubber band and ultimates look. Only looks; the rules are in ArcherRules and ArcherUlts.

const GREEN := Color("5fd08a")
const BAND := Color("fff0d8")
const WOOD := Color("c98a4e")

static func on_event(world: Node, kind: String, d: Array) -> void:
	match kind:
		"archer_band": world.add_child(Band.new(d[0], d[1], d[2]))
		"archer_twang":
			for band in world.get_tree().get_nodes_in_group("archer_bands"):
				if band.position.distance_to(d[0]) < 0.5:
					band.snap(d[1])
		"archer_stop":
			for flyer in world.get_tree().get_nodes_in_group("archer_plungers"):
				flyer.land(d[0])
		"archer_mark":
			if world.enemies.has(d[0]):
				Target.hang(world.enemies[d[0]], d[1])
		"archer_splinter": splinter(world, d[0], d[1])

## Called for every ultimate of the class. `aim` as the host got it.
static func show(id: String, world: Node, player: Player, pos: Vector3, aim: Vector3, ahead: Vector3) -> void:
	var strength := 1.0 if player.is_local else FriendMark.FRIEND
	match id:
		"archer":
			player.visual.once("2H_Ranged_Shoot", 0.9)
			FriendMark.lane(world, pos + ahead, pos + ahead * ArcherUlts.FLY, ArcherUlts.WIDE, "archer", 1.6, strength)
			world.add_child(Plunger.new(pos, ahead, player))
		"archer_target":
			player.visual.once("1H_Ranged_Shoot", 0.7)
		"archer_pegs":
			player.visual.once("Spellcast_Raise", 0.8)
			world.add_child(Pegs.new(pos + aim.limit_length(ArcherUlts.THROW)))

## A stretched tube of rubber between two points of `on`.
static func band_between(node: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var up := (b - a).normalized()
	var right := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized()
	node.transform = Transform3D(Basis(right, b - a, right.cross(up)), (a + b) / 2.0)

static func band(on: Node3D, color: Color, thick := 0.05) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Fx._once(["archer_band", thick], func():
		var tube := CylinderMesh.new()
		tube.top_radius = thick
		tube.bottom_radius = thick
		tube.height = 1.0
		tube.radial_segments = 7
		tube.rings = 0
		return tube)
	node.material_override = Toy.solid(color, 0.3)
	on.add_child(node)
	return node

static func peg_mesh(height: float) -> Mesh:
	return Fx._once(["archer_peg", height], func():
		return CraftThings.dressed(LevelKit.new().lathe([[0.0, 0.0, WOOD], [0.2, 0.0, WOOD], [0.15, 0.12, WOOD.lightened(0.15)], [0.13, height - 0.22, WOOD.lightened(0.15)], [0.21, height - 0.16, GREEN], [0.24, height - 0.06, GREEN.lightened(0.15)], [0.15, height + 0.04, GREEN.lightened(0.3)], [0.0, height + 0.06, GREEN.lightened(0.3)]], 12).mesh()))

static func splinter(world: Node, from: Vector3, to: Vector3) -> void:
	var node := band(world, ArcherDart.GOLD, 0.04)
	band_between(node, from + Vector3.UP * 1.1, to + Vector3.UP * 0.9)
	var tw := node.create_tween()
	tw.tween_interval(0.07)
	tw.tween_property(node, "scale", Vector3(0.1, node.scale.y, 0.1), 0.1)
	tw.tween_callback(node.queue_free)

## Two short pegs with a rubber band between them, low over the floor.
class Band extends Node3D:
	var _long := 1.0
	var _time := 0.0
	var _snapped := -1.0
	var _stays := false
	var _strips: Array[MeshInstance3D] = []
	func _init(pos: Vector3, yaw: float, long: float) -> void:
		position = pos
		rotation.y = yaw
		_long = long
		add_to_group("archer_bands")
	func _ready() -> void:
		for side: float in [-1.0, 1.0]:
			LevelKit.place(self, ArcherFx.peg_mesh(0.62), Vector3(side * 1.35, 0, 0))
			for up in 2:
				_strips.append(ArcherFx.band(self, ArcherFx.GREEN if up else ArcherFx.BAND, 0.045))
		scale = Vector3.ONE * 0.05
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func snap(stays: bool) -> void:
		_stays = stays
		if _snapped < 0.0:
			_snapped = 0.0
			Fx.dust(get_parent(), global_position, Color("fff0d2"), 8, 0.3)
	func _process(delta: float) -> void:
		_time += delta
		var out := sin(_time * 9.0) * 0.03
		if _snapped >= 0.0:
			_snapped += delta
			out = sin(_snapped * 45.0) * 0.8 * maxf(1.0 - _snapped / 0.35, 0.0)
		for i in 4:
			var tip := Vector3(-1.35 if i < 2 else 1.35, 0.42 - 0.16 * (i % 2), 0)
			ArcherFx.band_between(_strips[i], tip, Vector3(0, tip.y, out))
		if _snapped > 0.4 and _stays:
			_snapped = -1.0
		if _time > _long or _snapped > 0.4:
			Fx.dust(get_parent(), global_position, Color("fff0d2"), 6, 0.25)
			queue_free()

## A target board hung on an enemy. It turns to the camera, swings when hit, and drops off at the end.
class Target extends Node3D:
	var _until := 0.0
	var _time := 0.0
	var _enemy: Enemy
	var _hp := 0.0
	var _kick := 0.0
	static func hang(enemy: Enemy, seconds: float) -> void:
		var old := enemy.get_node_or_null("ArcherTarget")
		if old:
			old.name = "Old"
			old.queue_free()
		var board := Target.new()
		board.name = "ArcherTarget"
		board._until = seconds
		board._enemy = enemy
		enemy.add_child(board)
	func _ready() -> void:
		var kit := LevelKit.new().at(Vector3.ZERO, Basis(Vector3.RIGHT, PI / 2.0))
		var rows := [[0.0, 0.0, ArcherFx.WOOD], [0.86, 0.0, ArcherFx.WOOD], [0.86, 0.12, ArcherFx.WOOD.lightened(0.1)]]
		for ring in [[0.78, ArcherFx.GREEN], [0.56, Color("fff0d8")], [0.36, ArcherFx.GREEN], [0.16, ArcherDart.GOLD]]:
			rows.append([ring[0], 0.13, ring[1]])
		rows.append([0.0, 0.13, ArcherDart.GOLD])
		kit.lathe(rows, 28).node(self)
		_hp = _enemy.hp
		scale = Vector3.ONE * 0.01
		create_tween().tween_property(self, "scale", Vector3.ONE * (1.0 if _enemy.body_radius < 1.0 else 1.5), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func _process(delta: float) -> void:
		_time += delta
		_kick = move_toward(_kick, 0.0, delta * 2.5)
		if _enemy.hp < _hp:
			_kick = 1.0
		_hp = _enemy.hp
		position = Vector3(0, 2.6 + _enemy.body_radius * 1.6 + sin(_time * 3.0) * 0.06, 0)
		var cam := get_viewport().get_camera_3d()
		if cam:
			global_rotation = Vector3(cam.global_rotation.x, cam.global_rotation.y, sin(_time * 18.0) * 0.4 * _kick + sin(_time * 2.2) * 0.06)
		if _time > _until or _enemy.is_dead():
			Fx.dust(_enemy.get_parent(), global_position, Color("fff0d2"), 8, 0.3)
			queue_free()

## The giant plunger. The archer pulls it back on a band as wide as a door, then it goes.
class Plunger extends Node3D:
	var _dir: Vector3
	var _from: Vector3
	var _yours := true
	var _time := 0.0
	var _stuck := -1.0
	var _tool: Node3D
	var _strips: Array[MeshInstance3D] = []
	var _posts: Array[Node3D] = []
	const OVER := 3.3            ## it is drawn over the head, so the toy never stands inside the cup
	func _init(pos: Vector3, dir: Vector3, player: Player) -> void:
		_from = pos
		_dir = dir
		_yours = player.is_local
		position = pos
		rotation.y = atan2(dir.x, dir.z)
		add_to_group("archer_plungers")
	static func shape() -> Mesh:
		return Fx._once(["archer_plunger"], func():
			var kit := LevelKit.new().at(Vector3.ZERO, Basis(Vector3.RIGHT, PI / 2.0))
			var cup := ArcherFx.GREEN
			kit.lathe([[0.0, -2.5, ArcherFx.WOOD], [0.17, -2.5, ArcherFx.WOOD], [0.2, -2.38, ArcherFx.WOOD.lightened(0.1)], [0.15, -2.2, ArcherFx.WOOD.lightened(0.1)], [0.15, 0.0, ArcherFx.WOOD.lightened(0.1)]], 12)
			kit.lathe([[0.15, -0.15, cup.darkened(0.2)], [0.34, -0.1, cup.darkened(0.12)], [0.4, 0.05, cup], [0.62, 0.2, cup], [1.05, 0.55, cup], [1.2, 0.9, cup.lightened(0.12)], [1.3, 1.0, cup.lightened(0.25)], [1.22, 1.1, cup.lightened(0.3)], [0.95, 0.9, cup.darkened(0.4)], [0.3, 0.4, cup.darkened(0.5)], [0.0, 0.35, cup.darkened(0.5)]], 26)
			return CraftThings.dressed(kit.mesh()))
	func _ready() -> void:
		_tool = LevelKit.place(self, shape(), Vector3(0, OVER, 0.4))
		for side: float in [-1.0, 1.0]:
			var post := LevelKit.place(self, ArcherFx.peg_mesh(OVER + 0.4), Vector3(side * 1.75, 0, 1.1))
			post.scale = Vector3(1.4, 0.05, 1.4)
			post.create_tween().tween_property(post, "scale:y", 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_posts.append(post)
			_strips.append(ArcherFx.band(self, ArcherFx.BAND, 0.09))
	func land(at: Vector3) -> void:
		if _stuck < 0.0:
			_stuck = 0.0
			_tool.top_level = true
			_tool.global_position = at + Vector3.UP * 1.1
			_tool.rotation = Vector3(0.95, atan2(_dir.x, _dir.z), 0)
			FriendMark.ring(get_parent(), at, ArcherUlts.STICK, "archer", ArcherUlts.HELD, 1.0 if _yours else FriendMark.FRIEND)
			Fx.dust(get_parent(), at, Color("fff0d2"), 18, 0.55)
			get_parent().camera.shake(0.18 if _yours else 0.05)
			_tool.scale = Vector3(1.25, 1.25, 0.7)
			_tool.create_tween().tween_property(_tool, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	func _process(delta: float) -> void:
		_time += delta
		if _stuck >= 0.0:
			_stuck += delta
			_tool.rotation.z = sin(_stuck * 9.0) * 0.12 * maxf(1.0 - _stuck, 0.2)
			if _stuck > ArcherUlts.HELD:
				Fx.dust(get_parent(), _tool.global_position, Color("fff0d2"), 14, 0.45)
				queue_free()
		elif _time < ArcherUlts.WIND:
			_tool.position.z = 0.4 - ease(_time / ArcherUlts.WIND, 0.4) * 1.7
		else:
			var gone := (_time - ArcherUlts.WIND) / ArcherUlts.FLIGHT
			_tool.position.z = lerpf(-1.3, ArcherUlts.FLY, minf(gone, 1.0))
			_tool.position.y = lerpf(OVER, 1.25, minf(gone * 4.0, 1.0))
			_tool.rotation.z += delta * 7.0
			if gone > 1.6:
				queue_free()
		var at := Vector3(0, OVER, _tool.position.z - 1.9) if _time < ArcherUlts.WIND + 0.05 else Vector3(0, OVER, 1.1 + sin(_time * 50.0) * 0.5 * maxf(1.0 - (_time - ArcherUlts.WIND) * 2.5, 0.0))
		var away := clampf(1.0 - (_time - ArcherUlts.WIND - 0.5) * 5.0, 0.0, 1.0)
		for i in 2:
			_posts[i].visible = away > 0.0
			_strips[i].visible = away > 0.0
			if away < 1.0:
				_posts[i].scale = Vector3(1.4, maxf(away, 0.02), 1.4)
			ArcherFx.band_between(_strips[i], Vector3(-1.75 if i == 0 else 1.75, OVER * away, 1.1), at * Vector3(1, away, 1) + Vector3.UP * 0.01)

## Six pegs and the rubber bands between them, wound into a star.
class Pegs extends Node3D:
	const MANY := 6
	var _time := 0.0
	var _next := 0.0
	var _strips := []            # [node, from, to, kick]
	func _init(pos: Vector3) -> void:
		position = pos
	func _ready() -> void:
		var spots := range(MANY).map(func(i): return LevelPlan.toward(TAU * i / MANY) * ArcherUlts.BOARD)
		for i in MANY:
			var peg := LevelKit.place(self, ArcherFx.peg_mesh(1.7), spots[i] + Vector3.DOWN * 1.8)
			var tw := peg.create_tween()
			tw.tween_interval(i * 0.05)
			tw.tween_property(peg, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(ArcherUlts.BOUNCING - 0.3 - i * 0.05)
			tw.tween_property(peg, "position:y", -1.9, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		for i in MANY:
			for step in [1, 2]:
				_strips.append([ArcherFx.band(self, ArcherFx.GREEN if step == 1 else ArcherFx.BAND, 0.06 if step == 1 else 0.045), spots[i], spots[(i + step) % MANY], 0.0, 1.25 if step == 1 else 0.7])
				_strips[-1][0].visible = false
	func _process(delta: float) -> void:
		_time += delta
		if _time > ArcherUlts.BOUNCING + 0.35:
			queue_free()
			return
		_next -= delta
		if _next <= 0.0 and _time > 0.4:
			_next = 0.11
			_strips.pick_random()[3] = 1.0
		for i in _strips.size():
			var strip: Array = _strips[i]
			strip[3] = move_toward(strip[3], 0.0, delta * 3.0)
			strip[0].visible = _time > 0.3 + i * 0.03 and _time < ArcherUlts.BOUNCING
			var mid: Vector3 = (strip[1] + strip[2]) / 2.0
			var out: Vector3 = mid.normalized() * sin(_time * 42.0) * 0.4 * strip[3]
			ArcherFx.band_between(strip[0], strip[1] + Vector3.UP * strip[4] + out * 0.3, strip[2] + Vector3.UP * strip[4] + out * 0.3)
