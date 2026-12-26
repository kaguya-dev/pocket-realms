extends Node
## Development only: every picture LookPhotos takes, a shelf per kind, and how long each shelf held up a frame.
##   tools/peek res://dev/photos_peek.tscn -- --autopilot=none --port=N --dir=/abs/dir [--only=hat,top]

func _ready() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var kinds: Array = GameData.looks().parts.keys().filter(func(p): return LookPhotos.VIEWS.has(p))
	if args.has("--only"):
		kinds = Array(args["--only"].split(","))
	var studio := LookPhotos.open()
	await get_tree().process_frame
	await get_tree().process_frame
	for part: String in kinds:
		var list: Array = GameData.looks().parts[part].filter(func(c): return c[0] != "none")
		for c in list:
			studio.order(part, c[0])
		var began := Time.get_ticks_msec()
		var last := Time.get_ticks_usec()
		var worst := 0
		while studio.busy():
			await get_tree().process_frame
			worst = maxi(worst, Time.get_ticks_usec() - last)
			last = Time.get_ticks_usec()
		print("%s: %d pictures in %d ms, longest frame %.1f ms" % [part, list.size(), Time.get_ticks_msec() - began, worst / 1000.0])
		var sheet := Image.create(LookPhotos.CELL * 5, LookPhotos.CELL * ceili(list.size() / 5.0), false, Image.FORMAT_RGBA8)
		sheet.fill(LobbyKit.PAPER)
		for i in list.size():
			var one: AtlasTexture = LookPhotos.photo(part, list[i][0])
			var image: Image = one.atlas.get_image()
			image.clear_mipmaps()
			image.convert(Image.FORMAT_RGBA8)
			sheet.blend_rect(image, Rect2i(one.region), Vector2i(i % 5, i / 5) * LookPhotos.CELL)
		sheet.save_png(args["--dir"].path_join(part + ".png"))
	get_tree().quit()
