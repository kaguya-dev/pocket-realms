extends LibraryKeeper
## Mister Blotch, a spill with ambitions. He melts, and what leaps out of the puddle splits in two every
## time it lands: big blots, then twice as many of half the size. And he writes signs across the floor:
## three dots, an exclamation mark, two lines with room to stand between them.

const SIZES := [3.1, 2.3, 1.6]
const LEAP := 1.35

func _init() -> void:
	super()
	grit = BossPaper.SHINE
	rubble = "land"

func _build_visual() -> void:
	super()
	_heap.mesh = BossBlotchLook.puddle()

func on_show(what: String, d: Array) -> void:
	match what:
		"blobs": FoeFx.add(world, id, BossBlobs.new(d[0], d[1]), Vector3.ZERO)
		"print": FoeFx.add(world, id, BossPrint.new(d[0], d[1]), Vector3.ZERO)
		_: super(what, d)

## He goes flat.
func _show_tired(seconds: float) -> void:
	_flatten(Vector3(1.35, 0.5, 1.35), 0.5)
	FoeLook.dizzy(self, seconds, 3.6)

func _show_awake() -> void: _flatten(Vector3.ONE, 0.35)

func _flatten(shape: Vector3, seconds: float) -> void:
	if _tip:
		_tip.kill()
	_tip = create_tween()
	_tip.tween_property(visual, "scale", shape * float(look.size), seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## All that is left is the comma he was meant to be.
func _send_driver_home() -> void:
	var comma := Node3D.new()
	add_child(comma)
	HauntedKit.put(comma, BossBlotchLook.comma(), DesertKit.clay(0.03))
	_run_home(comma, "Fine. I'll be a comma.", 5, 0.9)

# --- Host: moves -----------------------------------------------------------------------------

func _do_split() -> void:
	var rounds := 2 + int(phase > 0)
	var steps := [[0.001, _dive], [0.5, _leap_out.bind(rounds)]]
	steps.append([0.5 + rounds * LEAP, _aim_rise])
	steps.append([0.5 + rounds * LEAP + 1.2, _burst_out])
	steps.append([0.5 + rounds * LEAP + 2.6, _finish_move.bind(0.6)])
	_start_plan(steps)

func _leap_out(rounds: int) -> void:
	var from := global_position * Vector3(1, 0, 1)
	var hops := []
	for t in world.host_targets().slice(0, 3):
		_add_hop(hops, from, _clamped(t.pos, 2.0), SIZES[0])
	for i in 12:
		if hops.size() < 2 + int(phase == 2):
			_add_hop(hops, from, home + BossBits.toward(randf() * TAU) * randf_range(3.0, ARENA - 3.0), SIZES[0])
	_send_blobs(hops, 0, rounds)

## `hops`: [from, to, radius] each. Two of them never leave less than a toy's width between them.
func _add_hop(hops: Array, from: Vector3, to: Vector3, radius: float) -> void:
	if hops.all(func(h): return h[1].distance_to(to) > h[2] + radius + 1.2):
		hops.append([from, to, radius])

func _send_blobs(hops: Array, number: int, rounds: int) -> void:
	for hop in hops:
		_mark("circle", hop[1], 0.0, hop[2], 0.0, LEAP)
	_tell("blobs", [hops, LEAP])
	_also(LEAP, func():
		Net.world_event.rpc("boom", [hops[0][1], hops[0][2], "land"])
		_hurt_hops(hops)
		if number + 1 < rounds:
			_send_blobs(_split_up(hops, number + 1), number + 1, rounds))

func _hurt_hops(hops: Array) -> void:
	for t in world.host_targets():
		for hop in hops:
			if ((t.pos - hop[1]) * Vector3(1, 0, 1)).length() <= hop[2]:
				world.host_hurt_player(t.id, damage * 0.8, hop[1], 8.0)
				break

## Out to both sides of the way it came.
func _split_up(hops: Array, number: int) -> Array:
	var out := []
	for hop in hops:
		var way: float = BossBits.yaw_of(hop[1] - hop[0]) if hop[1].distance_to(hop[0]) > 0.5 else randf() * TAU
		for side: float in [-1.0, 1.0]:
			var to: Vector3 = hop[1] + BossBits.toward(way + side * randf_range(0.7, 1.5)) * randf_range(4.2, 5.6)
			_add_hop(out, hop[1], _clamped(to, 1.6), SIZES[number])
	return out

## One sign after the other, each aimed at somebody.
func _do_signs() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var steps := []
	var start := randi() % 3
	for i in 3 + phase:
		steps.append([0.1 + i * 1.75, _write.bind((start + i) % 3)])
	steps.append([steps[-1][0] + 2.7, _finish_move.bind(0.6)])
	_start_plan(steps)

func _write(sign: int) -> void:
	_target = {}
	_choose_target()
	var yaw := _look_at_target()
	_show_state(State.WINDUP)
	_tell("strike", ["2H_Melee_Attack_Chop", 1.4, 0.38, 0.49])
	_cry("foe_windup")
	var from := global_position * Vector3(1, 0, 1)
	var far := 6.0 if _target.is_empty() else _to_target().length()
	for group in strokes_of(sign, from, yaw, far):
		var strokes: Array = group[1]
		_also(group[0] + 0.001, func():
			for s in strokes:
				_mark(s[0], s[1], s[2], s[3], s[4], 1.4)
			_tell("print", [strokes, 1.4]))
		_also(group[0] + 1.4, func():
			_show_state(State.ATTACK)
			_hurt_strokes(strokes))

## What each sign is made of: [[seconds later, strokes]]. A stroke is what a FoeMark needs.
static func strokes_of(sign: int, from: Vector3, yaw: float, far: float) -> Array:
	var dir := BossBits.toward(yaw)
	var side := BossBits.toward(yaw + PI / 2.0)
	match sign:
		0:      # three dots, the middle one on you
			var step := clampf(far * 0.5, 3.6, 6.0)
			return range(3).map(func(i): return [i * 0.25, [["circle", from + dir * step * (i + 1), 0.0, 1.8, 0.0]]])
		1:      # an exclamation mark
			return [[0.0, [["lane", from + dir * 0.6, yaw, 7.4, 3.0], ["circle", from + dir * 11.6, 0.0, 1.9, 0.0]]]]
	return [[0.0, [["lane", from - side * 2.5, yaw, 11.0, 2.4], ["lane", from + side * 2.5, yaw, 11.0, 2.4]]]]      # equals

func _hurt_strokes(strokes: Array) -> void:
	for t in world.host_targets():
		for s in strokes:
			var at: Vector3 = (t.pos - s[1]) * Vector3(1, 0, 1)
			var dir := BossBits.toward(s[2])
			var hit: bool = at.length() <= s[3] if s[0] == "circle" else at.dot(dir) > -0.1 and at.dot(dir) < s[3] + 0.1 and absf(at.cross(dir).y) < s[4] * 0.5 + 0.1
			if hit:
				world.host_hurt_player(t.id, damage * 0.8, t.pos - dir, 7.0)
				break
