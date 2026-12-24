local allocateId

do
  -- the last id handed out per context
  -- ids at or below a context's start are picked by hand
  local lastId = {
    textarea = 0, -- 0: the module update notice (ui.lua)
    bonus = 999, -- checkpoints: 1 to 903 (game.lua's bonusOffset, maps.lua's cap)
    ground = 999, -- 0: smol's chair
    joint = 999,
  }

  -- ids are never reused: they're integers in the packets, far from running out
  allocateId = function(context)
    local id = lastId[context] + 1
    lastId[context] = id
    return id
  end
end
