class_name Iris
## Cartoon circle wipe that opens on a new scene.

## `first` may be something to wait for behind the closed iris. `sign` is the name of the place:
## it is there while things load and stays for a moment.
static func open_on(scene: Node, first := Callable(), sign := "") -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	var rect := ColorRect.new()
	rect.color = UiKit.INK
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/iris.gdshader")
	mat.set_shader_parameter("open", 0.0)
	rect.material = mat
	layer.add_child(rect)
	scene.add_child(layer)
	var words := _add_sign(layer, sign) if sign != "" else null
	if first.is_valid():
		await first.call()
		if not is_instance_valid(layer):
			return
	var tw := layer.create_tween()
	tw.tween_interval(0.1)
	tw.tween_method(func(v: float): mat.set_shader_parameter("open", v), 0.0, 1.1, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if words:
		tw.tween_interval(0.9)
		tw.tween_property(words, "modulate:a", 0.0, 0.5)
	tw.tween_callback(layer.queue_free)

static func _add_sign(layer: CanvasLayer, text: String) -> Label:
	var words := UiKit.sign_text(text, 52, UiKit.GOLD)
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.anchor_top = 0.4      # below the toy in the middle: the signs to read stand above it
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(words)
	return words
