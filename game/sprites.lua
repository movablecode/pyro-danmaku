-- Sprite renderer for pyro-danmaku.
-- Uses real PNG pixel-art sprites from `assets/sprites/` via `pyro.game.sprite`
-- with graceful fallback to procedural rectangles when running headlessly.

local M = {}

local SPRITE_PATHS = {
  player        = "assets/sprites/player.png",
  enemy_drone   = "assets/sprites/enemy_drone.png",
  enemy_turret  = "assets/sprites/enemy_turret.png",
  boss_core     = "assets/sprites/boss_core.png",
  bullet_player = "assets/sprites/bullet_player.png",
  bullet_enemy  = "assets/sprites/bullet_enemy.png",
  explosion     = "assets/sprites/explosion.png",
}

local SPRITE_SIZES = {
  player        = { 32, 32 },
  enemy_drone   = { 24, 24 },
  enemy_turret  = { 32, 32 },
  boss_core     = { 64, 64 },
  bullet_player = { 12, 12 },
  bullet_enemy  = { 12, 12 },
  explosion     = { 32, 32 },
}

local loaded_ids = {}

local function rect(pg, x, y, w, h, color)
  if pg and pg.rect then
    pg.rect(math.floor(x), math.floor(y), math.floor(w), math.floor(h), color)
  elseif pg and pg.fill_rect then
    pg.fill_rect(math.floor(x), math.floor(y), math.floor(w), math.floor(h), color)
  end
end

local function text(pg, x, y, str, color)
  if pg and pg.text then
    pg.text(math.floor(x), math.floor(y), tostring(str), color or 0xFFFFFFFF)
  end
end

function M.ensure_loaded(pg)
  if not pg or type(pg.load_sprite) ~= "function" then
    return false
  end
  for id, path in pairs(SPRITE_PATHS) do
    if not loaded_ids[id] then
      local ok = pcall(pg.load_sprite, id, path)
      if ok then loaded_ids[id] = true end
    end
  end
  return true
end

local function draw_sprite(pg, id, cx, cy)
  if not pg or type(pg.sprite) ~= "function" then return false end
  if not loaded_ids[id] then M.ensure_loaded(pg) end
  if not loaded_ids[id] then return false end
  local sz = SPRITE_SIZES[id] or { 16, 16 }
  pg.sprite(id, math.floor(cx - sz[1] * 0.5), math.floor(cy - sz[2] * 0.5))
  return true
end

function M.path(id)
  return SPRITE_PATHS[id]
end

function M.draw_rect(pg, x, y, w, h, color)
  rect(pg, x, y, w, h, color)
end

function M.draw_text(pg, x, y, str, color)
  text(pg, x, y, str, color)
end

function M.draw_player(pg, p, focused)
  if p.invuln and p.invuln > 0 and (math.floor(p.invuln * 16) % 2 == 0) then
    return
  end
  if not draw_sprite(pg, "player", p.x, p.y) then
    local x, y = p.x, p.y
    rect(pg, x - 11, y + 2, 22, 6, 0xFF3A86FF)
    rect(pg, x - 5, y - 9, 10, 18, 0xFFE0FBFC)
    rect(pg, x - 2, y - 12, 4, 8, 0xFF8ECAE6)
    rect(pg, x - 3, y + 9, 6, 4, 0xFFFFB703)
  end
  if focused then
    rect(pg, p.x - 3, p.y - 3, 6, 6, 0xFFFFFFFF)
    rect(pg, p.x - 2, p.y - 2, 4, 4, 0xFFFF006E)
  end
end

function M.draw_enemy(pg, e)
  local id = e.sprite_id or (e.is_boss and "boss_core") or "enemy_drone"
  if not (e.flash and e.flash > 0) and draw_sprite(pg, id, e.x, e.y) then
    return
  end
  local r = e.r or 12
  local c = (e.flash and e.flash > 0) and 0xFFFFFFFF or (e.color or 0xFF4ECDC4)
  rect(pg, e.x - r, e.y - r, r * 2, r * 2, c)
  rect(pg, e.x - r * 0.5, e.y - r * 0.5, r, r, 0xFF1D3557)
end

function M.draw_bullet(pg, b)
  local id = b.sprite_id or "bullet_enemy"
  if draw_sprite(pg, id, b.x, b.y) then
    return
  end
  local r = b.r or 4
  local c = b.color or 0xFFFF4D6D
  rect(pg, b.x - r, b.y - r, r * 2, r * 2, c)
  rect(pg, b.x - r * 0.45, b.y - r * 0.45, r * 0.9, r * 0.9, 0xFFFFFFFF)
end

function M.draw_particle(pg, pt)
  local s = pt.size or 2
  rect(pg, pt.x - s * 0.5, pt.y - s * 0.5, s, s, pt.color or 0xFFFFF3B0)
end

return M
