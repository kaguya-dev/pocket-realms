# Pocket Realms

Co-op action RPG for 1-4 players on a local network. Godot 4.8, GDScript.

Setup: put the Godot 4.8 Linux binary at `.tools/godot/Godot_v4.8-stable_linux.x86_64`
(from the official Godot releases), then run `tools/run --headless --import` once.

- `tools/run`: play (memory capped at 3 GB)
- `tools/pack`: build the release files in `build/` (compact zip and one-file Linux installer)
- `tools/test`: four real game processes play together; checks results and refreshes `screenshots/`

## Layout
- `game/data/`: heroes, enemies and combat numbers (JSON). Tune the feel here.
- `game/scripts/net.gd`: hosting, joining, discovery and all network messages
- `game/scripts/world.gd`: game rules (run by the host only) and showing their results
- `game/scripts/player.gd`, `enemy.gd`: characters
- `game/scripts/realm.gd`: builds islands, bridges and scenery from a seed
- `game/shaders/`, `toy.gd`, `fx.gd`: the toy look (curved world, clay shading, outlines, impact stars)
- `ui_kit.gd`, `hud.gd`, `menu.gd`: interface
- `game/dev/`: scripted test player, inactive in normal play

## Network
UDP 24565 (game) and 24566 (finding games) must be open on the host.
The host decides damage, health and enemies. Players control their own movement.

Art: KayKit by Kay Lousberg (CC0), www.kaylousberg.com
Fonts: Lilita One and Fredoka (SIL OFL), licences in `game/assets/fonts/`
