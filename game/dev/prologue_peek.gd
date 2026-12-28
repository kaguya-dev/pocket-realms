extends Node
## Development only: pictures of every beat of the prologue.
##   SIZE=1280x720 LIMIT=170 tools/peek res://dev/prologue_peek.tscn -- --autopilot=none --port=54050 --dir=/abs [--only=walk,count,films] [--pt] [--touch] [--class=archer]

var _dir := "/tmp"
var _only: Array = []
var _cls := "guard"

func _wants(what: String) -> bool: return _only.is_empty() or what in _only
func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout

func shot(what: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_dir, what], 0.86)

func pro() -> Prologue: return Net.world.mission as Prologue
func me() -> Player: return Net.world.local_player()

func go(at: Vector3) -> void:
	me().global_position = PrologueSet.spot(at) + Vector3.UP * 0.1
	me().velocity = Vector3.ZERO

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): _only = Array(arg.get_slice("=", 1).split(","))
		if arg.begins_with("--class="): _cls = arg.get_slice("=", 1)
		if arg == "--pt": TranslationServer.set_locale("pt_BR")
	await get_tree().process_frame
	get_tree().current_scene = null
	Story.forced = true
	Profile.data = Profile.fresh(_cls)
	Profile.data.look.hair = "bun"
	Profile.data.look.top_color = "teal"
	Net.host()
	while get_tree().current_scene == null or get_tree().current_scene.name != "Lobby":
		await wait(0.2)
	Net.start_prologue([0, "forest", "", false, ""])
	while Net.world == null or me() == null or not pro()._running:
		await wait(0.1)
	while Net.world.now() < Prologue.OPENS - 0.4 or Net.world.hud.root.modulate.a < 1.0:
		await wait(0.1)
	await _film("open")
	for step in ["walk", "hit", "roll", "gadget", "ult", "shield", "friend"]:
		if _wants(step):
			await _step(step)
	await _film("stop")
	if _wants("count"):
		await _count()
	await _film("key")
	await _film("end")
	get_tree().quit()

## Every shot of it, early and late.
func _film(page: String) -> void:
	if not _wants("films") and not _wants(page):
		return
	pro()._go(page)
	while not Cinema.is_on():
		await wait(0.05)
	var film := Cinema.running
	for i in film._shots.size():
		while is_instance_valid(film) and film._shot < i:
			await get_tree().process_frame
		await wait(0.5)
		await shot("film_%s_%d_a" % [page, i])
		await wait(maxf(film._shots[i].time - 1.0, 0.2))
		await shot("film_%s_%d_b" % [page, i])
	pro()._running = false
	await wait(0.5)
	if page != "end":
		pro()._running = true

func _clear() -> void:
	pro()._later.clear()
	for foe: Enemy in Net.world.enemies.values():
		foe.gone = true

func _step(step: String) -> void:
	_clear()
	go(Vector3(0, 0, 2.0))
	pro()._go(step)
	match step:
		"roll": await wait(2.2)
		"shield": await wait(3.0)
		"friend":
			go(PrologueSet.FRIEND + Vector3(1.4, 0, 0.6))
			await wait(1.6)
		_: await wait(2.0)
	await shot("step_" + step)
	if step == "walk":
		pro().state.pro.springs = [0, 1]

func _count() -> void:
	_clear()
	pro()._go("count")
	go(Vector3(0.6, 0, 0.5))
	await wait(2.4)
	await shot("count_0")
	for n in 4:
		pro()._age = 99.0
		await wait(0.75)
		await shot("count_%d" % (n + 1))
		await wait(2.9)
		await shot("count_%d_hands" % (n + 1))
