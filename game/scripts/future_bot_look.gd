extends FutureToy
## Blip's body rides on the skeleton's bones, so it walks, swings and falls over like one.

const BODY := Color("35c9c0")

func _build() -> void:
	waddles = 1.0
	var chest := FoeLook.on_bone(visual, "chest")
	piece("chest", chest, Vector3(0, -0.16, 0), func(plastic: LevelKit, light: LevelKit):
		plastic.lathe([[0.0, -0.34, DARK], [0.3, -0.34, DARK], [0.36, -0.24, BODY], [0.42, 0.12, BODY], [0.34, 0.26, BODY.lightened(0.15)], [0.0, 0.3, BODY]], 14)
		plastic.lathe([[0.43, -0.2, CREAM], [0.45, -0.12, CREAM], [0.44, -0.06, CREAM]], 14)
		light.box(Vector3(0.24, 0.13, 0.08), Vector3(0, 0.05, 0.4), YELLOW, 0.02))
	var head := FoeLook.on_bone(visual, "head")
	piece("head", head, Vector3(0, 0.42, 0.02), func(plastic: LevelKit, light: LevelKit):
		plastic.box(Vector3(1.16, 0.88, 0.8), Vector3.ZERO, CREAM, 0.14)
		plastic.box(Vector3(1.0, 0.72, 0.1), Vector3(0, 0, 0.4), DARK, 0.04)
		for side: float in [-1.0, 1.0]:
			plastic.at(Vector3(side * 0.6, 0, 0), Basis(Vector3.BACK, PI / 2)).lathe([[0.0, -0.1, BODY], [0.2, -0.1, BODY], [0.2, 0.1, BODY], [0.0, 0.1, BODY]], 12)
		plastic.at(Vector3.ZERO).post(0.035, 0.42, Vector3(0, 0.42, 0), DARK, 6)
		light.ball(0.13, Vector3(0, 0.88, 0), HOT, 10))
	screen = FutureScreen.new(Vector2(0.9, 0.62), Color("8ff7ff"), visual)
	screen.position = Vector3(0, 0.42, 0.485)
	head.add_child(screen)
	for side in ["l", "r"]:
		piece("hand", FoeLook.on_bone(visual, "handslot." + side), Vector3.ZERO, func(plastic: LevelKit, _light: LevelKit):
			plastic.ball(0.19, Vector3.ZERO, BODY, 10))
		piece("foot", FoeLook.on_bone(visual, "foot." + side), Vector3.ZERO, func(plastic: LevelKit, _light: LevelKit):
			plastic.ball(0.2, Vector3.ZERO, DARK.lightened(0.1), 10))
