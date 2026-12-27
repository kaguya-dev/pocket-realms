# P2: life bar, globe, friends and enemies (branch v0.8-bar)
- scripts/life_bar.gd (LifeBar, replaces HeartRow): one enamel bar in the owner's colour, a seam every 50 health, pale
  trail, glass strip = own shield (bursts, dashed while it waits, white rim while it fills), green sleeve = tricks'
  shields. Under 30 % health: red and cream stripes, beating. Big (own corner) and small (party list, 104 x 11).
- scripts/hud_globe.gd (HudGlobe, extends Portrait): globe, stand with the level, key = roll's recharge or the rescue.
  Faces: hurt, worried, joy (ultimate ready), yawn (after Overwind), asleep (down). A new face = one more photo.
- scripts/friend_sign.gd (FriendSign): on friends, bots and the found helper. Recolours the ink line the toy already has,
  and hangs a HeadBar over the head, in a fight or when hurt. Off in films and photos. Not on your own toy.
- scripts/head_bar.gd + shaders/health_bar.gdshader: all bars over heads, one mesh and one material, instance uniforms.
  The setting "patterns": foes striped, friends beaded.
- The helper's own shield is not in its bar: guests don't get that value.
- Look at everything: dev/bar_peek.tscn (states, sizes, --locale, --patterns). Rules: dev/hud_check.gd.
- P14 (ultimate reminder): the golden rays behind the globe are there already.
