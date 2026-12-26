# From a sculpted piece to the game: what `tools/craft/pack.py` does with your work

You need nothing of this for a first version: a piece with the right **name** and materials works by itself.
Read on for colours players can choose, loose cloth, and where things must sit.

## Names
Use the names the game has (`hat_top_hat`, `top_mage`, `arm_left_mage`, `leg_right_mage`, `armor_felt_vest`, `armor_felt_vest_2`, `weapon_sword_1handed_3`, `key_heart` ...).
All of them, with today's size, place, colour shares and sway: `build/pack/names.txt`. A piece with a known name replaces today's; any other name
(scenery, enemies, props) goes into a second file for the game's builders. Names that start with `show_`, `sample_`, `zz_`, `try_` or `doll_` are only for your photographs and never packed. `arm_*` includes the bare hand, `leg_*` includes the boot, `top_*` the shorts under it.
Ranks (`_1`, `_2`, `_3`) are **added** to the plain piece, all of them up to the rarity, so they must not repeat it.

## Colours players choose (dyes)
Each `m.add(...)` is one part, and each part takes one dye or none. Without a word from you:

| Part | Dye |
|---|---|
| material `skin` | skin colour. Use it for every bare hand and face |
| material `hair` in `hair_*`, `beard_*` | hair colour |
| in `hair_*`: any other material in the colour that covers most; ties and ribbons in other colours | hair colour; `extra` |
| the colour that covers most of a `hat_ cape_ neck_ back_ face_ horns_ top_ arm_` piece, and parts of nearly the same colour | that piece's own dye: `hat cape neck back worn extra top top` |
| `leg_*`: material `leather`, or everything when nothing is; the cloth above | `boots`; `legs` |
| `armor_*`, `weapon_*`: the colour that covers most (in a `_1 _2 _3` piece: only parts of that same colour) | `gear`, which changes with the item and its rarity |
| `armor_*`, `weapon_*`, `charm_1..3`, `charm_hook`: other `brass` and `tin` | `trim`: cord, tin, gold, amber gold by rarity |
| all of `key_*` | `trim` (the key colour) |
| `scene_*tree* *bush* *flower* *tuft*`: nearly white `felt` and `plush` | `extra`: the world colours it (any dye does that on a thing; the rest keeps your colour) |
| `glow`, and everything else | none, it keeps your colour |

If that is wrong for a piece, write a plain table (only constants, it is read, not run) anywhere in your own set file:

    DYES = {"hat_top_hat": {0: "hat", "D9483F": "fixed"},      # 0 = the first m.add; or the colour; or a material name
            "top_mage": {"felt": "top", "plastic": "fixed"},
            "armor_acorn_": {"leather": "legs"}}               # a name ending in _ is for all that start so; the longest name wins

Dyes: `fixed skin hair top legs boots hat cape extra trim gear worn neck back`. A dyed part keeps its light and dark (your `tint`), only its hue is replaced,
so draw patterns in lighter and darker, or make them parts of their own.

`pack.py` prints how much of a piece each dye reaches. The game checks the least share: hair 90 %, cape 55 %, top 40 %, boots 40 %, neck 40 %, hat 35 %, back 35 %, horns 35 %, face things 30 %, legs 20 %, key 60 %.

A dye that today's piece hardly has is not given to yours either (the leek stays green), unless `DYES` says so.

## Loose cloth (sway)
Copied from the nearest spot of today's piece with the same name. To say it yourself: height where it is sewn on, height of the free end, and how free that end is (1 = a cape):

    SWAY = {"cape_mage": (1.15, 0.10, 1.0), "neck_scarf": {1: (1.08, 0.70, 0.4)}}          # whole piece, or by part as above

## Where things sit
- Worn things: the rest pose, as in `piece.py`. Today's head is close to the doll's, but **the doll's eyes are lower: x ±0.19, y 1.545** (today's: ±0.185, 1.625), about 0.06 x 0.08 in radius, as drawn in `eyes.py`. Glasses belong there. The mouth is at y 1.37, brows at 1.70 to 1.72. Seen from the game's camera the eyes slide up by about 0.035 and the mouth by 0.06, so keep fringes above y 1.78 and beards below 1.44 in front (|x| < 0.3).
- The game shows the doll in the proportions you sculpt it in; only the player's own choice of body size changes them, bone by bone.
- `weapon_*`: either around the hand itself as today (the grip at 0,0,0, the blade up along +y, its flat side facing z) or in the hand of the doll (bone `handslot.r`, for bows `handslot.l`). Both work; pack.py sees which it is by where it lies and prints it.
- `key_*`: around 0,0,0 as today, or on the doll's back (bone `chest`). `charm_*`: around 0,0,0, hanging down, as today. `spin_cap`: around 0,0,0, turns around y.
- Bones: at most 4 per point.

## Materials
Only the ones in `piece.py`. The weave, threads, grain and dents come from the game's shared textures, laid on by position, so no uv is needed. They are fine: from the game camera only
shape, colour and `tint` can be seen. Corners are darkened by pack.py (soft shadows where a piece is near itself or the body), so don't paint shadows.
**The game draws a thin, even, dark brown-violet ink line** around toys, weapons, keys, enemies (`foe_ boss_`), pets, rides and `prop_*`; not around scenery. It is full on the outside and shows inside only where
one thing hangs well before another, so parts that lie on each other must still differ in brightness. Never model or paint an outline. Parts smaller than about 5 cm get a thin line; many tiny loose parts next to each other turn into ink, so join them.
Cloth, wood and leather patterns are only a whisper (about half of the first version), skin has none and hair hardly any; the light is soft, so big smooth shapes look best and small dents look dirty.

## Own pictures
`image=` works, but all of them are always in memory: 512 x 512 at most, and only where `tint` cannot do it. The colour that covers most of the picture is taken as the cloth and can be dyed; everything that differs from it stays as drawn.
The faces of toys are painted by the game, so never paint eyes on a toy's head (enemies: ask in your report, or sculpt the eyes).

## What the game does with it to stay light (nothing for you to do)
- Handmade things are drawn from the front only. `CraftBacks` looks, while packing, for the triangles whose back can be seen from outside (a cape, a leaf, the inside of
  a sleeve) and gives only those a second side. So a piece may be open; a closed one is cheaper. A hole in a piece in the game = a side that was missed: raise DIRECTIONS there.
- Points and triangles are sorted for the graphics card, and every piece is pressed for itself (`LookParts.press`); read one with `piece(name)`, never through `models`.
- The order of drawing is set by `Toy.FIRST`: players, enemies, props, scenery, ground. A new material for something big and near needs a `render_priority`, too.

## Look at it yourself
`tools/craft/pack.py --check NAMES` only prints what would happen to your pieces (dyes, sway, place) and changes nothing.
