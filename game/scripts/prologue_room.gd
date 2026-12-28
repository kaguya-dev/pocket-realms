class_name PrologueRoom
extends Realm
## The place of the prologue: one round rug in the toy shop, in front of the great clock. For everybody who asks
## the plan it is a mission with a single island, and nothing on it that belongs to a level.

const RADIUS := 9.4            ## how far out one can walk

var set_: PrologueSet

func build(realm_seed: int, _only_main := false, the_world := "forest", _fights := 4, _wide := 1.0, _at_once := 99, _rung := -1, _great := false) -> void:
	world_id = the_world
	plan = LevelPlan.new(realm_seed, true, the_world)
	plan.world = plan.world.merged({"name": "The Toy Shop", "music": "menu", "gate": {}, "scripts": plan.world.scripts.merged({"twist": ""}, true)}, true)
	var rug: Dictionary = plan.islands[0]
	var middle: Vector3 = PrologueSet.spot(Vector3.ZERO)
	rug.merge({"center": middle, "radius": RADIUS, "fill": RADIUS, "shape": "arena", "turn": 0.0, "solids": [], "loose": [], "keep": [], "paths": [], "arrivals": []}, true)
	for i in 6:
		rug.arrivals.append(PrologueSet.spot(Vector3((i % 3 - 1) * 1.9, 0, 2.6 + i / 3 * 1.8)))
	plan.boss_spot = PrologueSet.spot(Vector3(1.2, 0, -5.4))
	Toy.set_world_bend(false)
	set_ = PrologueSet.new()
	add_child(set_)
	_make_solid(middle)

## A floor to stand on, and a wall nobody sees behind the things around the rug.
func _make_solid(middle: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = middle
	add_child(body)
	_block(body, Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	for i in 24:
		_block(body, Vector3(3.0, 5, 1.0), LevelPlan.toward(TAU * i / 24.0) * (RADIUS + 1.0) + Vector3.UP * 2.5, TAU * i / 24.0)

func _block(body: Node3D, size: Vector3, pos: Vector3, yaw := 0.0) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = pos
	shape.rotation.y = yaw
	body.add_child(shape)

func add_atmosphere(_with_clouds := true) -> void: pass      # the shop brings its own light

func go_on() -> void: pass
