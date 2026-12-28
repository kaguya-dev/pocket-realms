class_name RoadLetter
extends LobbyPopup
## Once, in the lobby, after a save from before 0.8.0 came along: what the new road did with it, and the Pioneer set.

const PICTURES := ["hat", "cape"]

static func due() -> bool: return Profile.account.pioneer.get("told") == false and Profile.has_character()

func _init() -> void:
	super("The worlds are in line!", 680)
	body.add_theme_constant_override("separation", 9)
	var news: Dictionary = Profile.account.pioneer
	_say("They now lie on one road, each a little harder than the one before. Whatever you have beaten stays open.")
	var shut: Array = news.get("shut", []).filter(func(w): return w in GameData.WORLDS)
	if shut:
		_say(LobbyKit.t("Shut again until you get there: %s.") % ", ".join(shut.map(func(w): return LobbyKit.t(GameData.world(w).name))))
		var pay := LobbyKit.row(8)
		pay.alignment = BoxContainer.ALIGNMENT_CENTER
		pay.add_child(LobbyKit.title("For the trouble:", 20))
		pay.add_child(LobbyKit.centered(IconView.new("gem", "", 32)))
		pay.add_child(LobbyKit.title("+%d" % int(news.gems), 24))
		body.add_child(pay)
	var set := LobbyKit.row(14)
	for part in PICTURES:
		set.add_child(Picture.new(part, OldSaves.PARTS[part]))
	body.add_child(set)
	var yours := LobbyKit.wrapped(UiKit.label("The Pioneer set is yours: a hat, a cape and a colour for your key. Only those who played before 1.0 have it.", 19))
	yours.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	set.add_child(yours)
	buttons([["Later", UiKit.SAND, "ui_back", null], ["Wear it", UiKit.TEAL, "ui_equip", _wear]])
	closed.connect(func():
		Profile.account.pioneer.told = true
		Profile.save(true))

func _say(text: String) -> void:
	var line := LobbyKit.wrapped(UiKit.label(text, 19))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(line)

func _wear() -> void:
	for part in OldSaves.PARTS:
		Profile.set_look(part, OldSaves.PARTS[part])

class Picture extends Control:
	var _key := []

	func _init(part: String, choice: String) -> void:
		_key = [part, choice]
		custom_minimum_size = Vector2(112, 112)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		var studio := LookPhotos.open()
		if studio and LookPhotos.photo(_key[0], _key[1]) == null:
			studio.order(_key[0], _key[1])
			studio.photo_taken.connect(func(key): if key == "%s:%s" % _key: queue_redraw())

	func _draw() -> void:
		draw_circle(size / 2.0, 54.0, Color("f0895a", 0.55), true, -1, true)
		var picture := LookPhotos.photo(_key[0], _key[1])
		if picture:
			draw_texture_rect(picture, Rect2(Vector2(4, 4), Vector2(104, 104)), false)
