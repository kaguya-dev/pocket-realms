extends Node3D
## The running game: level, players, enemies, and the host's combat rules.

const SEED := 7
const SNAPSHOT_RATE := 1.0 / 30.0
const DUMMY_SPOTS := [Vector3(-3, 0, -4), Vector3(1.5, 0, -5.5), Vector3(5.5, 0, -3), Vector3(-6.5, 0, 0.5),
	Vector3(-25, 0, 5), Vector3(-27, 0, 9), Vector3(6, 0, -26)]

var players := {}        # peer id -> Player
var enemies: Array[Enemy] = []
var camera := GameCamera.new()
var hud := Hud.new()

# Host only: peer id -> {pos, yaw, state, hp, hurt_at, next_attack}
var _sheets := {}
var _snapshot_timer := 0.0

func _ready() -> void:
	Toy.set_world_bend(true)
	var realm := Realm.new()
	add_child(realm)
	realm.build(SEED)
	realm.add_atmosphere()
	add_child(camera)
	for i in DUMMY_SPOTS.size():
		var enemy := Enemy.new()
		enemy.setup(i, "dummy", DUMMY_SPOTS[i])
		enemies.append(enemy)
		add_child(enemy)
	add_child(hud)
	hud.setup(self)
	Iris.open_on(self)
	Net.players_changed.connect(_match_players)
	Net.notice.connect(hud.toast)
	_match_players()
	Net.world = self

func _exit_tree() -> void:
	if Net.world == self:
		Net.world = null

func _spawn_point(slot: int) -> Vector3:
	return [Vector3(1.5, 0.1, 4), Vector3(4, 0.1, 1.5), Vector3(-1.2, 0.1, 5.5), Vector3(5.5, 0.1, 4.5)][slot]

func _match_players() -> void:
	for id in players.keys():
		if not Net.players.has(id):
			Fx.dust(self, players[id].global_position, Color.WHITE, 20, 0.5)
			players[id].queue_free()
			players.erase(id)
			_sheets.erase(id)
	for id: int in Net.players:
		if players.has(id):
			continue
		var info: Dictionary = Net.players[id]
		var player := Player.new()
		player.setup(id, info, _spawn_point(info.slot))
		players[id] = player
		add_child(player)
		if player.is_local:
			camera.target = player
			camera.snap()
			camera.swoop()
		if Net.is_host():
			_sheets[id] = {"pos": player.position, "yaw": 0.0, "state": 0,
				"hp": float(GameData.combat().player_hp), "hurt_at": -INF, "next_attack": 0.0}
	hud.refresh_party()

func local_player() -> Player:
	return players.get(Net.my_id())

# --- Host: rules ---------------------------------------------------------------------

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func host_player_state(id: int, pos: Vector3, yaw: float, state: int) -> void:
	if _sheets.has(id):
		_sheets[id].pos = pos
		_sheets[id].yaw = yaw
		_sheets[id].state = state

func host_attack(id: int, step: int, pos: Vector3, yaw: float) -> void:
	if not _sheets.has(id):
		return
	var sheet: Dictionary = _sheets[id]
	var move: Dictionary = GameData.combat().combo[step]
	# Slight leniency, because packets don't arrive perfectly evenly.
	if _now() < sheet.next_attack or pos.distance_to(sheet.pos) > 3.0:
		return
	sheet.next_attack = _now() + move.time * 0.75
	Net.attack_started.rpc(id, step)
	await get_tree().create_timer(move.windup).timeout
	if not _sheets.has(id):
		return
	var from: Vector3 = _sheets[id].pos
	var facing := Vector3(sin(yaw), 0, cos(yaw))
	for enemy in enemies:
		if enemy.is_dead():
			continue
		var to := enemy.global_position - from
		if absf(to.y) > 2.0:
			continue
		to.y = 0
		var close := to.length() < 0.9
		if to.length() > move.range + 0.5 or (not close and rad_to_deg(facing.angle_to(to)) > move.arc / 2.0):
			continue
		var damage := roundi(move.damage * randf_range(0.9, 1.1))
		var push := (to.normalized() if not close else facing) * float(move.knockback)
		var killed := enemy.host_damage(damage, push)
		Net.enemy_hit.rpc(enemy.id, damage, id, step == 2, killed)

func host_fell(id: int) -> void:
	if _sheets.has(id):
		var damage: float = GameData.combat().fall_damage
		# Downing and reviving arrive with milestone 2; until then falls can't kill.
		_sheets[id].hp = maxf(_sheets[id].hp - damage, 1.0)
		_sheets[id].hurt_at = _now()
		Net.player_hurt.rpc(id, int(damage))

func _physics_process(delta: float) -> void:
	if not Net.is_host():
		return
	var rules := GameData.combat()
	for id in _sheets:
		var sheet: Dictionary = _sheets[id]
		if _now() - sheet.hurt_at > rules.regen_delay:
			sheet.hp = minf(sheet.hp + rules.regen_per_second * delta, rules.player_hp)
	_snapshot_timer += delta
	if _snapshot_timer >= SNAPSHOT_RATE:
		_snapshot_timer = fmod(_snapshot_timer, SNAPSHOT_RATE)
		var player_rows := []
		for id in _sheets:
			var s: Dictionary = _sheets[id]
			player_rows.append([id, s.pos, s.yaw, s.state, s.hp])
		var enemy_rows := []
		for e in enemies:
			enemy_rows.append([e.id, e.global_position, e.visual.rotation.y, e.state, e.hp])
		Net.snapshot.rpc(player_rows, enemy_rows)

# --- Everyone: showing what the host decided -----------------------------------------

func apply_snapshot(player_rows: Array, enemy_rows: Array) -> void:
	for row in player_rows:
		if players.has(row[0]):
			players[row[0]].push_state(row[1], row[2], row[3], row[4])
	for row in enemy_rows:
		enemies[row[0]].apply(row[1], row[2], row[3], row[4])

func on_attack_started(id: int, step: int) -> void:
	if players.has(id) and not players[id].is_local:
		players[id].play_attack(step)

func on_enemy_hit(enemy_id: int, damage: int, attacker: int, heavy: bool, killed: bool) -> void:
	var enemy := enemies[enemy_id]
	enemy.show_hit()
	var at := enemy.global_position
	at.y -= Toy.drop(at, camera._focus)
	Fx.pop_text(self, at, str(damage), Color("ffc53d") if heavy else Color("fff6df"), 92 if heavy else 60)
	Fx.star(self, at + Vector3.UP * 1.1, 3.4 if heavy else 1.9, Color("ff7a45") if heavy else Color("ffc53d"))
	if heavy or killed:
		Fx.pop_text(self, at + Vector3.UP * 0.9, Fx.WORDS.pick_random(), Color("ff7eb0"), 84)
	if killed:
		Fx.dust(self, enemy.global_position, Color("fff0d2"), 18, 0.6)
	if attacker == Net.my_id():
		players[attacker].visual.hit_stop()
		camera.shake(0.16 if heavy else 0.05)
		camera.punch(26.0 if killed or heavy else 7.0)

func on_player_hurt(id: int, damage: int) -> void:
	if not players.has(id):
		return
	players[id].visual.flash(Color("ff5a4d"), 0.35)
	players[id].visual.squash(1.0)
	Fx.pop_text(self, players[id].global_position, "-%d" % damage, Color("ff6b5e"), 92)
	if id == Net.my_id():
		camera.shake(0.3)
		hud.hurt_flash()
