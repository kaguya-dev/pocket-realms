extends Node
## Development only: toys of the game alone, without a background, for the covers of films.
##   LIMIT=80 tools/peek res://dev/cover_peek.tscn -- --autopilot=none --port=25790 --dir=/abs/dir

const SIZE := Vector2i(1800, 1800)
## name: [who, animation, moment, turned by, height of the camera, height it looks at, distance, mood]
const SHOTS := {"cheeky": ["hero", "Idle", 0.4, 18.0, 1.35, 1.4, 7.0, "cheeky"], "joy": ["hero", "Cheer", 0.6, 12.0, 1.1, 1.35, 7.0, "joy"], "surprised": ["hero", "Idle", 0.4, -16.0, 1.35, 1.4, 7.0, "surprised"], "worried": ["hero", "Idle", 0.4, -22.0, 1.5, 1.4, 7.0, "worried"],
	"curious": ["hero", "Idle", 1.0, 0.0, 1.2, 1.4, 7.0, "curious"], "hurt": ["hero", "Lie_Idle", 0.3, 100.0, 3.4, 0.35, 7.4, "hurt"], "sit": ["hero", "Sit_Floor_Idle", 0.3, 20.0, 1.6, 1.1, 7.0, "worried"], "key": ["hero", "Idle", 0.4, 150.0, 1.4, 1.4, 7.0, "cheeky"],
	"brute": ["warrior", "Idle_Combat", 0.3, 8.0, 0.5, 1.75, 11.6, ""], "brute_left": ["warrior", "Idle_Combat", 0.5, 35.0, 0.5, 1.75, 11.6, ""], "brute_right": ["warrior", "Idle_Combat", 0.2, -35.0, 0.5, 1.75, 11.6, ""], "brute_hit": ["warrior", "2H_Melee_Attack_Chop", 0.25, 25.0, 0.5, 1.75, 11.6, ""]}

func _ready() -> void:
	var dir := "/tmp"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
	var view := SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var light := Realm.new()
	view.add_child(light)
	light.add_atmosphere(false)
	for env: WorldEnvironment in light.find_children("*", "WorldEnvironment", true, false):
		env.environment.background_mode = Environment.BG_CLEAR_COLOR
		env.environment.fog_enabled = false
		env.environment.glow_enabled = false
	var cam := Camera3D.new()
	cam.fov = 28.0
	view.add_child(cam)
	for shot: String in SHOTS:
		var s: Array = SHOTS[shot]
		var visual: CharacterVisual
		if s[0] == "hero":
			visual = CharacterVisual.new()
			view.add_child(visual)
			var look := Loadout.default_look()
			visual.setup_hero({"look": look, "class": "guard", "equip": {"hat": _item("star_hat"), "armor": _item("felt_vest"), "weapon": _item("tin_sword")}})
		else: visual = FoeModel.make(s[0], view)
		visual.rotation.y = deg_to_rad(s[3])
		cam.position = Vector3(0, s[4], s[6])
		cam.look_at(Vector3(0, s[5], 0))
		await _frames(4)
		if visual.anim.has_animation(s[1]): visual.pose(s[1], s[2])
		if s[7] != "": visual.feel(s[7], 60.0)
		await _frames(40)
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [dir, shot])
		print("saved ", shot)
		visual.queue_free()
		await _frames(2)
	get_tree().quit()

func _item(id: String) -> Dictionary: return {"id": id, "rarity": 1, "level": 1, "affixes": [], "uid": "c" + id}

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame
