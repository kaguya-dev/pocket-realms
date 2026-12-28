# P12: four different missions per world (branch v0.8-variety)
- Data: block "rungs" in data/worlds/<id>.json, one recipe per boss. Only reader: scripts/rungs.gd (its header lists every key). A new world only needs the block; a mission without a rung (many tests) is as before.
- Read in level_plan.gd (cast, waves, guard, palettes, landmarks, treasure island, arena), mission_waves.gd (champions, cast), weather.gd (state "gale" = strength, sent to guests), rival.gd, surprises.gd, the *_twist.gd (one factor: how often), world.gd (light).
- Light = numbers on the lamps that are there, plus fog behind the islands for the sky. No new lamps, no shadows.
- Treasure island (the world's secret) only on rungs 3 and 4; before that a note in the mission says which boss's road has one, until the secret is found. The duel of the story comes on any rung.
- Super boss: a guard wave ("guard") on the last island, more champions, arena 6 % wider (not in Neon: a ring in its sky is drawn at 17.5 m).
- Haunted twist and weather can dim the same sun now: meta "dim" on the light, Weather.own_shine().
- Checks: level_check --only=rungs [--world=]; --only=play --rung=0..3. Pictures: dev/rungs_peek (sheet per world, build/vary08/). Give tests ports 20 apart.
- For P3/P24: rung 1 has one wave less per island (at least two) and only two kinds, so it is easier than the ladder was measured with; rung 4 is harder. Measure tools/sim/ladder again.
