class_name UltFx
## How ultimates look. Purely cosmetic. Every ultimate has one idea of its own, in ult_<class>.gd; what
## they share is in UltProp. Marks on the ground are always FriendMarks.

static func show(world: Node, player: Player, id: String, pos: Vector3, aim: Vector3) -> void:
	var ahead := aim.normalized() if aim.length() > 0.1 else LevelPlan.toward(player.visual.rotation.y)
	match GameData.ult_class(id):
		"guard": UltGuard.show(id, world, player, pos, ahead)
		"brawler": UltBrawler.show(id, world, player, pos, ahead)
		"tinker": UltTinker.show(id, world, player, pos, aim, ahead)
		"puppet": UltPuppet.show(id, world, player, pos)
		"engineer": UltEngineer.show(id, world, player, pos, aim, ahead)
		"archer": ArcherFx.show(id, world, player, pos, aim, ahead)

## Builds what this party's ultimates need while the iris is still closed; sculpting takes long enough to
## be noticed in a fight. See Warmup.
static func warm(world: Node, stage: Node3D) -> void:
	var at := stage.global_position
	FriendMark.ring(stage, at, 2.0, "guard", 1.0)
	for player: Player in world.players.values():
		for prop: UltProp in _props(player.ult_id):
			_rest(prop, world, player, at, stage)
	if world.players.size() > 1:
		var giant := FinisherFx.new()
		giant.who = world.players.values().map(func(p): return [p.id, p.cls])
		_rest(giant, world, world.players.values()[0], at, stage)

static func _rest(prop: UltProp, world: Node, player: Player, at: Vector3, stage: Node3D) -> void:
	prop.process_mode = Node.PROCESS_MODE_DISABLED
	UltProp.put(prop, world, player, player.cls, at, 1.0)
	stage.tree_exiting.connect(prop.queue_free)

static func _props(id: String) -> Array:
	match id:
		"guard": return [UltGuard.Castle.new()]
		"guard_parade": return [UltGuard.Parade.new()]
		"guard_magnet": return [UltGuard.Magnet.new()]
		"brawler": return [UltBrawler.Slinky.new()]
		"brawler_top": return [UltBrawler.Top.new()]
		"brawler_punch": return [UltBrawler.Punch.new()]
		"tinker": return [UltTinker.Battery.new()]
		"tinker_train": return [UltTinker.Express.new()]
		"tinker_coil": return [UltTinker.Tower.new()]
		"puppet": return [UltPuppet.Paper.new()]
		"puppet_curtain": return [UltPuppet.Curtain.new()]
		"puppet_strings": return [UltPuppet.Handle.new()]
		"engineer": return [UltEngineer.Walker.new()]
		"engineer_line": return [UltEngineer.Line.new()]
		"engineer_crane": return [UltEngineer.Crane.new()]
	return []

## Something came down here: a seam as wide as it reaches, and a little dust.
static func land(world: Node, id: int, pos: Vector3, radius: float) -> void:
	if not world.players.has(id):
		return
	var player: Player = world.players[id]
	FriendMark.ring(world, pos, radius, player.cls, 0.75, 1.0 if player.is_local else FriendMark.FRIEND)
	for node in world.get_tree().get_nodes_in_group("slinky"):
		if node.player == player:
			node.landed(pos)

## Strings or sleep on an enemy that can't move.
static func hold(world: Node, enemy: Enemy, asleep: bool, seconds: float) -> void:
	var old := enemy.get_node_or_null("Held")
	if old:
		old.name = "Old"
		old.queue_free()
	var from_above := false
	for handle in world.get_tree().get_nodes_in_group("ult_handle"):
		if not asleep and handle.time < 0.3:
			handle.catch(enemy)
			from_above = true
	enemy.add_child(Held.new(asleep, seconds, from_above))

class Held extends Node3D:
	var _asleep := false
	var _left := 1.0
	var _next := 0.0
	var _from_above := false      # a giant handle holds the strings
	var _cap: Node3D
	func _init(asleep: bool, seconds: float, from_above: bool) -> void:
		name = "Held"
		_asleep = asleep
		_left = seconds
		_from_above = from_above
	func _ready() -> void:
		var size := float(get_parent().look.size)
		if _asleep:
			_cap = FoeLook.on_bone(get_parent().visual, "head")
			var cap := LevelKit.place(_cap, UltProp.shape("nightcap", _nightcap), Vector3(0, 0.62, 0))
			cap.scale = Vector3.ONE * 0.01
			cap.create_tween().tween_property(cap, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			return
		var rope := LevelKit.place(self, UltProp.shape(["rope", _from_above], _rope.bind(not _from_above)))
		rope.scale = Vector3(size, size, size)
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	static func _rope(kit: LevelKit, up: bool) -> void:
		if up:
			for i in 4:
				kit.box(Vector3(0.05, 7.0, 0.05), LevelPlan.toward(i * PI / 2 + 0.6) * 0.5 + Vector3.UP * 4.2, UltPuppet.LIGHT, 0.01)
		for i in 3:
			kit.at(Vector3(0, 0.55 + i * 0.32, 0), Basis(Vector3.RIGHT, 0.28 * (i - 1))).lathe([[0.62, -0.05, UltPuppet.LIGHT], [0.67, 0.0, UltPuppet.LIGHT], [0.62, 0.05, UltPuppet.LIGHT], [0.58, 0.0, UltPuppet.LIGHT], [0.62, -0.05, UltPuppet.LIGHT]], 14)
	static func _nightcap(kit: LevelKit) -> void:
		var stripes := [Color("8f9ff0"), UltProp.CREAM]
		kit.lathe([[0.5, 0.0, UltProp.CREAM], [0.54, 0.08, UltProp.CREAM], [0.48, 0.18, stripes[0]], [0.36, 0.42, stripes[1]], [0.26, 0.58, stripes[0]], [0.0, 0.74, stripes[0]]], 12)
		for i in 4:
			var k := i / 3.0
			kit.ball(0.2 - k * 0.07, Vector3(0.12 + k * 0.42, 0.62 - k * k * 0.42, 0), stripes[i % 2], 8)
		kit.ball(0.15, Vector3(0.62, 0.02, 0), UltProp.CREAM, 8)
	func _exit_tree() -> void:
		if is_instance_valid(_cap):
			_cap.queue_free()
	func _process(delta: float) -> void:
		_left -= delta
		_next -= delta
		var enemy: Enemy = get_parent()
		if _left <= 0.0 or enemy.is_dead():
			queue_free()
		elif _asleep and _next <= 0.0:
			_next = 1.4
			Fx.pop_text(enemy.world, enemy.world.bent(enemy.global_position), "Z", Color("d8c8ff"), 64)
