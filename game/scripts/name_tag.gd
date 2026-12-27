class_name NameTag
extends Label3D
## A friend's name above their hat. In a fight it would cover faces, foes and the boss, so there it fades;
## the coloured ring at their feet stays. Your own toy has none: you know who you are.

const EVERY := 0.2             ## seconds between looking around
const CROWD := 3.2             ## metres
const FIGHT := 9.0             ## a foe this near means there is better to look at
const BOSS := 14.0

var lift := 0.0                ## room for a bar below it, see FriendSign
var _of: Node3D
var _tall := 2.3               ## where the hat ends
var _wait := 0.0
var _want := 1.0

func _init(of: Node3D, words: String, color: Color, top: float) -> void:
	_of = of
	_tall = top
	text = words
	font = UiKit.title_font()
	modulate = color.lightened(0.45)
	outline_modulate = UiKit.INK
	font_size = 32
	outline_size = 11
	pixel_size = 0.0072
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	layers = Cinema.TAGS           # films look past it
	vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	position.y = _tall + 0.12
	_wait = randf() * EVERY

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d() as GameCamera
	if cam:
		position.y = _tall + 0.12 + lift - Toy.drop(_of.global_position, cam._focus)
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		_want = _wanted()
	var a := move_toward(modulate.a, _want, delta * 4.0)
	if a != modulate.a:
		modulate.a = a
		outline_modulate.a = a
		visible = a > 0.0

func _wanted() -> float:
	match Settings.get_value("name_tags"):
		"off": return 0.0
		"always": return 1.0
	return 0.0 if Net.world and _is_crowded(Net.world) else 1.0

## Somebody to fight stands close, or so many toys that names would lie on faces.
func _is_crowded(world: Node) -> bool:
	var here := _of.global_position
	var near := 0
	for foe: Enemy in world.enemies.values():
		if foe.is_dead():
			continue
		var far := foe.global_position.distance_to(here)
		if far < FIGHT + foe.body_radius or foe.kind == world.realm.plan.world.boss and far < BOSS:
			return true
	for player: Player in world.players.values():
		if player != _of and player.global_position.distance_to(here) < CROWD * 0.6:
			near += 1
	return near >= 2
