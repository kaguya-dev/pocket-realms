class_name LookPlan
## Decides which sculpted parts a loadout needs, in which colours, and where things go
## so that hats, hair, capes, backpacks, keys and armour never fight over the same spot.

## Colours an armour or weapon takes as it gets rarer.
const GEAR := {
	"felt_vest": ["8fa35c", "3fa389", "4a7bd6", "c44c86"],
	"button_mail": ["c79d6d", "a9cfe0", "6c86ea", "dd5a4c"],
	"acorn_plate": ["c07b3c", "a3a848", "b0562f", "a33a3c"],
	"ribbon_cloak": ["df8f8b", "55bd8c", "479fec", "a35fe6"],
	"patchwork_robe": ["8d7ba6", "2f9c8c", "4468d8", "8142c9"],
	"star_hat": ["6a5fa8", "3f9a86", "3f6fd8", "7a3fc8"],
	"bear_hood": ["9a6a42", "8a8a4a", "5f7fb0", "b8553f"],
	"tin_helmet": ["95a2ae", "9cc0b0", "8fb4e8", "f0b85a"],
	"royal_crown": ["f0cf7a", "a8d86a", "7fc0ff", "ffb03a"],
	"propeller_cap": ["e8604f", "4fb86a", "4f8fe8", "f08a2f"],
	"magician_hat": ["4a3f5c", "2f6f5c", "34509a", "7a2f6a"],
	"cozy_beanie": ["d98a6a", "6fae5f", "5f9fd8", "e8604f"],
	"sun_hat": ["e8c878", "b8d070", "8fc8e8", "ffb84f"],
	"chef_hat": ["fff4e4", "d8f0c8", "cfe4ff", "ffe0a8"],
	"tin_sword": ["8d99a5", "9eabb8", "a9bfd8", "c3d9f2"],
	"squire_blade": ["7fa6cf", "86b8e8", "8fc4ff", "aee0ff"],
	"toy_hatchet": ["e0705a", "ea7a54", "f0645e", "ff6d6d"],
	"crate_cleaver": ["96a0ab", "9fb7a8", "a3b8dc", "f0b46a"],
	"ruler_greatsword": ["f0c766", "f5cf6a", "ffd86c", "ffe27c"],
	"letter_openers": ["a9b3bd", "a8d0b8", "a5c6ee", "f3c79a"],
	"rubber_bow": ["f0855c", "58b87a", "4f8fe8", "e8508c"],
	"hanger_bow": ["e8a0b8", "8fd0b0", "a08fe0", "ffb347"],
	"tin_wrench": ["35b3bd", "4f9ae8", "7a6fe0", "e8604f"],
	"cork_popper": ["e0705a", "35b3bd", "5f7fe0", "f0a83a"],
	"spark_wand": ["a5623c", "8a6fd0", "4a86e0", "e0568c"],
	"crayon_staff": ["ff8a5c", "5fcf7a", "4fa8ff", "ff5fae"],
	"market_leek": ["ff6b52", "4fa8ff", "a35fe6", "ffc53d"],
	"juggling_clubs": ["dc4640", "2ca59c", "5a78d8", "f0568c"],
	"bruno_barbell": ["6a5f8a", "4f8f86", "4f6fd0", "b0506a"]}
const WRAP := {"tin_wrench": "ffc53d", "cork_popper": "3b3f6b", "squire_blade": "2f4f9e", "crate_cleaver": "8a3f3a", "rubber_bow": "5a4a8c", "hanger_bow": "6a4fb0", "ruler_greatsword": "3a78d6", "spark_wand": "f3c04a", "crayon_staff": "6a4fb0"}
## Plain cord, polished tin, gold, then amber gold. The alpha is how much of it gleams.
const TRIM := [Color(0.80, 0.64, 0.45, 0.55), Color(0.89, 0.93, 0.97, 1.0), Color(1.0, 0.79, 0.22, 1.0), Color(1.0, 0.70, 0.26, 1.0)]
const EYES_LOWER := 0.075         ## how much lower the eyes of a handmade toy are, for borrowed glasses
const FULL_HATS := ["knight"]     ## no room for hair inside
const HORN_LIFT := {"knight": 0.16, "barbarian": 0.12, "beanie": 0.10, "cap": 0.06, "mage": 0.05}
## How far things on the back move out for big hair.
const HAIR_BACK := {"curly": 0.09, "bob": 0.05, "spiky": 0.05}
const ARMOR_BACK := {"felt_vest": 0.05, "button_mail": 0.05, "acorn_plate": 0.10, "ribbon_cloak": 0.13, "patchwork_robe": 0.06}
## How much a cape is widened to fall over bulky armour: across, and away from the back.
const CAPE_ROOM := {"felt_vest": Vector2(1.08, 1.22), "button_mail": Vector2(1.12, 1.36), "acorn_plate": Vector2(1.16, 1.42), "patchwork_robe": Vector2(1.22, 1.46)}
## The shape of the glass in front of the eyes (see look_face.gdshaderinc), and its tint while nobody chose another.
const GLASS := {"round_glasses": [1, ""], "square_glasses": [2, ""], "monocle": [3, ""], "bat_glasses": [4, "ffb03d"], "snorkel": [5, "8fe0f0"]}
const WIDE_HATS := ["mage", "top_hat", "straw", "chef", "mushroom", "pumpkin", "igloo", "sandcastle", "dish", "acorn", "cauldron", "penguin", "die", "book", "bigtop", "pioneer"]     ## no room for a tube beside them
## Things on the back: how far they push the key out, the strap that holds them ("" for what floats), and how much lower the key sits.
const BACKS := {"backpack": [0.30, "backpack"], "quiver": [0.0, "quiver"], "wings": [0.0, "wings"], "balloon": [0.0, ""], "snail": [0.50, "backpack", 0.14], "ghost": [0.0, ""],
	"jetpack": [0.28, "backpack"], "music_box": [0.34, "backpack", 0.27], "spade": [0.17, "quiver"],
	"ladybug": [0.27, "backpack"], "battery": [0.34, "backpack"], "surfboard": [0.32, "quiver"], "hourglass": [0.31, "backpack", 0.24], "inkwell": [0.33, "backpack", 0.20], "drum": [0.36, "backpack", 0.26]}
const ON_TOP := ["sprout", "candles", "cactus", "party", "halo", "crab", "lamp", "juggle"]     ## stand on whatever hat is under them
const CHARM_SPOT := {"": Vector3(0.40, 0.56, 0.15), "button_mail": Vector3(0.46, 0.60, 0.17), "acorn_plate": Vector3(0.50, 0.60, 0.18), "patchwork_robe": Vector3(0.55, 0.62, 0.27)}
const CHARM_BELT := Vector3(0.530, 0.66, 0.282)         ## the same for handmade charms, without armour

var parts: Array[String] = ["head"]
var moved := {}                 ## part -> Transform3D
var dyes := PackedColorArray()
var key_shape := ""
var key_size := 1.0
var key_back := 0.0             ## how far the key moves out to clear what is under it
var key_low := 0.0             ## how much lower the key sits
var spins := false              ## wears the propeller
var sparkles := false
var glass := Color(0, 0, 0, 0)   ## the tint of glasses, see look_face.gdshaderinc

func _init(loadout: Dictionary) -> void:
	var look: Dictionary = loadout.look
	var hide: Dictionary = look.get("hide", {})
	var armor: Dictionary = {} if hide.get("armor", false) else loadout.equip.get("armor", {})
	var hat: Dictionary = {} if hide.get("hat", false) else loadout.equip.get("hat", {})
	if not hat.is_empty():       # a hat with powers goes over the one you chose for looks
		look = look.duplicate()
		look.hat = GameData.items()[hat.id].wears
	var charm: Dictionary = {} if hide.get("charm", false) else loadout.equip.get("charm", {})
	_color(look, armor)
	if not hat.is_empty():
		dyes[6] = Color(GEAR[hat.id][hat.rarity])
	if loadout.get("golden", false):
		_gild()
	_face(look)
	_clothes(look, armor)
	_back(look, armor)
	if not charm.is_empty():
		_charm(charm, armor)
	if LookParts.crafted:
		_fit_body(look)
	key_shape = look.key
	sparkles = sparkles or hat.get("rarity", 0) == 3 or armor.get("rarity", 0) == 3 or charm.get("rarity", 0) == 3 or loadout.equip.get("weapon", {}).get("rarity", 0) == 3

## Everything grows with the bone it hangs on (see LookBody), and that is nearly all it needs. What is left: things on
## different bones that touch each other. Pieces are fitted on the regular body, where all of this does nothing.
func _fit_body(look: Dictionary) -> void:
	var wide := LookBody.wide(look)
	var big := LookBody.head_size(look)
	for part in parts:
		var more := Transform3D()
		if part.begins_with("neck_"):            # around a neck that may be thinner than the head above it
			more = Transform3D(Basis.from_scale(Vector3(maxf(big / wide, 1.0), 1.0, maxf(big / wide, 1.0))), Vector3(0, -0.12 * maxf(big - 1.0, 0.0), 0))
		elif part.begins_with("beard_") and wide > 1.0:       # hangs in front of a wide belly: the lower, the further out
			var out := (wide - 1.0) * 0.95 / big
			more = Transform3D(Basis(Vector3.RIGHT, Vector3(0, 1, -out), Vector3.BACK), Vector3(0, 0, out * 1.36))
		if more != Transform3D():
			moved[part] = more * moved.get(part, Transform3D())
	if look.back != "none":
		if big > 1.0 and BACKS[look.back][1] != "":
			var room := (big - 1.0) * 0.35 / wide
			moved["back_" + look.back] = Transform3D(Basis(), Vector3(0, 0, -room)) * moved.get("back_" + look.back, Transform3D())
			key_back += room
		if wide > 1.0:
			key_back += (0.36 + key_back) * (wide - 1.0)         # CharacterVisual does the first half of the 0.72 by itself

## A palette for LookParts slots: fixed, skin, hair, top, legs, boots, hat, cape, extra (ears and ribbons), trim, gear, (face), worn on the face, neck, back.
static func palette() -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(15)
	out.fill(Color(1, 1, 1, 0))
	return out

func _color(look: Dictionary, armor: Dictionary) -> void:
	dyes = palette()
	dyes[1] = GameData.look_color("skin", look.skin)
	dyes[2] = GameData.look_color("hair", look.hair_color)
	var slots := {3: "top_color", 4: "legs_color", 5: "boots_color", 6: "hat_color", 7: "cape_color", 8: "extra_color", 12: "face_color", 13: "neck_color", 14: "back_color"}
	for slot: int in slots:
		if look[slots[slot]] != "own":
			dyes[slot] = GameData.look_color("cloth", look[slots[slot]])
	if not armor.is_empty():
		dyes[9] = TRIM[armor.rarity]
		dyes[10] = Color(GEAR[armor.id][armor.rarity])

## A Golden Toy: everything gleams in shades of gold, and only the eyes keep their colour.
func _gild() -> void:
	for i in range(1, dyes.size()):
		dyes[i] = [Color("ffdf7a"), Color("ffc53d"), Color("f0a832"), Color("e09a2a")][i % 4]
	sparkles = true

func _face(look: Dictionary) -> void:
	if not look.beard in ["none", "stubble"]:       # stubble is painted; see LookLife
		parts.append("beard_" + look.beard)
	if look.hair != "none" and not look.hat in FULL_HATS:
		parts.append("hair_" + _hair(look))
	if look.hat != "none":
		parts.append("hat_" + look.hat)
		spins = look.hat == "cap"
	if look.face != "none":
		parts.append("face_" + look.face)
		if LookParts.crafted and not LookParts.is_new("face_" + look.face):
			moved["face_" + look.face] = Transform3D(Basis(), Vector3(0, -EYES_LOWER, 0.015))
		elif LookParts.crafted and look.beard in ["full", "long"] and GLASS.has(look.face):      # before the beard, not in it
			moved["face_" + look.face] = Transform3D(Basis(), Vector3(0, 0.02, 0.05))
		if look.face == "snorkel" and not look.hat in WIDE_HATS:
			parts.append("face_snorkel_tube")
		if GLASS.has(look.face) and (dyes[12].a > 0.5 or GLASS[look.face][1] != ""):
			glass = Color(dyes[12] if dyes[12].a > 0.5 else Color(GLASS[look.face][1]), GLASS[look.face][0])
	if look.horns != "none":
		var horns: String = "horns_" + look.horns
		parts.append(horns)
		if look.horns == "earmuffs" and look.hat == "none":
			parts.append("horns_earmuffs_band")
		var lift: float = _top_of(look) if look.horns in ON_TOP else 0.0 if look.horns in ["ram", "earmuffs", "pencil"] else HORN_LIFT.get(look.hat, 0.0)
		if lift > 0.0:
			moved[horns] = Transform3D(Basis(), Vector3(0, lift, 0))

static var _tops := {}
## How much higher than a bare head the hat or the hair is, where these horns stand.
func _top_of(look: Dictionary) -> float:
	var under: String = "hat_" + look.hat
	if look.hat in ["none", "crown"]:       # a crown is open
		under = "hair_" + _hair(look)
		if look.hair == "none":
			return 0.0
	var horns: String = look.horns
	var id := under + horns + str(LookParts.crafted)
	if not _tops.has(id):
		var top := 0.0
		for v: Vector3 in LookParts.part(under).v:
			if Vector2(absf(v.x) - (0.22 if horns in ["candles", "cactus"] else 0.0), v.z).length() < 0.09:
				top = maxf(top, v.y)
		_tops[id] = maxf(top - 2.17, 0.0)
	return _tops[id]

## Which cut of the hair fits: under a brim, inside a crown, or away from a cape and things on the back.
func _hair(look: Dictionary) -> String:
	var tucked: String = "_tucked" if look.hair == "long" and (look.cape != "none" or BACKS.get(look.back, [0, ""])[1] != "") else ""
	return look.hair + tucked + {"none": "", "crown": "_crown"}.get(look.hat, "_hat")

func _clothes(look: Dictionary, armor: Dictionary) -> void:
	if armor.is_empty():
		parts.append_array(["top_" + look.top, "arm_left_" + look.top, "arm_right_" + look.top])
	else:
		_ranks("armor_" + armor.id, armor.rarity)
		if armor.id == "ribbon_cloak" and look.neck == "none":
			parts.append("armor_ribbon_cloak_bow")
			if armor.rarity == 3:
				parts.append("armor_ribbon_cloak_bow_3")
	parts.append_array(["leg_left_" + look.legs, "leg_right_" + look.legs])
	if look.neck != "none":
		parts.append("neck_" + look.neck)
		if armor.get("id", "") in ["patchwork_robe", "ribbon_cloak"] and look.neck != "scarf":
			moved["neck_" + look.neck] = Transform3D(Basis.from_scale(Vector3(1.16, 1.0, 1.16)), Vector3(0, 0.02, 0.02))

## A model and everything its rarity adds.
func _ranks(base: String, rarity: int) -> void:
	parts.append(base)
	for rank in range(1, rarity + 1):
		parts.append("%s_%d" % [base, rank])

func _back(look: Dictionary, armor: Dictionary) -> void:
	var out: float = ARMOR_BACK.get(armor.get("id", ""), 0.0)
	if look.cape != "none" and armor.get("id", "") != "ribbon_cloak":
		var cape: String = "cape_" + look.cape
		parts.append(cape)
		if not armor.is_empty():
			var room: Vector2 = CAPE_ROOM[armor.id]
			moved[cape] = Transform3D(Basis.from_scale(Vector3(room.x, 1.0, room.y)), Vector3(0, 0.02, -0.02))
			out += 0.03
		out += 0.06
	if BACKS.get(look.back, [0, ""])[1] in ["quiver", "backpack"] and look.hat != "knight":
		out += HAIR_BACK.get(look.hair, 0.0)
	if look.back != "none":
		parts.append("back_" + look.back)
		if out > 0.0:
			moved["back_" + look.back] = Transform3D(Basis(), Vector3(0, 0, -out))
		if BACKS[look.back][1] != "":
			# Straps stay on the chest, only wider over thick clothes, and never cut through a cape.
			var strap: String = "strap_" + BACKS[look.back][1] + ("_front" if parts.has("cape_" + look.cape) else "")
			parts.append(strap)
			if not armor.is_empty():
				var wide: float = 1.04 + ARMOR_BACK[armor.id] * 1.4
				moved[strap] = Transform3D(Basis.from_scale(Vector3(1.04, 1.0, wide)), Vector3(0, 0.02, 0))
		key_size = 0.8              # leaves a view of what is worn under it
		out += BACKS[look.back][0]
		key_low = BACKS[look.back][2] if BACKS[look.back].size() > 2 else 0.0
	key_back = out

func _charm(charm: Dictionary, armor: Dictionary) -> void:
	var spot: Vector3 = CHARM_SPOT.get(armor.get("id", ""), CHARM_SPOT[""])
	var at := Transform3D(Basis(Vector3.UP, deg_to_rad(58)).scaled(Vector3.ONE * (1.08 + 0.09 * charm.rarity)), spot)
	if LookParts.is_new("charm_" + charm.id):      # sculpted to hang from the doll's belt, further out over thick armour
		at = Transform3D(Basis(Vector3.UP, deg_to_rad(62)), CHARM_BELT + (spot - CHARM_SPOT[""]))
	var pieces := ["charm_hook", "charm_" + charm.id]
	for rank in range(1, charm.rarity + 1):
		pieces.append("charm_%d" % rank)
	for piece: String in pieces:
		parts.append(piece)
		moved[piece] = at
	if armor.is_empty():
		dyes[9] = TRIM[charm.rarity]

## Parts and colours for a weapon: {right: [...], left: [...], dyes}
static func weapon(item: Dictionary) -> Dictionary:
	var kind: Dictionary = GameData.items()[item.id]
	var out := {"right": _weapon_parts(item, kind.model), "left": [], "dyes": palette()}
	if kind.has("offhand"):
		out.left = _weapon_parts(item, kind.offhand)
	if kind.moves == "bow":        # held in front, so the other hand can draw it
		out.left = out.right
		out.right = []
	out.dyes[8] = Color(WRAP[item.id]) if WRAP.has(item.id) else Color(1, 1, 1, 0)
	out.dyes[9] = TRIM[item.rarity]
	out.dyes[10] = Color(GEAR[item.id][item.rarity])
	return out

static func _weapon_parts(item: Dictionary, model: String) -> Array[String]:
	var out: Array[String] = ["weapon_crayon_staff" if item.id == "crayon_staff" else "weapon_" + model]
	if item.id == "ruler_greatsword":
		out.append("weapon_ruler_greatsword")
	for rank in range(1, item.rarity + 1):
		out.append("weapon_%s_%d" % [model, rank])
	return out
