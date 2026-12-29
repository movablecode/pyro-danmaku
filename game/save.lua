-- Highscore persistence adapter over ACM save (or pyro.fs fallback).
-- Fail-open: returns defaults when save file is missing or unreadable.

local M = {}

local function default_data()
  return {
    version = 1,
    high_scores = {},
    settings = { bgm_vol = 0.65, sfx_vol = 0.80 },
  }
end

local function encode_lua_table(t)
  local parts = { "return {\n  version = " .. tostring(t.version or 1) .. ",\n  high_scores = {\n" }
  for _, row in ipairs(t.high_scores or {}) do
    local name = tostring(row.name or "PILOT"):gsub('"', '\\"')
    parts[#parts + 1] = string.format(
      '    { name = "%s", score = %d, stage = "%s" },\n',
      name,
      math.floor(row.score or 0),
      tostring(row.stage or "stage1")
    )
  end
  parts[#parts + 1] = "  },\n}\n"
  return table.concat(parts)
end

function M.new(acm_save, path, max_entries)
  local s = {
    acm_save = acm_save,
    path = path or "save.json",
    max_entries = max_entries or 10,
    data = default_data(),
  }

  function s:load()
    if self.acm_save and self.acm_save.load then
      local ok, loaded = pcall(self.acm_save.load, self.path)
      if ok and type(loaded) == "table" then
        self.data = loaded
        self.data.high_scores = self.data.high_scores or {}
        return self.data
      end
    end
    if pyro and pyro.fs and pyro.fs.read then
      local ok, raw = pcall(pyro.fs.read, self.path)
      if ok and type(raw) == "string" and #raw > 0 then
        local fn = load or loadstring
        if fn then
          local chunk = fn(raw)
          if chunk then
            local ok2, tbl = pcall(chunk)
            if ok2 and type(tbl) == "table" then
              self.data = tbl
              self.data.high_scores = self.data.high_scores or {}
              return self.data
            end
          end
        end
      end
    end
    self.data = default_data()
    return self.data
  end

  function s:submit(name, score, stage)
    score = math.floor(score or 0)
    self.data.high_scores = self.data.high_scores or {}
    local entry = { name = name or "PILOT", score = score, stage = stage or "stage1" }
    self.data.high_scores[#self.data.high_scores + 1] = entry
    table.sort(self.data.high_scores, function(a, b)
      return (a.score or 0) > (b.score or 0)
    end)
    local rank = nil
    for i, row in ipairs(self.data.high_scores) do
      if row == entry then
        rank = i
        break
      end
    end
    while #self.data.high_scores > self.max_entries do
      self.data.high_scores[#self.data.high_scores] = nil
    end
    local is_best = (rank == 1 and score > 0)
    self:flush()
    return is_best, (rank and rank <= self.max_entries) and rank or nil
  end

  function s:top_score()
    local first = self.data.high_scores and self.data.high_scores[1]
    return first and first.score or 0
  end

  function s:flush()
    if self.acm_save and self.acm_save.save then
      local ok = pcall(self.acm_save.save, self.path, self.data)
      if ok then return true end
    end
    if pyro and pyro.fs and pyro.fs.write then
      local ok = pcall(pyro.fs.write, self.path, encode_lua_table(self.data))
      return ok
    end
    return false
  end

  return s
end

return M
