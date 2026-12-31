extends "res://dev/short08_master_peek.gd"
## Development only: the test player alone in the boss's arena, without the boss, against foes in rounds; for the bets in short films.
##   LIMIT=600 SIZE=1080x1920 tools/peek --fixed-fps 30 --disable-vsync res://dev/arena_film.tscn -- --autopilot= --hz=30 --who=master --class=guard --missions=1 --gear=1 --difficulty=2 --hard
##     --port=N --seed=1 --level=10 --world=forest --boss=b_drum --rounds=warrior:1,warrior:2,minion:4+mage:2 --take=NAME --film=/abs/dir [--dry]
## Without a film (tools/run --headless ... --dry) it only says how the rounds went. One life, nobody mends between the rounds.
## Next to the film: NAME.rounds, a line for each picture: number of the round, foes standing, foes beaten in all.

var _rounds: PackedStringArray
var _dry := "--dry" in OS.get_cmdline_user_args()
var _round := 0
var _beaten := 0
var _lines: FileAccess

func _film() -> void:
	if not _dry: super()

func _to_the_boss() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rounds="): _rounds = arg.get_slice("=", 1).split(",")
	while _world.mission.state.get("stages", 0) == 0 or not _world.mission._running: await get_tree().process_frame
	await Autopilot.wait(1.0)
	var middle: Vector3 = _world.realm.plan.boss_spot * Vector3(1, 0, 1)
	_world.mission._running = false      # no waves, no boss, no way on
	_world.mission.state.at = _world.realm.plan.arena
	_world.mission.state.stage = _world.mission.state.stages - 1
	_world.mission.state.fight = _world.realm.plan.arena
	_world.sheets[1].pos = middle
	Net.world_event.rpc("mission_pull", [1, middle])
	if not _dry: _lines = FileAccess.open(_folder.path_join(_take + ".rounds"), FileAccess.WRITE)
	_fight_on(middle)      # the test player acts meanwhile
	if _lines: _count()

func _fight_on(middle: Vector3) -> void:
	await Autopilot.wait(1.2)
	for what in _rounds:
		_round += 1
		var kinds := []
		for part in what.split("+"):
			for i in int(part.get_slice(":", 1)): kinds.append(part.get_slice(":", 0))
		var before := _beaten
		for i in kinds.size():
			var ring := 9.0 + 2.2 * (i / 24)
			var many := mini(24, kinds.size() - i / 24 * 24)
			var turn := TAU * (i % 24) / many + 0.4 * (i / 24)
			_world.spawn_enemy(kinds[i], middle + Vector3(sin(turn) * minf(ring, 14.5), 0.1, cos(turn) * minf(ring, 14.5)), {})
		var began: float = _world.now()
		while _world.living_enemies() > 0 and not _world.sheets[1].down and _world.now() - began < 180.0:
			_beaten = before + kinds.size() - _world.living_enemies()
			await get_tree().physics_frame
		_beaten = before + kinds.size() - _world.living_enemies()
		print("ROUND %d %s: %s after %.0f s, %d beaten in all, health %.0f%%" % [_round, what, "DOWN" if _world.sheets[1].down else "cleared" if _world.living_enemies() == 0 else "NO END", _world.now() - began, _beaten, 100.0 * _world.sheets[1].hp / _world.sheets[1].stats.max_hp])
		if _world.sheets[1].down or _world.living_enemies() > 0: break
		await Autopilot.wait(1.6)
	await Autopilot.wait(2.5)
	print("ARENA END round %d beaten %d %s" % [_round, _beaten, "down" if _world.sheets[1].down else "standing"])
	_until = -INF
	if _dry: get_tree().quit()

func _count() -> void:
	while is_instance_valid(_world) and _lines:
		await RenderingServer.frame_post_draw
		if is_instance_valid(_world): _lines.store_line("%d,%d,%d,%d" % [_n, _round, _world.living_enemies(), _beaten])
