class_name HelperLook
extends FutureToy
## Pop and Patch: round little tin toys on the skeleton's bones, so they walk and topple like one.

const TIN := Color("c9d6e2")
const RED := Color("e2574c")
const MINT := Color("7fdcc8")
const BRASS := Color("ffc53d")
const INKY := Color("3b2140")

var who := "pop"
var _lids: Array[MeshInstance3D] = []

func _init(on: CharacterVisual, name_: String) -> void:
	who = name_
	super(on)

func _build() -> void:
	waddles = 1.2
	if handmade("foe_" + who):
		visual._materials.append(CraftThings.wear(["foe_" + who, "foe_%s_weapon" % who], visual.find_child("Skeleton3D", true, false)))
		FoeLook.new_key(visual, "foe_" + who, Vector3(0, 0.92, 0), visual._materials[-1])
		return
	var main := RED if who == "pop" else MINT
	var chest := FoeLook.on_bone(visual, "chest")
	piece(who + "_belly", chest, Vector3(0, -0.2, 0), func(tin: LevelKit, _light: LevelKit):
		tin.lathe([[0.0, -0.4, main.darkened(0.25)], [0.34, -0.4, main.darkened(0.25)], [0.52, -0.2, main], [0.56, 0.05, main], [0.46, 0.32, main], [0.3, 0.42, BRASS], [0.0, 0.42, BRASS]], 16)
		tin.lathe([[0.57, -0.1, CREAM], [0.585, -0.04, CREAM], [0.575, 0.02, CREAM]], 16)
		if who == "pop":
			for y: float in [-0.22, 0.1, 0.24]:      # buttons
				tin.ball(0.065, Vector3(0, y, 0.5 if y < 0.2 else 0.46), BRASS, 8)
		else:
			tin.box(Vector3(0.34, 0.12, 0.1), Vector3(0, 0.12, 0.52), RED, 0.03).box(Vector3(0.12, 0.34, 0.1), Vector3(0, 0.12, 0.52), RED, 0.03))
	var head := FoeLook.on_bone(visual, "head")
	piece(who + "_head", head, Vector3(0, 0.42, 0), func(tin: LevelKit, light: LevelKit):
		tin.lathe([[0.0, -0.4, TIN.darkened(0.15)], [0.4, -0.38, TIN.darkened(0.15)], [0.56, -0.2, TIN], [0.6, 0.05, TIN], [0.5, 0.3, TIN], [0.28, 0.46, TIN], [0.0, 0.5, TIN]], 16)
		for side: float in [-1.0, 1.0]:
			tin.ball(0.2, Vector3(side * 0.23, 0.02, 0.5), CREAM, 14, Vector3(1, 1.1, 0.5))
			tin.ball(0.1, Vector3(side * 0.21, 0.0, 0.6), INKY, 12, Vector3(1, 1.2, 0.4))
			light.ball(0.035, Vector3(side * 0.21 + 0.035, 0.05, 0.645), Color.WHITE, 6, Vector3(1, 1, 0.4))
			tin.ball(0.09, Vector3(side * 0.42, -0.16, 0.42), Color("ff9ea8"), 8, Vector3(1, 0.7, 0.4))
			tin.at(Vector3(side * 0.6, 0, 0), Basis(Vector3.BACK, PI / 2)).lathe([[0.0, -0.06, BRASS], [0.14, -0.06, BRASS], [0.14, 0.06, BRASS], [0.0, 0.06, BRASS]], 10).at(Vector3.ZERO)
		for i in 5:      # a smile of rivets
			var a := (i - 2) * 0.24
			tin.ball(0.032, Vector3(sin(a) * 0.36, -0.25 + absf(a) * 0.13, 0.5 + cos(a) * 0.05), INKY, 6))
	if who == "pop":
		piece("funnel", head, Vector3(0.05, 0.86, 0), func(tin: LevelKit, _light: LevelKit):
			tin.lathe([[0.0, 0.0, main], [0.46, 0.0, main], [0.46, 0.07, main.lightened(0.2)], [0.14, 0.38, main], [0.09, 0.66, main], [0.0, 0.66, main]], 14))
	else:
		piece("cap", head, Vector3(0, 0.8, 0), func(tin: LevelKit, _light: LevelKit):
			tin.lathe([[0.0, 0.0, CREAM], [0.42, 0.0, CREAM], [0.5, 0.2, CREAM], [0.4, 0.34, CREAM], [0.0, 0.36, CREAM]], 14)
			tin.box(Vector3(0.24, 0.08, 0.07), Vector3(0, 0.16, 0.47), RED, 0.02).box(Vector3(0.08, 0.24, 0.07), Vector3(0, 0.16, 0.47), RED, 0.02))
	for side in ["l", "r"]:
		piece("hand", FoeLook.on_bone(visual, "handslot." + side), Vector3.ZERO, func(tin: LevelKit, _light: LevelKit):
			tin.ball(0.17, Vector3.ZERO, CREAM, 10))
		piece(who + "_foot", FoeLook.on_bone(visual, "foot." + side), Vector3.ZERO, func(tin: LevelKit, _light: LevelKit):
			tin.ball(0.21, Vector3(0, 0, 0.05), main.darkened(0.2), 10, Vector3(1, 0.8, 1.25)))
	if who == "pop":
		piece("popgun", FoeLook.on_bone(visual, "handslot.r"), Vector3.ZERO, func(tin: LevelKit, _light: LevelKit):
			tin.at(Vector3(0, 0.1, 0), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.0, -0.25, INKY], [0.12, -0.25, Color("a5643f")], [0.12, 0.2, Color("a5643f")], [0.14, 0.22, BRASS], [0.14, 0.72, BRASS], [0.19, 0.86, BRASS], [0.0, 0.86, BRASS]], 12)
			tin.ball(0.13, Vector3(0, 0.88, 0), Color("c98a4e"), 8).at(Vector3.ZERO))
	else:
		piece("oilcan", FoeLook.on_bone(visual, "handslot.r"), Vector3(0, -0.05, 0.1), func(tin: LevelKit, _light: LevelKit):
			tin.lathe([[0.0, 0.0, RED], [0.24, 0.0, RED], [0.24, 0.24, RED], [0.05, 0.42, BRASS], [0.03, 0.72, BRASS], [0.0, 0.72, BRASS]], 12))

## Eyes shut, until somebody winds it up.
func sleep() -> void:
	if handmade("foe_" + who):
		for side in ["l", "r"]:
			_lids.append(FoeLook.part(visual, "foe_helper_lid_" + side, "head", Vector3(0.185 if side == "l" else -0.185, 1.627, 0.50), visual._materials[-1]))
		return
	var head := FoeLook.on_bone(visual, "head")
	for side: float in [-1.0, 1.0]:
		_lids.append(piece("lid", head, Vector3(side * 0.23, 0.44, 0.5), func(tin: LevelKit, _light: LevelKit):
			tin.ball(0.225, Vector3.ZERO, TIN.darkened(0.12), 14, Vector3(1, 1.1, 0.75))
			tin.box(Vector3(0.3, 0.035, 0.05), Vector3(0, -0.06, 0.155), INKY, 0.01)))
