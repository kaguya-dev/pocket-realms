class_name TurningView
extends SubViewportContainer
## One toy turning slowly on a small round stand, in a world of its own. Drag it to turn it yourself.

var _view := SubViewport.new()
var _table := Node3D.new()
var _cam := Camera3D.new()
var _toy: Node3D
var _still := 0.0              ## seconds until it turns by itself again

func _init(size_px: Vector2) -> void:
	custom_minimum_size = size_px
	stretch = true
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	_view.add_child(_table)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 32, 0)
	sun.light_color = Color("fff0d0")
	sun.light_energy = 1.1
	_view.add_child(sun)
	_cam.fov = 24
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b9aef2")
	env.ambient_light_energy = 0.75
	_cam.environment = env
	_view.add_child(_cam)

## `make` gets the node to build on and returns the toy.
func show_toy(make: Callable) -> void:
	if is_instance_valid(_toy):
		_toy.queue_free()
	_toy = make.call(_table)
	_table.rotation.y = 0.0
	var tall := _height()
	_table.rotation.y = 0.35
	var far := tall * 2.75
	_cam.position = Vector3(0, tall * 0.72, far)
	_cam.rotation = Vector3(-0.09, 0, 0)
	_cam.position.y = tall * 0.5 + tan(0.09) * far

## How much room it needs, whatever hat, key or crane it carries.
func _height() -> float:
	var box := AABB()
	for node: MeshInstance3D in _toy.find_children("*", "MeshInstance3D", true, false):
		if node.is_visible_in_tree() and node.mesh:
			var to := Transform3D.IDENTITY
			var up: Node = node
			while up != _table:
				if up is Node3D:
					to = up.transform * to
				up = up.get_parent()
			box = box.merge(to * node.get_aabb())
	return clampf(maxf(box.end.y, maxf(box.size.x, box.size.z) * 0.8), 0.8, 6.0)

func empty() -> void:
	if is_instance_valid(_toy):
		_toy.queue_free()

func _process(delta: float) -> void:
	_still = maxf(_still - delta, 0.0)
	if _still <= 0.0:
		_table.rotation.y += delta * 0.6

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_table.rotation.y += event.relative.x * 0.012
		_still = 2.0
		accept_event()
