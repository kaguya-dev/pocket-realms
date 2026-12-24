class_name Shades
extends Node3D
## Dark glasses that drop onto a toy's nose, stay a moment and pop off again.

const STAY := 3.2

static func put_on(visual: CharacterVisual) -> void:
	if visual.life == null or visual.has_meta("shades"):
		return
	visual.set_meta("shades", true)
	var glasses := Shades.new()
	var head := visual._ride("head")
	head.add_child(glasses)
	Inked.put(glasses, "shades", func(kit: LevelKit):
		var dark := Color("2b2438")
		for side: float in [-1.0, 1.0]:
			kit.at(Vector3(side * 0.22, 0.0, 0.0), Basis(Vector3.UP, side * 0.28)).box(Vector3(0.36, 0.22, 0.07), Vector3.ZERO, dark, 0.05)
			kit.at(Vector3(side * 0.22 - 0.06, 0.03, 0.045), Basis(Vector3.UP, side * 0.28) * Basis(Vector3.BACK, 0.6)).box(Vector3(0.05, 0.16, 0.02), Vector3.ZERO, Color("cfe4ff"), 0.01)
			kit.at(Vector3(side * 0.42, 0.05, -0.2)).box(Vector3(0.05, 0.05, 0.42), Vector3.ZERO, dark, 0.02)
		kit.at(Vector3.ZERO).box(Vector3(0.16, 0.06, 0.06), Vector3(0, 0.05, 0.03), dark, 0.02), Vector3.ZERO, 0.02)
	var rest := Vector3(0, 0.42, 0.50) * visual.head_size
	glasses.position = rest + Vector3.UP * 1.1
	var tw := glasses.create_tween()
	tw.tween_property(glasses, "position", rest, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(STAY)
	tw.tween_property(glasses, "position:y", rest.y + 0.9, 0.25).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(glasses, "scale", Vector3.ONE * 0.05, 0.25)
	tw.tween_callback(func():
		visual.remove_meta("shades")
		head.queue_free())
