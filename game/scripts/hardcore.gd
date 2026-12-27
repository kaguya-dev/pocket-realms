class_name Hardcore
## One life each: whoever falls is out until the mission ends, whatever would get them up (Life._host_revive asks
## here). A won mission pays all the XP found once more, to the fallen, too; a lost one nothing on top.
## The host's switch in the lobby, for any difficulty; it travels as Net.mission.hardcore.

const RED := Color("c8413c")

static func on() -> bool: return Net.phase == "mission" and Net.mission.get("hardcore", false) == true

## Nobody can be helped up in between: the house rule, or one life.
static func no_help() -> bool: return on() or Modifiers.current() == "no_revive"

## One life already says all the house rule "No reviving" would, so that can't be paid for on top.
static func rule(id: String, hardcore: bool) -> String: return "" if hardcore and id == "no_revive" else id

# --- This PC: what it pays. `account.hardcore` remembers the XP found, so a crash loses nothing and nothing is paid twice ---

static func began() -> void:
	if on() and int(Profile.account.hardcore.get("run", -1)) != int(Net.mission.run):
		Profile.account.hardcore = {"run": int(Net.mission.run), "xp": 0}

static func found(xp: int) -> void:
	if on() and Profile.account.hardcore.has("xp"):
		Profile.account.hardcore.xp = int(Profile.account.hardcore.xp) + xp

## The mission is over. Pays the second half once, and hangs up the skull.
static func ended(victory: bool) -> void:
	if not on() or not Profile.account.hardcore.has("xp"):
		return
	var xp := int(Profile.account.hardcore.xp)
	Profile.account.hardcore.erase("xp")
	Profile.run.hardcore = xp if victory else 0
	if not victory:
		return
	Profile.gain_xp(xp)
	var boss: String = Net.mission.get("boss", "")
	hang_up(boss if boss != "" else GameData.world(Net.mission.world).boss, int(Net.mission.difficulty))

## Skulls lie among the medals: "skull:" and the boss, marked like those when bots helped.
static func hang_up(boss: String, difficulty: int) -> void:
	var medals: Dictionary = Profile.account.medals
	var best := skull(boss)
	Profile.run.skull = boss if difficulty + 1 > best else ""
	if difficulty + 1 > best and Bots.took_part():
		medals["bots:skull:" + boss] = 1
	elif difficulty + 1 >= best and not Bots.took_part():
		medals.erase("bots:skull:" + boss)
	medals["skull:" + boss] = maxi(best, difficulty + 1)

## 0 = none, 1 to 5 = the hardest difficulty this boss was beaten on with one life.
static func skull(boss: String) -> int: return clampi(int(Profile.account.medals.get("skull:" + boss, 0)), 0, GameData.DIFFICULTIES.size())

static func with_bots(boss: String) -> bool: return Profile.account.medals.has("bots:skull:" + boss)

# --- Watching ---

## Whom the camera follows: yourself, or once you are out for good a friend who still stands. It stays with
## the one it has; bots only when nobody else is left.
static func watched(world: Node, now: Player) -> Player:
	var me: Player = world.local_player()
	if me == null or not on() or not me.is_down() or world.over:
		return me
	if now and now != me and is_instance_valid(now) and not now.is_queued_for_deletion() and not now.is_down():
		return now
	var up: Array = world.players.values().filter(func(p): return p != me and not p.is_down() and not p.is_queued_for_deletion())
	up.sort_custom(func(a, b): return int(Bots.is_id(a.id)) < int(Bots.is_id(b.id)))
	return up[0] if up else me

## The next one who still stands.
static func watch_next(world: Node) -> void:
	var up: Array = world.players.values().filter(func(p): return not p.is_local and not p.is_down())
	if on() and up.size() > 1:
		world.camera.target = up[(up.find(world.camera.target) + 1) % up.size()]
