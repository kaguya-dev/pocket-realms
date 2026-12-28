class_name GadgetFx
## How gadgets look, and the signs that say when one of them can do more. Only looks; the rules are in Gadgets.
## Marks on the ground are FriendMarks. Signs in words are only for whoever can answer them.

const SOAP := Color("bdf6ef")

## The sculpted piece `toy_KEY` with its paint inside (dye: the colour of its dyed part), or else the plain shape. Built once.
static func made(key: String, plain: Callable, dye := Color.WHITE) -> Mesh:
	var out := CraftThings.dyed("toy_" + key, dye)
	return out if out else Fx._once([key], plain)

static func on_event(world: Node, kind: String, d: Array) -> void:
	if kind == "gad_turned":
		Fx.star(world, world.bent(d[0]), 1.3, Color("fff0a0"))
		return
	if kind == "gad_trap_end":
		for node in world.get_tree().get_nodes_in_group("gadget_traps"):
			if node.no == d[0]:
				node.go(d[1])
		return
	if not world.players.has(d[0] if kind != "gad_trap" else d[1]):
		return
	var player: Player = world.players[d[0] if kind != "gad_trap" else d[1]]
	var mine := player.is_local
	var strength := 1.0 if mine else FriendMark.FRIEND
	match kind:
		"gad_again":
			player.open_again(d[1], d[2])
			if mine and d[2] > 0.0:
				_again(world, player, d[1], d[2])
		"gad_landing":
			for r: float in [d[2], 0.6]:
				FriendMark.ring(world, d[1], r, player.cls, Player.LEAP_TIME + 0.35, strength)
		"gad_trap": world.add_child(Trap.new(d[0], d[2], d[3], FriendMark.color(player.cls)))
		"gad_chord":
			Fx.burst(world, world.bent(d[1]) + Vector3.UP, 1.7 if mine else 1.0, Color("fff0a0"))
			Fx.ring(world, d[1], d[2], FriendMark.color(player.cls))
			Fx.dust(world, d[1], Color("fff0d2"), 14, 0.45)
			Sound.play("frost_all", d[1], 0.6)
			world.camera.shake(0.12)
		"gad_on_beat":
			if mine or HitNumbers.wanted(player.id):
				world.add_child(Note.new(world.bent(player.global_position) + Vector3.UP * 2.4, FriendMark.color(player.cls)))
		"gad_wound":
			for node in world.get_tree().get_nodes_in_group("gadget_springs"):
				if node.player == player:
					node.left = d[1]
					return
			if mine:
				world.add_child(Spring.new(player, d[1], d[2]))
		"gad_soft":
			Fx.burst(world, world.bent(player.global_position) + Vector3.UP * 1.2, 1.0, Color("4fb8ff"))
			for node in world.get_tree().get_nodes_in_group("gadget_springs"):
				if node.player == player:
					node.settle()
			if mine:
				Fx.pop_text(world, world.bent(player.global_position), "Soft stop!", Color("9fdcff"), 72)
				Sound.play("frost_note_2", player.global_position, 0.35)
		"gad_slack":
			player.visual.squash(1.4)
			for i in 3:
				Fx.puff(world, player.global_position + Vector3(randf_range(-0.4, 0.4), 1.9, randf_range(-0.4, 0.4)), Color("e9e2f2"), 0.26)
			if mine:
				Fx.pop_text(world, world.bent(player.global_position), "Phew...", Color("cfc4e6"), 72)
		"gad_pop":
			world.add_child(Burst.new(d[1], d[2], strength))
			Fx.ring(world, d[1], d[2], SOAP)
			Fx.dust(world, d[1] + Vector3.UP * 0.6, SOAP, 14 if mine else 7, 0.3)
			Sound.play("bubble", d[1])
			if mine:
				world.camera.shake(0.1)
		"gad_puddle": world.add_child(Puddle.new(d[1], d[2]))

static func _again(world: Node, player: Player, slot: int, seconds: float) -> void:
	var gadget: String = player.abilities[slot]
	var sign := Sign.new("Pop!" if gadget == "bubble" else "Again!", "ability_%d" % (slot + 1), player, 2.9)
	sign.until = func(): return player.again[slot] > 0.0
	world.add_child(sign)
	if gadget == "bubble":
		var ring := FriendMark.ring(world, player.global_position, Gadgets.of_player(player.id, "bubble").radius, player.cls, seconds, 0.7).follow(player)
		sign.tree_exiting.connect(FriendMark.finish_it.bind(ring.get_instance_id()))

## What pulls the crowd in: a seam as wide as it reaches that closes around you.
static func gather(world: Node, player: Player, n: Dictionary) -> void:
	var ring := FriendMark.ring(world, player.global_position, n.gathers, player.cls, maxf(n.turns * n.every + 0.3, 0.6), 1.0 if player.is_local else FriendMark.FRIEND).follow(player)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(0.35, 1, 0.35), n.turns * n.every).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)

## One of each, for the warm-up.
static func warm(stage: Node3D) -> void:
	if Net.players.values().any(func(p): return p.loadout["class"] == "engineer" or GameData.items()[p.loadout.equip.weapon.id].moves == "cork"):
		EngineerPiece.warm(stage)
	for node: Node3D in [Trap.new(-1, Vector3.ZERO, 9.0, Color.WHITE), Puddle.new(Vector3.ZERO, 9.0), Burst.new(Vector3.ZERO, 2.0, 1.0), Note.new(Vector3.ZERO, Color.WHITE)]:
		node.process_mode = Node.PROCESS_MODE_DISABLED
		stage.add_child(node)

## A short word over something, with the key that answers it. A finger has the button itself.
class Sign extends Node3D:
	var until := Callable()      ## goes away when this says no
	var near := INF              ## metres; from farther away it is not shown
	var _node: Node3D
	var _high := 2.5
	var _time := 0.0
	func _init(words: String, action: String, node: Node3D, high: float) -> void:
		_node = node
		_high = high
		var label := Label3D.new()
		var key := "" if action == "" or InputMode.is_touch() else "[%s] " % HudKeycap.label(action)
		label.text = key + str(TranslationServer.translate(words))
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.font = UiKit.title_font()
		label.font_size = 56
		label.outline_size = 18
		label.modulate = Color("fff6df")
		label.outline_modulate = Fx.INK
		label.pixel_size = 0.0085
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.render_priority = 5
		label.outline_render_priority = 4
		add_child(label)
	func _process(delta: float) -> void:
		_time += delta
		if not is_instance_valid(_node) or not _node.is_inside_tree() or until.is_valid() and _time > 0.1 and not until.call():
			queue_free()
			return
		var me: Player = get_parent().local_player()
		visible = me != null and not me.is_down() and me.global_position.distance_to(_node.global_position) < near
		global_position = get_parent().bent(_node.global_position) + Vector3.UP * (_high + 0.08 * sin(_time * 7.0))
		scale = Vector3.ONE * minf(_time / 0.12, 1.0) if _time > 0.0 else Vector3.ONE * 0.01

## The spring you left behind: a coil with a plate on top. It jumps when somebody steps on it.
class Trap extends Node3D:
	var no := 0
	var _left := 0.0
	var _coil := Node3D.new()
	func _init(number: int, pos: Vector3, seconds: float, color: Color) -> void:
		no = number
		_left = seconds + 1.0
		position = pos
		add_to_group("gadget_traps")
		add_child(_coil)
		for i in 4:
			var ring := MeshInstance3D.new()
			if i > 0 and CraftThings.has("toy_gadget_coil"): break      # sculpted, it is one long coil
			ring.mesh = GadgetFx.made("gadget_coil", func():
				var torus := TorusMesh.new()
				torus.inner_radius = 0.34
				torus.outer_radius = 0.46
				torus.rings = 18
				torus.ring_segments = 6
				torus.material = Toy.solid(Color("dfeaf6"), 0.8)
				return torus)
			if not CraftThings.has("toy_gadget_coil"):
				ring.position.y = 0.08 + i * 0.1
				ring.rotation.z = 0.12
			_coil.add_child(ring)
		var plate := MeshInstance3D.new()
		plate.mesh = GadgetFx.made("gadget_plate", func():
			var disc := CylinderMesh.new()
			disc.top_radius = 0.5
			disc.bottom_radius = 0.5
			disc.height = 0.12
			disc.radial_segments = 16
			return disc, color)
		if not CraftThings.has("toy_gadget_plate"): plate.material_override = Toy.solid(color, 0.6)
		plate.position.y = 0.48
		_coil.add_child(plate)
	func _process(delta: float) -> void:
		_left -= delta
		_coil.scale.y = 0.8 + 0.06 * sin(_left * 5.0)
		if _left < 0.0:
			go(false)
	func go(sprung: bool) -> void:
		set_process(false)
		remove_from_group("gadget_traps")
		var tw := create_tween()
		if sprung:
			Fx.burst(get_parent(), get_parent().bent(position) + Vector3.UP, 1.2, Color("ffc53d"))
			Fx.ring(get_parent(), position, 2.6, Color("fff0d2"))
			Sound.play("ability_leap", position, 0.7)
			tw.tween_property(_coil, "scale:y", 3.6, 0.1).set_ease(Tween.EASE_OUT)
		tw.tween_property(_coil, "scale", Vector3.ONE * 0.02, 0.25)
		tw.tween_callback(queue_free)

## Soap on the floor, thin enough to see warnings through.
class Puddle extends Node3D:
	var _left := 1.0
	var _mat := Toy.flat(Color(SOAP, 0.0))
	func _init(pos: Vector3, seconds: float) -> void:
		position = pos + Vector3.UP * 0.05
		_left = seconds
		var disc := MeshInstance3D.new()
		disc.mesh = Fx._once(["gadget_puddle"], func():
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var edge := func(i: int): return LevelPlan.toward(TAU * i / 36.0) * Gadgets.PUDDLE * (0.94 + 0.06 * sin(TAU * i / 36.0 * 5.0))
			for i in 36:
				for corner: Vector3 in [Vector3.ZERO, edge.call(i), edge.call(i + 1)]:
					st.set_color(Color.WHITE)
					st.add_vertex(corner)
			return st.commit())
		disc.material_override = _mat
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(disc)
		for i in 24:      # suds: a few in the middle, the rest along the edge, so you see where it ends
			var drop := MeshInstance3D.new()
			drop.mesh = GadgetFx.made("gadget_drop", func(): return Fx.ball(0.16, Toy.solid(Color("eafffb"), 0.9)))
			drop.position = LevelPlan.toward(i * 2.4) * (0.5 + i * 0.36) if i < 7 else LevelPlan.toward(TAU * i / 17.0) * Gadgets.PUDDLE * (0.93 + 0.05 * (i % 2))
			drop.scale = Vector3.ONE * (0.6 + 0.12 * (i % 4))
			add_child(drop)
	func _process(delta: float) -> void:
		_left -= delta
		_mat.set_shader_parameter("tint", Color(SOAP, 0.46 * clampf(_left / 0.5, 0.0, 1.0)))
		if _left <= 0.0:
			queue_free()

## The bubble itself, growing until it is gone.
class Burst extends MeshInstance3D:
	var _reach := 1.0
	var _strength := 1.0
	var _time := 0.0
	var _mat := Toy.flat(Color(SOAP, 0.4))
	func _init(pos: Vector3, reach: float, strength: float) -> void:
		position = pos + Vector3.UP * 0.8
		_reach = reach
		_strength = strength
		mesh = Fx._once(["gadget_burst"], func():
			var ball := Fx.ball(1.0, null)
			ball.radial_segments = 40      # it grows as wide as a room: corners would show
			ball.rings = 20
			return ball)
		material_override = _mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	func _process(delta: float) -> void:
		_time += delta
		var t := _time / 0.22
		scale = Vector3.ONE * lerpf(1.2, _reach, ease(minf(t, 1.0), 0.4))
		_mat.set_shader_parameter("tint", Color(SOAP, 0.42 * _strength * maxf(1.0 - t, 0.0)))
		if t >= 1.0:
			queue_free()

## A note that jumps off you when your blow lands on the beat.
class Note extends Node3D:
	var _time := 0.0
	func _init(pos: Vector3, color: Color) -> void:
		position = pos
		var shape := MeshInstance3D.new()
		var sculpted := CraftThings.dyed("toy_gadget_note", color)
		shape.mesh = sculpted if sculpted else Fx._once(["gadget_note", color], func():
			var kit := LevelKit.new()
			kit.ball(0.17, Vector3(-0.12, 0, 0), color, 10, Vector3(1.25, 0.9, 0.7))
			kit.box(Vector3(0.07, 0.62, 0.07), Vector3(0.05, 0.3, 0), Color("fff6df"), 0.02)
			return kit.box(Vector3(0.26, 0.13, 0.07), Vector3(0.17, 0.55, 0), Color("fff6df"), 0.02).mesh())
		shape.rotation.y = GameCamera.YAW
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shape)
	func _process(delta: float) -> void:
		_time += delta
		position.y += delta * 1.6
		scale = Vector3.ONE * (1.5 * minf(_time / 0.1, 1.0) * clampf((0.6 - _time) / 0.15, 0.02, 1.0))
		if _time > 0.6:
			queue_free()

## Overwound: in the last second a seam closes around your feet, and a sign says how to stop softly.
class Spring extends Node3D:
	var player: Player
	var left := 0.0
	var _risky := false
	var _ring: FriendMark
	var _sign: Sign
	func _init(who: Player, seconds: float, risky: bool) -> void:
		player = who
		left = seconds
		_risky = risky
		add_to_group("gadget_springs")
	func _process(delta: float) -> void:
		left -= delta
		if left <= 0.0 or not is_instance_valid(player) or player.is_down():
			queue_free()
			return
		var last: float = GameData.abilities().overwind.numbers.last
		if _risky and left < last and _sign == null:
			_ring = FriendMark.ring(get_parent(), player.global_position, 2.0, player.cls, last + 0.3).follow(player)
			_sign = Sign.new("Roll!", "dodge", player, 2.9)
			get_parent().add_child(_sign)
		elif left > last and _sign:      # wound up again meanwhile
			_clear()
		if is_instance_valid(_ring):
			_ring.scale = Vector3(1, 0, 1) * maxf(left / last, 0.3) + Vector3.UP
	func settle() -> void: queue_free()
	func _clear() -> void:
		if is_instance_valid(_ring) and _ring.is_inside_tree(): _ring.finish()
		if is_instance_valid(_sign): _sign.queue_free()
		_ring = null
		_sign = null
	func _exit_tree() -> void: _clear()
