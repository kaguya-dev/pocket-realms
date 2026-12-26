extends "res://dev/films_peek.gd"
## Development only: measures every frame of every boss film on four shapes of screen at once and tells how often the
## boss's head or body leaves the part of the picture that bars and words leave free. Must be zero.
##   LIMIT=600 tools/run --headless --fixed-fps 30 res://dev/films_check.tscn -- --autopilot=none --port=42600 [--world=forest] [--boss=b_chef] [--party=6] [--big] [--log]
## "before" is what the film's own camera would have shown without FilmFrame.

const SCREENS := {"16:9": Vector2(1280, 720), "phone 20:9": Vector2(1600, 720), "21:9": Vector2(1707, 720), "4:3": Vector2(1280, 960)}
const GIVES := 0.004          ## share of the screen's height that nobody sees

var tells := false
var failures := 0
var sums := {"films": 0, "cut": 0, "now": 0}
var _frames := {}             ## screen -> FilmFrame, for the shapes this window doesn't have
var _cuts := -1
var _last := {}               ## screen -> where the camera was, and where the film wanted it
var _seen := {}
var _whole := AABB()

func ok(good: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if good else "FAIL", what])
	failures += 0 if good else 1

func _ready() -> void:
	tells = "--log" in OS.get_cmdline_user_args()
	var where := GameData.WORLDS.duplicate()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world="): where = [arg.get_slice("=", 1)]
		elif arg.begins_with("--boss="): bosses = [arg.get_slice("=", 1)]
		elif arg.begins_with("--party="): party = int(arg.get_slice("=", 1))
	big = "--big" in OS.get_cmdline_user_args()
	await get_tree().process_frame
	get_tree().current_scene = null
	if not _hosts():
		return
	await wait(0.6)
	for world_id: String in where:
		for boss: String in GameData.bosses(world_id):
			if bosses.is_empty() or boss in bosses:
				await _one(world_id, boss)
	if bosses.is_empty():
		await _pages()
	ok(sums.now == 0, "%d of %d films cut off their boss before, now %d" % [sums.cut, sums.films, sums.now])
	print("FILMS %s failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(failures)

func _roll(world: Node, _at: Array) -> void:
	await _watch(func():
		_line_up(world)
		return world.mission.films.is_playing() and not world.over)

## Measures every frame for as long as `on` says yes.
func _watch(on: Callable) -> void:
	_seen = {}
	_cuts = -1
	_frames.clear()
	for screen in SCREENS:
		_frames[screen] = FilmFrame.new()
		_seen[screen] = {"frames": 0, "close": 0, "coming": 0, "out": 0, "far": 0.0, "was": 0, "was_far": 0.0, "jump": 0.0, "jumps": "", "when": {}}
	while on.call():
		if Cinema.running and Cinema.running.shown >= 0:
			_measure(Cinema.running)
		await get_tree().process_frame

## The scenes of the story: can, key piece and Snatchet.
func _pages() -> void:
	Story.forced = true
	for page: String in Story.pages():
		if page in ["opening", "cliffhanger"]:
			continue
		var stage := Node3D.new()
		add_child(stage)
		StoryScenes.show_page(stage, page, [])
		await get_tree().process_frame
		var film := Cinema.running
		await _watch(func(): return is_instance_valid(film) and not film._ending)
		_save("story " + page)
		await wait(0.5)
		stage.queue_free()
		await wait(0.1)

## At the usual camera: the boss's face under its health bar and your own toy in the picture, wherever both stand.
func _fight(world: Node, foe: Enemy) -> void:
	var me: Player = world.local_player()
	var face := FilmBody.new([foe], true)
	var was := get_window().size
	var hidden := 0
	var lost := 0
	var all := 0
	var worst := 0.0
	for i in 8:
		get_window().size = Vector2i(SCREENS.values()[(i + sums.films) % 4])
		var way := Vector3(0, 0, 5.5 if i % 2 else 9.5).rotated(Vector3.UP, TAU * i / 8.0)
		for frame in 45:
			me.global_position = foe.global_position * Vector3(1, 0, 1) + way + Vector3.UP * 0.1
			foe.global_position = foe.global_position.lerp(foe.home + way * -0.8, 0.05) * Vector3(1, 0, 1)
			await get_tree().process_frame
			if frame < 30 or not foe.visual.is_visible_in_tree() or absf(foe.visual.position.y) > 2.0:
				continue
			var cam: GameCamera = world.camera
			var size := get_viewport().get_visible_rect().size
			var view := [cam.global_position, cam.global_position - cam.global_basis.z * 20.0, cam.fov]
			var out := _out(view, cam._focus, face.now(), Rect2(0, size.y * 0.13, size.x, size.y * 0.87), size)
			var toy := cam.unproject_position(me.global_position + Vector3.UP * 0.8) / size
			all += 1
			hidden += int(out > 0.02)
			worst = maxf(worst, out)
			lost += int(not Rect2(0.02, 0.1, 0.96, 0.82).has_point(toy))
	get_window().size = was
	# The camera of the fight is the game's own; this only tells how often it hides the face.
	print("   %s in the fight: face hidden %d of %d (by %.2f at most), own toy lost %d" % [foe.kind, hidden, all, worst, lost])

## The results: every toy whole on every shape of screen, with its hat and wings.
func _after(world: Node) -> void:
	await until_results(world)
	ok(_flash[1] > 0 and _flash[0] < 0.02, "the HUD stays away after the last film (%.2f, %d frames)" % _flash)
	_flash = [0.0, 0]
	var stage: ResultsStage = world.hud._results.stage if world.hud._results else null
	if stage == null:
		ok(false, "there is a stage")
		return
	await wait(2.5)
	var was := get_window().size
	for screen: String in SCREENS:
		get_window().size = Vector2i(SCREENS[screen])
		await wait(0.2)
		stage._jump()
		var worst := 0.0
		for i in 40:
			await get_tree().process_frame
			var view := [stage.cam.position, stage.cam.position - stage.cam.basis.z * 14.0, stage.cam.fov]
			worst = maxf(worst, _out(view, view[1], stage._all_toys.now(), Rect2(0, 0, stage.size.x * stage._now.free, stage.size.y), stage.size))
		ok(worst <= GIVES, "results on %s (%s): every toy is whole (%.2f)" % [screen, stage.size, worst])
	get_window().size = was

func until_results(world: Node) -> void:
	for i in 200:
		if world.hud._results and world.hud._results.stage.visible:
			return
		await get_tree().process_frame

var _flash := [0.0, 0]       ## how much of the HUD showed after the last film, and in how many frames somebody looked

func _process(_delta: float) -> void:
	var world: Node = Net.world
	if is_instance_valid(world) and world.hud and world.mission and world.mission.state.get("film", {}).get("kind", "") == "defeat" and not Cinema.is_on():
		_flash = [maxf(_flash[0], world.hud._frame.modulate.a if world.hud.visible else 0.0), _flash[1] + 1]

func _measure(film: Cinema) -> void:
	var shot: Dictionary = film._shots[film.shown]
	var body: FilmBody = shot.get("keep")
	var parts := body.now() if body and body.is_there() else []
	var fresh := film.cuts != _cuts
	_cuts = film.cuts
	for screen: String in SCREENS:
		var size: Vector2 = SCREENS[screen]
		var free := film.free_area(size, shot)
		if fresh:
			_frames[screen].cut()
		var now: Array = _frames[screen].follow(film.view, parts, free, size, film.step, shot.get("inside", []))
		var seen: Dictionary = _seen[screen]
		seen.frames += 1
		var at: Vector3 = now[0]
		if not fresh and _last.has(screen):
			var pace: float = ((at - _last[screen][0]).length() - (film.view[0] - _last[screen][1]).length()) / maxf(film.step, 0.001)
			if pace > 8.0 and "--why" in OS.get_cmdline_user_args() and screen == "16:9":
				print("   why %d@%.2f %.0f m/s, whole was %s" % [film.shown, film._time, pace, _whole])
				for one in parts:
					if not _whole.grow(0.3).encloses(one[3]): print("        ", one[3], " ", one[5] if one.size() > 5 else "")
			if screen == "16:9":
				_whole = AABB(parts[0][3]) if parts else AABB()
				for one in parts: _whole = _whole.merge(one[3])
			if pace > seen.jump:
				seen.jump = pace
				seen.jumps = "%d@%.1f" % [film.shown, film._time]
		_last[screen] = [at, film.view[0]]
		if parts.is_empty():
			continue
		if body.spread > 0.0:
			_how_big(film, screen, now, parts, free, size)
		if body.is_coming_in():
			seen.coming += 1
			continue
		if body.head_only:
			seen.close += 1
		if film._bars < 1.0:      # still gliding over from the game's own camera
			continue
		var was := _out(film.view, film.view[1], parts, free, size)
		var is_ := _out(now, film.view[1], parts, free, size)
		if was > GIVES:
			seen.was += 1
			seen.was_far = maxf(seen.was_far, was)
		if is_ > GIVES:
			seen.out += 1
			seen.far = maxf(seen.far, is_)
			seen.when["%d@%.1f" % [film.shown, film._time]] = snappedf(is_, 0.01)

## A boss that is whole but tiny is no good either: how much of the free height it would fill, standing.
var _bigness := {}
func _how_big(film: Cinema, screen: String, now: Array, parts: Array, free: Rect2, size: Vector2) -> void:
	var foot: Vector3 = parts[-1][3].get_center() * Vector3(1, 0, 1)
	var eye := FilmFrame.eye_of(now)
	var tall: float = film._shots[film.shown].keep._height()
	var share := tall / ((eye.origin - foot - Vector3.UP * tall * 0.5).dot(eye.basis.z) * 2.0 * tan(deg_to_rad(now[2]) / 2.0)) * size.y / free.size.y
	var key := "%d %s" % [film.shown, screen]
	if not _bigness.has(key): _bigness[key] = [9.0, 0.0, 0]
	_bigness[key][0] = minf(_bigness[key][0], share)
	_bigness[key][1] += share
	_bigness[key][2] += 1
	if "--why" in OS.get_cmdline_user_args() and screen == "16:9" and _bigness[key][2] % 12 == 3:
		var slope := FilmFrame.slopes(free, size, now[2], 0.0)
		var ends := parts.map(func(one): return [one, FilmBody.edges_of([one], eye, slope[0], slope[1], film.view[1])])
		var names := []
		for side in 4:
			var most: Array = ends.reduce(func(a, b): return a if (a[1][side / 2][side % 2] > b[1][side / 2][side % 2]) == (side > 1) else b)
			names.append("%s %.1f" % [most[0][5] if most[0].size() > 5 else "ROOM", most[1][side / 2][side % 2]])
		print("   size %s@%.2f %.2f tall %.1f far %.1f lens %.0f  left/low/right/high: %s  boxes %s" % [film.shown, film._time, share, tall, (eye.origin - foot).length(), now[2], names, parts.filter(func(one): return one[3].size.length() > 6.0 or one[3].end.y > tall * 1.1).map(func(one): return [one[5] if one.size() > 5 else "", one[3].size.snappedf(0.1), snappedf(one[3].position.y, 0.1)])])

## How far something sticks out, as a share of the screen's height.
func _out(view: Array, middle: Vector3, parts: Array, free: Rect2, size: Vector2) -> float:
	var eye := FilmFrame.eye_of(view)
	var slope := FilmFrame.slopes(free, size, view[2], 0.0)
	var edge := FilmBody.edges_of(parts, eye, slope[0], slope[1], middle)
	var over := Vector2(maxf(-edge[0].x, edge[1].x), maxf(-edge[0].y, edge[1].y))
	var far: float = (eye.origin - view[1]).length()
	return maxf(maxf(over.x, over.y), 0.0) / (2.0 * far * tan(deg_to_rad(view[2]) / 2.0))

func _save(called: String) -> void:
	sums.films += 1
	for key: String in _bigness:
		if key.ends_with("16:9") or key.ends_with("20:9"):
			print("      %s shot %s: the boss fills %.0f%% of the height (least %.0f%%)" % [called, key, 100 * _bigness[key][1] / _bigness[key][2], 100 * _bigness[key][0]])
	_bigness.clear()
	var bad := false
	var was := false
	for screen: String in _seen:
		var s: Dictionary = _seen[screen]
		bad = bad or s.out > 0
		was = was or s.was > 0
		if tells or s.out > 0:
			print("      %-12s %-10s frames %3d coming %2d close %2d | before %3d%% by %.2f | now %3d%% by %.2f | moves %.1f m/s at %s %s" % [called, screen, s.frames, s.coming, s.close, 100 * s.was / maxi(s.frames, 1), s.was_far, ceili(100.0 * s.out / maxi(s.frames, 1)), s.far, s.jump, s.jumps, s.when if s.out else ""])
	sums.cut += int(was)
	sums.now += int(bad)
	ok(not bad, "%s keeps its boss in the picture" % called)
