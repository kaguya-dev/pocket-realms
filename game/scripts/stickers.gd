class_name Stickers
## The stickers for the album: who has which, what a page is worth, and what still waits to be told.
##   Stickers.find("f_box")      keeps it, and StickerNote says so when it is quiet

static var news: Array[String] = []      ## found, but not told yet

static func all() -> Dictionary: return GameData.eggs().stickers

static func find(id: String) -> void:
	if all().has(id) and Profile.find_sticker(id):
		news.append(id)

static func has(id: String) -> bool: return id in Profile.account.stickers

## Pages of the album. A world that isn't in the game yet has none.
static func pages() -> Array:
	return GameData.eggs().pages.keys().filter(func(p): return p == "rest" or p in GameData.WORLDS)

static func on_page(page: String) -> Array:
	return all().keys().filter(func(id): return all()[id].page == page)

static func found_on(page: String) -> int: return on_page(page).filter(has).size()

## Two thirds of a page, and it starts to whisper about the rest.
static func gives_hints(page: String) -> bool: return found_on(page) * 3 >= on_page(page).size() * 2

static func is_full(page: String) -> bool: return found_on(page) == on_page(page).size()

## The gems of a full page, once.
static func reward(page: String) -> int: return int(GameData.eggs().pages[page].gems)

static func can_claim(page: String) -> bool: return is_full(page) and not "page_" + page in Profile.account.stickers

static func claim(page: String) -> bool:
	if not can_claim(page) or not Profile.find_sticker("page_" + page):
		return false
	Profile.add_gems(reward(page))
	return true

## Two stickers belong to things you own, wherever they came from.
static func note_things() -> void:
	for item: Dictionary in Profile.data.bag:
		match item.get("id", ""):
			"market_leek": find("r_leek")
			"trusty_towel": find("r_towel")
