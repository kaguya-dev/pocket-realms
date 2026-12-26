class_name Globes
extends Node
## The little worlds inside the snow globes. Each is built once and kept for the whole session, so
## changing worlds never waits. They live beside the scenes and follow the globe that shows them.

const SEED := 7

static var _shelf: Globes
var _kept := {}            ## world id -> {realm, leaves: [material, its wind], small}

## The world the host picked last, on this PC.
static func last_chosen() -> String:
	var last: String = Settings.get_value("world")
	return Autopilot.world_id if Autopilot.world_id != "" else last if Net.may_enter(last) else GameData.WORLDS[0]

## Shows a world at this place. `small` is for globes on a table: without wind or real lamps,
## which are made for full-size worlds.
static func put(id: String, at: Transform3D, small: bool, shown: bool) -> void:
	var one := _get_one(id)
	var realm: Realm = one.realm
	_wake(realm, shown)
	realm.transform = at
	if one.small != small:
		one.small = small
		for leaf in one.leaves:
			leaf[0].set_shader_parameter("sway", 0.0 if small else leaf[1])
		for kind in ["OmniLight3D", "SpotLight3D", "CPUParticles3D", "GPUParticles3D"]:
			for node: Node3D in realm.find_children("*", kind, true, false):
				node.visible = not small

## Whether its trees and houses throw shadows. Far from the eye nobody sees them, and they cost as much as the rest.
static func shade(id: String, on: bool) -> void:
	if not is_instance_valid(_shelf) or not _shelf._kept.has(id) or _shelf._kept[id].shade == on:
		return
	_shelf._kept[id].shade = on
	for part in _shelf._kept[id].casts:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

const FINE := 2.0             ## metres in the little world; what is smaller is under five pixels when the whole map is seen

## Whether its flowers, fences and pebbles are drawn. A globe the size of a coin has as many draws as a big one.
static func fine(id: String, on: bool) -> void:
	if not is_instance_valid(_shelf) or not _shelf._kept.has(id) or _shelf._kept[id].get("fine", true) == on:
		return
	var one: Dictionary = _shelf._kept[id]
	one.fine = on
	if not one.has("tiny"):
		one.tiny = []
		for part: GeometryInstance3D in one.realm.find_children("*", "GeometryInstance3D", true, false):
			if _grain(part) < FINE:
				one.tiny.append([part, part.layers])
	for part in one.tiny:
		if is_instance_valid(part[0]):
			part[0].layers = part[1] if on else 0

## How big one piece of it is, at most.
static func _grain(part: GeometryInstance3D) -> float:
	if part is MeshInstance3D and part.mesh:
		return (part.get_aabb().size * part.scale).length()
	if part is MultiMeshInstance3D and part.multimesh and part.multimesh.mesh and part.multimesh.transform_format == MultiMesh.TRANSFORM_3D:
		var many: MultiMesh = part.multimesh
		var most := 0.0
		for i in many.instance_count:
			most = maxf(most, many.get_instance_transform(i).basis.get_scale().length() / sqrt(3.0))
		return many.mesh.get_aabb().size.length() * most
	return INF

static func put_away(id: String) -> void:
	if is_instance_valid(_shelf) and _shelf._kept.has(id):
		_wake(_shelf._kept[id].realm, false)

static func _wake(realm: Realm, on: bool) -> void:
	realm.visible = on
	realm.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED

## Builds the worlds that aren't there yet, one per frame. For behind a closed iris.
static func prepare() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for id in GameData.WORLDS:
		if not is_instance_valid(_shelf) or not _shelf._kept.has(id):
			_get_one(id)
			put_away(id)
			await Net.get_tree().process_frame

static func _get_one(id: String) -> Dictionary:
	if not is_instance_valid(_shelf):
		_shelf = Globes.new()
		Net.add_child(_shelf)
	if not _shelf._kept.has(id):
		_shelf._kept[id] = _shelf._build(id)
	return _shelf._kept[id]

func _build(id: String) -> Dictionary:
	var realm := Realm.new()
	add_child(realm)
	realm.build(SEED, true, id)
	for body in realm.find_children("*", "CollisionObject3D", true, false):
		body.queue_free()
	return {"realm": realm, "leaves": _own_materials(realm), "small": null, "shade": true,
		"casts": realm.find_children("*", "GeometryInstance3D", true, false).filter(func(p): return p.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)}

## Missions share their materials with these worlds, so the globes get copies to change.
func _own_materials(realm: Realm) -> Array:
	var copies := {}
	var leaves := []
	var copy := func(m: Material) -> Material:
		if not m is ShaderMaterial:
			return m
		if not copies.has(m):
			copies[m] = m.duplicate()
			copies[m].set_shader_parameter("see_through", false)
			var wind: Variant = m.get_shader_parameter("sway")
			if wind:
				leaves.append([copies[m], wind])
		return copies[m]
	for part: GeometryInstance3D in realm.find_children("*", "GeometryInstance3D", true, false):
		if part.material_override:
			part.material_override = copy.call(part.material_override)
		elif part is MeshInstance3D and part.mesh:
			for i in part.get_surface_override_material_count():
				part.set_surface_override_material(i, copy.call(part.get_active_material(i)))
		elif part is MultiMeshInstance3D and part.multimesh and part.multimesh.mesh:
			if part.multimesh.mesh.get_surface_count() > 1:
				part.multimesh.mesh = part.multimesh.mesh.duplicate()
				for i in part.multimesh.mesh.get_surface_count():
					part.multimesh.mesh.surface_set_material(i, copy.call(part.multimesh.mesh.surface_get_material(i)))
			else:
				part.material_override = copy.call(part.multimesh.mesh.surface_get_material(0))
	return leaves
