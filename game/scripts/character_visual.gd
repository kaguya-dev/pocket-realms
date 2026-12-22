class_name CharacterVisual
extends Node3D
## A toy character: animations, held items, wind-up key, waddle, squash and hit flash.

var anim: AnimationPlayer
var key: Node3D
var waddle := 0.0          ## 0 = still, 1 = full waddle
var key_speed := 1.0

var _body := Node3D.new()  # squashes and waddles; this node itself only turns
var _materials: Array[ShaderMaterial] = []
var _loop := ""
var _busy := false
var _flash_tween: Tween
var _squash := 0.0
var _squash_speed := 0.0
var _step := 0.0
var _sway := 0.0

func setup(scene_path: String, show_items: Array = [], key_color := Color("ffc53d"), bend := 1.0) -> void:
	add_child(_body)
	var model: Node3D = load(scene_path).instantiate()
	_body.add_child(model)
	anim = model.find_child("AnimationPlayer", true, false)
	anim.animation_finished.connect(func(_n): _end_one_shot())
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if str(mesh.get_parent().name).to_lower().contains("handslot"):
			mesh.visible = str(mesh.name) in show_items
	_materials = Toy.paint(model, 0.026, bend)
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false)
	if skeleton and bend > 0.0:
		var back := BoneAttachment3D.new()
		back.bone_name = "chest"
		skeleton.add_child(back)
		key = Toy.wind_up_key(key_color)
		key.position = Vector3(0, 0.12, -0.72)
		back.add_child(key)

func _process(delta: float) -> void:
	# A springy scale: squash on impact, then wobble back.
	_squash_speed += (-_squash * 420.0 - _squash_speed * 17.0) * minf(delta, 0.03)
	_squash += _squash_speed * minf(delta, 0.03)
	var s := clampf(_squash, -0.45, 0.45)
	_body.scale = Vector3(1.0 + s * 0.6, 1.0 - s, 1.0 + s * 0.6)
	_sway = lerpf(_sway, waddle, 1.0 - exp(-12.0 * delta))
	_step += delta * 13.0
	_body.position.y = absf(sin(_step)) * 0.16 * _sway
	_body.rotation.z = sin(_step) * 0.10 * _sway
	if key:
		key.rotation.z += delta * (1.2 + 9.0 * _sway) * key_speed

func squash(amount: float) -> void:
	_squash_speed += amount * 22.0

## Freezes the animation for a few frames so hits feel solid.
func hit_stop(time := 0.06) -> void:
	anim.speed_scale = 0.05
	await get_tree().create_timer(time).timeout
	anim.speed_scale = 1.0

## Looping base animation. Ignored while a one-shot plays, then picked up again.
func loop(animation: String, speed := 1.0) -> void:
	if _loop == animation:
		return
	_loop = animation
	if not _busy:
		_play_loop(speed)

func _play_loop(speed := 1.0) -> void:
	if _loop == "":
		return
	anim.get_animation(_loop).loop_mode = Animation.LOOP_LINEAR
	anim.play(_loop, 0.12, speed)

## Plays once, squeezed or stretched to last `seconds`.
func once(animation: String, seconds: float, hold := false) -> void:
	_busy = true
	anim.stop(true)
	anim.play(animation, 0.05, anim.get_animation(animation).length / seconds)
	if hold:
		_loop = ""

func _end_one_shot() -> void:
	if _busy and _loop != "":
		_busy = false
		_play_loop()

func flash(color := Color.WHITE, time := 0.16) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(a: float):
		for m in _materials:
			m.set_shader_parameter("flash", Color(color, a)), 0.9, 0.0, time)
