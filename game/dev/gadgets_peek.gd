extends Node
## Development only: every gadget at work, three pictures each: as it comes, its twist with the sign, its last step.
##   LIMIT=150 tools/far tools/peek res://dev/gadgets_peek.tscn -- --autopilot=none --port=41560 --dir=/abs/dir [--only=whirl,bomb] [--locale=pt_BR]

const RING := [Vector3(2.6, 0, 1.4), Vector3(-1.2, 0, 3.0), Vector3(-3.0, 0, -0.6), Vector3(1.4, 0, -2.8), Vector3(3.4, 0, -1.4)]

var dir := "/tmp"
var only: PackedStringArray
var w: Node
var me: Player
var home := Vector3.ZERO

func wants(what: String) -> bool: return only.is_empty() or what in only

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): only = arg.get_slice("=", 1).split(",")
		if arg.begins_with("--locale="): TranslationServer.set_locale(arg.get_slice("=", 1))
	await get_tree().process_frame
	get_tree().current_scene = null
	Profile.data = Profile.fresh("guard", "Mabel", LobbyCreate.STARTS["guard"])
	Profile.data.level = 30
	Net.host()
	await wait(0.6)
	Net.start_mission(0)
	while Net.world == null or Net.world.local_player() == null:
		await get_tree().process_frame
	await wait(5.0)
	w = Net.world
	me = w.local_player()
	w.mission.set_physics_process(false)
	home = w.realm.plan.islands[0].center + Vector3.UP * 0.1
	w.hud.visible = false
	InputMode.now = InputMode.Kind.PAD      # no pointer in the pictures
	Engine.time_scale = 0.5      # a slow picture card must not miss the moment
	for id in GameData.abilities():
		if wants(id) and not Engineer.is_piece(id):      # those are in engineer_peek
			await call("_" + id)
	get_tree().quit()

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(file + ".png"))

func _stage(id: String, step: int, pick := 0, spots := RING) -> void:
	for e: Enemy in w.enemies.values(): w._remove_enemy(e.id)
	Net.players[1].loadout.abilities = [id, "bubble" if id != "bubble" else "whirl"]
	Net.players[1].loadout.gadgets[id] = step
	Net.players[1].loadout.picks[id] = pick
	me.abilities = Net.players[1].loadout.abilities.duplicate()
	var s: Dictionary = w.sheets[1]
	s.ready_at = [0.0, 0.0]
	s.shield = 0.0
	s.hp = s.stats.max_hp
	s.safe_until = w.now() + 60.0
	w.gadgets._shut(1)
	me.ability_wait[0] = 0.0
	me.again[0] = 0.0
	me.global_position = home
	for i in spots.size():
		var e: Enemy = w.spawn_enemy(["minion", "rogue", "minion", "mage", "minion"][i % 5], home + spots[i])
		e.hp = 4000.0
		e.max_hp = 4000.0
		e._rest = 999.0
		e._stun = 60.0
		e.visual.rotation.y = atan2(-spots[i].x, -spots[i].z)
	await wait(0.5)

func _use(aim := Vector3(3.4, 0, 0.6)) -> void:
	me.aim_override = aim
	me._use_ability(0)

func _whirl() -> void:
	await _stage("whirl", 0)
	_use()
	await wait(0.2)
	await _shot("whirl_1")
	await wait(0.6)
	await _stage("whirl", 1)
	for way in [Vector3(-1, 0, 0.2), Vector3(-0.4, 0, -1)]:
		w.spawn_shot({"from": home - way * 3.4 + Vector3.UP * 0.9, "dir": way.normalized(), "speed": 5.0, "life": 3.0, "radius": 0.4, "damage": 5.0, "team": "foe", "owner": 0, "look": "spark_ball"})
	_use()
	await wait(0.32)
	await _shot("whirl_2")
	await wait(0.8)
	await _stage("whirl", 3)
	_use()
	await wait(0.66)
	await _shot("whirl_3")
	await wait(0.8)

func _leap() -> void:
	await _stage("leap", 1, 0, [Vector3(5.2, 0, 1.6), Vector3(6.4, 0, 0), Vector3(4.2, 0, 2.8)])
	_use(Vector3(5.6, 0, 1.0))
	await wait(0.27)
	await _shot("leap_1")
	await wait(1.0)
	await _stage("leap", 3, 0, [Vector3(5.2, 0, 1.6), Vector3(6.4, 0, 0), Vector3(4.2, 0, 2.8)])
	_use(Vector3(4.2, 0, 1.0))
	await wait(0.85)
	await _shot("leap_2")
	await wait(1.0)
	await _stage("leap", 3, 1, [Vector3(-2.4, 0, 0.6), Vector3(-2.2, 0, -1.2)])
	_use(Vector3(4.0, 0, 1.0))
	await wait(1.1)
	for e: Enemy in w.enemies.values(): e.global_position = home + Vector3(0.7 if e.id % 2 else -0.8, 0, 0.5 if e.id % 2 else -0.6)
	await wait(0.07)
	await _shot("leap_3")
	await wait(1.0)

func _bomb() -> void:
	await _stage("bomb", 1, 0, [Vector3(-5.6, 0, 3.0), Vector3(-6.4, 0, 1.0)])
	_use(Vector3(2.6, 0, 1.4))
	await wait(0.95)
	await _shot("bomb_1")
	await wait(2.0)
	await _stage("bomb", 0, 0, [Vector3(7.6, 0, 1.6), Vector3(7.2, 0, 3.0)])
	_use(Vector3(2.2, 0, 0.5))
	await wait(0.75)
	me.global_position = home + Vector3(1.3, 0, 0.3)
	w.host_player_state(1, me.global_position, PI * 0.42, Player.State.RUN)
	await wait(0.16)
	await _shot("bomb_2")
	await wait(1.5)
	await _stage("bomb", 3, 0, [Vector3(3.0, 0, 1.0), Vector3(4.2, 0, 2.4), Vector3(4.6, 0, -0.6)])
	_use(Vector3(3.4, 0, 1.0))
	await wait(0.86)
	await _shot("bomb_3")
	await wait(1.5)

func _music_box() -> void:
	await _stage("music_box", 0)
	_use()
	await wait(1.7)
	await _shot("music_box_1")
	await until_beat()
	await _shot("music_box_2")
	await wait(5.0)
	await _stage("music_box", 3, 1)
	_use()
	await wait(6.1)
	await _shot("music_box_3")
	await wait(1.0)

## A blow right on the beat: the note jumps.
func until_beat() -> void:
	for i in 300:
		await get_tree().physics_frame
		if w.gadgets.dealt(1) > 1.0:
			break
	for e: Enemy in w.enemies.values().slice(0, 2): w.host_strike(e, 20.0, 1, Vector3.ZERO, false)
	await wait(0.12)

func _overwind() -> void:
	await _stage("overwind", 0)
	_use()
	await wait(6.45)
	await _shot("overwind_1")
	await wait(0.85)
	await _shot("overwind_2")
	await wait(1.6)
	await _stage("overwind", 3)
	_use()
	await wait(7.12)
	await _shot("overwind_3")
	await wait(1.6)

func _bubble() -> void:
	await _stage("bubble", 0)
	_use()
	await wait(0.7)
	await _shot("bubble_1")
	await _stage("bubble", 1)
	_use()
	await wait(0.4)
	me._use_ability(0)
	await wait(0.13)
	await _shot("bubble_2")
	await wait(0.8)
	for e: Enemy in w.enemies.values().slice(0, 3):
		e._stun = 0.0
		e.global_position = home + LevelPlan.toward(e.id * 2.1) * 1.9
	await wait(0.45)
	await _shot("bubble_3")
	await wait(1.0)
