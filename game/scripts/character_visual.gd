class_name CharacterVisual
extends Node3D
## A toy character: animations, held items, wind-up key, waddle, squash and hit flash.
## Heroes also have a LookLife: a face with feelings, glances and habits.

const KEY_LOWER := 0.15      ## handmade toys have a rounder back and their key sits in the middle of it, clear of the hair

static var around: Array[CharacterVisual] = []      ## every toy in the game, so toys can notice each other

var anim: AnimationPlayer
var key: Node3D
var waddle := 0.0          ## 0 = still, 1 = full waddle
var key_speed := 1.0
var life: LookLife         ## only heroes have one
var emote: Emotes          ## what it is showing right now, or null
var head_size := 1.0       ## for things that ride on the head

var _body := Node3D.new()  # squashes and waddles; this node itself only turns
var _materials: Array[ShaderMaterial] = []
var _held: Array[Node] = []
static var _rig: PackedScene               # kept, so its animations are loaded only once
var _skeleton: Skeleton3D
var _worn := {}                             # the parts, where they sit and the look, for LookSpace
var _crafted := false                       # which look it was made in, see LookParts.crafted
var _tall := 1.0
var _bend := 1.0
var _top := 2.4                             # see top()
var _spinner: Node3D                        # the propeller of a cap
var _cloth: Array[ShaderMaterial] = []      # materials that know about wind
var _drag := Vector3.ZERO
var _drag_speed := Vector3.ZERO
var _speed := Vector3.ZERO
var _lean := Vector2.ZERO                   # forward, sideways
var _last_yaw := 0.0
var _last_spot := Vector3.ZERO
var _loop := ""
var _busy := false
var _weapon_paint: ShaderMaterial
var _bow: ArcherBow         # the string and the dart of a bow
var _bow_model := ""        # which handmade bow, or ""
var _bow_up := -1.0         # 0 = carried at the side, 1 = raised to shoot
var _flash_tween: Tween
var _squash := 0.0
var _squash_speed := 0.0
var _step := 0.0
var _sway := 0.0

func _enter_tree() -> void:
	around.append(self)
	_last_spot = global_position

func _exit_tree() -> void:
	around.erase(self)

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
	_crafted = LookParts.crafted
	var look: Dictionary = loadout.look
	var plan := LookPlan.new(loadout)
	_worn = {"parts": plan.parts, "moved": plan.moved, "look": look}
	if _rig == null:
		_rig = load("res://assets/looks/rig.scn")
	var model: Node3D = _rig.instantiate()
	_body.add_child(model)
	model.scale = Vector3.ONE * LookBody.tall(look)
	anim = model.find_child("AnimationPlayer", true, false)
	anim.animation_finished.connect(func(_n): _end_one_shot())
	_skeleton = model.find_child("Skeleton3D", true, false)
	_tall = LookBody.tall(look)
	head_size = LookBody.head_size(look)
	_bend = bend
	var paint := Toy.look(plan.dyes, bend)
	paint.set_shader_parameter("glass", plan.glass)
	if _crafted and look.face != "none":      # the eyes stay behind their glasses
		paint.set_shader_parameter("face_lift", Vector2(0.0, 0.045 if look.beard in ["none", "stubble"] else 0.0))
	elif _crafted and not look.beard in ["none", "stubble"]:
		paint.set_shader_parameter("face_lift", Vector2(0.025, 0.0))
	_keep(paint)
	var toy := MeshInstance3D.new()
	toy.mesh = LookParts.mesh(plan.parts, plan.moved)
	toy.material_override = paint
	toy.extra_cull_margin = 0.6      # loose cloth and long hats
	toy.lod_bias = 0.5               # lighter versions from mission distance on
	_skeleton.add_child(toy)
	toy.skin = LookBody.skin(look, _skeleton)
	toy.skeleton = NodePath("..")
	_top = _hat_top(toy, look)
	life = LookLife.new(self, paint, look)
	_skeleton.add_child(life)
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

## How far above its feet a standing toy ends, with hat, horns and all.
func top() -> float: return _top

## The mesh knows its own height; heads of another size grow from the neck.
func _hat_top(toy: MeshInstance3D, look: Dictionary) -> float:
	var neck := _skeleton.get_bone_global_rest(_skeleton.find_bone("head")).origin.y
	return (neck + (toy.mesh.get_aabb().end.y - neck) * LookBody.head_size(look)) * _tall

func _add_key(plan: LookPlan, look: Dictionary) -> void:
	var brass := LookPlan.palette()
	brass[9] = GameData.look_color("key", look.key_color)
	key = _piece(["key_" + plan.key_shape], Toy.look(brass, _bend))
	_keep(key.material_override)
	var low := plan.key_low if plan.key_low > 0.0 or not _crafted else KEY_LOWER
	key.position = Vector3(0, 0.12 - low, -0.72 * lerpf(1.0, LookBody.wide(look), 0.5) - plan.key_back + (1.0 - plan.key_size) * 0.35)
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
	var now := LookParts.crafted
	LookParts.crafted = _crafted
	var plan := LookPlan.weapon(item)
	var paint := Toy.look(plan.dyes, bend, 0.02)
	paint.set_shader_parameter("glow", 0.10)      # blades stay readable in shade
	_keep(paint)
	_weapon_paint = paint
	_bow = null
	_bow_model = ""
	for hand in [["right", "handslot.r"], ["left", "handslot.l"]]:
		if plan[hand[0]].is_empty():
			continue
		var holder := _ride(hand[1])
		var node := _piece(plan[hand[0]], paint)
		node.scale = Vector3.ONE / _tall
		holder.add_child(node)
		_held.append(holder)
		if GameData.items()[item.id].moves == "bow":
			_bow = ArcherBow.new(item, _ride("handslot.r") if bend > 0.0 else null, bend)
			node.add_child(_bow)
			_bow_model = GameData.items()[item.id].model if _crafted else ""
			_bow_up = -1.0
			if _crafted: _hold_bow(0.0)
	LookParts.crafted = now

## Loose cloth and hair trail behind while the toy moves, and swing on when it stops.
func _blow(delta: float) -> void:
	if delta <= 0.0 or _cloth.is_empty() or not is_inside_tree():
		return
	var moved := (global_position - _last_spot) / delta
	_last_spot = global_position
	if moved.length_squared() > 1600.0:
		moved = Vector3.ZERO          # it was placed somewhere, not moved
	var before := _speed
	_speed = _speed.lerp(moved, 1.0 - exp(-16.0 * delta))
	_lean_into((_speed - before) / delta, delta)
	var step := minf(delta, 0.03)
	var want := (-_speed * 0.040 + Vector3.UP * (Vector2(_speed.x, _speed.z).length() * 0.012 + _squash * 0.25)).limit_length(0.34)
	if emote:
		want.y += emote.updraft
	_drag_speed += ((want - _drag) * 95.0 - _drag_speed * 10.0) * step
	var old := _drag
	_drag += _drag_speed * step
	if _drag.distance_squared_to(old) < 0.0000004:
		return
	for paint in _cloth:
		paint.set_shader_parameter(&"drag", _drag)
		if paint.next_pass:
			(paint.next_pass as ShaderMaterial).set_shader_parameter(&"drag", _drag)

## Leans into starting, stopping and turning.
func _lean_into(push: Vector3, delta: float) -> void:
	var turn := angle_difference(_last_yaw, global_rotation.y) / delta
	_last_yaw = global_rotation.y
	var ahead := global_basis.z.normalized()
	var fast := Vector2(_speed.x, _speed.z).length()
	var want := Vector2(clampf(ahead.dot(push) * 0.0045 + ahead.dot(_speed) * 0.006, -0.16, 0.16), clampf(-turn * fast * 0.0035, -0.13, 0.13))
	_lean = _lean.lerp(want, 1.0 - exp(-9.0 * delta))

func _process(delta: float) -> void:
	# A springy scale: squash on impact, then wobble back.
	_squash_speed += (-_squash * 420.0 - _squash_speed * 17.0) * minf(delta, 0.03)
	_squash += _squash_speed * minf(delta, 0.03)
	var s := clampf(_squash, -0.45, 0.45)
	_body.scale = Vector3(1.0 + s * 0.6, 1.0 - s, 1.0 + s * 0.6)
	_sway = lerpf(_sway, waddle, 1.0 - exp(-12.0 * delta))
	_step += delta * 13.0
	_body.position.y = absf(sin(_step)) * 0.16 * _sway
	_body.rotation.x = _lean.x
	_body.rotation.z = sin(_step) * 0.10 * _sway + _lean.y
	if emote:
		_show_emote(delta)
	var wind := key_speed
	if life:
		wind += life.key_boost
		life.resting = _loop == "Idle" and _sway < 0.05
		life.lying = _loop == "Lie_Idle"
		life.busy = _busy or emote != null
	if key:
		key.rotation.z += delta * (1.2 + 9.0 * _sway) * wind
	if _spinner:
		_spinner.rotate_object_local(Vector3.UP, delta * (3.0 + 16.0 * _sway) * key_speed)
	if _bow_model != "":
		_hold_bow(delta)
	_blow(delta)

## Plays an emote until it ends or the toy does something else.
func show_emote(id: String) -> void:
	if life == null or _busy and _loop == "" or _loop == "Lie_Idle":
		return
	_busy = false
	emote = Emotes.new(id)
	_lay_down(true)
	_play_loop()

## Where this toy is solid. Ready a moment later, or at once when `now`.
func space(now := false) -> LookSpace:
	var before := LookParts.crafted
	LookParts.crafted = _crafted
	var out := LookSpace.of(_worn.parts, _worn.moved, _worn.look, now)
	LookParts.crafted = before
	return out

func stop_emote() -> void:
	if emote and not emote.ending():
		emote.stop()
		_play_loop()

## Hands are needed, so whatever they hold is gone for a moment.
func _lay_down(gone: bool) -> void:
	for thing: Node3D in _held:
		thing.visible = not gone

func _show_emote(delta: float) -> void:
	var before := emote.ending()
	if not emote.step(self, delta):
		emote = null
		_body.rotation.y = 0.0
		_lay_down(false)
		return
	if emote.ending() and not before:
		_play_loop()
	_body.position.y += emote.lift
	_body.rotation.y = emote.turn.y
	_body.rotation.z += emote.turn.z

## Shows a feeling on the face for a while. See LookLife.FACES.
func feel(feeling: String, seconds := 1.0) -> void:
	if life:
		life.feel(feeling, seconds)

## The feeling that goes with a move.
func _feel_move(animation: String, seconds: float) -> void:
	if life == null:
		return
	life.stir()
	if animation == "Cheer":
		life.feel("joy", seconds + 1.2)
	elif animation == "Use_Item":
		life.feel("happy", seconds + 0.5)
	elif animation == "Jump_Land":
		life.feel("surprised", seconds)
	elif "Attack" in animation or "Throw" in animation or "Dodge" in animation or "Spellcast" in animation:
		life.feel("effort", seconds + 0.15)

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
	if animation != "Idle" and not (emote and EggEmotes.runs(emote.id)):
		stop_emote()
	if not _busy:
		_play_loop(speed)

func _play_loop(speed := 1.0) -> void:
	var animation := emote.below if emote and not emote.ending() and _loop == "Idle" else _loop
	if animation == "":
		return
	anim.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
	anim.play(animation, 0.12 if animation == _loop else 0.3, speed)

## Plays once, squeezed or stretched to last `seconds`.
func once(animation: String, seconds: float, hold := false) -> void:
	stop_emote()
	_busy = true
	_feel_move(animation, seconds)
	anim.stop(true)
	anim.get_animation(animation).loop_mode = Animation.LOOP_NONE      # all toys share it, and another may have danced to it
	anim.play(animation, 0.05, anim.get_animation(animation).length / seconds)
	if hold:
		_loop = ""

## Holds still in the middle of a move, until something else is played or unpose().
func pose(animation: String, at: float) -> void:
	stop_emote()
	_busy = true
	if life:
		life.feel("effort", 1.2)
	anim.play(animation, 0.12, 0.0)
	anim.seek(anim.get_animation(animation).length * at)

func unpose() -> void:
	_end_one_shot()

## Thrown away for a moment.
func show_weapon(on: bool) -> void:
	if emote == null:
		_lay_down(not on)

## Raises a bow to shoot and lowers it again.
func _hold_bow(delta: float) -> void:
	var want := 1.0 if _bow.part > 0.0 or str(anim.current_animation).begins_with("2H_Ranged") else 0.0
	if want == _bow_up:
		return
	_bow_up = move_toward(maxf(_bow_up, 0.0), want, delta * 9.0)
	var bow: Node3D = _bow.get_parent()
	bow.transform = ArcherBow.held(_bow_model, smoothstep(0.0, 1.0, _bow_up)).scaled(Vector3.ONE / _tall)

## How much the weapon shines.
func light_weapon(glow: float) -> void:
	if _weapon_paint:
		_weapon_paint.set_shader_parameter(&"glow", glow)

## 0 = the string is straight, 1 = fully drawn.
func draw_bow(part: float) -> void:
	if _bow:
		_bow.part = part

func _end_one_shot() -> void:
	if _busy and _loop != "":
		_busy = false
		_play_loop()

const BLINK_EVERY := 350       ## milliseconds
var _blinked := 0

## For bosses, whom four friends hit all the time: a faint blink now and then, so they keep their own colours.
func blink() -> void:
	if Time.get_ticks_msec() - _blinked > BLINK_EVERY:
		_blinked = Time.get_ticks_msec()
		flash(Color(1, 0.94, 0.82, 0.16), 0.1)

func flash(color := Color.WHITE, time := 0.16) -> void:
	if color.r > 0.9 and color.g < 0.45:
		feel("hurt", 0.55)
		stop_emote()
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(a: float):
		for m in _materials:
			m.set_shader_parameter("flash", Color(color, a)), 0.9 * color.a * Settings.flash(), 0.0, time)
