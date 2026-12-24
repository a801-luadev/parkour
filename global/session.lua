do
  local sessions = {}
  local indexMap = {}

  function newSessionTable()
    local tbl = {}
    local index = 1 + #sessions
    indexMap[tbl] = index
    sessions[index] = tbl
    return tbl
  end

  function clearSessionTable(tbl)
    local index = indexMap[tbl]
    if not index then
      error("clearSessionTable received an invalid table")
    end

    local new = {}
    indexMap[tbl] = nil
    indexMap[new] = index
    sessions[index] = new
    return new
  end

  onEvent("PlayerLeft", function(player)
    for i=1, #sessions do
      sessions[i][player] = nil
    end
  end)
end
