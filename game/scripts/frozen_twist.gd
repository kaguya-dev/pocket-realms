extends Node3D
## The tricks of Frozen Music Box. Frozen puddles on the fight islands have hardly any grip; every
## PC slides its own toy. And now and then, during a fight, the box plays a little melody on the
## floor: five numbered plates ring one after the other, on the beat. Stand on a plate when its ring
## closes and you get a bit of health. Catch all five, together or alone, and every enemy around
## freezes for a moment. Missing one costs nothing.
## This also keeps the beat: see FrozenBeat.

const FIRST := 14.0
const EVERY := Vector2(30.0, 42.0)      ## seconds of fighting between two melodies
const NOTES := 5
const GAP := FrozenBeat.BEAT * 3.0      ## between two plates
const LEAD := 3.2                       ## at least this long until the first one rings
const TOUCH := 1.6
const HEAL := 7.0
const FREEZE := 3.5
const GRIP := 0.11
const PONDS := 2                        ## per fight island
const PLATE := 1.15
const TINTS := [Color("35a9ee"), Color("5a7ff0"), Color("9468ea"), Color("ee5fa6"), Color("ff9836")]

var world: Node
var shift := 0.0                        ## what this PC adds to its clock to be on the beat
var _ponds: Array = []                  ## [middle, radius]
var _wait := FIRST                      ## host only
var _spots: Array = []                  ## host only: plates still to ring; null = done
var _times: Array = []                  ## host only: when they ring
var _caught := 0                        ## host only
var _sync := 0.0
var _tune := ""                         ## the tune that is already on the beat
var _synced := false                    ## guests: heard from the host
var _plates: Array = []                 ## [node, when it rings] or null
var _told := false
var _puff := 0.0

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(Net.mission.seed) + 91
	for island in world.realm.plan.islands:
		if island.kind == "fight":
			for pond in places(island, rng):
				var node := LevelKit.place(self, FrozenDressing.pond_mesh(pond[1]), island.center + pond[0])
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.rotation.y = 0.0
				_ponds.append([island.center + pond[0], pond[1]])
	_mow()

## See Warmup: ice shells, plates and everything the maestro calls up.
func warm(stage: Node3D) -> void:
	for i in NOTES:
		_build_plate(i).reparent(stage)
	stage.get_children().slice(-NOTES).map(func(plate): plate.position = Vector3.ZERO)
	HauntedKit.put(stage, HauntedKit.once("frozen_block", _block), Toy.shared_flat(Color("bfeaff", 0.5)))
	HauntedKit.put(stage, HauntedKit.once("maestro_shell", FrozenMaestroLook.shell), Toy.flat(Color("bfeaff", 0.34)))
	var ball := MeshInstance3D.new()
	stage.add_child(ball)
	Toy.kept("res://scripts/frozen_snowman.gd")._wrap(ball)
	Warmup.stand_still(stage, [FrozenNotes.new(-1, PackedFloat32Array([0.0, 1.0]), 1.0, 3.0, 0.0), FrozenRise.pipes(1.8, 0.0), FrozenRise.field([0.0], 45.0, 6.0)])

## Free spots on an island for puddles: [middle, radius]. Well away from the rim, or you'd slide off.
static func places(island: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in 150:
		if out.size() >= PONDS:
			break
		var radius: float = [2.7, 2.3, 1.9][i / 50]
		var p := LevelPlan.rim(island, rng.randf() * TAU, rng.randf_range(0.2, 0.7))
		if LevelPlan.depth(island, p) < radius + 2.6 or not _is_free(island, p, radius * 1.2 + 0.2):
			continue
		if island.exits.all(func(e): return p.distance_to(LevelPlan.rim(island, e.angle)) > radius + 4.5) and out.all(func(q): return p.distance_to(q[0]) > radius + q[1] + 3.0):
			out.append([p, radius])
	return out

## No bush, block of ice, snowflake or fence stands in the way.
static func _is_free(island: Dictionary, p: Vector3, size: float) -> bool:
	for thing: Dictionary in island.bushes + island.rocks:
		if p.distance_to(thing.pos) < size + 0.8:
			return false
	return island.pinwheels.all(func(spot): return p.distance_to(spot) > size + 0.4) and LevelPlan.is_clear(island, p, size)

## Nothing grows through the ice, and no stepping stones lie in it.
func _mow() -> void:
	for plants: MultiMeshInstance3D in world.realm.find_children("*", "MultiMeshInstance3D", true, false):
		var many := plants.multimesh
		if many.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		for pond in _ponds:
			var at: Vector3 = plants.global_transform.affine_inverse() * pond[0]
			if Vector2(at.x, at.z).length() > 20.0:
				continue
			for i in many.instance_count:
				var spot := many.get_instance_transform(i)
				if absf(spot.origin.y - at.y) < 0.4 and Vector2(spot.origin.x - at.x, spot.origin.z - at.z).length() < pond[1] * 1.2:
					many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), spot.origin + Vector3.DOWN))

# --- Keeping time ----------------------------------------------------------------------------

## The host's clock leads. It drifts gently toward the music it hears; a guest takes over the host's
## clock. On every PC a new tune starts a little way in, so that its first beats fall on that clock.
func _keep_time(delta: float) -> void:
	_sync -= delta
	var heard := Sound.tune_time()
	if Sound.tune() != _tune and heard >= 0.0 and (Net.is_host() or _synced):
		_tune = Sound.tune()
		if heard < 1.5 and Engine.time_scale == 1.0:
			Sound.tune_from(heard + fposmod(FrozenBeat.time(world) - heard, FrozenBeat.BAR))
			heard = -1.0
	if not Net.is_host() or _sync > 0.0:
		return
	_sync = 4.0
	if heard >= 0.0 and Engine.time_scale == 1.0:
		shift += clampf(wrapf(heard - FrozenBeat.time(world), -FrozenBeat.BEAT / 2.0, FrozenBeat.BEAT / 2.0), -0.02, 0.02)
	Net.world_event.rpc("twist_time", [FrozenBeat.time(world)])

# --- Host: the melody ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not Net.is_host() or world.over:
		return
	if not _times.is_empty():
		_ring_plates()
	elif world.living_enemies() > 0 and world.mission.state.boss == -1:
		_wait -= delta
		if _wait <= 0.0:
			_wait = randf_range(EVERY.x, EVERY.y) if host_play() else 3.0

## Lays out a melody near somebody. False if there is no room.
func host_play() -> bool:
	var spots := _pick_path()
	if spots.size() < NOTES:
		return false
	_spots = spots
	_caught = 0
	var first := FrozenBeat.wait(world, LEAD, 3.0)
	_times = range(NOTES).map(func(i): return world.now() + first + i * GAP)
	Net.world_event.rpc("twist_melody", [_spots, first])
	return true

func _ring_plates() -> void:
	for i in NOTES:
		if _spots[i] == null or world.now() < _times[i]:
			continue
		var on: Array = world.people_targets().filter(func(t): return ((t.pos - _spots[i]) * Vector3(1, 0, 1)).length() < TOUCH)
		_spots[i] = null
		for t in on:
			world.host_heal(t.id, HEAL, true, 0, "pickup")
		_caught += int(not on.is_empty())
		Net.world_event.rpc("twist_note", [i, not on.is_empty()])
	if _spots.all(func(spot): return spot == null):
		_times = []
		_spots = []
		if _caught == NOTES:
			_freeze_all()

## Bosses only shiver.
func _freeze_all() -> void:
	var ids := []
	for foe: Enemy in world.enemies.values():
		if not foe.is_dead() and foe.kind != world.realm.plan.world.boss:
			foe.tied_until = world.now() + FREEZE
			ids.append(foe.id)
	Net.world_event.rpc("twist_freeze", [ids, FREEZE])

## Someone who arrives in the middle of it hears the beat and sees what is left of the melody.
func host_greet(id: int) -> void:
	Net.world_event.rpc_id(id, "twist_time", [FrozenBeat.time(world)])
	if not _times.is_empty():
		Net.world_event.rpc_id(id, "twist_melody", [_spots, _times[0] - world.now()])

## Five spots in a wandering line, each a few steps from the last.
func _pick_path() -> Array:
	var plan: LevelPlan = world.realm.plan
	var targets: Array = world.host_targets()
	if targets.is_empty():
		return []
	var near: Vector3 = targets.pick_random().pos
	for island in plan.islands:
		if not plan.inside(island.index, near):
			continue
		for attempt in 12:
			var path := []
			var at := (near - (island.center as Vector3)) * Vector3(1, 0, 1)
			var way := randf() * TAU
			for i in 60:
				var step := way + randf_range(-1.1, 1.1) * (1.0 + i * 0.03)
				var p := at + LevelPlan.toward(step) * randf_range(3.0, 4.2)
				if LevelPlan.depth(island, p) > 2.4 and _is_free(island, p, PLATE + 0.1) and path.all(func(q): return p.distance_to(q) > 2.8):
					path.append(p)
					at = p
					way = step
				if path.size() == NOTES:
					return path.map(func(q): return q + island.center)
		break
	return []

# --- Everyone --------------------------------------------------------------------------------

func on_event(kind: String, d: Array) -> void:
	match kind:
		"twist_time":
			if not Net.is_host():
				shift = d[0] - world.now()
				_synced = true
		"twist_melody": _show_melody(d[0], d[1])
		"twist_note":
			if d[0] < _plates.size() and _plates[d[0]] != null:
				_ring_plate(d[0], d[1])
		"twist_freeze": _show_freeze(d[0], d[1])

func _show_melody(spots: Array, first: float) -> void:
	if not _told:
		_told = true
		world.hud.toast(tr("Step on the notes in time. Catch all five!"))
	for plate in _plates:
		if plate != null and is_instance_valid(plate[0]):
			plate[0].queue_free()
	_plates = []
	for i in spots.size():
		if spots[i] == null:
			_plates.append(null)
			continue
		var plate := _build_plate(i)
		plate.position = spots[i]
		plate.scale = Vector3.ONE * 0.05
		var tw := plate.create_tween()
		tw.tween_interval(0.12 * i + 0.01)
		tw.tween_property(plate, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_plates.append([plate, world.now() + first + i * GAP])

func _ring_plate(i: int, caught: bool) -> void:
	var plate: Node3D = _plates[i][0]
	_plates[i] = null
	if caught:
		Sound.play("frost_note_%d" % (i + 1))
		Fx.ring(world, plate.position, 2.4, TINTS[i])
		Fx.sparkle(world, plate.position, TINTS[i])
	var tw := plate.create_tween()
	if caught:
		tw.tween_property(plate, "scale", Vector3(1.25, 1.6, 1.25), 0.08)
	tw.tween_property(plate, "scale", Vector3(0.05, 0.05, 0.05), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(plate.queue_free)

func _show_freeze(ids: Array, seconds: float) -> void:
	Sound.play("frost_all")
	for id in ids:
		if not world.enemies.has(id):
			continue
		var foe: Enemy = world.enemies[id]
		var size := float(foe.look.size) * (1.25 if foe.body_radius > 0.6 else 1.0)
		var block := HauntedKit.put(foe, HauntedKit.once("frozen_block", _block), Toy.shared_flat(Color("bfeaff", 0.5)), Vector3.ZERO, false)
		block.scale = Vector3(size, 0.05, size)
		var tw := block.create_tween()
		tw.tween_property(block, "scale", Vector3.ONE * size, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(maxf(seconds - 0.35, 0.1))
		tw.tween_callback(func(): Fx.dust(world, foe.global_position, Color("cdf2ff"), 10, 0.35))
		tw.tween_callback(block.queue_free)

func _process(delta: float) -> void:
	_keep_time(delta)
	for plate in _plates:
		if plate == null:
			continue
		# The ring closes over the last three beats, and is as wide as the plate when it is time.
		var left := clampf((plate[1] - world.now()) / GAP, 0.0, 1.0)
		var ring: Node3D = plate[0].get_child(1)
		ring.visible = left < 1.0
		ring.scale = Vector3.ONE * (1.0 + left * 1.7)
		plate[0].get_child(0).position.y = 0.05 * FrozenBeat.pulse(world) if left < 1.0 else 0.0
	_skate(delta)

## Our own toy loses its grip on a puddle, and so do the bots that move on this PC.
func _skate(delta: float) -> void:
	for player: Player in world.players.values():
		if player.hands:
			player.grip = GRIP if player.is_on_floor() and _ponds.any(func(pond): return ((pond[0] - player.global_position) * Vector3(1, 0, 1)).length() < pond[1] * 0.97) else 1.0
	var me: Player = world.local_player()
	if me == null:
		return
	var on := _ponds.any(func(pond): return ((pond[0] - me.global_position) * Vector3(1, 0, 1)).length() < pond[1] * 0.97)
	me.grip = GRIP if on and me.is_on_floor() else 1.0
	_puff -= delta
	if on and _puff <= 0.0 and me.velocity.length() > 3.0:
		_puff = 0.08
		Fx.puff(world, me.global_position + Vector3.UP * 0.12, Color("e8f8ff"), 0.13)

## A brass-rimmed plate of ice with its number, and the ring that closes on it.
func _build_plate(i: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var tint: Color = TINTS[i]
	var disc := HauntedKit.put(root, HauntedKit.once("frozen_plate %d" % i, func():
		var kit := LevelKit.new()
		kit.lathe([[PLATE, 0.0, FrozenKit.BRASS], [PLATE, 0.08, FrozenKit.GOLD], [PLATE - 0.13, 0.12, FrozenKit.GOLD], [PLATE - 0.15, 0.09, tint], [0.0, 0.11, tint.lightened(0.15)]], 26)
		return kit.mesh()), LevelKit.tinted(false, 0.0, 0.12), Vector3.ZERO, false)
	var words := TextMesh.new()
	words.text = str(i + 1)
	words.font = UiKit.title_font()
	words.font_size = 64
	words.pixel_size = 0.02
	words.depth = 0.05
	words.material = Toy.solid(Color("fffaf0"), 0.0)
	var number := LevelKit.place(disc, words, Vector3(0, 0.13, 0))
	number.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	number.basis = Basis(Vector3.UP, GameCamera.YAW) * Basis(Vector3.RIGHT, -PI / 2.0)
	HauntedKit.put(root, HauntedKit.once("frozen_ring", _ring), Toy.shared_flat(Color("fff6dc")), Vector3.UP * 0.1, false)
	return root

func _ring() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 40:
		var a := LevelPlan.toward(TAU * i / 40.0)
		var b := LevelPlan.toward(TAU * (i + 1) / 40.0)
		for band in [[PLATE - 0.03, PLATE + 0.17, HauntedKit.INK, 0.0], [PLATE, PLATE + 0.14, Color.WHITE, 0.012]]:
			var up: Vector3 = Vector3.UP * band[3]
			var end := b.lerp(LevelPlan.toward(TAU * (i + 2) / 40.0), 0.06)      # overlap, or hairlines show
			FoeMark.quad(st, a * band[0] + up, end * band[0] + up, a * band[1] + up, end * band[1] + up, band[2])
	return st.commit()

## The block of ice around a frozen toy.
static func _block() -> Mesh:
	var kit := FrozenKit.new()
	kit.gem([[0.95, 0.0], [1.02, 0.5], [0.95, 1.7], [0.6, 2.3], [0.0, 2.45]], 7, Color.WHITE)
	return kit.mesh()
