class_name LibraryGlobeArt
## The Whispering Stacks inside the snow globe on the shelf. See LobbyGlobeButton.

static func draw(ci: RID) -> void:
	for ring in [[15.0, "2f6a62"], [10.0, "5f9a78"]]:                 # lamplight
		HudArt.disc(ci, Vector2(15, -19), ring[0], Color(ring[1]))
	# The island is a stack of three books.
	for book in [[-24.0, 25.0, 46.0, 8.0, "35568c"], [-29.0, 17.0, 56.0, 9.0, "2f8088"], [-32.0, 9.0, 63.0, 9.0, "2f7a62"]]:
		HudArt.fill(ci, HudArt.rounded(Rect2(book[0], book[1], book[2], book[3]), 2.5), Color(book[4]))
		HudArt.fill(ci, HudArt.rounded(Rect2(book[0] + 5.0, book[1] + 2.2, book[2] - 4.0, book[3] - 4.4), 1), Color("f6ead0"))
		HudArt.fill(ci, HudArt.rounded(Rect2(book[0] + 5.0, book[1] + 3.8, book[2] - 4.0, 0.9), 0.4), Color("dcc89c"))
	# An open book with a bookmark, and a lamp beside it.
	_shape(ci, [Vector2(-28, 7), Vector2(-26, -11), Vector2(-9, -7), Vector2(8, -11), Vector2(10, 7), Vector2(-9, 11)], "35568c")
	_shape(ci, [Vector2(-25, 4), Vector2(-24, -13), Vector2(-15, -14), Vector2(-9, -9), Vector2(-9, 8), Vector2(-15, 3)], "fff6e0")
	_shape(ci, [Vector2(7, 4), Vector2(6, -13), Vector2(-3, -14), Vector2(-9, -9), Vector2(-9, 8), Vector2(-3, 3)], "eddcb4")
	for y: float in [-9.0, -5.0, -1.0]:
		_shape(ci, [Vector2(-22, y), Vector2(-15, y - 1), Vector2(-12, y + 1.5), Vector2(-12, y + 3), Vector2(-15, y + 0.6), Vector2(-22, y + 1.5)], "7f98b8")
	HudArt.fill(ci, HudArt.moved(_star(5.2), Vector2(-1, -5), 1.0, 0.1), Color("e8b04a"))
	HudArt.fill(ci, HudArt.rounded(Rect2(17, 7, 12, 3), 1.5), Color("e8b04a"))
	HudArt.fill(ci, HudArt.rounded(Rect2(21.8, -14, 2.4, 22), 1), Color("e8b04a"))
	HudArt.disc(ci, Vector2(23, -14), 4.0, Color("fff0c0"))
	_shape(ci, [Vector2(13, -13), Vector2(18, -24), Vector2(28, -24), Vector2(33, -13)], "4fae8c")

static func _star(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 10:
		out.append(Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * r * (1.0 if i % 2 == 0 else 0.45))
	return out

static func _shape(ci: RID, points: Array, color: String) -> void:
	HudArt.fill(ci, PackedVector2Array(points), Color(color))
