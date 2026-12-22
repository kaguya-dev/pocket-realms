class_name Portrait
extends Control
## A round, live portrait of a hero. The ring around it refills as the dodge winds up.

var ring := 1.0
var _color: Color
var _view := SubViewport.new()

func _init(hero_index: int, color: Color, size_px: float) -> void:
	_color = color
	custom_minimum_size = Vector2.ONE * size_px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.size = Vector2i(160, 160)
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	var hero: Dictionary = GameData.heroes()[hero_index]
	var visual := CharacterVisual.new()
	_view.add_child(visual)
	visual.setup(hero.scene, hero.show, Color.WHITE, 0.0)
	visual.loop("Idle")
	visual.rotation.y = 0.35
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 35, 0)
	sun.light_color = Color("fff0d0")
	_view.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 28
	cam.position = Vector3(0, 1.75, 4.6)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b0a4f0")
	env.ambient_light_energy = 0.7
	cam.environment = env
	_view.add_child(cam)
	var face := TextureRect.new()
	face.texture = _view.get_texture()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(size_px * 0.09))
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.material = ShaderMaterial.new()
	face.material.shader = preload("res://shaders/circle.gdshader")
	add_child(face)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var c := size / 2
	var r := minf(size.x, size.y) / 2
	draw_circle(c + Vector2(0, r * 0.07), r * 1.02, UiKit.INK, true, -1, true)
	draw_circle(c, r * 0.96, _color.darkened(0.55), true, -1, true)
	if ring > 0.02:
		draw_arc(c, r * 0.88, -PI / 2, -PI / 2 + TAU * ring, 48, _color, r * 0.15, true)
	draw_circle(c, r * 0.81, UiKit.INK, true, -1, true)
	draw_circle(c, r * 0.76, _color.lightened(0.55), true, -1, true)
