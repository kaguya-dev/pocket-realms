class_name Enemy
extends CharacterBody3D
## Base for every enemy. The host simulates it; everyone else shows a smoothed copy.
## Each kind (foe_*.gd, boss_winder.gd) only decides where to walk and what to do next.
## An attack is a plan: a list of [seconds, what to do] that the host plays through.

enum State { IDLE, WALK, WINDUP, ATTACK, DEAD, STAGGER }

const FIERCER := 2              ## from this difficulty on, one more may attack at once
const NOTICE := 18.0            ## how far away a player wakes it up
const STEPS := [0.45, 0.9, 1.35, 1.8, 2.3]     ## detours to try around obstacles, in radians

var world: Node
var id := 0
var kind := ""
var data: Dictionary
var look: Dictionary
var hp := 1.0
var max_hp := 1.0
var level := 1              ## host only: what it was made for, a boss is one above the others
var damage := 10.0          ## already scaled for level and difficulty
var body_radius := 0.5
var mark := 0                ## see Champion; set before setup()
var champion: Champion
var state := State.IDLE
var tied_until := 0.0       ## host: tangled up until then, and easier to hurt
var asleep_until := 0.0     ## host: sleeps until then, or until it is hit hard
var gone := false           ## host: remove me
var visual := CharacterVisual.new()

var _ghost := false         ## nobody bumps into it right now
var _interp := Interp.new()
var _stun := 0.0
var _dead_time := 0.0
var _dead_for := 1.6        ## how long the broken toy stays around
var _bar: MeshInstance3D
var _bar_mat: ShaderMaterial
var _shape: CollisionShape3D
var _belly: AnimatableBody3D

# Host only
var _target := {}
var _attacking := 0         ## player id this one has a turn to attack; 0 = waiting for a turn
var _rest := 0.0            ## seconds until it may attack again
var _plan: Array = []
var _clock := 0.0
var _motion := Vector3.ZERO ## how the current plan moves the body
var _way := Vector3.ZERO
var _way_age := 0.0
var _side := 1.0
var _free_time := 1.0

func setup(enemy_id: int, enemy_kind: String, spawn: Vector3) -> void:
	id = enemy_id
	kind = enemy_kind
	data = _info()
	look = data.look
	_fit_size()
	max_hp = data.hp
	hp = max_hp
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
	if body_radius > 0.6:
		_build_belly()
	add_child(visual)
	_build_visual()
	_build_bar()
	if mark != Champion.NONE:
		champion = Champion.new(self)
		add_child(champion)
	_side = 1.0 if id % 2 else -1.0
	_way_age = randf() * 0.1
	_rest = randf_range(1.0, 1.8)

func _info() -> Dictionary: return GameData.enemies()[kind]

## Champions, and everybody in a mission of giants. Bosses have arenas made for their size.
func _fit_size() -> void:
	if kind == world.realm.plan.world.boss or data.has("own_size"):
		return
	var size := Champion.of(mark, "size") * Modifiers.value("size")
	if size != 1.0:
		look = look.duplicate()
		look.size *= size
		body_radius *= lerpf(1.0, size, 0.7)

## Big toys walk on small feet but block players with their full width. The capsule reaches
## below the floor so its sides are straight; a round belly would push players down.
func _build_belly() -> void:
	var tub := CapsuleShape3D.new()
	tub.radius = body_radius
	tub.height = 4.0 + body_radius * 2.0
	var shape := CollisionShape3D.new()
	shape.shape = tub
	shape.position.y = 1.0
	_belly = AnimatableBody3D.new()
	_belly.sync_to_physics = false
	_belly.collision_layer = 4
	_belly.collision_mask = 0
	_belly.add_child(shape)
	add_child(_belly)
	add_collision_exception_with(_belly)

func _build_visual() -> void:
	visual.setup(data.scene, [], Color(look.key))
	visual.scale = Vector3.ONE * float(look.size)
	FoeLook.dress(visual, look, kind)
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
	_bar.position.y = 2.35 * float(look.size) + 0.4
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
	if state == State.DEAD:
		# Keeps touching the ground, but nobody trips over it.
		collision_layer = 0
		collision_mask = 1
		_show_death()
		return
	visual.waddle = 0.8 if state == State.WALK else 0.0
	match state:
		State.WALK: visual.loop(look.get("walk", "Walking_D_Skeletons"))
		State.STAGGER: visual.loop("Unarmed_Idle")
		_: visual.loop("Idle_Combat")

func _show_death() -> void:
	visual.once("Death_C_Skeletons", 0.8, true)
	visual.waddle = 0.0
	if visual.key:
		visual.key.visible = false
	Fx.key_pop(get_parent(), global_position, Color(look.key))

func show_hit() -> void:
	visual.flash()
	visual.squash(1.3)
	visual.hit_stop()

## Something only this enemy shows, sent by the host with _tell(). See FoeFx.
func on_show(what: String, d: Array) -> void:
	if champion and champion.on_show(what, d):
		return
	match what:
		"act": visual.once(d[0], d[1])
		"hunt": Hunt.show_on(self, d)
		"hunt_off": Hunt.show_off(self, d)
		"strike": FoeLook.strike(visual, d[0], d[1], d[2], d[3])
		"ghost": _ghost = d[0]
		"dizzy": FoeLook.dizzy(self, d[0], 2.45 * float(look.size))

# --- Host only -----------------------------------------------------------------------

func host_damage(amount: float, push: Vector3) -> bool:
	hp = maxf(hp - amount, 0.0)
	asleep_until = 0.0
	_flinch(push)
	if hp <= 0.0:
		_host_die()
		return true
	return false

## Being hit throws small toys back and spoils whatever they were about to do.
func _flinch(push: Vector3) -> void:
	velocity = push * data.knockback + Vector3.UP * push.length() * 0.25 * data.knockback
	_stun = 0.35
	if not _plan.is_empty():
		_drop_plan()
		_rest = 0.7

func _host_die() -> void:
	hp = 0.0
	_drop_plan()
	_show_state(State.DEAD)
	if champion:
		champion.host_beaten()
	world.host_enemy_died(self)

func _process(_delta: float) -> void:
	_update_solid()
	if not Net.is_host():
		_interp.apply(self, visual)

## Players can roll through a dash. It gets solid again once your own toy isn't inside it.
func _update_solid() -> void:
	var me: Player = world.local_player()
	if _ghost or state == State.DEAD:
		collision_layer = 0
	elif collision_layer == 0 and (not me or me.global_position.distance_to(global_position) > body_radius + 0.5):
		collision_layer = 4
	if _belly:
		_belly.collision_layer = collision_layer

func _physics_process(delta: float) -> void:
	if not Net.is_host():
		return
	_stun = maxf(_stun - delta, 0.0)
	_rest = maxf(_rest - delta * Champion.of(mark, "pace") * Modifiers.value("eager"), 0.0)
	if state == State.DEAD:
		_dead_time += delta
		gone = _dead_time > _dead_for
	var drag := 14.0 if is_on_floor() else 2.0
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, drag * delta)
	if data.knockback > 0.0 and world.now() < maxf(tied_until, asleep_until) and state != State.DEAD:
		if not _plan.is_empty():
			_drop_plan()
		_show_state(State.STAGGER)
	elif state != State.DEAD and _stun <= 0.0 and is_on_floor():
		flat = _host_think(delta)
	velocity = Vector3(flat.x, velocity.y - 30.0 * delta, flat.z)
	move_and_slide()
	if state != State.DEAD and position.y < -9.0:
		_host_die()

## Returns the wanted ground velocity.
func _host_think(delta: float) -> Vector3:
	if not _plan.is_empty():
		_run_plan(delta)
		return _motion if _motion == Vector3.ZERO or _ground_at(global_position + _motion.normalized() * (body_radius + 0.4)) else Vector3.ZERO
	_choose_target()
	if _target.is_empty():
		_attacking = 0
		return _stay()
	if world.hunt.waits(self):
		_face(_to_target(), delta)
		return _stay()
	return _host_move(delta)

## Each kind replaces this: walk somewhere, or start a plan.
func _host_move(_delta: float) -> Vector3:
	return _stay()

## The nearest player, but without changing its mind all the time.
func _choose_target() -> void:
	var all: Array = world.foe_targets()
	var nearest: Dictionary = world.host_nearest_target(global_position, all)
	var current := {}
	var prey: int = world.hunt.prey_of(self)
	for t in all:
		if t.id == prey:
			_target = t
			return
		if not _target.is_empty() and t.id == _target.id:
			current = t
	if current.is_empty() and (nearest.is_empty() or global_position.distance_to(nearest.pos) > (NOTICE if hp >= max_hp else 60.0)):
		_target = {}
	elif current.is_empty() or global_position.distance_to(current.pos) > global_position.distance_to(nearest.pos) * 1.5 + 1.0:
		_target = nearest
		_attacking = 0
	else:
		_target = current

## Only a few enemies attack the same player at once; the others wait for a turn.
func _ask_turn() -> bool:
	if _rest > 0.0:
		return false
	var taken := 0
	for other: Enemy in world.enemies.values():
		if other != self and not other.is_dead() and other._attacking == _target.id:
			taken += 1
	if taken < (2 if world.level < 7 else 3) + (1 if int(Net.mission.difficulty) >= FIERCER else 0):
		_attacking = _target.id
	return _attacking != 0

func _end_turn(rest: float) -> void:
	_attacking = 0
	_rest = rest

# --- Host: plans ---

func _start_plan(steps: Array) -> void:
	_plan = steps
	_clock = 0.0
	_motion = Vector3.ZERO

func _run_plan(delta: float) -> void:
	_clock += delta
	while not _plan.is_empty() and _clock >= _plan[0][0]:
		_plan.pop_front()[1].call()

func _drop_plan() -> void:
	if _plan.is_empty():
		return
	_plan = []
	_motion = Vector3.ZERO
	_attacking = 0
	_tell("ghost", [false])
	Net.world_event.rpc("foe_clear", [id])
	_show_state(State.IDLE)

func _tell(what: String, d := []) -> void:
	Net.world_event.rpc("foe_show", [id, what, d])

## Paints a warning on everyone's floor. For what `a` and `b` mean, see FoeMark.
func _mark(shape: String, pos: Vector3, yaw: float, a: float, b: float, seconds: float) -> void:
	Net.world_event.rpc("foe_mark", [id, shape, pos * Vector3(1, 0, 1), yaw, a, b, seconds])

func _cry(sound: String) -> void:
	Net.world_event.rpc("foe_cry", [sound, global_position])

## Hurts everyone standing in the wedge a "fan" mark shows. Returns how many.
func _hurt_fan(yaw: float, radius: float, arc: float, amount: float, push: float) -> int:
	var hit := 0
	for t in world.foe_targets():
		var to: Vector3 = (t.pos - global_position) * Vector3(1, 0, 1)
		if to.length() < radius + 0.15 and (to.length() < 0.7 or absf(angle_difference(yaw, atan2(to.x, to.z))) < deg_to_rad(arc) / 2.0 + 0.1) and absf(t.pos.y - global_position.y) < 2.0:
			world.host_hurt_player(t.id, amount, global_position, push)
			hit += 1
	return hit

# --- Host: getting around ---

func _to_target() -> Vector3:
	return (_target.pos - global_position) * Vector3(1, 0, 1)

func _face(dir: Vector3, delta: float, speed := 9.0) -> void:
	if dir.length() > 0.05:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-speed * delta))

func _stay() -> Vector3:
	_show_state(State.IDLE)
	return Vector3.ZERO

## Stands still, but makes room when another toy is in the way.
func _settle(delta: float) -> Vector3:
	var push := _crowd_push()
	return _walk(push, data.speed * 0.6, delta) if push.length() > 0.4 else _stay()

func _walk(dir: Vector3, speed: float, delta: float) -> Vector3:
	_way_age -= delta
	if _way_age <= 0.0:
		_way_age = 0.09       # looking around costs a few rays, so not every frame
		_way = _find_way((dir.normalized() + _crowd_push()).normalized())
		_free_time = _free_time + 0.09 if _way.dot(dir) > 0.7 else 0.0
	if _way == Vector3.ZERO:
		return _stay()
	_show_state(State.WALK)
	return _way * speed * Champion.of(mark, "pace") * world.hunt.pace(self) * Weather.value("foes") * Weather.push(_way) * LibraryBlot.pace(global_position)

## Away from other toys, so a group spreads out instead of stacking.
func _crowd_push() -> Vector3:
	var push := Vector3.ZERO
	for other: Enemy in world.enemies.values():
		if other == self or other.is_dead():
			continue
		var away: Vector3 = (global_position - other.global_position) * Vector3(1, 0, 1)
		var room := body_radius + other.body_radius + 0.9
		if away.length() < 0.05:
			away = Vector3(sin(id * 2.4), 0, cos(id * 2.4)) * 0.05
		if away.length() < room:
			push += away.normalized() * (1.0 - away.length() / room) * 1.6
	return push

## The wanted direction, or the smallest detour around trees, walls and edges. Once it picks
## a side it sticks to it, which walks it along an edge until it finds the bridge.
func _find_way(dir: Vector3) -> Vector3:
	if dir == Vector3.ZERO or _is_clear(dir):
		return dir
	if _free_time > 0.5:
		for step: float in STEPS:
			for side: float in [_side, -_side]:
				if _is_clear(dir.rotated(Vector3.UP, step * side)):
					_side = side
					return dir.rotated(Vector3.UP, step * side)
		return Vector3.ZERO
	for side: float in [_side, -_side]:
		for step: float in STEPS:
			if _is_clear(dir.rotated(Vector3.UP, step * side)):
				_side = side
				return dir.rotated(Vector3.UP, step * side)
	return Vector3.ZERO

func _is_clear(dir: Vector3) -> bool:
	var reach := body_radius + 0.8
	if not _ground_at(global_position + dir * reach) or not _ground_at(global_position + dir * reach * 0.5):
		return false
	var from := global_position + Vector3.UP * 0.8
	return _ray(from, from + dir * reach).is_empty()

func _ground_at(pos: Vector3) -> bool:
	return not _ray(pos + Vector3.UP, pos + Vector3.DOWN).is_empty()

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
