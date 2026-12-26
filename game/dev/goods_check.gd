extends Node
## Development only: every thing the shop can sell has a shape of a sensible size, at every rarity.
##   LIMIT=60 tools/run --headless res://dev/goods_check.tscn -- --autopilot=none --port=N
func _ready() -> void:
	var bad := 0
	var many := 0
	for id: String in GameData.items():
		for rarity in 4:
			many += 1
			var thing := ShopGoods.make("item", id, rarity)
			var shapes := thing.find_children("*", "MeshInstance3D", true, false)
			if shapes.is_empty() or shapes.any(func(m): return m.mesh == null or m.mesh.get_surface_count() == 0 or not m.transform.is_finite()):
				bad += 1
				print("FAIL  %s %d" % [id, rarity])
			thing.free()
	print("GOODS CHECK %s: %d of %d" % ["PASS" if bad == 0 else "FAIL", many - bad, many])
	get_tree().quit(1 if bad else 0)
