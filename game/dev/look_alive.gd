extends Node
## Development only: a strip of pictures of toys living their lives, to judge faces and habits.
##   tools/peek res://dev/look_alive.tscn -- --autopilot=none --port=37100 --out=/abs/file.png --show=faces|habits|run|emotes

var _args := {"show": "faces", "out": "/tmp/alive.png"}
var _view := SubViewport.new()
var _toys: Array[CharacterVisual] = []
var _cells: Array[Image] = []

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	_view.size = Vector2i(1500, 330)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var light := Realm.new()
	_view.add_child(light)
	light.add_atmosphere(false)
	var cam := Camera3D.new()
	_view.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var close: bool = _args.show == "faces"
	cam.size = 1.5 if close else 3.3
	cam.position = Vector3(0, 1.62 if close else 1.3, 20)
	cam.make_current()
	for i in 6:
		var toy := CharacterVisual.new()
		_view.add_child(toy)
		_toys.append(toy)
		toy.position.x = (i - 2.5) * (1.13 if close else 2.4)
		var look := Loadout.default_look().merged({"eyes": LookLife.EYES[i], "hair": ["short", "long", "bob", "ponytail", "pigtails", "swept"][i], "hair_color": ["ginger", "brown", "teal", "blond", "pink", "ink"][i],
			"hat": ["none", "mage", "none", "none", "none", "none"][i] if not close else "none", "horns": ["none", "none", "bunny", "none", "none", "antenna"][i], "cape": "knight" if i % 2 else "none"}, true)
		toy.setup_hero({"look": look, "equip": {}, "class": "guard"})
		toy.loop("Idle")
	await get_tree().create_timer(0.5).timeout
	match _args.show:
		"faces":
			for feeling: String in LookLife.FACES:
				for toy in _toys:
					toy.feel(feeling, 5.0)
					toy.life._next_blink = 9.0
				await _snap(0.5)
		"emotes":       # nine rows, one emote each, seen from above like in a mission
			cam.position = Vector3(0, 1.45, 0) + Vector3(0, 0.62, 0.78) * 20.0
			cam.look_at(Vector3(0, 1.45, 0))
			for id: String in Emotes.ids():
				for i in 6:
					_toys[i].rotation.y = [0.0, 0.5, -0.5, 0.0, 1.0, 2.6][i]
					_toys[i].hold({"id": "tin_sword", "rarity": 1})
					_toys[i].show_emote(id)
				await _snap(1.0)
				await _snap(0.55)
				for toy in _toys:
					toy.stop_emote()
				await get_tree().create_timer(0.4).timeout
		"blink":
			for toy in _toys:
				toy.life._next_blink = 0.0
			for i in 8:
				await _snap(0.0)
		"habits":
			for i in 6:
				_toys[i].life._still = 1.0
				_toys[i].life._next_habit = 99.0
				_toys[i].life.start(LookLife.HABITS.keys()[i])
			for i in 8:
				await _snap(0.32)
		"run":
			for toy in _toys:
				toy.rotation.y = 1.2
				toy.loop("Running_A", 1.15)
				toy.waddle = 1.0
				toy.create_tween().tween_property(toy, "position:x", 3.0, 0.7).as_relative()
			for i in 4:
				await _snap(0.14)
			for toy in _toys:
				toy.loop("Idle")
				toy.waddle = 0.0
			for i in 4:
				await _snap(0.08)
	var sheet := Image.create(_view.size.x, _view.size.y * _cells.size(), false, _cells[0].get_format())
	for i in _cells.size():
		sheet.blit_rect(_cells[i], Rect2i(Vector2i.ZERO, _view.size), Vector2i(0, i * _view.size.y))
	sheet.save_png(_args.out)
	print("%d rows in %s" % [_cells.size(), _args.out])
	get_tree().quit()

func _snap(after: float) -> void:
	if after > 0.0:
		await get_tree().create_timer(after).timeout
	await RenderingServer.frame_post_draw
	_cells.append(_view.get_texture().get_image())
