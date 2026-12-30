extends Node
## Development only: big close-ups of a small cast of toys, one picture per cell, to find flaws.
##   tools/peek res://dev/look_zoom.tscn -- --autopilot=none --port=37100 --out=/abs/file.png
##     --part=face|hands|torso|feet|back|whole   --cast=plain,hats   --yaw=0,35,90,180   --pose=idle
##     --emotes=all --at=0.4,1.3,2.6 (seconds)
##     --mood=happy   --cell=440   --cols=4   --mixed=1 (random toys, with --seed=)

const POSES := {"idle": ["Idle", 0.4], "walk": ["Walking_A", 0.3], "run": ["Running_A", 0.12], "run2": ["Running_A", 0.44], "chop": ["1H_Melee_Attack_Chop", 0.45],
	"spin": ["2H_Melee_Attack_Spin", 0.5], "dodge": ["Dodge_Forward", 0.2], "cheer": ["Cheer", 0.6], "cast": ["Spellcast_Raise", 0.6], "lie": ["Lie_Idle", 0.3]}
## part -> [middle height, height shown, sideways]
const PARTS := {"face": [1.66, 1.25, 0.0], "head": [1.8, 1.9, 0.0], "hands": [0.78, 0.8, 0.45], "torso": [0.95, 1.0, 0.0], "feet": [0.25, 0.7, 0.0], "back": [1.05, 1.3, 0.0], "whole": [1.3, 2.9, 0.0]}
const CASTS := {
	"plain": [{"hair": "short"}, {"hair": "long", "eyes": "round", "mood": "happy", "top": "rogue"}, {"hair": "none", "eyes": "sparkle", "beard": "full", "top": "barbarian"}, {"hair": "bob", "eyes": "sleepy", "mood": "cheeky", "top": "mage"},
		{"hair": "swept", "eyes": "sharp", "mood": "grumpy", "beard": "goatee"}, {"hair": "curly", "eyes": "button", "mood": "surprised", "top": "rogue", "skin": "cocoa"}],
	"hats": [{"hat": "knight", "hair": "long"}, {"hat": "barbarian", "hair": "curly", "top": "barbarian"}, {"hat": "mage", "hair": "long", "top": "mage"}, {"hat": "top_hat", "hair": "bob"}, {"hat": "beanie", "hair": "pigtails", "neck": "scarf"},
		{"hat": "crown", "hair": "spiky"}, {"hat": "cap", "hair": "swept"}, {"hat": "straw", "hair": "ponytail"}, {"hat": "chef", "hair": "bun"}],
	"backs": [{"back": "quiver", "hair": "long"}, {"back": "quiver", "hair": "curly", "cape": "knight"}, {"back": "backpack", "hair": "long", "cape": "rogue"}, {"back": "wings", "hair": "ponytail"}, {"back": "balloon", "hair": "swept", "cape": "mage"},
		{"cape": "barbarian", "hair": "bob"}, {"cape": "knight", "hair": "long"}, {"hair": "pigtails", "back": "quiver"}],
	"bodies": [{"shape": "chunky", "height": "short", "top": "knight", "cape": "knight"}, {"shape": "slim", "height": "tall", "top": "rogue", "legs": "rogue"}, {"shape": "chunky", "head_size": "big", "top": "mage", "legs": "mage", "neck": "bell"}, {"shape": "slim", "head_size": "small", "top": "barbarian", "legs": "barbarian", "neck": "ruff"}],
	"gear": [["felt_vest", "tin_sword"], ["button_mail", "letter_openers"], ["acorn_plate", "toy_hatchet"], ["ribbon_cloak", "spark_wand"], ["patchwork_robe", "crayon_staff"], ["", "ruler_greatsword"]],
	"new_hats": [{"hat": "mushroom", "hair": "long"}, {"hat": "pumpkin", "hair": "pigtails"}, {"hat": "dish", "hair": "bob"}, {"hat": "igloo", "hair": "curly"}, {"hat": "sandcastle", "hair": "ponytail", "horns": "cactus"}],
	"new_heads": [{"face": "bat_glasses", "horns": "candles"}, {"face": "visor", "hair": "swept"}, {"face": "snorkel", "hair": "ponytail"}, {"horns": "sprout", "hair": "none"}, {"horns": "earmuffs", "hair": "bob"}, {"horns": "cactus", "hair": "curly"}],
	"new_bodies": [{"neck": "leaves"}, {"neck": "headphones", "top": "rogue"}, {"neck": "float", "top": "mage"}, {"cape": "bat", "hair": "bob"}, {"cape": "frost", "hair": "swept"}],
	"new_backs": [{"back": "snail", "hair": "bob"}, {"back": "ghost"}, {"back": "jetpack", "cape": "knight"}, {"back": "music_box", "hair": "long"}, {"back": "spade", "top": "rogue"}],
	"closet_heads": [{"horns": "cat", "hair": "bob"}, {"horns": "party", "hair": "curly"}, {"hair": "puffs", "neck": "medal"}, {"horns": "halo", "hair": "spiky"}, {"horns": "crab", "hat": "straw"}, {"face": "carrot", "hat": "penguin"}, {"hat": "acorn", "hair": "puffs"}, {"hat": "cauldron", "hair": "long"}],
	"closet_backs": [{"back": "ladybug", "key": "moon"}, {"back": "battery", "cape": "knight", "key": "ghost"}, {"back": "surfboard", "hair": "long"}],
	"library": [{"hat": "book", "hair": "long"}, {"hat": "book", "hair": "curly", "shape": "chunky"}, {"face": "reading", "horns": "lamp", "hair": "bob"}, {"face": "reading", "horns": "lamp", "hat": "top_hat", "beard": "full"}, {"face": "reading", "eyes": "round", "hair": "none", "head_size": "big"},
		{"cape": "pages", "hair": "short"}, {"cape": "pages", "hair": "long", "back": "inkwell"}, {"back": "inkwell", "hair": "pigtails", "shape": "slim", "height": "tall"}],
	"glasses": [{"face": "square_glasses", "hair": "long", "hair_color": "purple"}, {"face": "round_glasses", "hair": "curly"}, {"face": "bat_glasses", "hair": "bob"}, {"face": "reading", "hair": "swept"}, {"face": "snorkel", "hair": "long"},
		{"face": "visor", "hair": "bob"}, {"face": "monocle", "hair": "long"}, {"face": "mask", "hair": "pigtails"}, {"face": "eye_patch", "hair": "bob"}, {"face": "carrot", "hair": "long"}, {"face": "square_glasses", "beard": "full", "head_size": "big"}, {"face": "round_glasses", "skin": "cocoa", "eyes": "sleepy"}],
	"new_keys": [{"key": "acorn"}, {"key": "bolt"}, {"key": "snowflake"}],
	"eyes": [{"eyes": "dots"}, {"eyes": "round"}, {"eyes": "sleepy"}, {"eyes": "sharp"}, {"eyes": "sparkle"}, {"eyes": "button"}],
	"face": [{"face": "round_glasses", "eyes": "round"}, {"face": "square_glasses"}, {"face": "monocle", "eyes": "sparkle"}, {"face": "eye_patch"}, {"face": "mask", "eyes": "sharp"}, {"beard": "long", "neck": "scarf"}, {"beard": "moustache"}, {"beard": "stubble"}]}

var _args := {"faces": "", "pitch": "8", "part": "face", "cast": "plain", "yaw": "0,35", "pose": "idle", "out": "/tmp/zoom.png", "cell": "440", "cols": "4", "mood": "", "mixed": "0", "seed": "1", "drag": "0", "emotes": "", "at": "1.3"}
var _view := SubViewport.new()
var _cam := Camera3D.new()

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	seed(int(_args.seed))
	_view.size = Vector2i.ONE * int(_args.cell)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var light := Realm.new()
	_view.add_child(light)
	light.add_atmosphere(false)
	var lamp := DirectionalLight3D.new()          # the same desk lamp as in the lobby
	lamp.rotation_degrees = Vector3(-8, 14, 0)
	lamp.light_color = Color("fff0d8")
	lamp.light_energy = 0.3
	_view.add_child(lamp)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(60, 60)
	ground.material_override = Toy.solid(Color("e8b06c"))
	_view.add_child(ground)
	_view.add_child(_cam)
	_cam.fov = 18
	_cam.make_current()
	var cells: Array[Image] = []
	for loadout: Dictionary in _toys():
		cells.append_array(await _shoot(loadout))
	_save(cells)
	get_tree().quit()

func _toys() -> Array:
	var out := []
	for i in int(_args.mixed):
		out.append(_random())
	if out:
		return out
	for cast: String in _args.cast.split(","):
		for row in CASTS[cast]:
			var changes: Dictionary = row if row is Dictionary else {}
			var look: Dictionary = Loadout.default_look().merged({"hair_color": ["ginger", "brown", "blond", "teal"][out.size() % 4]}, true).merged(changes, true)
			var equip := {"weapon": _item("tin_sword", 1)}
			if row is Array:
				equip.weapon = _item(row[1], out.size() % 4)
				if row[0]:
					equip.armor = _item(row[0], out.size() % 4)
			out.append({"look": look, "equip": equip, "class": "guard"})
	return out

func _item(id: String, rarity: int) -> Dictionary:
	return {"id": id, "rarity": rarity, "level": 1, "affixes": [], "uid": ""}

func _random() -> Dictionary:
	var look := Loadout.default_look()
	var looks: Dictionary = GameData.looks()
	for part in looks.parts:
		look[part] = looks.parts[part].pick_random()[0]
	for slot in looks.color_slots:
		look[slot] = looks.colors[looks.color_slots[slot]].pick_random()[0]
	var equip := {}
	for id: String in GameData.items():
		var slot: String = GameData.items()[id].slot
		if randf() < 0.3 or (slot == "weapon" and not equip.has(slot)):
			equip[slot] = _item(id, randi() % 4)
	return {"look": look, "equip": equip, "class": "guard"}

func _shoot(loadout: Dictionary) -> Array[Image]:
	var out: Array[Image] = []
	var visual := CharacterVisual.new()
	_view.add_child(visual)
	visual.setup_hero(loadout)
	if _args.mood and visual.has_method("feel"):
		visual.feel(_args.mood, 99.0)
	if _args.emotes:                  # --emotes=all or dance,cry; --at=0.4,1.3: these moments of each
		for which: String in (Emotes.KINDS.keys() if _args.emotes == "all" else Array(_args.emotes.split(","))):
			visual.loop("Idle")
			visual.show_emote(which)
			var tall_one := LookBody.tall(loadout.look)
			visual.rotation.y = deg_to_rad(float(_args.yaw.get_slice(",", 0)))
			_cam.position = Vector3(0, 1.3 * tall_one + 1.0, 2.9 / 2.0 / tan(deg_to_rad(9.0)))
			_cam.look_at(Vector3(0, 1.3 * tall_one, 0))
			var passed := 0.0
			for at: String in _args.at.split(","):
				await get_tree().create_timer(float(at) - passed).timeout
				passed = float(at)
				await RenderingServer.frame_post_draw
				out.append(_view.get_texture().get_image())
			visual.stop_emote()
			await get_tree().create_timer(0.5).timeout
		visual.queue_free()
		return out
	if _args.faces:                   # --faces=all: every kind of face; --pitch=41 from where the game looks
		var head := 1.50 * LookBody.tall(loadout.look) * lerpf(1.0, LookBody.head_size(loadout.look), 0.35)
		var away := 1.75 / 2.0 / tan(deg_to_rad(9.0))
		visual.life.resting = false
		_cam.position = Vector3(0, head, 0) + Vector3(0, sin(deg_to_rad(float(_args.pitch))), cos(deg_to_rad(float(_args.pitch)))) * away
		_cam.look_at(Vector3(0, head, 0))
		for face: String in (LookLife.FACES.keys() if _args.faces == "all" else Array(_args.faces.split(","))):
			visual.life.keep_face(face)
			visual.life.interest = _cam
			visual.life.interest_left = 99.0
			await get_tree().create_timer(0.35).timeout
			await RenderingServer.frame_post_draw
			out.append(_view.get_texture().get_image())
		visual.queue_free()
		return out
	var pose: Array = POSES[_args.pose]
	visual.anim.play(pose[0])
	visual.anim.seek(pose[1], true)
	visual.anim.pause()
	var part: Array = PARTS[_args.part]
	var tall := LookBody.tall(loadout.look)
	for yaw: String in _args.yaw.split(","):
		visual.rotation.y = deg_to_rad(float(yaw))
		_cam.position = Vector3(part[2], part[0] * tall + part[1] * 0.35, part[1] / 2.0 / tan(deg_to_rad(9.0)))
		_cam.look_at(Vector3(part[2], part[0] * tall, 0))
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		out.append(_view.get_texture().get_image())
	visual.queue_free()
	return out

func _save(cells: Array[Image]) -> void:
	var size := int(_args.cell)
	var cols := mini(int(_args.cols), cells.size())
	var sheet := Image.create(cols * size, ceili(float(cells.size()) / cols) * size, false, cells[0].get_format())
	for i in cells.size():
		sheet.blit_rect(cells[i], Rect2i(0, 0, size, size), Vector2i(i % cols, i / cols) * size)
	sheet.save_png(_args.out)
	print("%d close-ups in %s" % [cells.size(), _args.out])
