-- Fail-open Opus audio wrapper (pyro.music / pyro.sound) with per-SFX cooldown.
-- Prevents channel saturation when many hits/explosions occur on the same frame.

local M = {}

function M.new(cfg)
  local a = {
    cooldown = (cfg and cfg.sfx_cooldown_sec) or 0.04,
    bgm_vol = (cfg and cfg.bgm_volume) or 0.65,
    sfx_vol = (cfg and cfg.sfx_volume) or 0.80,
    last_played = {},
    clock = 0,
    current_bgm = nil,
    play_count = 0,
    skipped_count = 0,
  }

  function a:step(dt)
    self.clock = self.clock + (dt or 0)
  end

  function a:play_bgm(path, fade_sec)
    if self.current_bgm == path then
      return false
    end
    self.current_bgm = path
    if pyro and pyro.music and pyro.music.play then
      local ok = pcall(pyro.music.play, path, { loop = true, fade = fade_sec or 0.5, volume = self.bgm_vol })
      return ok
    end
    if pyro and pyro.sound and pyro.sound.music then
      local ok = pcall(pyro.sound.music, path, { loop = true, fade = fade_sec or 0.5, volume = self.bgm_vol })
      return ok
    end
    return false
  end

  function a:stop_bgm(fade_sec)
    self.current_bgm = nil
    if pyro and pyro.music and pyro.music.stop then
      pcall(pyro.music.stop, fade_sec or 0.3)
    end
  end

  function a:sfx(name, path)
    local prev = self.last_played[name]
    if prev and (self.clock - prev) < self.cooldown then
      self.skipped_count = self.skipped_count + 1
      return false
    end
    self.last_played[name] = self.clock
    self.play_count = self.play_count + 1
    local sfx_path = path or ("assets/audio/" .. name .. ".opus")
    if pyro and pyro.sound and pyro.sound.play then
      pcall(pyro.sound.play, sfx_path, { volume = self.sfx_vol })
    end
    return true
  end

  return a
end

return M
