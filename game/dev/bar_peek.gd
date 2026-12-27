extends Node
## Development only: the life bar, the globe in the corner and the signs of friends in a real fight with six and 18 foes,
## in every state, on several sizes of screen in one run.
##   SIZE=2712x1220 LIMIT=170 tools/peek res://dev/bar_peek.tscn -- --autopilot=none --port=N --dir=/abs [--sizes=1280x720,phone] [--states=calm,fight,...] [--locale=pt_BR] [--name=a_] [--patterns]
## It also tells of anything that touches, leaves the screen or is cut (HudAudit).
const SIZES := {"1280x720": Vector2i(1280, 720), "1600x900": Vector2i(1600, 900), "2560x1080": Vector2i(2560, 1080), "phone": Vector2i(2712, 1220)}
const STATES := ["calm", "fight", "low", "broken", "coming", "trick", "ready", "down", "hard"]

var busy: Node
var world: Node

func _ready() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args(): args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	await get_tree().process_frame
	get_tree().current_scene = null
	busy = load("res://dev/hud_busy.gd").new()
	busy.alone = false
	add_child(busy)
	await busy.open(self)
	world = Net.world
	Settings.set_value("language", args.get("--locale", "en"))
	Settings.set_value("patterns", args.has("--patterns"))
	world.mission.set_physics_process(false)
	for id: int in world.sheets: world.sheets[id].merge(OwnShield.fresh(world.sheets[id].stats.max_hp), true)
	for state: String in args.get("--states", ",".join(STATES)).split(","):
		await stage(state)
		for size: String in args.get("--sizes", "1280x720").split(","):
			get_window().size = SIZES[size]
			Settings.set_value("ui_size", "large" if size == "phone" else "normal")
			var kind := InputMode.Kind.TOUCH if size == "phone" else InputMode.Kind.MOUSE
			if InputMode.now != kind:
				InputMode.now = kind
				get_tree().call_group("input_mode", "input_mode_changed")
			world.camera.snap()
			hold(state)
			await busy.wait(0.55 if state == "fight" else 1.3)
			for problem: String in HudAudit.problems(world): print("PROBLEM %s %s: %s" % [state, size, problem])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s%s_%s.png" % [args["--dir"], args.get("--name", ""), state, size])
	print("BAR PEEK DONE")
	get_tree().quit()

func stage(state: String) -> void:
	if state == "calm":
		await busy.clear_foes()
		await busy.wait(4.0)
		return
	if world.enemies.is_empty():
		busy.stand(1)
		busy.foes(18)
		await busy.wait(1.0)
		await busy.hits(2)
		if world.mission.helper == null: world.mission._make_helper("pop", busy.me.global_position + Vector3(-4, 0.1, -2))
		for i in world.sheets.size() - 1: world.sheets[i + 2].hp = world.sheets[i + 2].stats.max_hp * [0.9, 0.55, 0.22, 1.0, 0.7][i]
	if state == "hard":
		busy.rise()
		Net.mission.hardcore = true
		world.hud._party = ""
		world.hud.refresh_party()
		await busy.wait(0.8)
	if state == "down": await busy.fall(1)

## What one state means, set again before every picture.
func hold(state: String) -> void:
	var s: Dictionary = world.sheets[1]
	if state != "down": s.down = false
	s.hp = s.stats.max_hp * (0.0 if state == "down" else 0.2 if state == "low" else 1.0 if state == "calm" else 0.68)
	s.own = s.own_max * (0.0 if state in ["broken", "low", "down"] else 0.45 if state == "coming" else 1.0)
	s.own_at = world.now() - (99.0 if state == "coming" else 0.0)
	s.shield = s.stats.max_hp * 0.25 if state == "trick" else 0.0
	s.ult = 1.0 if state == "ready" else 0.5
	busy.me.dodge_cooldown = 0.8 if state in ["fight", "broken"] else 0.0
	if state == "broken": world.sheets[1].own = 0.0
	if state == "ready":
		for key in ["candy_until", "overwind_until", "concert_until"]: s[key] = 1e9
