-- Headless integration test suite + 1,200-bullet stress benchmark.
-- Runs directly against the REAL `movablecode/pyro-acm` repo (no mock ACM!).

local ACM_DIR = os.getenv("PYRO_ACM_DIR") or "/home/bc/.openclaw/workspace/pyro-acm"
package.path = "./?.lua;" .. ACM_DIR .. "/?.lua;" .. package.path

local function assert_eq(a, b, msg)
  if a ~= b then
    error((msg or "assert_eq failed") .. ": got " .. tostring(a) .. ", expected " .. tostring(b), 2)
  end
end

local function assert_true(v, msg)
  if not v then error(msg or "assert_true failed", 2) end
end

-- Minimal pyro.fs / pyro.sound / pyro.music stub for headless execution
local mem_fs = {}
_G.pyro = {
  fs = {
    read = function(p) return mem_fs[p] end,
    write = function(p, s) mem_fs[p] = s; return true end,
    rename = function(a, b) mem_fs[b] = mem_fs[a]; mem_fs[a] = nil; return true end,
  },
  sound = { play = function() return true end },
  music = { play = function() return true end, stop = function() return true end },
}

local acm = dofile(ACM_DIR .. "/init.lua")
local app = require("game.app")
print("Loaded real pyro-acm v" .. tostring(acm.VERSION) .. " from " .. ACM_DIR)

local passed = 0
local function test(name, fn)
  fn()
  passed = passed + 1
  print("PASS: " .. name)
end

test("scene flow (real pyro-acm): title -> stage -> pause -> resume -> boss -> gameover -> save", function()
  local ctx = app.create(acm, { save_path = "test_acm_save.lua" })
  assert_eq(ctx.scene_name(), "title")

  -- Start game
  ctx.on_key({ key = "enter", pressed = true })
  assert_eq(ctx.scene_name(), "stage")

  -- Pause and resume via real acm.scene stack
  ctx.on_key({ key = "p", pressed = true })
  assert_eq(ctx.scene_name(), "pause")
  ctx.on_key({ key = "p", pressed = true })
  assert_eq(ctx.scene_name(), "stage")

  -- Advance 21 seconds so waves & boss spawn (keep player invulnerable to test full timeline)
  local stage = ctx.current_scene()
  stage.player.invuln = 99
  for _ = 1, 1260 do ctx.step(1 / 60) end
  assert_eq(ctx.scene_name(), "stage", "should still be in stage")
  assert_true(stage.boss_spawned, "boss should have spawned by t=21s (stage_t=" .. tostring(stage.stage_t) .. ")")
  assert_true(stage.peak_ebullets > 0, "enemy bullets should have been fired")

  -- Trigger bomb clears real acm enemy bullet pool & shakes real acm camera
  local before_bombs = stage.bombs
  stage:trigger_bomb()
  assert_eq(stage.bombs, before_bombs - 1, "bomb count should decrement")
  assert_eq(stage.world.pools:count("ebullet"), 0, "bomb must clear ebullet pool")

  -- Verify highscore save via real acm.save
  ctx.switch("gameover", { score = 42000, cleared = true, stage = "stage1", peak_ebullets = stage.peak_ebullets })
  assert_eq(ctx.scene_name(), "gameover")
  assert_eq(ctx.save:top_score(), 42000, "top score should persist via acm.save")
  assert_true(mem_fs["test_acm_save.lua"] ~= nil, "save file must have been written")
end)

test("audio fail-open & 40ms SFX cooldown", function()
  local audio = require("game.audio").new({ sfx_cooldown_sec = 0.04 })
  assert_true(audio:sfx("hit"))
  assert_eq(audio:sfx("hit"), false, "second hit within 40ms must be skipped")
  audio:step(0.05)
  assert_true(audio:sfx("hit"), "hit after 50ms must play")
  assert_eq(audio.skipped_count, 1)
end)

test("1,200+ concurrent enemy bullets stress benchmark (real pyro-acm pools + grid collision)", function()
  local ctx = app.create(acm)
  ctx.switch("stage")
  local st = ctx.current_scene()
  for i = 1, 60 do
    st.world:fire({
      kind = "ebullet",
      x = 230,
      y = 140,
      pattern = "ring",
      count = 20,
      speed = 18 + (i % 5) * 4,
      angle_deg = i * 3,
      r = 4,
    })
  end
  local active = st.world.pools:count("ebullet")
  assert_true(active >= 1200, "expected >=1200 active bullets, got " .. tostring(active))

  local frames = 60
  local t0 = os.clock()
  for _ = 1, frames do
    st.world:update(1 / 60)
  end
  local elapsed_ms = (os.clock() - t0) * 1000.0
  local per_frame = elapsed_ms / frames
  local est_fps = per_frame > 0 and (1000.0 / per_frame) or 9999
  print(string.format(
    "  BENCH (REAL pyro-acm): %d bullets x %d frames -> %.3f ms/frame (est %.0f FPS, collide mode=%s)",
    active, frames, per_frame, est_fps, tostring(st.world.collide.last_mode)
  ))
  assert_true(per_frame < 16.6, "frame time must stay under 16.6ms (60fps budget)")
end)

test("init.lua registers danmaku:play via pyro.command", function()
  local registered = nil
  local prev_cmd = _G.pyro.command
  _G.pyro.command = function(id, fn, desc)
    registered = { id = id, fn = fn, desc = desc }
  end
  local entry = dofile("init.lua")
  _G.pyro.command = prev_cmd
  assert_true(type(entry.launch) == "function", "init.lua must export launch()")
  assert_true(registered ~= nil, "init.lua must call pyro.command")
  assert_eq(registered.id, "danmaku:play", "command id must be danmaku:play")
  assert_true(type(registered.fn) == "function", "command handler must be a function")
  assert_true(type(registered.desc) == "string" and #registered.desc > 0, "command desc must be non-empty")
end)

print(string.format("\nALL %d REAL INTEGRATION TESTS PASSED", passed))
