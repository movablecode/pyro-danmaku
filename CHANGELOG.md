# Changelog

## [0.1.5] - 2026-12-30

### Fixed
- `game/sprites.lua`: convert `0xAARRGGBB`/`0xRRGGBB` integer colors to `"#rrggbb"`/`"#rrggbbaa"` strings expected by `pyro.game` (`game_color_arg`), prefer `fill_rect` over outline `rect`, fix `load_sprite(full_path)` (1 arg returning handle) and `sprite(handle, x, y)` (integer handle), and add `set_base_dir()` / `reset_cache()`.
- `game/app.lua`: handle both `pyro.game`'s 3-arg `on_key(key, mods, pressed)` and legacy table form, normalize arrow/space/shift keys, call `pyro.game.present()` on each frame, wrap `on_frame` in `pcall` with deduplicated error logging.
- `init.lua`: pass `opts.base_dir = SELF_DIR` so sprites resolve reliably when launched from any cwd.

## [0.1.4] - 2026-12-30

### Fixed
- `init.lua`: prepend plugin directory (`SELF_DIR`) and sibling `acm/` directory to `package.path` (with `dofile` fallback) so `require("acm")` -> `require("modules.entity")` and `require("game.app")` resolve cleanly inside Pyro's plugin loader (verified with real `pyro v0.9.9 --shot`).

## [0.1.3] - 2026-12-29

### Fixed
- `init.lua`: register `danmaku:play` via `pyro.command("danmaku:play", fn, desc)` instead of non-existent `pyro.register_command`.
- Added headless test verifying `init.lua` registers `danmaku:play` via `pyro.command`.

## [0.1.2] - 2026-12-29

### Added
- Synthesized Opus SFX/BGM (`assets/audio/*.opus`, 48 kHz mono WAV sources in `assets/audio/src/`): `shot`, `hit`, `explosion`, `pickup`, `bomb`, `player_hit`, `boss`, and seamless loop `bgm_stage1` (140 BPM). Reproducible via `tools/generate_audio.py` (pure Python + `ffmpeg libopus`).
- Pixel-art RGBA PNG sprites (`assets/sprites/*.png`): `player` (32×32), `enemy_drone` (24×24), `enemy_turret` (32×32), `boss_core` (64×64), `bullet_player` (12×12), `bullet_enemy` (12×12), and 4-frame `explosion` sheet (128×32). Reproducible via `tools/generate_sprites.py` (pure Pillow).

### Changed
- `game/sprites.lua` now loads real PNG sprites via `pyro.game.load_sprite` with procedural fallback for headless tests.
- `game/audio.lua` and `game/data/stage1.lua` point to `assets/audio/*.opus`; fixed SFX key `explode` → `explosion`.
- `tools/pack_pak.py` skips raw `.wav` sources so `dist/danmaku.pak` ships compact `.opus` + `.png` assets.

## [0.1.1] - 2026-12-29

### Changed
- Aligned `game/` API calls directly to real `movablecode/pyro-acm` v0.1.1 (`world.pools`, `world.particles`, `world.camera.shake`, `world:fire` `angle_deg`/`phase_step_deg`, `scenes` stack, `storage` persistence).
- Updated `tests/test_danmaku_headless.lua` to load and execute directly against the real `pyro-acm` repo (no mock ACM). Verified 1,200 bullets × 60 frames at `0.180 ms/frame` (`collide mode=grid`).
- Updated `README.md` with install/run instructions for `pyro-acm` + `pyro-danmaku`.

## [0.1.0] - 2026-12-29

### Added
- Initial playable vertical danmaku shoot-'em-up prototype built on ACM middleware (`>=0.1.0`) and `pyro.game` (`min_pyro 0.9.7`).
- Scene flow: `title` -> `stage` (wave timeline) -> `boss` -> `gameover` + `pause` overlay.
- Player movement (with focus slow-mode), auto/manual shooting, bombs (bullet clear + invuln), hit flash, particles, HUD (score/lives/bombs/boss HP/FPS/frame-time).
- Highscore persistence via `acm.save` / `pyro.fs` (`save.json`).
- Opus BGM/SFX wrapper (`pyro.music` / `pyro.sound`) with fail-open behavior and 40ms SFX cooldown.
- `.pak` packager (`tools/pack_pak.py`) and headless LuaJIT test suite (`tests/test_danmaku_headless.lua`) including a 1,200-bullet stress benchmark.
