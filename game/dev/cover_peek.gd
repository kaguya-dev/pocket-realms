extends Node
## Development only: toys posed like a film's poster, without a background, for the covers of films.
##   LIMIT=100 tools/peek res://dev/cover_peek.tscn -- --autopilot=none --port=25790 --dir=/abs/dir [--only=a,b]

const SIZE := Vector2i(1920, 1080)
## toys: [who, place, turned by, size, animation, moment, feeling]   cam: [place, looks at, fov]
var SHOTS := {
	"liar": {"toys": [["hero", Vector3(0, 0, 0), 12.0, 1.0, "Idle", 0.4, "cheeky"]], "cam": [Vector3(0, 1.2, 4.6), Vector3(0, 1.72, 0), 32.0]},
	"joy": {"toys": [["hero", Vector3(0, 0, 0), 0.0, 1.0, "Idle", 0.4, "joy"]], "cam": [Vector3(0, 1.3, 4.9), Vector3(0, 1.72, 0), 32.0]},
	"mean": {"toys": [["hero", Vector3(0, 0, 0), 0.0, 1.0, "Idle", 0.4, "grumpy"]], "cam": [Vector3(0, 1.3, 4.9), Vector3(0, 1.72, 0), 32.0]},
	"scared": {"toys": [["hero", Vector3(0, 0, 0), -14.0, 1.0, "Idle", 0.4, "surprised"]], "cam": [Vector3(0, 1.5, 5.4), Vector3(0, 1.45, 0), 32.0]},
	"giant": {"toys": [["warrior", Vector3(0, 0, 0), 0.0, 1.0, "Idle_Combat", 0.3, ""]], "cam": [Vector3(0, 0.35, 5.6), Vector3(0, 1.95, 0), 44.0]},
	"army": {"toys": [["warrior", Vector3(-4.6, 0, -1.0), 24.0, 1.0, "Idle_Combat", 0.1, ""], ["warrior", Vector3(-2.3, 0, -1.6), 12.0, 1.0, "Idle_Combat", 0.5, ""], ["warrior", Vector3(0, 0, -2.0), 0.0, 1.12, "Idle_Combat", 0.3, ""], ["warrior", Vector3(2.3, 0, -1.6), -12.0, 1.0, "Idle_Combat", 0.7, ""], ["warrior", Vector3(4.6, 0, -1.0), -24.0, 1.0, "Idle_Combat", 0.2, ""],
		["warrior", Vector3(-3.5, 0, -4.2), 14.0, 1.1, "Idle_Combat", 0.6, ""], ["warrior", Vector3(-1.2, 0, -4.6), 4.0, 1.1, "Idle_Combat", 0.4, ""], ["warrior", Vector3(1.2, 0, -4.6), -4.0, 1.1, "Idle_Combat", 0.1, ""], ["warrior", Vector3(3.5, 0, -4.2), -14.0, 1.1, "Idle_Combat", 0.3, ""]], "cam": [Vector3(0, 1.7, 8.2), Vector3(0, 1.75, 0), 40.0]},
	"pile": {"toys": [["warrior", Vector3(-0.9, 0.2, 0.2), 70.0, 1.0, "Lie_Idle", 0.2, ""], ["warrior", Vector3(1.0, 0.2, 0.1), -80.0, 1.0, "Lie_Idle", 0.2, ""], ["warrior", Vector3(0.1, 0.95, -0.1), 95.0, 1.0, "Lie_Idle", 0.2, ""], ["warrior", Vector3(-2.2, 0.1, 0.5), 30.0, 0.95, "Lie_Idle", 0.2, ""], ["warrior", Vector3(2.4, 0.1, 0.5), -40.0, 0.95, "Lie_Idle", 0.2, ""], ["hero", Vector3(0.1, 1.75, 0.1), 6.0, 1.5, "Cheer", 0.6, "joy"]], "cam": [Vector3(0, 1.0, 9.8), Vector3(0, 2.4, 0), 34.0]},
	"fallen": {"toys": [["hero", Vector3(0, 0, 0), 14.0, 1.0, "Sit_Floor_Idle", 0.3, "worried"]], "cam": [Vector3(0, 1.3, 5.6), Vector3(0, 1.1, 0), 32.0]},
}

func _ready() -> void:
	var dir := "/tmp"
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): only = arg.get_slice("=", 1)
	for shot: String in SHOTS:
		if only != "" and not shot in only.split(","): continue
		var s: Dictionary = SHOTS[shot]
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
		var toys: Array = s.toys.duplicate()
		var seen: Array[CharacterVisual] = []
		for t: Array in toys:
			var toy: CharacterVisual
			if t[0] == "hero":
				toy = CharacterVisual.new()
				view.add_child(toy)
				toy.setup_hero({"look": Loadout.default_look(), "class": "guard", "equip": {"hat": _item("star_hat"), "armor": _item("felt_vest"), "weapon": _item("tin_sword")}})
			else: toy = FoeModel.make(t[0], view)
			toy.position = t[1]
			toy.rotation.y = deg_to_rad(t[2])
			toy.scale *= t[3]
			seen.append(toy)
		var cam := Camera3D.new()
		cam.fov = s.cam[2]
		view.add_child(cam)
		cam.look_at_from_position(s.cam[0], s.cam[1])
		await _frames(4)
		for i in toys.size():
			if seen[i].anim.has_animation(toys[i][4]): seen[i].pose(toys[i][4], toys[i][5])
			else: print("no ", toys[i][4])
			if toys[i][6] != "": seen[i].feel(toys[i][6], 60.0)
		await _frames(40)
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [dir, shot])
		view.queue_free()
		await _frames(2)
	get_tree().quit()

func _item(id: String) -> Dictionary: return {"id": id, "rarity": 1, "level": 1, "affixes": [], "uid": "c" + id}

func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame
