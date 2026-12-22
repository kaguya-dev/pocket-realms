# Shared contract (temporary file, removed after merge)
Game: "Pocket Realms", a wind-up-toy action RPG (Godot 4.8, GDScript, typed where easy). 1-4 friends on LAN; host decides everything.
Read first: scripts/world.gd, net.gd, player.gd, profile.gd, game_data.gd, stats.gd, enemy.gd, mission.gd, fx.gd, toy.gd, ui_kit.gd, realm.gd. Look at screenshots/*.png for the look.
Flow: menu -> lobby (party stays connected) -> mission (world.tscn) -> results overlay -> host returns everybody to lobby.
Rules
- Work ONLY in your worktree and ONLY in the files you own (your brief). If you need a change elsewhere, say exactly what in your final report; do not edit it.
- Everything random that all PCs must agree on comes from the seed; otherwise the host decides and tells others through Net.world_event.rpc(kind, data) or mission state. Prefix events: level "mission_*", enemies "foe_*".
- Clients have no authority: code named host_* / guarded by Net.is_host() only.
- Look: chunky, playful toy diorama. Use Toy.solid/Toy.paint/Fx/UiKit; ink outline Color("3b2140"); no default grey Godot UI, no neon, no generic flat cards. Game text is plain friendly English.
- Free art: .tools/art (KayKit CC0). Copy the .gltf+.bin(+texture) you need into game/assets/<folder>; run `tools/run --headless --import` afterwards. No downloads.
- Code style: short comments that explain why, small functions, no dead code.
Testing (this PC has a 6 GB limit; ALWAYS launch the game via tools/run or tools/peek, one process at a time, wrap in `timeout -k 2 25`)
- Headless smoke test: `timeout -k 2 25 tools/run --headless res://dev/solo.tscn -- --autopilot=none --port=<YOUR PORT>`; it hosts, plays and returns to the lobby. Any SCRIPT ERROR is yours to explain.
- Screenshots: make your own dev scene game/dev/<yourname>_peek.tscn (its node needs `script = ExtResource("1")`) that sets things up, waits, does `await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/abs/path")`, then get_tree().quit(). Run `tools/peek res://dev/<x>.tscn -- --autopilot=none --port=<YOUR PORT>`, then Read the PNG and be a harsh art critic; iterate. First line in dev scene _ready: `await get_tree().process_frame; get_tree().current_scene = null` if scenes will change. --autopilot=none uses a throwaway profile, never the real save.
- Pass --autopilot=none always. Autopilot quits after 55 s.
Finish: remove temp PNGs, delete your peek scene unless generally useful, commit on your branch (end message with "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"), do not push. Report under 250 words: what exists, API others need, needed changes elsewhere, what you did NOT verify.
