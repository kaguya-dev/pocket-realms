class_name CircusGlobeArt
## The Wind-Up Circus inside the snow globe on the shelf. See LobbyGlobeButton.

static func draw(ci: RID) -> void:
	for beam in [[Vector2(-34, -34), 0.55], [Vector2(34, -34), -0.55]]:      # two spotlights
		HudArt.fill(ci, PackedVector2Array([beam[0], beam[0] + Vector2(52, 34).rotated(beam[1] - 0.3 if beam[1] > 0.0 else 2.1), beam[0] + Vector2(40, 48).rotated(beam[1] - 0.3 if beam[1] > 0.0 else 1.6)]), Color("fff0c0", 0.16))
	_shape(ci, [Vector2(-29, 14), Vector2(29, 14), Vector2(15, 26), Vector2(4, 34), Vector2(-7, 28), Vector2(-20, 23)], "6a2c40")
	HudArt.fill(ci, HudArt.ellipse(Vector2(0, 14), 30, 6.5), Color("cc9450"))
	HudArt.fill(ci, HudArt.ellipse(Vector2(0, 12), 30, 6.5), Color("e3b974"))
	# The tent: wall, roof in stripes, a dark way in.
	for i in 7:
		var color := "dc4640" if i % 2 == 0 else "fff0d4"
		var a := -19.0 + i * 38.0 / 7.0
		var b := a + 38.0 / 7.0
		_shape(ci, [Vector2(a, -4), Vector2(b, -4), Vector2(b * 0.96, 12), Vector2(a * 0.96, 12)], color)
		_shape(ci, [Vector2(0, -27), Vector2(b * 1.22, -5), Vector2((a + b) * 0.61, -0.5), Vector2(a * 1.22, -5)], color)
	_shape(ci, [Vector2(-5.5, 12.5), Vector2(0, -3), Vector2(5.5, 12.5)], "3b2140")
	_shape(ci, [Vector2(0, -34), Vector2(9, -31.5), Vector2(0, -29)], "f5b83c")
	_shape(ci, [Vector2(-0.8, -34), Vector2(0.8, -34), Vector2(0.8, -26), Vector2(-0.8, -26)], "fff0d4")
	# A ball in front, and one balloon that got away.
	HudArt.disc(ci, Vector2(17, 12.5), 5.6, Color("2ca59c"))
	_shape(ci, [Vector2(11.6, 11.2), Vector2(22.4, 11.2), Vector2(22.4, 13.8), Vector2(11.6, 13.8)], "fff0d4")
	HudArt.fill(ci, HudArt.ellipse(Vector2(-23, -13), 5.0, 6.0), Color("f083ab"))
	_shape(ci, [Vector2(-23.4, -7), Vector2(-22.6, -7), Vector2(-21.4, 4), Vector2(-22.2, 4)], "fff0d4")

static func _shape(ci: RID, points: Array, color: String) -> void: HudArt.fill(ci, PackedVector2Array(points), Color(color))
