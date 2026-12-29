-- Highscore persistence adapter over pyro-acm's `storage` (`modules/save.lua`).
-- Fail-open: returns defaults when save file is missing or unreadable.

local M = {}

function M.new(storage, path, max_entries)
  local s = {
    storage = storage,
    path = path or "save.json",
    max_entries = max_entries or 10,
    data = { version = 1, high_scores = {}, highscores = {} },
  }

  local function sync_alias()
    local list = s.storage and s.storage.highscores and s.storage.highscores() or (s.data.highscores or {})
    s.data.highscores = list
    s.data.high_scores = list
  end

  function s:load()
    if self.storage and self.storage.load then
      local data = self.storage.load()
      if type(data) == "table" then
        self.data = data
      end
      sync_alias()
      return self.data
    end
    sync_alias()
    return self.data
  end

  function s:submit(name, score, stage)
    score = math.floor(score or 0)
    if self.storage and self.storage.submit_score then
      local is_ranked, rank = self.storage.submit_score(name or "PILOT", score, stage or "stage1", os.date("%Y-%m-%d"))
      sync_alias()
      self:flush()
      local is_best = (rank == 1 and score > 0)
      return is_best, is_ranked and rank or nil
    end
    local entry = { name = name or "PILOT", score = score, stage = stage or "stage1" }
    local list = self.data.highscores
    list[#list + 1] = entry
    table.sort(list, function(a, b) return (a.score or 0) > (b.score or 0) end)
    while #list > self.max_entries do list[#list] = nil end
    local rank = nil
    for i, row in ipairs(list) do
      if row == entry then rank = i; break end
    end
    sync_alias()
    return (rank == 1 and score > 0), rank
  end

  function s:top_score()
    sync_alias()
    local first = self.data.highscores and self.data.highscores[1]
    return first and first.score or 0
  end

  function s:flush()
    if self.storage and self.storage.flush then
      local ok = self.storage.flush()
      return ok
    end
    return false
  end

  return s
end

return M
