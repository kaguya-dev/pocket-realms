class_name Loadout
## Checks a loadout that arrived over the network, so bad data can't break the host.

static func clean(raw: Dictionary) -> Dictionary:
	var cls: String = raw["class"] if raw.get("class") is String and GameData.classes().has(raw["class"]) else "guard"
	var out := {"class": cls, "look": look(raw.get("look")), "equip": {}, "abilities": ["whirl", "leap"], "talents": {}, "level": _int(raw.get("level"), 1, Stats.MAX_LEVEL), "specs": {}, "ult": cls, "gadgets": {}, "picks": {}}
	var equip: Dictionary = raw.equip if raw.get("equip") is Dictionary else {}
	for slot in Profile.SLOTS:
		out.equip[slot] = _item(equip.get(slot), slot)
	if out.equip.weapon.is_empty():
		out.equip.weapon = {"id": "tin_sword", "rarity": 0, "level": 1, "affixes": [], "uid": ""}
	if raw.get("abilities") is Array and raw.abilities.size() == 2:
		for i in 2:
			if raw.abilities[i] is String and GameData.abilities().has(raw.abilities[i]) and Engineer.may_carry(cls, raw.abilities[i]):
				out.abilities[i] = raw.abilities[i]
		if out.abilities[0] == out.abilities[1]:
			out.abilities[1] = "whirl" if out.abilities[0] == "leap" else "leap"
	var talents: Dictionary = raw.talents if raw.get("talents") is Dictionary else {}
	out.talents = Stats.legal_talents(cls, talents, out.level - 1, Stats.BRANCHES.keys())
	var wanted: Dictionary = raw.specs if raw.get("specs") is Dictionary else {}
	for at in Stats.SPEC_LEVELS:
		var spec: Variant = wanted.get(str(at))
		if out.level >= at and spec is String and GameData.classes()[cls].specs.get(str(at), {}).has(spec):
			out.specs[str(at)] = spec
	if raw.get("ult") is String and out.talents.has(raw.ult) and GameData.classes()[cls].ultimates.has(raw.ult):
		out.ult = raw.ult
	var tuned: Dictionary = raw.gadgets if raw.get("gadgets") is Dictionary else {}
	var picked: Dictionary = raw.picks if raw.get("picks") is Dictionary else {}
	for id in GameData.abilities():
		out.gadgets[id] = _int(tuned.get(id), 0, Prices.GADGETS.size())
		out.picks[id] = _int(picked.get(id), 0, 1)
	out.golden = raw.get("golden") is bool and raw.golden
	out.rides = GameData.looks().ride_worlds.keys().filter(func(id): return raw.get("rides") is Array and id in raw.rides)
	if not out.look.ride in out.rides:
		out.look.ride = "wagon"
	return out

## A complete look: unknown or missing choices fall back to defaults. Also used for old saves.
static func look(raw: Variant) -> Dictionary:
	var out := default_look()
	if raw is Dictionary:
		for part in out:
			if part == "hide":
				continue
			# Glasses, scarves and backpacks used to share one colour with the ears.
			var from: String = "extra_color" if part in ["face_color", "neck_color", "back_color"] and not raw.has(part) else part
			var choices: Array = GameData.looks().parts[part] if GameData.looks().parts.has(part) else GameData.looks().colors[GameData.looks().color_slots[part]]
			if raw.get(from) is String and choices.any(func(c): return c[0] == raw[from]):
				out[part] = raw[from]
		if raw.get("hide") is Dictionary:
			for slot in out.hide:
				out.hide[slot] = raw.hide.get(slot) is bool and raw.hide[slot]
	return out

static func default_look() -> Dictionary:
	return {"hair": "short", "beard": "none", "eyes": "dots", "mood": "calm", "top": "knight", "legs": "knight", "hat": "none", "cape": "none",
		"face": "none", "neck": "none", "back": "none", "horns": "none", "key": "classic", "pet": "beetle", "ride": "wagon", "height": "regular", "shape": "regular", "head_size": "regular",
		"skin": "peach", "hair_color": "brown", "top_color": "own", "legs_color": "own", "boots_color": "own", "hat_color": "own", "cape_color": "own",
		"face_color": "own", "neck_color": "own", "back_color": "own", "extra_color": "own", "key_color": "brass", "hide": {"hat": false, "armor": false, "charm": false}}

static func _int(value: Variant, low: int, high: int) -> int:
	return clampi(int(value), low, high) if value is int or (value is float and is_finite(value)) else clampi(0, low, high)

## The most an affix of this kind can be worth. Older items may carry kinds that no longer drop.
static func _top(stat: String) -> float:
	var rules := GameData.item_rules()
	return rules.affixes.get(stat, rules.old_affixes.get(stat, [0.0, 0.0]))[1] * 2.2

## The same for a thing that may go in any place, or {}.
static func any_item(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not raw.get("id") is String or not GameData.items().has(raw.id):
		return {}
	return _item(raw, GameData.items()[raw.id].slot)

static func _item(raw: Variant, slot: String) -> Dictionary:
	if not raw is Dictionary or not raw.get("id") is String or not GameData.items().has(raw.id) or GameData.items()[raw.id].slot != slot:
		return {}
	var out := {"id": raw.id, "rarity": _int(raw.get("rarity"), 0, 3), "level": _int(raw.get("level"), 1, Stats.MAX_LEVEL), "affixes": [], "uid": str(raw.get("uid", "")).left(40)}
	if raw.get("affixes") is Array:
		for affix in raw.affixes.slice(0, 3):
			if affix is Dictionary and affix.get("stat") is String and affix.stat in Stats.NAMES and (affix.get("value") is float or affix.get("value") is int) and is_finite(affix.value):
				var top: float = _top(affix.stat)
				out.affixes.append({"stat": affix.stat, "value": clampf(affix.value, 0.0, top)})
	return out
