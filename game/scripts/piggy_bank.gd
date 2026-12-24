extends Enemy
## The runaway piggy bank: harmless, quick and full of coins. It drops some with every hit, all of
## them when it breaks, and gets away after a while. Nothing ever waits for it.

const STAY := 24.0
const SCARED := 8.0

var toy: PiggyLook
var _left := STAY
var _turn := 0.0
var _way_now := Vector3.ZERO
var _next_coins := 0.0
var _seen := Vector3.INF
var _speed := 0.0

func _build_visual() -> void:
	visual.setup(data.scene, [], Color(look.key))
	visual.scale = Vector3.ONE * float(look.size)
	toy = PiggyLook.new(visual)
	toy.pop_up()

func _process(delta: float) -> void:
	super(delta)
	var here := global_position * Vector3(1, 0, 1)
	if _seen.is_finite() and delta > 0.0:
		_speed = lerpf(_speed, minf(here.distance_to(_seen) / delta, 12.0), 1.0 - exp(-10.0 * delta))
	_seen = here
	if state != State.DEAD:
		toy.move(delta, _speed)

func _show_death() -> void:
	collision_layer = 0
	toy.root.visible = false
	visual.key.visible = false
	Sound.play("chest_open", global_position)
	Fx.star(world, world.bent(global_position) + Vector3.UP, 4.5, UiKit.GOLD)
	Fx.dust(world, global_position + Vector3.UP * 0.4, PiggyLook.PINK, 22, 0.45)

func on_show(what: String, d: Array) -> void:
	if what == "away":      # it hops out of the globe
		Fx.pop_text(world, world.bent(global_position), "Oink!", PiggyLook.PINK, 84)
		Fx.dust(world, global_position, UiKit.CREAM, 14, 0.5)
		toy.root.create_tween().tween_property(toy.root, "position:y", 14.0, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	else:
		super(what, d)

# --- Host ---

func host_damage(amount: float, push: Vector3) -> bool:
	if world.now() > _next_coins:
		_next_coins = world.now() + 0.3
		world.host_give_loot(global_position, func(stats): return {"gold": roundi(randi_range(1, 3) * (1.0 + stats.gold_find) * (1.0 + 0.2 * (world.level - 1)) * Modifiers.value("gold")), "xp": 0, "items": [], "consumables": []})
	_turn = 0.0
	return super(amount, push)

## Off it goes: time is up, or a fight begins.
func host_leave() -> void:
	if gone or is_dead() or _left <= -1.0:
		return
	_left = -1.0
	_tell("away")
	get_tree().create_timer(0.6).timeout.connect(func(): gone = true)

func _host_think(delta: float) -> Vector3:
	_left -= delta
	if _left <= 0.0:
		host_leave()
		return Vector3.ZERO
	_turn -= delta
	if _turn <= 0.0 or _way == Vector3.ZERO:
		_turn = randf_range(0.5, 1.1)
		var friend: Dictionary = world.host_nearest_target(global_position)
		var away: Vector3 = (global_position - friend.pos) * Vector3(1, 0, 1) if friend else Vector3.ZERO
		_way_now = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		if friend and away.length() < SCARED:
			# Back toward the middle when it is cornered at the rim, or it would only run in place.
			_way_now = (away.normalized() + _to_middle() + _way_now * 0.5).normalized()
	_face(_way_now, delta)
	return _walk(_way_now, data.speed, delta)

func _to_middle() -> Vector3:
	var plan: LevelPlan = world.realm.plan
	for island in plan.islands:
		var off: Vector3 = (global_position - island.center) * Vector3(1, 0, 1)
		if off.length() < island.radius * 1.2:
			return -off / island.radius * smoothstep(0.4, 0.9, off.length() / island.radius) * 1.8
	return Vector3.ZERO
