class_name AsidePopup
extends LobbyPopup
## An older version of the game couldn't read a save, put it aside and began anew. Here it is again: does its owner want it back?

static var taken := false      ## everything that shows the other one has to be made anew
var _file := ""

func _init(found: Dictionary) -> void:
	super("We found an older save", 520)
	_file = found.file
	taken = false
	var toys: String = LobbyKit.t("%d toys" if found.toys != 1 else "%d toy") % found.toys
	for text: String in [LobbyKit.t("An older version of the game had put it aside: %s, the best of level %d, last played on %s.") % [toys, found.level, _day(found.date)],
			LobbyKit.t("The save you have now is kept, too.")]:
		var line := LobbyKit.wrapped(LobbyKit.as_is(UiKit.label(text, 20)))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(line)
	buttons([["Leave it", UiKit.SAND, "ui_back", func(): Profile.leave_aside(_file)], ["Bring it back", UiKit.TEAL, "ui_equip", func(): taken = Profile.bring_back(_file)]])

static func _day(date: Dictionary) -> String:
	return ("%02d/%02d/%d" % [date.day, date.month, date.year]) if TranslationServer.get_locale().begins_with("pt") else "%d-%02d-%02d" % [date.year, date.month, date.day]
