class_name HudPlate
extends StyleBox
## Panels with some character: a riveted tin sign, a paper tag, a note with pinked edges,
## and a cloth ribbon.

enum Kind { TIN, TAG, NOTE, RIBBON }

var _kind: Kind
var _color: Color

func _init(kind := Kind.TIN, color := HudArt.TIN, pad := Vector2(16, 8)) -> void:
	_kind = kind
	_color = color
	content_margin_left = pad.x + (16.0 if kind == Kind.TAG else 0.0)
	content_margin_right = pad.x
	content_margin_top = pad.y
	content_margin_bottom = pad.y

func _draw(ci: RID, rect: Rect2) -> void:
	HudArt.begin(ci)
	match _kind:
		Kind.TIN: _tin(ci, rect)
		Kind.TAG: _tag(ci, rect)
		Kind.NOTE: _note(ci, rect)
		Kind.RIBBON: _ribbon(ci, rect)
	HudArt.end()

func _tin(ci: RID, r: Rect2) -> void:
	HudArt.enamel(ci, HudArt.rounded(r, 13), _color)
	var gloss := Rect2(r.position + Vector2(5, 4), Vector2(r.size.x - 10, r.size.y * 0.38))
	HudArt.fill(ci, HudArt.rounded(gloss, 8), Color(1, 1, 1, 0.12))
	for x: float in [r.position.x + 12, r.end.x - 12]:
		HudArt.rivet(ci, Vector2(x, r.get_center().y))

func _tag(ci: RID, r: Rect2) -> void:
	var cut := minf(r.size.y * 0.34, 14.0)
	var shape := PackedVector2Array([r.position + Vector2(cut, 0), Vector2(r.end.x, r.position.y), r.end,
		Vector2(r.position.x + cut, r.end.y), Vector2(r.position.x, r.end.y - cut), Vector2(r.position.x, r.position.y + cut)])
	_paper(ci, shape, 3.5, 3.0)
	var hole := Vector2(r.position.x + 12, r.get_center().y)
	HudArt.disc(ci, hole, 5.5, _color.darkened(0.3))
	HudArt.disc(ci, hole, 3.5, UiKit.INK)

func _note(ci: RID, r: Rect2) -> void:
	var teeth := maxi(4, roundi(r.size.x / 14.0)) * 2
	var shape := PackedVector2Array()
	for i in teeth + 1:
		shape.append(Vector2(r.position.x + r.size.x * i / teeth, r.position.y - (5.0 if i % 2 == 1 else 0.0)))
	for i in range(teeth, -1, -1):
		shape.append(Vector2(r.position.x + r.size.x * i / teeth, r.end.y + (5.0 if i % 2 == 1 else 0.0)))
	_paper(ci, shape, 4.0, 4.0)

func _paper(ci: RID, shape: PackedVector2Array, line: float, depth: float) -> void:
	var edge := HudArt.grown(shape, line)
	HudArt.fill(ci, HudArt.moved(edge, Vector2(0, depth)), UiKit.INK)
	HudArt.fill(ci, edge, UiKit.INK)
	HudArt.fill(ci, shape, _color)

func _ribbon(ci: RID, r: Rect2) -> void:
	for side: float in [-1.0, 1.0]:
		var x := r.position.x if side < 0 else r.end.x
		var y := r.position.y + 11
		var tail := PackedVector2Array([Vector2(x - side * 22, y), Vector2(x + side * 34, y), Vector2(x + side * 18, y + r.size.y / 2.0),
			Vector2(x + side * 34, y + r.size.y), Vector2(x - side * 22, y + r.size.y)])
		HudArt.fill(ci, HudArt.grown(tail, 4), UiKit.INK)
		HudArt.fill(ci, tail, _color.darkened(0.25))
	HudArt.enamel(ci, HudArt.rounded(r, 5), _color, 4, 3)
	for y: float in [r.position.y + 7, r.end.y - 7]:      # stitches
		var x := r.position.x + 12
		while x < r.end.x - 16:
			HudArt.fill(ci, HudArt.rounded(Rect2(x, y - 1, 9, 2.2), 1), _color.lightened(0.55))
			x += 16
