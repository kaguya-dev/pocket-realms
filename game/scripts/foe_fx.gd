class_name FoeFx
## Shows enemy events sent by the host. Everything left on the floor or in the air belongs to
## an enemy and sits in the group "foe_things", so it can vanish together with its owner.

static func on_event(world: Node, kind: String, d: Array) -> void:
	match kind:
		"foe_show":
			if world.enemies.has(d[0]):
				world.enemies[d[0]].on_show(d[1], d[2])
		"foe_cry": Sound.play(d[0], d[1])
		"foe_mark": add(world, d[0], FoeMark.new(d[1], d[4], d[5], d[6]), d[2], d[3])
		"foe_wave": add(world, d[0], FoeWave.new(d[2], d[3], d[4]), d[1])
		"foe_volley": add(world, d[0], FoeVolley.new(d[1], d[3], d[4], d[5], d[6]), d[2])
		"foe_marble": add(world, d[0], FoeMarble.new(d[2], d[3], d[4], d[5]), d[1])
		"foe_pop":
			for node in world.get_tree().get_nodes_in_group("foe_things"):
				if node is FoeVolley and node.volley == d[0]:
					node.pop(d[1])
		"foe_bolt":
			if world._shots.has(d[0]):
				dress_bolt(world._shots[d[0]])
		"foe_clear":
			for node in world.get_tree().get_nodes_in_group("foe_things"):
				if node.get_meta("owner") == d[0]:
					node.clear()

static func add(world: Node, owner_id: int, node: Node3D, pos: Vector3, yaw := 0.0) -> void:
	node.set_meta("owner", owner_id)
	node.add_to_group("foe_things")
	node.position = pos
	node.rotation.y = yaw
	world.add_child(node)

## A thick ink skin and a spot on the floor, so a bolt stands out on bright grass.
static func dress_bolt(shot: Node3D) -> void:
	var skin := MeshInstance3D.new()
	skin.mesh = Fx.ball(0.34, ink_ball(Color("d8ff5e")))
	shot.add_child(skin)
	var spot := MeshInstance3D.new()
	spot.mesh = FoeMark.disc_mesh(0.34, Color(Fx.INK, 0.45))
	spot.material_override = Toy.flat(Color.WHITE)
	spot.top_level = true
	shot.add_child(spot)
	var follow := func(): spot.global_position = shot.global_position * Vector3(1, 0, 1) + Vector3.UP * 0.07
	follow.call()
	shot.get_tree().physics_frame.connect(follow)
	shot.tree_exiting.connect(func(): shot.get_tree().physics_frame.disconnect(follow))

static func ink_ball(color: Color, outline := 0.07) -> ShaderMaterial:
	var mat: ShaderMaterial = Toy.solid(color, 0.9).duplicate()
	mat.set_shader_parameter("glow", 0.35)
	var line := ShaderMaterial.new()
	line.shader = Toy.OUTLINE
	line.set_shader_parameter("width", outline)
	mat.next_pass = line
	return mat
