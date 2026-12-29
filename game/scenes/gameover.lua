-- Game Over / Stage Clear scene with highscore submit
local sprites = require("game.sprites")

local M = {}

function M.new(ctx)
  local s = {
    score = 0,
    cleared = false,
    is_best = false,
    rank = nil,
    peak_ebullets = 0,
  }

  function s:enter(params)
    params = params or {}
    self.score = params.score or 0
    self.cleared = params.cleared and true or false
    self.peak_ebullets = params.peak_ebullets or 0
    self.is_best, self.rank = ctx.save:submit("PILOT", self.score, params.stage or "stage1")
  end

  function s:draw(pg)
    sprites.draw_rect(pg, 0, 0, ctx.cfg.w, ctx.cfg.h, 0xFF0B0E1A)
    local heading = self.cleared and "STAGE CLEAR!" or "GAME OVER"
    local hcol = self.cleared and 0xFF80ED99 or 0xFFFF4D6D
    sprites.draw_text(pg, 250, 140, heading, hcol)
    sprites.draw_text(pg, 232, 186, string.format("SCORE  %07d", self.score), 0xFFFFFFFF)
    if self.is_best then
      sprites.draw_text(pg, 238, 214, "NEW HIGH SCORE!", 0xFFFFBE0B)
    elseif self.rank then
      sprites.draw_text(pg, 248, 214, string.format("RANK #%d", self.rank), 0xFF8ECAE6)
    end
    sprites.draw_text(pg, 216, 250, string.format("PEAK BULLETS: %d", self.peak_ebullets), 0xFF9EA7B8)
    sprites.draw_text(pg, 198, 320, "ENTER / R : RETRY   Q : TITLE", 0xFFFFFFFF)
  end

  function s:on_key(ev)
    if not ev or not ev.pressed then return end
    if ev.key == "enter" or ev.key == "r" or ev.key == "z" then
      ctx.switch("stage", { stage = "stage1" })
    elseif ev.key == "q" or ev.key == "escape" then
      ctx.switch("title")
    end
  end

  return s
end

return M
