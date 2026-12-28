# BGM Drop-In Folder (`res://audio/bgm/`)

Drop up to 3 looping `.ogg` (Ogg Vorbis) files here and re-export WebGL2 — `BgmManager` (`res://audio/bgm_manager.gd`) detects and plays them automatically on the dedicated **`BGM`** AudioBus with smooth `0.65s` crossfades:

1. `bgm_camp_map.ogg` — `HomeCamp`, `WorldMap`, `GachaShowcase`, `SkinCollection`
2. `bgm_battle.ogg` — `ShowcaseStage` Maps 1–3 (`Oakhaven Village`, `Sporecap Grove`, `Ashen Ruins`)
3. `bgm_boss.ogg` — `ShowcaseStage` Map 4 (`Verdant Sanctum · Boss`)

Missing `.ogg` files are skipped silently with zero console errors.
