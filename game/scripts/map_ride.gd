class_name MapRide
extends Node3D
## The one big vehicle the whole party sits in on the map. Wheels turn with the way, legs paddle, wings beat,
## runners slide, flames flicker, and what flies hovers over the road and leans into the bends. Only looks, a few
## transforms a frame. The pieces are sculpted (MapCraft), what moves and where one sits is in data/rides.json; for
## a ride that isn't there a plain one made of blocks stands in.

const SIZE := 0.52             ## of the ride and the toys in it, compared to the workbench
const LONG := 6.0              ## metres from nose to tail, before SIZE
const HOP := 0.55              ## seconds for a jump from seat to seat, or from the ground
const AWAY := 1.5              ## and until somebody who left has hopped down and is gone

## Same form as data/rides.json. A part may say how it moves: "spin" is a wheel's radius; "flap", "paddle" and "wag"
## are degrees, "flicker" a share, "puff" is smoke. "scale" only stretches the plain ones.
const SEATS := [[0.66, 0.95, 0.75], [-0.66, 0.95, 0.75], [0.66, 1.2, -0.6], [-0.66, 1.2, -0.6], [0.66, 1.45, -1.95], [-0.66, 1.45, -1.95]]
const BODY := [2.45, 1.75, 2.95]
const PLAIN := {
	"wagon": {"seats": SEATS, "parts": [{"piece": "wagon_body", "at": [0, 0, 0], "scale": BODY}, {"piece": "wagon_wheel", "at": [-1.55, 0.62, 1.6], "spin": 0.62, "scale": [2, 2.07, 2.07]}, {"piece": "wagon_wheel", "at": [1.55, 0.62, 1.6], "spin": 0.62, "scale": [2, 2.07, 2.07]},
		{"piece": "wagon_wheel", "at": [-1.55, 0.62, -1.6], "spin": 0.62, "scale": [2, 2.07, 2.07]}, {"piece": "wagon_wheel", "at": [1.55, 0.62, -1.6], "spin": 0.62, "scale": [2, 2.07, 2.07]}, {"piece": "wagon_puff", "at": [0.88, 2.6, 2.3], "puff": 1}]},
	"beetle": {"seats": [[0.62, 1.5, 0.6], [-0.62, 1.5, 0.6], [0.62, 1.62, -0.75], [-0.62, 1.62, -0.75], [0.62, 1.62, -2.05], [-0.62, 1.62, -2.05]], "parts": [{"piece": "beetle_body", "at": [0, 0, 0], "scale": [2.1, 1.75, 2.7]},
		{"piece": "beetle_leg", "at": [-1.35, 0.6, 0.1], "paddle": 16, "scale": [2, 2, 2.6]}, {"piece": "beetle_leg", "at": [1.35, 0.6, 0.1], "paddle": -16, "scale": [2, 2, 2.6]}]},
	"batcoach": {"seats": SEATS, "hover": 0.5, "parts": [{"piece": "batcoach_body", "at": [0, 0, 0], "scale": [2.6, 1.75, 2.95]}, {"piece": "batcoach_wing", "at": [-1.3, 1.0, -0.6], "flap": 16, "scale": [2, 2, 2.6]}, {"piece": "batcoach_wing", "at": [1.3, 1.0, -0.6], "flap": -16, "scale": [2, 2, 2.6]}, {"piece": "batcoach_glow", "at": [0, 0, 0], "scale": [2.6, 1.75, 2.95]}]},
	"starship": {"seats": SEATS, "hover": 0.7, "parts": [{"piece": "starship_body", "at": [0, 0, 0], "scale": [2.5, 1.9, 2.8]}, {"piece": "starship_glow", "at": [0, 0, 0], "scale": [2.5, 1.9, 2.8]}, {"piece": "starship_thruster", "at": [-0.9, 0.7, -2.6], "flicker": 0.35, "scale": [2.5, 2.5, 2.5]}, {"piece": "starship_thruster", "at": [0.9, 0.7, -2.6], "flicker": 0.35, "scale": [2.5, 2.5, 2.5]}]},
	"wolfsled": {"seats": SEATS, "parts": [{"piece": "wolfsled_body", "at": [0, 0, 0], "scale": [2.6, 1.8, 2.9]}]},
	"sandship": {"seats": SEATS, "parts": [{"piece": "sandship_body", "at": [0, 0, 0], "scale": [2.5, 1.75, 2.95]}, {"piece": "sandship_wheel", "at": [-1.45, 0.52, 1.5], "spin": 0.52, "scale": [2, 2, 2]}, {"piece": "sandship_wheel", "at": [1.45, 0.52, 1.5], "spin": 0.52, "scale": [2, 2, 2]},
		{"piece": "sandship_wheel", "at": [-1.45, 0.52, -1.7], "spin": 0.52, "scale": [2, 2, 2]}, {"piece": "sandship_wheel", "at": [1.45, 0.52, -1.7], "spin": 0.52, "scale": [2, 2, 2]}]},
	"warhorse": {"seats": [[0.62, 0.95, 0.15], [-0.62, 0.95, 0.15], [0.62, 1.2, -1.05], [-0.62, 1.2, -1.05], [0.62, 1.45, -2.25], [-0.62, 1.45, -2.25]], "parts": [{"piece": "warhorse_body", "at": [0, 0, 0], "scale": [2.6, 1.75, 2.9]}, {"piece": "warhorse_wheel", "at": [-1.6, 0.6, -1.1], "spin": 0.62, "scale": [2.1, 2.1, 2.1]}, {"piece": "warhorse_wheel", "at": [1.6, 0.6, -1.1], "spin": 0.62, "scale": [2.1, 2.1, 2.1]}]},
	"paperdragon": {"seats": SEATS, "hover": 0.6, "parts": [{"piece": "paperdragon_body", "at": [0, 0, 0], "scale": [2.9, 1.8, 3.1]}, {"piece": "paperdragon_wing", "at": [-1.25, 1.0, 0.2], "flap": 18, "scale": [2.2, 2, 2.6]}, {"piece": "paperdragon_wing", "at": [1.25, 1.0, 0.2], "flap": -18, "scale": [2.2, 2, 2.6]}]},
	"parade": CircusRide.PLAN}

static var _data := {}
static var _made := {}         ## piece -> [mesh, material]

var kind := ""
var hovers := 0.0
var bank := 0.0                ## how far it leans to the side, in radians
var _seats: Array[Vector3] = []
var _alone := Vector3.INF     ## where somebody sits who has it all for themself
var _places := {}              ## rider -> {node, seat, from, time}
var _leaving: Array = []       ## [node, from, to, time]
var _body := Node3D.new()      ## wobbles, bobs and hops; this node itself only follows the road
var _moving: Array = []        ## [node, what it does, how much, where it rests]
var _hop := 0.0
var _hop_speed := 0.0
var _time := 0.0
var _pop := 1.0
var _leans := 0.34             ## how far, when it flies

func _init(the_kind := "wagon") -> void:
	scale = Vector3.ONE * SIZE
	add_child(_body)
	show_ride(the_kind)
	_pop = 1.0

## The seats, the parts and how high it flies.
static func info(id: String) -> Dictionary:
	if _data.is_empty():
		_data = {"": {}}
		if FileAccess.file_exists("res://data/rides.json"):
			var read: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/rides.json"))
			if read is Dictionary:
				_data = read
				_data[""] = {}
	var one: Variant = _data.get(id)
	if one is Dictionary and one.get("seats") is Array and one.seats.size() >= Net.MAX_PLAYERS and one.get("parts") is Array and MapCraft.ride(id) != null and one.parts.all(func(p): return MapCraft.ride(id).meshes.has(p.get("piece", ""))):
		return one
	return PLAIN.get(id, PLAIN.wagon)

## Another vehicle under the same riders. It grows out of a puff.
func show_ride(id: String) -> void:
	if id == kind:
		return
	kind = id
	var made_as := id if PLAIN.has(id) else "wagon"      # what a friend's newer game may know
	for one in _moving:
		one[0].free()
	_moving.clear()
	var plan := info(made_as)
	hovers = float(plan.get("hover", 0.0))
	_seats.assign(plan.seats.map(_point))
	_alone = _point(plan.alone) if plan.has("alone") else Vector3.INF
	_leans = deg_to_rad(float(plan.get("bank", 19.5)))
	var parts: Array = plan.parts.duplicate()
	if not parts.any(func(p): return str(p.piece).ends_with("_body")):      # the sculptor's list only has what moves
		parts.push_front({"piece": "ride_%s_body" % made_as, "at": [0, 0, 0]})
	for part in parts:
		var made := _piece(part.piece)
		var node := MeshInstance3D.new()
		node.mesh = made[0]
		node.material_override = made[1]
		node.position = _point(part.at)
		node.scale = _point(part.get("scale", [1, 1, 1]))
		if not str(part.piece).ends_with("_body"):      # the shadow of a wheel lies in that of the body
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(node)
		var does := ""
		for what in ["spin", "flap", "paddle", "wag", "flicker", "puff"]:
			if float(part.get(what, 0.0)) != 0.0:
				does = what
		_moving.append([node, does, float(part.get(does, 0.0)), node.transform])
	for who in _places:
		_places[who].seat = mini(_places[who].seat, _seats.size() - 1)
	_pop = 0.0

static func _point(p: Array) -> Vector3: return Vector3(p[0], p[1], p[2])

static func _piece(called: String) -> Array:
	if not _made.has(called):
		if called.begins_with("ride_"):
			_made[called] = [MapCraft.ride(called.get_slice("_", 1)).meshes[called], MapCraft.paint()]
		elif called.begins_with("parade_"):       # made in code, and dressed like the sculpted ones
			var wagon := LevelKit.new()
			CircusRide.build(called, wagon)
			_made[called] = [CraftThings.dressed(wagon.mesh()), MapCraft.paint()]
		else:
			var kit := LevelKit.new()
			MapRide._build(called, kit)
			var shines := "glow" in called or "thruster" in called
			_made[called] = [kit.mesh(), LevelKit.tinted(false, 0.0, 1.1) if shines else LevelKit.tinted()]
	return _made[called]

# --- Riders ---------------------------------------------------------------------------------------------

## Where a rider sits; its toy goes in there. Somebody new jumps in from the side, others jump to their new seat.
func place(who: int, seat: int, at_once := false) -> Node3D:
	seat = mini(seat, _seats.size() - 1)
	if not _places.has(who):
		var node := Node3D.new()
		_body.add_child(node)
		_places[who] = {"node": node, "seat": -1, "from": _beside(seat), "time": 0.0}
	var one: Dictionary = _places[who]
	if one.seat != seat:
		if one.seat >= 0:
			one.from = one.node.position
		one.seat = seat
		one.time = 0.0
	if at_once:
		one.time = 1.0
	_sit(one)
	return one.node

## The ground beside a seat.
func _beside(seat: int) -> Vector3:
	return Vector3(2.9 * (1.0 if _seats[seat].x >= 0.0 else -1.0), -hovers, _seats[seat].z)

## One alone sits in the middle; as soon as somebody else comes both have a seat of their own.
func _spot(seat: int) -> Vector3: return _alone if _alone != Vector3.INF and _places.size() == 1 else _seats[seat]

## Down over the side, a few steps, and away. The workbench has already given this toy up and frees it at the end
## of the frame, so what is seen of it goes into another node.
func leave(who: int) -> void:
	if not _places.has(who):
		return
	var one: Dictionary = _places[who]
	var node: Node3D = one.node
	for toy in node.get_children():
		if toy is CharacterVisual:
			for part in toy.get_children():
				if part is Node3D:
					part.reparent(node, false)
			var player: AnimationPlayer = node.find_children("*", "AnimationPlayer", true, false).front() if is_inside_tree() else null
			if player and player.has_animation("Running_A"):
				player.play("Running_A", 0.15)
	for life in node.find_children("*", "", true, false):      # what thinks for it belongs to the toy that is gone
		if life is LookLife:
			life.active = false
	_places.erase(who)
	_leaving.append([node, node.position, _beside(maxi(one.seat, 0)), 0.0])
	hop(0.5)

func _go_away(delta: float) -> void:
	for one in _leaving:
		one[3] = minf(one[3] + delta, AWAY)
		var t := clampf(one[3] / HOP, 0.0, 1.0)
		var out: float = signf(one[2].x)
		var walked := maxf(one[3] - HOP, 0.0)
		one[0].position = one[1].lerp(one[2], smoothstep(0.0, 1.0, t)) + Vector3(out * walked * 2.6, 6.4 * t * (1.0 - t), 0)
		one[0].rotation = Vector3(0, lerp_angle(0.0, out * PI / 2.0, t), 0)
		one[0].scale = Vector3.ONE * maxf(smoothstep(AWAY, AWAY - 0.3, one[3]), 0.01)
		if one[3] >= AWAY:
			Fx.dust(self, one[0].global_position + Vector3.UP * 0.2, Color("fff0d2"), 7, 0.24)
			one[0].queue_free()
	_leaving = _leaving.filter(func(one): return one[3] < AWAY)

func rider(who: int) -> Node3D: return _places[who].node if _places.has(who) else null

func is_settled() -> bool: return _places.values().all(func(one): return one.time >= 1.0)

func _sit(one: Dictionary) -> void:
	var to := _spot(one.seat)
	var t: float = one.time
	one.node.position = one.from.lerp(to, smoothstep(0.0, 1.0, t)) + Vector3.UP * 4.0 * t * (1.0 - t) * 1.6

func hop(strong := 1.0) -> void:
	_hop_speed = maxf(_hop_speed, 3.0 * strong)

## `rolled`: metres driven on the map since the last frame. `speed`: metres a second. `bend`: how sharply the way turns.
func live(delta: float, rolled: float, speed: float, bend: float) -> void:
	_time += delta
	_hop_speed -= 18.0 * delta
	_hop = maxf(_hop + _hop_speed * delta, 0.0)
	if _hop <= 0.0:
		_hop_speed = 0.0
	_pop = move_toward(_pop, 1.0, delta * 2.6)
	var fast := clampf(speed / 9.0, 0.0, 1.0)
	bank = lerpf(bank, clampf(bend, -1.0, 1.0) * fast * (_leans if hovers > 0.0 else -0.05), 1.0 - exp(-5.0 * delta))
	if hovers > 0.0:
		_body.position.y = hovers + 0.1 * sin(_time * 1.7) + _hop
		_body.rotation = Vector3(-0.04 * fast + 0.014 * sin(_time * 1.2), 0, bank)
	else:
		_body.position.y = _hop + 0.03 * fast * absf(sin(_time * 17.0))
		_body.rotation = Vector3(-_hop_speed * 0.012, 0, bank + 0.014 * fast * sin(_time * 10.0))
	_body.scale = Vector3.ONE * (1.0 - 0.6 * pow(1.0 - _pop, 3.0) + 0.1 * sin(_pop * PI))
	for who in _places:
		var one: Dictionary = _places[who]
		if one.time < 1.0:
			one.time = minf(one.time + delta / HOP, 1.0)
			if one.time >= 1.0:
				hop(0.35)
		_sit(one)
		one.node.rotation.z = -bank * 0.8 + 0.12 * bend * fast      # they lean into the bend, too
	_go_away(delta)
	for one in _moving:
		var node: Node3D = one[0]
		var rest: Transform3D = one[3]
		match one[1]:
			"spin": node.rotation.x += rolled / SIZE / one[2]
			"flap": node.rotation.z = deg_to_rad(one[2]) * (0.25 + (0.5 + 0.9 * fast) * sin(_time * (2.0 + 6.0 * fast)))
			"wag": node.rotation.y = deg_to_rad(one[2]) * sin(_time * (1.6 + 4.0 * fast))
			"paddle": node.rotation.x = deg_to_rad(one[2]) * (0.1 + fast) * sin(_time * (2.0 + 12.0 * fast))
			"flicker": node.scale = rest.basis.get_scale() * Vector3(1, 1, 0.55 + 0.9 * fast + one[2] * 0.4 * sin(_time * 23.0 + rest.origin.x))
			"puff":
				var t := fposmod(_time * (0.5 + 0.9 * fast), 1.0)
				node.position = rest.origin + Vector3(0, t * 1.5, -t * 1.6 * fast)
				node.scale = rest.basis.get_scale() * (0.35 + 1.3 * t) * smoothstep(1.0, 0.75, t)

# --- Plain ones made of blocks -------------------------------------------------------------------------

static func _build(piece: String, kit: LevelKit) -> void:
	var brass := Color("ffc53d")
	var ink := Color("2e2140")
	match piece:
		"wagon_wheel": _wheel(kit, 0.3, Color("7a4229"), brass)
		"sandship_wheel": _wheel(kit, 0.26, Color("b9713f"), Color("f0c98a"))
		"warhorse_wheel":
			kit.box(Vector3(0.24, 0.56, 0.56), Vector3.ZERO, Color("fff2d8"), 0.1)
			for side: float in [-0.125, 0.125]:
				for spot: Vector2 in [Vector2(-0.14, -0.14), Vector2(0.14, 0.14), Vector2.ZERO]:
					kit.ball(0.055, Vector3(side, spot.x, spot.y), ink, 6, Vector3(0.3, 1, 1))
		"wagon_puff": kit.ball(0.34, Vector3.ZERO, Color("f4eef2"), 9)
		"wagon_body":
			var red := Color("a8322e")
			_tub(kit, red, brass, 1.24, 1.8, 0.42, 0.42)
			kit.lathe([[0.15, 0.0, ink], [0.15, 0.42, ink], [0.23, 0.6, brass], [0.13, 0.62, ink]], 12, Vector3(0.36, 0.8, 0.78))
			kit.box(Vector3(0.2, 0.26, 0.2), Vector3(-0.4, 0.92, 0.82), brass, 0.04)
			kit.ball(0.09, Vector3(-0.4, 0.92, 0.92), Color("fff3c4"), 7)
		"beetle_body":
			var green := Color("2f9e4f")
			kit.ball(0.86, Vector3(0, 0.36, -0.2), green, 14, Vector3(0.86, 0.6, 1.02))
			kit.ball(0.5, Vector3(0, 0.38, 0.66), green.darkened(0.25), 12, Vector3(1.0, 0.7, 0.72))
			kit.box(Vector3(0.04, 0.05, 1.3), Vector3(0, 0.86, -0.3), green.darkened(0.45), 0.0)
			for i in 5:
				var t := i / 4.0
				kit.ball(0.15 - 0.025 * i, Vector3(0, 0.55 + 0.55 * t * t + 0.1 * t, 0.86 + 0.24 * sin(t * PI * 0.8)), brass.darkened(0.1), 8)
			for x: float in [-0.3, 0.3]:
				kit.ball(0.1, Vector3(x, 0.52, 0.94), ink, 7)
			kit.lathe([[0.0, 0.76, Color("8fc653")], [0.62, 0.76, Color("6cc24a")], [0.68, 0.84, Color("8fc653")], [0.5, 0.88, Color("a9dd6b")], [0.0, 0.86, Color("a9dd6b")]], 9, Vector3(0, 0, -0.15))
		"beetle_leg":
			for z: float in [-0.5, 0.0, 0.5]:
				for side: float in [-1.0, 1.0]:      # the outer ones are seen, the inner ones hide in the body
					MapThings.new()._stick(kit, Vector3(0, 0.05, z), Vector3(side * 0.24, -0.28, z * 1.1), 0.06, Color("2b2440"))
		"batcoach_body":
			_tub(kit, Color("3a2f52"), Color("8a6fd0"), 1.12, 1.75, 0.18, 0.55)
			kit.ball(0.5, Vector3(0, 0.3, 0), Color("2b2440"), 12, Vector3(1.1, 0.5, 1.7))
			for x: float in [-0.44, 0.44]:
				kit.post(0.05, 0.36, Vector3(x, 0.72, 0.78), brass, 6)
				kit.lathe([[0.18, 1.32, ink], [0.05, 1.42, brass], [0.0, 1.46, brass]], 6, Vector3(x, 0, 0.78))
		"batcoach_glow":
			for x: float in [-0.44, 0.44]:
				kit.lathe([[0.0, 1.04, Color("3dd66a")], [0.12, 1.14, Color("6dff9a")], [0.0, 1.38, Color("d6ffd9")]], 7, Vector3(x, 0, 0.78))
		"batcoach_wing", "paperdragon_wing":
			var paper := piece.begins_with("paper")
			var tint := Color("fff2d8") if paper else Color("4a3b6b")
			for side: float in [-1.0, 1.0]:      # both ways: the inner half is inside the body
				var a := Vector3(0, 0, 0.42)
				var tip := Vector3(side * 0.72, 0.2, 0.1)
				kit.tri(a, tip, Vector3(side * 0.42, 0.0, -0.42), tint, Vector3.UP)
				kit.tri(a, Vector3(side * 0.42, 0.0, -0.42), Vector3(0, 0, -0.5), tint.darkened(0.12), Vector3.UP)
		"starship_body":
			var hull := Color("e8eefc")
			kit.at(Vector3(0, 0.36, 0), Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.55)))
			kit.lathe([[0.0, -1.0, hull.darkened(0.3)], [0.42, -0.95, hull.darkened(0.2)], [0.62, -0.3, hull], [0.5, 0.4, hull], [0.0, 1.1, Color("ff5fa8")]], 10)
			kit.at(Vector3.ZERO)
			for side: float in [-1.0, 1.0]:
				kit.quad(Vector3(side * 0.4, 0.34, 0.35), Vector3(side * 0.84, 0.3, -0.75), Vector3(side * 0.8, 0.3, -1.0), Vector3(side * 0.35, 0.34, -0.7), Color("35406e"), Vector3.UP)
				kit.box(Vector3(0.05, 0.42, 0.42), Vector3(side * 0.82, 0.46, -0.84), Color("ff5fa8"), 0.02)
			kit.lathe([[0.42, 0.62, Color("35406e")], [0.5, 0.72, Color("7dfff0")], [0.42, 0.74, Color("35406e")]], 14, Vector3(0, 0, -0.1))
		"starship_glow":
			for side: float in [-1.0, 1.0]:
				MapThings.new()._stick(kit, Vector3(side * 0.5, 0.37, 0.3), Vector3(side * 0.84, 0.33, -0.7), 0.035, Color("7dfff0"))
				MapThings.new()._stick(kit, Vector3(side * 0.16, 0.6, 0.55), Vector3(side * 0.05, 0.46, 0.95), 0.03, Color("ff8fd0"))
		"starship_thruster":
			kit.box(Vector3(0.2, 0.2, 0.3), Vector3(0, 0, -0.14), Color("7dfff0"), 0.08)
			kit.box(Vector3(0.1, 0.1, 0.3), Vector3(0, 0, -0.36), Color("eaffff"), 0.04)
		"wolfsled_body":
			var ice := Color("a8dcff")
			_tub(kit, Color("5f86b8"), Color("e6f6ff"), 1.1, 1.5, 0.3, 0.34)
			for x: float in [-0.5, 0.5]:
				kit.box(Vector3(0.12, 0.12, 1.9), Vector3(x, 0.06, -0.05), ice, 0.05)
				kit.box(Vector3(0.12, 0.34, 0.12), Vector3(x, 0.2, 0.86), ice, 0.04)
				for z: float in [-0.6, 0.4]:
					kit.box(Vector3(0.1, 0.24, 0.1), Vector3(x, 0.2, z), ice.darkened(0.1), 0.02)
			var fur := Color("eef6ff")
			kit.box(Vector3(0.4, 0.66, 0.36), Vector3(0, 0.78, 0.78), fur.darkened(0.08), 0.1)
			kit.box(Vector3(0.42, 0.4, 0.44), Vector3(0, 1.14, 0.84), fur, 0.12)
			kit.box(Vector3(0.22, 0.2, 0.3), Vector3(0, 1.2, 1.04), fur, 0.06)
			kit.ball(0.06, Vector3(0, 1.28, 1.08), ink, 6)
			for x: float in [-0.13, 0.13]:
				kit.lathe([[0.09, 0.0, fur], [0.0, 0.28, Color("7fb4e6")]], 5, Vector3(x, 1.3, 0.72))
				kit.ball(0.04, Vector3(x, 1.2, 1.05), Color("3f8fe0"), 6)
		"sandship_body":
			var wood := Color("b9713f")
			_tub(kit, wood, Color("f0c98a"), 1.16, 1.8, 0.34, 0.44)
			kit.post(0.05, 1.9, Vector3(0, 0.5, -0.86), Color("7a4229"), 7)
			kit.quad(Vector3(-0.6, 2.1, -0.84), Vector3(0.6, 2.1, -0.84), Vector3(0.7, 1.35, -0.98), Vector3(-0.7, 1.35, -0.98), Color("fff2d8"), Vector3.BACK)
			kit.box(Vector3(0.24, 0.24, 0.02), Vector3(0.24, 1.8, -0.88), Color("22b5ad"), 0.0)
			for side: float in [-1.0, 1.0]:
				kit.ball(0.16, Vector3(side * 0.12, 0.84 + 0.05 * side, 1.0), Color("ff6b52"), 8, Vector3(0.7, 1.4, 0.8))
		"warhorse_body":
			var tint := Color("8a4a86")
			_tub(kit, tint, brass, 1.12, 1.15, 0.3, 0.5, -0.36)
			kit.box(Vector3(0.38, 0.4, 0.9), Vector3(0, 0.38, 0.58), Color("fff2d8").darkened(0.1), 0.08)
			kit.box(Vector3(0.34, 0.9, 0.4), Vector3(0, 0.84, 0.78), Color("fff2d8"), 0.1)
			kit.box(Vector3(0.32, 0.32, 0.6), Vector3(0, 1.24, 0.84), Color("fff2d8"), 0.1)
			kit.box(Vector3(0.12, 0.86, 0.14), Vector3(0, 0.98, 0.56), tint, 0.03)
			for x: float in [-0.17, 0.17]:
				kit.ball(0.05, Vector3(x, 1.28, 0.9), ink, 6)
				kit.box(Vector3(0.09, 0.2, 0.1), Vector3(x * 0.6, 1.46, 0.66), Color("fff2d8"), 0.02)
			kit.box(Vector3(0.36, 0.05, 0.62), Vector3(0, 1.12, 0.84), brass, 0.0)
			kit.box(Vector3(0.12, 0.12, 0.7), Vector3(0, 0.14, 0.6), Color("7a4229"), 0.02)
		"paperdragon_body":
			var paper := Color("fff2d8")
			_tub(kit, paper, Color("2f8088"), 0.96, 1.45, 0.22, 0.4)
			for i in 4:
				kit.box(Vector3(0.34 - 0.02 * i, 0.24, 0.26), Vector3(0, 0.52 + 0.17 * i, 0.72 + 0.07 * i), paper.darkened(0.05 * (i % 2)), 0.02)
			kit.box(Vector3(0.36, 0.28, 0.4), Vector3(0, 1.2, 0.9), paper, 0.05)
			kit.box(Vector3(0.24, 0.14, 0.2), Vector3(0, 1.13, 1.05), Color("2f8088"), 0.02)
			for x: float in [-0.15, 0.15]:
				kit.ball(0.05, Vector3(x, 1.27, 1.08), Color("e2574c"), 6)
				kit.lathe([[0.06, 0.0, brass], [0.0, 0.26, brass]], 5, Vector3(x, 1.32, 0.78))
			kit.quad(Vector3(-0.1, 0.4, -0.7), Vector3(0.1, 0.4, -0.7), Vector3(0.16, 0.5, -1.08), Vector3(-0.16, 0.5, -1.08), Color("e2574c"), Vector3.UP)
		_:
			_tub(kit, Color("a8322e"), brass, 1.2, 1.7, 0.4, 0.4)

## An open box with a rim to sit in.
static func _tub(kit: LevelKit, tint: Color, rim: Color, wide: float, long: float, low: float, tall: float, back := 0.0) -> void:
	kit.box(Vector3(wide, 0.12, long), Vector3(0, low, back), tint.darkened(0.2), 0.03)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.1, tall, long), Vector3(side * (wide / 2.0 - 0.05), low + tall / 2.0, back), tint, 0.03)
		kit.box(Vector3(wide, tall, 0.1), Vector3(0, low + tall / 2.0, back + side * (long / 2.0 - 0.05)), tint.lightened(0.05), 0.03)
		kit.box(Vector3(0.15, 0.08, long + 0.06), Vector3(side * (wide / 2.0 - 0.05), low + tall, back), rim, 0.02)
		kit.box(Vector3(wide + 0.06, 0.08, 0.15), Vector3(0, low + tall, back + side * (long / 2.0 - 0.05)), rim, 0.02)

static func _wheel(kit: LevelKit, r: float, tint: Color, rim: Color) -> void:
	kit.at(Vector3.ZERO, Basis(Vector3.BACK, PI / 2.0))
	kit.lathe([[0.0, -0.07, tint], [r * 0.8, -0.07, rim], [r, -0.05, rim], [r, 0.05, rim], [r * 0.8, 0.07, tint], [0.0, 0.07, tint]], 14)
	kit.at(Vector3.ZERO)
	for i in 3:
		var a := PI * i / 3.0
		for x: float in [-0.08, 0.08]:
			MapThings.new()._stick(kit, Vector3(x, sin(a) * r * 0.75, cos(a) * r * 0.75), Vector3(x, -sin(a) * r * 0.75, -cos(a) * r * 0.75), 0.03, rim)
