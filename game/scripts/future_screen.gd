class_name FutureScreen
extends MeshInstance3D
## A little pixel screen that shows a face. Every picture is drawn once and shared.

const FACES := {
	"happy": ["............", "..##....##..", "..##....##..", "..##....##..", "............", "..#......#..", "...######...", "............"],
	"blink": ["............", "............", "............", ".####..####.", "............", "..#......#..", "...######...", "............"],
	"angry": [".#........#.", ".##......##.", "..##....##..", "..##....##..", "............", "...######...", "..#......#..", "............"],
	"grin": [".#........#.", ".###....###.", "..##....##..", "............", ".##########.", ".#.##.##.##.", ".##########.", "............"],
	"aim": ["............", ".####..####.", ".#oo#..#oo#.", ".#oo#..#oo#.", ".####..####.", "............", "....####....", "............"],
	"shock": ["..##....##..", ".#..#..#..#.", ".#..#..#..#.", "..##....##..", "............", "....####....", "....#..#....", "....####...."],
	"dizzy": [".#.#....#.#.", "..#......#..", ".#.#....#.#.", "............", "............", "..##..##..#.", ".#..##..##..", "............"],
	"dead": [".#.#....#.#.", "..#......#..", ".#.#....#.#.", "............", "............", "..########..", "............", "............"],
	"load1": ["............", "..#..##..#..", "............", ".##########.", ".#o.......#.", ".##########.", "............", "............"],
	"load2": ["............", "..#..##..#..", "............", ".##########.", ".#oooo....#.", ".##########.", "............", "............"],
	"load3": ["............", "..#..##..#..", "............", ".##########.", ".#oooooooo#.", ".##########.", "............", "............"],
	"hot": [".....#......", "....##..#...", "...####.##..", "..########..", "..##oo####..", "..#oooo###..", "..#oooo##...", "...####....."],
}
const DOT := 8

static var _drawn := {}

var color := Color("8ff7ff")
var _mat := ShaderMaterial.new()
var _face := ""
var _blink := randf_range(1.0, 4.0)

func _init(size: Vector2, tint: Color, on: CharacterVisual) -> void:
	color = tint
	var quad := QuadMesh.new()
	quad.size = size
	mesh = quad
	_mat.shader = Toy.TOY
	_mat.set_shader_parameter("has_texture", true)
	_mat.set_shader_parameter("rim", 0.0)
	_mat.set_shader_parameter("glow", 0.75)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on._materials.append(_mat)
	show_face("happy")

func show_face(face: String) -> void:
	if face != _face:
		draw_rows(FACES[face])
		_face = face

## Any picture made of rows of dots: # in the screen's colour, o in a hot one.
func draw_rows(rows: Array) -> void:
	_face = ""
	_mat.set_shader_parameter("albedo_tex", _picture(rows, color))

static func _picture(rows: Array, tint: Color) -> ImageTexture:
	var key := [rows, tint]
	if not _drawn.has(key):
		var image := Image.create(rows[0].length() * DOT, rows.size() * DOT, false, Image.FORMAT_RGB8)
		image.fill(Color("1b2350"))
		for y in rows.size():
			for x: int in rows[0].length():
				if rows[y][x] != ".":
					image.fill_rect(Rect2i(x * DOT, y * DOT, DOT - 1, DOT - 1), tint if rows[y][x] == "#" else Color("ff5f8f"))
		image.generate_mipmaps()
		_drawn[key] = ImageTexture.create_from_image(image)
	return _drawn[key]

func _process(delta: float) -> void:
	_blink -= delta
	if _blink < 0.0 and _face in ["happy", "blink"]:
		_blink = 0.13 if _face == "happy" else randf_range(1.5, 4.5)
		show_face("blink" if _face == "happy" else "happy")
