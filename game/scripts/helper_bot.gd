class_name HelperBot
extends Enemy
## The helper you found and wound up. It follows the party and fights or gives shields, a good deal weaker than
## a player. It has one life. It borrows its legs from Enemy but is on your side: it is not in
## world.enemies, and its place travels as an extra player row (World.HELPER_SLOT).

const ID := -1
const FOLLOW := 3.2
const LOST := 13.0             ## further than this from everybody, it hops after them
const REACH := 8.5
const EVERY := 1.25            ## seconds between corks
const HEAL_EVERY := 3.6
const HEAL_REACH := 6.5
const WIND_REACH := 2.2

var toy: HelperLook
var _act := 1.0
var _safe := 0.0
var _hit_at := -9.0
var _away := 0.0
var own := 0.0                 ## its own shield, like everybody's, see OwnShield
var own_max := 0.0
var _own_at := -99.0

func _info() -> Dictionary: return GameData.helpers()[kind]

func setup(_id: int, who: String, spawn: Vector3) -> void:
	super(ID, who, spawn)
	_ghost = true
	collision_layer = 0
	collision_mask = 1
	max_hp = data.hp * (1.0 + 0.11 * (world.level - 1))
	hp = max_hp
	own_max = OwnShield.most(max_hp)
	own = own_max
	damage = data.damage * (1.0 + 0.16 * (world.level - 1))
	_dead_for = 2.2

func _build_visual() -> void:
	visual.setup(data.scene, [], Color(look.key))
	visual.scale = Vector3.ONE * float(look.size)
	toy = HelperLook.new(visual, kind)
	visual.loop("Idle_Combat")
	visual.once("Cheer", 1.1)
	_safe = 1.5
	var tag := NameTag.new(self, data.name, UiKit.CREAM, 2.85)
	add_child(tag)
	FriendSign.attach(self, visual, UiKit.CREAM, 2.85).over = tag

func apply(pos: Vector3, yaw: float, new_state: int, new_hp: float) -> void:
	super(pos, yaw, new_state, new_hp)
	_bar.visible = false      # a friend has a friend's bar, see FriendSign

func _show_death() -> void:
	super()
	Sound.play("foe_die", global_position)
	world.hud.toast(tr("%s wound down. Good little toy!") % data.name, 0.0, HudNews.Rank.TIP)
	if not Net.is_host():
		get_tree().create_timer(_dead_for).timeout.connect(queue_free)

# --- Host ---

func _tell(what: String, d := []) -> void: Net.world_event.rpc("mission_helper", [what, d])

func hurt(amount: float, from: Vector3) -> void:
	if is_dead() or _safe > 0.0:
		return
	_safe = 0.35
	_hit_at = world.now()
	_own_at = _hit_at
	var soaked := minf(own, amount)
	own -= soaked
	amount -= soaked
	var away := (global_position - from) * Vector3(1, 0, 1) if from.is_finite() else Vector3.ZERO
	if amount < 0.5:
		return
	_tell("hurt", [roundi(amount)])
	host_damage(amount, away.normalized() * 6.0)

func _host_die() -> void:
	hp = 0.0
	_drop_plan()
	_show_state(State.DEAD)
	world.mission.host_helper_gone()

## Ready to wind up a friend: close, and not just hit.
func can_wind(pos: Vector3) -> bool:
	return not is_dead() and global_position.distance_to(pos) < WIND_REACH and world.now() - _hit_at > 1.0

func _physics_process(delta: float) -> void:
	_safe = maxf(_safe - delta, 0.0)
	_act -= delta
	if Net.is_host() and not is_dead():
		own = OwnShield.grown(own, own_max, world.now() - _own_at, delta)
	if Net.is_host() and not is_dead():
		var friend: Dictionary = world.host_nearest_target(global_position)
		_away = _away + delta if friend and global_position.distance_to(friend.pos) > LOST else 0.0
		if friend and (_away > 0.8 or position.y < -1.5):
			hop_to(friend.pos)
	super(delta)

func hop_to(pos: Vector3) -> void:
	_away = 0.0
	_tell("hop", [global_position, pos])
	global_position = pos + Vector3(randf_range(-0.8, 0.8), 0.3, randf_range(-0.8, 0.8))
	velocity = Vector3.ZERO

func _host_think(delta: float) -> Vector3:
	if world.over:
		return _stay()
	var fallen := _fallen()
	if fallen != Vector3.INF:
		var to := (fallen - global_position) * Vector3(1, 0, 1)
		_face(to, delta)
		return _walk(to, data.speed, delta) if to.length() > 1.3 else _stay()
	if kind == "pop":
		_shoot()
	else:
		_mend()
	var friend: Dictionary = world.host_nearest_target(global_position)
	if friend.is_empty():
		return _stay()
	var way: Vector3 = (friend.pos - global_position) * Vector3(1, 0, 1)
	if _act < EVERY - 0.5:
		_face(way, delta)
	return _walk(way, data.speed * clampf((way.length() - FOLLOW) * 0.6 + 0.4, 0.4, 1.15), delta) if way.length() > FOLLOW else _stay()

## The nearest friend who can still be wound up.
func _fallen() -> Vector3:
	var best := Vector3.INF
	for id in world.sheets:
		var s: Dictionary = world.sheets[id]
		if s.down and world.mission.helper_may_wind(id) and global_position.distance_to(s.pos) < minf(18.0, global_position.distance_to(best)):
			best = s.pos
	return best

func _shoot() -> void:
	if _act > 0.0:
		return
	var best: Enemy = null
	for foe: Enemy in world.enemies.values():
		var far := foe.global_position.distance_to(global_position)
		if not foe.is_dead() and far < REACH and (best == null or far < best.global_position.distance_to(global_position)):
			best = foe
	if best == null:
		return
	_act = EVERY
	var to := (best.global_position - global_position) * Vector3(1, 0, 1)
	visual.rotation.y = atan2(to.x, to.z)
	_tell("act", ["Throw", 0.5])
	world.spawn_shot({"from": global_position + Vector3.UP * 1.0 + to.normalized() * 0.6, "dir": to.normalized(), "speed": 14.0, "life": REACH / 14.0 + 0.1,
		"radius": 0.55, "damage": damage, "team": "player", "owner": ID, "push": 2.0, "look": "acorn", "type": "phys"})

func _mend() -> void:
	if _act > 0.0:
		return
	var worst := 0
	var part := 0.97      # of their own shield
	for t in world.host_targets():
		var s: Dictionary = world.sheets[t.id]
		if (s.own + s.shield) / s.own_max < part and global_position.distance_to(t.pos) < HEAL_REACH:
			part = (s.own + s.shield) / s.own_max
			worst = t.id
	if worst == 0:
		return
	_act = HEAL_EVERY
	_tell("act", ["Cheer", 0.7])
	world.host_shield(worst, world.sheets[worst].stats.max_hp * 0.05, true, 0, "helper")

# --- Everyone ---

func on_show(what: String, d: Array) -> void:
	match what:
		"hurt":
			show_hit()
			Fx.pop_text(world, world.bent(global_position), "-%d" % d[0], Color("ff6b5e"), 60)
		"hop":
			Fx.dust(world, d[0], UiKit.CREAM, 10, 0.4)
			Fx.dust(world, d[1], UiKit.GOLD, 10, 0.3)
		_: super(what, d)
