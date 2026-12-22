class_name Portrait
extends Control
## A round portrait of a hero, photographed once. The ring around it refills as the dodge winds up.

const EVERY := 0.05      ## seconds between pictures; an idle face needs no more
var ring := 1.0
var down := false:            ## wound down: grey, and the ring shows the rescue instead
	set(value):
		down = value
		_face.material.set_shader_parameter("down", 1.0 if value else 0.0)
var _face := TextureRect.new()
var _color: Color
var _view := SubViewport.new()
var _wait := randf() * EVERY      # so several portraits take turns

func _init(loadout: Dictionary, color: Color, size_px: float) -> void:
	_color = color
	custom_minimum_size = Vector2.ONE * size_px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.size = Vector2i(160, 160)
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	var visual := CharacterVisual.new()
	_view.add_child(visual)
	visual.setup_hero(loadout, 0.0)
	visual.loop("Idle")
	visual.rotation.y = 0.35
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 35, 0)
	sun.light_color = Color("fff0d0")
	_view.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 28
	cam.position = Vector3(0, 1.72, 3.9)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b0a4f0")
	env.ambient_light_energy = 0.7
	cam.environment = env
	_view.add_child(cam)
	_face.texture = _view.get_texture()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(size_px * 0.09))
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.material = ShaderMaterial.new()
	_face.material.shader = preload("res://shaders/hud_portrait.gdshader")
	add_child(_face)
	_settle(visual)

## A second small 3D view costs real time every frame, so the picture stops once the pose is right.
func _settle(visual: CharacterVisual) -> void:
	await ready
	for i in 3:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	visual.process_mode = Node.PROCESS_MODE_DISABLED

func _process(delta: float) -> void:
	queue_redraw()
	_wait -= delta
	if _wait <= 0.0 and is_visible_in_tree():
		_wait = EVERY
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw() -> void:
	var c := size / 2
	var r := minf(size.x, size.y) / 2
	draw_circle(c + Vector2(0, r * 0.07), r * 1.02, UiKit.INK, true, -1, true)
	draw_circle(c, r * 0.96, _color.darkened(0.55), true, -1, true)
	if ring > 0.02:
		draw_arc(c, r * 0.88, -PI / 2, -PI / 2 + TAU * ring, 48, UiKit.GOLD if down else _color, r * 0.15, true)
	draw_circle(c, r * 0.81, UiKit.INK, true, -1, true)
	draw_circle(c, r * 0.76, (Color("9a8fb0") if down else _color.lightened(0.55)), true, -1, true)
