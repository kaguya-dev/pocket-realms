# P14 quick comfort (branch v0.8-comfort)
- Going on: next_mission.gd, button in hud_results.gd, sign in the lobby (6 s, "Stay here" stops it). Host only, friends vote as before.
- Pointing: HudPointers.point/point_at -> Net.submit_mark -> show_mark; bots: BotCrew.marked. Touch: drag the face button onto a foe (TouchControls, "emote" now acts on letting go).
- Builds: Profile.buy_build/rename_build/build_price/builds_with, Prices.BUILDS; up to 6, length of data.builds is the number owned (no new save field). Use data.builds.size(), not Profile.BUILDS. The page shows three at a time; pressing the one in use renames it.
- "Better for me?": for_me.gd, ForMe.of/line and ForMe.Ribbon; bag, shop, crates, trade, finds. Same limits as Profile.better()/later().
- Waiting ultimate: HudPointers._watch_ultimate/_draw_crown, a crown with the key over the toy after 4 s of fighting.
- Start all over: start_over.gd, Profile.start_over/old_saves/bring_back; copies are profile.before-new-start.DATE.json, never deleted. Only from the title screen.
- Dead clicks: weapon in the hand has a button that says why, Fuse stays while it knocks (press again: faster), then "Next pair", selling moves on to something that can be sold, "Full" explains itself.
- Pace: Settings.pace(); phones choose Off / 60 / 30.
- Tests: dev/comfort_check (parts pages, saves, party), dev/comfort_peek (pictures).
