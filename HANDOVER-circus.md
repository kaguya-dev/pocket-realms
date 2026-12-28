# P15: the Wind-Up Circus (branch v0.8-circus, contains v0.8-backgrounds)
- World `circus`: data/worlds/circus.json (islands, 5 foes, super boss, rungs), bosses.json (3 bosses), weather `grand_parade`, story, stickers, texts in pt/circus08.json. Everything is built in code (circus_kit/dressing/stand/sky, *_look); CraftThings.dressed() gives toys the handmade paint. A sculpted piece named toy_c_NAME would take its place by itself.
- Audience: circus_twist.gd reckons a mood on the host (foes, dodges / hits, falls), circus_stand.gd seats at most 108 people in one MultiMesh, moved by crowd.gdshader. In the great ring only presents fly.
- Dona Cartola (circus_cartola.gd): a rule per act. Two rules have no FoeMark: CircusGold (covers(), refuge()) and CircusStill (is_on()); bot_sense.gd and the simulated player know both.
- Worn looks and weapons are made in code, too: circus_worn.gd, asked by LookParts.part(). Nothing in worn.res or things.res changed. Ride: circus_ride.gd. Pet: `hatter` in pet_look.gd.
- Music: names circus, circus_boss (and _fight, _fury); sound.gd plays STAND_INS until the files are there.
- Map: only a stop and a road in map.json; the map package may move both.
- Checks: circus_check, foe_check --world=circus, bosses_check --only=c_twins,... Pictures: circus_peek.
