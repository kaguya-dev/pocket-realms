extends Enemy
## The fight of the prologue that nobody can win: he only counts. Every number is called by Prologue; in between
## he glides about and lets the hands of the clock fall. He can be hurt, and then the clock takes it back.

const SPEED := 1.9
const EVERY := 4.6             ## seconds between two sets of hands
const KEEP := 4.2              ## how far away from everybody he likes to be
const LEAST := 0.3             ## of his health, whatever they do
const BITE := 0.035            ## of his health, the most that a single blow takes

var figure: CounterLook
var marks := [0.0]             ## no notches on his bar
var hands_from := 2.6          ## seconds until the clock's hands fall
var _turn := 0.0

func _init() -> void:
	body_radius = 1.1

func _build_visual() -> void:
	visual.setup(data.scene, [], StoryProps.BRASS)
	HauntedKit.bare(visual)
	visual.key.visible = false
	figure = CounterLook.new(HauntedKit.paint(visual, 0.035))
	visual._body.add_child(figure)
	visual.rotation.y = GameCamera.YAW
	visual.loop("Idle_Combat")

func setup(enemy_id: int, enemy_kind: String, spawn: Vector3) -> void:
	super(enemy_id, enemy_kind, spawn)
	world.camera.watch_boss(self, CounterLook.TALL + 0.2, 4.5)

func _exit_tree() -> void: world.camera.forget_boss()

func apply(pos: Vector3, yaw: float, new_state: int, new_hp: float) -> void:
	super(pos, yaw, new_state, new_hp)
	_bar.visible = false      # the display shows it

func _show_state(new_state: int) -> void:
	super(new_state)
	visual.waddle = 0.0       # he has no feet

func show_hit() -> void:
	visual.flash()
	visual.squash(0.35)

func _show_death() -> void: visual.visible = false

func on_show(what: String, d: Array) -> void:
	if what == "count":
		figure.reach(1.5)
	else:
		super(what, d)

# --- Host ---

func host_damage(amount: float, _push: Vector3) -> bool:
	hp = maxf(hp - minf(amount, max_hp * BITE), max_hp * LEAST)
	return false

func _flinch(_push: Vector3) -> void: pass

## One more number: he stands still for it, and what they did to him is undone.
func host_count() -> void:
	_drop_plan()
	hands_from = 3.4
	_tell("count")
	_start_plan([[0.9, func(): hp = max_hp], [1.7, func(): pass]])

func _host_move(delta: float) -> Vector3:
	var to := _to_target()
	_face(to, delta, 4.0)
	hands_from -= delta
	if hands_from <= 0.0:
		hands_from = EVERY
		_fall()
		_tell("count")
		_start_plan([[1.5, func(): pass]])
		return Vector3.ZERO
	var home: Vector3 = (world.realm.plan.islands[0].center - global_position) * Vector3(1, 0, 1)
	if home.length() > 5.5:
		return _walk(home, SPEED, delta)
	if to.length() < KEEP:
		return _walk(-to, SPEED, delta)
	return _walk(to.cross(Vector3.UP), SPEED * 0.7, delta)

## Four hands, never where the last ones lay.
func _fall() -> void:
	var rug: Dictionary = world.realm.plan.islands[0]
	_turn += TAU / 8.0 + 0.2
	var yaws := PackedFloat32Array()
	for i in 4:
		yaws.append(_turn + i * TAU / 4.0)
	Net.world_event.rpc("mission_hands", [rug.center, yaws, rug.radius - 1.0])
	world.mission._in(BossHands.WARN, func(): if not is_dead(): world.mission.hands._land(rug.center, yaws, rug.radius - 1.0, damage))
