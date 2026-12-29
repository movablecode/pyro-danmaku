# pyro-danmaku

ACM-powered vertical danmaku shoot-'em-up game plugin for [Pyro](https://github.com/movablecode/pyro).

- **Requires:** Pyro `>= 0.9.7`, [ACM](https://github.com/movablecode/pyro-acm) middleware `>= 0.1.0`
- **License:** Apache-2.0
- **Architecture:** Pure Lua game logic consuming ACM's entity pool, animation FSM, collision grid, bullet/particle emitters, scene stack, and save APIs (zero reimplementation of core pools in game code).

## Controls

| Key | Action |
| --- | --- |
| `Arrow` / `WASD` | Move |
| `Shift` | Focus mode (slower speed + visible core hitbox) |
| `Z` / `Space` | Shoot (auto-fire enabled by default in stage) |
| `X` | Bomb (clears enemy bullets + brief invulnerability) |
| `P` / `Esc` | Pause / Resume |
| `Enter` / `Z` | Confirm (Title / Game Over) |
| `R` | Quick restart (Pause / Game Over) |

## Structure

```text
pyro-plugin.moon         # Plugin manifest (danmaku, min_pyro 0.9.7, dep acm >=0.1.0)
init.lua                 # Pyro entry point (registers `danmaku:play`)
game/
  config.lua             # Canvas, pool limits (ebullet 1200+), gameplay tuning
  data/patterns.lua      # Bullet patterns & particle emitter presets
  data/stage1.lua        # Wave timeline & boss phases
  sprites.lua            # Procedural placeholder draw helpers (swap with PNG/WebP later)
  audio.lua              # Fail-open pyro.sound / pyro.music Opus wrapper (40ms SFX cooldown)
  save.lua               # Highscore persistence (acm.save / pyro.fs)
  scenes/                # title, stage, pause, gameover
  app.lua                # ACM bootstrap & scene wiring
assets/                  # Optional PNG/WebP sprites & Opus audio (see assets/README.md)
tools/pack_pak.py        # Builds dist/danmaku.pak (ZIP archive)
tests/test_danmaku_headless.lua  # Headless LuaJIT tests + 1,200-bullet stress test
```

## Headless Tests & Stress Benchmark

```bash
luajit tests/test_danmaku_headless.lua
```

Runs full scene flow verification (`title -> stage -> waves -> boss -> gameover -> highscore save`), pause/resume, bomb bullet-clear, SFX cooldown, and a **1,200 concurrent enemy bullet** frame-time benchmark.

## Packaging (`.pak`)

```bash
python3 tools/pack_pak.py
# outputs dist/danmaku.pak
```
