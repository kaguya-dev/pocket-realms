# Handover: Dicey Heights (world `table`), 26 December, finished
Everything is sculpted, seen, packed, wired (game/scripts/craft_table.gd) and switched on in table.json. Sheet: build/look07/world_table.png.
- Dice Tower island, `empty` race, old against new: 70.2 + 80.3 (shadow) thousand triangles against 44.8 + 34.6; GPU 2.91 ms against 2.74 ms (RX 6600). With toys and enemies: 599 + 597 against 342 + 320; 4.17 ms against 3.73 ms.
- table_check needs `--world=table`; without it "Minute Minders ..." fails and _reset gives script errors, in v0.6.1 too.
- "a kick always brings another number" fails now and then, in v0.6.1 too (1 of 6): the player the check sends away sometimes comes back beside the die before the first kick is counted. The check's fault, not repaired.
- table_flip.gd: the squares' culling box stood at 0,0,0 of the world; on boards far from there they could stay unseen. It is at the squares now.
- foes_table_kit.py has its own slab() (the shared one fans out from 0,0: outlines beside the middle get spokes) and clean() (empty triangles make Blender crash).
- Pictures: table_peek --what=sheet|masters|floor|marks|close [--old] [--pt]. --out must end in /. through tools/far.
- Not checked: gold champions, a guest's view, the globe's picture (still the old one).
