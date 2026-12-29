-- Headless test suite + 1,200-bullet stress benchmark for pyro-danmaku.
-- Supplies a test-only mock ACM implementing the REPORT.md draft contract so game
-- logic, scene flow, save/load, and bullet throughput can run without a GPU/window.

package.path = "./?.lua;" .. package.path

local function assert_eq(a, b, msg)
  if a ~= b then
    error((msg or "assert_eq failed") .. ": got " .. tostring(a) .. ", expected " .. tostring(b), 2)
  end
end

local function assert_true(v, msg)
  if not v then error(msg or "assert_true failed", 2) end
end

-- Test-only mock pyro.fs + pyro.sound/music
local mem_fs = {}
_G.pyro = {
  fs = {
    read = function(p) return mem_fs[p] end,
    write = function(p, s) mem_fs[p] = s; return true end,
  },
  sound = { play = function() return true end },
  music = { play = function() return true end, stop = function() return true end },
}

-- Test-only mock ACM middleware (implements REPORT.md draft surface)
local function make_mock_acm()
  local acm = {}
  function acm.new(opts)
    local game = {}
    function game.new_world(pools)
      local entities = { player = {}, enemy = {}, pbullet = {}, ebullet = {}, particle = {} }
      local limits = pools or { pbullet = 256, ebullet = 1280, enemy = 128, particle = 600 }
      local handlers = {}
      local world = { collide = {} }

      function world:clear()
        for k in pairs(entities) do entities[k] = {} end
      end

      function world:spawn(kind, data)
        local list = entities[kind]
        if not list then list = {}; entities[kind] = list end
        if limits[kind] and #list >= limits[kind] then
          if kind == "particle" then table.remove(list, 1) else return nil end
        end
        data.kind = kind
        data.alive = true
        list[#list + 1] = data
        return data
      end

      function world:kill(e)
        if e then e.alive = false end
      end

      function world:clear_bullets(team, on_clear)
        local list = (team == "player") and entities.pbullet or entities.ebullet
        local n = #list
        if on_clear then
          for i = 1, n do on_clear(list[i].x, list[i].y) end
        end
        if team == "player" then entities.pbullet = {} else entities.ebullet = {} end
        return n
      end

      function world:emit(_, x, y, p)
        for _ = 1, (p.count or 1) do
          self:spawn("particle", { x = x, y = y, vx = 20, vy = -20, ttl = 0.2, size = p.size_start or 2, color = p.color })
        end
      end

      function world:fire(spec)
        local n = spec.count or 1
        local base_ang = math.atan2((spec.target_y or 0) - spec.y, (spec.target_x or 0) - spec.x)
        if spec.pattern == "ring" then
          for i = 0, n - 1 do
            local ang = (spec.angle or 0) * math.pi / 180 + (i / n) * math.pi * 2
            self:spawn("ebullet", { x = spec.x, y = spec.y, vx = math.cos(ang) * spec.speed, vy = math.sin(ang) * spec.speed, r = spec.r, dmg = spec.dmg, color = spec.color })
          end
        elseif spec.pattern == "fan" or spec.pattern == "wave" then
          local sp = (spec.spread_deg or 60) * math.pi / 180
          for i = 0, n - 1 do
            local t = (n == 1) and 0 or (i / (n - 1) - 0.5)
            local ang = base_ang + t * sp
            self:spawn("ebullet", { x = spec.x, y = spec.y, vx = math.cos(ang) * spec.speed, vy = math.sin(ang) * spec.speed, r = spec.r, dmg = spec.dmg, color = spec.color })
          end
        else
          local ang = (spec.pattern == "spiral") and ((spec.angle or 0) * math.pi / 180) or base_ang
          for i = 1, n do
            local a = ang + (i - 1) * (math.pi * 2 / math.max(1, n))
            self:spawn("ebullet", { x = spec.x, y = spec.y, vx = math.cos(a) * spec.speed, vy = math.sin(a) * spec.speed, r = spec.r, dmg = spec.dmg, color = spec.color })
          end
        end
      end

      function world:each(kind, fn)
        local list = entities[kind] or {}
        for i = 1, #list do
          if list[i].alive then fn(list[i]) end
        end
      end

      function world:count(kind)
        return #(entities[kind] or {})
      end

      function world.collide.on(a, b, fn)
        handlers[#handlers + 1] = { a = a, b = b, fn = fn }
      end

      local function flush(list)
        local w = 1
        for r = 1, #list do
          if list[r].alive then list[w] = list[r]; w = w + 1 end
        end
        for i = w, #list do list[i] = nil end
      end

      function world:update(dt, field)
        for kind, list in pairs(entities) do
          for i = 1, #list do
            local e = list[i]
            if e.alive then
              e.x = e.x + (e.vx or 0) * dt
              e.y = e.y + (e.vy or 0) * dt
              if e.ttl then
                e.ttl = e.ttl - dt
                if e.ttl <= 0 then e.alive = false end
              end
              if field and (kind == "pbullet" or kind == "ebullet") then
                if e.x < field.x - 32 or e.x > field.x + field.w + 32 or e.y < field.y - 32 or e.y > field.y + field.h + 32 then
                  e.alive = false
                end
              end
            end
          end
        end
        for _, h in ipairs(handlers) do
          local la = entities[h.a] or {}
          local lb = entities[h.b] or {}
          for i = 1, #la do
            local ea = la[i]
            if ea.alive then
              for j = 1, #lb do
                local eb = lb[j]
                if eb.alive then
                  local dx, dy = ea.x - eb.x, ea.y - eb.y
                  local rr = (ea.r or 4) + (eb.r or 4)
                  if dx * dx + dy * dy <= rr * rr then
                    h.fn(ea, eb)
                    if not ea.alive then break end
                  end
                end
              end
            end
          end
        end
        for _, list in pairs(entities) do flush(list) end
      end

      return world
    end
    return game
  end
  return acm
end

local app = require("game.app")
local passed = 0
local function test(name, fn)
  fn()
  passed = passed + 1
  print("PASS: " .. name)
end

test("scene flow: title -> stage -> pause -> resume -> boss -> gameover -> save", function()
  local ctx = app.create(make_mock_acm(), { save_path = "test_save.json" })
  assert_eq(ctx.scene_name(), "title")

  -- Start game
  ctx.on_key({ key = "enter", pressed = true })
  assert_eq(ctx.scene_name(), "stage")

  -- Pause and resume
  ctx.on_key({ key = "p", pressed = true })
  assert_eq(ctx.scene_name(), "pause")
  ctx.on_key({ key = "p", pressed = true })
  assert_eq(ctx.scene_name(), "stage")

  -- Advance 20 seconds so waves & boss spawn (keep player invulnerable to test full timeline)
  local stage = ctx.current_scene()
  stage.player.invuln = 99
  for _ = 1, 1260 do ctx.step(1 / 60) end
  assert_eq(ctx.scene_name(), "stage", "should still be in stage")
  assert_true(stage.boss_spawned, "boss should have spawned by t=20s (stage_t=" .. tostring(stage.stage_t) .. ")")
  assert_true(stage.peak_ebullets > 0, "enemy bullets should have been fired")

  -- Trigger bomb clears bullets & grants invuln
  local before_bombs = stage.bombs
  stage:trigger_bomb()
  assert_eq(stage.bombs, before_bombs - 1, "bomb count should decrement")

  -- Verify highscore save
  ctx.switch("gameover", { score = 42000, cleared = true, stage = "stage1", peak_ebullets = stage.peak_ebullets })
  assert_eq(ctx.scene_name(), "gameover")
  assert_eq(ctx.save:top_score(), 42000, "top score should persist")
end)

test("audio fail-open & 40ms SFX cooldown", function()
  local audio = require("game.audio").new({ sfx_cooldown_sec = 0.04 })
  assert_true(audio:sfx("hit"))
  assert_eq(audio:sfx("hit"), false, "second hit within 40ms must be skipped")
  audio:step(0.05)
  assert_true(audio:sfx("hit"), "hit after 50ms must play")
  assert_eq(audio.skipped_count, 1)
end)

test("1,200+ concurrent enemy bullets stress benchmark", function()
  local ctx = app.create(make_mock_acm())
  ctx.switch("stage")
  local st = ctx.current_scene()
  -- Fill field with 1,200 slow enemy bullets
  for i = 1, 60 do
    st.world:fire({
      team = "enemy",
      x = 230,
      y = 140,
      pattern = "ring",
      count = 20,
      speed = 18 + (i % 5) * 4,
      angle = i * 3,
      r = 4,
      color = 0xFFFF4D6D,
    })
  end
  local active = st.world:count("ebullet")
  assert_true(active >= 1200, "expected >=1200 active bullets, got " .. tostring(active))

  local frames = 60
  local t0 = os.clock()
  for _ = 1, frames do
    st.world:update(1 / 60, ctx.cfg.field)
  end
  local elapsed_ms = (os.clock() - t0) * 1000.0
  local per_frame = elapsed_ms / frames
  local est_fps = per_frame > 0 and (1000.0 / per_frame) or 9999
  print(string.format("  BENCH: %d bullets x %d frames -> %.3f ms/frame (est %.0f FPS Lua/collision)", active, frames, per_frame, est_fps))
  assert_true(per_frame < 16.6, "frame time must stay under 16.6ms (60fps budget)")
end)

print(string.format("\nALL %d TESTS PASSED", passed))
