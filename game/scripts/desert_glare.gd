class_name DesertGlare
extends Node3D
## Sunlight through a toy magnifying glass: a hot spot that creeps after one player and is slower
## than anybody walks. It starts on a mark that everyone can see. Every PC lets it follow its own copy
## of that player; the host's copy hurts whoever stands in it.

const RADIUS := 1.6
const AGAIN := 0.7               ## seconds before the same player can be hurt again
const LENS := Vector3(-2.0, 3.1, -0.7)     ## low enough to stay on the screen

var target := 0
var _speed := 3.4
var _warn := 1.2
var _last := 4.5
var _damage := 0.0
var _age := 0.0
var _hit := {}
var _light := Node3D.new()
var _beam: MeshInstance3D
var _lens: MeshInstance3D
var _puff := 0.0

func _init(player_id: int, speed: float, warn: float, last: float, damage: float) -> void:
	target = player_id
	_speed = speed
	_warn = warn
	_last = last
	_damage = damage

func _ready() -> void:
	add_child(_light)
	# Yellow light alone would vanish on yellow sand, so it has the dark and red rim of every other warning.
	for ring in [[RADIUS + 0.08, DesertKit.INK], [RADIUS, DesertKit.CREAM], [RADIUS * 0.92, Color("ff5a3c")], [RADIUS * 0.68, Color("ffc23a")], [RADIUS * 0.34, Color("fffbe6")]]:
		var disc := HauntedKit.put(_light, Fx._once(["d_glare", ring[0]], _disc.bind(ring[0])), Toy.shared_flat(ring[1]), Vector3.UP * (0.12 - ring[0] * 0.02), false)
		disc.name = "Disc%d" % int(ring[0] * 10)
	_lens = HauntedKit.put(self, HauntedKit.once("d_lens", _glass), DesertKit.clay(0.05), LENS, false)
	HauntedKit.put(_lens, Fx._once(["d_lens_glass"], FoeMark.disc_mesh.bind(1.05, Color("bff4ff", 0.45))), Toy.shared_flat(Color.WHITE), Vector3.ZERO, false)
	_lens.quaternion = Quaternion(Vector3.UP, LENS.normalized())
	# A thin cone of light from the glass to the ground.
	_beam = HauntedKit.put(self, HauntedKit.once("d_beam", func(): return HauntedKit.new().tube(0.55, 1.0, 1.0, Color.WHITE, Vector3(0, 0.5, 0)).mesh()), Toy.shared_flat(Color("ffe9a0", 0.16)), Vector3.ZERO, false)
	_beam.quaternion = _lens.quaternion
	_beam.scale = Vector3(1.0, LENS.length(), 1.0)
	_light.scale = Vector3.ONE * 0.05
	_lens.scale = Vector3.ONE * 0.05
	create_tween().tween_property(_lens, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_beam.visible = false

func is_hot() -> bool: return _age > _warn and _age < _warn + _last

func _physics_process(delta: float) -> void:
	_age += delta
	if _age > _warn + _last:
		clear()
		return
	if _age < _warn:
		return
	_beam.visible = true
	_light.scale = Vector3.ONE * (smoothstep(0.0, 0.2, _age - _warn) * (1.0 + sin(_age * 21.0) * 0.04) + 0.01)
	var world := Net.world
	if world and world.players.has(target):
		var to: Vector3 = (world.players[target].global_position - global_position) * Vector3(1, 0, 1)
		# Starts gently, so nobody who has just left the mark is caught at once.
		position += to.limit_length(_speed * smoothstep(0.0, 0.8, _age - _warn) * delta)
	_puff -= delta
	if _puff <= 0.0:
		_puff = 0.12
		Fx.puff(get_parent(), global_position + Vector3(randf_range(-0.8, 0.8), 0.25, randf_range(-0.8, 0.8)), Color("fff3c4"), 0.14)
	if Net.is_host():
		_host_hurt()

func _host_hurt() -> void:
	for t in Net.world.host_targets():
		if ((t.pos - global_position) * Vector3(1, 0, 1)).length() < RADIUS and _age > _hit.get(t.id, -9.0) + AGAIN:
			_hit[t.id] = _age
			Net.world.host_hurt_player(t.id, _damage, global_position, 5.0, "magic")

func clear() -> void:
	set_physics_process(false)
	remove_from_group("foe_things")
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.02, 0.2)
	tw.tween_callback(queue_free)

## Rounder than a mark's disc: this one is looked at for seconds.
static func _disc(radius: float) -> Mesh:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.01
	disc.radial_segments = 48
	return disc

static func _glass() -> Mesh:
	var kit := HauntedKit.new().ring(1.12, 0.13, DesertKit.CORAL)
	kit.tube(0.1, 0.13, 1.5, DesertKit.TEAL, Vector3(1.95, 0, 0), Vector3(0, 0, -PI / 2))
	kit.ball(0.17, DesertKit.SUN, Vector3(2.72, 0, 0)).ball(0.15, DesertKit.SUN, Vector3(1.24, 0, 0))
	return kit.mesh()
