-- pyro-danmaku application bootstrap & real `movablecode/pyro-acm` v0.1.1 wiring.
-- Consumes ACM's `world`, `scenes`, and `storage` directly with zero pool reimplementation.
local config = require("game.config")
local audio_mod = require("game.audio")
local save_mod = require("game.save")
local sprites = require("game.sprites")
local title_scene = require("game.scenes.title")
local stage_scene = require("game.scenes.stage")
local pause_scene = require("game.scenes.pause")
local gameover_scene = require("game.scenes.gameover")

local M = {}

local function normalize_key(k)
  if not k then return "" end
  k = tostring(k):lower()
  if k == "return" then return "enter" end
  if k == " " then return "space" end
  if k == "arrowleft" then return "left" end
  if k == "arrowright" then return "right" end
  if k == "arrowup" then return "up" end
  if k == "arrowdown" then return "down" end
  if k == "lshift" or k == "rshift" or k == "shiftleft" or k == "shiftright" then return "shift" end
  if k == "a" then return "left" end
  if k == "d" then return "right" end
  if k == "w" then return "up" end
  if k == "s" then return "down" end
  return k
end

function M.create(acm, opts)
  opts = opts or {}
  local cfg = {}
  for k, v in pairs(config) do cfg[k] = v end
  if opts.backend then cfg.backend = opts.backend end
  if opts.save_path then cfg.save_path = opts.save_path end
  if opts.base_dir then sprites.set_base_dir(opts.base_dir) else sprites.reset_cache() end

  local game = acm.new({
    title = cfg.title,
    w = cfg.w,
    h = cfg.h,
    scale = cfg.scale,
    fps = cfg.fps,
    fixed_dt = cfg.fixed_dt,
    max_dt = cfg.max_dt,
    backend = cfg.backend,
    pools = cfg.pools,
    save = { path = cfg.save_path, max_scores = cfg.max_high_scores },
  })

  local held_keys = {}
  local input = {
    held = function(k) return held_keys[k] == true end,
    focus = function() return held_keys["shift"] == true end,
    set_key = function(k, down) held_keys[normalize_key(k)] = (down == true) end,
  }

  local audio = audio_mod.new(cfg.audio)
  local save = save_mod.new(game.storage, cfg.save_path, cfg.max_high_scores)
  save:load()

  local ctx = {
    cfg = cfg,
    game = game,
    world = game.world,
    scenes = game.scenes,
    input = input,
    audio = audio,
    save = save,
  }

  function ctx.switch(name, params)
    return ctx.scenes.go(name, params)
  end

  function ctx.push(name, params)
    return ctx.scenes.push(name, params)
  end

  function ctx.pop()
    return ctx.scenes.pop()
  end

  function ctx.current_scene()
    return ctx.scenes.current()
  end

  function ctx.scene_name()
    return ctx.scenes.current_name()
  end

  ctx.scenes.register("title", title_scene.new(ctx))
  ctx.scenes.register("stage", stage_scene.new(ctx))
  ctx.scenes.register("pause", pause_scene.new(ctx))
  ctx.scenes.register("gameover", gameover_scene.new(ctx))

  function ctx.step(raw_dt)
    audio:step(raw_dt or 0)
    return ctx.scenes.frame(raw_dt)
  end

  function ctx.draw(pg)
    return ctx.scenes.draw(pg)
  end

  -- Accepts BOTH Pyro's `(key, mods, pressed)` AND table `{ key = ..., pressed = ... }`.
  function ctx.on_key(a, b, c)
    local raw_key, pressed
    if type(a) == "table" then
      raw_key = a.key
      pressed = a.pressed == true
    else
      raw_key = a
      pressed = (c == true) or (b == true and c == nil)
    end
    local key = normalize_key(raw_key)
    held_keys[key] = pressed
    return ctx.scenes.on_key({ key = key, pressed = pressed })
  end

  ctx.switch("title")
  return ctx
end

function M.start(acm, opts)
  local ctx = M.create(acm, opts)
  local last_err = nil
  if pyro and pyro.game then
    pyro.game.start({
      w = ctx.cfg.w,
      h = ctx.cfg.h,
      scale = ctx.cfg.scale,
      fps = ctx.cfg.fps,
      title = ctx.cfg.title,
      backend = ctx.cfg.backend,
      on_close = function()
        ctx.save:flush()
        ctx.audio:stop_bgm(0.2)
      end,
      on_frame = function(dt)
        local ok, err = pcall(function()
          ctx.step(dt)
          ctx.draw(pyro.game)
          if pyro.game.present then pyro.game.present() end
        end)
        if not ok and err ~= last_err then
          last_err = err
          local msg = "[pyro-danmaku] frame error: " .. tostring(err)
          if pyro.log then pcall(pyro.log, "error", msg) else io.stderr:write(msg .. "\n") end
        end
      end,
      on_key = function(key, mods, pressed)
        ctx.on_key(key, mods, pressed)
      end,
    })
  elseif ctx.game.run then
    ctx.game.run()
  end
  return ctx
end

return M
