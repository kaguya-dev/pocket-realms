class_name CoinSpot
extends Node3D
## How one coin spot looks: the painted circle, its price, and the thing you get.

var _spot: Dictionary
var _mission: Mission
var _tag := Label3D.new()
var _circle := Node3D.new()
var _thing: Node3D             ## chest, spring or helper
var _open := false
var _done := false

func _init(spot: Dictionary, mission: Mission) -> void:
	_spot = spot
	_mission = mission

func _ready() -> void:
	position = _spot.pos
	match _spot.kind:
		"chest": _build_chest()
		"pad": _build_pad()
		"helper": _build_helper()
		"stall": _build_stall()
	if _spot.kind == "stall":
		_circle.scale = Vector3.ONE * 0.62
	_circle.position = stand_at() - global_position + Vector3.UP * 0.07
	add_child(_circle)
	for part in [[1.7, Color("3b2140", 0.55)], [1.58, Color("ffc53d", 0.8)], [1.36, Color("fff0d2", 0.92)]]:
		var disc := MeshInstance3D.new()
		disc.mesh = Fx._once(["coin_spot", part[0]], _disc.bind(part[0], part[1]))
		disc.material_override = Toy.shared_flat(Color.WHITE)
		disc.position.y = 0.012 * _circle.get_child_count()
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_circle.add_child(disc)
	if CraftThings.has("toy_coin_spot_coin"): LevelKit.place(_circle, CraftThings.dyed("toy_coin_spot_coin", Color.WHITE), Vector3.UP * 0.04)
	else: _plain_coin()
	_tag_up()

func _plain_coin() -> void:
	var coin := LevelKit.new().lathe([[0.0, 0.0, Color("ffc53d")], [0.62, 0.0, Color("f0a02c")], [0.62, 0.07, Color("ffd76a")], [0.5, 0.09, Color("f0a02c")], [0.46, 0.06, Color("ffc53d")], [0.0, 0.06, Color("ffc53d")]], 22)
	coin.box(Vector3(0.11, 0.05, 0.42), Vector3(0, 0.08, 0), Color("f08a2c"), 0.02).node(_circle, Vector3.UP * 0.04)

func _tag_up() -> void:
	_tag.font = UiKit.title_font()
	_tag.font_size = 54
	_tag.outline_size = 18
	_tag.pixel_size = 0.0082
	_tag.line_spacing = -8.0
	_tag.modulate = UiKit.GOLD
	_tag.outline_modulate = UiKit.INK
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(_tag)

## Finer than FoeMark's disc: it lies there for a long time, so its edge is looked at.
static func _disc(radius: float, color: Color) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 40:
		for band in 3:
			var a := LevelPlan.toward(TAU * i / 40.0) * radius
			var b := LevelPlan.toward(TAU * (i + 1) / 40.0) * radius
			FoeMark.quad(st, a * band / 3.0, b * band / 3.0, a * (band + 1) / 3.0, b * (band + 1) / 3.0, color)
	return st.commit()

## Where you stand to pay: in front of the chest and the helper, on the spring itself.
func stand_at() -> Vector3:
	if _spot.has("stand"):
		return _spot.stand
	return _spot.pos + (LevelPlan.toward(_spot.yaw) * 1.9 if _spot.kind != "pad" else Vector3.ZERO)

func refresh(spot: Dictionary, open: bool, instant: bool) -> void:
	if spot.kind == "stall" and int(spot.sold) > int(_spot.sold) and not instant:
		Sound.play("wave_start", stand_at(), 0.4)
		Fx.ring(get_parent(), stand_at(), 1.6, UiKit.GOLD)
	_spot = spot
	_open = open
	_circle.visible = not spot.done and spot.kind != "pad"
	if spot.done and not _done:
		_done = true
		if instant or spot.kind != "helper":
			_give(instant)

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d() as GameCamera
	var me: Player = _mission.world.local_player()
	var near := me != null and me.global_position.distance_to(global_position) < (7.0 if _spot.kind == "stall" else 11.0)
	_tag.visible = near and _open and not _spot.done
	if _tag.visible:
		_tag.text = str(int(_spot.price) - int(_spot.paid))
		if _spot.kind == "stall":
			_tag.position = _circle.position + Vector3.UP * 0.75
			return
		_tag.position.y = {"chest": 2.5, "pad": 2.2, "helper": 2.9}[_spot.kind] - (Toy.drop(global_position, cam._focus) if cam else 0.0)

func take_coin(from: Vector3) -> void:
	var coin := MeshInstance3D.new()
	coin.mesh = Fx._once(["paid_coin"], func():
		var round_ := CylinderMesh.new()
		round_.top_radius = 0.2
		round_.bottom_radius = 0.2
		round_.height = 0.07
		return round_)
	coin.material_override = Toy.solid(Color("ffc53d"), 1.0)
	if CraftThings.has("toy_coin_spot_coin"):
		coin.mesh = CraftThings.dyed("toy_coin_spot_coin", Color.WHITE)
		coin.material_override = null
		coin.scale = Vector3.ONE * 0.34
	_mission.world.add_child(coin)
	var to := (stand_at() if _spot.kind == "stall" else global_position) + Vector3.UP * 0.9
	var tw := coin.create_tween()
	tw.tween_method(func(t: float):
		coin.global_position = (from + Vector3.UP * 1.1).lerp(to, t) + Vector3.UP * sin(t * PI) * 1.3
		coin.rotation = Vector3(t * 9.0, t * 4.0, 0), 0.0, 1.0, 0.32)
	tw.tween_callback(func(): Sound.play("coin", to, 0.5); coin.queue_free())

## It has been paid for.
func _give(instant: bool) -> void:
	match _spot.kind:
		"stall": if _thing: _thing.visible = false
		"chest": (_thing as LevelChest).open(instant)
		"pad":
			if not instant:
				Sound.play("ability_leap", global_position)
				Fx.ring(get_parent(), global_position, 3.0, UiKit.GOLD)
				var tw := _thing.create_tween()
				tw.tween_property(_thing, "scale:y", 0.35, 0.5).set_trans(Tween.TRANS_BACK)
				tw.tween_property(_thing, "scale:y", 1.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		"helper": _thing.queue_free()

## The sleeping helper leaves its place to the one that walks.
func hand_over() -> void:
	if is_instance_valid(_thing):
		_thing.queue_free()

func _build_chest() -> void:
	var colors: Dictionary = _mission.plan.world.chest.duplicate()
	colors.plain = "e2574c"
	var chest := LevelChest.new({"pos": Vector3.ZERO, "yaw": _spot.yaw, "grand": false}, colors)
	chest.scale = Vector3.ONE * 1.3
	add_child(chest)
	_thing = chest
	Inked.put(chest, "coin_box", func(kit: LevelKit):      # with a slot, bolted to its side
		kit.box(Vector3(0.5, 0.62, 0.42), Vector3(1.0, 0.31, 0.1), Color("ffc53d"), 0.05).box(Vector3(0.58, 0.12, 0.5), Vector3(1.0, 0.68, 0.1), Color("fff0d2"), 0.04)
		kit.box(Vector3(0.3, 0.05, 0.08), Vector3(1.0, 0.75, 0.1), Color("3b2140"), 0.01).ball(0.11, Vector3(1.0, 0.36, 0.33), Color("f08a2c"), 10, Vector3(1, 1, 0.4)))
	_solid(0.95)

## A flat trampoline, so you simply walk onto it.
func _build_pad() -> void:
	_thing = Node3D.new()
	add_child(_thing)
	var red := Color("ff6b52")
	var cream := Color("fff0d2")
	Inked.put(_thing, "pad", func(kit: LevelKit):
		kit.lathe([[1.62, 0.0, red], [1.72, 0.05, [red, cream]], [1.72, 0.14, [red, cream]], [1.6, 0.19, [red, cream]], [1.46, 0.16, red], [1.46, 0.0, red]], 24)
		kit.lathe([[1.2, 0.05, Color("356f8c")], [1.18, 0.1, Color("4f93b4")], [0.0, 0.1, Color("4f93b4")]], 24)
		for i in 16:
			var a := TAU * i / 16.0
			kit.at(LevelPlan.toward(a) * 1.33 + Vector3.UP * 0.1, Basis(Vector3.UP, a)).box(Vector3(0.1, 0.07, 0.34), Vector3.ZERO, Color("c9d6e2"), 0.02)
		kit.at(Vector3.ZERO)
		for side: float in [-1.0, 1.0]:      # an arrow: onward
			for step: float in [0.0, 0.5]:
				kit.at(Vector3(side * 0.24, 0.11, 0.12 + step - 0.35), Basis(Vector3.UP, side * 0.8)).box(Vector3(0.74, 0.04, 0.2), Vector3.ZERO, Color("ffc53d"), 0.02)
		kit.at(Vector3.ZERO))
	_thing.rotation.y = LevelPlan.UP + PI      # the arrow points up the screen, where the path goes

func _build_helper() -> void:
	var visual := CharacterVisual.new()
	add_child(visual)
	var info: Dictionary = GameData.helpers()[_spot.who]
	visual.setup(info.scene, [], Color(info.look.key))
	visual.scale = Vector3.ONE * float(info.look.size)
	visual.rotation.y = _spot.yaw
	HelperLook.new(visual, _spot.who).sleep()
	visual.loop("Idle_Combat")
	visual.key_speed = 0.0
	visual.anim.speed_scale = 0.0      # wound down, like a clock that stopped
	visual._body.rotation.x = 0.22
	_thing = visual

## One third of Tic's travelling stall: what is for sale on the counter. The middle one brings the counter and Tic.
func _build_stall() -> void:
	var across := LevelPlan.toward(_spot.yaw).cross(Vector3.UP)
	var n: int = CoinSpots.STALL.find(_spot.what)
	rotation.y = 0.0
	_thing = Node3D.new()
	add_child(_thing)
	_thing.position = across * [-1.5, 0.78, 1.5][n] + Vector3.UP * 1.12 + LevelPlan.toward(_spot.yaw) * (0.62 if n == 1 else 0.4)
	_thing.rotation.y = _spot.yaw
	var good: Node3D = ShopGoods.make("consumable", "oil_can") if _spot.what == "oil" else ShopGoods.crate(true) if _spot.what == "luck" else ShopGoods.make("consumable", "candy" if _spot.who == "sharp" else "spare_key" if _spot.who == "wound" else "firecracker")
	good.scale = Vector3.ONE * (0.62 if _spot.what == "luck" else 0.85)
	_thing.add_child(good)
	if n != 1:
		return
	var stall := Node3D.new()
	stall.rotation.y = _spot.yaw
	add_child(stall)
	Inked.put(stall, "mission_stall", func(kit: LevelKit):
		var wood := Color("c98243")
		kit.box(Vector3(4.3, 0.14, 1.1), Vector3(0, 1.05, 0.35), wood.lightened(0.12), 0.04)
		kit.box(Vector3(4.0, 0.98, 0.8), Vector3(0, 0.49, 0.3), wood.darkened(0.22), 0.03)
		for i in 9:
			var x := -1.92 + i * 0.48
			kit.box(Vector3(0.48, 0.34, 0.05), Vector3(x, 0.86, 0.92), Color("c8463f") if i % 2 else Color("f0dcae"), 0.01)
			kit.at(Vector3(x, 3.4, -0.1), Basis(Vector3.RIGHT, 0.42)).box(Vector3(0.48, 0.07, 1.7), Vector3.ZERO, Color("2f9e8a") if i % 2 else Color("f3e2bd"), 0.01)
			kit.at(Vector3.ZERO).box(Vector3(0.48, 0.24, 0.05), Vector3(x, 2.99, 0.72), Color("2f9e8a") if i % 2 else Color("f3e2bd"), 0.01)
		for x: float in [-2.05, 2.05]:
			kit.box(Vector3(0.13, 3.55, 0.13), Vector3(x, 1.77, -0.7), wood, 0.02).box(Vector3(0.1, 2.95, 0.1), Vector3(x, 1.47, 0.68), wood, 0.02)
			kit.ball(0.16, Vector3(x, 3.65, -0.7), Color("ffc53d"), 10))
	var tic := CraftLobby.tic()
	stall.add_child(tic)
	tic.position = Vector3(0, 1.12, 0.05)
	tic.scale = Vector3.ONE * 0.72
	for side: float in [-1.4, 0.0, 1.4]:
		_solid(1.0, across * side)

func _solid(radius: float, off := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var tub := CylinderShape3D.new()
	tub.radius = radius
	tub.height = 2.0
	shape.shape = tub
	shape.position = off + Vector3.UP
	body.add_child(shape)
	add_child(body)
	var island: Dictionary = _mission.plan.islands[_spot.island]
	island.solids.append(Vector3(_spot.pos.x + off.x - island.center.x, _spot.pos.z + off.z - island.center.z, radius))
