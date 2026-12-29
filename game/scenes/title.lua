-- Title scene: game logo, high-score preview, start prompt
local sprites = require("game.sprites")

local M = {}

function M.new(ctx)
  local s = { blink = 0 }

  function s:enter()
    self.blink = 0
    ctx.audio:stop_bgm(0.2)
  end

  function s:update(dt)
    self.blink = self.blink + dt
  end

  function s:draw(pg)
    sprites.draw_rect(pg, 0, 0, ctx.cfg.w, ctx.cfg.h, 0xFF0B0E1A)
    sprites.draw_text(pg, 220, 120, ctx.cfg.title, 0xFFFF4D6D)
    sprites.draw_text(pg, 200, 148, "ACM VERTICAL SHOOTER v0.1", 0xFF8ECAE6)

    if math.floor(self.blink * 2) % 2 == 0 then
      sprites.draw_text(pg, 206, 220, "PRESS ENTER OR Z TO START", 0xFFFFFFFF)
    end

    sprites.draw_text(pg, 240, 290, "HIGH SCORES", 0xFFFFBE0B)
    local hs = ctx.save.data.high_scores or {}
    if #hs == 0 then
      sprites.draw_text(pg, 250, 316, "NO RECORDS YET", 0xFF9EA7B8)
    else
      for i = 1, math.min(5, #hs) do
        local row = hs[i]
        sprites.draw_text(pg, 210, 296 + i * 18, string.format("%d. %-6s %07d", i, row.name or "PILOT", row.score or 0), 0xFFE0FBFC)
      end
    end

    sprites.draw_text(pg, 120, 440, "ARROWS/WASD: MOVE   SHIFT: FOCUS   Z: SHOT   X: BOMB   P: PAUSE", 0xFF6C757D)
  end

  function s:on_key(ev)
    if ev and ev.pressed and (ev.key == "enter" or ev.key == "z" or ev.key == "space") then
      ctx.switch("stage", { stage = "stage1" })
    end
  end

  return s
end

return M
