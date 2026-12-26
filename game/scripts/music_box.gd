class_name MusicBox
extends Node3D
## The Music Box on its spot. A seam shows how far it is heard. Between two beats a ring closes in on the box;
## when it arrives, that is the beat: blows that land then hit harder. The rules are in Gadgets.

var _n := {}
var _cls := ""
var _strength := 1.0
var _time := 0.0
var _beat := 0
var _box := Node3D.new()
var _lid: MeshInstance3D
var _key: Node3D
var _closing := MeshInstance3D.new()
var _mat := Toy.flat(Color("fff6df"))

func _init(pos: Vector3, n: Dictionary, cls: String, strength: float) -> void:
	position = pos
	_n = n
	_cls = cls
	_strength = strength

func _ready() -> void:
	add_child(_box)
	LevelKit.place(_box, GadgetFx.made("music_box", func():
		var kit := LevelKit.new()
		kit.box(Vector3(1.0, 0.56, 0.74), Vector3(0, 0.3, 0), Color("ff7eb0"), 0.08)
		kit.box(Vector3(1.08, 0.12, 0.82), Vector3(0, 0.08, 0), Color("8a4a7c"), 0.04)
		return kit.box(Vector3(0.5, 0.2, 0.06), Vector3(0, 0.32, 0.38), Color("ffe39a"), 0.03).mesh()))
	_lid = LevelKit.place(_box, GadgetFx.made("music_lid", func(): return LevelKit.new().box(Vector3(1.0, 0.1, 0.74), Vector3(0, 0.05, 0.37), Color("ffb3d2"), 0.04).mesh()), Vector3(0, 0.58, -0.37))
	_lid.rotation.x = -1.0
	_key = Toy.wind_up_key(Color("ffc53d"))
	_key.position = Vector3(0.82, 0.32, 0)
	_key.rotation.y = -PI / 2
	_box.add_child(_key)
	FriendMark.ring(get_parent(), position, _n.radius, _cls, _long(), _strength)
	_closing.mesh = Fx._once(["music_ring"], func():
		var torus := TorusMesh.new()
		torus.inner_radius = 0.965
		torus.outer_radius = 1.0
		torus.rings = 40
		torus.ring_segments = 4
		return torus)
	_closing.material_override = _mat
	_closing.position.y = 0.12
	_closing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_closing)

func _long() -> float: return _n.beats * _n.every + 0.3

func _process(delta: float) -> void:
	_time += delta
	var part := fmod(_time, _n.every) / float(_n.every)
	if int(_time / _n.every) > _beat:
		_beat = int(_time / _n.every)
		if _beat <= int(_n.beats) and _strength >= 1.0:
			Fx.burst(get_parent(), get_parent().bent(position) + Vector3.UP * 0.9, 0.8, FriendMark.color(_cls))
	var hop := maxf(1.0 - part * 4.0, 0.0) if _beat > 0 else 0.0
	_box.scale = Vector3(1.0 + 0.16 * hop, 1.0 - 0.2 * hop, 1.0 + 0.16 * hop)
	_lid.rotation.x = -1.0 - 0.5 * hop
	_key.rotate_object_local(Vector3.BACK, delta * 5.0)
	var r := lerpf(_n.radius, 0.7, part)
	_closing.scale = Vector3(r, 0.4, r)
	_closing.visible = _beat < int(_n.beats)
	_mat.set_shader_parameter("tint", Color(Color("fff6df"), (0.15 + 0.75 * part * part) * _strength))
	if _time > _long():
		queue_free()
