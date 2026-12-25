extends LibraryKeeper
## Inspector Overdue, a returns box on wheels. He stamps whatever stands still for too long, and his book
## cart rattles through the hall from wall to wall; it always leaves from where it stopped.

const STAMP := 2.7
const STAMP_WAIT := 1.25
const CART := 2.9
const CART_WAIT := 1.3
const LATE_FOR := 6.0               ## seconds that a stamped toy wears its ticket

func _init() -> void:
	super()
	rubble = "gate_close"

## He is posted: through the ceiling, wheels first.
func _come_in() -> void:
	_deep_tween.kill()
	_deep = -HIGH
	visual.position.y = HIGH
	visual.rotation.x = -0.25
	_sink_to(0.0, 0.5, 1.05, Tween.TRANS_QUAD, Tween.EASE_IN)
	_deep_tween.tween_callback(func():
		visual.squash(2.0)
		_parts.open(true)
		_tilt(0.0, 0.4, Tween.TRANS_BACK, Tween.EASE_OUT))
	_deep_tween.tween_interval(0.5)
	_deep_tween.tween_callback(func(): _parts.open(false))

func on_show(what: String, d: Array) -> void:
	match what:
		"stamps":
			for spot in d[0]:
				FoeFx.add(world, id, BossStamp.new(d[1]), spot, GameCamera.YAW)
		"late": _show_late(d[0])
		"cart": FoeFx.add(world, id, BossTrolley.new(d[2], d[3], d[4]), d[0], d[1])
		_: super(what, d)

## A ticket over the head of whoever was too slow. It costs nothing but pride.
func _show_late(player_id: int) -> void:
	if not world.players.has(player_id):
		return
	var player: Player = world.players[player_id]
	Fx.pop_text(world, world.bent(player.global_position) + Vector3.UP * 0.8, "LATE!", Color("ffd98a"), 92)
	if player.has_node("Ticket"):
		return
	var ticket := HauntedKit.put(player, HauntedKit.once("lb_ticket", BossOverdueLook.ticket), BossPaper.clay(), Vector3.UP * 2.75)
	ticket.name = "Ticket"
	ticket.rotation.y = GameCamera.YAW
	ticket.top_level = false
	ticket.scale = Vector3.ONE * 0.05
	var tw := ticket.create_tween()
	tw.tween_property(ticket, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(LATE_FOR)
	tw.tween_property(ticket, "scale", Vector3.ONE * 0.05, 0.2)
	tw.tween_callback(ticket.queue_free)

## The one book that nobody could find was in his own box all along.
func _send_driver_home() -> void:
	var book := Node3D.new()
	add_child(book)
	HauntedKit.put(book, BossOverdueLook.lost_book(), DesertKit.clay(0.03))
	_run_home(book, "Oh. I had it myself.", 7, 0.45)

# --- Host: moves -----------------------------------------------------------------------------

## A stamp over everybody's head, again and again. Keep walking, and away from each other.
func _do_stamps() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Taunt", 1.4])
	_cry("boss_roar")
	var steps := []
	var each := 1.5 - 0.1 * phase
	for i in 3 + phase:
		steps.append([0.2 + i * each, _stamp])
	steps.append([steps[-1][0] + STAMP_WAIT + 1.1, _finish_move.bind(0.6)])
	_start_plan(steps)

func _stamp() -> void:
	_show_state(State.WINDUP)
	var spots := []
	for t in world.host_targets():
		_add_stamp(spots, _clamped(t.pos, 1.6))
	for i in 10:      # and some just to be sure
		if spots.size() < 3 + phase:
			_add_stamp(spots, home + BossBits.toward(randf() * TAU) * sqrt(randf()) * (ARENA - 3.0))
	for spot in spots:
		_mark("circle", spot, 0.0, STAMP, 0.0, STAMP_WAIT)
	_tell("stamps", [spots, STAMP_WAIT])
	_also(STAMP_WAIT, func():
		_show_state(State.ATTACK)
		Net.world_event.rpc("boom", [spots[0] if spots else home, STAMP, "land"])
		for t in world.host_targets():
			for spot in spots:
				if ((t.pos - spot) * Vector3(1, 0, 1)).length() <= STAMP:
					var had: float = t.hp
					world.host_hurt_player(t.id, damage * 0.8, spot, 6.0)
					if world.sheets[t.id].hp < had:
						_tell("late", [t.id])
					break)

func _add_stamp(spots: Array, spot: Vector3) -> void:
	if spots.all(func(other): return other.distance_to(spot) > STAMP * 2.0 + 1.2):
		spots.append(spot)

## The cart starts at one wall, rolls through somebody to the next, turns there, and goes on.
func _do_cart() -> void:
	_show_state(State.WINDUP)
	_tell("act", ["Spellcast_Summon", 1.8])
	_cry("boss_roar")
	var many := 4 + phase
	var each := CART_WAIT + 0.2 - 0.05 * phase      # one after the other: whoever sidesteps a lane must not step into the last one
	var at := [home + BossBits.toward(randf() * TAU) * (ARENA - 1.4)]
	var steps := []
	for i in many:
		steps.append([0.2 + i * each, _roll_cart.bind(at, i == many - 1)])
	steps.append([steps[-1][0] + CART_WAIT + 1.2, _finish_move.bind(0.6)])
	_start_plan(steps)

## `at` holds where the cart stands now, and afterwards where it will stand.
func _roll_cart(at: Array, last: bool) -> void:
	_target = {}
	_choose_target()
	_show_state(State.WINDUP)
	var from: Vector3 = at[0]
	var aim := home if _target.is_empty() else _clamped(_target.pos, 1.5)
	if aim.distance_to(from) < 5.0:      # not along the wall
		aim = home
	var dir := ((aim - from) * Vector3(1, 0, 1)).normalized()
	var out := (from - home) * Vector3(1, 0, 1)
	var edge := ARENA - 1.4
	var along := out.dot(dir)
	var length := -along + sqrt(maxf(along * along - out.length_squared() + edge * edge, 0.0))
	var yaw := BossBits.yaw_of(dir)
	at[0] = from + dir * length
	_mark("lane", from, yaw, length, CART, CART_WAIT)
	_tell("cart", [from, yaw, length, CART_WAIT, last])
	_cry("foe_windup")
	_also(CART_WAIT, func():
		_show_state(State.ATTACK)
		_hurt_lanes([[from, yaw, length]], CART, damage * 0.8, 9.0))
