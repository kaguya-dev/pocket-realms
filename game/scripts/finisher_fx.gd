class_name FinisherFx
extends UltProp
## The Big Wind-Up as everybody sees it: a giant wooden toy rises behind the party. Every class that takes
## part clicks a piece of itself onto it, the key on its back winds up, and it brings both fists down.
## Two of the same class make that piece bigger.

const RISE := 0.75           ## until the first piece
const WIND := 0.8            ## from the last piece to the blow
const REST := 1.7            ## it sits up, waves and sinks
const BEHIND := 5.2          ## how far behind the middle of the party it stands,
const FURTHEST := 7.5        ## and at most, or its head would leave the picture
const TALL := 6.2            ## up to its brow; more would push the party down among the buttons
const PEERS := 8             ## as many as the toy shader knows
const SOME_WOOD := Color("d9a566")

var who: Array = []          ## [[player id, class]] in the order of their pieces
var _slam := 3.0
var _spot := Vector3.ZERO    ## where the party stands
var _body: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _key: Node3D
var _paint: ShaderMaterial   ## its own, because it dissolves in front of every toy
var _pieces: Array = []      ## [when, nodes]

## Seconds between two pieces; a big party doesn't take longer.
static func beat(many: int) -> float: return minf(0.45, 1.8 / many)
static func slam_time(many: int) -> float: return RISE + beat(many) * (many - 1) + WIND

static func stage(the_world: Node, everyone: Array, pos: Vector3) -> void:
	var here := everyone.filter(func(one): return the_world.players.has(one[0]))
	if here.is_empty():
		return
	var yours := here.any(func(one): return one[0] == Net.my_id())
	Sound.play("ult_together", pos)
	UltCut.say(the_world, PartyFinisher.NAME, Color("4cc3b5"), here.map(func(one): return one[0]), yours)
	var giant := FinisherFx.new()
	giant.who = everyone
	giant._slam = slam_time(everyone.size())
	giant._spot = pos
	for one in here:
		var player: Player = the_world.players[one[0]]
		player.visual.once("Cheer", giant._slam)
		the_world.ults.calm(one[0], giant._slam + 0.6)
	# Behind the last of them, so it hides nobody.
	var last := 0.0
	for one in here:
		last = maxf(last, (the_world.players[one[0]].global_position - pos).dot(AWAY))
	put(giant, the_world, the_world.players[here[0][0]], here[0][1], pos + AWAY * clampf(last + 3.4, BEHIND, FURTHEST), giant._slam + REST, GameCamera.YAW)
	the_world.camera.step_back(6.0, giant._slam + 0.7, giant, TALL)

func build() -> void:
	yours = who.any(func(one): return one[0] == Net.my_id())
	_body = joint()
	add("giant body", _trunk, Vector3.ZERO, _body)
	_head = add("giant head", _face, Vector3(0, 4.35, 0.1), _body)
	for side: float in [-1.0, 1.0]:
		var arm := joint(Vector3(side * 2.1, 3.3, 0), _body)
		add("giant arm", _limb, Vector3.ZERO, arm)
		_arms.append(arm)
	_key = joint(Vector3(0, 3.5, -1.75), _body)
	add("giant key", _loops, Vector3.ZERO, _key)
	var seen := {}
	for i in who.size():
		var cls: String = who[i][1]
		var times: int = seen.get(cls, 0)
		seen[cls] = times + 1
		var when := RISE + beat(who.size()) * i
		if times == 0 or cls == "brawler" and times == 1 and not seen.has("guard"):
			_pieces.append([when, _dress(cls, times), cls])
		else:
			for piece in _pieces:
				if piece[2] == cls:
					_pieces.append([when, piece[1], "+"])
					break
	_paint = LevelKit.tinted(true).duplicate()
	for one: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		one.material_override = _paint

## Whoever walks behind it stays visible: it dissolves there. Your own toy is known to the shader anyway.
func _let_see() -> void:
	var spots := PackedVector3Array()
	for one: Player in world.players.values():
		if not one.is_local and spots.size() < PEERS:
			spots.append(world.bent(one.global_position) + Vector3.UP)
	_paint.set_shader_parameter("peers", spots.size())
	spots.resize(PEERS)
	_paint.set_shader_parameter("peer_pos", spots)

# --- The giant ---------------------------------------------------------------------------------

static func _trunk(kit: LevelKit) -> void:
	kit.lathe([[0.0, -3.0, SOME_WOOD], [1.6, -3.0, SOME_WOOD], [1.75, 0.4, WOOD], [1.8, 0.6, SOME_WOOD], [2.0, 1.6, SOME_WOOD], [1.95, 2.6, WOOD], [1.9, 2.8, SOME_WOOD], [1.5, 3.5, SOME_WOOD], [0.7, 3.75, CREAM], [0.7, 3.95, CREAM], [0.0, 3.95, CREAM]], 18)
	for y: float in [1.2, 1.9]:
		kit.ball(0.2, Vector3(0, y, 1.92), CREAM, 9, Vector3(1, 1, 0.5))

static func _face(kit: LevelKit) -> void:
	kit.ball(1.3, Vector3(0, 0.75, 0), Color("ecc18d"), 18)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.24, Vector3(side * 0.45, 0.85, 1.14), NAVY, 10, Vector3(0.8, 1.15, 0.45))
		kit.ball(0.08, Vector3(side * 0.45 + 0.06, 0.96, 1.25), Color.WHITE, 7)
		kit.at(Vector3(side * 0.46, 1.26, 1.08), Basis(Vector3.BACK, side * 0.28)).box(Vector3(0.5, 0.11, 0.12), Vector3.ZERO, WOOD.darkened(0.3), 0.03)
		kit.at(Vector3.ZERO)
	for i in 7:
		var a := lerpf(-0.6, 0.6, i / 6.0)
		kit.ball(0.075, Vector3(sin(a) * 0.75, 0.32 + a * a * 0.4, sqrt(1.6 - pow(sin(a) * 0.75, 2.0) - 0.16)), WOOD.darkened(0.4), 7)

static func _limb(kit: LevelKit) -> void:
	kit.ball(0.55, Vector3.ZERO, CREAM, 12)
	kit.lathe([[0.36, -1.9, SOME_WOOD], [0.42, -1.2, WOOD], [0.42, -1.05, SOME_WOOD], [0.4, -0.2, SOME_WOOD]], 12)
	kit.ball(0.72, Vector3(0, -2.35, 0), Color("ecc18d"), 14)

static func _loops(kit: LevelKit) -> void:
	kit.at(Vector3(0, 0, 0.1), Basis(Vector3.RIGHT, PI / 2)).post(0.2, 1.6, Vector3.ZERO, GOLD, 10)
	kit.at(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		for i in 16:
			var a := TAU * i / 16.0
			kit.at(Vector3(side * 1.5 + cos(a) * 1.05, sin(a) * 1.05, 0), Basis(Vector3.BACK, a)).box(Vector3(0.36, 0.52, 0.4), Vector3.ZERO, GOLD, 0.06)
	kit.at(Vector3.ZERO).box(Vector3(1.0, 0.4, 0.4), Vector3.ZERO, GOLD, 0.08)

# --- What each class brings ----------------------------------------------------------------------

func _dress(cls: String, times: int) -> Array:
	match cls:
		"guard": return [add("giant helmet", _helmet, Vector3(0, 0.95, 0), _head), add("giant shield", _shield, Vector3(0.2, -1.9, 0.75), _arms[1])]
		"brawler": return [add("giant glove", _glove, Vector3(0, -2.5, 0), _arms[times])]
		"tinker": return [add("giant goggles", _goggles, Vector3(0, 0.9, 0), _head), add("giant rockets", _pods, Vector3(0, 3.5, -0.5), _body)]
		"puppet": return [add("giant cross", _cross, Vector3(0, 7.6, 0), _body), add("giant cape", _cape, Vector3(0, 3.6, -0.9), _body)]
		"maker": return [add("giant horn", _horn, Vector3(0, 1.75, 1.6), _body)]
		"archer": return [add("giant bow", _bow, Vector3(0, -2.35, 0.5), _arms[0]), add("giant quiver", _quiver, Vector3(-0.9, 3.4, -1.4), _body)]
	return [add(["giant sash", cls], _sash.bind(Color(GameData.classes()[cls].color) if GameData.classes().has(cls) else CREAM), Vector3.ZERO, _body)]

static func _helmet(kit: LevelKit) -> void:
	kit.lathe([[1.42, 0.1, GOLD], [1.46, 0.3, Color("4fb8ff")], [1.38, 0.75, Color("4fb8ff")], [0.95, 1.2, Color("4fb8ff")], [0.0, 1.42, Color("4fb8ff")]], 18)
	kit.box(Vector3(0.24, 0.5, 2.5), Vector3(0, 1.3, 0), CREAM, 0.08)
	kit.box(Vector3(0.24, 0.9, 0.2), Vector3(0, -0.1, 1.38), Color("2f86d6"), 0.05)
	for i in 5:
		kit.ball(0.36 - i * 0.03, Vector3(0, 1.75 - i * i * 0.06, 0.5 - i * 0.45), Color("2f86d6"), 9)

static func _shield(kit: LevelKit) -> void:
	kit.box(Vector3(2.2, 2.6, 0.26), Vector3.ZERO, Color("4fb8ff"), 0.12)
	kit.box(Vector3(0.44, 2.7, 0.32), Vector3.ZERO, CREAM, 0.06)
	kit.box(Vector3(2.3, 0.44, 0.32), Vector3(0, 0.3, 0), CREAM, 0.06)
	kit.ball(0.42, Vector3(0, 0.3, 0.16), GOLD, 12, Vector3(1, 1, 0.5))

static func _glove(kit: LevelKit) -> void:
	kit.ball(1.25, Vector3(0, -0.2, 0.1), Color("ff8a5c"), 16, Vector3(1.0, 1.1, 1.1))
	kit.ball(0.5, Vector3(0, 0.1, 1.15), Color("ffa27c"), 10, Vector3(0.85, 1.35, 0.8))
	kit.lathe([[0.8, 0.8, CREAM], [0.92, 0.9, CREAM], [0.92, 1.3, GOLD], [0.8, 1.36, GOLD]], 14)

static func _goggles(kit: LevelKit) -> void:
	kit.lathe([[1.31, -0.12, NAVY], [1.36, 0.0, NAVY], [1.31, 0.12, NAVY]], 18)
	for side: float in [-0.5, 0.5]:
		kit.at(Vector3(side, 0.0, 1.05), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.5, 0.0, GOLD], [0.5, 0.34, GOLD], [0.38, 0.36, Color("fffbd0")], [0.0, 0.42, Color("fffbd0")]], 14)
	kit.at(Vector3.ZERO)

static func _pods(kit: LevelKit) -> void:
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(1.3, 0.8, 1.3), Vector3(side * 2.1, 0.75, 0), Color("fff27a"), 0.1)
		for i in 4:
			var at := Vector3(side * 2.1 + (i % 2 - 0.5) * 0.6, 1.1, (i / 2 - 0.5) * 0.6)
			kit.lathe([[0.2, 0.0, CREAM], [0.2, 0.5, Color("4cc3b5")], [0.0, 0.95, Color("4cc3b5")]], 10, at)

static func _cross(kit: LevelKit) -> void:
	kit.box(Vector3(6.0, 0.34, 0.6), Vector3.ZERO, WOOD, 0.1)
	kit.box(Vector3(0.6, 0.34, 3.4), Vector3(0, 0.24, 0), SOME_WOOD, 0.1)
	for side: float in [-1.0, 1.0]:
		kit.ball(0.26, Vector3(side * 2.75, 0.1, 0), UltPuppet.VELVET, 9)
		kit.box(Vector3(0.06, 4.4, 0.06), Vector3(side * 2.4, -2.2, 0), UltPuppet.LIGHT, 0.01)
		kit.box(Vector3(0.06, 1.5, 0.06), Vector3(side * 0.7, -0.75, 0), UltPuppet.LIGHT, 0.01)

static func _cape(kit: LevelKit) -> void:
	for i in 10:
		var a := lerpf(-1.25, 1.25, i / 9.0)
		var paint := UltPuppet.VELVET if i % 2 else UltPuppet.VELVET.darkened(0.2)
		kit.at(Vector3(sin(a) * 2.3, 0, -cos(a) * 1.3 + 0.5), Basis(Vector3.BACK, sin(a) * 0.3)).lathe([[0.55, -5.0, GOLD], [0.52, -4.7, paint], [0.36, -1.5, paint], [0.24, 0.1, paint], [0.0, 0.2, paint]], 8)
	kit.at(Vector3.ZERO)

static func _horn(kit: LevelKit) -> void:
	var petals := [UltMaker.ROSE, Color("ffc3da")]
	kit.at(Vector3(0, 0, -0.1), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.4, 0.0, GOLD], [0.5, 0.35, petals], [0.8, 0.7, petals], [1.35, 0.95, CREAM], [1.3, 1.04, UltMaker.ROSE], [0.7, 0.75, UltMaker.ROSE.darkened(0.3)], [0.0, 0.55, NAVY]], 18)
	kit.at(Vector3.ZERO)

static func _bow(kit: LevelKit) -> void:
	for i in 15:
		var a := lerpf(-1.15, 1.15, i / 14.0)
		kit.at(Vector3(0, sin(a) * 2.3, cos(a) * 1.5 - 0.7), Basis(Vector3.RIGHT, -a)).box(Vector3(0.24, 0.42, 0.26), Vector3.ZERO, WOOD if absf(a) > 0.2 else CREAM, 0.06)
	kit.at(Vector3.ZERO).box(Vector3(0.05, 4.2, 0.05), Vector3(0, 0, -0.1), CREAM, 0.01)

static func _quiver(kit: LevelKit) -> void:
	kit.at(Vector3.ZERO, Basis(Vector3.BACK, 0.35)).lathe([[0.0, -1.0, WOOD], [0.5, -1.0, WOOD], [0.6, 0.9, GOLD], [0.6, 1.1, GOLD], [0.0, 1.0, NAVY]], 12)
	for i in 4:
		kit.box(Vector3(0.09, 1.4, 0.09), Vector3((i - 1.5) * 0.24, 1.4, 0), CREAM, 0.02)
		kit.box(Vector3(0.24, 0.5, 0.06), Vector3((i - 1.5) * 0.24, 1.95, 0), Color("7fd65a"), 0.02)
	kit.at(Vector3.ZERO)

## For a class nobody drew a piece for.
static func _sash(kit: LevelKit, color: Color) -> void:
	for i in 24:
		var a := TAU * i / 24.0
		kit.at(LevelPlan.toward(a) * 1.98 + Vector3.UP * (2.0 + sin(a) * 0.9), Basis(Vector3.UP, a)).box(Vector3(0.62, 0.62, 0.16), Vector3.ZERO, color, 0.05)
	kit.at(Vector3.ZERO)

# --- Its performance -----------------------------------------------------------------------------

func act(delta: float) -> void:
	_let_see()
	var up := smoothstep(0.0, 1.0, part(0.0, RISE - 0.1))
	var down := part(_slam + 1.15, _slam + REST)
	_body.position.y = lerpf(-9.0, 0.0, up) - down * down * 9.0
	var wind := smoothstep(0.0, 1.0, part(_slam - WIND + 0.1, _slam - 0.14))
	var hit := part(_slam - 0.12, _slam)
	var back := smoothstep(0.0, 1.0, part(_slam + 0.3, _slam + 0.7))
	var lean := -0.16 * wind * (1.0 - hit) + 0.4 * hit * hit * (1.0 - back)
	_body.rotation = Vector3(lean, 0, sin(time * 3.0) * 0.02)
	var lift := (-0.35 - 2.3 * wind) * (1.0 - hit) + (-1.15) * hit
	lift = lerpf(lift, -0.2, back)
	var wave := sin(part(_slam + 0.6, _slam + 1.3) * PI)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_arms[i].rotation = Vector3(lift, 0, side * 0.12)
		if i == 0:
			_arms[i].rotation += Vector3(-2.3 * wave, 0, sin(time * 14.0) * 0.25 * wave)
	_head.rotation = Vector3(0.25 * hit * (1.0 - back) - 0.1 * wind, 0, sin(time * 14.0) * 0.07 * wave)
	_key.rotation.z += delta * (1.5 + 16.0 * wind * (1.0 - hit))
	for piece in _pieces:
		var on := snap(piece[0] - 0.16, piece[0] + 0.12)
		for node: Node3D in piece[1]:
			if piece[2] == "+":
				node.scale *= 1.0 + 0.22 * (part(piece[0] - 0.1, piece[0] + 0.1) - clampf((time - delta - piece[0] + 0.1) / 0.2, 0.0, 1.0))
			elif time < piece[0] + 0.12 + delta:
				node.scale = size_of(on)
		if past(piece[0], delta):
			kick(7.0)
			shake(0.08)
	_seams(delta)
	if past(RISE - 0.3, delta):
		dust(position + Vector3.UP * 0.2, CREAM, 18, 0.8)
	if past(_slam, delta):
		kick(26.0)
		shake(0.42)
		dust(_spot, CREAM, 26, 0.7)
		for one in who:
			if world.players.has(one[0]):
				world.players[one[0]].visual.squash(-1.0)

## A seam in the colour of each piece as it clicks on, and one after the other outward at the blow.
func _seams(delta: float) -> void:
	for i in who.size():
		if past(RISE + beat(who.size()) * i, delta):
			FriendMark.ring(world, _spot, PartyFinisher.REACH * (i + 1.0) / who.size(), who[i][1], _slam - time + 0.9, strength())
	for i in 3:
		if past(_slam + i * 0.07, delta):
			FriendMark.ring(world, _spot, 4.0 * (i + 1), who[i % who.size()][1], 0.7, strength())
