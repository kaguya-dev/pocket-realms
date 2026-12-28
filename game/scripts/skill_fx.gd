class_name SkillFx
## What the big moves of the weapons look like. Only looks; the rules are in SkillMoves.
## Everything here is cream, steel or the colour of the class, never the red of a warning.

const STEEL := Color("dfeaf6")

static func show(player: Player, kind: String) -> void:
	var move := Charge.skill(kind)
	var fast := player.haste()
	var world := player.get_parent()
	var ahead := LevelPlan.toward(player.visual.rotation.y)
	var color := FriendMark.color(player.cls)
	player.visual.once(move.anim, move.time * 1.15 / fast)
	player.visual.squash(-1.3)
	Sound.play("swing_heavy", player.global_position)
	if player.is_local:
		world.camera.punch(9.0)
	match kind:
		"sword": world.add_child(Trail.new(player, ahead, move.range, color))
		"heavy": world.add_child(Wave.new(player.global_position, ahead, move, move.windup / fast, color))
		"daggers": world.add_child(Blades.new(player, ahead, move, move.windup / fast))
		"wrench":
			for i in 2:
				Fx.slash(player, player.visual.rotation.y + i * PI, move.range, 200.0, false, 0.02 + i * 0.06, true)
			Fx.ring(world, player.global_position, move.range, color)
		"bow", "cork": Fx.star(world, player.global_position + Vector3.UP * 1.2 + ahead, 1.6, color)

## For the warm-up: the dial of a wound-up weapon, and what the Archer's moves are made of.
static func warm(stage: Node3D) -> void:
	var dial := MultiMeshInstance3D.new()
	dial.multimesh = MultiMesh.new()
	dial.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	dial.multimesh.use_colors = true
	dial.multimesh.mesh = ChargeTell.dash()
	dial.multimesh.instance_count = 1
	stage.add_child(dial)
	for shape: Mesh in [ArcherFx.peg_mesh(0.62), ArcherFx.peg_mesh(1.7), ArcherFx.peg_mesh(ArcherFx.Plunger.OVER + 0.4), ArcherFx.Plunger.shape()]:
		LevelKit.place(stage, shape, Vector3.ZERO)
	ArcherFx.band(stage, ArcherFx.BAND)

## A ribbon that stays where the dash went, thickest in front, and closes from behind.
class Trail extends MeshInstance3D:
	const LONG := 0.38
	var _player: Player
	var _from: Vector3
	var _dir: Vector3
	var _reach := 1.0
	var _time := 0.0
	var _far := 0.1
	var _mats: Array[ShaderMaterial] = []
	func _init(player: Player, dir: Vector3, reach: float, color: Color) -> void:
		_player = player
		_from = player.global_position
		_dir = dir
		_reach = reach
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh = Fx._once(["skill_trail", color], func():
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for layer in [[0.62, 1.03, Fx.INK, 0.0], [0.52, 1.0, Color("fff6df"), 0.02], [0.2, 0.97, color, 0.04]]:
				st.set_color(layer[2])
				for corner in [Vector2(0, 0), Vector2(layer[0], 0.8), Vector2(0, layer[1]), Vector2(0, 0), Vector2(0, layer[1]), Vector2(-layer[0], 0.8)]:
					st.add_vertex(Vector3(corner.x, layer[3], corner.y))
			return st.commit())
		var mat := Toy.flat(Color.WHITE)
		material_override = mat
		_mats.append(mat)
	func _ready() -> void:
		position = _from + Vector3.UP * 0.75
		rotation.y = atan2(_dir.x, _dir.z)
		scale = Vector3(1, 1, 0.1)
	func _process(delta: float) -> void:
		_time += delta
		if is_instance_valid(_player):
			_far = clampf((_player.global_position - _from).dot(_dir) + 0.7, _far, _reach)
		var gone := clampf((_time - 0.2) / (LONG - 0.2), 0.0, 1.0)
		position = _from + Vector3.UP * 0.75 + _dir * _far * gone
		scale = Vector3(1.0 - gone * 0.7, 1.0, maxf(_far * (1.0 - gone), 0.05))
		if _time > LONG:
			queue_free()

## The floor boards jump up one row after the other.
class Wave extends Node3D:
	const ROWS := 5
	var _time := 0.0
	var _wait := 0.0
	var _boards := []
	func _init(pos: Vector3, dir: Vector3, move: Dictionary, wait: float, color: Color) -> void:
		position = pos
		rotation.y = atan2(dir.x, dir.z)
		_wait = wait
		for row in ROWS:
			var out: float = 1.1 + (move.range - 1.1) * row / (ROWS - 1.0)
			for i in row + 2:
				var turn := deg_to_rad(move.arc * 0.86) * ((i + 0.5) / (row + 2.0) - 0.5)
				var board := MeshInstance3D.new()
				board.mesh = Fx._once(["skill_board", (row + i) % 3, color], func():
					var tint: Color = [Color("fff0d8"), Color("e8b06c"), color][(row + i) % 3]
					return CraftThings.dressed(LevelKit.new().box(Vector3(0.95, 0.9, 0.34), Vector3(0, -0.45, 0), tint, 0.07).mesh(), CraftThings.Stuff.WOOD))
				board.position = LevelPlan.toward(turn) * out
				board.rotation = Vector3(0.35, turn, 0)
				board.visible = false
				add_child(board)
				_boards.append([board, row * SkillMoves.LANE_TIME / ROWS])
	func _process(delta: float) -> void:
		var before := _time - _wait
		_time += delta
		var now := _time - _wait
		if before <= 0.0 and now > 0.0:
			Fx.dust(get_parent(), global_position + basis.z * 1.2, Color("fff0d2"), 14, 0.45)
			Sound.play("ability_leap", global_position, 0.7)
			get_parent().camera.shake(0.12)
		for entry in _boards:
			var t: float = (now - entry[1]) / 0.34
			entry[0].visible = t > 0.0 and t < 1.0
			entry[0].position.y = sin(clampf(t, 0.0, 1.0) * PI) * 0.95
		if now > 0.75:
			queue_free()

## Two spinning blades out and back. The hands are empty meanwhile.
class Blades extends Node3D:
	var _player: Player
	var _dir: Vector3
	var _from: Vector3
	var _reach := 1.0
	var _wait := 0.0
	var _time := 0.0
	var _pair: Array[MeshInstance3D] = []
	func _init(player: Player, dir: Vector3, move: Dictionary, wait: float) -> void:
		_player = player
		_dir = dir
		_from = player.global_position
		_reach = move.range
		_wait = wait
		for i in 2:
			var blade := MeshInstance3D.new()
			blade.mesh = Fx._once(["skill_blade"], func():
				var kit := LevelKit.new()
				kit.box(Vector3(0.2, 0.08, 0.95), Vector3(0, 0, 0.3), STEEL, 0.03)
				kit.box(Vector3(0.44, 0.12, 0.13), Vector3(0, 0, -0.2), Color("ffc53d"), 0.03)
				return CraftThings.dressed(kit.box(Vector3(0.14, 0.12, 0.36), Vector3(0, 0, -0.42), Color("5a4a7c"), 0.03).mesh()))
			blade.visible = false
			add_child(blade)
			_pair.append(blade)
	func _process(delta: float) -> void:
		_time += delta
		var t := (_time - _wait) / SkillMoves.LANE_TIME
		if t < 0.0 or not is_instance_valid(_player):
			return
		if t >= 2.0 or _player.is_down():
			_player.visual.show_weapon(true)
			queue_free()
			return
		_player.visual.show_weapon(false)
		var end := _from + _dir * _reach
		var at := _from.lerp(end, t) if t < 1.0 else end.lerp(_player.global_position, t - 1.0)
		var beside := _dir.cross(Vector3.UP) * sin(clampf(t / 2.0, 0.0, 1.0) * PI) * 0.75
		for i in 2:
			_pair[i].visible = true
			_pair[i].global_position = at + Vector3.UP * 1.0 + beside * (1.0 if i else -1.0)
			_pair[i].rotation.y += delta * 30.0 * (1.0 if i else -1.0)
			ArcherDart.streak(get_parent(), _pair[i].global_position, _dir, STEEL)
	func _exit_tree() -> void:
		if is_instance_valid(_player):
			_player.visual.show_weapon(true)
