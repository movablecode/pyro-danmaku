-- Core stage scene: waves -> boss -> gameover, HUD, FPS & frame-time monitor.
-- Uses ACM middleware exclusively for entity pools, bullets, particles, and collision.
local sprites = require("game.sprites")
local patterns = require("game.data.patterns")
local stage1 = require("game.data.stage1")

local M = {}

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

function M.new(ctx)
  local s = {
    stage_t = 0,
    score = 0,
    lives = 3,
    bombs = 3,
    graze = 0,
    fire_cd = 0,
    scroll_y = 0,
    boss = nil,
    boss_spawned = false,
    boss_cleared = false,
    pending_spawns = {},
    fired_events = {},
    frame_ms = 0,
    fps = 60,
    ebullet_count = 0,
    peak_ebullets = 0,
    player = nil,
    world = nil,
  }

  local function emit_particles(preset_name, x, y)
    local p = patterns.particles[preset_name]
    if p and s.world and s.world.emit then
      s.world:emit(preset_name, x, y, p)
    end
  end

  local function fire_pattern(owner, pattern_name)
    local p = patterns.bullets[pattern_name]
    if not p or not s.world or not s.world.fire then
      return
    end
    local aim_x = s.player and s.player.x or (ctx.cfg.field.x + ctx.cfg.field.w * 0.5)
    local aim_y = s.player and s.player.y or (ctx.cfg.field.y + ctx.cfg.field.h - 40)
    s.world:fire({
      team = "enemy",
      kind = "ebullet",
      x = owner.x,
      y = owner.y,
      target_x = aim_x,
      target_y = aim_y,
      pattern = p.pattern,
      count = p.count,
      spread_deg = p.spread_deg,
      speed = p.speed,
      ang_vel = p.ang_vel,
      angle = owner.spin_angle or 0,
      r = p.r,
      dmg = p.dmg,
      color = p.color,
    })
  end

  local function handle_player_hit()
    if not s.player or (s.player.invuln or 0) > 0 then
      return
    end
    s.lives = s.lives - 1
    s.player.invuln = ctx.cfg.player.invuln_sec
    emit_particles("player_hit", s.player.x, s.player.y)
    ctx.audio:sfx("player_hit")
    if s.world and s.world.clear_bullets then
      s.world:clear_bullets("enemy")
    end
    if s.lives <= 0 then
      ctx.switch("gameover", { score = s.score, cleared = false, stage = stage1.id, peak_ebullets = s.peak_ebullets })
    end
  end

  function s:trigger_bomb()
    if self.bombs <= 0 or not self.player then
      return false
    end
    self.bombs = self.bombs - 1
    self.player.invuln = math.max(self.player.invuln or 0, ctx.cfg.player.bomb_invuln_sec)
    ctx.audio:sfx("bomb")
    if self.world and self.world.clear_bullets then
      local cleared = self.world:clear_bullets("enemy", function(bx, by)
        emit_particles("bomb_clear", bx, by)
      end)
      self.score = self.score + (cleared or 0) * 10
    end
    if self.world and self.world.shake then
      self.world:shake(6, 0.35)
    end
    return true
  end

  function s:enter()
    local cfg = ctx.cfg
    local f = cfg.field
    self.stage_t = 0
    self.score = 0
    self.lives = cfg.player.lives
    self.bombs = cfg.player.bombs
    self.graze = 0
    self.fire_cd = 0
    self.scroll_y = 0
    self.boss = nil
    self.boss_spawned = false
    self.boss_cleared = false
    self.pending_spawns = {}
    self.fired_events = {}
    self.peak_ebullets = 0
    self.ebullet_count = 0

    self.world = ctx.game.new_world and ctx.game.new_world(cfg.pools) or ctx.world
    if self.world and self.world.clear then
      self.world:clear()
    end

    self.player = self.world:spawn("player", {
      x = f.x + f.w * 0.5,
      y = f.y + f.h - 48,
      r = cfg.player.hit_r,
      hp = cfg.player.lives,
      invuln = 1.0,
      team = "player",
    })

    -- Register ACM collision handlers
    if self.world.collide and self.world.collide.on then
      self.world.collide.on("pbullet", "enemy", function(b, e)
        e.hp = (e.hp or 1) - (b.dmg or 1)
        e.flash = 0.06
        self.world:kill(b)
        emit_particles("spark", b.x, b.y)
        ctx.audio:sfx("hit")
        if e.hp <= 0 then
          self.world:kill(e)
          self.score = self.score + (e.score or 100)
          emit_particles("explosion", e.x, e.y)
          ctx.audio:sfx("explode")
          if e.is_boss then
            self.boss_cleared = true
            self.boss = nil
            if self.world.clear_bullets then
              self.world:clear_bullets("enemy")
            end
            ctx.switch("gameover", {
              score = self.score,
              cleared = true,
              stage = stage1.id,
              peak_ebullets = self.peak_ebullets,
            })
          end
        end
      end)

      self.world.collide.on("ebullet", "player", function(b)
        self.world:kill(b)
        handle_player_hit()
      end)

      self.world.collide.on("enemy", "player", function()
        handle_player_hit()
      end)
    end

    ctx.audio:play_bgm(stage1.bgm, 0.4)
  end

  local function spawn_enemy(def_name, x, y)
    local def = stage1.enemies[def_name]
    if not def then return nil end
    local is_boss = (def_name == "boss_core")
    local e = s.world:spawn("enemy", {
      x = x,
      y = y,
      vx = 0,
      vy = def.vy or 40,
      r = def.r or 12,
      hp = def.hp or 4,
      max_hp = def.hp or 4,
      score = def.score or 100,
      color = def.color,
      pattern = def.pattern,
      fire_rate = def.fire_rate or 1.2,
      fire_cd = 0.5,
      target_y = def.target_y,
      is_boss = is_boss,
      phases = def.phases,
      spin_angle = 0,
      flash = 0,
      team = "enemy",
    })
    if is_boss then
      s.boss = e
      s.boss_spawned = true
      ctx.audio:play_bgm(stage1.boss_bgm, 0.8)
    end
    return e
  end

  function s:update(dt)
    local t0 = os.clock()
    local cfg = ctx.cfg
    local f = cfg.field
    local p = self.player
    if not p then return end

    self.stage_t = self.stage_t + dt
    self.scroll_y = (self.scroll_y + stage1.scroll_speed * dt) % 48

    -- Input & player movement
    local inp = ctx.input
    local focused = inp.focus and inp.focus() or false
    local spd = focused and cfg.player.focus_speed or cfg.player.speed
    local mx, my = 0, 0
    if inp.held("left") then mx = mx - 1 end
    if inp.held("right") then mx = mx + 1 end
    if inp.held("up") then my = my - 1 end
    if inp.held("down") then my = my + 1 end
    if mx ~= 0 and my ~= 0 then
      local inv = 0.70710678
      mx, my = mx * inv, my * inv
    end
    p.x = clamp(p.x + mx * spd * dt, f.x + 12, f.x + f.w - 12)
    p.y = clamp(p.y + my * spd * dt, f.y + 16, f.y + f.h - 14)
    if (p.invuln or 0) > 0 then
      p.invuln = math.max(0, p.invuln - dt)
    end

    -- Auto-fire (or manual shoot key)
    self.fire_cd = self.fire_cd - dt
    if self.fire_cd <= 0 then
      self.fire_cd = cfg.player.fire_rate
      local spread = focused and 6 or 12
      self.world:spawn("pbullet", { x = p.x - spread, y = p.y - 10, vx = 0, vy = -560, r = 4, dmg = 1, color = 0xFF8ECAE6, team = "player" })
      self.world:spawn("pbullet", { x = p.x + spread, y = p.y - 10, vx = 0, vy = -560, r = 4, dmg = 1, color = 0xFF8ECAE6, team = "player" })
      ctx.audio:sfx("shot")
    end

    -- Wave timeline scheduler
    for idx, ev in ipairs(stage1.timeline) do
      if not self.fired_events[idx] and self.stage_t >= ev.t then
        self.fired_events[idx] = true
        if ev.cmd == "spawn" then
          local n = ev.count or 1
          for i = 0, n - 1 do
            self.pending_spawns[#self.pending_spawns + 1] = {
              at = self.stage_t + i * (ev.every or 0.5),
              enemy = ev.enemy,
              x = f.x + (ev.x or 210) + i * (ev.dx or 0),
              y = f.y + (ev.y or -20),
            }
          end
        elseif ev.cmd == "boss" then
          spawn_enemy(ev.enemy, f.x + (ev.x or 210), f.y + (ev.y or -48))
        end
      end
    end

    for i = #self.pending_spawns, 1, -1 do
      local sp = self.pending_spawns[i]
      if self.stage_t >= sp.at then
        spawn_enemy(sp.enemy, sp.x, sp.y)
        table.remove(self.pending_spawns, i)
      end
    end

    -- Enemy shooting & boss phase logic
    if self.world.each then
      self.world:each("enemy", function(e)
        if (e.flash or 0) > 0 then e.flash = math.max(0, e.flash - dt) end
        if e.is_boss and e.target_y and e.y >= e.target_y then
          e.y = e.target_y
          e.vy = 0
          e.x = (f.x + f.w * 0.5) + math.sin(self.stage_t * 0.9) * 110
        end
        if e.phases then
          local pct = (e.hp or 0) / math.max(1, e.max_hp or 1)
          local chosen = e.phases[1]
          for _, ph in ipairs(e.phases) do
            if pct <= ph.hp_pct then chosen = ph end
          end
          e.pattern = chosen.pattern
          e.fire_rate = chosen.fire_rate
        end
        e.spin_angle = (e.spin_angle or 0) + 28 * dt
        e.fire_cd = (e.fire_cd or 0.5) - dt
        if e.fire_cd <= 0 and e.pattern and e.y > f.y - 4 then
          e.fire_cd = e.fire_rate or 1.0
          fire_pattern(e, e.pattern)
        end
        if not e.is_boss and e.y > f.y + f.h + 48 then
          self.world:kill(e)
        end
      end)
    end

    -- Step ACM pools & collision grid
    if self.world.update then
      self.world:update(dt, f)
    end

    if self.world.count then
      self.ebullet_count = self.world:count("ebullet")
      if self.ebullet_count > self.peak_ebullets then
        self.peak_ebullets = self.ebullet_count
      end
    end

    local ms = (os.clock() - t0) * 1000.0
    self.frame_ms = ms
    self.fps = dt > 0 and (1 / dt) or 60
  end

  function s:draw(pg)
    local cfg = ctx.cfg
    local f = cfg.field
    -- Background & scrolling grid
    sprites.draw_rect(pg, 0, 0, cfg.w, cfg.h, 0xFF0A0D18)
    sprites.draw_rect(pg, f.x, f.y, f.w, f.h, 0xFF10162A)
    for gy = -48, f.h, 48 do
      sprites.draw_rect(pg, f.x, f.y + gy + self.scroll_y, f.w, 1, 0xFF1C2541)
    end

    -- Boss HP bar
    if self.boss and (self.boss.hp or 0) > 0 then
      local ratio = clamp(self.boss.hp / math.max(1, self.boss.max_hp or 1), 0, 1)
      sprites.draw_rect(pg, f.x + 12, f.y + 8, f.w - 24, 6, 0xFF2B2D42)
      sprites.draw_rect(pg, f.x + 12, f.y + 8, (f.w - 24) * ratio, 6, 0xFFFF006E)
    end

    -- Draw pooled entities via ACM iterator
    if self.world.each then
      self.world:each("enemy", function(e) sprites.draw_enemy(pg, e) end)
      self.world:each("pbullet", function(b) sprites.draw_bullet(pg, b) end)
      self.world:each("ebullet", function(b) sprites.draw_bullet(pg, b) end)
      self.world:each("particle", function(pt) sprites.draw_particle(pg, pt) end)
    end
    if self.player then
      sprites.draw_player(pg, self.player, ctx.input.focus and ctx.input.focus() or false)
    end

    -- HUD side panel
    local hx = f.x + f.w + 18
    sprites.draw_text(pg, hx, 28, stage1.name, 0xFFFF4D6D)
    sprites.draw_text(pg, hx, 62, string.format("HI   %07d", math.max(self.score, ctx.save:top_score())), 0xFFFFBE0B)
    sprites.draw_text(pg, hx, 84, string.format("SCR  %07d", self.score), 0xFFFFFFFF)
    sprites.draw_text(pg, hx, 120, string.format("LIFE %d", self.lives), 0xFF8ECAE6)
    sprites.draw_text(pg, hx, 142, string.format("BOMB %d", self.bombs), 0xFF90E0EF)
    sprites.draw_text(pg, hx, 184, string.format("EBUL %d", self.ebullet_count), 0xFFFF7B54)
    sprites.draw_text(pg, hx, 206, string.format("PEAK %d", self.peak_ebullets), 0xFFFFB347)
    sprites.draw_text(pg, hx, 240, string.format("FPS  %.1f", self.fps), 0xFF80ED99)
    sprites.draw_text(pg, hx, 262, string.format("MS   %.2f", self.frame_ms), 0xFF80ED99)
    sprites.draw_text(pg, hx, 420, "X: BOMB", 0xFF9EA7B8)
    sprites.draw_text(pg, hx, 440, "P: PAUSE", 0xFF9EA7B8)
  end

  function s:on_key(ev)
    if not ev or not ev.pressed then return end
    if ev.key == "x" then
      self:trigger_bomb()
    elseif ev.key == "p" or ev.key == "escape" then
      ctx.push("pause")
    end
  end

  return s
end

return M
