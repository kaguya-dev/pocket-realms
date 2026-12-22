class_name Enemy
extends CharacterBody3D
## Milestone 1 enemy: a target that takes knockback, can be thrown off the edge, dies
## and comes back. Only the host simulates it; everyone else shows a smoothed copy.

enum State { IDLE, WALK, DEAD }

var id := 0
var data: Dictionary
var hp := 60.0
var state := State.IDLE
var visual := CharacterVisual.new()
var home := Vector3.ZERO

var _interp := Interp.new()
var _stun := 0.0
var _respawn := 0.0
var _bar: MeshInstance3D
var _bar_mat: ShaderMaterial
var _shape: CollisionShape3D

func setup(enemy_id: int, kind: String, spawn: Vector3) -> void:
	id = enemy_id
	data = GameData.enemies()[kind]
	hp = data.hp
	home = spawn
	position = spawn
	collision_layer = 4
	collision_mask = 1 | 4
	_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.5
	capsule.height = 1.8
	_shape.shape = capsule
	_shape.position.y = 0.9
	add_child(_shape)
	add_child(visual)
	visual.setup(data.scene, [], Color("ff7eb0"))
	visual.loop("Idle_Combat")
	visual.rotation.y = GameCamera.YAW

	_bar = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.4, 0.3)
	_bar.mesh = quad
	_bar_mat = ShaderMaterial.new()
	_bar_mat.shader = preload("res://shaders/health_bar.gdshader")
	_bar.material_override = _bar_mat
	_bar.position.y = 2.6
	_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar.visible = false
	add_child(_bar)

func is_dead() -> bool:
	return state == State.DEAD

func apply(pos: Vector3, yaw: float, new_state: int, new_hp: float) -> void:
	hp = new_hp
	_bar.visible = hp < data.hp and hp > 0
	_bar_mat.set_shader_parameter("fill", hp / data.hp)
	_show_state(new_state)
	if not Net.is_host():
		_interp.push(pos, yaw)

func _show_state(new_state: int) -> void:
	if state == new_state:
		return
	var was := state
	state = new_state as State
	_shape.set_deferred("disabled", state == State.DEAD)
	if state == State.DEAD:
		visual.once("Death_C_Skeletons", 0.8, true)
		visual.waddle = 0.0
		if visual.key:
			visual.key.visible = false
		Fx.key_pop(get_parent(), global_position, Color("ff7eb0"))
	elif was == State.DEAD:
		visual.loop("Idle_Combat")
		visual.once("Spawn_Ground_Skeletons", 1.0)
		if visual.key:
			visual.key.visible = true
		Fx.dust(get_parent(), global_position)
	else:
		visual.waddle = 0.8 if state == State.WALK else 0.0
		visual.loop("Walking_D_Skeletons" if state == State.WALK else "Idle_Combat")

func show_hit() -> void:
	visual.flash()
	visual.squash(1.3)
	visual.hit_stop()
	if hp > 0 and state != State.DEAD:
		visual.once("Hit_A", 0.35)

# --- Host only -----------------------------------------------------------------------

func host_damage(amount: float, push: Vector3) -> bool:
	hp = maxf(hp - amount, 0.0)
	velocity = push * data.knockback + Vector3.UP * push.length() * 0.25
	_stun = 0.6
	if hp <= 0.0:
		_host_die()
		return true
	return false

func _host_die() -> void:
	hp = 0.0
	_respawn = data.respawn
	_show_state(State.DEAD)

func _process(_delta: float) -> void:
	if not Net.is_host():
		_interp.apply(self, visual)

func _physics_process(delta: float) -> void:
	if not Net.is_host():
		return
	_stun = maxf(_stun - delta, 0.0)
	if state == State.DEAD:
		_respawn -= delta
		if _respawn <= 0.0:
			hp = data.hp
			velocity = Vector3.ZERO
			global_position = home + Vector3.UP * 0.1
			_stun = 1.0
			_show_state(State.IDLE)
			return
	var drag := 14.0 if is_on_floor() else 2.0
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, drag * delta)
	var next := State.IDLE
	var to_home := home - global_position
	to_home.y = 0
	if state != State.DEAD and _stun <= 0.0 and is_on_floor() and to_home.length() > 0.4:
		flat = to_home.normalized() * data.walk_speed
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(flat.x, flat.z), 8.0 * delta)
		next = State.WALK
	velocity = Vector3(flat.x, velocity.y - 30.0 * delta, flat.z)
	if state != State.DEAD or position.y > -30.0:
		move_and_slide()
	if state != State.DEAD:
		if position.y < -9.0:
			_host_die()
		else:
			_show_state(next)
