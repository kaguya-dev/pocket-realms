# P15: the Wind-Up Circus (branch v0.8-circus, contains v0.8-backgrounds)
- World `circus`: data/worlds/circus.json (islands, 5 foes, super boss, rungs), bosses.json (3 bosses), weather `grand_parade`, story, stickers, texts in pt/circus08.json. Everything is built in code (circus_kit/dressing/stand/sky, *_look); CraftThings.dressed() gives toys the handmade paint. A sculpted piece named toy_c_NAME would take its place by itself.
- Audience: circus_twist.gd reckons a mood on the host (foes, dodges / hits, falls), circus_stand.gd seats at most 108 people in one MultiMesh, moved by crowd.gdshader. In the great ring only presents fly.
- Dona Cartola (circus_cartola.gd): a rule per act. Two rules have no FoeMark: CircusGold (covers(), refuge()) and CircusStill (is_on()); bot_sense.gd and the simulated player know both.
- Worn looks and weapons are made in code, too: circus_worn.gd, asked by LookParts.part(). Nothing in worn.res or things.res changed. Ride: circus_ride.gd. Pet: `hatter` in pet_look.gd.
- Music: circus and circus_boss, both with a layer (_fight, _boss_fury).
- Map: only a stop and a road in map.json; the map package may move both.
- Checks: circus_check, foe_check --world=circus, bosses_check --only=c_twins,... Pictures: circus_peek.
- Trims in progress.json are a first guess (8 seeds, alone, Lively; the twins and the cannon changed after the last run): run tools/sim/ladder once more with a party of 3.
- Not seen: tomatoes in a picture, the wagon with riders on the map, a real phone, a guest's PC. The world counts as `circus` in every list by itself (gears 38).
