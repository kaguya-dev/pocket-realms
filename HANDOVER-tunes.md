# Music handover (P18, 0.8.0), work copy tunes08, branch v0.8-tunes
- New, recorded CC0 instruments, written in tools/music: neon (files music_future*), table, library, circus, circus_boss (all with a layer), menu, shop, results (one recording each). Old synthesised versions are gone from make_audio.py.
- Render: `cd tools/music; python3 render.py check NAME` (notes), `render.py NAME` (files of the game + build/music-try/082), `measure.py game NAME` (numbers beside the Forest's).
- Wired: sound.gd (TRACKS, LAYERS), shop page of the lobby, results (from the moment the sheet comes in). Credits: about_popup, README, LICENSE-Versilian.txt.
- For the circus world file: "music": "circus", "boss_music": "circus_boss". Not in this branch: circus.json belongs to P15.
- Nobody has listened to these yet; the owner's word is needed.
- Still synthesised: table_boss, library_boss, orla. The map keeps the menu's tune.
- tines/chimes = the kalimba without fingernail click and without the keys that beat.
