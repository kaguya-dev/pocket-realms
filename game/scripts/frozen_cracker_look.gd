class_name FrozenCrackerLook
## A nutcracker the size of a wardrobe: red coat, white beard, a tall hat with snow on it, two
## drumsticks and a drum on his hip.

const COAT := Color("d8434f")
const HAT := Color("3a4688")
const FACE := Color("ffdcc0")
const BEARD := Color("f4f7ff")

var toy: Node3D                  ## the whole rig: he wears everything on its bones
var _jaw: MeshInstance3D
var _tween: Tween

func _init(visual: CharacterVisual) -> void:
	HauntedKit.bare(visual)
	toy = visual._body.get_child(0)
	var mat := HauntedKit.paint(visual, 0.034)
	var chest := FoeLook.on_bone(visual, "chest")
	var head := FoeLook.on_bone(visual, "head")
	HauntedKit.put(chest, HauntedKit.once("cracker_body", _body), mat)
	HauntedKit.put(head, HauntedKit.once("cracker_head", _head), mat).scale = Vector3.ONE * 0.9
	_jaw = HauntedKit.put(head, HauntedKit.once("cracker_jaw", _chin), mat, Vector3(0, 0.2, 0.325))
	_jaw.scale = Vector3.ONE * 0.9
	for side in ["l", "r"]:
		HauntedKit.put(FoeLook.on_bone(visual, "upperarm." + side), HauntedKit.once("cracker_arm", _arm), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "lowerarm." + side), HauntedKit.once("cracker_hand", _hand), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "upperleg." + side), HauntedKit.once("cracker_thigh", _thigh), mat)
		HauntedKit.put(FoeLook.on_bone(visual, "lowerleg." + side), HauntedKit.once("cracker_boot", _boot), mat)
	visual.key.position.z = -0.72
	visual.key.scale = Vector3.ONE * 1.3

## One stiff step: he leans to the side of the foot that stays down, then stamps.
func stride(number: int, seconds: float) -> void:
	var lean := 0.16 if number % 2 else -0.16
	var tw := _new_tween()
	tw.tween_property(toy, "rotation:z", lean, seconds * 0.5).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(toy, "position:y", 0.42, seconds * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(toy, "position:y", 0.0, seconds * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(toy, "rotation:z", 0.0, seconds * 0.5)
	tw.tween_property(_jaw, "position:y", 0.1, 0.05)
	tw.tween_property(_jaw, "position:y", 0.2, 0.12)

func gape(seconds: float) -> void:
	var tw := _new_tween()
	tw.tween_property(_jaw, "position:y", 0.03, 0.12).set_trans(Tween.TRANS_BOUNCE)
	tw.tween_interval(seconds - 0.3)
	tw.tween_property(_jaw, "position:y", 0.2, 0.08)

func rest() -> void:
	var tw := _new_tween().set_parallel()
	tw.tween_property(toy, "rotation:z", 0.0, 0.15)
	tw.tween_property(toy, "position:y", 0.0, 0.15)
	tw.tween_property(_jaw, "position:y", 0.2, 0.1)

func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = _jaw.create_tween()
	return _tween

func _body() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(0.42, 0.5, 0.62, COAT, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(1, 1, 0.82))
	kit.ball(0.5, COAT, Vector3(0, 0.18, 0), Vector3(1, 0.34, 0.82))
	kit.tube(0.52, 0.44, 0.26, COAT.darkened(0.1), Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(1, 1, 0.84))
	kit.tube(0.455, 0.455, 0.13, HauntedKit.INK, Vector3(0, -0.34, 0), Vector3.ZERO, Vector3(1, 1, 0.85))
	kit.box(Vector3(0.2, 0.18, 0.08), FrozenKit.GOLD, Vector3(0, -0.34, 0.38))
	# White front with brass bars and buttons, epaulettes with fringes.
	kit.box(Vector3(0.42, 0.46, 0.12), BEARD, Vector3(0, -0.05, 0.36), Vector3(0.06, 0, 0))
	for y: float in [0.1, -0.04, -0.18]:
		kit.box(Vector3(0.5, 0.045, 0.05), FrozenKit.GOLD, Vector3(0, y, 0.43))
		for side: float in [-1.0, 1.0]:
			kit.ball(0.05, FrozenKit.GOLD, Vector3(side * 0.25, y, 0.43))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.22, FrozenKit.GOLD, Vector3(side * 0.5, 0.24, 0), Vector3(1.1, 0.45, 1.0))
		for i in 6:
			var a := i * TAU / 6.0
			kit.tube(0.03, 0.03, 0.14, FrozenKit.BRASS, Vector3(side * 0.52 + sin(a) * 0.17, 0.15, cos(a) * 0.17))
	# A small drum on his left hip, on a white strap.
	kit.box(Vector3(0.09, 0.95, 0.04), BEARD, Vector3(0.02, -0.08, 0.42), Vector3(0.05, 0, 0.7))
	var at := Vector3(0.52, -0.5, 0.22)
	kit.tube(0.27, 0.27, 0.34, HAT, at, Vector3(0.25, 0, -0.2))
	for y: float in [-0.17, 0.17]:
		kit.ring(0.27, 0.04, FrozenKit.GOLD, at + Basis.from_euler(Vector3(0.25, 0, -0.2)) * Vector3(0, y, 0), Vector3(0.25, 0, -0.2))
	kit.ball(0.25, FrozenKit.SNOW, at + Basis.from_euler(Vector3(0.25, 0, -0.2)) * Vector3(0, 0.17, 0), Vector3(1, 0.12, 1), Vector3(0.25, 0, -0.2))
	return kit.mesh()

func _head() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(0.4, 0.42, 0.52, FACE, Vector3(0, 0.44, 0), Vector3.ZERO, Vector3(1, 1, 0.92))
	kit.ball(0.41, FACE, Vector3(0, 0.2, 0), Vector3(1, 0.4, 0.92))
	# Hair rolls, painted eyes with heavy brows, a round nose and a moustache.
	for side: float in [-1.0, 1.0]:
		for y: float in [0.5, 0.3, 0.12]:
			kit.ball(0.15, BEARD, Vector3(side * 0.42, y, -0.06), Vector3(0.75, 0.8, 1.5))
		kit.ball(0.1, Color.WHITE, Vector3(side * 0.17, 0.52, 0.36), Vector3(1, 1.15, 0.5), Vector3(0, side * 0.4, 0))
		kit.ball(0.055, HauntedKit.INK, Vector3(side * 0.16, 0.51, 0.41), Vector3(0.9, 1.3, 0.5))
		kit.ball(0.12, HauntedKit.INK, Vector3(side * 0.18, 0.67, 0.36), Vector3(1.2, 0.35, 0.5), Vector3(0, side * 0.35, side * 0.35))
		kit.ball(0.085, Color("ff9a94"), Vector3(side * 0.28, 0.36, 0.31), Vector3(1, 0.8, 0.4), Vector3(0, side * 0.7, 0))
		kit.ball(0.14, BEARD, Vector3(side * 0.13, 0.32, 0.4), Vector3(1.25, 0.5, 0.6), Vector3(0, side * 0.3, side * 0.35))
	kit.ball(0.09, Color("ffb890"), Vector3(0, 0.41, 0.43), Vector3(0.9, 1.0, 1.1))
	# Teeth, dark mouth.
	kit.box(Vector3(0.36, 0.09, 0.1), Color.WHITE, Vector3(0, 0.23, 0.36))
	kit.box(Vector3(0.34, 0.2, 0.06), HauntedKit.INK, Vector3(0, 0.1, 0.33))
	# The hat: brass band, a snowflake badge, a plume and a heap of snow.
	kit.tube(0.43, 0.43, 0.1, FrozenKit.GOLD, Vector3(0, 0.74, 0))
	kit.tube(0.41, 0.45, 0.42, HAT, Vector3(0, 0.98, 0))
	kit.ring(0.445, 0.04, FrozenKit.GOLD, Vector3(0, 1.18, 0))
	kit.ball(0.45, HauntedKit.INK, Vector3(0, 0.75, 0.16), Vector3(0.95, 0.13, 1.05), Vector3(0.18, 0, 0))
	kit.flake(0.17, FrozenKit.GOLD, Vector3(0, 0.99, 0.44), Vector3(0.08, 0, 0), 0.05)
	kit.ball(0.43, FrozenKit.SNOW, Vector3(0, 1.2, 0), Vector3(1, 0.42, 1))
	kit.ball(0.17, FrozenKit.SNOW, Vector3(0.34, 1.14, 0.22), Vector3(1, 0.8, 1))
	return kit.mesh()

## The jaw with its square beard; it clacks.
func _chin() -> Mesh:
	var kit := FrozenKit.new()
	kit.box(Vector3(0.4, 0.13, 0.16), FACE.darkened(0.06), Vector3(0, -0.06, 0))
	kit.box(Vector3(0.34, 0.06, 0.1), Color.WHITE, Vector3(0, 0.02, 0.01))
	for i in 5:
		var x := (i - 2) * 0.1
		kit.ball(0.11, BEARD, Vector3(x, -0.2 - (0.09 if i == 2 else 0.04 if i % 2 else 0.0), 0.03), Vector3(0.75, 1.45, 0.75))
	return kit.mesh()

func _arm() -> Mesh:
	var kit := FrozenKit.new()
	kit.ball(0.17, COAT, Vector3(0, 0.02, 0))
	kit.tube(0.15, 0.17, 0.28, COAT, Vector3(0, 0.13, 0))
	return kit.mesh()

func _hand() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(0.16, 0.18, 0.22, COAT, Vector3(0, 0.1, 0))
	kit.tube(0.2, 0.2, 0.09, FrozenKit.GOLD, Vector3(0, 0.23, 0))
	kit.ball(0.17, Color.WHITE, Vector3(0, 0.36, 0))
	# A drumstick across the fist, with a red felt head.
	kit.tube(0.045, 0.045, 0.95, Color("c98a4e"), Vector3(0, 0.38, 0.32), Vector3(PI / 2, 0, 0))
	kit.ball(0.15, FrozenKit.RED.lightened(0.1), Vector3(0, 0.38, 0.82))
	return kit.mesh()

func _thigh() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(0.18, 0.17, 0.3, BEARD, Vector3(0, 0.1, 0))
	return kit.mesh()

func _boot() -> Mesh:
	var kit := FrozenKit.new()
	kit.tube(0.19, 0.18, 0.26, HauntedKit.INK.lightened(0.12), Vector3(0, 0.08, 0))
	kit.ring(0.18, 0.035, FrozenKit.GOLD, Vector3(0, -0.02, 0))
	kit.ball(0.2, HauntedKit.INK.lightened(0.12), Vector3(0, 0.22, -0.09), Vector3(0.95, 0.6, 1.45))
	return kit.mesh()
