class_name Balance
## How hard the game is, all in one place. Every list goes by difficulty: Cosy, Lively, Tricky, Fierce, Overwound.
## The first two are for families and children: change them last, and gently. After changing something:
##   dev/growth.tscn prints blows and swings for every gap between levels, dev/heal_check.tscn checks the limits,
##   dev/sim_player_check.tscn plays whole missions, alone or as a party.

# --- Enemies ---
## Their levels belong to the world and the boss that waits there: data/progress.json, see Progress.foe_level().
const FOLLOWS := [false, false, false, true, true]      ## whether they rise to a party that has outgrown the world
const BITE := [0.55, 0.92, 1.0, 1.03, 1.55]                ## damage of their blows
const THREAT := [1.0, 1.05, 1.1, 1.1, 1.15]              ## and more of it for everything that is not a boss: between bosses toys hardly felt in danger
const TOUGH := [1.1, 1.3, 1.4, 1.5, 1.6]             ## health of everything, bosses too

# --- The own shield (its size is in data/combat.json). Whoever plays well lives on it, so this is what tells the hard ones apart ---
const SHIELD_WAIT := [3.5, 4.0, 5.0, 6.0, 7.0]          ## seconds without a hit until it comes back
const SHIELD_FILL := [2.5, 3.0, 4.0, 6.0, 8.0]          ## seconds until it is full again

# --- Levels above and below each other. Growing alone changes little (dev/growth.tscn), so this is what makes an old
# world easy and one too far ahead hard. ---
const GAP_BITE := [0.02, 0.05, 0.07, 0.08, 0.08]         ## harder blows for each level they are above the one they hit
const GAP_SHELL := [0.01, 0.03, 0.04, 0.05, 0.05]       ## less damage taken, for each level above the one who hits
const GAP_MOST := 6                                     ## levels above that still count; beyond that the levels themselves are enough
const PAST_BITE := 0.1                                  ## softer blows for each level the toy is above them
const PAST_DEALT := 0.05                                ## and more damage taken from it
const PAST_MOST := 10

# --- Friends below a world's levels, lifted for one mission (see Progress.lift_to) ---
const LIFTED_AHEAD := 1                                 ## foes teach and pay them like ones this far above their own level

# --- Fights (how many a mission has is in data/progress.json) ---
const WIDE := [1.0, 1.05, 1.15, 1.3, 1.4]               ## how much wider the islands are
const CORNERS := [1, 2, 3, 3, 4]                        ## a wave comes from up to so many sides, at least three foes from each
const NEXT_WAVE := [2, 2, 3, 4, 5]                      ## the next wave comes when only so many are left

# --- Enemies that go for the player at the back (see Hunt); only in a party ---
const HUNTERS := [0, 0, 1, 1, 2]                        ## how many at once, never two at the same player
const HUNT_EVERY := [0.0, 0.0, 11.0, 8.0, 6.0]          ## seconds between two of them

const TOGETHER := [1.0, 1.0, 1.0, 1.0, 0.85]            ## softer blows for two and more: there a crowd is larger, bosses last longer and somebody is hunted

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
const FADE := 0.2                                       ## less experience for each level above the world's last one, where foes don't follow
const FADE_LEAST := 0.1
const LEARN_FROM := 6                                   ## younger toys always learn in full

## On Fierce 2.5 for a party of four, 3 for five, 3.5 for six; 0 for smaller ones. Bots don't count.
static func big(people: int) -> float: return by(BIG) * (people + 1) / 2.0 if people >= 4 else 0.0

static func by(list: Array) -> float: return list[clampi(int(Net.mission.get("difficulty", 0)), 0, list.size() - 1)]

## How many levels the enemies are above this toy; 0 when they are below it.
static func gap(foes: int, toy: int) -> int: return clampi(foes - toy, 0, GAP_MOST)

## How many levels this toy is above the enemies.
static func past(foes: int, toy: int) -> int: return clampi(toy - foes, 0, PAST_MOST)

## Multiplies what a toy takes from enemies.
static func bite(foes: int, toy: int) -> float: return (1.0 + by(GAP_BITE) * gap(foes, toy)) / (1.0 + PAST_BITE * past(foes, toy))

## Multiplies what enemies take from a toy.
static func dealt(foes: int, toy: int) -> float: return (1.0 + PAST_DEALT * past(foes, toy)) / (1.0 + by(GAP_SHELL) * gap(foes, toy))

## The part of all experience that a toy of this level still gets in a world whose levels end at `top`.
static func fading(level: int, top: int, difficulty: int) -> float:
	return 1.0 if FOLLOWS[clampi(difficulty, 0, FOLLOWS.size() - 1)] else clampf(1.0 - FADE * (level - top), FADE_LEAST, 1.0)

## What `xp` is worth to a toy that began this mission at level `before`. Nobody loses anything; the later levels of one mission only take longer.
static func learned(xp: int, level: int, before: int) -> int:
	return xp if level < LEARN_FROM or xp <= 0 else maxi(roundi(xp * LEARN[clampi(level - before, 0, LEARN.size() - 1)]), 1)
