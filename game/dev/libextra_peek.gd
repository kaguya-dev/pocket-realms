extends Node
## Development only: the pets of the table and the library from all sides, resting and on their way.
##   tools/peek res://dev/libextra_peek.tscn -- --autopilot=none --port=54000 --dir=/abs/dir [--pets=checker,bookworm]

const CELL := 420
const MOMENTS := [[0.0, 0.0, 25.0], [0.0, 0.0, 90.0], [0.0, 0.0, 200.0], [4.0, 0.30, 50.0], [4.0, 0.62, 50.0], [0.0, 0.0, -20.0, true]]      ## pace, seconds, yaw, asleep

func _ready() -> void:
	var dir := "/tmp"
	var pets := "checker,bookworm"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): dir = arg.get_slice("=", 1)
		if arg.begins_with("--pets="): pets = arg.get_slice("=", 1)
	var view := SubViewport.new()
	view.size = Vector2i(CELL, CELL)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var light := Realm.new()
	view.add_child(light)
	light.add_atmosphere(false)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(60, 60)
	ground.material_override = Toy.solid(Color("e8b06c"))
	view.add_child(ground)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.fov = 18
	cam.look_at_from_position(Vector3(0, 1.9, 5.2), Vector3(0, 0.42, 0))
	cam.make_current()
	var kinds := pets.split(",")
	var sheet := Image.create(CELL * MOMENTS.size(), CELL * kinds.size(), false, Image.FORMAT_RGBA8)
	for row in kinds.size():
		for col in MOMENTS.size():
			var moment: Array = MOMENTS[col]
			var pet := PetLook.new(kinds[row])
			view.add_child(pet)
			pet._time = 0.0
			pet._blink = 9.0
			pet.rotation.y = deg_to_rad(moment[2])
			pet.sleepy = 1.0 if moment.size() > 3 else 0.0
			pet.pace = moment[0]
			for i in maxi(int(moment[1] / 0.01), 1):
				pet.animate(0.01)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var shot := view.get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(shot, Rect2i(0, 0, CELL, CELL), Vector2i(col, row) * CELL)
			pet.free()
	sheet.save_png(dir + "/pets.png")
	get_tree().quit()
