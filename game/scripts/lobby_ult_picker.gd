class_name LobbyUltPicker
extends LobbyPopup
## Chooses which of the three ultimates this build uses.

func _init(to_the_tree: Callable) -> void:
	super("Ultimate of this build", 600)
	for id in GameData.classes()[Profile.data["class"]].ultimates:
		var info := GameData.ultimate(id)
		var known := LobbyTree.knows(id)
		var used: bool = Profile.build().ult == id
		var b := LobbyKit.button("", UiKit.GOLD if used else UiKit.SAND if known else Color("cbb9b0"), 20, "ui_equip" if known else "ui_click")
		b.custom_minimum_size.y = 96
		var line := LobbyKit.row(12)
		line.add_child(LobbyKit.centered(IconView.new("ultimate", id, 68)))
		var words := LobbyKit.column(-1)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		LobbyKit.grow(words)
		line.add_child(words)
		words.add_child(LobbyKit.trimmed(LobbyKit.title(info.name, 22)))
		var text := LobbyKit.wrapped(UiKit.label(info.text, UiKit.SMALL))
		text.add_theme_constant_override("line_spacing", -3)
		words.add_child(text)
		if not known:
			words.add_child(LobbyKit.trimmed(UiKit.label("Learn it at the bottom of your class branch.", UiKit.SMALL, LobbyKit.BAD)))
		if used or not known:
			line.add_child(LobbyGlyph.new("check" if used else "lock", 28, LobbyKit.GOOD if used else UiKit.INK))
		LobbyKit.fill(b, line, Vector4(12, 4, 14, 10))
		b.pressed.connect(func():
			close()
			if known:
				Profile.choose_ult(id)
			else:
				to_the_tree.call(id))
		body.add_child(b)
		if used:
			b.ready.connect(func(): b.grab_focus(true), CONNECT_DEFERRED)
	buttons([["Close", UiKit.SAND, "ui_back", null]])
