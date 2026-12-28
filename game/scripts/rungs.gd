class_name Rungs
## Every world is played four times, once for each of its bosses (`Net.mission.rung`, 0 to 3), and no two of those
## missions may feel alike. What makes them different is data: "rungs" in data/worlds/<id>.json, one recipe per rung.
## This is the only reader. Everything in a recipe may be left out; then the world is as it always was. So it is
## in a mission without a rung (tests), too.
##   light      {name, sun: [colour, strength], from: [pitch, yaw], back: [colour, strength], air: [colour, strength],
##              sky: [colour, share, brightness], haze}: strengths multiply the world's own, see dress()
##   weather    {id, power, from, lasts}: an event of data/weather.json, after which island and for how many; {} = none
##   cast       the letters of the kinds that come (see LevelPlan.WAVES), lean: the one that comes more often
##   champions  how many more per wave, guard: a last wave before the boss, waves: how many more or fewer per island
##   palettes, marks    which ground colours, and which landmarks come first
##   arena      how much wider the boss's island is, side: false = no treasure island
##   twist      how often the world's own trick happens, rival and surprise: how likely they are

const STAND_IN := {"w": "mm", "d": "r", "r": "m"}      ## who comes for a kind that has no part, until one has

static func of(world_id: String, rung: int) -> Dictionary:
	var all: Array = GameData.world(world_id).get("rungs", [])
	return all[rung] if rung >= 0 and rung < all.size() else {}

static func now() -> Dictionary: return of(Net.mission.get("world", "forest"), int(Net.mission.get("rung", -1)))

static func twist() -> float: return float(now().get("twist", 1.0))

## May this kind (a letter) come?
static func has(recipe: Dictionary, letter: String) -> bool: return letter in str(recipe.get("cast", "mrdwt"))

## The same wave, played by those who have a part on this rung.
static func recast(recipe: Dictionary, wave: String) -> String:
	var out := ""
	for letter in wave:
		out += _part(recipe, letter)
	var lean := str(recipe.get("lean", ""))
	if lean:
		var small := 0
		for i in out.length():
			if out[i] == "m":
				small += 1
				if small % 4 == 0:
					out[i] = lean
	return out

static func _part(recipe: Dictionary, letter: String) -> String:
	if has(recipe, letter) or not STAND_IN.has(letter):
		return letter
	var out := ""
	for other in STAND_IN[letter]:
		out += _part(recipe, other)
	return out

## The hour of the day: only numbers on the lights that are there anyway. The colour over the sky is fog that starts far
## behind the islands, so it reaches the clouds and hills as well.
static func dress(sky: Node, light: Dictionary) -> void:
	var env: Environment = sky.find_children("*", "WorldEnvironment", true, false)[0].environment
	var lamps := sky.find_children("*", "DirectionalLight3D", true, false)
	for one in [["sun", 0], ["back", 1]]:
		if light.has(one[0]):
			lamps[one[1]].light_color = Color(light[one[0]][0])
			lamps[one[1]].light_energy *= float(light[one[0]][1])
	if light.has("from"):
		lamps[0].rotation_degrees = Vector3(light.from[0], light.from[1], 0)
	if light.has("air"):
		env.ambient_light_color = Color(light.air[0])
		env.ambient_light_energy *= float(light.air[1])
	if light.has("sky"):
		env.fog_enabled = true
		env.fog_light_color = Color(light.sky[0])
		env.fog_sky_affect = float(light.sky[1])
		env.background_energy_multiplier *= float(light.sky[2])
		env.fog_density = float(light.get("haze", 0.0))

## Which boss a treasure island comes with first, or "" if this mission has one.
static func treasure_waits() -> String:
	if now().get("side", true):
		return ""
	var world_id: String = Net.mission.world
	for rung in 4:
		if of(world_id, rung).get("side", true):
			return GameData.enemies()[Progress.rungs(world_id)[rung]].name
	return ""
