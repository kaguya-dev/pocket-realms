extends Node3D
## Haunted Hollow's own trick: now and then the moon hides for a few seconds and will-o'-wisps come
## out. Touch one and you get a little health and a short sugar rush, like from a sweet.
## The host picks the spots and sees who touches them; the rest is only a picture.

const FIRST := 25.0
const EVERY := Vector2(38.0, 52.0)      ## seconds of moonlight in between
const DARK_FOR := 11.0
const DIM := 0.62                       ## how much light stays
const TOUCH := 1.3
const HEAL := 12.0
const RUSH := 7.0
const GLOW := Color("7ff5e0")

var world: Node
var _wait := FIRST                      ## host only
var _spots := []                        ## host only: where wisps still are; null = caught
var _until := 0.0                       ## host only: when the moon comes back
var _wisps := []
var _lights := {}                       ## light -> its normal strength
var _dimmer: Tween
var _told := false
var _time := 0.0

## See Warmup: wisps, bats, sweets, shadows and thread.
func warm(stage: Node3D) -> void:
	_light_wisp(stage.global_position).reparent(stage)
	Warmup.stand_still(stage, [HauntedBats.new(-1, PackedFloat32Array([0.0, 1.0]), 1.0, 3.0, 0.0, 0.0), HauntedShadow.new(3.0, 1.0, 0.3)])
	var witch: Script = Toy.kept("res://scripts/haunted_witch.gd")
	for color: Color in witch.SWEETS:
		var sweet := MeshInstance3D.new()
		stage.add_child(sweet)
		witch._wrap(sweet, color)
	var count: Script = Toy.kept("res://scripts/haunted_count.gd")
	HauntedKit.put(stage, HauntedKit.once("count_bubble", count.bubble), Toy.flat(Color("c9a8ff", 0.2)))
	var band: Script = Toy.kept("res://scripts/haunted_bear.gd")
	HauntedKit.put(stage, HauntedKit.once("lash", band.strip), Toy.shared_flat(Color.WHITE))

func _process(delta: float) -> void:
	_time += delta
	for i in _wisps.size():
		if is_instance_valid(_wisps[i]):
			var wisp: Node3D = _wisps[i]
			wisp.get_child(0).position = Vector3(sin(_time * 1.3 + i * 2.0) * 0.25, 1.05 + sin(_time * 2.4 + i) * 0.18, cos(_time * 1.1 + i) * 0.25)
			wisp.get_child(0).rotation.z = sin(_time * 3.0 + i) * 0.15

func _physics_process(delta: float) -> void:
	if not Net.is_host() or world.over:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = DARK_FOR + randf_range(EVERY.x, EVERY.y)
		var spots := _pick_spots()
		if spots:
			_spots = spots
			_until = world.now() + DARK_FOR
			Net.world_event.rpc("twist_moon", [spots, DARK_FOR])
			get_tree().create_timer(DARK_FOR).timeout.connect(func(): _spots = [])
	for i in _spots.size():
		if _spots[i] != null:
			_look_for_a_catch(i)

func _look_for_a_catch(i: int) -> void:
	for t in world.people_targets():
		if ((t.pos - _spots[i]) * Vector3(1, 0, 1)).length() < TOUCH:
			_spots[i] = null
			var s: Dictionary = world.sheets[t.id]
			s.candy_until = maxf(s.candy_until, world.now() + RUSH)
			world.host_heal(t.id, HEAL, true, 0, "pickup")
			Net.world_event.rpc("twist_caught", [i])
			return

## Someone who arrives in the dark gets to see it too. Caught wisps stay in the list as null, because
## everyone counts them the same way.
func host_greet(id: int) -> void:
	var left: float = _until - world.now()
	if left > 2.0 and _spots.any(func(spot): return spot != null):
		Net.world_event.rpc_id(id, "twist_moon", [_spots, left])

## One or two near every player, a few steps away on open ground.
func _pick_spots() -> Array:
	var plan: LevelPlan = world.realm.plan
	var out := []
	for t in world.people_targets():
		for index in plan.islands.size():
			if not plan.inside(index, t.pos):
				continue
			var island: Dictionary = plan.islands[index]
			var found := 0
			for attempt in 24:
				var local := LevelPlan.rim(island, randf() * TAU, randf_range(0.25, 0.75))
				var spot: Vector3 = island.center + local
				if found < 2 and spot.distance_to(t.pos) > 4.0 and LevelPlan.is_clear(island, local, 1.0) and out.all(func(o): return o.distance_to(spot) > 3.5):
					out.append(spot)
					found += 1
			break
	return out.slice(0, 6)

# --- Everyone --------------------------------------------------------------------------------

func on_event(kind: String, d: Array) -> void:
	match kind:
		"twist_moon": _hide_moon(d[0], d[1])
		"twist_caught":
			if d[0] < _wisps.size() and is_instance_valid(_wisps[d[0]]):
				var wisp: Node3D = _wisps[d[0]]
				Fx.sparkle(world, wisp.global_position, GLOW)
				Sound.play("bubble", wisp.global_position, 0.5)
				_blow_out(wisp)

func _hide_moon(spots: Array, seconds: float) -> void:
	if not _told:
		_told = true
		world.hud.toast(tr("The moon is hiding. Catch a wisp for a sweet boost!"))
	if _lights.is_empty():
		for light: DirectionalLight3D in world.realm.find_children("*", "DirectionalLight3D", true, false):
			_lights[light] = light.light_energy
	if _dimmer:
		_dimmer.kill()
	_dimmer = create_tween()
	_dimmer.tween_method(_shine, 1.0, DIM, 1.6).set_trans(Tween.TRANS_SINE)
	_dimmer.tween_interval(maxf(seconds - 1.6, 0.1))
	_dimmer.tween_callback(func():
		for wisp in _wisps:
			if is_instance_valid(wisp):
				_blow_out(wisp))
	_dimmer.tween_method(_shine, DIM, 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	_wisps = spots.map(func(spot): return _light_wisp(spot) if spot != null else null)

func _shine(part: float) -> void:
	for light in _lights:
		light.light_energy = _lights[light] * part

func _light_wisp(spot: Vector3) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = spot
	var flame := Node3D.new()
	root.add_child(flame)
	HauntedKit.put(flame, HauntedKit.once("wisp", _flame.bind(1.0)), Toy.shared_flat(Color("d8fff4")), Vector3.ZERO, false)
	HauntedKit.put(flame, HauntedKit.once("wisp_halo", _flame.bind(1.75)), Toy.shared_flat(Color(GLOW, 0.38)), Vector3.ZERO, false)
	HauntedKit.put(flame, HauntedKit.once("wisp_eyes", _eyes), Toy.shared_flat(HauntedKit.INK), Vector3.ZERO, false)
	flame.rotation.y = GameCamera.YAW
	HauntedKit.put(root, Fx._once(["wisp_spot"], FoeMark.disc_mesh.bind(1.1, Color(GLOW, 0.4))), Toy.shared_flat(Color.WHITE), Vector3.UP * 0.08, false)
	root.scale = Vector3.ONE * 0.05
	root.create_tween().tween_property(root, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return root

func _blow_out(wisp: Node3D) -> void:
	var tw := wisp.create_tween()
	tw.tween_property(wisp, "scale", Vector3.ONE * 0.05, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(wisp.queue_free)

func _flame(size: float) -> Mesh:
	return HauntedKit.new().ball(0.27 * size, Color.WHITE).tube(0.235 * size, 0.0, 0.62 * size, Color.WHITE, Vector3(0, 0.42 * size, 0)).mesh()

func _eyes() -> Mesh:
	var kit := HauntedKit.new()
	for side: float in [-1.0, 1.0]:
		kit.ball(0.05, Color.WHITE, Vector3(side * 0.1, 0.05, 0.49), Vector3(0.8, 1.4, 0.4))
	return kit.mesh()
