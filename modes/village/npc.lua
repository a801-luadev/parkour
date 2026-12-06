local parkour_npc
local npc_actions = {}
-- builds an npc's action data at load (shops' pages), nil when it can't
local npc_builders = {}

-- whether an npc's when (see filemanagers.lua) shows it now
local function isShown(when)
  if when == "always" then return true end
  local event = when:match("^event (.+)$")
  if event then return activeEvents[event] ~= nil end

  local from, to = when:match("^(%d+)%-(%d+)$")
  if not from or #from ~= #to then return false end
  local today = tonumber(os.date("%m")) * 100 + tonumber(os.date("%d"))
  if #from == 6 then -- YYMMDD-YYMMDD
    today = tonumber(os.date("%Y")) % 100 * 10000 + today
  elseif #from ~= 4 then -- MMDD-MMDD, may wrap the new year
    return false
  end
  from, to = tonumber(from), tonumber(to)
  if from > to then
    return today >= from or today <= to
  end
  return today >= from and today <= to
end

onEvent("NewPlayer", function(player, init)
  if init then return end
  if not parkour_npc then return end

  for name, npc in next, parkour_npc do
    if npc.active then
      tfm.exec.addNPC(name, npc, player)
    end
  end
end)

onEvent("GameDataLoaded", function(data)
	if data.ranks then -- init file loaded
    if parkour_npc then return end
    scheduleFile("npc")
    return
	end

	if data.npc then
		parkour_npc = data.npc

    local x, y, title, female, look, build
    for name, npc in next, parkour_npc do
      npc.active = isShown(npc.when)

      if npc.active then
        x, y, title, female, look = npc.body:match("^([^;]*);([^;]*);([^;]*);([^;]*);(.*)$")
        npc.name = name
        npc.x = tonumber(x)
        npc.y = tonumber(y)
        npc.title = tonumber(title)
        npc.female = female == "1"
        npc.look = look
        npc.lookAtPlayer = true
        npc.interactive = true

        build = npc_builders[npc.action]
        if build then
          npc.data = build(npc)
          npc.active = npc.data ~= nil
        end
        npc.active = npc.active and npc.x ~= nil and npc_actions[npc.action] ~= nil

        if npc.active then
          tfm.exec.addNPC(name, npc)
        end
      end
    end
	end
end)

onEvent("TalkToNPC", function(player, name)
  if not parkour_npc then return end
  local npc = parkour_npc[name]
  if not npc or not npc.active then return end
  npc_actions[npc.action](player, npc)
end)

newCmd({ name = "pos",
	fn = function(player)
    local info = room.playerList[player]
    if not info then return end
		sendChatFmt("%s;%s", player, info.x, info.y)
	end })
