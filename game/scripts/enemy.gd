class_name Enemy
extends CharacterBody3D
## Base for every enemy. The host simulates it; everyone else shows a smoothed copy.

enum State { IDLE, WALK, WINDUP, ATTACK, DEAD }

var world: Node
var id := 0
var kind := ""
var data: Dictionary
var hp := 1.0
var max_hp := 1.0
var damage := 10.0          ## already scaled for level and difficulty
var body_radius := 0.5
var state := State.IDLE
var gone := false           ## host: remove me
var visual := CharacterVisual.new()

var _interp := Interp.new()
var _stun := 0.0
var _dead_time := 0.0
var _bar: MeshInstance3D
var _bar_mat: ShaderMaterial
var _shape: CollisionShape3D

func setup(enemy_id: int, enemy_kind: String, spawn: Vector3) -> void:
	id = enemy_id
	kind = enemy_kind
	data = GameData.enemies()[kind]
	max_hp = data.hp
	hp = max_hp
	position = spawn
	collision_layer = 4
	collision_mask = 1 | 4
	_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = body_radius
	capsule.height = maxf(1.8, body_radius * 2.0)
	_shape.shape = capsule
	_shape.position.y = capsule.height / 2.0
	add_child(_shape)
	add_child(visual)
	_build_visual()
	_build_bar()

func _build_visual() -> void:
	visual.setup(data.scene, [], Color("ff7eb0"))
	visual.loop("Idle_Combat")
	visual.once("Spawn_Ground_Skeletons", 0.8)

func _build_bar() -> void:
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
	_bar.visible = hp < max_hp and hp > 0
	_bar_mat.set_shader_parameter("fill", hp / max_hp)
	_show_state(new_state)
	if not Net.is_host():
		_interp.push(pos, yaw)

func _show_state(new_state: int) -> void:
	if state == new_state:
		return
	state = new_state as State
	_shape.set_deferred("disabled", state == State.DEAD)
	if state == State.DEAD:
		_show_death()
	else:
		visual.waddle = 0.8 if state == State.WALK else 0.0
		visual.loop("Walking_D_Skeletons" if state == State.WALK else "Idle_Combat")

func _show_death() -> void:
	visual.once("Death_C_Skeletons", 0.8, true)
	visual.waddle = 0.0
	if visual.key:
		visual.key.visible = false
	Fx.key_pop(get_parent(), global_position, Color("ff7eb0"))

func show_hit() -> void:
	visual.flash()
	visual.squash(1.3)
	visual.hit_stop()

# --- Host only -----------------------------------------------------------------------

func host_damage(amount: float, push: Vector3) -> bool:
	hp = maxf(hp - amount, 0.0)
	velocity = push * data.knockback + Vector3.UP * push.length() * 0.25 * data.knockback
	_stun = 0.35
	if hp <= 0.0:
		_host_die()
		return true
	return false

func _host_die() -> void:
	hp = 0.0
	_show_state(State.DEAD)
	world.host_enemy_died(self)

func _process(_delta: float) -> void:
	if not Net.is_host():
		_interp.apply(self, visual)

func _physics_process(delta: float) -> void:
	if not Net.is_host():
		return
	_stun = maxf(_stun - delta, 0.0)
	if state == State.DEAD:
		_dead_time += delta
		gone = _dead_time > 1.6
	var drag := 14.0 if is_on_floor() else 2.0
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, drag * delta)
	if state != State.DEAD and _stun <= 0.0 and is_on_floor():
		flat = _host_think(delta)
	velocity = Vector3(flat.x, velocity.y - 30.0 * delta, flat.z)
	move_and_slide()
	if state != State.DEAD and position.y < -9.0:
		_host_die()

## Decide what to do. Returns the wanted ground velocity. The enemy agent replaces this.
func _host_think(delta: float) -> Vector3:
	var target: Dictionary = world.host_nearest_target(global_position)
	if target.is_empty() or global_position.distance_to(target.pos) < 1.6:
		_show_state(State.IDLE)
		return Vector3.ZERO
	var dir: Vector3 = ((target.pos - global_position) * Vector3(1, 0, 1)).normalized()
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(dir.x, dir.z), 8.0 * delta)
	_show_state(State.WALK)
	return dir * data.speed
