class_name Offers
## Tic's three special offers. Each toy has its own. They are saved the moment they are made and only
## change when a mission is won, so restarting or switching toys never brings new ones.
## A deal: {kind: "item" | "bundle" | "crate", price, was, sold} plus {item} or {goods: {id: how many}}.

const WORTH := [60, 110, 240, 560]        ## of a level 1 thing, by rarity
const BUNDLES := [{"oil_can": 4, "firecracker": 2}, {"oil_can": 2, "candy": 3}, {"firecracker": 4, "candy": 2}, {"oil_can": 3, "firecracker": 2, "candy": 2}]

static func deals() -> Array:
	var kept: Dictionary = Profile.data.offers
	if not kept.get("deals") is Array or int(kept.get("wins", -1)) != int(Profile.data.wins):
		Profile.data.offers = {"wins": Profile.data.wins, "deals": [_weapon(), _bargain(), _surprise()]}
		Profile.save(true)
	return Profile.data.offers.deals.filter(_is_whole)

## A thing from a newer game, or a damaged entry, is simply not for sale.
static func _is_whole(deal: Variant) -> bool:
	if not deal is Dictionary or not deal.get("kind") in ["item", "bundle", "crate"] or not (deal.get("price") is int or deal.get("price") is float):
		return false
	match deal.kind:
		"item": return not Loadout.any_item(deal.get("item")).is_empty()
		"bundle": return deal.get("goods") is Dictionary and deal.goods.keys().all(func(id): return GameData.consumables().has(id))
	return true

static func worth(rarity: int, level: int) -> int:
	return _round(WORTH[rarity] * (1.0 + 0.12 * (level - 1)))

static func _round(gold: float) -> int: return roundi(gold / 5.0) * 5

## Something rare to swing, more often than not of the kind this class loves.
static func _weapon() -> Dictionary:
	var all: Array = GameData.items().keys().filter(func(id): return GameData.items()[id].slot == "weapon")
	var loved := all.filter(func(id): return Stats.likes(Profile.data["class"], {"id": id}))
	var level := mini(Profile.data.level + 1, 30)
	var item := Loot.make((loved if loved and randf() < 0.6 else all).pick_random(), 3 if randf() < 0.25 else 2, level)
	return {"kind": "item", "item": item, "price": worth(item.rarity, level), "was": 0, "sold": false}

## Something to wear, for a third less.
static func _bargain() -> Dictionary:
	var all: Array = GameData.items().keys().filter(func(id): return GameData.items()[id].slot != "weapon")
	var item := Loot.make(all.pick_random(), 2 if randf() < 0.5 else 1, Profile.data.level)
	var full := worth(item.rarity, item.level)
	return {"kind": "item", "item": item, "price": _round(full * 0.65), "was": full, "sold": false}

## A bag of useful things, or a crate that is never plain.
static func _surprise() -> Dictionary:
	if randf() < 0.4:
		var full := worth(2, Profile.data.level)
		return {"kind": "crate", "price": _round(full * 0.8), "was": 0, "sold": false}
	var goods: Dictionary = BUNDLES.pick_random().duplicate()
	var sum := 0
	for id in goods:
		sum += int(GameData.consumables()[id].price) * goods[id]
	return {"kind": "bundle", "goods": goods, "price": _round(sum * 0.65), "was": sum, "sold": false}

## Why this deal can't be had: "", "sold", "belt", "bag" or "gold".
static func why_not(deal: Dictionary) -> String:
	if deal.get("sold", false):
		return "sold"
	if deal.kind == "bundle":
		if deal.goods.keys().any(func(id): return Profile.count(id) + int(deal.goods[id]) > int(GameData.consumables()[id].stack)):
			return "belt"
	elif Profile.data.bag.size() >= Profile.bag_size():
		return "bag"
	return "" if Profile.data.gold >= int(deal.price) else "gold"

## Pays and hands it over. Returns the thing that went into the bag, or {} for a bundle or a no.
static func buy(deal: Dictionary) -> Dictionary:
	if why_not(deal) != "":
		return {}
	Profile.data.gold -= int(deal.price)
	deal["sold"] = true
	var item := {}
	if deal.kind == "bundle":
		for id in deal.goods:
			Profile.add_consumable(id, int(deal.goods[id]))
	else:
		item = deal.item.duplicate(true) if deal.kind == "item" else Loot.item(Profile.data.level, 0.0)
		if deal.kind == "crate":
			item = Loot.make(item.id, 3 if randf() < 0.2 else 2, item.level)
		Profile._fill_item(item)
		item["new"] = true
		Profile.data.bag.append(item)
	Profile.save(true)
	return item
