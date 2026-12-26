# foes_forest: pieces, bones and pivots

All pieces lie already in place in the rest pose (metres, y up, z to the front, +x the toy's left). A pivot is a point in that same space:
draw the piece at `-pivot` under a node standing at `pivot` (minus the bone's rest place, for things on a bone).
Bones at rest: head (0, 1.241, 0), chest (0, 0.973, 0), handslot.r (-0.883, 1.049, 0), handslot.l (0.883, 1.049, 0), upperarm.l/r (±0.212, 1.107, 0).
Boss weapons (right hand) are already tilted and pushed outward in their points so they miss hat and head: do not turn the slot.
Weapons: the hand slot's own y (along the weapon) is world +z here, its z is world +y, its x is world -x.
Tilts named "baked in" are already in the points; keep the node's rotation at zero.

## Skeletons (enemies.json: minion, rogue, mage, warrior)
| Piece | On | Pivot | Moves |
|---|---|---|---|
| foe_KIND | many bones | - | with the animation |
| foe_KIND_weapon | handslot.r | (-0.883, 1.049, 0) | with the hand |
| foe_rogue_weapon_left, foe_warrior_shield | handslot.l | (0.883, 1.049, 0) | with the hand |
| foe_minion_key / rogue / mage / warrior | chest | (0, 0.88, 0) / (0, 0.90, 0) / (0, 0.90, 0) / (0, 0.86, 0) | turns around z |

## Piggy bank (no bones, FutureToy root)
| Piece | Pivot | Moves |
|---|---|---|
| foe_piggy | (0, 0, 0) | the root hops and rocks |
| foe_piggy_leg_1..4 | (-0.34, 0.36, -0.42), (-0.34, 0.36, 0.42), (0.34, 0.36, -0.42), (0.34, 0.36, 0.42) | rotation.x, same order as `_legs` |
| foe_piggy_tail | (0, 1.08, -0.72); today (0, 0.95, -0.80), raised to stay clear of the key | rotation.z |
| foe_piggy_key | chest, (0, 0.773, 0) | turns around z |

## Snapper Chest (no bones)
| Piece | Pivot | Moves |
|---|---|---|
| foe_mimic | (0, 0, 0) | root |
| foe_mimic_lid | (0, 0.62, -0.42) | rotation.x = -open; eyes and brows ride on it |
| foe_mimic_tongue | (0.08, 0.64, 0.30) | scale.z, rotation.y |
| foe_mimic_key | chest, (0, 0.523, 0) | turns around z |

## Snatchet (also snatchet_duel)
| Piece | On | Pivot | Moves |
|---|---|---|---|
| foe_snatchet | many bones | - | animation. No key, only the keyhole |
| foe_snatchet_coat | chest | (0, 0.673, -0.26) | rotation.x |
| foe_snatchet_tail | chest | (-0.26, 1.173, -0.30) | rotation as `_tail` |
| foe_snatchet_mask | head | (0, 1.241, 0) | whole mask, eyes included |
| foe_snatchet_blade_a / _b | handslot.r | (-0.883, 1.079, 0.52) / (-0.883, 1.019, 0.52) | the slot's rotation.z = +a / -a (world y here); modelled at a = 0, resting at 0.16 |

## Pop and Patch (helpers.json)
foe_pop, foe_patch: many bones. foe_pop_weapon, foe_patch_weapon: handslot.r. foe_pop_key, foe_patch_key: chest, (0, 0.92, 0), around z.
foe_helper_lid_l / _r: head, shut eyes for `sleep()`, shown only while it sleeps; pivot (±0.185, 1.627, 0.50); a cream lid with the curve of a sleeping eye, it lies over the painted eye.

## Bosses (ride on the skeleton's bones)
| Piece | Script's name | On | Pivot | Notes |
|---|---|---|---|---|
| boss_winder, boss_drummer, boss_pirate, boss_chef | body, limbs, head | many bones | - | |
| boss_winder_crown | crown | head | (0, 2.101, -0.02) | tilt baked in; flies off |
| boss_winder_gems | gems (on the crown) | head | as the crown | "glow"; drive with `glow_gems` |
| boss_winder_mallet | mallet | handslot.r | (-0.883, 1.049, 0) | flies off |
| boss_winder_key | key | chest | (0, 0.973, -1.20) | size 1.9 baked in; turns around z, flies off |
| boss_drummer_hat | crown | head | (0, 1.901, -0.02) | tilt baked in |
| boss_drummer_star | gem (on the hat) | head | as the hat | the red middle is "glow" |
| boss_drummer_mallet / _left | mallet, second stick | handslot.r / .l | hand slots | |
| boss_drummer_key | key | chest | (0, 0.973, -1.20) | |
| boss_pirate_hat | crown | head | (0, 1.981, -0.03) | tilt baked in; the duck sits on it and flies along |
| boss_pirate_badge | gem (on the hat) | head | as the hat | eyes are "glow" |
| boss_pirate_mallet | mallet (anchor) | handslot.r | hand slot | hidden while the anchor is thrown |
| boss_pirate_hook | hook | handslot.l | hand slot | |
| boss_pirate_key | key | chest | (0, 0.973, -1.20) | |
| boss_chef_hat | crown | head | (0, 1.981, -0.03) | tilt baked in |
| boss_chef_nose | gem | head | (0, 1.611, 0.49) | "glow" |
| boss_chef_mallet / _whisk | mallet (pan), whisk | handslot.r / .l | hand slots | |
| boss_chef_key | key | chest | (0, 0.923, -1.62) | |
