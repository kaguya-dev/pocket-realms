class_name Iris
## Cartoon circle wipe that opens on a new scene.

static func open_on(scene: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	var rect := ColorRect.new()
	rect.color = UiKit.INK
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/iris.gdshader")
	rect.material = mat
	layer.add_child(rect)
	scene.add_child(layer)
	var tw := layer.create_tween()
	tw.tween_interval(0.1)
	tw.tween_method(func(v: float): mat.set_shader_parameter("open", v), 0.0, 1.1, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(layer.queue_free)
