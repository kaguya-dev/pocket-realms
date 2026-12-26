extends "res://dev/bot_sim_check.gd"
## Development only: a whole mission of the private test version, played by the test player with two bots, then one
## that is left early. tools/telemetry/report.py has to read the file, with the bots, what healed and the shots in it,
## and nothing of the bots may be booked on the player.
##   LIMIT=900 tools/run --headless --fixed-fps 60 res://dev/alpha_bots_check.tscn -- --autopilot= --port=44650 --who=average --class=archer --level=5 --gear=1 --world=forest --difficulty=0 --missions=1 --seed=3 --bots=2 --keep=/abs/file.prdata

var _file := "user://alpha_bots_check.prdata"
var _failures := 0
var _tally := {}

func ok(good: bool, what: String) -> void:
	print("PASS  " if good else "FAIL  ", what)
	_failures += int(not good)

func _one_mission() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--keep="):
			_file = arg.get_slice("=", 1)
	if FileAccess.file_exists(_file):
		DirAccess.remove_absolute(_file)
	Telemetry.set_alpha(true)
	Telemetry._forced = _file
	Telemetry._obey()
	await super()
	await _leave_early()
	Telemetry.finish()
	_read()
	print("ALPHA BOTS CHECK %s failures=%d" % ["PASS" if _failures == 0 else "FAIL", _failures])

func _let_go_of_everything() -> void:
	super()
	for id in _world.sheets:
		_tally[id] = _world.tally.all(id).duplicate()

func _leave_early() -> void:
	Net.start_mission(0, "forest")
	await Autopilot.until(func(): return Telemetry._running, "the second mission begins", 60.0)
	await Autopilot.wait(3.0)
	Net.return_to_lobby()
	await Autopilot.wait(1.5)

func _read() -> void:
	var out := OS.get_user_data_dir().path_join("alpha_bots_check.json")
	var said := []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://").path_join("../tools/telemetry/report.py"), "--json=" + out, ProjectSettings.globalize_path(_file)], said, true)
	print(said[0])
	ok(code == 0, "the report reads the file")
	for word in ["Bots", "Archer:", "With and without bots", "bot, "]:
		ok(word in said[0], "the report shows: " + word)
	var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(out))
	var runs: Dictionary = _find(all, "runs")
	var run: Dictionary = runs.get("1", {})
	ok(run.get("end") in ["won", "lost"], "the mission has an end: %s" % run.get("end"))
	var bots: Array = run.get("bots", [])
	ok(bots.size() == 2 and run["is"].bots == 2 and run["is"].party == 1, "two bots and one person: %s" % JSON.stringify(bots))
	var theirs := 0.0
	for id in _tally:
		theirs += _tally[id].get("damage", 0.0) if Bots.is_id(id) else 0.0
	var written: float = bots.reduce(func(sum, one): return sum + one.damage, 0.0)
	ok(theirs > 0.0 and absf(written - theirs) < 3.0, "what the bots dealt: %d, the game counted %d" % [written, theirs])
	var given: float = run.get("given", {}).values().reduce(func(sum, one): return sum + one.hp, 0.0)
	var mine: float = _tally[1].get("damage", 0.0)
	ok(mine > 0.0 and absf(given - mine) < mine * 0.03 + 5.0, "what the player dealt, without the bots: %d, the game counted %d" % [given, mine])
	ok(not run.get("heals", {}).is_empty(), "what healed: %s" % JSON.stringify(run.get("heals")))
	ok(run.get("arrows", {}).get("n", 0) > 0, "shots: %s" % JSON.stringify(run.get("arrows")))
	ok(runs.get("2", {}).get("end") == "left" and runs["2"].get("bots", []).size() == 2, "a mission left early knows its bots too")

## The first dictionary of that name, however the report wraps it.
func _find(where: Variant, key: String) -> Dictionary:
	if where is Dictionary and where.get(key) is Dictionary:
		return where[key]
	for one in where.values() if where is Dictionary else where if where is Array else []:
		if one is Dictionary or one is Array:
			var found := _find(one, key)
			if found:
				return found
	return {}
