class_name UltFx
## How ultimates look. Purely cosmetic.

static func show(world: Node, player: Player, id: String, pos: Vector3, aim: Vector3) -> void:
	var color := Color(GameData.classes()[GameData.ult_class(id)].color)
	var ahead := aim.normalized() if aim.length() > 0.1 else LevelPlan.toward(player.visual.rotation.y)
	Fx.star(world, world.bent(pos) + Vector3.UP * 1.4, 5.0, color)
	splash(world, pos, color)
	if not player.is_local:      # your own is written across the screen
		Fx.pop_text(world, world.bent(pos) + Vector3.UP, TranslationServer.translate(GameData.ultimate(id).name) + "!", color.lightened(0.3), 92)
	world.camera.punch(18.0)
	match id:
		"guard":
			player.visual.once("Block_Attack", 0.7)
			world.add_child(Fortress.new(pos))
		"guard_parade":
			player.visual.once("Cheer", 1.0)
			world.add_child(Parade.new(pos, ahead))
		"guard_magnet":
			player.visual.once("Spellcast_Raise", 1.0)
			world.add_child(Magnet.new(player))
		"brawler": player.visual.once("Jump_Start", 0.25)
		"brawler_top": world.add_child(Top.new(player))
		"brawler_punch":
			player.visual.once("Block_Attack", 0.8)
			world.add_child(Punch.new(pos, ahead))
		"tinker":
			player.visual.once("Spellcast_Raise", 0.9)
			Fx.ring(world, pos + aim, 5.0, color)
		"tinker_train":
			player.visual.once("Cheer", 1.0)
			world.add_child(Train.new(pos + aim, ahead))
		"tinker_coil":
			player.visual.once("Spellcast_Raise", 0.8)
			world.add_child(Tower.new(pos + aim.limit_length(8.0)))
		"puppet":
			player.visual.once("Spellcast_Long", 0.8)
			for side in [-1.0, 1.0]:
				world.add_child(Shadow.new(player, side))
		"puppet_curtain": world.add_child(Curtain.new(player))
		"puppet_strings":
			player.visual.once("Spellcast_Long", 0.9)
			Fx.ring(world, pos, Ultimates.STRINGS, color)
			world.add_child(Handle.new(player))
		"maker":
			player.visual.once("Cheer", 1.2)
			world.add_child(Concert.new(player, color, 8.0))
		"maker_march":
			player.visual.once("Cheer", 1.2)
			world.add_child(Concert.new(player, Color("ffc53d"), 10.0))
			world.add_child(Drum.new(player))
		"maker_lullaby":
			player.visual.once("Spellcast_Long", 1.2)
			world.add_child(Moon.new(player))
		"archer", "archer_target", "archer_pegs": ArcherFx.show(id, world, player, pos, aim, ahead)

## Bold strokes of paint thrown out along the ground, in the colour of the class.
static func splash(world: Node, pos: Vector3, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var turns := range(9).map(func(i): return TAU * (i + randf_range(-0.2, 0.2)) / 9.0)
	var longs := range(9).map(func(_i): return randf_range(3.6, 5.6))
	for layer in 2:
		for i in 9:
			var dir := LevelPlan.toward(turns[i])
			var side := dir.cross(Vector3.UP) * (0.62 - layer * 0.14)
			var long: float = longs[i] - layer * 0.35
			var up := Vector3.UP * (0.04 + layer * 0.05)
			for corner: Vector3 in [dir * 0.6, dir * long * 0.55 + side, dir * long, dir * 0.6, dir * long, dir * long * 0.55 - side]:
				st.set_color(Fx.INK if layer == 0 else color)
				st.add_vertex(corner + up)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	var mat := Toy.flat(Color.WHITE)
	node.material_override = mat
	node.scale = Vector3(0.15, 1, 0.15)
	world.add_child(node)
	node.global_position = Vector3(pos.x, pos.y, pos.z)
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_method(func(a: float): mat.set_shader_parameter("tint", Color(1, 1, 1, a)), 1.0, 0.0, 0.35)
	tw.tween_callback(node.queue_free)

## One stroke of the Final Curtain.
static func cut(world: Node, pos: Vector3) -> void:
	var node := Node3D.new()
	world.add_child(node)
	node.global_position = pos
	Fx.slash(node, randf() * TAU, 2.6, 150.0, randf() < 0.5, 0.0, false)
	Fx.star(world, world.bent(pos) + Vector3.UP, 2.0, Color("ff5d73"))
	node.get_tree().create_timer(0.5).timeout.connect(node.queue_free)

## Strings or snores on an enemy that can't move.
static func hold(enemy: Node3D, asleep: bool, seconds: float) -> void:
	var old := enemy.get_node_or_null("Held")
	if old:
		old.name = "Old"
		old.queue_free()
	enemy.add_child(Held.new(asleep, seconds))

static func arc(world: Node, from: Vector3, to: Vector3) -> void:
	for i in 6:
		var at := from.lerp(to, i / 5.0) + Vector3(randf_range(-0.2, 0.2), 1.0 + randf_range(-0.2, 0.2), randf_range(-0.2, 0.2))
		Fx.puff(world, at, Color("6fe3ff"), 0.16)

## A ring of alphabet blocks that pops up and tumbles down again.
class Fortress extends Node3D:
	const COLORS := [Color("ff7eb0"), Color("ffc53d"), Color("4fb8ff"), Color("7fd65a")]
	func _init(pos: Vector3) -> void:
		position = pos
	func _ready() -> void:
		var count := 18
		for i in count:
			for row in (2 if i % 2 == 0 else 1):
				var block := MeshInstance3D.new()
				var cube := BoxMesh.new()
				cube.size = Vector3.ONE * 1.15
				block.mesh = cube
				block.material_override = Toy.solid(COLORS[(i + row) % 4])
				var angle := TAU * i / count
				block.position = Vector3(sin(angle) * Ultimates.FORT, -1.5, cos(angle) * Ultimates.FORT)
				block.rotation.y = angle + randf_range(-0.15, 0.15)
				add_child(block)
				var tw := block.create_tween()
				tw.tween_interval(i * 0.015 + row * 0.12)
				tw.tween_property(block, "position:y", 0.57 + row * 1.15, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_interval(7.4 - i * 0.015 - row * 0.12)
				tw.tween_property(block, "position:y", -1.5, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		get_tree().create_timer(8.2).timeout.connect(queue_free)

## A dark copy that runs beside you and copies your moves.
class Shadow extends Node3D:
	var _player: Player
	var _side := 1.0
	var _time := 0.0
	var _visual := CharacterVisual.new()
	func _init(player: Player, side: float) -> void:
		_player = player
		_side = side
	func _ready() -> void:
		add_child(_visual)
		_visual.setup_hero(Net.players[_player.id].loadout)
		var dark := Toy.solid(Color("4b3a78"), 1.0)
		for mesh: MeshInstance3D in _visual.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = dark
		_visual.loop("Idle")
		global_position = _player.global_position
	func _process(delta: float) -> void:
		_time += delta
		if _time > 8.0 or not is_instance_valid(_player):
			Fx.dust(get_parent(), global_position, Color("6b55a8"), 12, 0.4)
			queue_free()
			return
		var spot := _player.global_position + _player.visual.basis.x * _side * 1.5 - _player.visual.basis.z * 0.5
		global_position = global_position.lerp(spot, 1.0 - exp(-10.0 * delta))
		_visual.rotation.y = lerp_angle(_visual.rotation.y, _player.visual.rotation.y, 1.0 - exp(-14.0 * delta))
		var now := _player.visual.anim.current_animation
		if now != "" and _visual.anim.current_animation != now:
			_visual.anim.play(now, 0.1, _player.visual.anim.get_playing_speed())

## Rings and notes pulse from the player.
class Concert extends Node3D:
	var _player: Player
	var _color: Color
	var _long := 8.0
	var _time := 0.0
	var _next := 0.0
	func _init(player: Player, color: Color, long: float) -> void:
		_player = player
		_color = color
		_long = long
	func _process(delta: float) -> void:
		_time += delta
		if _time > _long or not is_instance_valid(_player):
			queue_free()
		elif _time >= _next:
			_next += 0.7
			Fx.ring(get_parent(), _player.global_position, Ultimates.CONCERT, _color)
			for i in 3:
				var at := _player.global_position + Vector3(randf_range(-3, 3), 0.4, randf_range(-3, 3))
				Fx.pop_text(get_parent(), at, ["♪", "♫"].pick_random(), _color.lightened(0.25), 90)

## Something that stays with a player for a while and then pops away.
class Follower extends Node3D:
	var player: Player
	var time := 0.0
	var long := 1.0
	var thing: Node3D
	func _init(who: Player, seconds: float) -> void:
		player = who
		long = seconds
	func _process(delta: float) -> void:
		time += delta
		if time > long or not is_instance_valid(player):
			Fx.dust(get_parent(), global_position, Color("fff0d2"), 12, 0.4)
			queue_free()
			return
		global_position = player.global_position
		move(delta)
	func move(_delta: float) -> void: pass
	## Grows in, and shrinks in the last moment.
	func size_now() -> float: return clampf(minf(time * 5.0, (long - time) * 5.0), 0.01, 1.0)

## Little wooden soldiers in three rows, hopping in step.
class Parade extends Node3D:
	var _dir: Vector3
	var _time := 0.0
	var _men: Array[Node3D] = []
	func _init(pos: Vector3, dir: Vector3) -> void:
		position = pos
		_dir = dir
	static func soldier() -> Mesh:
		if not Fx._meshes.has("soldier"):
			var kit := LevelKit.new()
			for side: float in [-0.13, 0.13]:
				kit.box(Vector3(0.2, 0.4, 0.24), Vector3(side, 0.2, 0), Color("3b3f6b"), 0.03)
				kit.box(Vector3(0.14, 0.42, 0.2), Vector3(side * 2.7, 0.66, 0), Color("e8433f"), 0.03)
			kit.box(Vector3(0.52, 0.5, 0.36), Vector3(0, 0.64, 0), Color("e8433f"), 0.05)
			kit.box(Vector3(0.1, 0.5, 0.38), Vector3(0, 0.64, 0), Color("fff0d8"), 0.02)
			kit.ball(0.23, Vector3(0, 1.08, 0), Color("ffd9b0"), 10)
			kit.post(0.22, 0.5, Vector3(0, 1.2, 0), Color("3b2140"), 10)
			kit.ball(0.09, Vector3(0, 1.75, 0), Color("ffc53d"), 7)
			kit.box(Vector3(0.09, 1.0, 0.09), Vector3(0.36, 1.0, 0.14), Color("a8713f"), 0.02)
			Fx._meshes["soldier"] = kit.mesh()
		return Fx._meshes["soldier"]
	func _ready() -> void:
		rotation.y = atan2(_dir.x, _dir.z)
		for i in 9:
			var man := LevelKit.place(self, soldier(), Vector3((i % 3 - 1) * 1.05, 0, -0.95 * (i / 3)))
			man.scale = Vector3.ONE * 0.01
			man.create_tween().tween_property(man, "scale", Vector3.ONE * 1.15, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_men.append(man)
	func _process(delta: float) -> void:
		_time += delta
		var part := clampf((_time - 0.35) / 1.7, 0.0, 1.0)
		for i in 9:
			_men[i].position = Vector3((i % 3 - 1) * 1.05, absf(sin(_time * 13.0)) * 0.3 * float(part < 1.0), part * Ultimates.PARADE - 0.95 * (i / 3))
			_men[i].rotation.z = sin(_time * 13.0) * 0.12
		if _time > 2.15:
			for man in _men:
				Fx.dust(get_parent(), man.global_position, Color("fff0d2"), 5, 0.3)
			queue_free()

## A giant horseshoe magnet over the player's head that finally slams down.
class Magnet extends Follower:
	var _rings := 0.0
	func _init(who: Player) -> void: super(who, 1.25)
	func _ready() -> void:
		var kit := LevelKit.new()
		for i in 9:
			var a := PI * i / 8.0
			kit.at(Vector3(cos(a) * 1.0, sin(a) * 1.0, 0), Basis(Vector3.BACK, a)).box(Vector3(0.62, 0.52, 0.62), Vector3.ZERO, Color("e8433f"), 0.08)
		kit.at(Vector3.ZERO)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.62, 0.6, 0.62), Vector3(side, -0.45, 0), Color("e8433f"), 0.08)
			kit.box(Vector3(0.66, 0.42, 0.66), Vector3(side, -0.92, 0), Color("dfe8f0"), 0.08)
		thing = kit.node(self)
	func move(delta: float) -> void:
		thing.scale = Vector3.ONE * size_now() * 1.3
		thing.position.y = 4.4 + sin(time * 20.0) * 0.08 if time < 1.0 else lerpf(4.4, 1.5, clampf((time - 1.0) * 8.0, 0.0, 1.0))
		thing.rotation.y += delta * 5.0
		_rings -= delta
		if _rings <= 0.0 and time < 0.9:
			_rings = 0.16
			for i in 8:
				var from := LevelPlan.toward(randf() * TAU) * randf_range(4.0, 8.0)
				var bit := MeshInstance3D.new()
				bit.mesh = Fx._once(["bit"], Fx.ball.bind(0.13, Toy.shared_flat(Color("9fd8ff"))))
				get_parent().add_child(bit)
				bit.global_position = global_position + from + Vector3.UP * 0.5
				var tw := bit.create_tween()
				tw.tween_property(bit, "global_position", global_position + Vector3.UP * 2.5, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				tw.tween_callback(bit.queue_free)

## A striped spinning top the player rides in.
class Top extends Follower:
	func _init(who: Player) -> void: super(who, 6.0)
	func _ready() -> void:
		var stripes := [Color("ff8a5c"), Color("fff0d8"), Color("ffc53d"), Color("fff0d8")]
		thing = LevelKit.new().lathe([[0.0, 0.0, Color("8a5a3a")], [0.16, 0.22, stripes], [1.25, 0.95, stripes], [1.4, 1.12, Color("e8433f")], [1.4, 1.26, stripes], [0.7, 1.42, Color("a8713f")], [0.0, 1.42, Color("a8713f")]], 16).node(self)
	func move(delta: float) -> void:
		thing.scale = Vector3.ONE * size_now()
		thing.rotation.y += delta * 22.0
		thing.rotation.x = sin(time * 6.0) * 0.1
		player.visual.position.y = 0.55 * size_now()
		player.visual.rotation.y += delta * 16.0
		if fmod(time, 0.12) < delta:
			Fx.puff(get_parent(), global_position + LevelPlan.toward(randf() * TAU) * 1.3 + Vector3.UP * 0.2, Color("fff0d2"), 0.24)
	func _exit_tree() -> void:
		if is_instance_valid(player):
			player.visual.position.y = 0.0

## A box opens and a boxing glove shoots out on a spring.
class Punch extends Node3D:
	var _dir: Vector3
	func _init(pos: Vector3, dir: Vector3) -> void:
		position = pos + dir * 0.9
		_dir = dir
	func _ready() -> void:
		rotation.y = atan2(_dir.x, _dir.z)
		var box := LevelKit.new()
		box.box(Vector3(1.9, 1.9, 1.5), Vector3(0, 1.0, 0), Color("4fb8ff"), 0.1)
		box.box(Vector3(2.0, 0.24, 1.6), Vector3(0, 0.2, 0), Color("ffc53d"), 0.05)
		box.box(Vector3(2.0, 0.24, 1.6), Vector3(0, 1.8, 0), Color("ffc53d"), 0.05)
		box.ball(0.42, Vector3(0, 1.0, 0.65), Color("ffc53d"), 10, Vector3(1, 1, 0.4))
		var chest := box.node(self)
		chest.scale = Vector3.ONE * 0.01
		var glove := LevelKit.new()
		glove.ball(1.25, Vector3(0, 0, 0.5), Color("e8433f"), 14, Vector3(1.05, 0.95, 1.1))
		glove.ball(0.55, Vector3(1.0, 0.25, 0.3), Color("ff6b5e"), 10, Vector3(0.8, 0.9, 1.3))
		glove.at(Vector3(0, 0, -0.75), Basis(Vector3.RIGHT, PI / 2)).post(0.85, 0.5, Vector3.ZERO, Color("fff0d8"), 12)
		var fist := glove.node(self, Vector3(0, 1.1, 0.2))
		fist.scale = Vector3.ONE * 0.01
		var coils := Node3D.new()
		coils.position.y = 1.1
		add_child(coils)
		for i in 14:
			var ring := MeshInstance3D.new()
			ring.mesh = Fx._once(["coil"], func():
				var torus := TorusMesh.new()
				torus.inner_radius = 0.36
				torus.outer_radius = 0.5
				torus.rings = 14
				torus.ring_segments = 6
				return torus)
			ring.material_override = Toy.solid(Color("cfd8e4"))
			ring.rotation.x = PI / 2 + 0.2
			ring.position.z = i / 13.0
			coils.add_child(ring)
		coils.scale.z = 0.01
		coils.hide()
		var tw := create_tween()
		tw.tween_property(chest, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(chest, "scale", Vector3(1.15, 0.8, 0.85), 0.2)
		tw.tween_callback(coils.show)
		tw.tween_property(chest, "scale", Vector3(0.95, 1.05, 1.1), 0.06)
		tw.parallel().tween_property(fist, "scale", Vector3.ONE * 1.35, 0.1)
		tw.parallel().tween_property(fist, "position:z", 9.5, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_method(func(z: float):
			for i in 14:
				coils.get_child(i).position.z = z * i / 13.0, 0.2, 8.4, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.parallel().tween_property(coils, "scale:z", 1.0, 0.02)
		tw.tween_callback(func():
			Fx.star(get_parent(), to_global(Vector3(0, 1.4, 10.0)), 6.0, Color("ffc53d"))
			Fx.pop_text(get_parent(), to_global(Vector3(0, 0.4, 9.0)), "POW!", Color("ffc53d"), 130)
			get_parent().camera.shake(0.35))
		tw.tween_interval(0.35)
		tw.tween_property(fist, "position:z", 0.4, 0.3).set_ease(Tween.EASE_IN)
		tw.parallel().tween_method(func(z: float):
			for i in 14:
				coils.get_child(i).position.z = z * i / 13.0, 8.4, 0.2, 0.3).set_ease(Tween.EASE_IN)
		tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.18)
		tw.tween_callback(queue_free)

## Rails roll out, and a toy train thunders over them.
class Train extends Node3D:
	const HALF := Ultimates.TRACK / 2.0
	var _dir: Vector3
	var _time := 0.0
	var _cars: Array[Node3D] = []
	func _init(center: Vector3, dir: Vector3) -> void:
		position = center
		_dir = dir
	static func engine() -> Mesh:
		if not Fx._meshes.has("engine"):
			var kit := LevelKit.new()
			_wheels(kit)
			kit.box(Vector3(1.5, 0.3, 2.6), Vector3(0, 0.62, 0), Color("3b3f6b"))
			kit.box(Vector3(1.45, 1.5, 0.95), Vector3(0, 1.4, -0.75), Color("e8433f"), 0.08)
			kit.box(Vector3(1.7, 0.2, 1.2), Vector3(0, 2.22, -0.75), Color("ffc53d"))
			kit.at(Vector3(0, 1.28, -0.2), Basis(Vector3.RIGHT, PI / 2)).post(0.58, 1.6, Vector3.ZERO, Color("4fb8ff"), 14)
			kit.at(Vector3.ZERO).post(0.24, 0.7, Vector3(0, 1.75, 0.85), Color("3b2140"), 10)
			kit.ball(0.2, Vector3(0, 1.28, 1.42), Color("fff6c0"), 10)
			kit.box(Vector3(1.3, 0.34, 0.4), Vector3(0, 0.4, 1.45), Color("ffc53d"), 0.1)
			Fx._meshes["engine"] = kit.mesh()
		return Fx._meshes["engine"]
	static func wagon(color: Color) -> Mesh:
		if not Fx._meshes.has(["wagon", color]):
			var kit := LevelKit.new()
			_wheels(kit)
			kit.box(Vector3(1.4, 0.9, 2.1), Vector3(0, 1.05, 0), color, 0.08)
			for i in 3:
				kit.box(Vector3.ONE * 0.62, Vector3(-0.32 + 0.32 * i, 1.7, 0.5 - 0.5 * i), [Color("ffc53d"), Color("ff7eb0"), Color("4fb8ff")][i], 0.06)
			Fx._meshes[["wagon", color]] = kit.mesh()
		return Fx._meshes[["wagon", color]]
	static func _wheels(kit: LevelKit) -> void:
		for z: float in [-0.75, 0.75]:
			for side: float in [-1.0, 1.0]:
				kit.at(Vector3(side * 0.6, 0.36, z), Basis(Vector3.BACK, -side * PI / 2)).post(0.38, 0.2, Vector3.ZERO, Color("ffc53d"), 12)
		kit.at(Vector3.ZERO)
	func _ready() -> void:
		rotation.y = atan2(_dir.x, _dir.z)
		var rails := LevelKit.new()
		for side: float in [-0.6, 0.6]:
			rails.box(Vector3(0.12, 0.12, HALF * 2.0), Vector3(side, 0.14, 0), Color("cfd8e4"), 0.02)
		for i in 26:
			rails.box(Vector3(1.8, 0.1, 0.34), Vector3(0, 0.05, -HALF + 0.5 + i), Color("a8713f"), 0.02)
		var track := rails.node(self)
		track.scale = Vector3(1, 1, 0.01)
		track.create_tween().tween_property(track, "scale:z", 1.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		for i in 4:
			var car := LevelKit.place(self, engine() if i == 0 else wagon([Color("7fd65a"), Color("b58cff"), Color("ff8a5c")][i - 1]))
			car.hide()
			_cars.append(car)
	func _process(delta: float) -> void:
		_time += delta
		var front := -HALF + Ultimates.TRACK * (_time - 0.55) / 1.3
		for i in 4:
			var z := front - i * 2.7
			_cars[i].visible = z > -HALF and z < HALF
			_cars[i].position = Vector3(0, absf(sin(_time * 22.0 + i)) * 0.1, z)
			var edge := minf(z + HALF, HALF - z)
			_cars[i].scale = Vector3.ONE * clampf(edge, 0.2, 1.1)
		if _cars[0].visible and fmod(_time, 0.06) < delta:
			Fx.puff(get_parent(), to_global(Vector3(0, 2.7, front + 0.8)), Color("fff6ec"), 0.45)
			get_parent().camera.shake(0.1)
		if _time > 2.6:
			scale = scale.lerp(Vector3(1, 0.01, 1), 0.2)
			if _time > 2.9:
				queue_free()

## A tin tower with a crackling ball on top.
class Tower extends Node3D:
	var _time := 0.0
	var _ball: MeshInstance3D
	func _init(pos: Vector3) -> void: position = pos
	func _ready() -> void:
		var tin := Color("8fb4d8")
		LevelKit.new().lathe([[0.95, 0.0, Color("e8433f")], [0.95, 0.3, Color("ffc53d")], [0.6, 0.45, tin], [0.42, 1.0, Color("d88a4a")], [0.5, 1.1, tin], [0.36, 1.6, Color("d88a4a")], [0.44, 1.7, tin], [0.28, 2.2, tin], [0.0, 2.2, tin]], 12).node(self)
		_ball = MeshInstance3D.new()
		_ball.mesh = Fx._once(["tower ball"], func(): return Fx.ball(0.46, Toy.shared_flat(Color("a8f0ff"))))
		_ball.position.y = 2.6
		add_child(_ball)
		scale = Vector3(0.6, 0.01, 0.6)
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Fx.ring(get_parent(), position, Ultimates.COIL, Color("6fe3ff"))
	func _process(delta: float) -> void:
		_time += delta
		_ball.scale = Vector3.ONE * (1.0 + 0.14 * sin(_time * 14.0))
		if fmod(_time, 0.25) < delta:
			Fx.puff(get_parent(), _ball.global_position + Vector3(randf_range(-0.6, 0.6), randf_range(-0.4, 0.6), randf_range(-0.6, 0.6)), Color("6fe3ff"), 0.14)
		if _time > 9.2:
			Fx.dust(get_parent(), global_position, Color("9fd8ff"), 14, 0.4)
			queue_free()

## A round red curtain hides the player while the strokes fall.
class Curtain extends Follower:
	func _init(who: Player) -> void: super(who, 1.6)
	func _ready() -> void:
		var kit := LevelKit.new()
		var folds := 32
		for i in folds:
			var a := TAU * i / folds
			var b := TAU * (i + 1) / folds
			var ra := 1.45 if i % 2 == 0 else 1.2
			var rb := 1.2 if i % 2 == 0 else 1.45
			var one := LevelPlan.toward(a) * ra
			var two := LevelPlan.toward(b) * rb
			var red := Color("d8324a") if i % 2 == 0 else Color("a81f3c")
			kit.quad(one, two, two * 0.92 + Vector3.UP * 2.9, one * 0.92 + Vector3.UP * 2.9, red, one + two)
			kit.quad(one * 1.02, two * 1.02, two * 1.02 + Vector3.UP * 0.22, one * 1.02 + Vector3.UP * 0.22, Color("ffc53d"), one + two)
			kit.tri(one * 0.92 + Vector3.UP * 2.9, two * 0.92 + Vector3.UP * 2.9, Vector3.UP * 3.5, Color("ffc53d") if i % 4 < 2 else Color("d8324a"), Vector3.UP)
		thing = kit.node(self)
	func move(delta: float) -> void:
		var shut := clampf(minf(time * 4.0, (long - time) * 4.0), 0.02, 1.0)
		thing.scale = Vector3(1.0, shut, 1.0)
		thing.rotation.y += delta * 1.5
		player.visual.visible = shut < 0.8
	func _exit_tree() -> void:
		if is_instance_valid(player):
			player.visual.show()

## The wooden cross a puppet player holds, huge, over the scene.
class Handle extends Follower:
	func _init(who: Player) -> void: super(who, 4.0)
	func _ready() -> void:
		var kit := LevelKit.new()
		kit.box(Vector3(4.2, 0.22, 0.42), Vector3.ZERO, Color("a8713f"), 0.06)
		kit.box(Vector3(0.42, 0.22, 3.2), Vector3(0, 0.16, 0), Color("c08a52"), 0.06)
		for spot: Vector3 in [Vector3(-1.9, 0, 0), Vector3(1.9, 0, 0), Vector3(0, 0.1, -1.4), Vector3(0, 0.1, 1.4)]:
			kit.box(Vector3(0.05, 3.0, 0.05), spot + Vector3.DOWN * 1.5, Color("fff0d8"), 0.01)
		thing = kit.node(self)
	func move(_delta: float) -> void:
		thing.scale = Vector3.ONE * size_now()
		thing.position.y = 5.2 + sin(time * 5.0) * 0.2
		thing.rotation = Vector3(sin(time * 4.0) * 0.16, 0.5, cos(time * 5.0) * 0.16)

## A marching drum and two flags.
class Drum extends Follower:
	func _init(who: Player) -> void: super(who, 10.0)
	func _ready() -> void:
		var kit := LevelKit.new()
		kit.lathe([[0.0, 0.0, Color("fff0d8")], [0.62, 0.0, Color("ffc53d")], [0.64, 0.14, [Color("e8433f"), Color("fff0d8")]], [0.64, 0.66, Color("ffc53d")], [0.62, 0.8, Color("fff0d8")], [0.0, 0.8, Color("fff0d8")]], 14)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.09, 1.9, 0.09), Vector3(side * 0.95, 0.7, 0), Color("a8713f"), 0.02)
			var tip := Vector3(side * 0.95, 1.6, 0)
			kit.tri(tip, tip + Vector3.DOWN * 0.7, tip + Vector3(side * 0.95, -0.35, 0), Color("ff7eb0"), Vector3.BACK)
			kit.tri(tip, tip + Vector3.DOWN * 0.7, tip + Vector3(side * 0.95, -0.35, 0), Color("ff7eb0"), Vector3.FORWARD)
		thing = kit.node(self)
	func move(_delta: float) -> void:
		var beat := absf(sin(time * PI / 0.7))
		thing.position.y = 2.9 + beat * 0.2
		thing.scale = Vector3(1.0 + 0.1 * (1.0 - beat), 1.0 - 0.12 * (1.0 - beat), 1.0 + 0.1 * (1.0 - beat)) * size_now()
		thing.rotation.y = sin(time * 1.5) * 0.4

## A sleepy moon with stars that sink like snow.
class Moon extends Follower:
	func _init(who: Player) -> void: super(who, 5.0)
	func _ready() -> void:
		var kit := LevelKit.new()
		for i in 13:
			var a := 0.7 + (TAU - 1.4) * i / 12.0
			var fat := 0.14 + 0.4 * sin(PI * i / 12.0)
			kit.ball(fat, Vector3(cos(a), sin(a), 0) * 0.95, Color("ffe08a"), 9)
		thing = kit.node(self)
		Fx.ring(get_parent(), player.global_position, Ultimates.CURTAIN, Color("b8a0ff"))
	func move(delta: float) -> void:
		thing.position.y = 4.0 + sin(time * 1.6) * 0.18
		thing.scale = Vector3.ONE * size_now()
		thing.rotation = Vector3(-0.3, 0.75, sin(time * 1.2) * 0.2)
		if fmod(time, 0.14) < delta:
			var at := global_position + LevelPlan.toward(randf() * TAU) * randf_range(1.0, 7.0)
			Fx.puff(get_parent(), at + Vector3.UP * randf_range(0.6, 3.0), [Color("ffe08a"), Color("d8c8ff")].pick_random(), 0.13)

class Held extends Node3D:
	var _asleep := false
	var _left := 1.0
	var _next := 0.0
	func _init(asleep: bool, seconds: float) -> void:
		name = "Held"
		_asleep = asleep
		_left = seconds
	func _ready() -> void:
		if _asleep:
			return
		var kit := LevelKit.new()
		for i in 4:
			var out := LevelPlan.toward(i * PI / 2 + 0.6) * 0.5
			kit.box(Vector3(0.05, 9.0, 0.05), out + Vector3.UP * 5.2, Color("fff0d8"), 0.01)
		for i in 3:
			kit.at(Vector3(0, 0.55 + i * 0.35, 0), Basis(Vector3.RIGHT, 0.25 * (i - 1))).lathe([[0.62, -0.05, Color("fff0d8")], [0.66, 0.0, Color("fff0d8")], [0.62, 0.05, Color("fff0d8")]], 12)
		var strings := kit.node(self)
		strings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func _process(delta: float) -> void:
		_left -= delta
		_next -= delta
		var enemy := get_parent()
		if _left <= 0.0 or enemy.is_dead():
			queue_free()
		elif _asleep and _next <= 0.0:
			_next = 0.9
			Fx.pop_text(enemy.world, enemy.global_position, "Z", Color("d8c8ff"), 84)
