-- pyro-danmaku core configuration
return {
  title = "PYRO DANMAKU",
  w = 640,
  h = 480,
  scale = 2,
  fps = 60,
  fixed_dt = 1 / 60,
  max_dt = 0.05,
  backend = "gpu", -- auto-falls back to "cpu" on Pyro >= 0.9.7 / 0.9.8

  -- ACM pre-allocated pools (supports 1,000+ concurrent enemy bullets)
  pools = {
    pbullet = 256,
    ebullet = 1280,
    enemy = 128,
    pickup = 64,
    particle = 600,
  },

  -- Gameplay bounds inside 640x480 canvas (right panel reserved for HUD)
  field = {
    x = 20,
    y = 16,
    w = 420,
    h = 448,
  },

  player = {
    speed = 240,
    focus_speed = 110,
    hit_r = 3,
    graze_r = 16,
    fire_rate = 0.075,
    lives = 3,
    bombs = 3,
    invuln_sec = 2.0,
    bomb_invuln_sec = 1.6,
  },

  audio = {
    sfx_cooldown_sec = 0.04,
    bgm_volume = 0.65,
    sfx_volume = 0.80,
  },

  save_path = "save.json",
  max_high_scores = 10,
}
