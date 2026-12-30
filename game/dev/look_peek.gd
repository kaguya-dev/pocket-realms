extends Node
## Development only: photographs sheets of toys, to judge clothes and faces by eye.
##   tools/peek res://dev/look_peek.tscn -- --autopilot=none --port=25700 --dir=/abs/dir
##     --sheet=hair,faces,hats,accessories,bodies,colors,armor,charms,weapons,random,back,run,boots, or a world
##     --view=close|game   --yaw=20   --seed=1   --pick=text (only labels containing it)

const SIZE := Vector2i(1760, 1080)
const POSES := {"idle": ["Idle", 0.4], "run": ["Running_A", 0.12], "run2": ["Running_A", 0.44], "chop": ["1H_Melee_Attack_Chop", 0.45], "spin": ["2H_Melee_Attack_Spin", 0.5],
	"dodge": ["Dodge_Forward", 0.2], "lie": ["Lie_Idle", 0.3], "cheer": ["Cheer", 0.6], "cast": ["Spellcast_Raise", 0.6], "jump": ["Jump_Idle", 0.2], "walk": ["Walking_A", 0.1], "walk2": ["Walking_A", 0.5], "sit": ["Sit_Floor_Idle", 0.3]}

var _args := {"sheet": "random", "dir": "/tmp", "view": "close", "yaw": "20", "seed": "1", "pick": "", "drag": "0"}
var _view := SubViewport.new()

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	seed(int(_args.seed))
	_view.size = SIZE
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var light := Realm.new()
	_view.add_child(light)
	light.add_atmosphere(false)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(200, 200)
	ground.material_override = Toy.solid(Color("8cc063"))
	_view.add_child(ground)
	for sheet: String in _args.sheet.split(","):
		await _shoot(sheet)
	get_tree().quit()

func toy(changes := {}, equip := {}) -> Dictionary:
	var look := Loadout.default_look()
	look.merge(changes, true)
	return {"look": look, "equip": equip, "class": "guard"}

func item(id: String, rarity := 0) -> Dictionary:
	return {"id": id, "rarity": rarity, "level": 1, "affixes": [], "uid": ""}

func _ids(part: String) -> Array:
	return GameData.looks().parts[part].map(func(p): return p[0])

## [label, loadout, pose, yaw]
func _rows(sheet: String) -> Array:
	var out := []
	var yaw := float(_args.yaw)
	match sheet:
		"hair":
			for id in _ids("hair"):
				for turn in [yaw, yaw + 160]:
					out.append([id, toy({"hair": id, "hair_color": "ginger"}), "idle", turn])
		"faces":
			for id in _ids("eyes"):
				for mood in _ids("mood"):
					out.append(["%s %s" % [id, mood], toy({"eyes": id, "mood": mood, "beard": _ids("beard")[out.size() % 6], "skin": ["peach", "honey", "cocoa", "mint"][out.size() % 4], "hair_color": ["brown", "ink", "blond", "silver"][out.size() % 4]}), "idle", yaw])
		"hats":
			for id in _ids("hat"):
				for hair in ["long", "curly", "pigtails"]:
					out.append(["%s %s" % [id, hair], toy({"hat": id, "hair": hair, "hair_color": "auburn"}), "idle", yaw if hair != "curly" else yaw + 150])
		"horns":
			for id in _ids("horns").slice(1):
				for hat in _ids("hat"):
					out.append(["%s %s" % [id, hat], toy({"horns": id, "hat": hat}), "idle", yaw])
		"accessories":
			for part in ["face", "neck", "horns", "back"]:
				for id in _ids(part).slice(1):
					out.append([id, toy({part: id, "top": "rogue", "legs": "rogue", "hair": "bob" if part == "face" else "short"}), "idle", yaw + (150 if part == "back" else 0)])
		"back":
			for id in _ids("back"):
				for more in [{}, {"cape": "knight"}, {"equip": "ribbon_cloak"}, {"equip": "acorn_plate", "cape": "mage"}, {"equip": "patchwork_robe", "cape": "rogue", "hair": "long"}]:
					var equip := {"armor": item(more.equip, 2)} if more.has("equip") else {}
					out.append(["%s %s" % [id, " ".join(more.values())], toy({"back": id, "cape": more.get("cape", "none"), "hair": more.get("hair", "short"), "key": _ids("key")[out.size() % 5]}, equip), "idle", yaw + 160])
		"bodies":
			for shape in _ids("shape"):
				for height in _ids("height"):
					for head in _ids("head_size"):
						out.append(["%s %s %s" % [shape, height, head], toy({"shape": shape, "height": height, "head_size": head, "top": "barbarian", "cape": "knight"}, {"weapon": item("tin_sword")}), ["idle", "run", "chop"][out.size() % 3], yaw])
		"colors":
			for color in GameData.looks().colors.cloth:
				out.append([color[0], toy({"top": ["knight", "barbarian", "mage", "rogue"][out.size() % 4], "legs": ["rogue", "knight", "barbarian", "mage"][out.size() % 4], "hat": ["knight", "mage", "beanie", "top_hat"][out.size() % 4], "cape": "knight",
					"top_color": color[0], "legs_color": "navy" if out.size() % 2 else color[0], "boots_color": color[0], "hat_color": color[0], "cape_color": color[0]}), "idle", yaw])
		"armor":
			for id: String in GameData.items():
				if GameData.items()[id].slot == "armor":
					for rarity in 4:
						for turn in [yaw, yaw + 165]:
							out.append(["%s %d" % [id, rarity], toy({"hair": "short", "legs": "rogue"}, {"armor": item(id, rarity)}), "idle", turn])
		"run":
			for id: String in ["", "felt_vest", "button_mail", "acorn_plate", "ribbon_cloak", "patchwork_robe"]:
				for pose in ["run", "run2", "run", "chop", "spin", "dodge", "lie", "jump"]:
					out.append(["%s %s" % [id, pose], toy({"legs": "mage", "cape": "knight" if id == "" else "none"}, {"armor": item(id, 2) if id else {}, "weapon": item("tin_sword", 1)}), pose, yaw if out.size() % 8 != 2 else yaw + 160])
		"forest", "haunted", "future", "frozen", "desert", "table", "library", "circus":       # what a world sells: front, side and back on three bodies
			for part in GameData.looks().parts:
				for choice: Array in GameData.looks().parts[part]:
					if choice.size() > 2 and choice[2].get("world", "") == sheet:
						for i in 6:
							var body: Dictionary = [{"hair": "short"}, {"hair": "long", "shape": "slim", "height": "tall", "top": "rogue"}, {"hair": "curly", "shape": "chunky", "height": "short", "top": "barbarian"}][i / 2]
							var equip := {} if i < 4 else {"armor": item("acorn_plate", 1)}
							out.append(["%s %d" % [choice[0], i], toy(body.merged({part: choice[0]}, true), equip), "idle", [15.0, 100.0, 195.0, -35.0, 150.0, 25.0][i]])
		"boots":
			for legs in _ids("legs"):
				for shape in ["slim", "chunky"]:
					for pose in ["idle", "walk", "walk2", "run", "run2", "dodge", "sit"]:
						out.append(["%s %s" % [legs, pose], toy({"legs": legs, "shape": shape, "legs_color": "ocean", "boots_color": "red", "top": ["knight", "mage"][out.size() % 2]}, {"armor": item("felt_vest", 1)} if shape == "slim" else {}), pose, yaw])
		"gear_hats":
			for id: String in GameData.items():
				if GameData.items()[id].slot == "hat":
					for rarity in [0, 1, 2, 3]:
						out.append(["%s %d" % [id, rarity], toy({"hair": "short", "top": "rogue"}, {"hat": item(id, rarity)}), "idle", 20])
		"charms":
			for id: String in GameData.items():
				if GameData.items()[id].slot == "charm":
					for rarity in 4:
						out.append(["%s %d" % [id, rarity], toy({"top": "rogue"}, {"charm": item(id, rarity), "armor": item(["", "felt_vest", "acorn_plate", "patchwork_robe"][rarity], 0) if rarity else {}}), "idle", yaw + 40])
		"weapons":
			for id: String in GameData.items():
				if GameData.items()[id].slot == "weapon":
					for rarity in 4:
						out.append(["%s %d" % [id, rarity], toy({"top": "mage"}, {"weapon": item(id, rarity)}), "idle", yaw - 50])
		_:
			for i in 24:
				out.append([str(i), _random(), "idle", yaw + (0 if i % 3 else 150)])
	return out.filter(func(row): return _args.pick == "" or _args.pick in row[0])

func _random() -> Dictionary:
	var look := {}
	var looks: Dictionary = GameData.looks()
	for part in looks.parts:
		look[part] = looks.parts[part].pick_random()[0]
	for slot in looks.color_slots:
		look[slot] = looks.colors[looks.color_slots[slot]].pick_random()[0]
	var equip := {}
	for id: String in GameData.items():
		var slot: String = GameData.items()[id].slot
		if randf() < 0.3 or (slot == "weapon" and not equip.has(slot)):
			equip[slot] = item(id, randi() % 4)
	return toy(look, equip)

func _shoot(sheet: String) -> void:
	var rows := _rows(sheet)
	var game: bool = _args.view == "game"
	var wide := 2.3
	var tall := 3.0 if not game else 3.4
	var cols := 1
	var best := INF
	for n in range(1, rows.size() + 1):         # the grid that shows them largest
		var needs := maxf(ceilf(float(rows.size()) / n) * tall, n * wide * SIZE.y / SIZE.x)
		if needs < best - 0.01:
			best = needs
			cols = n
	var count := ceili(float(rows.size()) / cols)
	var root := Node3D.new()
	_view.add_child(root)
	var cam := Camera3D.new()
	root.add_child(cam)
	var start := Time.get_ticks_usec()
	for i in rows.size():
		var row: Array = rows[i]
		var visual := CharacterVisual.new()
		root.add_child(visual)
		visual.setup_hero(row[1])
		var col := (i % cols - (cols - 1) / 2.0) * wide
		if game:
			visual.position = Vector3(col, 0, 0).rotated(Vector3.UP, GameCamera.YAW) + Vector3(0, 0, (i / cols - (count - 1) / 2.0) * tall * 1.2).rotated(Vector3.UP, GameCamera.YAW)
			visual.rotation.y = GameCamera.YAW + deg_to_rad(row[3])
		else:
			visual.position = Vector3(col, (count - 1 - i / cols) * tall, 0)
			visual.rotation.y = deg_to_rad(row[3])
			var floor_ := MeshInstance3D.new()
			floor_.mesh = CylinderMesh.new()
			floor_.mesh.top_radius = 1.0
			floor_.mesh.bottom_radius = 1.0
			floor_.mesh.height = 0.1
			floor_.material_override = Toy.solid(Color("e8b06c"))
			floor_.position = visual.position - Vector3(0, 0.05, 0)
			root.add_child(floor_)
		visual.anim.play(POSES[row[2]][0])
		visual.anim.seek(POSES[row[2]][1], true)
		visual.anim.pause()
		var label := Label3D.new()
		label.text = row[0]
		label.font_size = 40
		label.outline_size = 12
		label.pixel_size = 0.005
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = visual.position + (Vector3(0, -0.22, 0.6) if not game else Vector3(0, -0.1, 0) + Vector3(0, 0, 1.0).rotated(Vector3.UP, GameCamera.YAW))
		root.add_child(label)
	print("%s: %d toys, %.1f ms each" % [sheet, rows.size(), (Time.get_ticks_usec() - start) / 1000.0 / rows.size()])
	if game:
		cam.fov = GameCamera.FOV
		cam.rotation = Vector3(GameCamera.PITCH, GameCamera.YAW, 0)
		cam.position = Vector3.UP * 1.1 + cam.basis.z * GameCamera.DISTANCE
	else:
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = best
		cam.position = Vector3(0, count * tall / 2.0 - 0.3, 30)
		cam.rotation.x = 0.0
	cam.make_current()
	await get_tree().create_timer(0.35).timeout
	if _args.drag != "0":           # as if everybody ran away from the camera's right
		for visual: Node in root.find_children("*", "CharacterVisual", true, false):
			visual.set_process(false)
			for paint in visual._cloth:
				var drag: Vector3 = -visual.global_basis.z * float(_args.drag)
				paint.set_shader_parameter("drag", drag)
				paint.next_pass.set_shader_parameter("drag", drag)
		await get_tree().create_timer(0.1).timeout
	await RenderingServer.frame_post_draw
	_view.get_texture().get_image().save_png("%s/look_%s%s.png" % [_args.dir, sheet, "_game" if game else ""])
	print("draw calls: %d" % _view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	root.queue_free()
	await get_tree().process_frame
