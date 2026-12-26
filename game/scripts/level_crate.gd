class_name LevelCrate
extends StaticBody3D
## A crate, barrel or pot that pops when hit. The host decides when.

const LOOKS := [["props/crate_A_small", 6.6], ["props/barrel", 4.4], ["pot", 1.0]]
## Colour of the splinters, for each of the LOOKS. A world may bring its own ("crate_dust").
const DUST := ["f0a04b", "c98a4e", "ff8a5c"]
var broken := false
var _splinters := Color(DUST[0])

## dressing: the world's dressing script; its crate_mesh(look), if any, replaces the usual look.
func _init(info: Dictionary, dressing: Script = null, dust: Array = DUST) -> void:
	_splinters = Color(dust[info.look])
	position = info.pos
	rotation.y = info.yaw
	var look: Array = LOOKS[info.look]
	var mesh: Mesh
	var handmade: bool = LookParts.crafted and not (dressing and dressing.has_method("crate_mesh"))
	if handmade:
		CraftThings.prop(["crate", "barrel", "pot"][info.look], self)
	elif dressing and dressing.has_method("crate_mesh"):
		look = ["", 1.0]
		mesh = dressing.crate_mesh(info.look)
	elif look[0] == "pot":
		var clay := Color("ff8a5c")
		mesh = LevelKit.new().lathe([[0.26, 0.0, clay], [0.44, 0.22, clay], [0.46, 0.42, Color("fff0d2")], [0.4, 0.58, clay], [0.24, 0.74, clay], [0.32, 0.86, clay.lightened(0.12)], [0.2, 0.86, Color("7a4458")], [0.0, 0.7, Color("7a4458")]], 10).mesh()
	else:
		mesh = LevelKit.model(look[0])
	if not handmade:
		LevelKit.place(self, mesh).scale = Vector3.ONE * look[1]
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.45
	cylinder.height = 1.6
	shape.shape = cylinder
	shape.position.y = 0.8
	add_child(shape)

func smash(instant := false) -> void:
	if broken:
		return
	broken = true
	if not instant:
		Sound.play("hit", global_position)
		Fx.dust(get_parent(), global_position + Vector3.UP * 0.3, _splinters, 12, 0.34)
		Fx.star(get_parent(), global_position + Vector3.UP * 0.6, 1.6, Color("fff0d2"))
	queue_free()
