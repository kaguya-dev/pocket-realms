# P6: gears, map, old saves, looks with worlds, Pioneer set (branch v0.8-map)
- Gears are counted, never saved: scripts/progress.gd, part "Gears" (gears_of, gear_in, open_in, next_goal). Numbers in data/progress.json. GameData.WORLDS now has the order of the road; a new world needs a line in both, in data/map.json (stops, roads); OldSaves.WAS stays as it is.
- Save: `_upgrade` step 4 calls OldSaves.to_road() (scripts/old_saves.gd). The Engineer's one call goes at the comment there. New in the account: crowned, kept_open, pioneer {since, shut, gems, told}, looks_seen, left_aside.
- PAID (15 gems a world that shuts) is my number, not the owner's. Test-version saves of 0.8 without "crowned" are converted, too.
- Map: one road; MapSign (medals, secret, gears), MapGoal (arrow, the boss that waits), GearsPopup (also "Still locked"), lamps stay lit on the way travelled.
- RoadLetter: once, for old saves. AsidePopup: a save that 0.7 put aside, asked in the menu (Profile.left_aside / bring_back).
- Looks: Profile.look_waits(part, choice), new_looks(), saw_looks(). In looks.json {"pioneer": true}: owned by Profile.is_pioneer(); every save of a version 0.x is one.
- Pioneer pieces: tools/craft/sets/pioneer08.py. A new WORN piece: name in pack.LIKE, then `pack.py --add NAMES`.
- Old saves battery: tools/old_saves/make writes them with the old tags' code, dev/old_saves_check reads them; dev/upgrade_check for a copy of a real one (prints nothing private). Pictures: dev/map08_peek.
