extends "res://scripts/piggy_bank.gd"
## Snatchet with somebody else's chest on his back: harmless and quick, like the piggy bank. A few hits
## and he lets go of it; after a while he is out of the globe with it.

func _build_visual() -> void:
	visual.setup(data.scene, [], StoryProps.BRASS)
	visual.scale = Vector3.ONE * float(look.size)
	visual.set_meta("look", RivalLook.new(visual))
	visual.get_meta("look").scissors.visible = false
	var chest := LevelChest.new({"pos": Vector3(0, 0.05, -0.62), "yaw": PI, "grand": false}, world.realm.plan.world.chest)
	chest.process_mode = Node.PROCESS_MODE_DISABLED
	chest.scale = Vector3.ONE * 0.74
	chest.name = "Loot"
	FoeLook.on_bone(visual, "chest").add_child(chest)
	visual.loop("Running_A")

func _process(delta: float) -> void:
	_update_solid()
	if not Net.is_host():
		_interp.apply(self, visual)

func _show_state(new_state: int) -> void:
	super(new_state)
	if state == State.WALK:
		visual.loop("Running_A", 1.25)

func _show_death() -> void:
	collision_layer = 0
	Sound.play("chest_open", global_position)
	Fx.star(world, world.bent(global_position) + Vector3.UP, 3.6, UiKit.GOLD)
	visual.find_child("Loot", true, false).visible = false
	visual.once("Hit_B", 0.5)
	_hop_off(0.5)

func on_show(what: String, d: Array) -> void:
	if what == "away":
		_hop_off(0.0)
	else:
		super(what, d)

func _hop_off(after: float) -> void:
	Fx.dust(world, global_position, UiKit.CREAM, 14, 0.5)
	var tw := visual.create_tween()
	tw.tween_interval(after + 0.01)
	tw.tween_callback(visual.loop.bind("Jump_Idle"))
	tw.tween_property(visual, "position:y", 14.0, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)

func host_leave() -> void:
	if gone or is_dead() or _left <= -1.0:
		return
	super()
	world.mission.rival.host_escaped()
