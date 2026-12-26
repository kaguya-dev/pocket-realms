class_name Inked
## Small props made in code, with an ink line that has no gaps at the corners. Every shape is built once.

static var _made := {}

## `build` fills the kit it gets. `glow` makes it shine by itself, for things that must be seen in the dark.
static func put(on: Node3D, key: String, build: Callable, pos := Vector3.ZERO, width := 0.03, glow := 0.06) -> MeshInstance3D:
	var sculpted := CraftThings.toy(key)
	if not _made.has(key) and not sculpted:
		var kit := LevelKit.new()
		build.call(kit)
		_made[key] = FutureToy._join(kit, LevelKit.new())
	if LookParts.crafted and not key.begins_with("cat_") and not key.begins_with("pet/") and key != "bench_duck":      # those have other hands
		var one := MeshInstance3D.new()
		one.mesh = sculpted if sculpted else CraftThings.dressed(_made[key][0])
		one.material_override = Toy.craft_inked()
		one.position = pos
		on.add_child(one)
		return one
	var node := MeshInstance3D.new()
	node.mesh = _made[key][0]
	node.material_override = LevelKit.tinted(false, 0.0, glow, 0.75)
	node.position = pos
	on.add_child(node)
	var line := MeshInstance3D.new()
	line.mesh = _made[key][1]
	line.material_override = FutureToy._ink(width)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(line)
	return node
