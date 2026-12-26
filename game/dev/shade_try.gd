extends Node
## Development only: how much lighter the shadows of scenery get, see CraftThings.shade(). Runs headless.
func _ready() -> void:
	for name: String in CraftThings.all().piece_names():
		if not CraftThings.casts_simply(name): continue
		var whole := CraftThings.mesh([name])
		var t := Time.get_ticks_usec()
		var light: ArrayMesh = CraftThings.shade(whole)
		t = Time.get_ticks_usec() - t
		var many := func(m: Mesh) -> int: return m.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
		var size := whole.get_aabb()
		print("SHADE %-32s %5d -> %4d  %4d us  %s" % [name, many.call(whole), many.call(light) if light else -1, t, ("off by %.2f" % (size.size - light.get_aabb().size).length()) if light else ""])
	get_tree().quit()
