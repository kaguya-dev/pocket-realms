extends Node
## Development only: the Build and Look pages without a window. Sums add up, presses do what they say, and
## everything fits for every class, language, size and level.
##   LIMIT=60 tools/run --headless res://dev/build_check.tscn -- --autopilot=none --port=43010

const SIZES := {"wide": [Vector2i(1280, 720), "normal"], "phone": [Vector2i(1600, 720), "large"], "large": [Vector2i(1280, 720), "large"], "narrow": [Vector2i(1280, 960), "large"]}

var failures := 0
var lobby: Node

func ok(good: bool, what: String) -> void:
	print("PASS  " if good else "FAIL  ", what)
	failures += int(not good)

func wait(seconds: float) -> void: await get_tree().create_timer(seconds).timeout

func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	_sums()
	BuildPeek.dress("guard", 12)
	Net.host()
	while get_tree().current_scene == null:
		await get_tree().process_frame
	await wait(1.0)
	lobby = get_tree().current_scene
	await _presses()
	for size in SIZES:
		await _fits(size)
	print("DONE failures=%d" % failures)
	get_tree().quit(1 if failures else 0)

func _sums() -> void:
	var wrong := []
	for cls in GameData.classes():
		for level in [1, 12, 30, 50]:
			BuildPeek.dress(cls, level)
			for index in Profile.BUILDS:
				var loadout := LobbySums.loadout_of(index)
				var stats := Stats.compute(loadout)
				for stat in Stats.NAMES:
					var sum: float = LobbySums.sources(loadout, stat).reduce(func(all, line): return all + line[1], 0.0)
					if absf(sum - stats[stat]) > 0.002:
						wrong.append([cls, level, stat, sum, stats[stat]])
	ok(wrong.is_empty(), "every total is the sum of what it says gives it %s" % str(wrong.slice(0, 3)))
	ok(LobbySums.change(Profile.loadout(), Profile.loadout()).is_empty(), "a build is no better than itself")
	var better := Profile.loadout().duplicate(true)
	better.equip.charm = {"id": "marble_heart", "rarity": 3, "level": 30, "affixes": []}
	better.equip.armor = {}
	var weaker := better.duplicate(true)
	weaker.equip.charm = {}
	ok(LobbySums.change(weaker, better).get("max_hp", 0.0) > 0.0 and LobbySums.change(better, weaker).max_hp < 0.0, "arrows point the right way")

func _presses() -> void:
	lobby.open_page("build")
	await wait(0.2)
	var page: LobbyBuild = lobby._pages.build
	var d: Dictionary = Profile.data
	Profile.reset_talents()
	d.branches = []
	d.specs = {}
	d.gadgets = {}
	d.gold = 5000
	Profile.changed.emit()
	await wait(0.2)
	var tree := page.tree
	tree.press("thick_tin", false)
	ok(tree.shown == "thick_tin" and Profile.talent("thick_tin") == 0, "the first press only explains")
	tree.press("thick_tin", true)
	ok(Profile.talent("thick_tin") == 1, "the next one puts a point in")
	tree.press("bodyguard", true)
	ok(Profile.talent("bodyguard") == 0 and "point" in tree._card._why.text, "a shut row says how many points it needs: " + tree._card._why.text)
	tree._card.minus.pressed.emit()
	tree.press("thick_tin", false)
	tree._card.minus.pressed.emit()
	ok(Profile.talent("thick_tin") == 0, "a point can be taken back")
	tree.press("might", true)
	ok(lobby._popup != null and d.gold == 5000, "a shut branch asks before it takes gold")
	lobby._popup.bar.get_child(-1).pressed.emit()
	await wait(0.2)
	ok("body" in d.branches and d.gold == 4850, "and opens")
	for id in ["thick_tin", "spiky_shell", "shield_bash"]:
		for i in 3: tree.add(id)
	tree.add("guard_magnet")
	ok(Profile.build().ult == "guard_magnet", "a learned ultimate is used at once")
	tree.press("guard", true)
	ok(Profile.build().ult == "guard", "and the first one can be used again")
	page.pick_ultimate()
	await wait(0.2)
	lobby._popup.body.get_child(2).pressed.emit()
	await wait(0.2)
	ok(Profile.build().ult == "guard_magnet", "the list of ultimates chooses too")
	page.pick_ultimate()
	await wait(0.2)
	lobby._popup.body.get_child(1).pressed.emit()
	await wait(0.2)
	ok(page.tab == "perks" and tree.shown == "guard_parade" and Profile.build().ult == "guard_magnet", "one that isn't known leads to the tree")
	tree.take_back("thick_tin")
	ok(Profile.talent("thick_tin") == 3 and "still need" in tree._card._why.text, "a point others lean on stays, and says why")
	ok(page._badges.paths.count == 1 and lobby._tags.build.count >= 1, "a path that waits shows on the tab and the tag")
	page.show_tab("paths")
	ok(page.paths.first_focus() == page.paths.cards["10/paladin"], "the choice that waits is lit first")
	page.paths.press(20, "captain")
	ok(lobby._popup == null, "level 20 is still far")
	page.paths.press(10, "paladin")
	await wait(0.2)
	ok(lobby._popup != null and d.specs.is_empty(), "choosing a path is asked first")
	lobby._popup.bar.get_child(-1).pressed.emit()
	await wait(0.2)
	ok(d.specs.get("10") == "paladin" and page._badges.paths.count == 0, "then it is yours")
	page.show_tab("gadgets")
	page.gadgets.put(1, "bomb")
	page.gadgets.upgrade("bomb")
	ok(Profile.build().abilities[1] == "bomb" and Profile.gadget_step("bomb") == 1, "gadgets go on a key and get better")
	d.gold = 10
	page.gadgets.upgrade("bomb")
	ok(Profile.gadget_step("bomb") == 1, "without gold they don't")
	page.show_tab("sum")
	await wait(0.2)
	for stat in page.totals.numbers:
		if page.totals.numbers[stat].is_visible_in_tree():
			page.totals._tell(stat)
			await get_tree().process_frame
			if not page.totals._note.visible or page.totals._note._lines.get_child_count() < 2:
				ok(false, "%s says where it comes from" % stat)
	ok(true, "every number says where it comes from")
	page.show_tab("perks")
	page._golden.pressed.emit()
	await wait(0.2)
	ok(lobby._popup is LobbyMastery and lobby._popup.body.get_child_count() == 7 and lobby._popup.bar.get_child_count() == 1, "the way to a Golden Toy has six feats")
	lobby._popup.close()
	for feat in Mastery.list("guard"):
		d.feats[feat.id] = float(feat.goal)
	d.feats.worlds = GameData.WORLDS.duplicate()
	d.level = 20
	Profile.changed.emit()
	page._golden.pressed.emit()
	await wait(0.2)
	lobby._popup.bar.get_child(-1).pressed.emit()
	await wait(0.2)
	ok(Mastery.is_golden(d) and not d.gold_toy and not Profile.loadout().golden, "a golden one can go back to its own colours")

	var hat: Array = GameData.looks().parts.hat[-1]
	var real := hat.duplicate()
	if hat.size() == 2:      # nothing costs gems yet, so for a moment this one does
		hat.append({"world": "haunted", "gems": 12})
	var dear: Dictionary = LobbyMirror.all()[0]
	lobby.open_page("look")
	lobby._pages.look._go_shopping(dear.part, dear.choice)
	await wait(0.2)
	ok(lobby.page == "shop" and lobby._pages.shop._mirror._picked == [dear.part, dear.choice], "a look that has to be bought is tried on at the shop's mirror")
	hat.assign(real)
	lobby.open_page("build")

## Nothing falls off, nothing is too small, and only short screens scroll.
func _fits(size: String) -> void:
	Settings.set_value("ui_size", SIZES[size][1])
	get_window().size = SIZES[size][0]
	await wait(0.4)
	for locale in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		lobby._check_made()
		for cls in GameData.classes():
			for level in [1, 12, 30]:
				BuildPeek.dress(cls, level)
				lobby.open_page("build")
				await get_tree().process_frame
				for tab in ["perks", "paths", "gadgets", "sum"]:
					lobby._pages.build.show_tab(tab)
					await get_tree().process_frame
					await get_tree().process_frame
					_look_over("%s %s %s %d %s" % [size, locale, cls, level, tab], lobby._pages.build)
					if tab == "paths":
						lobby._pages.build.paths._show_half(true)
						await get_tree().process_frame
						await get_tree().process_frame
						_look_over("%s %s %s %d far paths" % [size, locale, cls, level], lobby._pages.build)
						lobby._pages.build.paths._show_half(false)
		BuildPeek.dress("guard", 30)
		lobby.open_page("build")
		for id in GameData.abilities():
			var sign := LobbyGadgetSteps.new(lobby._pages.build.gadgets, id)
			lobby.popup(sign)
			await wait(0.3)      # it swells up first
			_look_over("%s %s steps of %s" % [size, locale, id], sign)
			sign.close()
			await get_tree().process_frame
		lobby.open_page("look")
		for group in LobbyEditor.PARTS:
			var editor: LobbyEditor = lobby._pages.look._editor
			editor.open_group(group)
			for part in LobbyEditor.PARTS[group]:
				if group != "body":
					editor.open_part(part[0])
				await get_tree().process_frame
				await get_tree().process_frame
				_look_over("%s %s look %s" % [size, locale, part[0]], lobby._pages.look)
				_no_scroll(lobby._pages.look.get_child(0), "%s %s look %s" % [size, locale, part[0]])
	ok(true, "looked over " + size + " " + str(get_viewport().get_visible_rect().size))

## The Look page never scrolls down, whatever the screen.
func _no_scroll(frame: Control, where: String) -> void:
	for window: ScrollContainer in frame.find_children("*", "ScrollContainer", true, false):
		if window.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and window.is_visible_in_tree():
			var over: float = window.get_child(0).get_combined_minimum_size().y - window.size.y
			if over > 1.0:
				ok(false, "%s: scrolls down by %d" % [where, over])

func _look_over(where: String, page: Control) -> void:
	failures += MenuAudit.report(page, where, true)
	var short := get_viewport().get_visible_rect().size.y < 640.0
	for node: Control in page.find_children("*", "Control", true, false):
		if not node.is_visible_in_tree():
			continue
		var box := node.get_global_rect()
		if node is ScrollContainer and node.get_child_count() > 0:
			var over: float = node.get_child(0).get_combined_minimum_size().y - node.size.y
			if over > 1.0 and not short and not where.begins_with("narrow"):
				ok(false, "%s: scrolls by %d" % [where, over])
		elif node is Label and node.text != "" and not node.clip_text:
			var need: float = node.get_line_count() * node.get_line_height() + (node.get_line_count() - 1) * node.get_theme_constant("line_spacing")
			var parent := node.get_parent_control()
			if node.max_lines_visible < 0 and parent.get_global_rect().grow(3.0).end.y < box.position.y + minf(need, box.size.y):
				ok(false, "%s: text runs out of its box: %s" % [where, node.text.left(40)])
	# What stands on a button has to fit on it.
	for button: Button in page.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.get_child_count() > 0:
			var need: Vector2 = Vector2.ZERO
			for inside: Control in button.find_children("*", "BoxContainer", true, false):
				need = need.max(inside.get_combined_minimum_size())
			if need.x > button.size.x or need.y > button.size.y:
				ok(false, "%s: %s holds more than fits: %s in %s" % [where, button.tooltip_text, need, button.size])
	var frame: Control = page.get_child(0)
	if frame.size.y > page.size.y + 0.5:
		ok(false, "%s: too tall by %d" % [where, frame.size.y - page.size.y])
	if frame.get_combined_minimum_size().x > page.size.x + 0.5:
		ok(false, "%s: too wide by %d" % [where, frame.get_combined_minimum_size().x - page.size.x])
