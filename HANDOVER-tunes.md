# Music handover (P18, 0.8.0), work copy tunes08, branch v0.8-tunes
- New, recorded CC0 instruments, written in tools/music: neon (files music_future*), table, library, circus, circus_boss, table_boss, library_boss (all with a layer), menu, shop, results, orla (one recording each). make_audio.py makes effects only now.
- Render: `cd tools/music; python3 render.py check NAME` (notes), `render.py NAME` (files of the game + build/music-try/083), `measure.py game NAME` (numbers beside the Forest's).
- Wired: sound.gd (TRACKS, LAYERS), shop page of the lobby, results (from the moment the sheet comes in). Credits: about_popup, README, LICENSE-Versilian.txt.
- 081 and 082 heard and approved by the owner; 083 (table_boss, library_boss, orla) not heard yet.
- Orla sings once, 34.29 s at 84 beats a minute: EggProp.SONG and EggModels.BEAT count on it (music_check looks). Only Frozen's fights follow the music's beat. The map keeps the menu's tune.
- tines/chimes = the kalimba without fingernail click and without the keys that beat.
