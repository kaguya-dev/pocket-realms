class_name LobbyCamera
extends Camera3D
## Glides between views and keeps the subject in the part of the screen that panels leave open.
## A view is {focus, height: how much of the world fits vertically, lift, free: open share of the width},
## and may say how many metres behind the focus things stay sharp.

const FOV := 30.0
## Where to look on a toy: [height above its feet, view height].
const FRAMES := {"whole": [1.1, 4.9], "head": [1.72, 3.1], "hat": [1.95, 3.7], "body": [1.0, 3.7], "legs": [0.62, 2.9], "pet": [0.75, 3.2]}

var goal := {}
var now := {}

func _init() -> void:
	fov = FOV
	far = 120.0
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = Settings.get_value("blur")
	Settings.changed.connect(func(): lens.dof_blur_far_enabled = Settings.get_value("blur"))
	lens.dof_blur_far_transition = 9.0
	lens.dof_blur_amount = 0.045
	attributes = lens

static func on_toy(feet: Vector3, frame: String, free: float) -> Dictionary:
	var f: Array = FRAMES[frame]
	return {"focus": feet + Vector3(0, f[0], 0), "height": f[1], "lift": 0.15 * f[1], "free": free}

func view(wanted: Dictionary) -> void:
	goal = wanted
	if now.is_empty():
		jump()

func jump() -> void:
	now = goal.duplicate()
	_place()

func aspect() -> float:
	var size := get_viewport().get_visible_rect().size
	return size.x / size.y

func _process(delta: float) -> void:
	for key in goal:
		now[key] = lerp(now[key], goal[key], 1.0 - exp(-5.0 * delta))
	_place()

func _place() -> void:
	if now.is_empty():
		return
	var distance: float = now.height / 2.0 / tan(deg_to_rad(FOV / 2.0))
	var half_width: float = now.height / 2.0 * aspect()
	position = now.focus + Vector3((1.0 - now.free) * half_width, now.lift, distance)
	rotation = Vector3(-atan2(now.lift, distance), 0, 0)
	(attributes as CameraAttributesPractical).dof_blur_far_distance = distance + now.get("sharp", 1.8)

## The turn that makes something standing at `spot` look at the camera.
func facing(spot: Vector3) -> float:
	var to := position - spot
	return atan2(to.x, to.z) * 0.8
