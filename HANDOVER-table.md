# Handover: Dicey Heights (world `table`), 26 December 04:25
State: every shape is WRITTEN and builds without error within its triangle limit (counted on the notebook, no pictures). The scenery was photographed after the first hand-over: build/craft/_photos/table_scene.png (small, seen from far). It reads well; the hand of cards
(tree_c) floated above its rack, corrected since but not photographed again. The enemies and masters have NOT been seen (job may still be queued). Nothing packed or switched on.

## Files
- tools/craft/sets/scene_table_kit.py (dice, cards, pawns, dominoes, jigsaws, signs), scene_table.py (small scenery), scene_table_marks.py (7 landmarks, home, islets), scene_table_view.py (sheets)
- foes_table_kit.py, foes_table.py (5 common toys, thrown dice), foes_table_bosses.py (4 masters, giant die, big domino, flying cards, clock hand, white flag, 3 crates), foes_table_show.py (sheets)
- game/scripts/craft_table.gd: the wiring, never run. table_sky.gd (walking pawns, card butterflies), table_clock.gd, table_chain.gd (domino material) take the sculpted piece when there is one.
- table.json does NOT name craft_table.gd yet: without packed pieces it would break the world for the others.

## Next, in this order
1. See whether these ran: `tools/craft/craft scene_table scene_table`, `scene_table_view zz_table`, `foes_table toy_t_`, `foes_table_bosses toy_`, `foes_table_show zz_tf`. Two background jobs of mine were waiting in the queue; they may have died with me.
2. `tools/craft/craft photo zz_table_marks_a,zz_table_small,zz_table_view --shots game --size 640 --out build/craft/_photos/table_scene.png`, and `photo zz_tf_all,zz_tf_bosses --shots front,back --size 640 --out build/craft/_photos/table_foes.png`. Shrink to 1000 px, look, correct.
   Look for: windings (both sides of jigsaws, cover signs, fins, wings, scarf), sign pieces that flicker on cards, the visor over the Card Shark's brows, Baron's eyeglass and crown against his brows, Dominic's scarf against his chin, hands of the noodle arms.
3. `tools/craft/pack.py --check ...`, then under the lock `flock /tmp/pocketrealms-pack.lock python3 tools/craft/pack.py`; commit the packed files at once.
4. In table.json under "scripts": `"craft": "res://scripts/craft_table.gd",`. Commit the new craft_table.gd.uid too.
5. Checks of WORLDS.md part 6, triangles old against new, sheet build/look07/world_table.png. look_race `--foes=1` does not dress this world's enemies (see ENGINE_WISHES); use bosses_check / table_peek.

## Known
- table_check (headless, WITHOUT the new pieces): exit 1, two FAILs ("his dice miss who leaves", "Minute Minders take some of the throwers' places") and SCRIPT ERRORs inside table_check.gd's own _reset. Not compared with a run before my edits; my edits touch pictures only.
- Left as they are: turning floor squares (table_flip.gd, they take the board's colour), paint strokes (table_paint.gd), warning marks, the picture in the globe.
- Triangles: landmarks 592 to 2777, common toys 1740 to 2620, bosses roughly 6000 to 8800 with both arms; trees 389 to 456.
- `toy_t_little8a4a86ff`, `toy_t_diefff2d8ff` and so on: the colour is part of the key.
- Table_test script to build everything locally without Blender: import the set, run each function on a Piece and count (a few seconds).
