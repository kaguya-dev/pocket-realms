class_name CircusFoe
extends DesertFoe
## What the small toys of the circus share: they wobble when they are hit.

func show_hit() -> void:
	super()
	if parts and parts.has_method("hit"): parts.hit()

## Things that fly through the air belong to whoever threw them.
func _throw(what: String, from: Vector3, to: Vector3, seconds: float, size := 1.0) -> void:
	FoeFx.add(world, id, CircusToss.new(what, to, seconds, size), from)
