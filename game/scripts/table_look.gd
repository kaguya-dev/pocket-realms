class_name TableLook
## What the toys of Dicey Heights share: one body, one tween, and a shape kept per name.

var toy := Node3D.new()
var _mat: ShaderMaterial
var _tween: Tween

func _init(visual: CharacterVisual, line := 0.026) -> void:
	HauntedKit.bare(visual)
	visual._body.add_child(toy)
	_mat = HauntedKit.paint(visual, line)
	_build(visual)

func _build(_visual: CharacterVisual) -> void: pass

func move(_age: float, _speed: float, _delta: float, _dizzy: bool) -> void: pass

func _part(name: String, shape: Callable, pos := Vector3.ZERO, parent: Node3D = toy) -> MeshInstance3D:
	return HauntedKit.put(parent, HauntedKit.once("t_" + name, shape), _mat, pos)

func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = toy.create_tween()
	return _tween

## Back to standing, whatever it was doing.
func rest() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(toy, "position", Vector3.ZERO, 0.15)
	tw.tween_property(toy, "rotation", Vector3.ZERO, 0.2)
	tw.tween_property(toy, "scale", Vector3.ONE, 0.15)

## Tips over like any other piece.
func fall() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(toy, "rotation", Vector3(-PI / 2.0, 0, 0.3), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position", Vector3(0, 0.35, 0), 0.4)
	tw.tween_property(toy, "scale", Vector3.ONE, 0.1)

## Angry eyebrows over DesertKit.eyes.
static func brows(kit: HauntedKit, apart: float, size: float, pos: Vector3, color := HauntedKit.INK) -> HauntedKit:
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(size * 1.9, size * 0.5, size * 0.5), color, pos + Vector3(side * apart, size * 1.25, size * 0.3), Vector3(0, 0, side * 0.42))
	return kit
