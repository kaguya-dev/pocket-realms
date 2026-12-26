# Giving another world the handmade look: a recipe for one agent, one world
The forest is the example. First read STYLE.md ("Cartoon first", "The target", "Weight"), PACKING.md and the top of `piece.py`. Nothing in the plan, the fight or
the sizes changes: only what things look like. As long as a piece is missing the old one stands there, so you can go piece by piece.
WORLD = the file's name in `game/data/worlds/` (desert, frozen, future, haunted, library, table).

## 1. Make a list (half an hour, no sculpting)
- Scenery: read `game/scripts/WORLD_dressing.gd`. Every `_..._mesh()` and every `_mark_...()` is a piece or a few. Measure the old one: size, foot at the origin, what is solid (`_block`, cylinders).
- Enemies: `kinds` and `boss` in the json name them; their shapes are in `WORLD_*_look.gd`. Every `HauntedKit.once("KEY", ...)`, `_part("NAME", ...)` and `FutureToy.piece("KEY", ...)` is one piece.
- Write the list with a budget per piece to `build/craft/WORLD_places.md` (see `scene_forest_places.md`), and one joke per enemy: what you get in half a second, in plain black.

## 2. Names, and where a piece lies
| Piece | Name | Lies |
|---|---|---|
| scenery | `scene_WORLD_THING` | foot at 0,0,0, front +z, real size (trees and rocks: the size they mostly have) |
| enemy or boss part from HauntedKit, crates (`d_crate0`..2), thrown things | `toy_KEY`, KEY exactly as in the script (`toy_d_crab`, `toy_d_crab_claw-1`) | exactly as the old shape did: around the same origin, so all its movements keep working |
| TableLook `_part("NAME")` | `toy_t_NAME` | the same |
| FutureToy `piece("KEY")` | `toy_SCRIPT_KEY`, SCRIPT without `_look` (`toy_future_bot_body`) | the same |
| an enemy on the skeleton's bones | `foe_KIND`, `_weapon`, `_weapon_left`, `_shield`, `_key` | in the rest pose, with bones (see `foes_forest.py`) |
Keys with a space, a `#` or a colour inside need a line of code; keep those shapes for last. `toy_ foe_ boss_ prop_` get the ink line, `scene_` does not.
Do not make: chests, keys, loot, gates, shrines, the ground; the chests take the world's `chest` colours by themselves.

## 3. Budgets, in triangles (never above the old piece where that was lower)
Tree 500, bush/rock/flower/small thing 200, tuft 20 to 30, fence or bridge part 60, cloud 150, landmark 3500, islet home 900, common enemy with everything 7000, boss 14000.
What stands on every island counts most: a view is drawn up to three times (picture and two shadows). One landmark island in a real mission stays under 86,000 triangles for scenery.
Leaves, petals and grass that take the palette's colour: nearly white and of "felt" or "plush"; everything that keeps its colour: "wood" or "knit". Glowing parts: "glow".

## 4. Sculpt
Your own files only: `tools/craft/sets/scene_WORLD.py`, `foes_WORLD.py`. Then `tools/craft/craft scene_WORLD` and photographs, as in STYLE.md. Eyes: small, simple and the same shapes as in `eyes.py`; enemies get theirs sculpted.
Then `tools/craft/pack.py --check scene_WORLD toy_KEY` until nothing starts with `!!`, then `tools/craft/pack.py`. It writes `game/assets/craft/*.res`: only one agent packs at a time, ask the lead.

## 5. Wire it
- Enemies, bosses, crates: nothing to do. `CraftThings.toy()` finds `toy_KEY`, and hit flash, gold champions and ink work by themselves. A shape that brings its own material keeps it: give it `CraftThings.paint_for(shape, material)`.
- Pieces that lie in the rest pose instead (`foe_`, `boss_`): `CraftThings.wear()` for the body, `FoeLook.part()` for what turns or flies off, `FoeLook.new_key()`; see `BossLook.SCULPTED` and `piggy_look.gd`.
- Scenery: `game/scripts/craft_WORLD.gd` that `extends` the world's old dressing (copy the form of `craft_forest.gd`). Override only what has a new mesh:
  `func _tree_mesh(look, leaves): return CraftForest.made("scene_WORLD_tree_" + "ab"[look % 2], size, 0.09, leaves)`. Numbers: size, wind (0.09 trees, 0.25 bushes, 1.0 grass), leaf colour.
  Small one-offs: override `_once()`. Bridges, garlands: many pieces in one mesh with `CraftThings.put_together()`. Landmarks: `_mark_THING()`, moving parts as nodes of their own with `realm.spin()`.
  Clouds: `static func cloud_mesh(kind)`. Keep every `_block`, every solid and every `rng` call of the old function, or places move and friends see another island.
- One line in `game/data/worlds/WORLD.json`, under `scripts`: `"craft": "res://scripts/craft_WORLD.gd"`.
- Traps: names of functions clash with the base class, silently; dyes and materials are shared, never change what `Toy.craft()` returns; shaders are not yours.

## 6. Check, in this order
1. `LIMIT=100 tools/run --headless res://dev/look_shaders.tscn -- --autopilot=none --port=N`, then the same with `look_check` and the world's own `WORLD_check` if there is one. Read the output for `SCRIPT ERROR`; a green end is not enough.
2. Every landmark and the enemies, beside the old look:
   `SIZE=1920x1080 LIMIT=170 tools/far tools/peek res://dev/look_race.tscn -- --autopilot=none --port=N --dir=$PWD/build/pics --world=WORLD --at=LANDMARK --shots=mill,game,fight --sides=new --foes=1`
   Old look: `--sides=old` in a second run, because scenery is built with the mission. Look for: feet in the ground, things that float, a landmark's solid that no longer fits, a palette that kills the joke.
3. Enemies move, wind up, get hit, fall, and as champions turn gold: `bosses_check --only=WORLD --case=play`, and a row of them as in `--shots=small,small_back,bosses,bosses_back` (names in `look_race.gd`, SMALL and BOSSES).
4. Triangles and speed: the same command with `tools/queue -w 17 -t 200` before `tools/peek`, once with `--race=old,empty` and once with `--race=new,empty`, both with `--at=LANDMARK`. Not slower, not more triangles.
5. One sheet, old beside new, at most 1000 px, for the lead. Commit your own files only.
