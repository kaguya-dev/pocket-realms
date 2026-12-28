extends Node
## Development only: every page of the lobby in the states that matter, in one run, and how long opening Look takes.
##   [SIZE=2400x1080] tools/peek res://dev/pages_peek.tscn -- --autopilot=none --port=N --dir=/abs/dir [--portuguese] [--large --touch --phone]
##     [--only=look,parts,gear,build,mirror,popups,create,pad]

var _dir := "/tmp"
var _only: PackedStringArray
var lobby: Node

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dir="): _dir = arg.get_slice("=", 1)
		if arg.begins_with("--only="): _only = arg.get_slice("=", 1).split(",")
	await get_tree().process_frame
	get_tree().current_scene = null
	BuildPeek.dress("engineer", 12)
	Profile.account.gems = 24
	Profile.data.look.hide = {"hat": true, "armor": true, "charm": true}
	Profile.data.look.merge({"hat": "top_hat", "hat_color": "grape", "cape": "rogue", "neck": "scarf"}, true)
	Net.host()
	await _wait(3.0)
	lobby = get_tree().current_scene
	for what in ["look", "parts", "gear", "build", "mirror", "popups", "create"]:
		if _only.is_empty() or what in _only:
			await call("_" + what)
	get_tree().quit()

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _shot(file: String) -> void:
	MenuAudit.report(get_tree().root, file)
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))

## The longest frames of the next moment, in milliseconds.
func _longest(what: String, seconds: float) -> void:
	var frames := []
	var last := Time.get_ticks_usec()
	var until := last + int(seconds * 1000000.0)
	while last < until:
		await get_tree().process_frame
		frames.append((Time.get_ticks_usec() - last) / 1000.0)
		last = Time.get_ticks_usec()
	frames.sort()
	print("OPENING %s: longest frames %s ms, usual %.1f ms, pictures ready: %s" % [what, frames.slice(-3).map(func(f): return snappedf(f, 0.1)), frames[frames.size() / 2], LookPhotos.open() == null or not LookPhotos.open().busy()])

func _look() -> void:
	lobby.open_page("look")
	await _longest("look", 1.5)
	await _shot("look_hat")
	var editor: LobbyEditor = lobby._pages.look._editor
	editor.open_part("back")
	await _longest("back", 1.0)
	editor._take("back", "ladybug")
	await _wait(1.2)
	await _shot("look_trying")
	editor.open_part("legs")
	await _wait(1.2)
	await _shot("look_legs")
	editor.open_part("body")
	Profile.data.look.merge({"height": "tall", "shape": "lean", "head_size": "biggish"}, true)
	Profile.changed.emit()
	editor._sizes.height._rod.grab_focus()
	await _wait(1.4)
	await _shot("look_body")
	Profile.data.look.merge({"height": "regular", "shape": "regular", "head_size": "regular"}, true)
	Profile.changed.emit()

func _parts() -> void:
	lobby.open_page("look")
	for part in ["hair", "eyes", "skin", "face", "top", "pet"]:
		lobby._pages.look._editor.open_part(part)
		await _wait(1.3)
		await _shot("look_" + part)

func _gear() -> void:
	lobby.open_page("gear")
	await _wait(1.3)
	await _shot("gear")
	var other: Array = LobbyItems.sorted(Profile.data.bag).filter(func(i): return not Profile.is_equipped_anywhere(i.uid) and i.rarity > 0)
	if other:
		lobby._pages.gear.pick(other[0].uid)
		await _wait(1.0)
		await _shot("gear_compare")

func _build() -> void:
	lobby.open_page("build")
	for tab in ["perks", "paths", "gadgets", "sum"]:
		lobby._pages.build.show_tab(tab)
		await _wait(1.0)
		await _shot("build_" + tab)

func _mirror() -> void:
	lobby.open_page("shop")
	await _wait(1.3)
	await _shot("shop")
	lobby._pages.shop.show_look("hat", "mushroom")
	await _wait(1.6)
	await _shot("mirror")
	lobby._pages.shop._mirror.let_go()
	await _wait(0.6)
	await _shot("mirror_empty")

func _popups() -> void:
	lobby.open_page("play")
	await _wait(0.8)
	lobby.show_bar(false)
	await _wait(0.5)
	await _shot("bar_away")
	lobby.show_bar(true)
	await _wait(0.5)
	await _shot("bar_back")
	lobby.popup(LobbyPopup.settings())
	await _wait(0.7)
	await _shot("settings")
	lobby._popup.close()

func _create() -> void:
	Net.leave()
	await _wait(1.6)
	Profile.account.characters[0] = null
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
	await _wait(1.8)
	var create: LobbyCreate = get_tree().current_scene._shelf._create
	create._next()
	for part in ["hair", "hat", "legs", "body"]:
		create._editor.open_part(part)
		await _wait(1.3)
		await _shot("create_" + part)
