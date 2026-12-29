-- Procedural placeholder draw helpers for pyro-danmaku.
-- Replaces cleanly with PNG/WebP sprite sheets once assets/ art is ready.

local M = {}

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
  local x, y = p.x, p.y
  -- Ship body (wings + fuselage)
  rect(pg, x - 11, y + 2, 22, 6, 0xFF3A86FF)
  rect(pg, x - 5, y - 9, 10, 18, 0xFFE0FBFC)
  rect(pg, x - 2, y - 12, 4, 8, 0xFF8ECAE6)
  -- Thruster flame
  rect(pg, x - 3, y + 9, 6, 4, 0xFFFFB703)
  -- Visible core hitbox when focused
  if focused then
    rect(pg, x - 3, y - 3, 6, 6, 0xFFFFFFFF)
    rect(pg, x - 2, y - 2, 4, 4, 0xFFFF006E)
  end
end

function M.draw_enemy(pg, e)
  local r = e.r or 12
  local c = e.flash and e.flash > 0 and 0xFFFFFFFF or (e.color or 0xFF4ECDC4)
  rect(pg, e.x - r, e.y - r, r * 2, r * 2, c)
  rect(pg, e.x - r * 0.5, e.y - r * 0.5, r, r, 0xFF1D3557)
end

function M.draw_bullet(pg, b)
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
