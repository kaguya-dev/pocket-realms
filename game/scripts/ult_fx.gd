class_name UltFx
## How ultimates look. Purely cosmetic.

static func show(world: Node, player: Player, cls: String, pos: Vector3, aim: Vector3) -> void:
	var color := Color(GameData.classes()[cls].color)
	Fx.star(world, world.bent(pos) + Vector3.UP * 1.4, 5.0, color)
	Fx.pop_text(world, world.bent(pos) + Vector3.UP, TranslationServer.translate(GameData.classes()[cls].ultimate.name) + "!", color.lightened(0.3), 92)
	world.camera.punch(18.0)
	match cls:
		"guard":
			player.visual.once("Block_Attack", 0.7)
			world.add_child(Fortress.new(pos))
		"brawler": player.visual.once("Jump_Start", 0.25)
		"tinker":
			player.visual.once("Spellcast_Raise", 0.9)
			Fx.ring(world, pos + aim, 5.0, color)
		"puppet":
			player.visual.once("Spellcast_Long", 0.8)
			for side in [-1.0, 1.0]:
				world.add_child(Shadow.new(player, side))
		"maker":
			player.visual.once("Cheer", 1.2)
			world.add_child(Concert.new(player, color))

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
	var _time := 0.0
	var _next := 0.0
	func _init(player: Player, color: Color) -> void:
		_player = player
		_color = color
	func _process(delta: float) -> void:
		_time += delta
		if _time > 8.0 or not is_instance_valid(_player):
			queue_free()
		elif _time >= _next:
			_next += 0.7
			Fx.ring(get_parent(), _player.global_position, Ultimates.CONCERT, _color)
			for i in 3:
				var at := _player.global_position + Vector3(randf_range(-3, 3), 0.4, randf_range(-3, 3))
				Fx.pop_text(get_parent(), at, ["♪", "♫"].pick_random(), _color.lightened(0.25), 90)
