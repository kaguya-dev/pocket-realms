class_name Loadout
## Checks a loadout that arrived over the network, so bad data can't break the host.

static func clean(raw: Dictionary) -> Dictionary:
	var cls: String = raw["class"] if raw.get("class") is String and GameData.classes().has(raw["class"]) else "guard"
	var out := {"class": cls, "look": look(raw.get("look")), "equip": {}, "abilities": ["whirl", "leap"], "talents": {}, "level": _int(raw.get("level"), 1, 30)}
	var equip: Dictionary = raw.equip if raw.get("equip") is Dictionary else {}
	for slot in Profile.SLOTS:
		out.equip[slot] = _item(equip.get(slot), slot)
	if out.equip.weapon.is_empty():
		out.equip.weapon = {"id": "tin_sword", "rarity": 0, "level": 1, "affixes": [], "uid": ""}
	if raw.get("abilities") is Array and raw.abilities.size() == 2:
		for i in 2:
			if raw.abilities[i] is String and GameData.abilities().has(raw.abilities[i]):
				out.abilities[i] = raw.abilities[i]
	var talents: Dictionary = raw.talents if raw.get("talents") is Dictionary else {}
	var points: int = out.level - 1
	var known := Stats.perks(cls)
	for id in known:
		out.talents[id] = mini(_int(talents.get(id), 0, known[id].max), points)
		points -= out.talents[id]
	return out

## A complete look: unknown or missing choices fall back to defaults. Also used for old saves.
static func look(raw: Variant) -> Dictionary:
	var out := default_look()
	if raw is Dictionary:
		for part in out:
			if part == "hide":
				continue
			var choices: Array = GameData.looks().parts[part] if GameData.looks().parts.has(part) else GameData.looks().colors[GameData.looks().color_slots[part]]
			if raw.get(part) is String and choices.any(func(c): return c[0] == raw[part]):
				out[part] = raw[part]
		if raw.get("hide") is Dictionary:
			for slot in out.hide:
				out.hide[slot] = raw.hide.get(slot) is bool and raw.hide[slot]
	return out

static func default_look() -> Dictionary:
	return {"hair": "short", "beard": "none", "eyes": "dots", "mood": "calm", "top": "knight", "legs": "knight", "hat": "none", "cape": "none",
		"face": "none", "neck": "none", "back": "none", "horns": "none", "key": "classic", "height": "regular", "shape": "regular", "head_size": "regular",
		"skin": "peach", "hair_color": "brown", "top_color": "own", "legs_color": "own", "boots_color": "own", "hat_color": "own", "cape_color": "own",
		"extra_color": "own", "key_color": "brass", "hide": {"armor": false, "charm": false}}

static func _int(value: Variant, low: int, high: int) -> int:
	return clampi(int(value), low, high) if value is int or (value is float and is_finite(value)) else clampi(0, low, high)

static func _item(raw: Variant, slot: String) -> Dictionary:
	if not raw is Dictionary or not raw.get("id") is String or not GameData.items().has(raw.id) or GameData.items()[raw.id].slot != slot:
		return {}
	var out := {"id": raw.id, "rarity": _int(raw.get("rarity"), 0, 3), "level": _int(raw.get("level"), 1, 30), "affixes": [], "uid": str(raw.get("uid", "")).left(40)}
	if raw.get("affixes") is Array:
		for affix in raw.affixes.slice(0, 3):
			if affix is Dictionary and affix.get("stat") is String and affix.stat in Stats.NAMES and (affix.get("value") is float or affix.get("value") is int) and is_finite(affix.value):
				var top: float = GameData.item_rules().affixes[affix.stat][1] * 2.2
				out.affixes.append({"stat": affix.stat, "value": clampf(affix.value, 0.0, top)})
	return out
