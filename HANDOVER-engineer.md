# Handover: Engineer in, Music Maker out (P9, P10), branch v0.8-engineer
- Rules in scripts/engineer.gd (host-authoritative; events eng_put/eng_gone/eng_wound/eng_boing, nothing per frame), looks in engineer_piece.gd, ultimates in engineer_ults.gd + ult_engineer.gd, drawings in hud_engineer_art.gd, weapons built in code in engineer_tools.gd (LookParts asks it by name; worn.res untouched).
- Turret, Spring Wall and Oil Post are gadgets with "class": "engineer" and "stands" in data/abilities.json, so keys, touch, pad, steps and prices are the usual ones. The wait starts when a piece is gone; nothing shortens it before (LatePerks._wind, Player.wind_gadgets).
- Weapons: "wrench" (winds up anybody's piece) and "cork" (one event per shot, not five). A class may have a second liked weapon: "also" in classes.json.
- Class branches may have 9 perks: Stats.rows puts the third into the last perk row. New: Helping Hands (Guard), Side by Side (Brawler), Spare Sparks (Tinker), Quick Thread (Puppet). In the Big Wind-Up the Guard now gets the fallen up, the Engineer fills everybody's own shield.
- The Tinker's path "Engineer" is now "Gadgeteer" (id gadgeteer); old saves keep it.
- Save step 4->5: Profile calls MakerFarewell.turn(). Its feats show in the collector's book under Visitors ("An old tune"). Ready-made bots are never saved, so no bot choice had to be converted.
- Numbers are a first guess: turret 13 a cork / 0.95 s, which engineer_check compares with an always perfect bow. dev/sim_player_check.gd plays --class=engineer.
- Found, not changed: the Tinker's Overclock raises only the host's limit; the player's own PC never attacks faster (Player.haste does not know it).
