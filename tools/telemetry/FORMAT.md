# Play data: `pocketrealms-playtest-AB12.prdata`

One file per installation, in the game's user folder. Written by `game/scripts/telemetry.gd` (what) and
`telemetry_file.gd` (how), read by `report.py`. AB12 is the start of a random number made for this only;
"Delete my data" throws it away with the file. All numbers little endian.

## File
| bytes | what |
|---|---|
| 8 | `PRDATA1\n` |
| 8 | the installation's number, letters and digits |
| ... | blocks, one after the other |

## Block (24 bytes, then the packed data)
| at | type | what |
|---|---|---|
| 0 | 4 bytes | mark `F5 50 52 42` |
| 4 | u8 | kind: 1 sums, 2 detail, 3 picture (private test versions only) |
| 5 | u8 | flags: 1 loose (fresh, not joined yet), 2 thin (fine records are gone); of a picture its rank times 4 (0 quiet, 1 a moment, 2 a fall or a note) |
| 6 | u16 | 0 |
| 8 | u32 | session, a random number |
| 12, 16 | u32, u32 | size packed, size unpacked (each at most 262144) |
| 20 | 4 bytes | the first four of the MD5 of bytes 4 to 19 and the packed data |
| 24 | | one Zstandard frame |

A reader that meets something else looks for the next mark and goes on there. A pair of loose blocks is added
every 20 to 28 seconds, when the player leaves the app and at the end. The next start joins each session's
blocks into one of sums and a few of detail (written beside the file, then renamed). The file never passes
5,000,000 bytes: above 90% it is brought down to 80% by dropping, oldest first, (1) records with a number
below 16, (2) all detail, (3) only if sums alone fill it, whole sessions.

## Sums: a JSON object
Every loose block holds only what is new. Parts of a session are joined key by key: numbers add up, `max_...`
keeps the bigger one, lists get longer, words and everything inside `is` are replaced, objects are joined inside.
New keys may appear at any time; readers skip what they don't know and must live with what is missing.

- `is`: `v` version, `hour` ("2026-12-25 22", never finer), `os`, `phone`, `model` (phones), `cores`, `ram` (GB), `gpu`, `renderer`,
  `screen`, `window`, `start_s`, `settings`, `schema` (below), `format`, `test` (test players: who, class, seed)
- `secs`, `away` (another window in front), `end`: quit, off (switched off), paused (phone). Without `end` the game
  was gone all of a sudden, unless it is the last session in the file: that one may still have been running
- `screens`: {screen: {n, s}}; `clicks`, `dead` (clicks that did nothing): {"screen|button": n}; `set`: [{t, key, to, in}]
- `ms`: {world, menus, loading, results: {"<17": frames of up to 17 ms, ..., "more", max_ms}}
- `net`: hosted, joined, guests_gone, ended {why: n}, failed {why: n}
- `errors`: [text], `notes` (F8): [{t, in, run, room, x, z, foes}]
- `runs`: {"1": mission}
  - `is`: t, world, difficulty (0-4), rule, boss, seed, foes (their level), party (people only), bots (how many), host, class, level, gear {slot: [id, rarity, level]},
    body, perks, paths, gadgets, ult, gold, input, load_s
  - `end`: won, lost, left. `secs`, `fight_s` (an enemy within 6 m), `still_s` (of those, standing), `max_hp`, `downs`, `revive`, `last_stand`, `healed`, `close_calls`
  - `rooms`: {"3 fight": {n, s, is: {x, z, r}}} with the room's middle and radius
  - `deaths`: [{t, room, x, z, by, hit, hp (before the last blow), lost5 (in the last 5 s), foes}]; `stuck`: [{t, room, x, z}], 45 s on one spot with nobody near
  - `hurt`: {"enemy/attack": {n, hp, max_hit, downs}}. The attack is a warning's shape, a shot's look, the class of a thing nearby, `blow` or `fall`; seen from outside, so a crowd can mislead it
  - `dealt`: {enemy: {n, hp, kills}}; `by`: {plain, heavy, gadget or ultimate: {n, hp}}, where heavy blows just after a gadget are taken for the gadget's
  - `rolls`: n and what each was good for: hit, close, warned (began on a warning), near (a foe within 8 m), calm; `short` (4th in a row or later)
  - `marks`: {shape: {left, rolled, hit, stayed}}; `react`: {seconds until they moved: n}; `dist`: {metres to the nearest foe: half seconds}
  - `press`: {action: n}; `did`: {gadget, belt item or ultimate: n}; `ult_wait`: [seconds a ready ultimate waited]; `found`: gold, xp, rarity_N

A guest's file and a host's file tell only of their own player. Of friends there is just the size of the party.

- From 0.8.0, in a run: `is` also has `hard` (Hardcore), `rung` (0 to 3) and `fights`. `shield`: {max_own (the biggest; `most` in 0.8.0-beta1 was added up by mistake), fight_s, gone_s (of those, without own shield), broke (times)}.
  `road`, at the end: {stall: {what: how many sold}, spent, coins, springs, hard_xp, masterworks, dry (bosses since the last one)}.

## Detail: chunks
All numbers are zigzag varints (as in Protocol Buffers `sint64`): `[length][seconds since the start][mission][words: how many, then length and UTF-8 each][records]`.
A record is `[number][tenths of a second since the chunk began][length][fields]`. Its fields are in the session's `is.schema`
({number: [name, field, ...]}): `@name` is a word by its place in the chunk's list, `*name` a column with as many entries as the field
`n` says, `*+name` the same as differences to the entry before.

| number | record | fields |
|---|---|---|
| 1 | path | n, x, z (metres), hp (%), foes within 6 m, attacks pressed, other keys (bits: dodge, ability_1, ability_2, ultimate, together, belt_1-4, map, emote, pause); an entry a second, the last at the record's time |
| 16, 17 | screen, room | name |
| 18 | roll | row, outcome (0 calm, 1 near, 2 warned, 3 close, 4 hit) |
| 19 | hurt | amount, hp before, source |
| 20 | down | x, z, source |
| 21 | did | what |
| 22 | over | won |

## Private test versions
With the project setting `application/config/alpha` (`ALPHA=1 tools/sim/playtest`) `game/scripts/telemetry_alpha.gd` adds what follows.
The file is called `pocketrealms-alpha-AB12.prdata`, so an ordinary version never goes on with it. Such a file is not for strangers: its pictures show the screen, so also the names on it, and in the lobby the address in the home network. An ordinary version writes none of this,
and there the promise "never a name" holds. The file may then have 10,000,000 bytes. Room is made in this order, always the oldest
first: quiet pictures, other moments, records below 16, all detail, falls and notes, whole sessions.

**A picture** is a block of its own, unpacked: `[length][JSON][WebP, 640 wide]`, the length as in detail. The JSON has `t` (seconds since
the start), `run` (0 outside missions), `why`, `in` (screen), `room`. `why`: before-fall, fall, low-health (under 20%), big-blow (over a third of the health),
boss, boss-half, boss-beaten, won, lost, results, frame-NNNms (over 120), page (a menu for the first time), dead-click, minute (each one of
fighting), note (F8). At least 4 seconds apart except falls, at most 60 a mission: quiet ones stop at 40, others at 52.

**More sums.** `is.alpha`: true. `pictures`: how many were taken. In a mission:
- `heals`: {source: {n, hp}}, only what really healed: "life on hit", "item", "gadget: ...", "perk: ...", "kill (perk)", "ultimate", "finisher", "event",
  "found bot", "checkpoint", "got up"; a friend's begin with "friend, ", a bot's with "bot, "
- `given`, `taken`: {code: {n, hp}}. The code is "script/function" of whatever dealt the blow, or "shot/" and the shot's look or name
  ("shot/bow big move", "shot/double nock", "shot/finale"). Only health really lost: exact, unlike `hurt`, `by` and `dealt`, which are guesses and count the full force of a last blow.
  A guest's `taken` says "guess: enemy/attack"
- `deaths` also have `code` (as in `taken`), `foe` (whose, empty: nobody's) and `far` (tenths of a metre), if the host knew; `did` also counts "big move"
- `arrows`: n, hit, perfect, perfect_hit, draw_s (added up), max_row, far {metres, in steps of 3: {n, hit}}
- `answers`: hard (easy, right, hard), fun (bad, fine, great), annoyed (nothing, enemies, boss, bots, controls, camera, menus, performance)
- `bots`: [{class, level (0 Beginner, 1 Buddy, 2 Veteran), mood, own_toy, share (of all the damage), damage, downs, falls, hops, revives, healed}], only in the host's file, also if the mission was left. Their blows, shots and healing are nowhere else

`arrows` are the plain and perfect shots, without the darts of the big move and of perks. `heals`, sources and `arrows` are what the host
knows, so a guest's file lacks them. No picture is taken while another window is in front.

| number | record | fields |
|---|---|---|
| 2 | fight | n, x, z (tenths of a metre), hp, far (to the nearest enemy, tenths of a metre), foe, aim (degrees); four a second with an enemy within 15 m. `*@name` is a column of words |
| 3 | gave | amount (health the enemy really lost), far, flags (1 heavy, 2 beaten, 4 critical), foe, source, force (of the whole blow) |
| 4 | took | amount, hp before, far (from where it came, -1 unknown), seen (as in hurt), source, foe (whose code; empty: nobody's), force. The amount is never more than the health there was |
| 5 | healed | amount (tenths), hp before, source |
| 6 | warned | shape, owner, moved (hundredths of a second, -1 never), how (left, rolled, hit, stayed) |
| 7 | arrow | draw (ms), perfect, row, far (first hit, or where it ended), hits, foe |

**Later versions:** new fields go at the end of a record, new records get new numbers (below 16 if they are fine
detail), nothing is renumbered or given another meaning. Then old files stay readable, and old readers skip the rest.
