class_name BossHands
extends Node
## From the fourth difficulty on every boss has the clock on its side: big clock hands are marked on the
## arena floor, from the middle to the rim, then fall; the next set falls in the gaps. Stand between
## them. It knows nothing about the boss itself, so it works for every world.

const FROM := 3                ## difficulty
const FIRST := 14.0
const EVERY := Vector2(17.0, 23.0)
const WARN := 1.7
const WIDTH := 2.3

var mission: Mission
var world: Node
var _wait := FIRST
var _told := false

func _physics_process(delta: float) -> void:
	if not Net.is_host() or world.over or int(Net.mission.difficulty) < FROM or mission.state.boss == -1:
		return
	var boss: Enemy = world.enemies.get(mission.state.boss)
	if boss == null or boss.is_dead():
		return
	# Not while it is wound down: that is your chance, and it stays one. Not in a change of phase either.
	if boss.state == Enemy.State.STAGGER or boss.get("_safe"):
		_wait = maxf(_wait, 3.0)
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(EVERY.x, EVERY.y)
		strike(boss.damage)

func strike(damage: float) -> void:
	var island: Dictionary = mission.plan.islands[mission.plan.arena]
	var many := 4 if int(Net.mission.difficulty) < 4 else 5
	var turn := randf() * TAU
	for volley in 2:
		var yaws := PackedFloat32Array()
		for i in many:
			yaws.append(turn + (i + volley * 0.5) * TAU / many)
		mission._in(0.01 + volley * WARN * 0.85, func():
			Net.world_event.rpc("mission_hands", [island.center, yaws, island.radius - 1.0])
			mission._in(WARN, _land.bind(island.center, yaws, island.radius - 1.0, damage * 0.9)))

## Is this spot under one of the hands?
static func under(pos: Vector3, center: Vector3, yaws: PackedFloat32Array, length: float) -> bool:
	for yaw in yaws:
		var to := ((pos - center) * Vector3(1, 0, 1)).rotated(Vector3.UP, -yaw)
		if absf(to.x) < WIDTH / 2.0 + 0.1 and to.z > -0.2 and to.z < length + 0.1:
			return true
	return false

func _land(center: Vector3, yaws: PackedFloat32Array, length: float, damage: float) -> void:
	for t in world.foe_targets():
		if under(t.pos, center, yaws, length) and t.pos.y < 2.0:
			world.host_hurt_player(t.id, damage, t.pos - (t.pos - center).normalized(), 6.0)

# --- Everyone ---

func show_hands(center: Vector3, yaws: PackedFloat32Array, length: float) -> void:
	if not _told:
		_told = true
		world.hud.toast(tr("The clock strikes! Stand between the hands."), 0.0, HudNews.Rank.DANGER)
	for i in yaws.size():
		FoeFx.add(world, 0, FoeMark.new("lane", length, WIDTH, WARN), center, yaws[i])
		var hand := Inked.put(world, "hand_%.1f" % length, _hand.bind(length), Vector3.ZERO, 0.05, 0.12)
		hand.global_position = center + Vector3.UP * 16.0
		hand.rotation.y = yaws[i]
		hand.visible = false
		var tw := hand.create_tween()
		tw.tween_interval(WARN - 0.28)
		tw.tween_callback(hand.show)
		tw.tween_property(hand, "global_position:y", 0.12, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			for step in 4:
				Fx.dust(world, center + LevelPlan.toward(yaws[i]) * length * (step + 1) / 4.5, Color("fff0d2"), 6, 0.4)
			if i == 0:
				world.camera.shake(0.22)
				Sound.play("land", center))
		tw.tween_interval(0.35)
		tw.tween_property(hand, "scale", Vector3(0.05, 1, 1), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(hand.queue_free)

func _hand(kit: LevelKit, length: float) -> void:
	var dark := Color("5b4a86")
	var parts := 7
	for i in parts:      # in pieces, because the world curves under it
		var wide := lerpf(0.75, 0.4, i / float(parts)) * WIDTH * 0.8
		kit.box(Vector3(wide, 0.3, length / parts * 0.86), Vector3(0, 0.15, (i + 0.5) * length / parts * 0.86), dark, 0.08)
	kit.lathe([[1.0, 0.0, dark], [1.0, 0.34, dark.lightened(0.15)], [0.55, 0.36, Color("ffc53d")], [0.0, 0.4, Color("ffc53d")]], 16)
	var tip := length * 0.86
	kit.quad(Vector3(-1.1, 0.3, tip - 0.2), Vector3(1.1, 0.3, tip - 0.2), Vector3(0.02, 0.3, length), Vector3(-0.02, 0.3, length), Color("ffc53d"), Vector3.UP)
	for side: float in [-1.0, 1.0]:
		kit.quad(Vector3(side * 1.1, 0.3, tip - 0.2), Vector3(side * 0.02, 0.3, length), Vector3(side * 0.02, 0.0, length), Vector3(side * 1.1, 0.0, tip - 0.2), Color("d9973a"), Vector3(side, 0, 1))
	kit.quad(Vector3(-1.1, 0.0, tip - 0.2), Vector3(1.1, 0.0, tip - 0.2), Vector3(1.1, 0.3, tip - 0.2), Vector3(-1.1, 0.3, tip - 0.2), Color("d9973a"), Vector3.FORWARD)
