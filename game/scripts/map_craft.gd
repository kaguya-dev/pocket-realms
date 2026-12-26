class_name MapCraft
extends Resource
## The sculpted pieces of one big ride (tools/craft/sets/rides_new.py, packed by tools/craft/pack_rides.py and
## dev/map_pack.tscn), as finished meshes. A ride is only read from disk when somebody rides in it.

const FOLDER := "res://assets/craft/rides/"

@export var meshes := {}       ## piece -> ArrayMesh

static var _rides := {}        ## id -> MapCraft, or null for one nobody has sculpted
static var _paint: ShaderMaterial

static func ride(id: String) -> MapCraft:
	if not _rides.has(id):
		var path := FOLDER + id.validate_filename() + ".res"
		_rides[id] = load(path) if ResourceLoader.exists(path) else null
	return _rides[id]

## Wood, brass, paper and the ink line around them: one material for all rides.
static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://shaders/craft_both.gdshader")
		_paint.set_shader_parameter("stuffs", load("res://assets/craft/stuffs.png"))
		_paint.set_shader_parameter("pictures", load("res://assets/craft/pictures.png"))
		_paint.set_shader_parameter("flash", Color(1, 1, 1, 0))
		_paint.set_shader_parameter("bend", 0.0)
		var line := ShaderMaterial.new()
		line.shader = load("res://shaders/craft_ink.gdshader")
		line.set_shader_parameter("width", 0.02)
		line.set_shader_parameter("bend", 0.0)
		line.set_shader_parameter("dyes", LookPlan.palette())
		_paint.next_pass = line
	return _paint
