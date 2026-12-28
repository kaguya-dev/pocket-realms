extends Node3D
## Sandbox Desert's own trick: now and then the floor of a fight starts to bubble, and a moment later
## sand geysers shoot up. They throw everybody who stands there into the air, but they hurt your foes
## far more than you, and leave them dizzy: so lure them on. The big sandpit has none.
## The host picks the spots and sees who stands on them; the rest is only a picture.

const FIRST := 9.0                      ## seconds into a fight
const EVERY := Vector2(12.0, 18.0)
const WARN := 2.4
const RADIUS := 1.8
const APART := 5.2
const FOE_SHARE := 0.25                 ## of a foe's health
const FOE_DIZZY := 2.2
const HURT := 5.0                       ## for you, before armour; grows with the enemies' level

var world: Node
var _wait := FIRST                      ## host only: counts only during fights
var _spots := []                        ## host only: what is bubbling right now
var _blow_at := 0.0                     ## host only
var _geysers: Array = []
var _told := false

## See Warmup: everything that only this world throws, digs up or lights.
func warm(stage: Node3D) -> void:
	Warmup.stand_still(stage, [DesertGeyser.new(1.0), DesertSurge.new(3.0, 3.0), DesertGlare.new(0, 1.0, 1.0, 1.0, 0.0)])
	for part: Node3D in stage.find_children("*", "MeshInstance3D", true, false):
		if part.get_parent() is DesertGeyser or part.get_parent() is DesertGlare:
			part.visible = true
	for what in [DesertTowerLook.ball(), DesertCactusLook.burr(), DesertCactusLook.blossom(DesertKit.CORAL), DesertKit.mound()]:
		HauntedKit.put(stage, what, DesertKit.clay())
	stage.add_child(DesertCrabLook.driver())
	Toy.kept(GameData.enemies().d_tower.script)
	var visual := CharacterVisual.new()
	stage.add_child(visual)
	visual.setup(GameData.enemies().d_tower.scene)
	DesertTowerLook.new(visual)

func _physics_process(delta: float) -> void:
	if not Net.is_host() or world.over:
		return
	if not _spots.is_empty():
		if world.now() >= _blow_at:
			_blow()
		return
	var foes := _foes_about()
	if foes.is_empty():
		_wait = maxf(_wait, 4.0)       # never right at the start of a fight
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(EVERY.x, EVERY.y) / Rungs.twist()
		_spots = _pick_spots(foes)
		_blow_at = world.now() + WARN
		if not _spots.is_empty():
			Net.world_event.rpc("twist_bubble", [_spots, WARN])

func _in_the_pit() -> bool:
	var plan: LevelPlan = world.realm.plan
	return world.host_targets().any(func(t): return plan.inside(plan.arena, t.pos))

func _foes_about() -> Array:
	return [] if _in_the_pit() else world.enemies.values().filter(func(e): return not e.is_dead() and e.state != Enemy.State.IDLE)

## Near the foes and the players, on open ground, with plenty of room in between.
func _pick_spots(foes: Array) -> Array:
	var plan: LevelPlan = world.realm.plan
	var near: Array = foes.map(func(e): return e.global_position)
	near.shuffle()
	near = near.slice(0, 3) + world.host_targets().map(func(t): return t.pos)
	var out := []
	for around: Vector3 in near:
		for attempt in 12:
			var spot: Vector3 = (around + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.0, 3.0)) * Vector3(1, 0, 1)
			if out.all(func(o): return o.distance_to(spot) > APART) and _is_open(plan, spot):
				out.append(spot)
				break
	return out.slice(0, 3 + world.party().x / 3)

func _is_open(plan: LevelPlan, spot: Vector3) -> bool:
	for index in plan.islands.size():
		var island: Dictionary = plan.islands[index]
		if plan.inside(index, spot, RADIUS + 0.6):
			return LevelPlan.is_clear(island, spot - island.center, RADIUS * 0.8)
	return false

func _blow() -> void:
	var spots := _spots
	_spots = []
	var thrown := []
	for spot: Vector3 in spots:
		world.host_hurt_area(spot, RADIUS, HURT * (1.0 + 0.11 * (world.level - 1)), 10.0)
		for foe: Enemy in world.enemies.values():
			if not foe.is_dead() and ((foe.global_position - spot) * Vector3(1, 0, 1)).length() < RADIUS + foe.body_radius * 0.5:
				thrown.append(foe.id)
				# "" would mean "whatever player 0 deals"; sand is as solid as it gets.
				world.host_strike(foe, foe.max_hp * FOE_SHARE, 0, Vector3.ZERO, true, false, true, "phys")
				if not foe.is_dead():
					foe.tied_until = maxf(foe.tied_until, world.now() + FOE_DIZZY)
	Net.world_event.rpc("twist_blow", [thrown])

## Someone who arrives while it bubbles must see it too.
func host_greet(id: int) -> void:
	var left: float = _blow_at - world.now()
	if not _spots.is_empty() and left > 0.3:
		Net.world_event.rpc_id(id, "twist_bubble", [_spots, left])

# --- Everyone --------------------------------------------------------------------------------

func on_event(kind: String, d: Array) -> void:
	match kind:
		"twist_bubble": _bubble(d[0], d[1])
		"twist_blow": _shoot_up(d[0])

func _bubble(spots: Array, seconds: float) -> void:
	if not _told:
		_told = true
		world.hud.toast(tr("The sand is bubbling! Lure your foes onto it."))
	_geysers = []
	for spot: Vector3 in spots:
		var geyser := DesertGeyser.new(seconds)
		add_child(geyser)
		geyser.global_position = spot
		_geysers.append(geyser)
		FoeFx.add(world, 0, FoeMark.new("circle", RADIUS, 0.0, seconds), spot)

func _shoot_up(thrown: Array) -> void:
	for geyser in _geysers:
		if is_instance_valid(geyser):
			geyser.blow()
			Fx.dust(world, geyser.global_position, DesertKit.SAND, 18, 0.6)
			Fx.ring(world, geyser.global_position, RADIUS, DesertKit.CREAM)
			Sound.play("sand_spout", geyser.global_position)
	for id: int in thrown:
		if world.enemies.has(id):
			var foe: Enemy = world.enemies[id]
			var tw := foe.visual.create_tween()
			tw.tween_property(foe.visual, "position:y", 1.5 if foe.body_radius > 0.6 else 2.6, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(foe.visual, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			if not foe.is_dead():
				FoeLook.dizzy(foe, FOE_DIZZY, 2.45 * float(foe.look.size))
