class_name DesertGlobeArt
## Sandbox Desert inside the snow globe on the shelf. See LobbyGlobeButton.

static func draw(ci: RID) -> void:
	HudArt.disc(ci, Vector2(17, -19), 9.5, Color("fff0b0"))        # a low sun
	HudArt.disc(ci, Vector2(17, -19), 7.0, Color("ffd45a"))
	_shape(ci, [Vector2(-29, 13), Vector2(29, 13), Vector2(15, 25), Vector2(4, 34), Vector2(-7, 28), Vector2(-20, 23)], "c2683f")
	HudArt.fill(ci, HudArt.ellipse(Vector2(0, 13), 30, 6.5), Color("d99a4e"))
	HudArt.fill(ci, HudArt.ellipse(Vector2(0, 11), 30, 6.5), Color("f6cf86"))
	# A bucket castle: two towers in front of a taller one.
	_tower(ci, Vector2(-7, 9), 9.0, 24.0, "e2a457", "c98644")
	_tower(ci, Vector2(-17, 11), 6.0, 14.0, "eeb468", "c98644")
	_tower(ci, Vector2(3, 11), 6.0, 14.0, "eeb468", "c98644")
	HudArt.fill(ci, HudArt.rounded(Rect2(-10, 1, 6, 9), 3), Color("7a4a3a"))
	_shape(ci, [Vector2(-7.8, -30), Vector2(-6.2, -30), Vector2(-6.2, -16), Vector2(-7.8, -16)], "fff3d9")
	_shape(ci, [Vector2(-6.2, -30), Vector2(4, -26.5), Vector2(-6.2, -23)], "f2694a")
	# A cactus, and a turquoise bucket.
	HudArt.fill(ci, HudArt.rounded(Rect2(20, -8, 5, 18), 2.5), Color("4f9f58"))
	HudArt.fill(ci, HudArt.rounded(Rect2(15.5, -3, 3.4, 7), 1.7), Color("4f9f58"))
	HudArt.fill(ci, HudArt.rounded(Rect2(15.5, 1, 6, 3.2), 1.6), Color("4f9f58"))
	HudArt.disc(ci, Vector2(22.5, -8.5), 2.6, Color("ff8fc0"))
	_shape(ci, [Vector2(9, 6), Vector2(18, 6), Vector2(16.5, 15), Vector2(10.5, 15)], "22a99c")
	HudArt.fill(ci, HudArt.rounded(Rect2(8, 4.6, 11, 2.8), 1.4), Color("8fe6da"))

static func _shape(ci: RID, points: Array, color: String) -> void:
	HudArt.fill(ci, PackedVector2Array(points), Color(color))

## Wider at the foot, with three teeth on top. `foot` is the middle of its bottom edge.
static func _tower(ci: RID, foot: Vector2, wide: float, tall: float, color: String, dark: String) -> void:
	var top := foot - Vector2(0, tall)
	_shape(ci, [foot + Vector2(-wide, 0), foot + Vector2(wide, 0), top + Vector2(wide * 0.78, 0), top + Vector2(-wide * 0.78, 0)], color)
	_shape(ci, [foot + Vector2(wide * 0.45, 0), foot + Vector2(wide, 0), top + Vector2(wide * 0.78, 0), top + Vector2(wide * 0.35, 0)], dark)
	for i in 3:
		HudArt.fill(ci, HudArt.rounded(Rect2(top.x - wide * 0.86 + i * wide * 0.62, top.y - wide * 0.4, wide * 0.46, wide * 0.55), 1.0), Color(color).lightened(0.12))
