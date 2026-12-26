class_name UltPuppet
## The Shadow Puppet's ultimates: theatre. Paper shadows, a curtain with cuts of light, strings from above.

const DUSK := Color("4b3a78")
const VELVET := Color("7a4fc4")
const LIGHT := Color("e9dcff")

static func show(id: String, world: Node, player: Player, pos: Vector3) -> void:
	match id:
		"puppet":
			player.visual.once("Spellcast_Raise", 0.9)
			for side: float in [-1.0, 1.0]:
				UltProp.put(Paper.new(), world, player, "puppet", pos, 8.5).set("side", side)
		"puppet_curtain": UltProp.put(Curtain.new(), world, player, "puppet", pos, 2.4)
		"puppet_strings":
			player.visual.once("Spellcast_Long", 1.0)
			UltProp.put(Handle.new(), world, player, "puppet", pos, 4.5)
			FriendMark.ring(world, pos, Ultimates.STRINGS, "puppet", 1.4, 1.0 if player.is_local else FriendMark.FRIEND)

## One cut of the Final Curtain: a thread of light through everybody on the way.
static func cut(world: Node, id: int, from: Vector3, at: Vector3) -> void:
	for node in world.get_tree().get_nodes_in_group("ult_curtain"):
		if node.player == world.players.get(id):
			node.cut(from, at)

## A dark toy made of paper: flat, on a stick, and always turned to the audience.
static func paper(player: Player, parent: Node3D) -> CharacterVisual:
	var sheet := Node3D.new()
	sheet.rotation.y = GameCamera.YAW
	sheet.scale = Vector3(1.0, 1.0, 0.06)
	parent.add_child(sheet)
	var visual := CharacterVisual.new()
	sheet.add_child(visual)
	visual.setup_hero(Net.players[player.id].loadout)
	var dark: ShaderMaterial = Toy.solid(DUSK, 0.0).duplicate()
	dark.set_shader_parameter("glow", 0.25)
	var edge := ShaderMaterial.new()
	edge.shader = preload("res://shaders/paper_edge.gdshader")
	dark.next_pass = edge
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = dark
	visual.loop("Idle")
	return visual

## Your shadow, cut out of paper. It unfolds like a card, plays every move with you, and takes a bow.
class Paper extends UltProp:
	var side := 1.0
	var _visual: CharacterVisual
	var _sheet: Node3D
	func build() -> void:
		_visual = UltPuppet.paper(player, self)
		_sheet = _visual.get_parent()
		var stick := add("paper stick", _stick)
		stick.rotation.y = GameCamera.YAW
	static func _stick(kit: LevelKit) -> void:
		kit.box(Vector3(0.05, 1.5, 0.05), Vector3(0, 2.95, -0.05), WOOD, 0.01)
		kit.at(Vector3(0, 3.8, -0.05), Basis(Vector3.RIGHT, PI / 2)).lathe([[0.12, -0.04, GOLD], [0.18, 0.0, GOLD], [0.12, 0.04, GOLD], [0.08, 0.0, GOLD], [0.12, -0.04, GOLD]], 12)
	func act(delta: float) -> void:
		visible = not Cinema.is_on()      # flat as they are, a film would see them from the side, right before you
		var spot := player.global_position + RIGHT * side * 1.9 + AWAY * 0.7
		position = spot if time < 0.05 else position.lerp(spot, 1.0 - exp(-10.0 * delta))
		var shut := 1.0 - snap(0.1, 0.4) * (1.0 - part(8.25, 8.5))
		_sheet.scale.x = maxf(1.0 - shut, 0.02)
		scale.y = snap(0.0, 0.2)
		rotation.x = 0.0
		_sheet.rotation.x = sin(part(7.8, 8.25) * PI) * 0.7
		_visual.rotation.y = player.visual.rotation.y - GameCamera.YAW
		var now := player.visual.anim.current_animation
		if now != "" and _visual.anim.current_animation != now:
			_visual.anim.play(now, 0.05, player.visual.anim.get_playing_speed())

## The curtain closes around you, you are gone, and threads of light run from enemy to enemy with your
## shadow at the end of each. Then it opens again, the threads snap, and you bow.
class Curtain extends UltProp:
	const FOLDS := 9
	const SHUT := 0.32
	const OPEN := 1.35
	var _folds: Array[Node3D] = []
	var _veil: ShaderMaterial      # the front folds, for the one who stands behind them
	var _shadow: CharacterVisual
	var _threads: Array[MeshInstance3D] = []
	func build() -> void:
		add_to_group("ult_curtain")
		add("curtain rail", _rail)
		for i in FOLDS * 2:
			_folds.append(add(["fold", i % 2], _fold.bind(i % 2)))
		if yours:
			_veil = ShaderMaterial.new()
			_veil.shader = preload("res://shaders/veil.gdshader")
			for i in FOLDS + 1:
				(_folds[i] as MeshInstance3D).material_override = _veil
		var holder := Node3D.new()
		holder.top_level = true
		add_child(holder)
		_shadow = UltPuppet.paper(player, holder)
		_shadow.anim.play("1H_Melee_Attack_Slice_Horizontal", 0.0, 1.0)
		_shadow.anim.seek(0.5, true)
		_shadow.anim.pause()
		holder.hide()
	static func _rail(kit: LevelKit) -> void:
		kit.lathe([[1.42, 3.0, GOLD], [1.54, 3.06, GOLD], [1.42, 3.12, GOLD], [1.34, 3.06, GOLD], [1.42, 3.0, GOLD]], 24)
		for i in 4:
			kit.ball(0.15, LevelPlan.toward(GameCamera.YAW + PI / 4 + i * PI / 2) * 1.44 + Vector3.UP * 3.12, GOLD, 8)
	static func _fold(kit: LevelKit, odd: int) -> void:
		var paint := UltPuppet.VELVET if odd else UltPuppet.VELVET.darkened(0.22)
		kit.lathe([[0.34, 0.02, GOLD], [0.34, 0.2, paint], [0.29, 1.4, paint], [0.31, 3.0, paint], [0.0, 3.0, paint]], 8)
	func act(delta: float) -> void:
		position = player.global_position
		var shut := smoothstep(0.0, 1.0, part(0.04, SHUT)) * (1.0 - smoothstep(0.0, 1.0, part(OPEN, OPEN + 0.25)))
		var size := snap(0.0, 0.15) * (1.0 - part(2.15, 2.4))
		scale = Vector3(1.0, maxf(size, 0.001), 1.0)
		for i in FOLDS * 2:
			var half := i / 2
			var side := 1.0 if i % 2 else -1.0
			# Open, all folds hang bunched up at the back; shut, they reach round to the front.
			var angle := lerpf(PI - 0.35 - half * 0.075, PI * (half + 0.5) / FOLDS, shut) * side
			_folds[i].position = LevelPlan.toward(GameCamera.YAW + angle) * (1.44 + 0.06 * (half % 2))
		# To the others you are gone; you yourself always see where you stand.
		if yours:
			_veil.set_shader_parameter("clear", shut)
		else:
			player.visual.visible = shut < 0.97
		if past(OPEN, delta):
			_shadow.get_parent().get_parent().hide()
			_let_go()
			kick(12.0)
		var bow := sin(part(OPEN + 0.2, 2.2) * PI)
		player.visual.rotation.x = bow * 0.42
		if past(OPEN + 0.1, delta) and yours:
			player.visual.rotation.y = GameCamera.YAW
	func cut(from: Vector3, at: Vector3) -> void:
		var thread := MeshInstance3D.new()
		thread.mesh = Fx._once(["thread"], _thread)
		thread.material_override = Toy.shared_flat(Color.WHITE)
		thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		thread.top_level = true
		add_child(thread)
		var way := (at - from) * Vector3(1, 0, 1)
		var past_it := way.normalized() * 1.1 if way.length() > 0.2 else RIGHT
		var one := from + Vector3.UP * 1.0 - past_it * 0.3
		var two := at + Vector3.UP * 1.0 + past_it
		thread.global_position = one
		var ahead := (two - one).normalized()
		thread.global_basis = Basis(Vector3.UP.cross(ahead).normalized(), Vector3.UP, ahead).scaled_local(Vector3(strength(), 1.0, one.distance_to(two)))
		_threads.append(thread)
		shake(0.05)
		var holder: Node3D = _shadow.get_parent().get_parent()
		holder.global_position = at + past_it
		holder.show()
		if time >= OPEN:
			_let_go()
	## A blade of light one metre long, thin at both ends, toward +Z.
	static func _thread() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for layer in 2:
			var half := 0.17 if layer == 0 else 0.075
			st.set_color(UltPuppet.VELVET if layer == 0 else Color("fffaff"))
			for i in 8:      # in pieces, because the world curves under it
				var a := i / 8.0
				var b := (i + 1) / 8.0
				var wa := half * sin(PI * clampf(a * 0.96 + 0.02, 0.0, 1.0))
				var wb := half * sin(PI * clampf(b * 0.96 + 0.02, 0.0, 1.0))
				for p: Vector2 in [Vector2(-wa, a), Vector2(-wb, b), Vector2(wb, b), Vector2(-wa, a), Vector2(wb, b), Vector2(wa, a)]:
					st.add_vertex(Vector3(p.x, layer * 0.02, p.y))
		return st.commit()
	func _let_go() -> void:
		for thread in _threads:
			var tw := thread.create_tween()
			tw.tween_property(thread, "scale:x", 0.01, 0.16)
			tw.tween_callback(thread.queue_free)
		_threads.clear()
	func _exit_tree() -> void:
		if is_instance_valid(player):
			player.visual.show()
			player.visual.rotation.x = 0.0

## The wooden cross of a giant puppeteer. Its strings run down to every enemy it caught, jerk tight, and
## are cut at the end.
class Handle extends UltProp:
	const LASTS := 4.0
	var _cross: Node3D
	var _caught: Array[Enemy] = []
	var _lines := MeshInstance3D.new()
	var _mesh := ImmediateMesh.new()
	func build() -> void:
		add_to_group("ult_handle")
		_cross = add("handle", _wood)
		_lines.top_level = true
		_lines.mesh = _mesh
		_lines.material_override = Toy.shared_flat(Color.WHITE)
		_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lines.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
		add_child(_lines)
	static func _wood(kit: LevelKit) -> void:
		kit.box(Vector3(4.4, 0.24, 0.44), Vector3.ZERO, WOOD, 0.07)
		kit.box(Vector3(0.44, 0.24, 3.2), Vector3(0, 0.18, 0), Color("cf9a62"), 0.07)
		for spot: Vector3 in [Vector3(-1.95, 0.06, 0), Vector3(1.95, 0.06, 0), Vector3(0, 0.24, -1.35), Vector3(0, 0.24, 1.35)]:
			kit.ball(0.17, spot, UltPuppet.VELVET, 8)
	func catch(enemy: Enemy) -> void: _caught.append(enemy)
	func act(delta: float) -> void:
		var pull := snap(0.42, 0.55) * (1.0 - part(LASTS, LASTS + 0.1))
		var away := part(LASTS + 0.05, LASTS + 0.45)
		_cross.position = AWAY * 1.4 + Vector3.UP * (lerpf(8.0, 3.5, ease(part(0.0, 0.3), 0.4)) + pull * 0.8 + sin(time * 2.6) * 0.1 - away * away * 2.5)
		_cross.rotation = Vector3(sin(time * 2.1) * 0.12 - 0.35 * pull + away * 1.2, GameCamera.YAW, cos(time * 1.7) * 0.14)
		_cross.scale = size_of(big() * (1.0 - away * away))
		if past(0.5, delta):
			kick(-12.0)
			for enemy in _caught:
				if is_instance_valid(enemy):
					enemy.visual.squash(-1.1)
		_string()
	func _string() -> void:
		_mesh.clear_surfaces()
		var reach := ease(part(0.2, 0.42), 0.5)
		var alive := _caught.filter(func(e): return is_instance_valid(e) and not e.is_dead())
		if reach <= 0.0 or time > LASTS + 0.05 or alive.is_empty():
			return
		var ends := [Vector3(-1.95, 0, 0), Vector3(1.95, 0, 0), Vector3(0, 0.2, -1.35), Vector3(0, 0.2, 1.35)]
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in alive.size():
			var foe: Enemy = alive[i]
			var tall := 1.5 * float(foe.look.size)
			for k in 2:
				var top: Vector3 = _cross.global_transform * ends[(i + k * 2) % 4]
				var low := foe.global_position + Vector3.UP * tall + RIGHT * (k * 2 - 1) * foe.body_radius * 0.9
				_ribbon(top, top.lerp(low, reach), 0.042, Fx.INK)
				_ribbon(top, top.lerp(low, reach), 0.026, UltPuppet.LIGHT)
		_mesh.surface_end()
	func _ribbon(a: Vector3, b: Vector3, half: float, color: Color) -> void:
		var side: Vector3 = (b - a).cross(world.camera.global_basis.z).normalized() * half * strength()
		_mesh.surface_set_color(color)
		for p: Vector3 in [a - side, b - side, b + side, a - side, b + side, a + side]:
			_mesh.surface_add_vertex(p)
