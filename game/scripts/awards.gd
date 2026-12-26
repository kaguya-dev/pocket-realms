class_name Awards
## Funny, always kind titles for the results. The host hands them out from the tally, so every PC
## shows the same ones and no two players get the same.

## id: [title, why, what it counts, the least it takes]. The first ones win a tie.
const ALL := {
	"goblin": ["Coin Goblin", "Heard every coin drop.", "gold", 60.0],
	"angel": ["Guardian Angel", "Wound fallen friends back up.", "helped", 1.0],
	"fall": ["Most Dramatic Fall", "Went over the edge with style.", "cliff", 1.0],
	"nap": ["Nap Champion", "Took the best floor breaks.", "downs", 1.0],
	"crates": ["Crate Critic", "No box was good enough.", "crates", 4.0],
	"chests": ["Lid Lifter", "Always first at the treasure.", "chests", 2.0],
	"boss": ["Bonk Professor", "Nobody bonked harder.", "damage", 300.0],
	"kills": ["Toy Tidier", "Put the most toys away.", "kills", 5.0],
	"heavy": ["Heavy Thinker", "Why hit softly?", "heavy_kills", 4.0],
	"roll": ["Roly-Poly", "Walking is for others.", "rolls", 12.0],
	"dodge": ["Can't Touch This", "Rolled right through trouble.", "dodged", 4.0],
	"doctor": ["Doctor Hug", "Kept everybody in one piece.", "healed", 60.0],
	"show": ["Showstopper", "Saved the big moments for everyone.", "ults", 2.0],
	"gadget": ["Gadget Goose", "Pressed all the buttons.", "gadgets", 6.0],
	"snack": ["Snack Inspector", "Tested everything on the belt.", "snacks", 2.0],
	"brave": ["Brave Pincushion", "Took one for the team. And another.", "hurt", 120.0],
	"spend": ["Generous Pockets", "Paid so everybody could have fun.", "paid", 10.0],
	"walk": ["Scenic Route", "Saw every corner of the globe.", "walked", 40.0]}
## For toys that did nothing special, or joined late.
const SPARE := {
	"well": ["Well Wound", "Ticking nicely, start to finish."],
	"company": ["Best Company", "It would have been dull without you."],
	"steady": ["Steady Spring", "Calm, whatever happened."],
	"lucky": ["Lucky Button", "Things just went well around you."],
	"mascot": ["Party Mascot", "Everybody felt braver."],
	"mystery": ["Mystery Toy", "What were you up to?"]}

static func title(id: String) -> Array: return ALL.get(id, SPARE.get(id, SPARE.well))

## Who stands in front on the stage: counted fairly for every way of helping, not only for damage.
const WORTH := {"damage": 3.0, "kills": 1.0, "healed": 2.0, "helped": 1.5, "gold": 0.4, "crates": 0.4, "chests": 0.4, "dodged": 0.5, "ults": 0.8, "gadgets": 0.5}

static func star(tally: Tally, ids: Array) -> int:
	var best := 0
	var most := -INF
	for id in ids:
		var points := -0.4 * tally.of(id, "downs")
		for key in WORTH:
			var sum := 0.0
			for other in ids:
				sum += tally.of(other, key)
			points += WORTH[key] * tally.of(id, key) / sum if sum > 0.0 else 0.0
		if points > most:
			most = points
			best = id
	return best

## {player id: award id}. Whoever stands out most from the others chooses first.
## `bots` get one of the kind spare ones, so no person misses a title.
static func hand_out(tally: Tally, ids: Array, bots := []) -> Dictionary:
	var claims := []
	for what in ALL:
		var key: String = ALL[what][2]
		var sum := 0.0
		for id in ids:
			sum += tally.of(id, key)
		for id in ids:
			var mine := tally.of(id, key)
			if mine >= ALL[what][3]:
				# Against the party's average; alone, against what it takes at least.
				var others: float = (sum - mine) / maxf(ids.size() - 1, 1.0)
				claims.append([mine / (maxf(others, ALL[what][3] * 0.5)) if ids.size() > 1 else minf(mine / ALL[what][3], 6.0) / 6.0 + randf() * 0.5, id, what])
	claims.sort_custom(func(a, b): return a[0] > b[0])
	var out := {}
	for claim in claims:
		if not out.has(claim[1]) and not claim[2] in out.values():
			out[claim[1]] = claim[2]
	var spare: Array = SPARE.keys()
	spare.shuffle()
	for id in ids + bots:
		if not out.has(id):
			out[id] = spare.pop_back()
	return out
