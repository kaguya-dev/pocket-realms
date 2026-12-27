class_name Balance
## How hard the game is, all in one place. Every list goes by difficulty: Cosy, Lively, Tricky, Fierce, Overwound.
## The first two are for families and children: change them last, and gently. After changing something:
##   dev/growth.tscn prints blows and swings for every gap between levels, dev/heal_check.tscn checks the limits,
##   dev/sim_player_check.tscn plays whole missions, alone or as a party.

# --- Enemies ---
const FOLLOW := [0.6, 0.75, 0.9, 1.0, 1.0]              ## how many levels they rise for each one of yours above the world's own
const ABOVE := [0, 1, 1, 2, 3]                          ## levels on top of that
const BITE := [0.55, 1.0, 1.2, 1.4, 1.5]                 ## damage of their blows
const GAP_BITE := [0.0, 0.01, 0.025, 0.035, 0.04]        ## more of it for each level they are above the one they hit
const GAP_SHELL := [0.0, 0.0, 0.01, 0.015, 0.015]       ## less damage taken, for each level above the one who hits
const GAP_MOST := 6                                     ## levels above that still count; beyond that the levels themselves are enough

# --- Enemies that go for the player at the back (see Hunt); only in a party ---
const HUNTERS := [0, 0, 1, 1, 2]                        ## how many at once, never two at the same player
const HUNT_EVERY := [0.0, 0.0, 11.0, 8.0, 6.0]          ## seconds between two of them

# --- Parties of four and more (GameData.PARTY has what holds for everybody); the first two difficulties know nothing of it ---
const BIG := [0.0, 0.0, 0.6, 1.0, 0.45]                 ## how much of the three below; Overwound hurts enough by itself
const BIG_CROWD := 0.06                                 ## more small enemies in a wave, times big()
const BIG_TOUGHER := 0.05                               ## and more of them are a tougher kind
const BIG_BITE := 0.06                                  ## and all of them, bosses too, hit harder

# --- Healing (see Healing) ---
const SIP := [0.04, 0.025, 0.015, 0.0125, 0.01]         ## of your health a second, at most, as shield on hit
const GIFT := [1.0, 0.9, 0.75, 0.65, 0.6]               ## of what pickups, helpers and your own music give, as a shield
const FRIEND := [1.0, 1.0, 0.9, 0.85, 0.8]              ## the same, when a friend shields you
const MUSIC := 0.75                                     ## and of that, when it comes from a friend's Music Box: it plays for everybody at once
const REST := [0.6, 0.8, 1.0, 1.0, 1.0]                 ## of the pause a thing from the belt needs
const OIL := 0.3                                        ## of your health, from one Oil Can

# --- Levels ---
const LEARN := [1.0, 0.25, 0.1]                         ## what experience is worth after none, one, more levels gained in one mission
const LEARN_FROM := 6                                   ## younger toys always learn in full

## On Fierce 2.5 for a party of four, 3 for five, 3.5 for six; 0 for smaller ones. Bots don't count.
static func big(people: int) -> float: return by(BIG) * (people + 1) / 2.0 if people >= 4 else 0.0

static func by(list: Array) -> float: return list[clampi(int(Net.mission.get("difficulty", 0)), 0, list.size() - 1)]

## How many levels the enemies are above this toy; 0 when they are below it.
static func gap(foes: int, toy: int) -> int: return clampi(foes - toy, 0, GAP_MOST)

## Multiplies what a toy takes from enemies.
static func bite(foes: int, toy: int) -> float: return 1.0 + by(GAP_BITE) * gap(foes, toy)

## Multiplies what enemies take from a toy.
static func dealt(foes: int, toy: int) -> float: return 1.0 / (1.0 + by(GAP_SHELL) * gap(foes, toy))

## What `xp` is worth to a toy that began this mission at level `before`. Nobody loses anything; the later levels of one mission only take longer.
static func learned(xp: int, level: int, before: int) -> int:
	return xp if level < LEARN_FROM or xp <= 0 else maxi(roundi(xp * LEARN[clampi(level - before, 0, LEARN.size() - 1)]), 1)
