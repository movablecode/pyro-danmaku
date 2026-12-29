-- Stage 1 wave timeline & boss definition (pure data)
return {
  id = "stage1",
  name = "CRIMSON ORBIT",
  bgm = "assets/audio/bgm_stage1.opus",
  boss_bgm = "assets/audio/boss.opus",
  scroll_speed = 48,

  enemies = {
    drone = {
      hp = 4,
      r = 11,
      score = 150,
      vy = 72,
      fire_rate = 1.15,
      pattern = "drone_aim",
      color = 0xFF4ECDC4,
    },
    turret = {
      hp = 12,
      r = 15,
      score = 450,
      vy = 38,
      fire_rate = 1.50,
      pattern = "turret_fan",
      color = 0xFFFFBE0B,
    },
    boss_core = {
      hp = 420,
      r = 28,
      score = 12000,
      vy = 45,
      target_y = 96,
      color = 0xFFFF006E,
      phases = {
        { hp_pct = 1.00, pattern = "boss_ring",   fire_rate = 0.72 },
        { hp_pct = 0.66, pattern = "boss_spiral", fire_rate = 0.14 },
        { hp_pct = 0.33, pattern = "boss_wave",   fire_rate = 0.36 },
      },
    },
  },

  timeline = {
    { t = 0.8,  cmd = "spawn", enemy = "drone",  x = 90,  y = -20, count = 4, every = 0.55, dx = 28 },
    { t = 4.2,  cmd = "spawn", enemy = "drone",  x = 370, y = -20, count = 4, every = 0.55, dx = -28 },
    { t = 8.0,  cmd = "spawn", enemy = "turret", x = 140, y = -24, count = 2, every = 0.90, dx = 160 },
    { t = 12.0, cmd = "spawn", enemy = "drone",  x = 80,  y = -20, count = 6, every = 0.40, dx = 52 },
    { t = 17.0, cmd = "boss",  enemy = "boss_core", x = 230, y = -48, fade = 0.8 },
  },
}
