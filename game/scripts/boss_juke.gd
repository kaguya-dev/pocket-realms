extends "res://scripts/future_boss.gd"
## DJ Jukes. The bass makes the floor jump in rings around the middle, in a rhythm: one ring after
## the other, later two at a time. The laser lanes turn a little further on every beat.

const RINGS := [0.0, 4.8, 9.4, 14.0]
const BEATS := [
	[[0], [1], [2], [0], [1], [2]],
	[[0, 2], [1], [0, 2], [1], [0, 2], [1]],
	[[0, 2], [1], [0, 1], [2], [1, 2], [0], [0, 2], [1]],
]

func on_show(what: String, d: Array) -> void:
	match what:
		"bass": FoeFx.add(world, id, BossFlood.new(d[1], [Vector3.ZERO], d[0], d[2]), d[3])
		"thump":
			visual.squash(1.1)
			toy.screen.show_face("grin")
			for ring in d[0]:
				Fx.ring(world, d[1], RINGS[ring + 1], toy.phases[toy._phase])
			world.camera.shake(0.1)
		_: super(what, d)

func _do_bass() -> void:
	_show_state(State.WINDUP)
	_tell("pose", ["raise", 1.2])
	_cry("boss_roar")
	var windup := 1.35 - 0.06 * phase
	var steps := []
	for i in BEATS[phase].size():
		steps.append([0.2 + i * (windup + 0.05), _aim_bass.bind(BEATS[phase][i], windup)])
		steps.append([0.2 + i * (windup + 0.05) + windup, _thump.bind(BEATS[phase][i])])
	steps.append([steps[-1][0] + 1.2, _finish_move.bind(0.6)])
	_start_plan(steps)

func _aim_bass(rings: Array, windup: float) -> void:
	for ring: int in rings:
		if ring == 0:
			_mark("circle", home, 0.0, RINGS[1], 0.0, windup)
		else:
			_tell("bass", [RINGS[ring], RINGS[ring + 1], windup, home])

func _thump(rings: Array) -> void:
	_show_state(State.ATTACK)
	_tell("thump", [rings, home])
	_cry("foe_shoot")
	for t in world.host_targets():
		var far: float = ((t.pos - home) * Vector3(1, 0, 1)).length()
		if rings.any(func(r): return far > RINGS[r] + 0.1 and far < RINGS[r + 1] - 0.1):
			world.host_hurt_player(t.id, damage * 0.8, Vector3.INF, 0.0, "magic")

## Each volley is turned by an eighth, so the gaps move around you.
func _do_strobe() -> void:
	_show_state(State.WINDUP)
	_cry("boss_roar")
	var windup := 1.25 - 0.06 * phase
	var volleys := 4 + phase
	var steps := []
	var way := 1.0 if randf() < 0.5 else -1.0
	for i in volleys:
		_scan(steps, 0.1 + i * (windup + 0.3), windup, GameCamera.YAW + i * way * PI / 4.0, 0.0 if i % 2 else SCAN_WIDTH)
	steps.append([0.1 + volleys * (windup + 0.3) + 0.4, _finish_move.bind(0.6)])
	_start_plan(steps)
