class_name FriendSign
extends Node3D
## Who is on your side, at a glance: while a fight is on, the ink line around a friend or bot takes the friend's own
## colour, and a small round-ended bar in that colour hangs over the head, or whenever they are hurt. Enemies keep
## their dark line and red, square-ended bars. The line is the one the toy has anyway, so it costs nothing.
## Films and photos show toys as they are.
##   FriendSign.attach(player, player.visual, color, player.visual.top())

const EVERY := 0.2
const STAYS := 2.5            ## seconds after the last foe went
const WIDER := 1.7            ## times the ordinary line
const HOLDS := 0.4            ## seconds a pale trail stays

var visual: CharacterVisual
var color: Color
var bar: HeadBar
var over: NameTag             ## a name that has to make room for the bar
var _of: Node3D
var _tall := 2.3
var _wait := 0.0
var _stays := 0.0
var _fights := false
var _glow := 0.0
var _painted := -1.0
var _paints := 0
var _trail := 1.0
var _hold := 0.0
var _was := 1.0

static func attach(of: Node3D, its_visual: CharacterVisual, its_color: Color, top: float) -> FriendSign:
	var it := FriendSign.new()
	it._of = of
	it.visual = its_visual
	it.color = its_color
	it._tall = top
	it.bar = HeadBar.new(its_color)
	it.bar.layers = Cinema.TAGS
	it.bar.position.y = top + 0.3
	it._wait = randf() * EVERY
	it.add_child(it.bar)
	of.add_child(it)
	return it

func _process(delta: float) -> void:
	var hp: float = _of.hp
	var part := clampf(hp / maxf(_of.max_hp, 1.0), 0.0, 1.0)
	_wait -= delta
	if _wait <= 0.0:
		_wait = EVERY
		if _foe_near(): _stays = STAYS
	_stays -= delta
	_fights = _stays > 0.0
	var lies: bool = _of is Player and _of.is_down()
	var filmed := Cinema.is_on() or not get_viewport().get_camera_3d() is GameCamera
	_glow = 0.0 if filmed else move_toward(_glow, 1.0 if _fights or lies else 0.0, delta * 4.0)
	if _glow != _painted or _paints != visual._materials.size() and _glow > 0.0:
		_paint_line()
	var own := 0.0
	var trick := 0.0
	if _of is Player:
		own = _of.own / _of.own_max if _of.own_max > 0.0 else 0.0
		trick = clampf(_of.shield / (_of.max_hp * LifeBar.FULL_SLEEVE), 0.0, 1.0)
	if part < _was: _hold = HOLDS
	_was = part
	_hold -= delta
	_trail = maxf(part, _trail if _hold > 0.0 else _trail - delta * 0.8)
	bar.visible = not filmed and hp > 0.0 and not lies and (_fights or part < 0.98)
	if bar.visible: bar.show_parts(part, _trail, own, trick)
	if over: over.lift = 0.42 if bar.visible else 0.0

func _foe_near() -> bool:
	if Net.world == null: return false
	for foe: Enemy in Net.world.enemies.values():
		if not foe.is_dead() and foe.global_position.distance_to(_of.global_position) < (NameTag.BOSS if foe.body_radius > 1.0 else NameTag.FIGHT):
			return true
	return false

func _paint_line() -> void:
	_painted = _glow
	_paints = visual._materials.size()
	for paint in visual._materials:
		var line := paint.next_pass as ShaderMaterial
		if line == null: continue
		if not line.has_meta(&"plain"):
			line.set_meta(&"plain", [line.get_shader_parameter("width"), Color(0.19, 0.08, 0.13)])
		var plain: Array = line.get_meta(&"plain")
		line.set_shader_parameter(&"color", (plain[1] as Color).lerp(color, _glow))
		line.set_shader_parameter(&"width", plain[0] * lerpf(1.0, WIDER, _glow))
