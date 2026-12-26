extends Node
## Development only, headless: how much of parts.res (the old look) the handmade look still borrows.
func _ready() -> void:
	print("BORROWED ", LookParts.all().models.keys().filter(func(name): return not LookParts.handmade().models.has(name)))
	var head: Dictionary = LookParts.handmade().models.head
	var box := AABB(head.v[0], Vector3.ZERO)
	for p: Vector3 in head.v: box = box.expand(p)
	print("HEAD ", box)
	get_tree().quit()
