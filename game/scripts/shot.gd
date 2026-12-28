class_name Shot
extends Node3D
## Anything that flies: sparks, thorns, acorns, bombs. Every PC shows it; only the host's copy hits.

const LOOKS := {"spark": ["6fe3ff", 0.2], "spark_big": ["ff8bd0", 0.36], "thorn": ["b9e35a", 0.22], "acorn": ["c98a4e", 0.4], "bomb": ["4a3a5e", 0.42], "rocket": ["fff4dc", 0.24],
	"spark_ball": ["6fe3ff", 0.62], "dart": ["5fd08a", 0.12], "dart_gold": ["ffd23f", 0.12],
	"cork": ["dba268", 0.17], "cork_big": ["dba268", 0.62]}

var _world: Node
var _id := 0
var _look := ""
var _from := Vector3.ZERO
var _dir := Vector3.FORWARD
var _speed := 0.0
var _life := 1.0
var _lob := 0.0
var _age := 0.0
var _opts := {}            # host only
var _already := {}
var _ball := MeshInstance3D.new()
var _trail := 0.0

func setup(world: Node, id: int, look: String, from: Vector3, dir: Vector3, speed: float, life: float, lob: float) -> void:
	_world = world
	_id = id
	_look = look if LOOKS.has(look) else "spark"
	_from = from
	_dir = dir
	_speed = speed
	_life = life
	_lob = lob
	position = from
	_ball.mesh = ArcherDart.mesh(_look) if _is_dart() else ball(_look)
	if _is_dart() or look.begins_with("cork"):
		_ball.rotation.y = atan2(dir.x, dir.z)
	add_child(_ball)
	if _look == "bomb":
		_ball.add_child(Toy.wind_up_key(Color("ffc53d")))
		Sound.play("bomb_tick", from)
	elif _look.begins_with("spark"):
		Sound.play("bolt", from)

static func ball(look: String) -> Mesh:
	if look == "rocket":
		return UltTinker.rocket()
	if look.begins_with("cork"):
		return EngineerPiece.cork(LOOKS[look][1])
	if look == "bomb" and LookParts.crafted: return CraftThings.dyed("toy_gadget_bomb", Color.WHITE)
	return Fx._once(["shot", look], func():
		var mat: ShaderMaterial = Toy.solid(Color(LOOKS[look][0]), 0.9).duplicate()
		if look.begins_with("spark"):
			mat.set_shader_parameter("glow", 1.4)
		return Fx.ball(LOOKS[look][1], mat))

func _is_dart() -> bool: return _look.begins_with("dart")

func arm(opts: Dictionary) -> void:
	_opts = opts

func _physics_process(delta: float) -> void:
	_age += delta
	var t := minf(_age / _life, 1.0)
	global_position = _from + _dir * _speed * (minf(_age, _life) if _lob > 0.0 else _age)      # what is lobbed lands on its mark
	if _lob > 0.0:
		global_position.y = lerpf(_from.y, 0.3, t) + sin(t * PI) * _lob
	if not _is_dart():
		if _look.begins_with("cork"):
			_ball.rotate_object_local(Vector3.BACK, (9.0 if _look == "cork" else 5.0) * delta)
		else: _ball.rotation += (Vector3.UP * 9 if _look == "rocket" else Vector3(7, 9, 5)) * delta
	_trail -= delta
	if _trail <= 0.0 and _look not in ["bomb", "cork"]:
		_trail = 0.05
		if _is_dart():
			ArcherDart.streak(_world, global_position - _dir * _speed * 0.05, _dir, Color(LOOKS[_look][0]))
		else:
			Fx.puff(_world, global_position, Color(LOOKS[_look][0]), LOOKS[_look][1] * 0.7)
	if Telemetry.alpha:
		Telemetry.alpha.flying = _opts.get("source", _look)
		Telemetry.alpha.flying_id = _id
	if not _opts.is_empty() and _host_step():
		return
	if _age >= _life:
		if not _opts.is_empty():
			_host_end()
		elif _age > _life + 0.6:
			_finish()

func _host_step() -> bool:
	if _opts.radius <= 0.0:
		return false
	if _opts.team == "player":
		for enemy: Enemy in _world.enemies.values():
			var to: Vector3 = (enemy.global_position - global_position) * Vector3(1, 0, 1)
			if not _already.has(enemy.id) and not enemy.is_dead() and to.length() < _opts.radius + enemy.body_radius * 0.8:
				if _opts.get("note") and Telemetry.alpha:      # it may be switched off while an arrow flies
					Telemetry.alpha.arrow_hit(_opts.note, enemy)
				if _opts.get("splash", 0.0) <= 0.0:
					_world.host_strike(enemy, _opts.damage, _opts.owner, _dir * _opts.get("push", 3.0), _opts.get("heavy", false), _opts.get("spark", false), false, _opts.get("type", ""))
					if _opts.get("landed", Callable()).is_valid():
						_opts.landed.call(enemy)
					if _opts.get("pierce", 0) > 0:
						_opts.pierce -= 1
						_already[enemy.id] = true
						continue
				_host_end()
				return true
	else:
		for target in _world.host_targets():
			if ((target.pos - global_position) * Vector3(1, 0, 1)).length() < _opts.radius + 0.4 and absf(target.pos.y + 1.0 - global_position.y) < 1.8:
				if _opts.get("splash", 0.0) <= 0.0:
					_world.host_hurt_player(target.id, _opts.damage, global_position - _dir, _opts.get("push", 3.0), _type())
				_host_end()
				return true
	return false

## What an enemy's shot deals: sparks and rockets are magic, thrown things are not.
func _type() -> String:
	return _opts.get("type", "magic" if _look.begins_with("spark") or _look == "rocket" else "phys")

## A shot stopped by something other than its target.
func host_stop() -> void:
	_opts.splash = 0.0
	_host_end()

func is_foes() -> bool:
	return _opts.get("team", "") == "foe"

func _host_end() -> void:
	if _opts.get("note") and Telemetry.alpha:      # it may be switched off while an arrow flies
		Telemetry.alpha.arrow_ended(_opts.note, global_position)
	var splash: float = _opts.get("splash", 0.0)
	if splash > 0.0:
		if _opts.team == "player":
			_world.host_blast(global_position, splash, _opts.damage, _opts.owner, _opts.get("push", 10.0), _opts.get("type", ""))
		else:
			_world.host_hurt_area(global_position * Vector3(1, 0, 1), splash, _opts.damage, _opts.get("push", 6.0), _type())
	_opts = {}
	Net.world_event.rpc("shot_end", [_id, global_position, splash])

func burst(pos: Vector3, splash: float) -> void:
	var color := Color(LOOKS[_look][0])
	if _look == "rocket":
		UltTinker.burst(_world, pos, UltTinker.bloom, _id)
		Fx.dust(_world, pos, color, 6, 0.3)
	elif splash > 0.0:
		Fx.burst(_world, _world.bent(pos) + Vector3.UP * 0.6, splash * 0.85, Color("ff7a45") if _look == "bomb" else color)
		Fx.ring(_world, pos * Vector3(1, 0, 1), splash, color.lightened(0.3))
		Fx.dust(_world, pos, Color("fff0d2"), 16, 0.6)
		if _look == "bomb":
			Sound.play("explode", pos)
			_world.mission.eggs.bang(pos)
			_world.camera.shake(0.2)
	elif _is_dart():
		ArcherDart.stick(_world, pos, _dir, _look, _age < _life)
	else:
		Fx.dust(_world, pos, color, 5, 0.2)
	_finish()

func _finish() -> void:
	_world.forget_shot(_id)
	queue_free()
