class_name LobbyShop
extends LobbyPage
## Tic's toy stall. The goods stand on real shelves (see ShopStall); this lays a button and a price tag
## over each, and a card at the side that says what you hold in your hand.

const SIDE := 336.0              ## width of the card
const SIDE_MIRROR := 420.0
const SLEEPY := 32.0             ## seconds without anybody touching anything
const ASLEEP := 46.0
const HOOT_EVERY := 25000        ## ms: she hoots now and then, not at every sale

static var _hooted := -HOOT_EVERY

var stall: ShopStall
var _spots := {}                 # key -> {button, tag}
var _many := 1                # mystery crates at once
var _choices := {}            # the buttons on the crate's card
var _picked := ""
var _side := LobbyKit.column(10)
var _tabs: LobbyKit.Chips
var _card: PanelContainer
var _about := LobbyKit.column(7)
var _window := ScrollContainer.new()
var _why: Label
var _buy: Button
var _tidy: Button
var _mirror := LobbyMirror.new()
var _new_looks: LobbyKit.Badge
var _bubble := ShopTalk.new()
var _skip: Button
var _shown_offers := ""
var _quiet := 0.0                # seconds since anybody touched anything
var _next_mumble := 0.0
var _greeted := false

func setup(the_lobby: Node, _panel_width: float, _felt: Color) -> void:
	lobby = the_lobby
	width = 0.0
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stall = CraftLobby.stall()
	lobby.add_child(stall)
	stall.open(false)
	stall.burst.connect(_on_burst)
	build_page()

## The screen is being made again, or the lobby closes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(stall):
		stall.queue_free()

func covers() -> float: return SIDE

func uses_bench() -> bool: return false

func turn_toy(by: float) -> void: stall.turn(by)

func build_page() -> void:
	_bubble_under()
	for i in GameData.BELT.size():
		_spot(GameData.BELT[i])
	_spot("pocket")
	_spot("crate")
	for i in 3:
		_spot("offer_%d" % i)
	add_child(_side)
	_side.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_side.offset_top = TOP + 4.0
	_side.offset_bottom = -12.0
	_side.offset_right = -14.0
	_tabs = LobbyKit.Chips.new([["goods", "Toys"], ["mirror", "Mirror"]], "goods", 20, true)
	_tabs.picked.connect(_show_tab)
	_new_looks = LobbyKit.badge(_tabs.buttons.mirror)
	_side.add_child(_tabs)
	_card = LobbyKit.paper(LobbyKit.PAPER, 11)
	_side.add_child(_card)
	var stack := LobbyKit.column(9)
	_card.add_child(stack)
	_window.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(_window)
	_window.add_child(LobbyKit.inset(_about, 7, 6))
	_why = LobbyKit.wrapped(UiKit.label("", 17, LobbyKit.BAD))
	stack.add_child(_why)
	_buy = LobbyKit.button("", UiKit.TEAL, UiKit.BUTTON, "")
	_buy.custom_minimum_size.y = LobbyKit.tap(62)
	_buy.pressed.connect(_buy_picked)
	stack.add_child(_buy)
	_tidy = LobbyKit.SignedButton.new("bag", "Tidy up", UiKit.SAND, 22)
	_tidy.custom_minimum_size.y = LobbyKit.tap(58)
	_tidy.pressed.connect(func(): lobby.popup(LobbyGear.TidyUp.new()))
	stack.add_child(_tidy)
	_side.add_child(_mirror)
	stall.life.add(stall.tic, 1.0, 1.05, _poke_tic)
	_mirror.trying.connect(func(_part, _choice): _dress())
	_mirror.chosen.connect(func(): _tic("look", "mirror", 0.45))
	_mirror.too_dear.connect(func(): _tic("poor", "gems"))
	_mirror.bought.connect(_sold_look)
	_about.minimum_size_changed.connect(_fit_card.call_deferred)
	resized.connect(_place)
	_skip = Button.new()             # while the crate shakes, any press anywhere goes on
	_skip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		_skip.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_skip.set_meta("sfx", "")
	_skip.visible = false
	_skip.tooltip_text = ""
	_skip.pressed.connect(func(): stall.hurry())
	add_child(_skip)

func _bubble_under() -> void:
	add_child(_bubble)
	_bubble.z_index = 1

# --- Opening and closing -------------------------------------------------------------------------------------

func opened() -> void:
	lobby.stage.visible = false
	Sound.music("shop")
	stall.open(true)
	_tabs.chosen = "goods"
	_picked = ""
	_quiet = 0.0
	_shown_offers = ""
	_mirror.let_go()
	_show_tab("goods", false)
	pick(_first_offer(), false)
	get_tree().create_timer(0.7).timeout.connect(func(): if visible and not _greeted: _greeted = true; _tic("hello", "hello"))

func closed() -> void:
	stall.hurry()
	stall.open(false)
	Sound.music("menu")
	lobby.stage.visible = true
	lobby.stage.cam.current = true
	_greeted = false
	_bubble.hush()

func first_focus() -> Control:
	return _mirror.first_focus() if stall.at_mirror else _spots[_picked].button if _spots.has(_picked) else _spots.oil_can.button

func _show_tab(id: String, glide := true) -> void:
	stall.go_to_mirror(id == "mirror")
	_mirror.visible = id == "mirror"
	_card.visible = id == "goods"
	for key in _spots:
		_spots[key].button.visible = id == "goods"
	_bubble.hush()
	_place(glide)
	if id == "mirror":
		_dress()
	else:
		_mirror.let_go()

## From the Look page: straight to the mirror, with this already tried on.
func show_look(part: String, choice: String) -> void:
	for one in LobbyMirror.all():
		if one.part == part and one.choice == choice:
			_tabs.chosen = "mirror"
			_show_tab("mirror", false)
			_mirror._show_world(one.world)
			_mirror.pick(part, choice)
			return

func _dress() -> void:
	if not stall.at_mirror:
		return
	var mine := Loadout.clean(Profile.loadout())
	if _mirror._picked:
		mine.look[_mirror._picked[0]] = _mirror._picked[1]
		if _mirror._picked[0] == "hat":
			mine.look.hide.hat = true
	stall.dress(mine)

# --- Where things are --------------------------------------------------------------------------------------------

func _place(glide := false) -> void:
	if not is_inside_tree():
		return
	var side := SIDE_MIRROR if stall.at_mirror else SIDE
	_side.offset_left = -side - 14.0
	var screen := get_viewport_rect().size
	stall.frame(1.0 - (side + 24.0) / screen.x, (TOP - 8.0) / screen.y, (14.0 if LobbyKit.touch() else 40.0) / screen.y, glide)
	_fit_card()

func _fit_card() -> void:
	var rest := size.y - TOP - 16.0 - LobbyKit.tap() - 10.0 - 50.0
	for node: Control in [_why, _buy, _tidy]:
		if node.visible:
			rest -= node.get_combined_minimum_size().y + 9.0
	_window.custom_minimum_size.y = clampf(_about.get_combined_minimum_size().y + 12.0, 60.0, maxf(rest, 100.0))

func _process(delta: float) -> void:
	if not visible:
		return
	var least := LobbyKit.tap()
	for key in _spots:
		var button: Button = _spots[key].button
		if button.visible:
			var at := _rect(key)
			if at.size.x < least:
				at = at.grow_individual((least - at.size.x) / 2.0, 0, (least - at.size.x) / 2.0, 0)
			button.position = at.position - global_position
			button.size = at.size
	var room := Rect2(Vector2(8, TOP + 2.0), Vector2(size.x - 24.0 - (SIDE_MIRROR if stall.at_mirror else SIDE), size.y - TOP))
	if not stall.at_mirror:      # beside the goods, never over them
		for key in _spots:
			if _spots[key].button.visible and _spots[key].button.position.y < size.y * 0.6:
				room.end.x = minf(room.end.x, maxf(_spots[key].button.position.x - 6.0, 200.0))
	_bubble.place(stall.tic_on_screen() - global_position, room)
	_get_sleepy(delta)

func _rect(key: String) -> Rect2:
	if key == "crate":
		return stall.rect_of(ShopStall.CRATE, 1.3, 1.25, 0.42)
	if key.begins_with("offer"):
		return stall.rect_of(ShopStall.spot_of("low", int(key.get_slice("_", 1))), 1.55, 1.3, 0.38)
	var index := GameData.BELT.find(key)
	return stall.rect_of(ShopStall.spot_of("high", index if index >= 0 else 4), 1.14, 1.22, 0.38)

func _spot(key: String) -> void:
	var b := Button.new()
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", LobbyKit.focus_ring(14))
	b.tooltip_text = _name_of(key)
	b.pressed.connect(func(): pick(key))
	add_child(b)
	var tag := PriceTag.new()
	b.add_child(tag)
	tag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	tag.offset_top = -32.0
	_spots[key] = {"button": b, "tag": tag}

func _name_of(key: String) -> String:
	if GameData.consumables().has(key):
		return GameData.consumables()[key].name
	return {"pocket": "Extra pocket", "crate": "Mystery crate"}.get(key, "Special offer")

# --- Tic ------------------------------------------------------------------------------------------------------------

## A reaction and some words. With `chance` below 1 she often says nothing.
func _tic(move: String, words: String, chance := 1.0) -> void:
	stall.tic.act(move)
	if words != "" and randf() <= chance:
		_bubble.say(words)

func _hoot() -> void:
	if Time.get_ticks_msec() - _hooted > HOOT_EVERY:
		_hooted = Time.get_ticks_msec()
		get_tree().create_timer(0.75).timeout.connect(func(): if visible: Sound.play("tic_hoot"))

func _poke_tic(_node: Node3D) -> void:
	if not stall.tic.is_busy():
		_hoot()
		_tic("look", "poked")

func _sold() -> void:
	Sound.play("ui_buy")
	_hoot()
	_tic("buy", "buy")

func _sold_look() -> void:
	stall.admire()
	_sold()

## Any press or movement keeps her awake; only a press wakes her.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var press := event.is_pressed() and not event.is_echo() and (event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton or event is InputEventScreenTouch)
	if press and stall.tic.asleep:
		_quiet = 0.0
		_tic("wake", "wake")
	elif press or not stall.tic.asleep and (event is InputEventMouseMotion or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_quiet = 0.0

func _get_sleepy(delta: float) -> void:
	var tic := stall.tic
	if lobby._popup or stall.is_opening():
		_quiet = 0.0
	_quiet += delta
	tic.drowsy = clampf((_quiet - SLEEPY) / (ASLEEP - SLEEPY), 0.0, 1.0) if not tic.asleep else 0.0
	if tic.asleep:
		_next_mumble -= delta
		if _next_mumble < 0.0:
			_next_mumble = randf_range(9.0, 15.0)
			_bubble.say("asleep")
	elif _quiet > ASLEEP:
		tic.fall_asleep()
		_next_mumble = 5.0
	elif not tic.is_busy() and randf() < delta / 14.0:
		tic.act("fix" if randf() < 0.5 else "look")

# --- What is for sale -------------------------------------------------------------------------------------------------

func _offer(key: String) -> Dictionary:
	var list := Offers.deals()
	var index := int(key.get_slice("_", 1))
	return list[index] if key.begins_with("offer") and index < list.size() else {}

func _first_offer() -> String:
	for i in 3:
		var deal := _offer("offer_%d" % i)
		if not deal.is_empty() and not deal.get("sold", false):
			return "offer_%d" % i
	return "crate"

func pick(key: String, by_hand := true) -> void:
	if by_hand and key == _picked and InputMode.is_pad():
		_buy.grab_focus()
	_picked = key
	stall.pick_up(key)
	refresh()

func refresh() -> void:
	if not visible:
		return
	_fill_shelves()
	_mirror.refresh()
	_new_looks.count = Profile.new_looks().size()
	if stall.at_mirror:
		_dress()
	_fill_card()

func _fill_shelves() -> void:
	for i in GameData.BELT.size():
		var id: String = GameData.BELT[i]
		var kind: Dictionary = GameData.consumables()[id]
		if not stall._goods.has(id):
			stall.show_good(id, ShopStall.spot_of("high", i), ShopGoods.make("consumable", id))
		var full: bool = Profile.count(id) >= int(kind.stack)
		_spots[id].tag.show_price(Prices.thing(id, Profile.data.level), "Full" if full else "", Profile.data.gold >= Prices.thing(id, Profile.data.level))
	var pockets: int = Profile.data.pockets
	var all := pockets >= Prices.POCKETS.size()
	if not stall._goods.has("pocket"):
		stall.show_good("pocket", ShopStall.spot_of("high", 4), ShopGoods.make("pocket"))
	var price: int = 0 if all else Prices.now(Prices.POCKETS[pockets])
	_spots.pocket.tag.show_price(price, "All sewn on" if all else "", Profile.data.gold >= price)
	_spots.crate.tag.show_price(Profile.mystery_price(), "", Profile.data.gold >= Profile.mystery_price())
	var offers := Offers.deals()
	var now := str(offers.map(func(d): return [d.kind, d.get("item", {}).get("uid"), d.get("goods"), d.get("sold")]))
	for i in 3:
		var key := "offer_%d" % i
		var deal: Dictionary = offers[i] if i < offers.size() else {}
		_spots[key].button.disabled = deal.is_empty()
		_spots[key].tag.visible = not deal.is_empty()
		if deal.is_empty():
			stall.show_good(key, Vector3.ZERO, null)
			continue
		_spots[key].tag.show_price(int(deal.price), "Sold" if deal.sold else "", Profile.data.gold >= int(deal.price), int(deal.get("was", 0)) > 0)
		if now != _shown_offers:
			stall.show_good(key, ShopStall.spot_of("low", i) + Vector3(0, 0.13, 0.05), null if deal.sold else _model(deal), 1.02)
	_shown_offers = now

func _model(deal: Dictionary) -> Node3D:
	match deal.kind:
		"bundle": return ShopGoods.bundle(deal.goods)
		"crate": return ShopGoods.crate(true)
	return ShopGoods.make("item", deal.item.id, int(deal.item.rarity))

# --- The card ------------------------------------------------------------------------------------------------------------

func _fill_card() -> void:
	LobbyKit.clear(_about)
	_why.text = ""
	_tidy.visible = false
	_buy.visible = true
	if GameData.consumables().has(_picked):
		_card_useful(_picked)
	elif _picked == "pocket":
		_card_pocket()
	elif _picked == "crate":
		_card_crate(false, Profile.crates_price(_many))
	else:
		_card_offer(_offer(_picked))
	_why.visible = _why.text != ""
	_fit_card.call_deferred()

func _heading(name: String, icon: Control = null, under := "", ink := UiKit.MUTED) -> void:
	var line := LobbyKit.row(10)
	if icon:
		line.add_child(icon)
	var words := LobbyKit.column(-1)
	LobbyKit.grow(words)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_child(LobbyKit.wrapped(LobbyKit.title(name, 25)))
	if under != "":
		words.add_child(LobbyKit.wrapped(UiKit.label(under, UiKit.SMALL, ink)))
	line.add_child(words)
	_about.add_child(line)

func _say(text: String, ink := UiKit.INK) -> void:
	_about.add_child(LobbyKit.wrapped(UiKit.label(text, UiKit.BODY, ink)))

func _card_useful(id: String) -> void:
	var kind: Dictionary = GameData.consumables()[id]
	var have := Profile.count(id)
	_heading(kind.name, IconView.new("consumable", id, 58), LobbyKit.t("Have %d/%d") % [have, kind.stack])
	_say(kind.text)
	_say(LobbyKit.t("Ready again after %d seconds, sooner on Cosy and Lively.") % int(kind.rest), UiKit.MUTED)
	if id == "spare_key":
		_about.add_child(_alone_sign())
	else:
		var line := LobbyKit.row(8)
		line.add_child(LobbyKit.centered(HudKeycap.new("belt_%d" % (GameData.BELT.find(id) + 1), UiKit.SMALL)))
		line.add_child(LobbyKit.wrapped(UiKit.label("Used from your belt during a mission.", UiKit.SMALL, UiKit.MUTED)))
		_about.add_child(line)
	_offer_for(Prices.thing(id, Profile.data.level), "belt" if have >= kind.stack else "")

## Nobody should buy one for a party and only find out later.
func _alone_sign() -> Control:
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiKit.block(UiKit.GOLD, 12, 10, 6))
	var line := LobbyKit.row(9)
	sheet.add_child(line)
	line.add_child(LobbyGlyph.new("key", 26))
	var words := LobbyKit.column(-2)
	LobbyKit.grow(words)
	words.add_child(LobbyKit.wrapped(LobbyKit.title("Only when playing alone", 19)))
	words.add_child(LobbyKit.wrapped(UiKit.label("In a party, friends wind you up again.", UiKit.SMALL)))
	line.add_child(words)
	return sheet

func _card_pocket() -> void:
	var have: int = Profile.data.pockets
	var most := Prices.POCKETS.size()
	_heading("Extra pocket", null, LobbyKit.t("Have %d/%d") % [have, most])
	_say(LobbyKit.t("Room for %d more things in the bag of this toy. For good.") % Profile.POCKETS)
	var line := LobbyKit.row(8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(LobbyGlyph.new("bag", 26))
	line.add_child(LobbyKit.title(str(Profile.bag_size()), 24))
	if have < most:
		line.add_child(LobbyGlyph.new("right", 18, LobbyKit.GOOD))
		line.add_child(LobbyKit.title(str(Profile.bag_size() + Profile.POCKETS), 24, LobbyKit.GOOD))
	_about.add_child(line)
	if have < most:
		_offer_for(Prices.now(Prices.POCKETS[have]), "")
	else:
		_buy.visible = false

## How many at once, and what should happen without asking.
func _crate_choices() -> void:
	var line := LobbyKit.Chips.new([["1", "x1"], ["5", "x5"], ["10", "x10"]], str(_many), 21, true)
	line.picked.connect(func(id):
		_many = int(id)
		_fill_card()
		_after_choice("many", id))
	_about.add_child(line)
	_choices = {"many": line}
	if _many == 10:
		_about.add_child(LobbyKit.wrapped(UiKit.label("Ten for the price of nine.", UiKit.SMALL, LobbyKit.GOOD)))
	for one in [["crate_sell", "Sell right away", {"off": "Nothing", "plain": "Plain", "polished": "Up to Polished"}], ["crate_show", "Shake the crate", {"on": "Yes", "off": "Skip it"}]]:
		var now: String = Settings.get_value(one[0])
		var b := LobbyKit.button("%s: %s" % [LobbyKit.t(one[1]), LobbyKit.t(one[2][now])], UiKit.SAND if now == one[2].keys()[0] else UiKit.GOLD, UiKit.SMALL, "ui_hover")
		b.custom_minimum_size.y = LobbyKit.tap(40)
		b.pressed.connect(func():
			var all: Array = one[2].keys()
			Settings.set_value(one[0], all[(all.find(now) + 1) % all.size()])
			_fill_card()
			_after_choice(one[0], ""))
		_about.add_child(b)
		_choices[one[0]] = b
	if Settings.get_value("crate_sell") != "off":
		_about.add_child(LobbyKit.wrapped(UiKit.label("What is better than yours always stays.", UiKit.SMALL, UiKit.MUTED)))

## The card was made anew, so the finger goes back to where it was.
func _after_choice(what: String, id: String) -> void:
	var b: Button = _choices.many.buttons[id] if what == "many" else _choices[what]
	b.grab_focus.call_deferred(true)

func _card_crate(golden: bool, price: int, sold := false) -> void:
	_heading("Golden crate" if golden else "Mystery crate", null, "Always Gilded or better" if golden else "")
	_say("Nobody knows what is inside, but it shines through the cracks." if golden else "One item near your level. It could even be a Masterwork.")
	if not golden:
		_crate_choices()
	_offer_for(price, "sold" if sold else "bag" if Profile.data.bag.size() + (1 if golden else _many) > Profile.bag_size() else "", "Open")

func _card_offer(deal: Dictionary) -> void:
	if deal.is_empty():
		_buy.visible = false
		return
	var sold: bool = deal.get("sold", false)
	var why := Offers.why_not(deal)
	match deal.kind:
		"crate":
			_card_crate(true, int(deal.price), sold)
		"bundle":
			_heading("Bag of useful things", null, "Special offer", LobbyKit.BAD)
			for id in deal.goods:
				var line := LobbyKit.row(8)
				line.add_child(IconView.new("consumable", id, 40))
				line.add_child(LobbyKit.wrapped(LobbyKit.title(GameData.consumables()[id].name, 19)))
				line.add_child(LobbyKit.title("x%d" % int(deal.goods[id]), 21))
				for part: Control in line.get_children():
					part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				_about.add_child(line)
			_offer_for(int(deal.price), why if why != "gold" else "", "Buy", int(deal.was))
		"item":
			var item: Dictionary = deal.item
			var worn := Profile.equipped(LobbyItems.slot_of(item))
			_heading(GameData.items()[item.id].name, LobbyItems.icon(item, 62), LobbyItems.grade(item), LobbyItems.rarity_ink(item))
			if not sold:
				_about.add_child(ForMe.Ribbon.new(item))
			if LobbyItems.slot_of(item) == "weapon":
				_about.add_child(GearLines.damage_sign(item))
			for line in GearLines.rows(item, worn, 17):
				_about.add_child(line)
			_say(GameData.items()[item.id].text, UiKit.MUTED)
			_offer_for(int(deal.price), why if why != "gold" else "", "Buy", int(deal.was))
	if sold:
		_why.text = "Already yours. Win a mission, and new offers come in."

## The button at the bottom, and why it can't be pressed. Being short of gold still lets you ask Tic.
func _offer_for(price: int, why: String, word := "Buy", was := 0) -> void:
	var missing: int = price - int(Profile.data.gold)
	LobbyKit.clear(_buy)
	_buy.disabled = why != "" and why != "belt"      # "Full" says why when it is pressed
	_buy.set_meta("sfx", "ui_error" if missing > 0 else "")
	LobbyKit.recolor(_buy, UiKit.SAND if missing > 0 or why != "" else UiKit.TEAL)
	var bright := missing <= 0 and why == ""
	var line := LobbyKit.row(8)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var text: String = {"sold": "Sold", "belt": "Full"}.get(why, word)
	line.add_child(_word(text, bright))
	if not why in ["sold", "belt"] or why == "belt" and was > 0:
		line.add_child(LobbyKit.centered(IconView.new("gold", "", 30)))
		if was > 0:
			line.add_child(Struck.new(str(was)))
		line.add_child(_word(str(price), bright))
	line.modulate.a = 1.0 if bright else 0.75
	LobbyKit.fill(_buy, line, Vector4(6, 3, 6, 9))
	match why:
		"bag":
			_why.text = "Your bag is full. Make some room first."
			_tidy.visible = true
			LobbyKit.enable(_tidy, not Profile.sellable(2).is_empty())
		"belt": _why.text = "Your belt has no room for this." if was > 0 else ""
		"": _why.text = LobbyKit.t("You need %d more gold.") % missing if missing > 0 else ""

func _word(text: String, bright: bool) -> Label:
	var out := UiKit.sign_text(text, 23, Color.WHITE) if bright else LobbyKit.title(text, 23)
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return out

func _buy_picked() -> void:
	if stall.is_opening():
		return
	if _is_full():
		_why.text = LobbyKit.t("Your belt holds %d of these. Use one on a mission, then there is room again.") % int(GameData.consumables()[_picked].stack) if GameData.consumables().has(_picked) else LobbyKit.t("Your belt has no room for this.")
		_why.visible = true
		_fit_card.call_deferred()
		LobbyKit.wiggle(_buy)
		Sound.play("ui_error")
		_tic("poor", "full")
		return
	if GameData.consumables().has(_picked):
		_settle(Profile.buy_consumable(_picked))
	elif _picked == "pocket":
		_settle(Profile.buy_pocket())
	elif _picked == "crate":
		var found := Profile.buy_crates(_many, ["off", "plain", "polished"].find(Settings.get_value("crate_sell")) - 1)
		if found.is_empty():
			_settle(false)
		else:
			_open_crate(found.items[0] if found.items.size() == 1 and _many == 1 else {}, false, found)
	else:
		var deal := _offer(_picked)
		if Offers.why_not(deal) != "":
			_settle(false)
			return
		var item := Offers.buy(deal)
		if deal.kind == "crate":
			_open_crate(item, true)
		else:
			_settle(true)
			if item.get("rarity", 0) == 3:
				_tic("rare", "rare")

func _is_full() -> bool:
	if GameData.consumables().has(_picked):
		return Profile.count(_picked) >= int(GameData.consumables()[_picked].stack)
	return _picked.begins_with("offer") and Offers.why_not(_offer(_picked)) == "belt"

func _settle(paid: bool) -> void:
	if paid:
		_sold()
	else:
		LobbyKit.wiggle(_buy)
		_tic("poor", "poor")

# --- The crate -----------------------------------------------------------------------------------------------------------------

## `found` is what Profile.buy_crates gave, when it wasn't just one thing.
func _open_crate(item: Dictionary, golden: bool, found := {}) -> void:
	var best: int = item.get("rarity", found.get("items", []).reduce(func(most, one): return maxi(most, int(one.rarity)), 0))
	if Settings.get_value("crate_show") == "off" and not golden:
		Sound.play("ui_buy")
		_reveal(item, found)
		return
	_skip.visible = true
	_skip.grab_focus(true)
	_side.visible = false
	for key in _spots:
		_spots[key].button.visible = false
	_tic("hide", "crate")
	Sound.play("ui_buy")
	if golden:
		stall.show_good(_picked, Vector3.ZERO, null)
	await stall.open_crate(best, golden)
	if not is_inside_tree():
		return
	_skip.visible = false
	_side.visible = true
	stall.put_crate_back()
	for key in _spots:
		_spots[key].button.visible = not stall.at_mirror
	if not visible:          # left while it was shaking; the thing is in the bag all the same
		return
	_reveal(item, found)

func _reveal(item: Dictionary, found: Dictionary) -> void:
	var box: LobbyPopup = Reveal.new(item) if item else Haul.new(found, func(): if visible and _picked == "crate": _buy_picked())
	lobby.popup(box)
	box.closed.connect(func():
		if visible:
			_focus.call_deferred())
	refresh()

func _on_burst(rarity: int) -> void:
	_bubble.hush()
	if rarity >= 3:
		_tic("rare", "rare")
	else:
		_tic("peek", "")

func _focus() -> void:
	if lobby._popup == null and visible:
		first_focus().grab_focus(true)

## What was in the crate, on turning rays in the colour of its rarity.
class Reveal extends LobbyPopup:
	var _item: Dictionary

	func _init(item: Dictionary) -> void:
		super("", 420)
		_item = item

	func _ready() -> void:
		Sound.play("item" if _item.rarity < 2 else "item_rare")
		var rays := Rays.new(Color(GameData.rarity(_item.rarity).color))
		body.add_child(rays)
		var short := get_viewport_rect().size.y <= 640.0
		if short:
			rays.custom_minimum_size.y = 118
		var icon := IconView.new("item", _item.id, 92 if short else 124, int(_item.rarity))
		rays.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		UiKit.pop_in(icon)
		for label: Label in [LobbyKit.wrapped(LobbyKit.title(GameData.items()[_item.id].name, 28)), UiKit.label(LobbyItems.grade(_item), 20, LobbyItems.rarity_ink(_item))]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			body.add_child(label)
		body.add_child(ForMe.Ribbon.new(_item))
		if LobbyItems.slot_of(_item) == "weapon":
			body.add_child(GearLines.damage_sign(_item, UiKit.BODY))
		for line in GearLines.rows(_item, Profile.equipped(LobbyItems.slot_of(_item))):
			body.add_child(line)
		buttons([["Into the bag", UiKit.SAND, "ui_back", null], ["Equip", UiKit.TEAL, "ui_equip", func(): Profile.equip(_item.uid)]])

## Everything that was in several crates, best first. Pressing a thing says what it is.
class Haul extends LobbyPopup:
	var cells: Array = []
	var _found: Dictionary
	var _again: Callable
	var _what := LobbyKit.wrapped(LobbyKit.title("", 21))
	var _grade := UiKit.label("", UiKit.SMALL)
	var _answer := LobbyKit.row(0)

	func _init(found: Dictionary, again: Callable) -> void:
		super("What was inside", 470)
		_found = found
		_again = again

	func _ready() -> void:
		var items := LobbyItems.sorted(_found.items)
		Sound.play("item_rare" if items and items[0].rarity >= 2 else "item")
		var grid := GridContainer.new()
		grid.columns = 5
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		body.add_child(grid)
		for item in items:
			var cell := LobbyItems.Cell.new(item, 70)
			cell.mark(false, Profile.better(item))
			cell.pressed.connect(_tell.bind(cell))
			grid.add_child(cell)
			cells.append(cell)
			UiKit.pop_in(cell, 0.04 * cells.size())
		for label: Label in [_what, _grade]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			body.add_child(label)
		body.add_child(_answer)
		if _found.sold > 0:
			var sold := LobbyKit.wrapped(UiKit.label(LobbyKit.t("%d sold right away for %d gold.") % [_found.sold, _found.gold], UiKit.BODY, UiKit.MUTED))
			sold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			body.add_child(sold)
		if cells:
			_tell(cells[0])
		buttons([["Into the bag", UiKit.TEAL, "ui_back", null], ["Again", UiKit.GOLD, "ui_hover", _again]])

	func _tell(chosen: LobbyItems.Cell) -> void:
		for cell in cells:
			cell.chosen = cell == chosen
		_what.text = GameData.items()[chosen.item.id].name
		_grade.text = LobbyItems.grade(chosen.item)
		LobbyKit.clear(_answer)
		_answer.add_child(ForMe.Ribbon.new(chosen.item))
		_grade.add_theme_color_override("font_color", LobbyItems.rarity_ink(chosen.item))

## Slowly turning rays behind a new item.
class Rays extends Control:
	var _color: Color
	var _time := 0.0

	func _init(color: Color) -> void:
		_color = color
		custom_minimum_size = Vector2(0, 170)

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2
		for i in 12:
			var a := TAU * i / 12.0 + _time * 0.35
			var tip := Color(_color, 0.0)
			draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.15) * 132, c + Vector2.from_angle(a + 0.15) * 132]), PackedColorArray([_color, tip, tip]))

## A price somebody crossed out.
class Struck extends Control:
	var _text := ""

	func _init(text: String) -> void:
		_text = text
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(UiKit.title_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 4, 28)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		draw_string(UiKit.title_font(), Vector2(2, 21), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(UiKit.INK, 0.75))
		draw_line(Vector2(0, 19), Vector2(size.x, 10), UiKit.CORAL.darkened(0.15), 3.5, true)

## The paper tag under a thing: a price, or a word when it isn't for sale. Red paper means it is cheaper now.
class PriceTag extends Control:
	var _price := 0
	var _word := ""
	var _can := true
	var _cheap := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_price(price: int, word: String, can: bool, cheap := false) -> void:
		_price = price
		_word = word
		_can = can
		_cheap = cheap
		queue_redraw()

	func _draw() -> void:
		var font := UiKit.title_font()
		var text := tr(_word) if _word != "" else str(_price)
		var letters := 19
		var coin := 0.0 if _word != "" else 25.0
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		while wide + coin + 22.0 > size.x + 14.0 and letters > 13:
			letters -= 1
			wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		var box := Rect2(Vector2((size.x - wide - coin - 24.0) / 2.0, 0), Vector2(wide + coin + 24.0, 31))
		var paper := Color("c9b69a") if _word != "" else Color("ff8d6e") if _cheap else LobbyKit.PAPER
		draw_style_box(UiKit.block(paper, 9, 0, 6), box)
		var x := box.position.x + 11.0
		if coin > 0.0:
			for part in HudIconArt.parts("gold"):
				HudArt.fill(get_canvas_item(), HudArt.moved(part[0], Vector2(x + 9, 14.5), 11.5), part[1])
			x += coin
		draw_string(font, Vector2(x, 21), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, UiKit.INK if _can or _word != "" else LobbyKit.BAD)
