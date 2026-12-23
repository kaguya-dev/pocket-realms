extends "res://scripts/foe_minion.gd"
## Blip: a little tin robot. Weak alone; it fights like the skeletons of the forest.

var toy: FutureToy

func _build_visual() -> void:
	super()
	toy = load(data.dress).new(visual)

func _show_state(new_state: int) -> void:
	if state != new_state:
		super(new_state)
		toy.mood(state)
