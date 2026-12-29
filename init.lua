-- pyro-danmaku plugin entry point
-- Launches the ACM-powered vertical danmaku shooter inside pyro.game.

local M = {}

local function load_acm()
  local ok, acm = pcall(require, "acm")
  if ok and type(acm) == "table" then
    return acm
  end
  -- Fallback alias while ACM/ARC naming settles
  local ok2, arc = pcall(require, "arc")
  if ok2 and type(arc) == "table" then
    return arc
  end
  return nil, tostring(acm)
end

function M.launch(opts)
  local acm, err = load_acm()
  if not acm then
    local msg = "[pyro-danmaku] ACM middleware (>=0.1.0) is required but could not be loaded: " .. tostring(err)
    if pyro and pyro.log then
      pyro.log("error", msg)
    else
      io.stderr:write(msg .. "\n")
    end
    return false, msg
  end
  local app = require("game.app")
  return app.start(acm, opts)
end

if pyro and type(pyro.command) == "function" then
  pyro.command("danmaku:play", function()
    M.launch()
  end, "Danmaku: Play Vertical Shooter (ACM)")
end

return M
