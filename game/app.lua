-- pyro-danmaku application bootstrap & ACM wiring.
-- Consumes ACM middleware APIs without reimplementing entity/bullet/particle/collision pools.
local config = require("game.config")
local audio_mod = require("game.audio")
local save_mod = require("game.save")
local title_scene = require("game.scenes.title")
local stage_scene = require("game.scenes.stage")
local pause_scene = require("game.scenes.pause")
local gameover_scene = require("game.scenes.gameover")

local M = {}

local function normalize_key(k)
  if not k then return "" end
  k = tostring(k):lower()
  if k == "return" then return "enter" end
  if k == "lshift" or k == "rshift" then return "shift" end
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

  local game = acm.new({
    title = cfg.title,
    w = cfg.w,
    h = cfg.h,
    scale = cfg.scale,
    fps = cfg.fps,
    backend = cfg.backend,
    pools = cfg.pools,
  })

  local held_keys = {}
  local input = {
    held = function(k) return held_keys[k] == true end,
    focus = function() return held_keys["shift"] == true end,
    set_key = function(k, down) held_keys[normalize_key(k)] = (down == true) end,
  }

  local audio = audio_mod.new(cfg.audio)
  local save = save_mod.new(game.save or acm.save, cfg.save_path, cfg.max_high_scores)
  save:load()

  local stack = {}
  local registry = {}

  local ctx = {
    cfg = cfg,
    game = game,
    world = game.world,
    input = input,
    audio = audio,
    save = save,
  }

  function ctx.switch(name, params)
    local top = stack[#stack]
    if top and top.exit then top:exit() end
    stack = {}
    local scene = assert(registry[name], "unknown scene: " .. tostring(name))
    stack[1] = scene
    if scene.enter then scene:enter(params) end
    return scene
  end

  function ctx.push(name, params)
    local prev = stack[#stack]
    if prev and prev.pause then prev:pause() end
    local scene = assert(registry[name], "unknown scene: " .. tostring(name))
    stack[#stack + 1] = scene
    if scene.enter then scene:enter(params) end
    return scene
  end

  function ctx.pop()
    local top = stack[#stack]
    if top and top.exit then top:exit() end
    stack[#stack] = nil
    local cur = stack[#stack]
    if cur and cur.resume then cur:resume() end
    return cur
  end

  function ctx.current_scene()
    return stack[#stack]
  end

  function ctx.scene_name()
    local cur = stack[#stack]
    for k, v in pairs(registry) do
      if v == cur then return k end
    end
    return nil
  end

  registry.title = title_scene.new(ctx)
  registry.stage = stage_scene.new(ctx)
  registry.pause = pause_scene.new(ctx)
  registry.gameover = gameover_scene.new(ctx)

  local acc = 0
  function ctx.step(raw_dt)
    local dt = math.min(math.max(raw_dt or 0, 0), cfg.max_dt)
    acc = acc + dt
    local steps = 0
    while acc >= cfg.fixed_dt and steps < 4 do
      audio:step(cfg.fixed_dt)
      local top = stack[#stack]
      if top and top.update then
        top:update(cfg.fixed_dt)
      end
      acc = acc - cfg.fixed_dt
      steps = steps + 1
    end
  end

  function ctx.draw(pg)
    for _, sc in ipairs(stack) do
      if sc.draw then sc:draw(pg) end
    end
  end

  function ctx.on_key(ev)
    local key = normalize_key(ev and ev.key)
    local pressed = ev and ev.pressed == true
    held_keys[key] = pressed
    local top = stack[#stack]
    if top and top.on_key then
      top:on_key({ key = key, pressed = pressed })
    end
  end

  ctx.switch("title")
  return ctx
end

function M.start(acm, opts)
  local ctx = M.create(acm, opts)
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
    })
    pyro.game.on_frame(function(dt)
      ctx.step(dt)
      ctx.draw(pyro.game)
    end)
    pyro.game.on_key(function(ev)
      ctx.on_key(ev)
    end)
  elseif ctx.game.run then
    ctx.game.run()
  end
  return ctx
end

return M
