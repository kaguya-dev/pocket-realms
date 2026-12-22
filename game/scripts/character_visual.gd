class_name CharacterVisual
extends Node3D
## A toy character: animations, held items, wind-up key, waddle, squash and hit flash.

var anim: AnimationPlayer
var key: Node3D
var waddle := 0.0          ## 0 = still, 1 = full waddle
var key_speed := 1.0

var _body := Node3D.new()  # squashes and waddles; this node itself only turns
var _materials: Array[ShaderMaterial] = []
var _held: Array[Node] = []
static var _rig: PackedScene               # kept, so its animations are loaded only once
var _skeleton: Skeleton3D
var _tall := 1.0
var _bend := 1.0
var _spinner: Node3D                        # the propeller of a cap
var _cloth: Array[ShaderMaterial] = []      # materials that know about wind
var _drag := Vector3.ZERO
var _last_spot := Vector3.ZERO
var _loop := ""
var _busy := false
var _flash_tween: Tween
var _squash := 0.0
var _squash_speed := 0.0
var _step := 0.0
var _sway := 0.0

func setup(scene_path: String, show_items: Array = [], key_color := Color("ffc53d"), bend := 1.0) -> void:
	add_child(_body)
	var model: Node3D = Toy.scene(scene_path).instantiate()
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

## Builds a player's toy from its look, class and equipment: {look, equip}. See LookPlan.
func setup_hero(loadout: Dictionary, bend := 1.0) -> void:
	add_child(_body)
	var look: Dictionary = loadout.look
	var plan := LookPlan.new(loadout)
	if _rig == null:
		_rig = load("res://assets/looks/rig.scn")
	var model: Node3D = _rig.instantiate()
	_body.add_child(model)
	model.scale = Vector3.ONE * LookBody.tall(look)
	anim = model.find_child("AnimationPlayer", true, false)
	anim.animation_finished.connect(func(_n): _end_one_shot())
	_skeleton = model.find_child("Skeleton3D", true, false)
	_tall = LookBody.tall(look)
	_bend = bend
	var paint := Toy.look(plan.dyes, bend)
	_keep(paint)
	var toy := MeshInstance3D.new()
	toy.mesh = LookParts.mesh(plan.parts, plan.moved)
	toy.material_override = paint
	toy.extra_cull_margin = 0.6      # loose cloth and long hats
	_skeleton.add_child(toy)
	toy.skin = LookBody.skin(look, _skeleton)
	toy.skeleton = NodePath("..")
	_add_key(plan, look)
	if plan.spins:
		var head := _ride("head")
		_spinner = _piece(["spin_cap"], paint)
		_spinner.position = Vector3(0, 0.56 + 0.70, -0.125) * LookBody.head_size(look)
		_spinner.rotation.x = deg_to_rad(-10.2)
		head.add_child(_spinner)
	if plan.sparkles and bend > 0.0:
		_body.add_child(Toy.twinkle())
	hold(loadout.equip.get("weapon", {}), bend)

func _add_key(plan: LookPlan, look: Dictionary) -> void:
	var brass := LookPlan.palette()
	brass[9] = GameData.look_color("key", look.key_color)
	key = _piece(["key_" + plan.key_shape], Toy.look(brass, _bend))
	_keep(key.material_override)
	key.position = Vector3(0, 0.12, -0.72 * lerpf(1.0, LookBody.wide(look), 0.5) - plan.key_back + (1.0 - plan.key_size) * 0.35)
	key.scale = Vector3.ONE * plan.key_size
	_ride("chest").add_child(key)

## One rigid object made of sculpted parts.
func _piece(parts: Array, paint: ShaderMaterial) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = LookParts.mesh(parts, {}, false)
	node.material_override = paint
	return node

## Something that follows a bone.
func _ride(bone: String) -> BoneAttachment3D:
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone
	_skeleton.add_child(holder)
	return holder

func _keep(paint: ShaderMaterial) -> void:
	_materials.append(paint)
	_cloth.append(paint)

## Shows the weapon's model in the right hand (and the other one, for pairs).
func hold(item: Dictionary, bend := 1.0) -> void:
	for old in _held:
		old.queue_free()
	_held.clear()
	if item.is_empty():
		return
	var plan := LookPlan.weapon(item)
	var paint := Toy.look(plan.dyes, bend, 0.02)
	paint.set_shader_parameter("glow", 0.10)      # blades stay readable in shade
	_keep(paint)
	for hand in [["right", "handslot.r"], ["left", "handslot.l"]]:
		if plan[hand[0]].is_empty():
			continue
		var holder := _ride(hand[1])
		var node := _piece(plan[hand[0]], paint)
		node.scale = Vector3.ONE / _tall
		holder.add_child(node)
		_held.append(holder)

## Loose cloth trails behind while the toy moves.
func _blow(delta: float) -> void:
	if delta <= 0.0 or _cloth.is_empty() or not is_inside_tree():
		return
	var speed := (global_position - _last_spot) / delta
	_last_spot = global_position
	if speed.length() > 40.0:
		speed = Vector3.ZERO          # it was placed somewhere, not moved
	var want := (-speed * 0.040 + Vector3.UP * Vector2(speed.x, speed.z).length() * 0.012).limit_length(0.34)
	_drag = _drag.lerp(want, 1.0 - exp(-7.0 * delta))
	for paint in _cloth:
		paint.set_shader_parameter("drag", _drag)
		(paint.next_pass as ShaderMaterial).set_shader_parameter("drag", _drag)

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
	if _spinner:
		_spinner.rotate_object_local(Vector3.UP, delta * (3.0 + 16.0 * _sway) * key_speed)
	_blow(delta)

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
