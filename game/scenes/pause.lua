-- Pause overlay scene
local sprites = require("game.sprites")

local M = {}

function M.new(ctx)
  local s = {}

  function s:draw(pg)
    sprites.draw_rect(pg, 180, 180, 280, 120, 0xCC0B0E1A)
    sprites.draw_text(pg, 286, 208, "PAUSED", 0xFFFFBE0B)
    sprites.draw_text(pg, 214, 240, "P / ESC : RESUME", 0xFFFFFFFF)
    sprites.draw_text(pg, 214, 262, "R : RESTART   Q : TITLE", 0xFF9EA7B8)
  end

  function s:on_key(ev)
    if not ev or not ev.pressed then return end
    if ev.key == "p" or ev.key == "escape" then
      ctx.pop()
    elseif ev.key == "r" then
      ctx.pop()
      ctx.switch("stage", { stage = "stage1" })
    elseif ev.key == "q" then
      ctx.pop()
      ctx.switch("title")
    end
  end

  return s
end

return M
