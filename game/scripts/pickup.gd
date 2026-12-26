class_name Pickup
extends Node3D
## Loot that hops out of an enemy or chest and flies to the local player. Just for show.

const GEM := Color("58e6d9")      ## Ultra Gems

var _world: Node
var _kind := ""
var _rarity := 0
var _time := 0.0
var _from := Vector3.ZERO
var _land := Vector3.ZERO
var _pet: Pet              ## the pet that comes for this coin

static func launch(world: Node, pos: Vector3, kind: String, id: String, rarity: int, delay := 0.0) -> void:
	var p := Pickup.new()
	p._world = world
	p._kind = kind
	p._rarity = rarity
	p._time = -delay
	p._from = pos + Vector3.UP * 0.6
	p._land = pos + Vector3(randf_range(-1.8, 1.8), 0.35, randf_range(-1.8, 1.8))
	p.position = p._from
	if kind == "gold" and is_instance_valid(Pet.mine) and Pet.mine.claim(p, p._land):
		p._pet = Pet.mine
	var mesh := _handmade(kind, id, rarity) if LookParts.crafted else _plain(kind, id, rarity)
	p.add_child(mesh)
	world.add_child(p)

static func _handmade(kind: String, id: String, rarity: int) -> MeshInstance3D:
	var root := Node3D.new()
	var mesh := CraftThings.prop("coin" if kind == "gold" else "gem" if kind == "gem" else "loot_%d" % rarity if kind == "item" else id, root)
	root.remove_child(mesh)
	root.free()
	var box := mesh.mesh.get_aabb()
	var size := (0.42 if kind == "gold" else 0.72) / maxf(box.size.y, box.size.x)
	mesh.scale = Vector3.ONE * size
	mesh.position = -box.get_center() * size         # turns around its middle
	return mesh

static func _plain(kind: String, id: String, rarity: int) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	if kind == "gold":
		mesh.mesh = Fx._once(["coin"], func():
			var coin := CylinderMesh.new()
			coin.top_radius = 0.2
			coin.bottom_radius = 0.2
			coin.height = 0.07
			return coin)
		mesh.rotation.x = PI / 2
		mesh.material_override = Toy.solid(Color("ffc53d"), 1.0)
	else:
		var gem := SphereMesh.new()
		gem.radius = 0.28
		gem.height = 0.7
		gem.radial_segments = 5
		gem.rings = 1
		mesh.mesh = gem
		var color := GEM if kind == "gem" else Color(GameData.rarity(rarity).color) if kind == "item" else Color(GameData.consumables()[id].color)
		var mat: ShaderMaterial = Toy.solid(color, 1.0).duplicate()
		mat.set_shader_parameter("glow", 0.35)
		mesh.material_override = mat
	return mesh

func _process(delta: float) -> void:
	_time += delta
	visible = _time >= 0.0
	rotation.y += delta * 6.0
	var target: Node3D = _world.local_player()
	if _time < 0.0 or not target:
		return
	var rest := 0.75 if _kind == "gold" else 1.3
	if _time < 0.45:
		var t := _time / 0.45
		position = _from.lerp(_land, t) + Vector3.UP * sin(t * PI) * 1.8
	elif is_instance_valid(_pet) and _time < 2.6 and position.distance_to(_pet.global_position) > 0.75:
		position = _land + Vector3.UP * absf(sin(_time * 5.0)) * 0.12      # it is on its way
	elif is_instance_valid(_pet) and _time < 2.6:
		_pet.took_coin()
		Sound.play("coin", null, 0.6)
		Fx.sparkle(_world, _pet.global_position, Color("ffc53d"))
		queue_free()
	elif _time > rest:
		position = position.lerp(target.global_position + Vector3.UP * 0.8, 1.0 - exp(-(4.0 + (_time - rest) * 22.0) * delta))
		if position.distance_to(target.global_position + Vector3.UP * 0.8) < 0.6:
			Sound.play("coin" if _kind == "gold" else "item_rare" if _rarity >= 2 else "item")
			Fx.sparkle(_world, target.global_position, Color("ffc53d") if _kind == "gold" else Color(GameData.rarity(_rarity).color))
			queue_free()
