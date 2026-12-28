# P13 Backgrounds (branch v0.8-backgrounds)
- `backdrop.gd` builds far / mid / near once on a worker thread, one mesh per depth (near: one per three islands, only one in the light version), one shader (`backdrop.gdshader`): no scripts per frame, no shadows, local decoration only (own dice).
- What stands where, per world: `backdrop_things.gd`. The first things of a list are the light version ("scenery" below a half: preset low, phones). `VEIL` there = how pale each depth is.
- far follows the camera at 95 %, mid comes back in a tile around it, near is fixed and stays 4.5 m and more from rims and bridges.
- Colours: every 0.25 s it looks at sky energy, fog, air and the two lights and takes them over if they changed, so Rungs.dress() and Weather need nothing. The sky's own two colours are `tones()` in each *_sky.gd.
- A new world: `tones()` in its sky, a VEIL row and a function in BackdropThings; without them it gets the forest's sewing table.
- frozen_sky lost its four big wheels: they are in the backdrop now and turn in the shader.
- Pictures: dev/back_peek (before | after; --low, --night, --intro). Cost: dev/cost_check --bare measures each place with and without.
