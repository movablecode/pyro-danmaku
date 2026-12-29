-- pyro-danmaku plugin entry point
-- Launches the ACM-powered vertical danmaku shooter inside pyro.game.

local M = {}

local function script_dir()
  local info = debug and debug.getinfo and debug.getinfo(1, "S")
  local src = info and info.source or ""
  if src:sub(1, 1) == "@" then
    src = src:sub(2)
  end
  local dir = src:match("^(.*)[/\\][^/\\]+$")
  return dir or "."
end

local function prepend_package_path(dir)
  if not dir or dir == "" then return end
  local entry = dir .. "/?.lua;" .. dir .. "/?/init.lua;"
  if not package.path:find(entry, 1, true) then
    package.path = entry .. package.path
  end
end

local SELF_DIR = script_dir()
prepend_package_path(SELF_DIR)

local function load_acm()
  -- Ensure sibling `acm/` plugin root is on package.path so ACM's internal
  -- `require("modules.*")` calls resolve inside Pyro's plugin loader.
  local candidates = {
    SELF_DIR .. "/../acm",
    SELF_DIR .. "/../../local/acm",
    SELF_DIR .. "/../../installed/acm",
    SELF_DIR .. "/../../builtin/acm",
  }
  for _, c in ipairs(candidates) do
    local probe = io.open(c .. "/init.lua", "r")
    if probe then
      probe:close()
      prepend_package_path(c)
      break
    end
  end

  local ok, acm = pcall(require, "acm")
  if ok and type(acm) == "table" and type(acm.new) == "function" then
    return acm
  end

  -- Fallback: load acm/init.lua directly if plugin folder name differs
  for _, c in ipairs(candidates) do
    local f = c .. "/init.lua"
    local probe = io.open(f, "r")
    if probe then
      probe:close()
      prepend_package_path(c)
      local ok2, acm2 = pcall(dofile, f)
      if ok2 and type(acm2) == "table" and type(acm2.new) == "function" then
        return acm2
      end
      return nil, tostring(acm2)
    end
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
  opts = opts or {}
  if not opts.base_dir then
    opts.base_dir = SELF_DIR
  end
  return app.start(acm, opts)
end

if pyro and type(pyro.command) == "function" then
  pyro.command("danmaku:play", function()
    M.launch()
  end, "Danmaku: Play Vertical Shooter (ACM)")
end

return M
