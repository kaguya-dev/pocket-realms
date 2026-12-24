class_name Champion
extends Node3D
## What makes one enemy special: a champion with a trait of its own, or the golden toy. A child of
## that enemy on every PC. The number in Enemy.mark says which one, so it travels in the snapshot.

enum { NONE, QUICK, BUBBLE, POPPER, MENDER, GOLDEN }

## size, hp, damage and pace multiply; the rest is what it drops on top (see Loot.from_enemy).
const KINDS := {
	QUICK: {"name": "Whirly champion!", "size": 1.2, "hp": 1.9, "damage": 1.15, "pace": 1.4, "gold": 4.0, "xp": 3.0, "sure": 1, "luck": 0.3, "color": "46b8f0"},
	BUBBLE: {"name": "Bubble champion!", "size": 1.3, "hp": 1.7, "damage": 1.2, "pace": 1.0, "gold": 4.0, "xp": 3.0, "sure": 1, "luck": 0.3, "color": "9fe8e0"},
	POPPER: {"name": "Popper champion!", "size": 1.3, "hp": 2.1, "damage": 1.2, "pace": 1.0, "gold": 4.0, "xp": 3.0, "sure": 1, "luck": 0.3, "color": "ff6b52"},
	MENDER: {"name": "Mender champion!", "size": 1.3, "hp": 1.9, "damage": 1.1, "pace": 1.0, "gold": 4.0, "xp": 3.0, "sure": 1, "luck": 0.3, "color": "8be36a"},
	GOLDEN: {"name": "A golden toy! Catch its treasure!", "size": 1.15, "hp": 2.6, "damage": 1.0, "pace": 1.1, "gold": 14.0, "xp": 5.0, "sure": 2, "luck": 1.0, "color": "ffc53d"}}
const BUBBLE_BACK := 7.0       ## seconds without a hit until the bubble grows again
const MEND_EVERY := 4.0
const MEND_REACH := 5.5
const POP_REACH := 2.9
const POP_AFTER := 1.25

const HEADS := {"minion": 0.92, "rogue": 0.94, "warrior": 1.2, "mage": 1.62}      ## how high things sit on these heads

var foe: Enemy
var bubble_up := true          ## shown
var _prop := Node3D.new()      ## the thing on its head or back
var _spin: Node3D
var _ball: MeshInstance3D
var _strength := 0.0           ## host: what the bubble still takes
var _wait := 0.0               ## host: until it mends or the bubble returns

static func of(mark: int, what: String, normal := 1.0) -> float: return float(KINDS.get(mark, {}).get(what, normal))

static func color(mark: int) -> Color: return Color(KINDS[mark].color)

func _init(the_foe: Enemy) -> void:
	foe = the_foe

func _ready() -> void:
	var size: float = float(foe.look.size)
	if HEADS.has(foe.kind):
		FoeLook.on_bone(foe.visual, "head").add_child(_prop)
		_prop.position.y = HEADS[foe.kind]
		if foe.kind == "warrior":      # its head is as big as others are whole
			_prop.scale = Vector3.ONE * 0.7
	else:      # toys without such a head carry it above them, gently bobbing
		foe.visual.add_child(_prop)
		_prop.position.y = 2.2 * size / foe.visual.scale.y
		_prop.scale = Vector3.ONE * (0.85 + 0.15 * size) / foe.visual.scale
		var tw := _prop.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		tw.tween_property(_prop, "position:y", 0.14, 0.8).as_relative()
		tw.tween_property(_prop, "position:y", -0.14, 0.8).as_relative()
	match foe.mark:
		QUICK:
			_put("cap", _cap)
			_spin = Node3D.new()
			_spin.position.y = 0.62
			_prop.add_child(_spin)
			_put("blades", _blades, _spin)
		BUBBLE:
			_put("wand", _wand)
			_ball = MeshInstance3D.new()
			_ball.mesh = Fx.ball(1.0, Toy.shared_flat(Color(color(BUBBLE), 0.36)))
			_ball.scale = Vector3.ONE * 1.25 * size
			_ball.position.y = 1.05 * size
			_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_ball)
			_strength = foe.max_hp * 0.35
		POPPER: _put("bomb", _bomb)
		MENDER: _put("heart", _heart)
		GOLDEN:
			_gild()
			_put("crown", _crown)
			foe.visual.add_child(Toy.twinkle())
	_wait = MEND_EVERY
	add_child(_floor_ring(size))

## A flat ring in the colour of the trait, so you can tell it apart in a crowd.
func _floor_ring(size: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72 * size
	torus.outer_radius = 0.9 * size
	torus.rings = 28
	torus.ring_segments = 6
	ring.mesh = torus
	ring.scale.y = 0.15
	ring.position.y = 0.05
	ring.material_override = Toy.solid(color(foe.mark), 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring

func _process(delta: float) -> void:
	if foe.is_dead():
		_prop.visible = false
		if _ball: _ball.visible = false
		return
	if _spin:
		_spin.rotate_y(delta * 14.0)
	if _ball:
		_ball.visible = bubble_up

# --- Host ---

func _physics_process(delta: float) -> void:
	if not Net.is_host() or foe.is_dead():
		return
	_wait -= delta
	if foe.mark == MENDER and _wait <= 0.0:
		_wait = MEND_EVERY
		_mend()
	elif foe.mark == BUBBLE and not bubble_up and _wait <= 0.0:
		_strength = foe.max_hp * 0.25
		Net.world_event.rpc("foe_show", [foe.id, "trait_bubble", [true]])

## Hits land on the bubble first. Returns what gets through.
func host_soak(amount: float) -> float:
	if foe.mark != BUBBLE:
		return amount
	_wait = BUBBLE_BACK
	if not bubble_up:
		return amount
	_strength -= amount
	if _strength > 0.0:
		return amount * 0.1
	Net.world_event.rpc("foe_show", [foe.id, "trait_bubble", [false]])
	return amount * 0.1

func _mend() -> void:
	var hurt := false
	for other: Enemy in foe.world.enemies.values():
		if not other.is_dead() and other.hp < other.max_hp and other.kind != foe.world.realm.plan.world.boss and other.global_position.distance_to(foe.global_position) < MEND_REACH:
			other.hp = minf(other.hp + other.max_hp * (0.04 if other == foe else 0.12), other.max_hp)
			hurt = true
	if hurt:
		Net.world_event.rpc("foe_show", [foe.id, "trait_mend", []])

func host_beaten() -> void:
	if foe.mark != POPPER:
		return
	var spot := foe.global_position * Vector3(1, 0, 1)
	var amount := foe.damage * 1.1
	var w := foe.world
	Net.world_event.rpc("foe_mark", [0, "circle", spot, 0.0, POP_REACH, 0.0, POP_AFTER])
	var tw: Tween = w.create_tween()      # goes with the world, if everybody leaves before the bang
	tw.tween_interval(POP_AFTER)
	tw.tween_callback(func():
		if not w.over:
			Net.world_event.rpc("boom", [spot, POP_REACH, "explode"])
			w.host_hurt_area(spot, POP_REACH, amount, 9.0))

# --- Everyone ---

## Returns whether this was about the trait.
func on_show(what: String, d: Array) -> bool:
	match what:
		"trait_bubble":
			bubble_up = d[0]
			var at := foe.global_position + Vector3.UP
			if bubble_up:
				Fx.sparkle(foe.world, at, color(BUBBLE))
			else:
				Fx.dust(foe.world, at, color(BUBBLE), 14, 0.35)
				Sound.play("bubble", at, 0.6)
		"trait_mend":
			Fx.ring(foe.world, foe.global_position, MEND_REACH, color(MENDER))
			_prop.create_tween().tween_property(_prop, "rotation:y", TAU, 0.7).from(0.0)
		_: return false
	return true

## Builds what they wear ahead of time, see Warmup.
static func warm(stage: Node3D) -> void:
	var one := Champion.new(null)
	for part in [["cap", one._cap], ["blades", one._blades], ["wand", one._wand], ["bomb", one._bomb], ["heart", one._heart], ["crown", one._crown]]:
		one._put(part[0], part[1], stage)
	one.free()

func _put(key: String, build: Callable, on: Node3D = _prop) -> void:
	Inked.put(on, "champion_" + key, build, Vector3.ZERO, 0.035, 0.12)

## Everything on it turns to gold, only for this one.
func _gild() -> void:
	for mat in foe.visual._materials:
		mat.set_shader_parameter("has_texture", false)
		mat.set_shader_parameter("vertex_tint", false)
		mat.set_shader_parameter("tint", Color("ffc02e"))
		mat.set_shader_parameter("rim", 1.3)
		mat.set_shader_parameter("glow", 0.16)

func _cap(kit: LevelKit) -> void:
	var blue := Color("46b8f0")
	var cream := Color("fff0d2")
	kit.lathe([[0.0, 0.0, blue], [0.62, 0.0, blue], [0.6, 0.12, [blue, cream]], [0.5, 0.32, [blue, cream]], [0.26, 0.46, [blue, cream]], [0.0, 0.5, blue]], 12)
	kit.post(0.05, 0.3, Vector3(0, 0.4, 0), Color("ffc53d"), 6)

func _blades(kit: LevelKit) -> void:
	for side: float in [-1.0, 1.0]:
		kit.at(Vector3(side * 0.42, 0.06, 0), Basis(Vector3.RIGHT, side * 0.35)).box(Vector3(0.74, 0.06, 0.24), Vector3.ZERO, Color("ff6b52") if side > 0 else Color("ffc53d"), 0.02)
	kit.at(Vector3.ZERO).ball(0.1, Vector3(0, 0.06, 0), Color("fff0d2"), 8)

## A soap-bubble ring on a stick.
func _wand(kit: LevelKit) -> void:
	var pink := Color("ff7eb0")
	kit.post(0.06, 0.55, Vector3(0, -0.1, 0), pink, 6)
	for i in 14:
		var a := TAU * i / 14.0
		kit.at(Vector3(cos(a) * 0.3, 0.74 + sin(a) * 0.3, 0), Basis(Vector3.BACK, a)).box(Vector3(0.11, 0.16, 0.12), Vector3.ZERO, pink.lightened(0.15 * (i % 2)), 0.03)
	kit.at(Vector3.ZERO)

func _bomb(kit: LevelKit) -> void:
	var dark := Color("4a3a5e")
	kit.ball(0.4, Vector3(0, 0.36, 0), dark, 14)
	kit.lathe([[0.15, 0.72, Color("8a86b8")], [0.15, 0.84, Color("8a86b8")], [0.0, 0.84, Color("8a86b8")]], 8)
	for i in 4:
		kit.box(Vector3(0.07, 0.12, 0.07), Vector3(0.03 * i * i * 0.5, 0.88 + i * 0.08, 0), Color("f1d9ab"), 0.02)
	kit.ball(0.12, Vector3(0.16, 1.2, 0), Color("ffd23f"), 8)
	# A skull would be too much: two crossed stitches are enough of a warning.
	for turn: float in [-0.78, 0.78]:
		kit.at(Vector3(0, 0.38, 0.38), Basis(Vector3.BACK, turn)).box(Vector3(0.36, 0.08, 0.06), Vector3.ZERO, Color("ff6b52"), 0.02)
	kit.at(Vector3.ZERO)

func _heart(kit: LevelKit) -> void:
	var green := Color("5fca4a")
	for side: float in [-1.0, 1.0]:
		kit.ball(0.27, Vector3(side * 0.2, 0.62, 0), green, 12, Vector3(1, 1, 0.75))
	for i in 6:
		var t := i / 5.0
		kit.box(Vector3(lerpf(0.84, 0.1, t), 0.12, lerpf(0.38, 0.14, t)), Vector3(0, 0.54 - t * 0.44, 0), green, 0.05)
	kit.box(Vector3(0.38, 0.12, 0.08), Vector3(0, 0.5, 0.22), Color("fff6df"), 0.02)
	kit.box(Vector3(0.12, 0.38, 0.08), Vector3(0, 0.5, 0.22), Color("fff6df"), 0.02)

func _crown(kit: LevelKit) -> void:
	var gold := Color("ffc53d")
	kit.lathe([[0.4, 0.0, gold], [0.46, 0.0, gold], [0.44, 0.24, gold], [0.36, 0.24, gold], [0.36, 0.0, gold]], 12)
	for i in 6:
		var at := LevelPlan.toward(TAU * i / 6.0) * 0.41
		kit.lathe([[0.13, 0.22, gold], [0.0, 0.52, gold]], 5, at)
		kit.ball(0.07, at + Vector3.UP * 0.52, Color("ff7eb0") if i % 2 else Color("9fe8e0"), 6)
