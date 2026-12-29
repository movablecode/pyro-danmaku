# pyro-danmaku

ACM-powered vertical danmaku shoot-'em-up game plugin for [Pyro](https://github.com/movablecode/pyro).

- **Requires:** Pyro `>= 0.9.7`, [pyro-acm](https://github.com/movablecode/pyro-acm) middleware `>= 0.1.0`
- **License:** Apache-2.0
- **Architecture:** Pure Lua game logic consuming `pyro-acm` (`world.pools`, `world.particles`, `world.camera`, `world.collide`, `world:fire`, `scenes`, `storage`) with zero reimplementation of pools or collision in game code.

## Install & Run in Pyro

1. Install both plugins into your Pyro plugins directory (as folders or `.pak`):
   - `pyro-acm` (`movablecode/pyro-acm`, plugin name `acm`)
   - `pyro-danmaku` (`movablecode/pyro-danmaku`, plugin name `danmaku`)
2. Or build a `.pak`:
   ```bash
   python3 tools/pack_pak.py
   # outputs dist/danmaku.pak
   ```
3. Launch Pyro (`>= 0.9.7`) and run command:
   - **`danmaku:play`** (*Danmaku: Play Vertical Shooter (ACM)*)

*(Note: At integration time, no local `pyro` binary was installed on this host, so runtime verification was completed headlessly against real `pyro-acm` v0.1.1 via LuaJIT.)*

## Regenerating Assets (CPU-only)

```bash
python3 tools/generate_audio.py    # creates assets/audio/src/*.wav + assets/audio/*.opus (ffmpeg libopus)
python3 tools/generate_sprites.py  # creates assets/sprites/*.png (Pillow)
python3 tools/pack_pak.py          # bundles runtime .opus/.png + Lua into dist/danmaku.pak
```

## Controls

| Key | Action |
| --- | --- |
| `Arrow` / `WASD` | Move |
| `Shift` | Focus mode (slower speed + visible core hitbox) |
| `Z` / `Space` | Shoot (auto-fire enabled by default in stage) |
| `X` | Bomb (clears enemy bullets + brief invulnerability + camera shake) |
| `P` / `Esc` | Pause / Resume |
| `Enter` / `Z` | Confirm (Title / Game Over) |
| `R` | Quick restart (Pause / Game Over) |

## Headless Integration Tests & Stress Benchmark

Runs directly against the **real** `pyro-acm` repo (no mocks):

```bash
PYRO_ACM_DIR=/home/bc/.openclaw/workspace/pyro-acm luajit tests/test_danmaku_headless.lua
```

Latest result (`pyro-acm` v0.1.1):
- `3/3 PASS` (`title -> stage -> pause -> resume -> boss -> gameover -> save`, audio cooldown, 1,200-bullet stress)
- **1,200 concurrent enemy bullets × 60 frames:** **`0.180 ms/frame`** (est. **5,552 FPS**, `collide mode=grid`)
