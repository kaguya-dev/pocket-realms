class_name WorldGlobe
extends Node3D
## Holds one of the little worlds (see Globes) and swaps it for another with a twirl.

const LEAST := 0.02        ## never quite flat, or the math breaks

var world_id := ""
var small := false
var _spin := 0.0
var _squash := Vector3.ONE
var _move: Tween

func _init(size: float) -> void:
	scale = Vector3.ONE * size
	small = size < 1.0

func _exit_tree() -> void:
	Globes.put_away(world_id)

## Films stop the scene they hide, so _process can't be the one to notice.
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and world_id != "" and is_inside_tree() and not is_visible_in_tree():
		Globes.put_away(world_id)

func _process(delta: float) -> void:
	rotation.y += delta * _spin
	_place()

func _place() -> void:
	if world_id != "":
		Globes.put(world_id, global_transform.scaled_local(_squash), small, is_visible_in_tree())

func show_now(id: String) -> void:
	if _move:
		_move.kill()
	_spin = 0.0
	_squash = Vector3.ONE
	_change(id)

## Whirls the old world flat and lets the new one spring up. `halfway` is called in between.
func swap(id: String, halfway := Callable()) -> void:
	if _move:
		_move.kill()
	_move = create_tween()
	_move.tween_property(self, "_squash", Vector3(1.15, LEAST, 1.15), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_move.parallel().tween_property(self, "_spin", 13.0, 0.2)
	_move.tween_callback(_change.bind(id))
	if halfway.is_valid():
		_move.tween_callback(halfway)
	_move.tween_property(self, "_squash", Vector3.ONE, 0.75).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_move.parallel().tween_property(self, "_spin", 0.0, 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _change(id: String) -> void:
	if world_id != id:
		Globes.put_away(world_id)
	world_id = id
	_place()
