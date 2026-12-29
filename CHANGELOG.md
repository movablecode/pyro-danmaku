# Changelog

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
