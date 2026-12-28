# P5: ladder of bosses and great bosses (branch v0.8-bosses)
- Rules: Progress.next_boss / may_fight / choices / boss_for / is_great; a world opens with the great boss of the one before (is_unlocked). `Progress.ladder()` and OPENERS are gone, "unlock"/"needs" in data/worlds too.
- P6: switch gears on in `Progress.has_gears()` (returns true today; numbers: gears_needed). Old saves: only account.medals count now, so the upgrade must give the great boss's medal for a beaten main boss (Desert: d_knight was the main one), and open worlds must stay open.
- Choosing again: lobby.choose_boss(id), "" = whose turn it is; a button on the Play card (lobby_play `_waits`), shown once somebody is beaten. Guests are not told the choice in the lobby.
- GameData.bosses(world): great one first, then down the ladder. Desert's `boss` is d_pharaoh: story lines, world text and ride follow him.
- Great bosses: scripts/boss_finale.gd; data/progress.json "great" (marks, floor 15.5 m, island 19.5 m). In the 4th phase `phase` stays 2 and `finale` is true. New moves: hours, pyramid, spotlight, cobweb, grid, checkmate, crossword.
- Tuning: data/progress.json "trim" {hp, damage} per boss, bosses only. Then `SIM_PORTS=46500,400 tools/sim/ladder --party=1 --seeds=10 --far=0 --here=4` on enzolab.
- Music: Mission.heat() goes by phases (BossFinale.heat); table_boss and library_boss have no fury layer yet.
- Checks: bosses_check --case=rules | finale | play, or --part=1/2, 2/2 (fair moves). The own shield hid hits in bosses_check and foe_check; both take it off now.
- Not done: party of 3 on the ladder, other difficulties, the new moves on a phone; hardcore_check fails 5 (XP fading), before this branch too.
