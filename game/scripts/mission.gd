class_name Mission
extends Node3D
## STUB: the level agent replaces this file. The host decides; `state` is sent to everyone.
var world: Node
var state := {"text": "Defeat every skeleton", "boss": -1}

func setup(the_world: Node) -> void: world = the_world
func spawn_point(slot: int) -> Vector3: return [Vector3(1.5, 0.1, 4), Vector3(4, 0.1, 1.5), Vector3(-1.2, 0.1, 5.5), Vector3(5.5, 0.1, 4.5)][slot]
func host_start() -> void:
	for spot in [Vector3(-3, 0, -4), Vector3(1.5, 0, -5.5), Vector3(5.5, 0, -3)]:
		world.spawn_enemy("minion", spot)
func host_enemy_died(_enemy: Enemy) -> void:
	if world.living_enemies() == 0: world.host_finish(true)
func apply_state(new_state: Dictionary) -> void: state = new_state
func on_event(_kind: String, _data: Array) -> void: pass
