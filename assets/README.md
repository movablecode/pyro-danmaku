# Assets (Placeholder Stage)

v0.1.0 renders ships, enemies, bullets, and explosions procedurally via `game/sprites.lua` so the plugin runs cleanly with zero binary bloat.

To upgrade with custom assets (also bundled automatically by `tools/pack_pak.py`):

- **Sprites (PNG or WebP):**
  - `assets/player.png` (or `.webp`) — 32×32 player ship sprite sheet
  - `assets/enemy_drone.png`, `assets/enemy_turret.png`, `assets/boss_core.png`
  - `assets/bullets.png` — orb/needle sheet
- **Audio (Opus, played via `pyro.music` / `pyro.sound`):**
  - `assets/music/stage1.opus` — Stage 1 BGM (seamless loop)
  - `assets/music/boss.opus` — Boss BGM (crossfade)
  - `assets/sfx/shot.opus`, `hit.opus`, `explode.opus`, `bomb.opus`, `player_hit.opus`

`game/audio.lua` fails open silently if audio files or audio hardware are absent.
