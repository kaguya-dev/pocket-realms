class_name LobbyGlobeButton
extends Button
## A snow globe on the shelf, drawn by hand: one glance tells you which world it is.
## Everything is drawn around the middle of the ball, for a ball of radius 40.

const NIGHT := {"forest": "bfe6ea", "haunted": "5b4a86", "future": "27365f", "frozen": "7fb4e6", "desert": "8fdcd2", "table": "7a3a5c", "library": "1f4a52", "circus": "4a2a5c"}      ## the air inside

const NARROW := 56.0       ## how much of the shelf one takes: six worlds have to fit beside each other
const WIDE := 100.0        ## the picked one

var world_id := ""
var narrow := NARROW
var wide := WIDE
var chosen := false:
	set(value):
		if chosen != value:
			chosen = value
			_grow_to(1.0 if chosen else 0.0)
var locked := false:
	set(value):
		if locked != value:
			locked = value
			queue_redraw()
var fresh := false:        ## something new came with this world
	set(value):
		if fresh != value:
			fresh = value
			queue_redraw()
var _grown := 0.0          ## 0 = waiting on the shelf, 1 = picked

func _init(id: String) -> void:
	world_id = id
	custom_minimum_size = Vector2(NARROW, 124)
	tooltip_text = GameData.world(id).name
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for change: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		change.connect(queue_redraw)
	UiKit.juice(self)

func _grow_to(goal: float) -> void:
	if is_inside_tree():
		create_tween().tween_method(_set_grown, _grown, goal, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_set_grown(goal)

func _set_grown(value: float) -> void:
	_grown = value
	custom_minimum_size.x = lerpf(narrow, wide, clampf(_grown, 0.0, 1.0))
	queue_redraw()

func _enter_tree() -> void: set_meta("ring", 0.0)      # drawn inside its own box

func _draw() -> void:
	var zoom := lerpf(0.8, 1.0, _grown) * minf(size.y / 124.0, 1.0)
	var stand := Vector2(size.x / 2.0, size.y - 5.0)            # where it touches the plank
	var put := Transform2D(0.0, Vector2.ONE * zoom, 0.0, stand - Vector2(0, 58) * zoom)
	draw_set_transform_matrix(put)
	var ci := get_canvas_item()
	var ball := HudArt.ellipse(Vector2.ZERO, 40, 40, 48)
	var base := PackedVector2Array([Vector2(-26, 34), Vector2(26, 34), Vector2(33, 55), Vector2(-33, 55)])
	if has_focus(true):
		for ring in [[9.0, UiKit.INK], [6.5, Color.WHITE]]:
			HudArt.fill(ci, HudArt.grown(ball, ring[0]), ring[1])
			HudArt.fill(ci, HudArt.grown(base, ring[0]), ring[1])
	elif _grown > 0.02:
		HudArt.fill(ci, HudArt.grown(ball, 4.0 + 5.0 * clampf(_grown, 0.0, 1.0)), UiKit.GOLD)
	HudArt.fill(ci, HudArt.grown(base, 3.5), UiKit.INK)
	HudArt.fill(ci, base, Color("e2574c"))
	HudArt.fill(ci, HudArt.rounded(Rect2(-34, 48, 68, 9), 4), UiKit.GOLD)
	HudArt.fill(ci, HudArt.grown(ball, 3.5), UiKit.INK)
	var air := Color(NIGHT.get(world_id, "bfe6ea"))
	HudArt.fill(ci, ball, air)
	HudArt.fill_inside(ci, HudArt.ellipse(Vector2(0, 30), 44, 30), ball, air.lightened(0.22))
	match world_id:
		"haunted": _haunted(ci)
		"future": _future(ci)
		"frozen": _frozen(ci)
		"desert": DesertGlobeArt.draw(ci)
		"table": TableGlobeArt.draw(ci)
		"library": LibraryGlobeArt.draw(ci)
		"circus": CircusGlobeArt.draw(ci)
		_: _forest(ci)
	for i in 9:         # snow
		var a := i * 2.4
		HudArt.disc(ci, Vector2.from_angle(a) * (12.0 + i * 2.6), 1.3, Color(1, 1, 1, 0.8))
	draw_arc(Vector2.ZERO, 33, PI * 1.62, PI * 1.86, 12, Color(1, 1, 1, 0.85), 4.5, true)
	draw_arc(Vector2.ZERO, 33, PI * 1.92, PI * 1.95, 4, Color(1, 1, 1, 0.85), 4.5, true)
	if locked:
		HudArt.fill(ci, ball, Color(UiKit.INK, 0.55))
		LobbyGlyph.paint(self, "lock", Rect2(-21, -22, 42, 42), UiKit.INK)
		LobbyGlyph.paint(self, "lock", Rect2(-17, -19, 34, 34), UiKit.GOLD)
	elif disabled and not chosen:
		HudArt.fill(ci, HudArt.grown(ball, 3.5), Color(UiKit.INK, 0.4))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if fresh:
		var font := UiKit.title_font()
		var word := tr("New")
		var long := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL).x
		var slip := Rect2(size.x / 2.0 - long / 2.0 - 6.0, 0, long + 12.0, 22)
		draw_style_box(UiKit.block(UiKit.CORAL, 9, 0, 3), slip)
		draw_string_outline(font, Vector2(slip.position.x + 6.0, 16), word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL, 5, UiKit.INK)
		draw_string(font, Vector2(slip.position.x + 6.0, 16), word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL, Color.WHITE)

func _shape(ci: RID, points: Array, color: String) -> void:
	HudArt.fill(ci, PackedVector2Array(points), Color(color))

func _island(ci: RID, grass: String, soil: String) -> void:
	_shape(ci, [Vector2(-29, 13), Vector2(29, 13), Vector2(15, 25), Vector2(4, 34), Vector2(-7, 28), Vector2(-20, 23)], soil)
	HudArt.fill(ci, HudArt.ellipse(Vector2(0, 13), 30, 6.5), Color(grass).darkened(0.18))
	HudArt.fill(ci, HudArt.ellipse(Vector2(0, 11), 30, 6.5), Color(grass))

func _forest(ci: RID) -> void:
	_island(ci, "8fd14f", "a8653a")
	for tree in [[-12.0, 9.0, 11.0, "4fae5b"], [10.0, 9.0, 9.0, "ff9ecb"]]:
		_shape(ci, [Vector2(tree[0] - 2, tree[1] - 12), Vector2(tree[0] + 2, tree[1] - 12), Vector2(tree[0] + 3, tree[1] + 3), Vector2(tree[0] - 3, tree[1] + 3)], "8a4b2f")
		HudArt.disc(ci, Vector2(tree[0], tree[1] - 17), tree[2], Color(tree[3]))
		HudArt.disc(ci, Vector2(tree[0] - 2.5, tree[1] - 20), tree[2] * 0.55, Color(tree[3]).lightened(0.25))
	_shape(ci, [Vector2(-1.5, 6), Vector2(1.5, 6), Vector2(2, 13), Vector2(-2, 13)], "fff3d9")
	HudArt.fill(ci, HudArt.pie(Vector2(0, 7), 5.0, 0.25), Color("ff6b52"))
	HudArt.fill(ci, HudArt.moved(HudArt.pie(Vector2.ZERO, 5.0, 0.25), Vector2(0, 7), 1.0, -PI / 2), Color("ff6b52"))

func _haunted(ci: RID) -> void:
	HudArt.disc(ci, Vector2(14, -18), 10, Color("ffe9a8"))
	HudArt.disc(ci, Vector2(18, -21), 9, Color("5b4a86"))
	_island(ci, "7d8f5a", "4a3657")
	var bark := Color("2e2140")
	draw_line(Vector2(-17, 12), Vector2(-15, -12), bark, 4.5, true)      # a bare tree
	for twig in [[Vector2(-16, -2), Vector2(-26, -12)], [Vector2(-15, -8), Vector2(-6, -18)], [Vector2(-15, -11), Vector2(-19, -22)], [Vector2(-22, -8), Vector2(-28, -7)]]:
		draw_line(twig[0], twig[1], bark, 2.6, true)
	for side in [[-6.0, "e06f1f"], [6.0, "e06f1f"], [0.0, "ff8f2e"]]:      # the pumpkin
		HudArt.fill(ci, HudArt.ellipse(Vector2(9 + side[0], 4), 8.5, 9.5), Color(side[1]))
	draw_line(Vector2(9, -5), Vector2(11, -10), Color("5c8a3a"), 3.5, true)
	var glow := "ffe45e"
	_shape(ci, [Vector2(2, 3), Vector2(5, -2), Vector2(8, 3)], glow)
	_shape(ci, [Vector2(10, 3), Vector2(13, -2), Vector2(16, 3)], glow)
	_shape(ci, [Vector2(1.5, 6), Vector2(16.5, 6), Vector2(13, 10.5), Vector2(5, 10.5)], glow)

func _future(ci: RID) -> void:
	_island(ci, "46c6c9", "6a5fa8")
	for tower in [[-24.0, -6.0, 10.0, "8f7fe0"], [14.0, -1.0, 10.0, "8f7fe0"], [-15.0, -15.0, 9.0, "b9a8ff"]]:
		HudArt.fill(ci, HudArt.rounded(Rect2(tower[0], tower[1], tower[2], 14.0 - tower[1]), 3), Color(tower[3]))
		for y in range(int(tower[1]) + 5, 8, 5):
			HudArt.fill(ci, HudArt.rounded(Rect2(tower[0] + 2.5, y, tower[2] - 5.0, 2.2), 1), Color("7dfff0"))
	_shape(ci, [Vector2(-1, 1), Vector2(-5, 12), Vector2(1, 9), Vector2(9, 9), Vector2(15, 12), Vector2(11, 1)], "ff5fa8")      # the rocket
	_shape(ci, [Vector2(1, 9), Vector2(9, 9), Vector2(5, 17)], "ffc53d")
	HudArt.fill(ci, HudArt.ellipse(Vector2(5, -7), 7, 18), Color("fff3d9"))
	HudArt.fill_inside(ci, HudArt.ellipse(Vector2(5, -7), 7, 18), PackedVector2Array([Vector2(-5, -30), Vector2(15, -30), Vector2(15, -16), Vector2(-5, -16)]), Color("ff5fa8"))
	HudArt.disc(ci, Vector2(5, -8), 4.2, UiKit.INK)
	HudArt.disc(ci, Vector2(5, -8), 2.8, Color("7dfff0"))

## The ice palace, a lit door, a fir and the key that winds the box.
func _frozen(ci: RID) -> void:
	_island(ci, "f4f9ff", "5f86c8")
	for ring in [[Vector2(22, -3), 4.6], [Vector2(22, 6), 4.6]]:
		HudArt.disc(ci, ring[0], ring[1], Color("ffc861"))
		HudArt.disc(ci, ring[0], 2.0, Color("7fb4e6"))
	for tower in [[-15.0, -7.0, 8.0, "9adcf8"], [9.0, -7.0, 8.0, "9adcf8"], [-7.0, -13.0, 16.0, "cdeffd"]]:
		HudArt.fill(ci, HudArt.rounded(Rect2(tower[0], tower[1], tower[2], 18.0 - tower[1] - 5.0), 1.5), Color(tower[3]))
	for roof in [[-11.0, -7.0, 6.5, 13.0, "c8425e"], [13.0, -7.0, 6.5, 13.0, "c8425e"], [1.0, -13.0, 10.0, 17.0, "3f5296"]]:
		var tip := Vector2(roof[0], roof[1] - roof[3])
		_shape(ci, [Vector2(roof[0] - roof[2], roof[1] + 1), tip, Vector2(roof[0] + roof[2], roof[1] + 1)], roof[4])
		_shape(ci, [tip.lerp(Vector2(roof[0] - roof[2], roof[1] + 1), 0.5), tip, tip.lerp(Vector2(roof[0] + roof[2], roof[1] + 1), 0.5)], "ffffff")
	HudArt.disc(ci, Vector2(1, -30), 2.4, Color("ffc861"))
	HudArt.fill(ci, HudArt.rounded(Rect2(-3.5, 1, 9, 12), 4), Color("ffc861"))
	HudArt.fill(ci, HudArt.rounded(Rect2(-1.5, 3.5, 5, 9.5), 2.5), Color("fff0b8"))
	for y: float in [6.0, 0.0, -6.0]:
		var wide := 5.0 + y * 0.45 + 2.5
		_shape(ci, [Vector2(-22 - wide, y + 6), Vector2(-22, y - 5), Vector2(-22 + wide, y + 6)], "3f8f92")
		_shape(ci, [Vector2(-22 - wide * 0.45, y), Vector2(-22, y - 5), Vector2(-22 + wide * 0.45, y)], "ffffff")
