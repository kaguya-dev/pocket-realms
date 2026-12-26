# The handmade look of 0.7.0: rules for everybody who makes pieces

Pocket Realms: wind-up toys in snow globes, seen from above (17.5 m away, 41 degrees down). The user approved the stuffed rag doll in
`build/look07/corpo.png` (look at it first) and wants everything in that style: things a child could have sewn, stuffed, carved or
built from household objects. Soft, touchable, friendly. The user rejected: drooping cheeks, shiny plastic bodies, loud noses and mouths, heavy models.

## Shape
- Start from what the game has today (`tools/looks/*.py`, `game/scripts/*_look.gd`, `*_dressing.gd`) and keep each thing recognisable: same idea, size, place, colours that players know. Better made, not replaced by something else.
- One strong silhouette per thing, big soft volumes, few details. Check it at game distance (`--shots game`); what cannot be seen there is not worth triangles.
- Cloth is stuffed and sags, seams sink in, hems are thick. Hard things are carved wood, clay, tin, buttons, cardboard.
- Original designs only: nothing copied from another work, no logos.

## Attractive
The user asked for "weapons, clothes, everything, with much better graphics, to make it more attractive". So every piece must be something a player wants to own:
- Weapons read at once from above: a bold outline, a clear colour, a funny household material (ruler, crayon, spoon, needle, clothes hanger), slightly too big for the toy.
- Clothes have layers, thick hems, fastenings and one lovely detail each.
- Rarity must show from game distance through shape and material, not only colour: common is plain and patched, rare has trim, epic a second material and a new outline, masterwork something special (brass, embroidery, a small glowing part). Keep the game's rarity order and names.
- Few, clean, saturated colours that go together; dark against light where parts meet. Never muddy.

## No collisions (the user asked for this explicitly: "fica muito feio")
Nothing may visibly cut into the character, its clothes, hair or another item, in any pose. Measure it, don't guess:
    tools/craft/craft fit NAMES --hide hair [--with hair_long_hat,cape_mage]
It poses the doll six ways and lists seams a player could see. Aim for "clean"; anything over about 100 mm of seam or 15 mm deep needs fixing or a reason in your report
(cloth lying on cloth and a strap pressed into a belly are fine; hair through a hat, a hat through a forehead, a pack through hair, hands through a float are not).
Hide what the game takes off when the piece is worn (scarf,tail for neck_*; the "_hat" hair under hats; tunic, belt, button, sleeves... for clothes) and add what is
often worn together with --with. Fix by shape first: more room, a curve that follows the body, a lower or narrower place; then by bone weights so it moves along.
Then look at a close picture too (--wide 1.5 --mid 1.8 for heads): the numbers cannot see ugliness.

## Weight (the game must stay as light as it is)
Hard limits, in triangles. `tools/craft/craft` prints FAIL above the number you gave the piece; do not raise a number above these.
| Piece | Most |
|---|---|
| hair style | 3500 (flat "_hat"/"_crown" versions 2200) |
| hat | 1600 |
| horns, neck, face things | 700 |
| back things, capes | 1500 |
| key | 650 |
| clothes: top + arms + legs of one set together | 7000 |
| armour piece | 2500 |
| weapon | 900 |
| charm, pickup, small prop | 350 |
| pet | 2500 |
| common enemy, all of it with weapon | 7000 |
| boss | 14000, and never more than today's |
| tree | 500 |
| rock, flower, mushroom, small scenery | 200 |
| landmark (mill, tower) | 3500 |
Prefer less. `mesh(..., h, keep)`: a coarser h first, then keep. At most 4 materials per piece. Stitches, weave and dimples are texture, not triangles:
a tint or a small PIL picture. Your own picture only where it is really needed, 512 x 512 at most.

## How
Read `tools/craft/piece.py` (the contract), `sets/sample.py`, then `plush.py` for how the doll was made. The sculpting kit is `tools/looks/shapes.py`.
Your pieces go in `tools/craft/sets/AREA.py` (more files `AREA_*.py` if long), and use the names the game already has.
    tools/craft/craft AREA [name prefixes]        sculpt and check
    tools/craft/craft photo NAMES --on doll --hide hair --shots three,back,game --out build/craft/_photos/AREA_x.png
Look at your pictures with Read, criticise them honestly, fix, repeat. Check worn pieces in run, chop, sit and cheer too, for tearing or poking through.
Judge several pieces per picture; pictures cost everybody's time. Finish with one contact sheet per kind: `build/craft/_photos/AREA_final_*.png`.

## Manners
- Work only in this folder: /home/enzor/Projects/pocket-realms/.work/look07. Touch only your own set files; the shared ones (kit, piece, make, photo, faces, plush, shapes) are read-only. If they lack something, work around it and say so in your report.
- No commits, no pushes, no branch changes, no downloads, no installs. Nothing goes to outside services.
- The PC belongs to the user, who may be playing. Sculpt and photograph only through `tools/craft/craft` (it queues, caps memory and stays silent). Never open a window, use the graphics card, play sound, or start `tools/peek` on this notebook unless the file `/home/enzor/Projects/pocket-realms/.work/GPU_OK` exists. `tools/craft/craft` now does the work on the user's other PC (enzolab) by itself. The engine agent may also use enzolab's graphics card, only through `tools/far tools/peek ...` (hidden screen, silent). Never stop a program you did not start.
- Don't start agents of your own.
- Report in at most 200 words: what is done, what is not, the triangle numbers, what you are unsure about, and the paths of your final sheets. Say plainly when something looks weak.
