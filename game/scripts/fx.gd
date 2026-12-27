class_name Fx
## Short-lived visual effects. Purely cosmetic: nothing here affects gameplay.

const WORDS := ["BOP!", "BONK!", "POW!", "CLONK!", "WHACK!"]
const INK := Color("3b2140")

static var _meshes := {}     ## shapes stay the same, so they are built once

static func _once(key: Array, build: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = build.call()
	return _meshes[key]

static func slash(owner: Node3D, yaw: float, reach: float, arc_deg: float, reverse: bool, delay: float, heavy: bool) -> void:
	# A fat tapered swoosh with an ink edge, like a brush stroke.
	var fill := Color("ffc53d") if heavy else Color("fff6df")
	var root := Node3D.new()
	root.position.y = 0.95
	owner.add_child(root)
	var mats: Array[ShaderMaterial] = []
	for layer in [[INK, 0.09, 0.0], [fill, 0.0, 0.02]]:
		var mesh := MeshInstance3D.new()
		mesh.mesh = _once(["slash", reach, arc_deg, reverse, layer[1]], _slash_mesh.bind(reach, arc_deg, reverse, layer[1], layer[2]))
		var mat := Toy.flat(layer[0])
		mat.render_priority = 1 if layer[2] > 0 else 0
		mats.append(mat)
		mesh.material_override = mat
		root.add_child(mesh)
	root.visible = false
	var sweep := -0.8 if reverse else 0.8
	root.rotation.y = yaw - sweep
	var tw := root.create_tween()
	tw.tween_interval(delay * 0.6)
	tw.tween_callback(root.show)
	tw.tween_property(root, "rotation:y", yaw + sweep * 0.15, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(a: float):
		for m in mats:
			m.set_shader_parameter("tint", Color(m.get_shader_parameter("tint"), a)), 1.0, 0.0, 0.12)
	tw.tween_callback(root.queue_free)

static func _slash_mesh(reach: float, arc_deg: float, reverse: bool, extra: float, lift: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 24
	for i in steps:
		var quad := []
		for t: float in [float(i) / steps, float(i + 1) / steps]:
			var a: float = (t - 0.5) * deg_to_rad(arc_deg) * (-1.0 if reverse else 1.0)
			var dir := Vector3(sin(a), 0, cos(a))
			var half: float = pow(sin(clampf(t * 0.93, 0.0, 1.0) * PI), 0.8) * lerpf(0.2, 0.5, t) + extra
			quad.append(dir * (reach * 0.8 - half) + Vector3.UP * lift)
			quad.append(dir * (reach * 0.8 + half) + Vector3.UP * lift)
		for k: int in [0, 1, 2, 2, 1, 3]:
			st.set_color(Color.WHITE)
			st.add_vertex(quad[k])
	return st.commit()

static var _shrink: Curve

static func dust(parent: Node, pos: Vector3, color := Color("fff0d2"), amount := 10, size := 0.34) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = maxi(ceili(amount * Settings.get_value("effects")), 1)
	p.lifetime = 0.55
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0, -3, 0)
	p.damping_min = 4.0
	p.damping_max = 6.0
	if _shrink == null:
		_shrink = Curve.new()
		_shrink.add_point(Vector2(0, 0.6))
		_shrink.add_point(Vector2(0.2, 1))
		_shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = _shrink
	p.scale_amount_min = 0.5
	p.mesh = _once(["ball", size * 0.5, color], ball.bind(size * 0.5, Toy.solid(color)))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos + Vector3.UP * 0.2
	p.emitting = true
	p.finished.connect(p.queue_free)

const FILM := preload("res://shaders/soap_bubble.gdshader")

## The soap bubble around somebody who can't be hurt. It stands behind them, so they keep their own colours; hidden until it is needed.
static func film(on: Node3D, size: float, up: float, color: Color, behind: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _once(["film"], func(): return QuadMesh.new())
	var mat := ShaderMaterial.new()
	mat.shader = FILM
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("behind", behind)
	mat.set_shader_parameter("film", color)
	node.material_override = mat
	node.extra_cull_margin = size + behind
	node.position.y = up
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	on.add_child(node)
	return node

static func ball(radius: float, material: Material) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 10
	m.rings = 5
	m.material = material
	return m

## The star of a blow or a blast: half see-through, under life bars and numbers. From one toy at most BURSTS at a time,
## and never right on top of it, or a crowd and you yourself would vanish under them.
const BURSTS := 3
const TOGETHER := 140               ## milliseconds: what lands within them is one blow
static var _bursts := {}

static func burst(parent: Node, pos: Vector3, size: float, color: Color, from: Node3D = null) -> void:
	if from:
		var now := Time.get_ticks_msec()
		var last: Array = _bursts.get(from.name, [0, 0])
		if now - last[0] > TOGETHER: last = [now, 0]
		last[1] += 1
		_bursts[from.name] = last
		if last[1] > BURSTS: return
		var away := (pos - from.global_position) * Vector3(1, 0, 1)
		pos += away.normalized() * clampf(1.5 - away.length(), 0.0, 0.8)
	star(parent, pos, size, color, 0.5)

static func star(parent: Node, pos: Vector3, size: float, color: Color, strength := 1.0) -> void:
	size = minf(size, lerpf(1.6, size, float(Settings.get_value("flashes"))))      # no big bursts of light for eyes they hurt
	if Cinema.is_on():      # its camera is close, and a star would hide what it is about
		size *= 0.2
	var node := MeshInstance3D.new()
	node.mesh = _once(["star"], func(): return QuadMesh.new())
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/star.gdshader")
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("points", float(randi_range(7, 10)))
	mat.set_shader_parameter("strength", strength)
	mat.render_priority = -1 if strength < 1.0 else 0
	node.material_override = mat
	node.scale = Vector3.ONE * size * 0.4
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.global_position = pos
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * size, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.05)
	tw.tween_property(node, "scale", Vector3.ONE * 0.01, 0.1)
	tw.tween_callback(node.queue_free)

static func pop_text(parent: Node, pos: Vector3, text: String, color: Color, size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = UiKit.title_font()
	label.modulate = color
	label.outline_modulate = INK
	label.font_size = size
	label.outline_size = int(size * 0.32)
	label.pixel_size = 0.0085
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 5
	label.outline_render_priority = 4
	parent.add_child(label)
	if size >= 120:
		pos.y -= _too_high(label, pos + Vector3.UP * 3.1)
	label.global_position = pos + Vector3(randf_range(-0.5, 0.5), 2.0, randf_range(-0.5, 0.5))
	label.scale = Vector3.ONE * 0.2
	var top := label.global_position.y + 1.1
	var tw := label.create_tween()
	tw.tween_property(label, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(label, "global_position:y", top, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.12)
	tw.tween_property(label, "scale", Vector3.ONE * 0.01, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(label.queue_free)

## How far a boss's big words must come down to stay clear of its health bar at the top of the screen.
static func _too_high(node: Node3D, at: Vector3) -> float:
	var camera := node.get_viewport().get_camera_3d()
	var down := 0.0
	if camera and not camera.is_position_behind(at):
		var highest := node.get_viewport().get_visible_rect().size.y * 0.19
		while down < 5.0 and camera.unproject_position(at + Vector3.DOWN * down).y < highest:
			down += 0.25
	return down

## A broken toy loses its key.
static func key_pop(parent: Node, pos: Vector3, color: Color) -> void:
	var key := Toy.wind_up_key(color)
	parent.add_child(key)
	key.global_position = pos + Vector3.UP
	key.scale = Vector3.ONE * 1.3
	var land := pos + Vector3(randf_range(-1.5, 1.5), 0.2, randf_range(-1.5, 1.5))
	var tw := key.create_tween()
	tw.tween_property(key, "global_position:y", pos.y + 3.2, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(key, "global_position:y", land.y, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_property(key, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(key.queue_free)
	var side := key.create_tween().set_parallel()
	side.tween_property(key, "global_position:x", land.x, 0.7)
	side.tween_property(key, "global_position:z", land.z, 0.7)
	side.tween_property(key, "rotation", Vector3(9, 5, 7), 0.7)

## A flat ring that grows along the ground: shockwaves and landing blasts.
static func ring(parent: Node, pos: Vector3, radius: float, color: Color) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _once(["ring"], func():
		var torus := TorusMesh.new()
		torus.inner_radius = 0.86
		torus.outer_radius = 1.0
		torus.rings = 40
		torus.ring_segments = 6
		return torus)
	var mat := Toy.flat(color)
	node.material_override = mat
	node.scale = Vector3(0.2, 0.3, 0.2)
	parent.add_child(node)
	node.global_position = pos * Vector3(1, 0, 1) + Vector3.UP * (pos.y * 0.0 + 0.15)
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3(radius, 0.3, radius), 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(a: float): mat.set_shader_parameter("tint", Color(color, a)), 1.0, 0.0, 0.2)
	tw.tween_callback(node.queue_free)

## One small ball that shrinks away, for trails.
static func puff(parent: Node, pos: Vector3, color: Color, size: float) -> void:
	if randf() > Settings.get_value("effects"):
		return
	var node := MeshInstance3D.new()
	node.mesh = _once(["puff", size, color], ball.bind(size, Toy.shared_flat(color)))
	parent.add_child(node)
	node.global_position = pos
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * 0.05, 0.3)
	tw.tween_callback(node.queue_free)

static func sparkle(parent: Node, pos: Vector3, color: Color) -> void:
	dust(parent, pos + Vector3.UP * 0.6, color, 8, 0.2)
