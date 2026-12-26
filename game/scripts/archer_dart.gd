class_name ArcherDart
## Suction darts: a wooden stick with a soft cup in front and two feathers. They fly along +z.
## Friends' shots stay thin and in the Archer's green, so nobody takes them for something to dodge.

const CUP := Color("5fd08a")
const GOLD := Color("ffd23f")

static func mesh(look: String) -> Mesh:
	if LookParts.crafted:
		return CraftThings.thrown(["prop_dart_gold" if look == "dart_gold" else "prop_dart"], [Transform3D()])
	return Fx._once(["dart", look], func():
		var cup := GOLD if look == "dart_gold" else CUP
		var kit := LevelKit.new()
		var ahead := Basis(Vector3.RIGHT, PI / 2.0)      # up becomes forward
		kit.at(Vector3.ZERO, ahead)
		kit.lathe([[0.0, -0.55, Color("c98a4e")], [0.045, -0.55, Color("c98a4e")], [0.045, 0.28, Color("e8b06c")], [0.0, 0.28, Color("e8b06c")]], 8)
		kit.lathe([[0.05, 0.22, cup.darkened(0.25)], [0.075, 0.28, cup], [0.09, 0.35, cup], [0.17, 0.43, cup.lightened(0.15)], [0.19, 0.47, cup.lightened(0.3)], [0.05, 0.42, cup.darkened(0.45)], [0.0, 0.42, cup.darkened(0.45)]], 12)
		for side in 3:
			var turn := Basis(Vector3.BACK, TAU * side / 3.0)
			kit.at(Vector3.ZERO, turn)
			kit.box(Vector3(0.025, 0.15, 0.24), Vector3(0, 0.10, -0.42), Color("fff0d8") if side else cup, 0.01)
		return kit.mesh())

## A thin line that fades behind a flying dart.
static func streak(world: Node, pos: Vector3, dir: Vector3, color: Color) -> void:
	if randf() > Settings.get_value("effects"):
		return
	var node := MeshInstance3D.new()
	node.mesh = Fx._once(["dart_streak"], func():
		var box := BoxMesh.new()
		box.size = Vector3(0.05, 0.05, 1.15)
		return box)
	node.material_override = Toy.shared_flat(Color(color.lightened(0.25), 0.55))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)
	node.global_position = pos - dir * 0.4
	node.rotation.y = atan2(dir.x, dir.z)
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3(0.05, 0.05, 0.7), 0.16)
	tw.tween_callback(node.queue_free)

## Plop: a dart that hit something stays there for a moment and wobbles. One that flew too far just drops.
static func stick(world: Node, pos: Vector3, dir: Vector3, look: String, hit: bool) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh(look)
	var on: Node3D = world
	if hit:
		var near := 2.6
		for enemy: Enemy in world.enemies.values():
			var far := ((enemy.global_position - pos) * Vector3(1, 0, 1)).length() - enemy.body_radius
			if far < near:
				near = far
				on = enemy
	on.add_child(node)
	node.global_position = pos + (dir * 0.1 if hit else Vector3.ZERO)
	node.global_rotation = Vector3(0, atan2(dir.x, dir.z), 0)
	var tw := node.create_tween()
	if not hit:
		tw.tween_property(node, "global_position", pos + dir * 0.9 + Vector3.DOWN * 0.95, 0.16).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(node, "rotation:x", 0.7, 0.16)
	for i in 4:
		tw.tween_property(node, "rotation:x", node.rotation.x + (0.24 - i * 0.06) * (1.0 if i % 2 else -1.0) + (0.7 if not hit else 0.0), 0.06)
	tw.tween_interval(0.35)
	tw.tween_property(node, "scale", Vector3.ONE * 0.05, 0.12)
	tw.tween_callback(node.queue_free)
