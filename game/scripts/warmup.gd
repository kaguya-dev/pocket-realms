class_name Warmup
## Draws one of everything while the iris still covers the screen. The graphics driver then
## prepares its shaders, and models and letters get loaded, before a fight instead of during it.

const FRAMES := 4
## Everything the damage numbers and shouts are written with, and in which sizes.
const LETTERS := "0123456789+-!"
const SIZES := [60, 64, 76, 84, 92]

## For a mission. Things stand right in front of its camera, so they get exactly its light.
static func mission(world: Node3D) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tree := world.get_tree()
	await tree.process_frame        # the camera is in place now
	var stage := Node3D.new()
	world.add_child(stage)
	var cam := tree.root.get_camera_3d()
	stage.global_position = cam.global_position - cam.global_basis.z * 14.0
	_foes(stage, world.realm.plan.world)
	if world.realm.plan.world.boss in GameData.variants():
		BossBits.warm(stage)
	var boss: GDScript = Toy.kept(GameData.enemies()[world.realm.plan.world.boss].script)
	if boss.get_script_method_list().any(func(m): return m.name == "warm"):
		boss.call("warm", stage)       # brings its own tricks
	Sound.prepare_music(world.realm.plan.world.boss_music)
	_effects(stage)
	_visitors(stage)
	UltFx.warm(world, stage)
	if world.twist and world.twist.has_method("warm"):
		world.twist.warm(stage)        # what only this world's foes and tricks use
	for i in FRAMES:
		await tree.process_frame
	stage.queue_free()
	await world.hud.stage.prepare()

## For the first screen: pictures of every weapon, or each would cost a hitch when it is found.
static func photos(tree: SceneTree) -> void:
	var studio := HudIconStudio.open()
	if studio == null:
		return
	for id in GameData.items():
		if GameData.items()[id].slot == "weapon" and HudIconStudio.photo(id) == null:
			studio.order(id)
	while studio.busy():
		await tree.process_frame

static func _foes(stage: Node3D, plan: Dictionary) -> void:
	for kind: String in plan.kinds.values() + [plan.boss]:
		var data: Dictionary = GameData.enemies()[kind]
		if data.has("script"):
			Toy.kept(data.script)
		var visual := CharacterVisual.new()
		stage.add_child(visual)
		visual.setup(data.scene, [], Color(data.look.key))
		FoeLook.dress(visual, data.look, kind)
		if data.has("dress"):
			var look: Object = load(data.dress).new(visual)       # foes and bosses built in code
			if look.has_method("hang"):
				look.hang(visual)
		visual.loop("Idle_Combat")
	var bar := MeshInstance3D.new()
	bar.mesh = QuadMesh.new()
	bar.material_override = ShaderMaterial.new()
	bar.material_override.shader = preload("res://shaders/health_bar.gdshader")
	stage.add_child(bar)

## Champions, helpers and surprises: they may turn up in any world.
static func _visitors(stage: Node3D) -> void:
	if int(Net.mission.difficulty) >= 2:
		Champion.warm(stage)
	for i in 4:
		Surprises.present(stage, i)
	for who in GameData.helpers().keys() + ["piggy"]:
		var visual := CharacterVisual.new()
		stage.add_child(visual)
		visual.setup("res://assets/enemies/Skeleton_Minion.glb", [], UiKit.GOLD)
		if who == "piggy":
			PiggyLook.new(visual)
		else:
			HelperLook.new(visual, who)

	stage.add_child(RivalLook.toy())
	HiddenLine.warm(stage)
	StoryProps.crank(stage, Vector3.ZERO, 0.0)
	StoryProps.note(stage, Vector3.ZERO)

static func _effects(stage: Node3D) -> void:
	GadgetFx.warm(stage)
	var at := stage.global_position
	Fx.film(stage, 1.0, 0.0, Color.WHITE, 0.0).visible = true
	Fx.dust(stage, at)
	Fx.star(stage, at, 1.0, Color.WHITE)
	Fx.burst(stage, at, 1.0, Color.WHITE)
	Fx.ring(stage, at, 2.0, Color.WHITE)
	Fx.puff(stage, at, Color.WHITE, 0.2)
	Fx.key_pop(stage, at, Color("ffc53d"))
	Fx.slash(stage, 0.0, 2.0, 120.0, false, 0.0, true)
	for size in SIZES:
		Fx.pop_text(stage, at, LETTERS, Color.WHITE, size)
	for word in Fx.WORDS:
		Fx.pop_text(stage, at, word, Color.WHITE, 84)
	FoeLook.dizzy(stage, 1.0, 1.0)
	stage.add_child(BossLook.gear(Color.WHITE))
	for shape in [["circle", 1.0, 0.0], ["fan", 1.0, 90.0], ["lane", 3.0, 1.5]]:
		stage.add_child(FoeMark.new(shape[0], shape[1], shape[2], 1.0))
	for look: String in Shot.LOOKS:
		var ball := MeshInstance3D.new()
		ball.mesh = Shot.ball(look)
		stage.add_child(ball)
	SkillFx.warm(stage)
	stand_still(stage, [FoeWave.new(3.0, 1.0, 0.0), FoeVolley.new(-1, PackedFloat32Array([0.0, 1.0]), 1.0, 3.0, 0.0)])

## For things that would fly off, or hurt players on the host.
static func stand_still(stage: Node3D, things: Array) -> void:
	for thing: Node3D in things:
		thing.process_mode = Node.PROCESS_MODE_DISABLED
		stage.add_child(thing)
