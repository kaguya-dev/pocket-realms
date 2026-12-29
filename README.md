# Pocket Realms

> **This branch is the 0.8.0 beta, a test version.** It has saves of its own, starts from zero and lies beside your normal game.
> For normal play take [0.7.1](https://github.com/kaguya-dev/pocket-realms/releases/tag/v0.7.1).

Co-op action RPG for 1-6 players on a local network, on Windows, Linux and Android. Wind-up toys explore worlds inside
snow globes: a floating forest, a haunted hollow, a neon city in the clouds, and five more to open. Made with Godot 4.8, in English and Portuguese.

- Eight worlds on one long road, with 32 bosses and a great one at the end of each, all in a handmade cartoon look
- A prologue that is played and teaches how
- Six classes with three ultimates each, a perk tree, gear, pets and body sizes that change a little of what a toy can do
- Six gadgets, each with three steps and a choice at the end
- Bots that help when friends can't come, up to five in a party
- A map to ride across, with the whole party in one of nine vehicles
- Five difficulties, from Cosy for families to Overwound, and Hardcore for those with nerves
- Music played by recorded instruments, calm on a walk and fuller in a fight

![The lobby with a party](screenshots/lobby.png)

| | |
|---|---|
| ![Floating Forest](screenshots/forest_fight.png) | ![Haunted Hollow](screenshots/haunted_fight.png) |
| ![Neon Skyworks](screenshots/future_fight.png) | ![Frozen Music Box](screenshots/frozen.png) |
| ![Sandbox Desert](screenshots/desert.png) | ![Three ultimates at once](screenshots/ultimates.png) |
| ![Dicey Heights](screenshots/table.png) | ![The Whispering Stacks](screenshots/library.png) |
| ![The map of the worlds](screenshots/map.png) | ![Keeper Shushworth](screenshots/boss_library.png) |
| ![Tic in the toy shop](screenshots/shop.png) | ![Count Cobweb](screenshots/boss_haunted.png) |

## Install
Download the file for your device from the release. Everyone in a party needs the same version and the same network (Wi-Fi or cable). 0.8.0 can't play together with 0.7.
- **Windows:** unzip `PocketRealms-<version>-windows.zip` and open `PocketRealms.exe`. If Windows doesn't know the app: More info, then Run anyway.
  When it asks about the network, allow it on private networks.
- **Linux, beta:** run `sh PocketRealms-<version>-linux-install.sh`, then open *Pocket Realms Beta* from the app menu. It asks whether to remove the old game, whose characters are kept.
  Or without installing: unpack `PocketRealms-<version>-linux.tar.gz` and open `PocketRealms.x86_64`. Nothing is installed.
- **Linux (64-bit):** in the folder of the download, run `sh PocketRealms-<version>-linux-install.sh`, then open Pocket Realms from the app menu.
  Run the new installer to update, or add `--uninstall` to remove the game. Both keep your characters.
- **Android 7 or newer:** open `PocketRealms-<version>-android.apk` on the phone and allow installing from that app when asked.

One player presses Play, the others press Join a friend. If the party isn't listed, type the address shown in the host's lobby.

## Development
Setup: put the Godot 4.8 Linux binary at `.tools/godot/Godot_v4.8-stable_linux.x86_64`
(from the official Godot releases), then run `tools/run --headless --import` once.

- `tools/run`: play (memory capped at 3 GB). Tests stay under 6 GB and a quarter of the processor together, and don't start while somebody plays, see `tools/limits`
- `tools/export [Windows|Linux|Android]`: ready-to-run games in `build/<version>/`. Needs the Godot 4.8 export templates in `.tools/templates`
- `tools/beta`: a public test version with saves of its own, beside the real game
- `tools/pack`: exports all three and packs the release files in `build/<version>/release/`
- `[BOTS=4] tools/test [--world=haunted] [--port=N] [--out=/abs/dir]`: four real game processes play together; checks results and saves pictures in `build/test/`

- Tests never open a window or play a sound. `tools/hidden` makes the screen they use; it needs `kwin_wayland`, `Xwayland` and `dbus-run-session`.
- `tools/queue`: who is testing and who waits. Every test takes one of four places by itself, by priority; `LIMIT=60 tools/run ...` stops a test after 60 seconds of running, not counting the wait
- `tools/peek <scene>`: run one scene on a hidden screen, for screenshots
- `[WORLD=haunted] tools/smooth [logdir]`: play a whole mission on a hidden screen, silently, and list every freeze, with a cold and a warm shader cache
- `tools/words`: list English text that has no Portuguese yet (`game/data/pt_BR.json` and every file in `game/data/pt/`)
- `tools/trailer/`: films the trailers with the real game (`film`), makes their music (`music*.py`) and cuts them (`edit*.py`)
- `dev/strip_moves.gd`: leaves unused animations out of the enemy models while they are imported
- `tools/looks/bake.py`: rebuild the character parts
- `tools/craft/`: the handmade look. `STYLE.md` has the rules, `WORLDS.md` the way to a new world, `PACKING.md` how pieces get into the game. Needs Blender
- `tools/sim/`: test players and bots in many missions at once, `tools/sim/playtest` builds a private test version with saves of its own
- `tools/make_audio.py`: regenerates the synthesised sounds
- `tools/music/`: the tunes played by recorded instruments (CC0, kept outside git): `render.py forest` makes one, with the layer that a fight adds
- Headless checks: `tools/run --headless res://dev/<name>.tscn -- --autopilot=none` with
  `rules_check` (combat, classes, saving), `look_check` (every outfit), `looks_check` (cosmetics), `build_check` (Build and Look pages on every screen)
  and `level_check` (24 level seeds). With `--autopilot=`: `foe_check` (enemies, boss), `bosses_check` (every other boss), `missions_check` (rules, goals,
  surprises), `shop_check` (stall, fusing, swaps), `comeback_check` (rejoining), `emotes_check`, `frozen_check`, `desert_check`, `table_check`,
  `library_check`, `roll_check` (rolls in a row, close calls), `archer_check`, `story_check`, `eggs_check` (small jokes, album, book), `map_check` (the map of the worlds), `cinema_check` (boss films, stage), `toys_check`
  (emotes, pets, trophies, lobby), `levels_check` and `luck_check`. `upgrade_check` loads a copy of an older save
- `menus_check` (headless, `--autopilot=`): settings, keys, credits, tips, help and goals in a fight, hit numbers; without `--autopilot=` it checks that settings are saved.
  `menus_peek` (with `tools/peek`, `--logo`) photographs the logo, credits, keys, changes between screens and the warnings with patterns
- `balance_check` (headless, `--autopilot=`): a middling player plays a whole mission alone, fast; compares worlds and difficulties

- `bots_check`, `gadgets_check`, `vote_check`, `heal_check` (healing and the belt's pauses), `body_check` (rides and body sizes), `films_check` (nobody is cut off in a boss film),
  `cut_check` (nothing is cut off in the menus), `goods_check` (everything the shop sells): how to run each stands at its top
- `readme_peek` and `journey_peek` (with `tools/peek`): the pictures in `screenshots/`
- `sim_player_check` (headless, `--autopilot=`, `--fixed-fps 60`): test players with a person's reactions play missions or a whole career; `tools/telemetry/report.py --players`
  compares them with real people
- `telemetry_check` (headless, `--autopilot=`): the play data survives crashes, damage and a full file, and holds nothing about the person.
- `tools/telemetry/report.py file.prdata ...`: what the files of playtesters show; format in `tools/telemetry/FORMAT.md`. Players are asked once,
  the file stays on their device until they send it. Tests write only with `--telemetry=/abs/file.prdata`
- `tools/far <test>`: the same test on a second PC over SSH, see the file
- `first_steps_peek` (with `tools/peek`): a newcomer's first quarter of an hour with a real mouse, one picture per step
- `touch_peek` (with `tools/peek`): plays with real touch events. `--touch` forces touch controls on a PC,
  `--phone` the phone settings, `--safe=110,0,60,45` a notch, `--rendering-method mobile` the phone renderer,
  `--keyboard=500` an open keyboard. `--menus` and `--round` (title to results and back) play other parts
- `pad_peek` (with `tools/peek`): the whole game with only a gamepad; something must always be lit up
- `cost_check` (with `tools/peek`): what a frame costs in each world and for each picture preset
- `net_check`: separate processes; guests join, leave and crash at every moment of a mission. `save_check`: killed while
  saving, damaged, old and newer saves. Both with `--autopilot= --port=N`; the other cases are listed in the files
- `away_check`: a guest whose phone shows another app for 35 seconds stays in the party (see the file)

## Phones
- `input_mode.gd`: mouse, gamepad or touch, asked by everyone. `handheld.gd`: notches, button sizes, Wi-Fi lock
- `touch_controls.gd`: joystick and buttons in missions. `touch_menus.gd`: scrolling, hints and keyboard in menus
- Android permissions: INTERNET, ACCESS_NETWORK_STATE, ACCESS_WIFI_STATE, CHANGE_WIFI_MULTICAST_STATE, WAKE_LOCK.
  Target SDK 36 at most: from 37 on, Android also wants ACCESS_LOCAL_NETWORK, asked for while running.

## Layout
- `game/data/`: enemies, items, gadgets, consumables, looks and weapon combos (JSON). Tune the feel here.
- `game/scripts/net.gd`: the party, joining, discovery and all network messages
- `game/scripts/world.gd`: mission rules (run by the host only) and showing their results
- `mission.gd`, `level_*.gd`, `realm.gd`: waves, gates, chests and the level built from a seed
- `player.gd`, `enemy.gd`, `foe_*.gd`, `boss_winder.gd`: characters
- `profile.gd`, `stats.gd`, `loot.gd`, `loadout.gd`: saved character, builds, drops, checking other players' data
- `lobby*.gd`, `menu.gd`, `hud*.gd`, `icon_view.gd`: interface; `shop_*.gd`, `offers.gd`, `trade.gd`: Tic's stall and swapping
- `bots.gd`, `bot_*.gd`, `data/bots.json`: bots. `gadgets.gd`, `gadget_*.gd`, `music_box.gd`, `data/abilities.json`: gadgets and their steps
- `balance.gd`, `healing.gd`, `hunt.gd`: how hard the game is, all in one place. `skip_vote.gd`: voting
- `perks.gd`, `ultimates.gd`, `ult_*.gd`, `combos.gd`, `party_finisher.gd`, `mastery.gd`, `data/classes.json`: the classes
- `modifiers.gd`, `goals.gd`, `surprises.gd`, `coin_spot*.gd`, `helper_bot.gd`, `comeback.gd`: what else happens in a mission
- `haunted_*.gd`, `future_*.gd`, `frozen_*.gd`, `desert_*.gd`, `table_*.gd`, `library_*.gd`, `data/worlds/`: the worlds; `boss_*.gd`, `data/bosses.json`: the other bosses
- `character_visual.gd`, `look_*.gd`: how characters and their gear look. `craft_*.gd`: the handmade pieces. `look_body.gd`, `data/body.json`: body sizes
- `world_map.gd`, `map_*.gd`, `data/rides.json`: the map in the lobby and the vehicles. `story_*.gd`, `data/story.json`: act one. `boss_films.gd`, `cinema.gd`, `results_stage.gd`: films and the stage
- `eggs.gd`, `egg_*.gd`, `sticker*.gd`, `data/eggs.json`, `lobby_book.gd`, `data/book.json`: small jokes, the album and the collector's book. A new enemy needs a line in `book.json`
- `update_film.gd`, `data/news.json`: the film after an update; `tools/export` wants shots for every version
- `words.gd`: Portuguese
- `telemetry*.gd`: the play data, only after a yes
- `sound.gd`: effects and music
- `settings.gd`, `settings_popup.gd`: everything a player can set, for this PC (`settings.json` beside the saves)
- `key_map.gd`, `key_ask.gd`: which key does what, and changing it. Ask `HudKeycap.label(action)` for a key's name, never write it down
- `iris.gd`, `tips.gd` (`data/tips.json`), `opening_logo.gd`: the way between screens. Use `Iris.travel` instead of changing the scene
- `about_popup.gd`: credits, licences and news. `tools/export` packs `CHANGELOG.md` for it
- `warmup.gd`: draws one of everything behind the closed iris, so nothing has to load mid-fight
- `game/shaders/`, `toy.gd`, `fx.gd`: the toy look
- `game/dev/`: scripted test player and checks, inactive in normal play

Saves live in Godot's user folder (`~/.local/share/godot/app_userdata/Pocket Realms/profile.json` on Linux).

## Network
UDP 24565 (game) and 24566 (finding games) must be open on the host.
The host decides damage, health and enemies. Players control their own movement.

Art: KayKit by Kay Lousberg (CC0), www.kaylousberg.com
Instruments in the music: VSCO 2 Community Edition and VCSL by Versilian Studios (CC0)
Fonts: Lilita One and Fredoka (SIL OFL), licences in `game/assets/fonts/`  
Engine: Godot (MIT), licences in `game/assets/LICENSE-Godot.txt`
