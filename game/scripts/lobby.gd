extends Node3D
## STUB: the lobby agent replaces this file.
func _ready() -> void:
	Toy.set_world_bend(false)
	var b := Button.new()
	b.text = "Start"
	b.pressed.connect(func(): Net.start_mission(0))
	add_child(b)
