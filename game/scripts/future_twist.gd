extends Node3D
## The trick of Neon Skyworks: glowing arrow pads on the fight islands that make you quick for a
## moment. They follow from the level's seed, and every PC moves its own toy, so nothing needs to
## be sent and late joiners see the same pads.

const SIZE := 1.25
const BOOST := 0.45          ## faster by this share
const LASTS := 2.2           ## seconds after leaving the pad
const PER_ISLAND := 2

static var _pad: Array = []

var world: Node
var _pads: Array[Node3D] = []
var _left := 0.0
var _lent := {}              ## the same for the host's bots: id -> how much
var _given := 0.0            ## what we added to our own toy's speed
var _on := {}                ## player id -> stands on a pad
var _trail := {}             ## player id -> seconds of trail left
var _puff := 0.0

func _ready() -> void:
	var plan: LevelPlan = world.realm.plan
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Net.mission.seed) + 77
	for island in plan.islands:
		if island.kind == "fight":
			var spots := places(island, rng)
			for spot: Vector3 in spots:
				# The arrows point across the middle, where there is room to run.
				_add_pad(island.center + spot, atan2(-spot.x, -spot.z))
	_mow()
	world.realm.dressed.connect(_mow)
	FutureBlock.prepare()

## See Warmup: one of everything that fights with light or falls out of the sky.
func warm(stage: Node3D) -> void:
	var things := [FutureSweep.new(stage.global_position, 6.0, 2, 0.6, 1.3, 5.0, 0.0), FutureBeam.new(4.0, 1.0)]
	for i in FutureBlock.SHAPES.size():
		things.append(FutureBlock.new(i, 1.0, 0.0, false))
	Warmup.stand_still(stage, things)
	for thing in things:
		for part in thing.get_children():
			part.visible = true

## No grass or flowers grow through a pad. Solid things are never this close.
func _mow(from := 0) -> void:
	for plants: MultiMeshInstance3D in world.realm.grown_since(from):
		var many := plants.multimesh
		if many.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		for pad in _pads:
			var at := plants.global_transform.affine_inverse() * pad.global_position
			for i in many.instance_count:
				var spot := many.get_instance_transform(i)
				if absf(spot.origin.y - at.y) < 1.0 and Vector2(spot.origin.x - at.x, spot.origin.z - at.z).length() < SIZE + 0.3:
					many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), spot.origin + Vector3.DOWN))

## Free spots on an island, far apart, away from the rim, the gates and everything solid.
static func places(island: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in 80:
		if out.size() >= roundi(PER_ISLAND * Rungs.twist()):
			break
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.3, 0.7))
		if LevelPlan.depth(island, p) < 3.5 or not LevelPlan.is_clear(island, p, SIZE + 0.35):
			continue
		if island.exits.all(func(e): return p.distance_to(LevelPlan.rim(island, e.angle)) > 5.5) and out.all(func(q): return p.distance_to(q) > 7.0):
			out.append(p)
	return out

func _add_pad(pos: Vector3, yaw: float) -> void:
	if _pad.is_empty():
		_pad = _build()
	var pad := Node3D.new()
	pad.position = pos
	pad.rotation.y = yaw
	add_child(pad)
	var base := MeshInstance3D.new()
	base.mesh = _pad[0]
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad.add_child(base)
	var arrows := MeshInstance3D.new()
	arrows.mesh = _pad[1]
	arrows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad.add_child(arrows)
	_pads.append(pad)

func _process(delta: float) -> void:
	var beat := fmod(Time.get_ticks_msec() / 1000.0, 1.0)
	for pad in _pads:
		pad.get_child(1).position = Vector3(0, 0.02, (beat - 0.5) * 0.3)
	_puff -= delta
	for id in world.players:
		var player: Player = world.players[id]
		var here := _pads.any(func(p): return ((p.position - player.global_position) * Vector3(1, 0, 1)).length() < SIZE and absf(player.global_position.y - p.position.y) < 0.6)
		if here and not player.is_down():
			if not _on.get(id, false):
				Fx.ring(world, player.global_position, 1.9, FutureToy.CYAN)
				player.visual.squash(-0.7)
			_trail[id] = LASTS
			if player.is_local:
				_left = LASTS
		if player.hands:
			var by := BOOST * smoothstep(0.0, 0.5, _trail.get(id, 0.0))
			player.stats.speed += by - _lent.get(id, 0.0)
			_lent[id] = by
		_on[id] = here
		_trail[id] = maxf(_trail.get(id, 0.0) - delta, 0.0)
		if _puff <= 0.0 and _trail[id] > 0.0 and player.state in [Player.State.RUN, Player.State.DODGE]:
			Fx.puff(world, player.global_position + Vector3.UP * 0.45, FutureToy.CYAN, 0.2)
	if _puff <= 0.0:
		_puff = 0.07
	_left = maxf(_left - delta, 0.0)
	_quicken(BOOST * smoothstep(0.0, 0.5, _left))

## Changes our own toy's speed by the difference only, so whatever else changes it stays.
func _quicken(by: float) -> void:
	var me: Player = world.local_player()
	if me and by != _given:
		me.stats.speed += by - _given
		_given = by

## A glossy plate with a neon ring, and the arrows that glide over it.
static func _build() -> Array:
	if LookParts.crafted and CraftThings.has("scene_future_pad"):
		return ["pad", "pad_arrows"].map(func(piece): return CraftFuture.bit(piece))
	var plate := LevelKit.new()
	plate.lathe([[SIZE, 0.0, FutureToy.CREAM], [SIZE, 0.05, FutureToy.CREAM], [SIZE - 0.12, 0.09, FutureToy.DARK], [0.0, 0.09, FutureToy.DARK]], 24)
	var glow := LevelKit.new()
	glow.lathe([[SIZE - 0.13, 0.09, FutureToy.CYAN], [SIZE - 0.16, 0.12, FutureToy.CYAN], [SIZE - 0.26, 0.12, FutureToy.CYAN], [SIZE - 0.29, 0.09, FutureToy.CYAN]], 24)
	var base := plate.mesh()
	base.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, glow.mesh().surface_get_arrays(0))
	base.surface_set_material(1, LevelKit.tinted(false, 0.0, 0.9))
	var arrows := LevelKit.new()
	for z: float in [-0.38, 0.02, 0.42]:
		for side: float in [-1.0, 1.0]:
			arrows.at(Vector3(side * 0.2, 0.1, z), Basis(Vector3.UP, side * 0.8)).box(Vector3(0.6, 0.05, 0.16), Vector3.ZERO, FutureToy.YELLOW, 0.02)
	return [base, arrows.mesh(LevelKit.tinted(false, 0.0, 0.9))]
