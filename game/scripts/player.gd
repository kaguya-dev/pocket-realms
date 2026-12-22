class_name Player
extends CharacterBody3D
## The local player simulates movement here; remote players are smoothed puppets.

enum State { IDLE, RUN, DODGE, FALL }

const SPEED := 6.8
const ACCEL := 60.0
const DODGE_SPEED := 15.0
const DODGE_TIME := 0.3
const DODGE_COOLDOWN := 0.8
const GRAVITY := 30.0
const FALL_LIMIT := -9.0
const SEND_RATE := 1.0 / 30.0

var id := 0
var is_local := false
var hp := 100.0
var state := State.IDLE
var visual := CharacterVisual.new()
var dodge_cooldown := 0.0
var controls_enabled := true
var aim_hint := Vector3.ZERO         ## where the mouse points, 0..1 long; the camera leans that way
var aim_override := Vector3.ZERO     ## used by the autopilot instead of the mouse

var _interp := Interp.new()
var _dodge_time := 0.0
var _dodge_dir := Vector3.FORWARD
var _attack_time := 0.0
var _attack_buffered := false
var _combo_step := 0
var _combo_window := 0.0
var _lunge := Vector3.ZERO
var _safe_pos := Vector3.ZERO
var _send_timer := 0.0
var _using_pad := false
var _tag: Label3D

func setup(peer_id: int, info: Dictionary, spawn: Vector3) -> void:
	id = peer_id
	is_local = id == Net.my_id()
	name = "Player%d" % id
	position = spawn
	_safe_pos = spawn
	collision_layer = 2
	collision_mask = 1 | 4 if is_local else 0
	floor_snap_length = 0.3

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)

	var hero: Dictionary = GameData.heroes()[info.hero]
	add_child(visual)
	visual.setup(hero.scene, hero.show)
	visual.once("Jump_Land", 0.7)
	visual.loop("Idle")

	var color := GameData.SLOT_COLORS[info.slot]
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.66
	torus.outer_radius = 0.86
	torus.rings = 32
	ring.mesh = torus
	ring.scale.y = 0.2
	ring.position.y = 0.05
	ring.material_override = Toy.solid(color, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

	var tag := Label3D.new()
	tag.text = info.name
	tag.font = UiKit.title_font()
	tag.modulate = color.lightened(0.45)
	tag.outline_modulate = UiKit.INK
	tag.font_size = 44
	tag.outline_size = 16
	tag.pixel_size = 0.0075
	_tag = tag
	tag.position.y = 2.95
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	add_child(tag)

func push_state(pos: Vector3, yaw: float, new_state: int, new_hp: float) -> void:
	hp = new_hp
	if not is_local:
		_interp.push(pos, yaw)
		_set_state(new_state)

func play_attack(step: int) -> void:
	var move: Dictionary = GameData.combat().combo[step]
	visual.once(move.anim, move.time * 1.15)
	visual.squash(-0.5 if step < 2 else -0.9)
	Fx.slash(self, visual.rotation.y, move.range, move.arc, step == 1, move.windup, step == 2)

func _set_state(new_state: int) -> void:
	if state == new_state:
		return
	var was := state
	state = new_state as State
	visual.waddle = 1.0 if state == State.RUN else 0.0
	if was == State.FALL or was == State.DODGE:
		visual.squash(0.8)
	match state:
		State.IDLE: visual.loop("Idle")
		State.RUN: visual.loop("Running_A", 1.15)
		State.DODGE:
			visual.loop("Running_A", 1.15)
			visual.once("Dodge_Forward", DODGE_TIME)
			visual.squash(-1.0)
			Fx.dust(get_parent(), global_position)
		State.FALL: visual.loop("Jump_Idle")

func _process(_delta: float) -> void:
	if not is_local:
		_interp.apply(self, visual)
	else:
		_update_aim_hint()
	var cam := get_viewport().get_camera_3d() as GameCamera
	if cam:
		_tag.position.y = 2.95 - Toy.drop(global_position, cam._focus)

func _update_aim_hint() -> void:
	aim_hint = Vector3.ZERO
	if _using_pad or not controls_enabled or Autopilot.active:
		return
	var view := get_viewport().get_visible_rect().size
	var m := ((get_viewport().get_mouse_position() / view) * 2.0 - Vector2.ONE).limit_length(1.0)
	aim_hint = Vector3(m.x, 0, m.y).rotated(Vector3.UP, GameCamera.YAW)

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		_using_pad = true
	elif event is InputEventMouse or event is InputEventKey:
		_using_pad = false

func _unhandled_input(event: InputEvent) -> void:
	if is_local and controls_enabled and event.is_action_pressed("attack"):
		_attack_buffered = true

func _physics_process(delta: float) -> void:
	if not is_local:
		return
	var stick := Vector2.ZERO
	if controls_enabled:
		stick = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var wish := Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, GameCamera.YAW)
	dodge_cooldown = maxf(dodge_cooldown - delta, 0.0)
	_attack_time = maxf(_attack_time - delta, 0.0)
	_combo_window = maxf(_combo_window - delta, 0.0)
	_dodge_time = maxf(_dodge_time - delta, 0.0)
	_lunge = _lunge.move_toward(Vector3.ZERO, 40.0 * delta)

	if controls_enabled and Input.is_action_just_pressed("dodge") and dodge_cooldown <= 0.0 and is_on_floor():
		dodge_cooldown = DODGE_COOLDOWN
		_dodge_time = DODGE_TIME
		_dodge_dir = wish.normalized() if wish.length() > 0.1 else visual.basis.z
		visual.rotation.y = atan2(_dodge_dir.x, _dodge_dir.z)
		_attack_time = 0.0      # a dodge cancels an attack
		_attack_buffered = false
		_lunge = Vector3.ZERO
	elif _dodge_time <= 0.0 and _attack_time <= 0.0 and is_on_floor():
		if _attack_buffered:
			_start_attack()

	var flat := Vector3(velocity.x, 0, velocity.z)
	if _dodge_time > 0.0:
		flat = _dodge_dir * DODGE_SPEED
	elif _attack_time > 0.0:
		flat = wish * SPEED * 0.25 + _lunge
		# Attacks never carry you off an edge; only walking or dodging can.
		if is_on_floor() and flat.length() > 0.1 and not _ground_at(global_position + flat.normalized() * 0.8):
			flat = Vector3.ZERO
			_lunge = Vector3.ZERO
	else:
		flat = flat.limit_length(SPEED).move_toward(wish * SPEED, ACCEL * delta)
		if wish.length() > 0.1:
			visual.rotation.y = lerp_angle(visual.rotation.y, atan2(wish.x, wish.z), 1.0 - exp(-18.0 * delta))
	velocity = Vector3(flat.x, velocity.y - GRAVITY * delta, flat.z)
	move_and_slide()

	if _dodge_time > 0.0:
		_set_state(State.DODGE)
	elif not is_on_floor() and velocity.y < -4.0:
		_set_state(State.FALL)
	else:
		_set_state(State.RUN if wish.length() > 0.1 and _attack_time <= 0.0 else State.IDLE)

	_track_safe_ground()
	if position.y < FALL_LIMIT:
		_return_to_ground()

	_send_timer += delta
	if _send_timer >= SEND_RATE:
		_send_timer = fmod(_send_timer, SEND_RATE)
		Net.submit_state.rpc_id(1, global_position, visual.rotation.y, state)

func _start_attack() -> void:
	_attack_buffered = false
	var combo: Array = GameData.combat().combo
	_combo_step = (_combo_step + 1) % combo.size() if _combo_window > 0.0 else 0
	var move: Dictionary = combo[_combo_step]
	_attack_time = move.time
	_combo_window = move.time + 0.35
	var aim := _aim_direction()
	visual.rotation.y = atan2(aim.x, aim.z)
	_lunge = aim * move.lunge
	play_attack(_combo_step)
	Net.submit_attack.rpc_id(1, _combo_step, global_position, visual.rotation.y)

func _aim_direction() -> Vector3:
	if aim_override != Vector3.ZERO:
		return aim_override.normalized()
	var cam := get_viewport().get_camera_3d()
	if not _using_pad and cam:
		var mouse := get_viewport().get_mouse_position()
		var ground := Plane(Vector3.UP, global_position.y + 0.9)
		var hit: Variant = ground.intersects_ray(cam.project_ray_origin(mouse), cam.project_ray_normal(mouse))
		if hit != null:
			var dir: Vector3 = hit - global_position
			dir.y = 0
			if dir.length() > 0.2:
				return dir.normalized()
	return visual.basis.z

## Remembers the last spot with solid ground all around it, so falls return you there.
func _track_safe_ground() -> void:
	if not is_on_floor() or _dodge_time > 0.0:
		return
	for offset: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		if not _ground_at(global_position + offset * 1.1):
			return
	_safe_pos = global_position

func _ground_at(pos: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP, pos + Vector3.DOWN, 1)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _return_to_ground() -> void:
	global_position = _safe_pos + Vector3.UP * 0.2
	velocity = Vector3.ZERO
	visual.once("Jump_Land", 0.4)
	Net.submit_fell.rpc_id(1)
