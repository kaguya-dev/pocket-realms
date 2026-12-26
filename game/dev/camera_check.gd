extends "res://dev/films_peek.gd"
## Development only: the three cameras of boss fights ("cam_boss") against each other, on a PC and on a phone. Per
## camera: how often the boss's face is hidden, how big your own toy is compared with "near" (the camera of 0.6.1), and
## how much of what stands within 8 m of you can be seen.
##   LIMIT=170 tools/run --headless --fixed-fps 30 res://dev/camera_check.tscn -- --autopilot= --port=N --world=forest [--boss=b_chef] [--party=6]

const SCREENS := {"pc": Vector2i(1280, 720), "phone": Vector2i(1600, 720)}
const MODES := ["near", "auto", "wide"]

var _sums := {}               ## "mode screen" -> what was counted
var _failures := 0

func _ready() -> void:
	Settings._data.scenes = "short"
	await super()

func _roll(world: Node, _at: Array) -> void:
	for i in 10:
		_line_up(world)
		await get_tree().process_frame

func _save(_called: String) -> void: pass

func _fight(world: Node, foe: Enemy) -> void:
	var me: Player = world.local_player()
	var cam: GameCamera = world.camera
	var face := FilmBody.new([foe], true)
	var was := get_window().size
	for screen: String in SCREENS:
		get_window().size = SCREENS[screen]
		for mode: String in MODES:
			Settings._data.cam_boss = mode
			cam._read_settings()
			var s := {"n": 0, "hidden": 0, "far": 0.0, "far_most": 0.0, "lost": 0, "seen": 0, "ring": 0, "friends": 0, "all_friends": 0}
			_sums["%s %s %s" % [foe.kind, screen, mode]] = s
			for i in 8:
				var way := Vector3(0, 0, 5.5 if i % 2 else 9.5).rotated(Vector3.UP, TAU * i / 8.0)
				for frame in 45:
					foe.global_position = (foe.home + way * -0.4) * Vector3(1, 0, 1)
					me.global_position = foe.global_position + way + Vector3.UP * 0.1
					for id in world.sheets:      # friends all round it
						if id != 1:
							_put(world, id, foe.global_position + Vector3(0, 0.1, 5.0).rotated(Vector3.UP, TAU * id / 6.0))
					await get_tree().process_frame
					if frame >= 30 and foe.visual.is_visible_in_tree() and absf(foe.visual.position.y) < 2.0:
						_count(s, world, cam, me, face)
	Settings._data.cam_boss = "auto"
	cam._read_settings()
	get_window().size = was
	for screen: String in SCREENS:
		var near: Dictionary = _sums["%s %s near" % [foe.kind, screen]]
		for mode: String in MODES:
			var s: Dictionary = _sums["%s %s %s" % [foe.kind, screen, mode]]
			var size: float = near.far / maxi(near.n, 1) / (s.far / maxi(s.n, 1))
			print("CAMERA %-12s %-5s %-4s party %d | face hidden %3.0f%% | own toy %3.0f%% (lost %d) | within 8 m seen %3.0f%% | friends seen %3.0f%%" % [foe.kind, screen, mode, party, 100.0 * s.hidden / maxi(s.n, 1), 100 * size, s.lost, 100.0 * s.seen / maxi(s.ring, 1), 100.0 * s.friends / maxi(s.all_friends, 1)])
			if mode == "auto" and (size < 0.89 or s.lost > 0 or s.hidden > near.hidden):
				_failures += 1
				print("FAIL  ", foe.kind, " ", screen)

func _count(s: Dictionary, world: Node, cam: GameCamera, me: Player, face: FilmBody) -> void:
	var size := get_viewport().get_visible_rect().size
	var sees := func(at: Vector3, room: Rect2) -> bool: return not cam.is_position_behind(at) and room.has_point(cam.unproject_position(at) / size)
	s.n += 1
	s.far += (cam.global_position - me.global_position).dot(cam.global_basis.z)
	s.lost += int(not sees.call(me.global_position + Vector3.UP * 0.8, Rect2(0.02, 0.1, 0.96, 0.82)))
	for ring: float in [4.0, 6.0, 8.0]:
		for i in 16:
			s.ring += 1
			s.seen += int(sees.call(me.global_position + Vector3(ring, 0.8, 0).rotated(Vector3.UP, TAU * i / 16.0), Rect2(0, 0, 1, 1)))
	for id in world.sheets:
		if id != 1:
			s.all_friends += 1
			s.friends += int(sees.call(world.sheets[id].pos + Vector3.UP * 0.8, Rect2(0, 0, 1, 1)))
	var eye := cam.global_transform
	var slope := FilmFrame.slopes(Rect2(0, size.y * 0.13, size.x, size.y * 0.87), size, cam.fov, 0.0)
	var parts := face.now()
	if parts:
		var edge := FilmBody.edges_of(parts, eye, slope[0], slope[1], cam._focus)
		var over := maxf(maxf(-edge[0].x, edge[1].x), maxf(-edge[0].y, edge[1].y))
		s.hidden += int(over / (2.0 * (eye.origin - cam._focus).length() * tan(deg_to_rad(cam.fov) / 2.0)) > 0.02)

func _after(_world: Node) -> void:
	print("CAMERA CHECK %s failures=%d" % ["FAIL" if _failures else "PASS", _failures])
