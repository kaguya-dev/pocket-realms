class_name RivalLook
extends RefCounted
## Snatchet: a small tin thief in a magpie's coat, behind a sewn cardboard mask with a long beak. Two
## different holes for his eyes, a striped scarf, safety scissors as tall as himself. Where every other
## toy has its key, he has only an empty keyhole. Nobody has seen his face, and nobody does here.

const COAT := Color("2f3a72")
const SHEEN := Color("2fa6a0")
const BELLY := Color("fff3e0")
const CARD := Color("f4dfb8")
const BEAK := Color("f79a32")
const WOOL := Color("f2b632")
const STRIPE := Color("d9503f")
const INK := Color("2a1a34")
const EYE := Color("7ff5e6")

var visual: CharacterVisual
var mask: Node3D               ## beak, cardboard and all; he may take it off, seen from behind
var scissors: Node3D
var _blades: Array[Node3D] = []
var _tail := Node3D.new()
var _coat := Node3D.new()
var _time := randf() * 5.0

## A finished Snatchet, with the skeleton under him already dressed.
static func toy() -> CharacterVisual:
	var out := CharacterVisual.new()
	out.setup("res://assets/enemies/Skeleton_Minion.glb", [], StoryProps.BRASS)
	out.set_meta("look", RivalLook.new(out))
	out.loop("Idle")
	return out

func _init(on: CharacterVisual) -> void:
	visual = on
	HauntedKit.bare(visual)
	visual.key.visible = false
	var wind := Wind.new()
	wind.look = self
	visual.add_child(wind)
	if LookParts.crafted and CraftThings.has("foe_snatchet"):
		_sculpted()
		return
	var paint := HauntedKit.paint(visual, 0.028)
	var shine := HauntedKit.paint(visual, 0.0, 1.3)
	var chest := FoeLook.on_bone(visual, "chest")
	var head := FoeLook.on_bone(visual, "head")
	_part(chest, "body", _body, paint)
	_coat.position = Vector3(0, -0.3, -0.26)
	chest.add_child(_coat)
	_part(_coat, "coat", _tails, paint)
	_part(chest, "hole", _keyhole, paint)
	_part(chest, "scarf", _scarf, paint)
	_tail.position = Vector3(-0.26, 0.2, -0.3)
	chest.add_child(_tail)
	_part(_tail, "scarf_tail", _scarf_tail, paint)
	_part(head, "hood", _hood, paint)
	mask = Node3D.new()
	head.add_child(mask)
	_part(mask, "mask", _mask, paint)
	_part(mask, "eyes", _eyes, shine).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in ["l", "r"]:
		_part(FoeLook.on_bone(visual, "handslot." + side), "hand", func(kit: HauntedKit): kit.ball(0.17, BELLY), paint)
		_part(FoeLook.on_bone(visual, "foot." + side), "foot", func(kit: HauntedKit):
			kit.ball(0.19, BEAK, Vector3(0, -0.01, 0.06), Vector3(1.05, 0.7, 1.35))
			for toe: float in [-1.0, 0.0, 1.0]:
				kit.ball(0.07, BEAK, Vector3(toe * 0.12, -0.04, 0.3), Vector3(0.9, 0.7, 1.5)), paint)
	scissors = Node3D.new()
	FoeLook.on_bone(visual, "handslot.r").add_child(scissors)
	for side: float in [1.0, -1.0]:
		var blade := Node3D.new()
		blade.position = Vector3(0, 0.52, side * 0.03)
		blade.rotation.z = side * 0.16
		scissors.add_child(blade)
		_part(blade, "blade" + ("a" if side > 0.0 else "b"), _blade.bind(side), paint)
		_blades.append(blade)

func _sculpted() -> void:
	var clay := CraftThings.wear(["foe_snatchet"], visual.find_child("Skeleton3D", true, false))
	visual._materials.append(clay)
	_coat.free()
	_tail.free()
	_coat = FoeLook.part(visual, "foe_snatchet_coat", "chest", Vector3(0, 0.673, -0.26), clay)
	_tail = FoeLook.part(visual, "foe_snatchet_tail", "chest", Vector3(-0.26, 1.173, -0.30), clay)
	mask = FoeLook.part(visual, "foe_snatchet_mask", "head", Vector3(0, 1.241, 0), clay)
	scissors = Node3D.new()
	FoeLook.on_bone(visual, "handslot.r").add_child(scissors)
	for side: float in [1.0, -1.0]:
		var blade := FoeLook.part(visual, "foe_snatchet_blade_" + ("a" if side > 0.0 else "b"), "handslot.r", Vector3(-0.883, 1.049 + side * 0.03, 0.52), clay)
		blade.reparent(scissors, false)
		blade.rotation.z = side * 0.16
		_blades.append(blade)

func _part(on: Node3D, key: String, build: Callable, paint: Material) -> MeshInstance3D:
	return HauntedKit.put(on, HauntedKit.once("rival_" + key, func():
		var kit := HauntedKit.new()
		build.call(kit)
		return kit.mesh()), paint)

## The scarf and the tails of the coat trail behind him.
func _sway(delta: float) -> void:
	_time += delta
	var fast := clampf(Vector2(visual._speed.x, visual._speed.z).length() / 6.0, 0.0, 1.0)
	_tail.rotation = Vector3(0.35 + fast * 1.0 + sin(_time * (3.0 + fast * 9.0)) * (0.06 + fast * 0.12), sin(_time * 2.1) * 0.12, 0.1)
	_coat.rotation.x = fast * 0.35 + sin(_time * (2.3 + fast * 8.0)) * (0.04 + fast * 0.08)

class Wind extends Node:
	var look: RivalLook
	func _process(delta: float) -> void: look._sway(delta)

## Snip.
func snip(times := 2) -> void:
	var tw := scissors.create_tween()
	for i in times:
		for wide: float in [0.5, 0.06]:
			tw.tween_method(func(a: float):
				_blades[0].rotation.z = a
				_blades[1].rotation.z = -a, 0.16 if wide > 0.3 else 0.5, wide, 0.09)
	tw.tween_method(func(a: float):
		_blades[0].rotation.z = a
		_blades[1].rotation.z = -a, 0.06, 0.16, 0.15)

# --- Sewing -------------------------------------------------------------------------------------------------

func _body(kit: HauntedKit) -> void:
	kit.ball(0.5, COAT, Vector3(0, -0.2, 0), Vector3(0.84, 1.02, 0.78))
	kit.ball(0.4, BELLY, Vector3(0, -0.36, 0.11), Vector3(0.82, 0.78, 0.84))
	for y: float in [0.02, -0.14]:
		kit.ball(0.055, StoryProps.BRASS, Vector3(0, y, 0.37 - y * 0.12))
	for side: float in [-1.0, 1.0]:      # a white flash on each shoulder, like the bird's
		kit.ball(0.19, COAT, Vector3(side * 0.4, 0.08, -0.03), Vector3(0.85, 1.1, 1.0))
		kit.ball(0.15, BELLY, Vector3(side * 0.47, 0.03, 0.0), Vector3(0.7, 1.35, 0.85), Vector3(0, 0, side * 0.2))

## Long tails, the middle one the longest: more bird than gentleman.
func _tails(kit: HauntedKit) -> void:
	for i in 5:
		var side := i - 2
		var long := 1.0 - absf(side) * 0.17
		kit.ball(0.5, SHEEN if side % 2 == 0 else COAT, Vector3(side * 0.13, -0.24 - 0.1 * long, -0.42 * long), Vector3(0.2, long, 0.12), Vector3(1.02, 0, side * 0.13))

func _keyhole(kit: HauntedKit) -> void:
	var back := Vector3(PI / 2, 0, 0)
	kit.tube(0.25, 0.25, 0.07, StoryProps.BRASS, Vector3(0, -0.06, -0.44), back)
	kit.ring(0.24, 0.035, StoryProps.DEEP, Vector3(0, -0.06, -0.47), back)
	kit.tube(0.085, 0.085, 0.04, INK, Vector3(0, -0.01, -0.475), back)
	kit.box(Vector3(0.085, 0.18, 0.04), INK, Vector3(0, -0.12, -0.475))

func _scarf(kit: HauntedKit) -> void:
	for i in 14:
		var a := TAU * i / 14.0
		kit.ball(0.135, WOOL if i % 2 else STRIPE, Vector3(sin(a) * 0.33, 0.23 + cos(a) * -0.02, cos(a) * 0.31), Vector3(1.05, 0.95, 1.05))

func _scarf_tail(kit: HauntedKit) -> void:
	for i in 5:
		kit.box(Vector3(0.23 - i * 0.008, 0.2, 0.08), WOOL if i % 2 else STRIPE, Vector3(0, -0.08 - i * 0.185, -0.02 * i))
	for x: float in [-0.07, 0.0, 0.07]:
		kit.tube(0.02, 0.028, 0.12, WOOL, Vector3(x, -0.98, -0.09))

func _hood(kit: HauntedKit) -> void:
	kit.ball(0.55, COAT, Vector3(0, 0.42, -0.03), Vector3(1.0, 0.98, 0.96))
	for i in 3:      # three feathers that never lie flat
		var turn := (i - 1) * 0.45
		kit.ball(0.2, COAT if i != 1 else SHEEN, Vector3(sin(turn) * -0.2, 1.04 - absf(turn) * 0.13, -0.2), Vector3(0.36, 1.25, 0.24), Vector3(-0.55, 0, turn))
	kit.ring(0.545, 0.028, WOOL.darkened(0.25), Vector3(0, 0.45, -0.02), Vector3(0.12, 0, 0))      # what holds the mask

func _mask(kit: HauntedKit) -> void:
	kit.ring(0.475, 0.045, CARD.darkened(0.28), Vector3(0, 0.41, 0.235), Vector3(PI / 2, 0, 0), Vector3(1.0, 1.0, 0.92))      # the cut edge
	kit.ball(0.5, CARD, Vector3(0, 0.41, 0.17), Vector3(0.98, 0.9, 0.86))
	# Dark feathers painted round the eyes, a little unevenly.
	kit.ball(0.2, COAT, Vector3(-0.21, 0.5, 0.45), Vector3(0.95, 0.95, 0.6), Vector3(-0.2, -0.4, 0.2))
	kit.ball(0.2, COAT, Vector3(0.21, 0.5, 0.45), Vector3(1.0, 0.9, 0.6), Vector3(-0.2, 0.4, -0.25))
	for side: float in [-1.0, 1.0]:      # somebody drew eyebrows on
		kit.box(Vector3(0.22, 0.045, 0.05), INK, Vector3(side * 0.23, 0.74, 0.43), Vector3(-0.5, side * 0.35, side * (0.32 if side > 0.0 else 0.05)))
	# The beak, in two halves.
	kit.tube(0.17, 0.015, 0.74, BEAK, Vector3(0, 0.3, 0.88), Vector3(PI / 2 + 0.13, 0, 0), Vector3(1.0, 1.0, 0.85))
	kit.tube(0.12, 0.01, 0.46, BEAK.darkened(0.18), Vector3(0, 0.2, 0.74), Vector3(PI / 2 + 0.1, 0, 0), Vector3(1.0, 1.0, 0.7))
	for side: float in [-1.0, 1.0]:
		kit.ball(0.026, INK, Vector3(side * 0.08, 0.4, 0.74))
	# Big careful stitches along the edge.
	for i in 15:
		var a := PI * (0.06 + i * 0.063) - PI / 2.0
		for side: float in [-1.0, 1.0]:
			if i in [0, 14] and side > 0.0:
				continue
			var at := Vector3(side * cos(a) * 0.44, 0.41 + sin(a) * 0.4, 0.36)
			kit.tube(0.014, 0.014, 0.085, INK, at, Vector3(0, PI / 2 - side * 0.9, 0) + Vector3(PI / 2, 0, 0))
	kit.box(Vector3(0.16, 0.13, 0.03), Color("9ad0c8"), Vector3(-0.3, 0.2, 0.5), Vector3(0.35, -0.6, 0.2))      # a patch

func _eyes(kit: HauntedKit) -> void:
	kit.ball(0.088, EYE, Vector3(-0.215, 0.51, 0.535), Vector3(1, 1, 0.5), Vector3(-0.2, -0.4, 0))
	for turn: float in [0.0, PI / 2]:      # the other hole is a star
		kit.ball(0.12, EYE, Vector3(0.215, 0.51, 0.54), Vector3(1.0, 0.36, 0.36), Vector3(-0.2, 0.4, turn))

func _blade(kit: HauntedKit, side: float) -> void:
	kit.ball(0.16, Color("dfe8f0"), Vector3(side * 0.05, 0.5, 0), Vector3(0.62, 3.3, 0.22))
	kit.ring(0.16, 0.06, StoryProps.TEAL if side > 0.0 else StoryProps.TEAL.darkened(0.1), Vector3(-side * 0.17, -0.42, 0), Vector3(PI / 2, 0, 0), Vector3(1, 1, 1.25))
	kit.tube(0.05, 0.06, 0.26, StoryProps.TEAL, Vector3(-side * 0.07, -0.14, 0), Vector3(0, 0, -side * 0.35))
	if side > 0.0:
		kit.ball(0.07, StoryProps.BRASS, Vector3(0, 0, 0.05), Vector3(1, 1, 0.6))
