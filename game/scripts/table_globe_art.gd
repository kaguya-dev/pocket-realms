class_name TableGlobeArt
## Dicey Heights inside the snow globe on the shelf. See LobbyGlobeButton.

static func draw(ci: RID) -> void:
	HudArt.disc(ci, Vector2(-16, -21), 9.0, Color("ffc070"))       # the lamp
	HudArt.disc(ci, Vector2(-16, -21), 6.5, Color("fff0c8"))
	_shape(ci, [Vector2(-29, 13), Vector2(29, 13), Vector2(15, 25), Vector2(4, 34), Vector2(-7, 28), Vector2(-20, 23)], "6b3f30")
	HudArt.fill(ci, HudArt.ellipse(Vector2(0, 13), 30, 6.5), Color("3f7f5a"))
	HudArt.fill(ci, HudArt.ellipse(Vector2(0, 11), 30, 6.5), Color("5aa57c"))
	# Squares, in perspective.
	for row in 3:
		for i in 5:
			if (row + i) % 2 == 0:
				var y := 7.0 + row * 3.0
				var a := (i - 2.5) * (7.0 + row)
				var b := (i - 2.5) * (8.0 + row)
				_shape(ci, [Vector2(a, y), Vector2(a + 7.0 + row, y), Vector2(b + 8.0 + row, y + 3.0), Vector2(b, y + 3.0)], "a8dcb4")
	# A pawn in front of a card, and a die beside them.
	_shape(ci, [Vector2(-3, -25), Vector2(14, -21), Vector2(8, 8), Vector2(-9, 4)], "3f5f94")
	_shape(ci, [Vector2(-1.2, -22.6), Vector2(11.4, -19.6), Vector2(6.4, 5.4), Vector2(-6.4, 2.2)], "fff2d8")
	HudArt.disc(ci, Vector2(3.0, -9), 4.6, Color("e8b04a"))
	_shape(ci, [Vector2(-20, 12), Vector2(-5, 12), Vector2(-9.5, 3), Vector2(-10.5, -5), Vector2(-14.5, -5), Vector2(-15.5, 3)], "8a4a86")
	HudArt.fill(ci, HudArt.ellipse(Vector2(-12.5, 12), 7.6, 2.4), Color("8a4a86"))
	HudArt.disc(ci, Vector2(-12.5, -8), 5.4, Color("a866a4"))
	_shape(ci, [Vector2(9, 0), Vector2(17, -4), Vector2(26, -1), Vector2(18, 3.4)], "ffffff")
	_shape(ci, [Vector2(9, 0), Vector2(18, 3.4), Vector2(18, 14), Vector2(9.6, 10)], "f3e2ba")
	_shape(ci, [Vector2(18, 3.4), Vector2(26, -1), Vector2(25.4, 9), Vector2(18, 14)], "d9c498")
	HudArt.disc(ci, Vector2(17.5, -0.4), 1.7, Color("3b2140"))
	for dot in [Vector2(11.4, 3.4), Vector2(13.7, 7.2), Vector2(16, 11), Vector2(20, 9.6), Vector2(23.4, 3.2)]:
		HudArt.disc(ci, dot, 1.35, Color("3b2140"))

static func _shape(ci: RID, points: Array, color: String) -> void:
	HudArt.fill(ci, PackedVector2Array(points), Color(color))
