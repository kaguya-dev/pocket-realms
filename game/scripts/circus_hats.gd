class_name CircusHats
extends Node3D
## Three giant top hats around the middle of the ring that change places, two at a time. Number 0 is hers: it has the golden band as
## long as she is on her way into it. Only a picture; where they end is reckoned by ends() and place(), on every PC alike.

var _swaps: Array = []             ## [slot, slot], one after the other
var _turn := 0.0
var _far := 7.0
var _start := 1.5                  ## until the first swap
var _each := 0.6
var _wait := 1.8                   ## from the last swap to the bang
var _age := 0.0
var _hats: Array[Node3D] = []
var _told := false

func _init(swaps: Array, turn: float, far: float, start: float, each: float, wait: float) -> void:
	_swaps = swaps
	_turn = turn
	_far = far
	_start = start
	_each = each
	_wait = wait

static func place(turn: float, slot: int, far: float) -> Vector3: return LevelPlan.toward(turn + slot * TAU / 3.0) * far

## hat -> the slot it stands in after all swaps.
static func ends(swaps: Array) -> Array:
	var at := [0, 1, 2]
	for swap: Array in swaps:
		var one := at.find(swap[0])
		var two := at.find(swap[1])
		at[one] = swap[1]
		at[two] = swap[0]
	return at

static func hat(gold: bool) -> Mesh:
	return HauntedKit.once("c_hat%d" % int(gold), func():
		var cloth := Color("55406f")
		var kit := HauntedKit.new().tube(2.0, 2.0, 0.16, cloth.lightened(0.08), Vector3(0, 0.14, 0)).tube(1.2, 1.36, 2.5, cloth, Vector3(0, 1.4, 0)).tube(1.38, 1.3, 0.14, cloth.lightened(0.14), Vector3(0, 2.7, 0))
		kit.ring(1.98, 0.09, cloth.lightened(0.2), Vector3(0, 0.16, 0)).tube(1.24, 1.27, 0.55, CircusKit.GOLD if gold else CircusKit.RED, Vector3(0, 0.55, 0))
		return DesertKit.star(kit, 0.42, CircusKit.CREAM, Vector3(0, 0.62, 1.27)).mesh())

func _ready() -> void:
	for k in 3:
		var root := Node3D.new()
		add_child(root)
		HauntedKit.put(root, hat(k == 0), DesertKit.clay(0.06))
		root.position = place(_turn, k, _far) + Vector3.UP * 16.0
		root.rotation.y = GameCamera.YAW
		_hats.append(root)

func _process(delta: float) -> void:
	_age += delta
	if _age < _start:
		for k in 3:
			var left := maxf(0.55 + k * 0.12 - _age, 0.0)
			_hats[k].position = place(_turn, k, _far) + Vector3.UP * left * 28.0
			# Hers stays lifted until she is inside.
			if k == 0 and left <= 0.0: _hats[k].position.y = 3.4 * smoothstep(1.05, 0.95, _age) if _age > 0.5 else 0.0
		return
	if not _told:         # from now on they all look the same
		_told = true
		(_hats[0].get_child(0) as MeshInstance3D).mesh = (_hats[1].get_child(0) as MeshInstance3D).mesh
	var t := (_age - _start) / _each
	var done := mini(int(t), _swaps.size())
	var at := ends(_swaps.slice(0, done))
	for k in 3:
		var here := place(_turn, at[k], _far)
		if done < _swaps.size() and at[k] in _swaps[done]:
			var to: int = _swaps[done][1] if at[k] == _swaps[done][0] else _swaps[done][0]
			var part := smoothstep(0.0, 1.0, t - done)
			var from_angle: float = _turn + at[k] * TAU / 3.0
			var way := angle_difference(from_angle, _turn + to * TAU / 3.0)
			here = LevelPlan.toward(from_angle + way * part) * (_far + sin(part * PI) * (2.2 if at[k] == _swaps[done][0] else -2.6))
		_hats[k].position = here
		_hats[k].rotation.z = sin(_age * 17.0) * 0.05
	var after := _age - _start - _swaps.size() * _each
	if after < 0.0:
		return
	for k in 3:
		_hats[k].position.y = absf(sin(after * 9.0)) * 0.25 * (1.0 if k else 0.3)
		if k: _hats[k].scale = Vector3.ONE * (1.0 + 0.16 * after / _wait + 0.03 * sin(after * 30.0))
	if after >= _wait:
		if Net.world:
			for k in 3:
				var spot := _hats[k].global_position * Vector3(1, 0, 1)
				Fx.dust(Net.world, spot, CircusKit.GOLD if k == 0 else CircusKit.RED, 20, 0.8)
				if k: Fx.star(Net.world, Net.world.bent(spot) + Vector3.UP * 2.0, 9.0, Color("ff7a5a"))
		queue_free()

func clear() -> void: queue_free()
