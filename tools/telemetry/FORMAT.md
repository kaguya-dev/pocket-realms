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
| 4 | u8 | kind: 1 sums, 2 detail |
| 5 | u8 | flags: 1 loose (fresh, not joined yet), 2 thin (fine records are gone) |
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
  - `is`: t, world, difficulty (0-4), rule, boss, seed, foes (their level), party, host, class, level, gear {slot: [id, rarity, level]},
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

**Later versions:** new fields go at the end of a record, new records get new numbers (below 16 if they are fine
detail), nothing is renumbered or given another meaning. Then old files stay readable, and old readers skip the rest.
