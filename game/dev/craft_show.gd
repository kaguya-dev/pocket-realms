extends Node
## Development only: the 0.7.0 look test. New hand-made models beside today's, same pose, spot and camera.
##   tools/peek res://dev/craft_show.tscn -- --autopilot=none --port=N --dir=/abs --shots=hero,foe,scene --side=old,new
const DIR := "res://dev/craft/"
const SOFT := {"felt": [.65, .13, 62.0], "wool": [.8, .10, 80.0], "ground": [.25, .20, 26.0], "grass": [.3, .0, 20.0]}
## roughness, metal, coat, skin, glow, grain, wear
const HARD := {"vinyl": [.42, 0, .25, .22, 0, 0, .1], "glass": [.06, 0, 1, 0, 0, 0, 0], "white": [.3, 0, 0, 0, .9, 0, 0], "hair": [.40, 0, .25, .08, 0, 0, .15], "metal": [.30, .92, 0, 0, 0, 0, .35],
	"leather": [.52, 0, .12, 0, 0, 0, .15], "paint": [.40, 0, .45, 0, 0, 0, .25], "enamel": [.22, .25, .9, 0, 0, 0, .2], "bulb": [.2, 0, .5, 0, 3.2, 0, 0], "lamp": [.4, 0, 0, 0, 1.7, 0, 0], "wood": [.55, 0, .25, 0, 0, .30, .2], "ceramic": [.16, 0, .9, 0, 0, 0, .06]}
var _args := {"dir": "/tmp", "shots": "hero,foe,scene", "side": "old,new", "size": "1000", "yaw": "24", "wire": "0"}
var _view: SubViewport
var _cam: Camera3D
var _mats := {}
var _meshes := {}

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg: _args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	Toy.set_world_bend(false)
	for shot: String in _args.shots.split(","):
		for side: String in _args.side.split(","):
			await _shoot(shot, side == "new")
	get_tree().quit()

func _mat(id: String) -> ShaderMaterial:
	if not _mats.has(id):
		var m := ShaderMaterial.new()
		var row: Array = SOFT.get(id, HARD.get(id, []))
		var names := ["fuzz", "fibre", "scale"] if SOFT.has(id) else ["rough", "metal", "coat", "skin", "glow", "grain", "wear"]
		m.shader = load(DIR + ("soft" if SOFT.has(id) else "hard") + ".gdshader")
		for i in names.size(): m.set_shader_parameter(names[i], float(row[i]))
		_mats[id] = m
	return _mats[id]

func _load(id: String) -> Array:       # [mesh, bone names]
	if _meshes.has(id): return _meshes[id]
	var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + id + ".json"))
	var blob := FileAccess.get_file_as_bytes(DIR + id + ".bin")
	var mesh := ArrayMesh.new()
	for s: Dictionary in head.surfaces:
		var raw: Array = s.spans.map(func(a): return blob.slice(int(a[0]), int(a[0]) + int(a[1])))
		var arrays := []; arrays.resize(Mesh.ARRAY_MAX)
		var flat: PackedFloat32Array = raw[0].to_float32_array()
		arrays[Mesh.ARRAY_VERTEX] = _v3(flat)
		arrays[Mesh.ARRAY_NORMAL] = _v3(raw[1].to_float32_array())
		var c: PackedFloat32Array = raw[2].to_float32_array()
		var colors := PackedColorArray(); colors.resize(c.size() / 4)
		for i in colors.size(): colors[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_CUSTOM0] = flat
		arrays[Mesh.ARRAY_INDEX] = raw[3].to_int32_array()
		if head.bones:
			arrays[Mesh.ARRAY_BONES] = raw[4].to_int32_array()
			arrays[Mesh.ARRAY_WEIGHTS] = raw[5].to_float32_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat(s.mat))
	_meshes[id] = [mesh, head.bones]
	return _meshes[id]

func _v3(f: PackedFloat32Array) -> PackedVector3Array:
	var out := PackedVector3Array(); out.resize(f.size() / 3)
	for i in out.size(): out[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return out

func _prop(id: String, pos: Vector3, yaw := 0.0, size := 1.0) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = _load(id)[0]; n.position = pos; n.rotation.y = yaw; n.scale = Vector3.ONE * size
	_view.add_child(n); return n

## A new model on the bones and animations the game already has.
func _puppet(id: String, rig: String, pose: Array, pos: Vector3, yaw: float, size := 1.0) -> Node3D:
	var root := Node3D.new(); _view.add_child(root)
	var model: Node3D = load(rig).instantiate(); root.add_child(model)
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false): m.visible = false
	var bones: Skeleton3D = model.find_child("Skeleton3D", true, false)
	var body := MeshInstance3D.new(); var got := _load(id)
	body.mesh = got[0]
	var skin := Skin.new()
	for b: String in got[1]: skin.add_named_bind(b, bones.get_bone_global_rest(bones.find_bone(b)).affine_inverse())
	bones.add_child(body); body.skin = skin; body.skeleton = NodePath("..")
	var anim: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	anim.play(pose[0]); anim.seek(pose[1], true); anim.pause()
	root.position = pos; root.rotation.y = yaw; root.scale = Vector3.ONE * size
	return root

func _old_hero(pose: Array, pos: Vector3, yaw: float) -> void:
	var look: Dictionary = Loadout.default_look().merged({"hair_color": "auburn", "hair": "bob"}, true)
	var item := func(id): return {"id": id, "rarity": 1, "level": 1, "affixes": [], "uid": ""}
	var v := CharacterVisual.new(); _view.add_child(v)
	v.setup_hero({"look": look, "equip": {"weapon": item.call("tin_sword")}, "class": "guard"})
	_freeze(v, pose, pos, yaw)

func _old_foe(pose: Array, pos: Vector3, yaw: float) -> void:
	_freeze(FoeModel.make("minion", _view), pose, pos, yaw)

func _freeze(v: CharacterVisual, pose: Array, pos: Vector3, yaw: float) -> void:
	v.position = pos; v.rotation.y = yaw
	v.anim.play(pose[0]); v.anim.seek(pose[1], true); v.anim.pause()

func _new_light(studio := false) -> void:
	var void_ := Color("6b5a58") if studio else Color("9fd0de")
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("6fa8dc"); sky_mat.sky_horizon_color = Color("ffe9cf"); sky_mat.ground_horizon_color = Color("e8c39a"); sky_mat.ground_bottom_color = void_
	sky_mat.sky_curve = .22; sky_mat.sun_angle_max = 22.0
	var env := Environment.new(); env.sky = Sky.new(); env.sky.sky_material = sky_mat
	env.background_mode = Environment.BG_COLOR if studio else Environment.BG_SKY; env.background_color = Color("e9d6bd")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = .62 if studio else .42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.12; env.tonemap_white = 6.0
	env.ssao_enabled = true; env.ssao_radius = .7; env.ssao_intensity = 2.0; env.ssao_light_affect = .15
	env.ssil_enabled = true; env.ssil_intensity = .8
	env.glow_enabled = true; env.glow_intensity = .35; env.glow_bloom = .02
	env.adjustment_enabled = true; env.adjustment_saturation = 1.22 if studio else 1.38; env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new(); we.environment = env; _view.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-46, -38, 0) if not studio else Vector3(-42, 34, 0)
	sun.light_color = Color("ffe2b8") if studio else Color("ffd09a"); sun.light_energy = 1.9 if studio else 2.3; sun.light_specular = .45; sun.light_angular_distance = 1.6; sun.shadow_enabled = true; sun.shadow_blur = 1.2
	sun.directional_shadow_max_distance = 45.0; _view.add_child(sun)
	var back := DirectionalLight3D.new(); back.rotation_degrees = Vector3(-24, 190, 0); back.light_color = Color("ffd0dc"); back.light_energy = .55; _view.add_child(back)

func _shoot(shot: String, new: bool) -> void:
	_view = SubViewport.new(); var s := int(_args.size)
	_view.size = Vector2i(s, s) if shot != "scene" else Vector2i(int(s * 1.5), s)
	_view.own_world_3d = true; _view.msaa_3d = Viewport.MSAA_4X; _view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(_view)
	_cam = Camera3D.new(); _view.add_child(_cam); _cam.make_current()
	RenderingServer.directional_shadow_atlas_set_size(8192, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	if shot == "scene": _scene(new)
	else: _portrait(shot, new)
	for i in 24: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if shot != "scene":
		var count := 0
		for m: MeshInstance3D in _view.find_children("*", "MeshInstance3D", true, false):
			if m.is_visible_in_tree(): count += m.mesh.get_faces().size() / 3
		print(shot, " new " if new else " old ", count, " triangles")
	print("drawn ", _view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	var name_ := "%s/%s_%s.png" % [_args.dir, shot, "new" if new else "old"]
	_view.get_texture().get_image().save_png(name_); print("saved ", name_)
	_view.queue_free(); await get_tree().process_frame

func _portrait(shot: String, new: bool) -> void:
	var yaw := deg_to_rad(float(_args.yaw) * (1.0 if shot == "foe" else -1.0))
	var pose: Array = ["Idle", .4] if shot == "hero" else ["Idle_Combat", .4]
	if new: _new_light(true)
	else:
		var light := Realm.new(); _view.add_child(light); light.add_atmosphere(false)
	var floor_ := MeshInstance3D.new(); var plane := PlaneMesh.new(); plane.size = Vector2(60, 60); floor_.mesh = plane
	if new:
		var m := StandardMaterial3D.new(); m.albedo_color = Color("d9b98c") if shot == "hero" else Color("8fa9a0"); m.roughness = .9; floor_.material_override = m
	else: floor_.material_override = Toy.solid(Color("e8b06c") if shot == "hero" else Color("8cc063"))
	_view.add_child(floor_)
	if shot == "hero":
		if new: _puppet("hero", "res://assets/looks/rig.scn", pose, Vector3.ZERO, yaw)
		else: _old_hero(pose, Vector3.ZERO, yaw)
	elif new: _puppet("foe", "res://assets/enemies/Skeleton_Minion.glb", pose, Vector3.ZERO, yaw, float(GameData.enemies().minion.look.size))
	else: _old_foe(pose, Vector3.ZERO, yaw)
	_cam.fov = 18; _cam.position = Vector3(0, 2.75, 10.6); _cam.look_at(Vector3(0, 1.36, 0))

const HOMES := {"hero": Vector3(.9, .02, 1.6), "foes": [Vector3(-1.7, 0, .2), Vector3(2.6, .1, -1.0), Vector3(.4, 0, -2.0)]}
const POSES := [["1H_Melee_Attack_Chop", .35], ["Running_A", .2], ["Walking_D_Skeletons", .5]]
func _scene(new: bool) -> void:
	var middle := Vector3(-1.5, 0, -2.5)
	var mill := Vector3(-4.2, 0, -4.6)
	_cam.fov = GameCamera.FOV
	var turn := Basis(Vector3.UP, GameCamera.YAW) * Basis(Vector3.RIGHT, GameCamera.PITCH)
	_cam.basis = turn; _cam.position = middle + turn * Vector3(0, 0, GameCamera.DISTANCE + 4.0)
	var face := func(a: Vector3, b: Vector3): return atan2(b.x - a.x, b.z - a.z)
	if new:
		_new_light(); _prop("ground", Vector3.ZERO)
		_prop("mill", mill, GameCamera.YAW - .15)
		var front := Basis(Vector3.UP, GameCamera.YAW - .15)
		var sails := _prop("sails", mill + front * Vector3(0, 3.35, 1.95)); sails.basis = front
		for t in [["fir_a", Vector3(-8.2, .1, .6), 1.25], ["fir_b", Vector3(-7.0, .1, 2.6), 1.0], ["pom_a", Vector3(3.6, .1, -7.6), 1.25], ["fir_a", Vector3(5.6, .1, -5.4), 1.1], ["fir_b", Vector3(-.3, .1, -9.6), 1.3], ["fir_a", Vector3(1.6, .1, -10.6), 1.3], ["pom_a", Vector3(-10.0, .1, -2.0), 1.3], ["fir_a", Vector3(-9.6, .1, -5.8), 1.5], ["fir_b", Vector3(-5.6, .1, -9.8), 1.4]]: _prop(t[0], t[1], t[1].x, t[2])
		for r in [[Vector3(4.6, .1, -2.6), .9], [Vector3(-4.6, .1, 2.2), .8], [Vector3(-3.2, .1, 4.6), .6]]: _prop("rock", r[0], r[0].x * 2.0, r[1])
		for q in [[Vector3(-3.6, .1, 1.2), 1.0], [Vector3(-3.0, .1, 1.7), .6], [Vector3(4.0, .1, .9), .9], [Vector3(-1.6, .1, -4.2), .8]]: _prop("shroom", q[0], q[0].z, q[1])
		var rng := RandomNumberGenerator.new(); rng.seed = 5
		for i in 34:
			var z := rng.randf_range(-8, 6); var side := [-1.0, 1.0][i % 2] as float
			var x := 1.1 * sin(z * .33 + .4) + .35 + side * rng.randf_range(2.4, 4.6)
			if Vector2(x + 4.2, z + 4.6).length() > 2.3: _prop("bloom_" + ["a", "b", "c"][i % 3], Vector3(x, .1, z), rng.randf() * TAU, rng.randf_range(.9, 1.4))
		for i in 7:
			var z := -8.0 + i * 2.1; _prop("button_" + ["a", "b", "c"][i % 3], Vector3(1.1 * sin(z * .33 + .4) + .35 + [-.5, .5][i % 2], .03, z), i * 1.3, .95)
		for i in 6: _prop("pencil", Vector3(-6.6 + i * .62, .05, -.6 + i * .28), i, .78 + .06 * (i % 2))
		_puppet("hero", "res://assets/looks/rig.scn", ["1H_Melee_Attack_Slice_Diagonal", .32], HOMES.hero, face.call(HOMES.hero, HOMES.foes[0]))
		for i in 3: _puppet("foe", "res://assets/enemies/Skeleton_Minion.glb", POSES[i], HOMES.foes[i], face.call(HOMES.foes[i], HOMES.hero), float(GameData.enemies().minion.look.size))
	else: _old_scene(mill, face)

func _old_scene(mill: Vector3, face: Callable) -> void:
	var realm := Realm.new(); _view.add_child(realm)
	for the_seed in range(1, 60):
		var plan := LevelPlan.new(the_seed, false, "forest")
		for i in plan.islands.size():
			if str(plan.islands[i].landmark) == "windmill" and plan.islands[i].palette == "meadow":
				print("seed ", the_seed)
				realm.build(the_seed); realm.add_atmosphere(true)
				var at: Vector3 = plan.islands[i].center + plan.islands[i].mark
				var shift := at - mill; _cam.position += shift
				_old_hero(["1H_Melee_Attack_Slice_Diagonal", .32], HOMES.hero + shift, face.call(HOMES.hero, HOMES.foes[0]))
				for k in 3: _old_foe(POSES[k], HOMES.foes[k] + shift, face.call(HOMES.foes[k], HOMES.hero))
				return
	print("no windmill")
