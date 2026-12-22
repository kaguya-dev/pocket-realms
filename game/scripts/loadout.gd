class_name Loadout
## Checks a loadout that arrived over the network, so bad data can't break the host.

static func clean(raw: Dictionary) -> Dictionary:
	var out := {"look": {}, "equip": {}, "abilities": ["whirl", "leap"], "talents": {}, "level": _int(raw.get("level"), 1, 30)}
	var look: Dictionary = raw.look if raw.get("look") is Dictionary else {}
	for part in ["head", "body", "legs"]:
		out.look[part] = _int(look.get(part), 0, 3)
	for part in ["hat", "cape"]:
		out.look[part] = _int(look.get(part), -1, 3)
	out.look.dye = _int(look.get("dye"), 0, GameData.looks().dyes.size() - 1)
	out.look.key = _int(look.get("key"), 0, GameData.looks().keys.size() - 1)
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
	for id in Stats.TALENTS:
		out.talents[id] = _int(talents.get(id), 0, Stats.TALENT_MAX)
	return out

static func _int(value: Variant, low: int, high: int) -> int:
	return clampi(int(value), low, high) if value is int or value is float else clampi(0, low, high)

static func _item(raw: Variant, slot: String) -> Dictionary:
	if not raw is Dictionary or not raw.get("id") is String or not GameData.items().has(raw.id) or GameData.items()[raw.id].slot != slot:
		return {}
	var out := {"id": raw.id, "rarity": _int(raw.get("rarity"), 0, 3), "level": _int(raw.get("level"), 1, 30), "affixes": [], "uid": str(raw.get("uid", ""))}
	if raw.get("affixes") is Array:
		for affix in raw.affixes.slice(0, 3):
			if affix is Dictionary and affix.get("stat") is String and affix.stat in Stats.NAMES and (affix.get("value") is float or affix.get("value") is int):
				var top: float = GameData.item_rules().affixes[affix.stat][1] * 2.2
				out.affixes.append({"stat": affix.stat, "value": clampf(affix.value, 0.0, top)})
	return out
