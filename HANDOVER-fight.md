# P1 + P8 (branch v0.8-fight)
- Own shield: scripts/own_shield.gd; numbers in data/combat.json "shield" (part, wait, fill, on_top) and "cans".
- Only `World.host_heal(id, amount, show, from)` with from in Healing.MENDS mends; everything else calls `host_shield`.
- On Player, for host and guest: own, own_max, buffs & Player.COMING, cans_left. Drawn in heart_row.gd (strip).
- More cans in a mission (shop): `world.healing.host_more_cans(id, n)`. Stock still has to be owned.
- Hardcore: scripts/hardcore.gd. `Life._host_revive` is the single gate. Pay: account.hardcore {run, xp}.
- Skulls: account.medals "skull:<boss>", "bots:skull:<boss>".
- Checks: dev/heal_check, dev/hardcore_check. Pictures: lobby_peek --only=hardcore, hud_peek --state=shield|win|down --hard.
- Not done: simulated players (sim_player_check) don't step back when the shield breaks; HEAL not compared with 0.7.1 in simulations; no telemetry events for shield/Hardcore; class Music Maker's texts change again in P9.
