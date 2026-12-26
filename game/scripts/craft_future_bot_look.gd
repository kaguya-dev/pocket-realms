extends "res://scripts/future_bot_look.gd"
## Blip, handmade: a cardboard box on his head, a tin round his belly, hoses for arms and legs. All of it is one mesh on the
## skeleton's bones; only his face is a screen of its own. Without the sculpted one he is the old Blip.

const BODY_PIECE := "foe_f_bot"

func _build() -> void:
	if not (LookParts.crafted and CraftThings.has(BODY_PIECE)):
		super()
		return
	waddles = 1.0
	visual._materials.append(CraftThings.wear([BODY_PIECE], visual.find_child("Skeleton3D", true, false)))
	screen = FutureScreen.new(Vector2(0.9, 0.62), Color("8ff7ff"), visual)
	screen.position = Vector3(0, 0.42, 0.485)
	FoeLook.on_bone(visual, "head").add_child(screen)
