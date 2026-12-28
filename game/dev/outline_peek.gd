extends Node
## Development only: your toy behind every world's boss, a tree and a landmark; what hurts behind a boss; and what the lines cost.
##   LIMIT=110 tools/peek res://dev/outline_peek.tscn -- --autopilot=none --port=N --dir=/abs/dir --world=forest [--what=behind,six,danger,walk,plain,cost]
## behind: three pictures a world. six: a whole party behind the boss. danger: marks, bolts and a downed friend behind it.
## walk: steps from the open to behind the boss. cost: frame time and draw calls, with the setting off and on.
const LOOKS := [["guard", "knight", "knight"], ["archer", "rogue", "none"], ["engineer", "mage", "top_hat"], ["tinker", "mage", "mage"], ["brawler", "barbarian", "none"], ["puppet", "rogue", "none"]]
var dir := ""
var what := ["behind"]
var w: Node
var name_ := "forest"
var boss: Enemy

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
		if arg.begins_with("--what="): what = Array(arg.get_slice("=", 1).split(","))
		if arg.begins_with("--world="): name_ = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	Net.host()
	Net.players[1].loadout = loadout(0)
	await wait(0.3)
	if what != ["behind"]:
		for i in 5:
			Net.players[i + 2] = {"name": "Friend%d" % (i + 2), "slot": i + 1, "ready": true, "loadout": loadout(i + 1)}
	seed(4)
	Net.start_mission(0, name_)
	while Net.world == null: await get_tree().process_frame
	w = Net.world
	w.mission._running = false
	await wait(5.5)      # the name of the world is gone
	for sheet in w.sheets.values(): sheet.safe_until = 1e12
	w.camera._sways = false
	w.hud.visible = false
	Pointer.visible = false
	w.local_player().controls_enabled = false
	for one: String in what: await call("_" + one)
	print("DONE")
	get_tree().quit()

func loadout(i: int) -> Dictionary:
	var out: Dictionary = Net.players[1].loadout.duplicate(true)
	out["class"] = LOOKS[i][0]
	out.ult = LOOKS[i][0]
	out.look = Loadout.default_look().merged({"top": LOOKS[i][1], "hat": LOOKS[i][2]}, true)
	out.equip.weapon.id = GameData.classes()[LOOKS[i][0]].weapons[0]
	return Loadout.clean(out)

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func shot(file: String, whole := false) -> void:
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	if not whole:
		var at: Vector2 = w.camera.unproject_position(w.local_player().global_position + Vector3.UP * 1.2)
		var size := Vector2i(picture.get_height() * 0.8, picture.get_height() * 0.6)
		picture = picture.get_region(Rect2i((Vector2i(at) - size / 2).clamp(Vector2i.ZERO, picture.get_size() - size), size))
	picture.save_png("%s/%s_%s.png" % [dir, name_, file])

static func away() -> Vector3: return -LevelPlan.toward(GameCamera.YAW)
static func side() -> Vector3: return Vector3.RIGHT.rotated(Vector3.UP, GameCamera.YAW)

func put(id: int, pos: Vector3, yaw := GameCamera.YAW) -> void:
	var one: Player = w.players[id]
	w.sheets[id].pos = pos
	w.sheets[id].yaw = yaw
	one.global_position = pos
	one.velocity = Vector3.ZERO
	if not one.is_local:
		one._interp = Interp.new()
		for i in 4: one._interp.push(pos, yaw)
	one.visual.rotation.y = yaw
	if one.is_local:
		w.camera._still = 0.0
		w.camera.snap()

func _summon() -> void:
	if boss: return
	var home: Vector3 = w.realm.plan.boss_spot
	put(1, home + Vector3(2, 0.1, 6))
	boss = w.spawn_enemy(w.realm.plan.world.boss, home + Vector3.UP * 0.1)
	await wait(4.5)
	boss.set_physics_process(false)

func _behind() -> void:
	var tree := _tree()
	if tree != Vector3.INF:
		put(1, tree + away() * 1.3 + side() * 0.25, GameCamera.YAW + 0.5)
		await wait(0.7)
		await shot("tree")
	for island in w.realm.islands:
		if island.landmark != "":
			put(1, island.center + island.mark + away() * (float(w.realm.plan.world.landmarks[island.landmark].size) + 0.4) + Vector3.UP * 0.1, GameCamera.YAW + 0.5)
			await wait(0.7)
			await shot("house")
			break
	await _summon()
	put(1, boss.global_position + away() * 2.6 + side() * 0.7, GameCamera.YAW + 0.5)
	await wait(1.2)
	await shot("boss")

## The base of something tall and thin, with room behind it.
func _tree() -> Vector3:
	var best := Vector3.INF
	var most := 0.0
	for multi: MultiMeshInstance3D in w.realm.find_children("*", "MultiMeshInstance3D", true, false):
		var box := multi.multimesh.mesh.get_aabb() if multi.multimesh.mesh else AABB()
		for i in multi.multimesh.instance_count if multi.multimesh.transform_format == MultiMesh.TRANSFORM_3D else 0:
			var at := multi.global_transform * multi.multimesh.get_instance_transform(i)
			var tall := box.end.y * at.basis.get_scale().y
			var wide := maxf(box.size.x, box.size.z) * at.basis.get_scale().x
			if tall < 2.0 or tall > 7.0 or wide < 1.0 or wide > 4.5: continue
			for island in w.realm.islands:
				var flat: Vector3 = (at.origin + away() * 1.3 - island.center) * Vector3(1, 0, 1)
				if flat.length() < island.radius * 0.93 and absf(at.origin.y - island.center.y) < 0.6 and minf(tall, 4.0) + wide > most:
					most = minf(tall, 4.0) + wide
					best = at.origin * Vector3(1, 0, 1) + Vector3.UP * (island.center.y + 0.1)
	return best

func _party() -> void:
	await _summon()
	for i in 6:
		put(i + 1, boss.global_position + away() * (2.4 + 1.3 * (i / 3)) + side() * (i % 3 - 1.0) * 1.3 + Vector3.UP * 0.05)
	await wait(1.0)

func _six() -> void:
	await _party()
	await shot("six")

func _danger() -> void:
	await _summon()
	for i in 6: put(i + 1, boss.global_position + away() * (5.0 if i else 3.4) + side() * (i * 2.2 - 6.0 if i else 0.3))
	put(3, boss.global_position + away() * 3.0 - side() * 1.4)
	w.sheets[3].down = true
	w.sheets[3].hp = 0.0
	w.sheets[3].bleed = 0.0
	await wait(0.6)
	w.players[3]._set_state(Player.State.DOWN)
	var at := boss.global_position
	FoeFx.add(w, 0, FoeMark.new("circle", 2.2, 0.0, 3.0), at + away() * 4.0 + side() * 1.5)
	FoeFx.add(w, 0, FoeMark.new("lane", 9.0, 1.6, 3.0), at - side() * 4.5 + away() * 3.0, GameCamera.YAW + PI / 2)
	FoeFx.add(w, 0, FoeWave.new(12.0, 3.0, 0.0), at + away() * 1.0)
	FoeFx.add(w, 0, FoeVolley.new(-1, PackedFloat32Array(range(12).map(func(i): return i * TAU / 12)), 3.0, 4.0, 0.0), at)
	Pickup.launch(w, at + away() * 3.0, "gold", "", 0)
	await wait(1.1)
	await shot("danger", true)
	await wait(0.6)
	await shot("danger2", true)

## With the hard normals of a mesh without an ink line, as handmade toys have them.
func _plain() -> void:
	await _summon()
	put(1, boss.global_position + away() * 2.8 + side() * 0.2)
	await wait(1.0)
	for line: HiddenLine in w.local_player().visual.find_children("*", "HiddenLine", false, false):
		for three in line._paints.values():
			for paint: ShaderMaterial in three: paint.set_shader_parameter("make", 0)
	await shot("plain")

func _walk() -> void:
	await _summon()
	for i in 8:
		put(1, boss.global_position + away() * 2.6 + side() * (4.2 - i * 0.5), GameCamera.YAW - PI / 2)
		await wait(0.25)
		await shot("walk%d" % i)

func _cost() -> void:
	await _party()
	await _measure("behind")
	for i in 6: put(i + 1, boss.global_position - away() * 5.0 + side() * (i - 2.5) * 1.3 + Vector3.UP * 0.05)
	await wait(1.0)
	await _measure("open")

func _measure(where: String) -> void:
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	get_tree().paused = true
	var got := {}
	for turn in 8:
		var on := turn % 2 == 1
		if Settings._data.has("hidden_line"): Settings.set_value("hidden_line", on)
		get_tree().paused = false
		await wait(0.15)
		get_tree().paused = true
		await wait(0.2)
		for i in 60:
			await RenderingServer.frame_post_draw
			got.get_or_add(on, []).append([RenderingServer.viewport_get_measured_render_time_gpu(view), RenderingServer.viewport_get_measured_render_time_cpu(view),
				RenderingServer.viewport_get_render_info(view, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(view, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000.0])
	get_tree().paused = false
	for on in got:
		var middle := range(4).map(func(k):
			var row: Array = got[on].map(func(r): return r[k])
			row.sort()
			return snappedf(row[row.size() / 2], 0.001))
		print("COST %s %s %s line=%s gpu=%s cpu=%s draws=%s ktris=%s" % [RenderingServer.get_current_rendering_method(), name_, where, on, middle[0], middle[1], middle[2], middle[3]])
