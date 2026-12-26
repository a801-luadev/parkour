-- the colour each chat line starts with
TR.style{
  lemonade_welcome = "<j>",
  lemonade_found = "<v>[#] <j>",
  lemonade_toomuch = "<v>[#] <r>",
  lemonade_toomuch_lemonade = "<v>[#] <r>",
  lemonade_craft_hint = "<ROSE>",
  lemonade_reward_hint = "<ROSE>",
  lemonade_ice = "<ch>",
  lemonade_sugar = "<ch>",
  lemonade_lemon = "<ch>",
  lemonade_water = "<ch>",
}

do
  local day = tonumber(os.date("%d"))
  local month = tonumber(os.date("%m"))
  local is_lemonade_time = DEBUG.lemonade
  if is_lemonade_time == nil then
    is_lemonade_time = month == 8 or month == 9
  end

  local function isLemonadeRoom()
    local roomName = room.lowerName
    local isLemonade = string.find(roomName, "lemonade", 1, true)
    local isVillage = string.find(roomName, "village", 1, true)
    return isLemonade and not isVillage
  end

  if is_lemonade_time then
    local WAIT, COLLECT, TRADE = "wait", "collect", "trade"
    local lemonade = newEvent({
      name = "lemonade",
      every_rounds = {2, 4},
      every_minutes = {15, 35},
      ev = tonumber(os.date("%Y")) % 100 * 10000 + 930, -- end date (yymmdd), see ecSync
      state = WAIT,
    })

    local function welcome(file, target)
      if file.settings[SET.welcome] == 1 then
        TR.chat("lemonade_welcome", target)
      end
    end

    if isLemonadeRoom() then
      -- who was told where to trade lemonades
      local hint = {}
      local jug = {
        x = 571, y = 431,
        "img@198241a0cb3", -- empty
        "img@198241a1567", -- lemon
        "img@198241a22cd", -- water
        "img@198241a2d2a", -- sugar
        "img@198241a380c", -- mix
        "img@198241a4666", -- ice
      }
      -- each player's step in making a lemonade, an index of jug
      local progress = {}
      local countTA = {
        -- x, y, id, width
        [EC.lemonade] = { 650, 395, nil, 40 },
        [EC.ice] = { 817, 390 },
        [EC.sugar] = { 471, 395 },
        [EC.water] = { 791, 380 },
        [EC.lemon] = { 505, 395 },
      }
      local buttonTA = {
        -- progress, ec index, x, y, w, h, ta id
        lemon = { 1, EC.lemon, 505, 425, 25, 20 },
        water = { 2, EC.water, 793, 402, 25, 41 },
        sugar = { 3, EC.sugar, 475, 425, 20, 20 },
        mix = { 4, nil, 612, 418, 28, 27 },
        ice = { 5, EC.ice, 824, 410, 24, 34 },
        glass = { 6, nil, 704, 417, 23, 28 },
      }
      -- the stall's counters, buttons and jug, per player
      local stall = layers.new(true)

      -- counter ta ids
      for i=EC.lemonade, EC.lemon do
        countTA[i][3] = allocateId("textarea")
      end

      -- button ta ids
      for _, ta in next, buttonTA do
        ta[7] = allocateId("textarea")
      end

      local xml = [[<C><P L="1500" H="600" PKAUTHOR="Lemonade Festival"/><Z><S><S T="0" X="750" Y="545" L="1502" H="10" P="0,0,0.3,0.2,0,0,0,0" N="" m=""/><S T="12" X="748" Y="274" L="1495" H="546" P="0,0,0.3,0.2,0,0,0,0" o="324650" c="4" i="0,0,19ecc87a0f6.png"/><S T="0" X="-5" Y="263" L="11" H="568" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="4" X="517" Y="479" L="33" H="10" P="0,0,20,0.2,0,0,0,0" m=""/><S T="4" X="560" Y="479" L="34" H="10" P="0,0,20,0.2,0,0,0,0" m=""/><S T="4" X="626" Y="479" L="33" H="10" P="0,0,20,0.2,0,0,0,0" m=""/><S T="4" X="692" Y="479" L="32" H="10" P="0,0,20,0.2,0,0,0,0" m=""/><S T="4" X="769" Y="479" L="68" H="10" P="0,0,20,0.2,0,0,0,0" m=""/><S T="0" X="666" Y="310" L="269" H="48" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="16" X="256" Y="374" L="10" H="116" P="0,0,0.3,0.2,55,0,0,0" m=""/><S T="16" X="311" Y="404" L="10" H="206" P="0,0,0.3,0.2,90,0,0,0" m=""/><S T="16" X="355" Y="369" L="10" H="128" P="0,0,0.3,0.2,120,0,0,0" m=""/><S T="16" X="305" Y="331" L="10" H="20" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="4" X="1040" Y="264" L="10" H="401" P="0,0,20,0.2,0,0,0,0" m=""/><S T="0" X="1140" Y="520" L="156" H="10" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="0" X="1338" Y="520" L="153" H="10" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="0" X="1507" Y="265" L="10" H="573" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="12" X="750" Y="-40" L="1500" H="70" P="0,0,0.3,0.2,0,0,0,0" o="6A7495" N=""/><S T="4" X="331" Y="223" L="10" H="238" P="0,0,20,0.2,0,0,0,0" m=""/></S><D><P X="142" Y="519" T="68" P="0,0"/><P X="157" Y="519" T="68" P="0,0"/><P X="800" Y="-15" T="19" C="329cd2" P="0,0"/><DS X="1454" Y="524"/></D><O><O X="600" Y="-40" C="22" P="0"/></O><L/></Z></C>]]

      newMap = function()
        loadMap(xml)
      end

      local function renderJug(player)
        layers.setImage(stall, player, "jug", jug[progress[player]], "!999", jug.x, jug.y, 1, true, nil, nil, nil, true, true)
      end

      local function updateCounter(target, ecIndex)
        local ta = countTA[ecIndex]
        local file = players_file[target]
        if not ta or not file then return end
        layers.setText(stall, target, ta[3], "<vp><p align='center'><font color='#000000' size='18'>" .. file:ecGet(ecIndex), ta[1], ta[2], ta[4] or 30)
      end

      local function render(target)
        local file = players_file[target]
        if not file then return end

        welcome(file, target)

        progress[target] = 1
        renderJug(target)

        for ecIndex in next, countTA do
          updateCounter(target, ecIndex)
        end

        for kind, ta in next, buttonTA do
          layers.setText(stall, target, ta[7], "<a href='event:lemonade:" .. kind .. "'><font size='50'>  ", ta[3], ta[4], ta[5], ta[6])
        end
      end

      onEvent("NewGame", function()
        lemonade.state = TRADE
        progress = {}
        for name in next, in_room do
          render(name)
        end
        tfm.exec.setGameTime(360)
      end)

      -- the stall is drawn on the room's map, from its first NewGame
      onEvent("PlayerDataParsed", function(player)
        if lemonade.state == WAIT then return end
        render(player)
      end)

      onClick("lemonade", function(player, param)
        if review_mode then return end
        local file = players_file[player]

        local btn = param and buttonTA[param]
        local p = tfm.get.room.playerList[player]
        if not btn or not p then return end

        -- make sure it has the item
        if btn[2] and file:ecGet(btn[2]) < 1 then
          return
        end

        if progress[player] ~= btn[1] then
          return
        end

        if progress[player] == 6 then
          progress[player] = 1
          renderJug(player)

          if file:ecFull(EC.lemonade) then
            TR.chat("lemonade_toomuch_lemonade", player)
            return
          end

          -- check ingredients first
          for i=EC.ice, EC.lemon do
            if file:ecGet(i) < 1 then
              TR.chat("insufficient_event_coins", player)
              return
            end
          end

          -- make sure player receives the lemonade first
          if not file:ecAdd(EC.lemonade, 1) then return end

          -- remove 1 of each ingredient
          for i=EC.ice, EC.lemon do file:ecAdd(i, -1) end
          for i=EC.lemonade, EC.lemon do updateCounter(player, i) end
          savePlayerData(player)

          if not hint[player] then
            TR.chat("lemonade_reward_hint", player)
            hint[player] = true
          end
          return
        end

        progress[player] = progress[player] + 1
        renderJug(player)
      end)
    else
      -- who was told where to make lemonades
      local hint = {}
      local collectibles = {
        -- ec index, name, image
        { EC.ice, "ice", "img@197ed411401" },
        { EC.sugar, "sugar", "img@197ed41077c" },
        { EC.water, "water", "img@197ed410214" },
        { EC.lemon, "lemon", "img@197ed3a7e0a" },
      }

      -- item: its kind, an entry of collectibles
      local pickups = Collectibles.new({target = "!999", faded = 0.3, grab = function(player, item)
        if review_mode then return end
        local pdata = players_file[player]
        if not pdata then return end

        local ecIndex = item.kind[1]
        if pdata:ecFull(ecIndex) then
          TR.chat("lemonade_toomuch", player)
          return
        end

        pdata:ecAdd(ecIndex, 1)
        savePlayerData(player)
        TR.chat("lemonade_found", player)

        if not hint[player] then
          TR.chat("lemonade_craft_hint", player)
          hint[player] = true
        end
        return true
      end})

      local function render(target)
        local file = players_file[target]
        if not file then return end

        welcome(file, target)

        pickups:render(target)
        -- a line for each kind still to find
        local seen, kind = {}
        for i=1, #pickups.items do
          kind = pickups.items[i].kind
          if not pickups:isTaken(target, i) and not seen[kind] then
            seen[kind] = true
            TR.chat("lemonade_" .. kind[2], target)
          end
        end
      end

      onEvent("NewGame", function()
        if lemonade:due(stats_enabled) then
          lemonade.state = COLLECT

          local items, kind = {}
          for i=1, math.max(1, math.min(3, current_difficulty)) do
            kind = collectibles[math.random(1, #collectibles)]
            items[i] = {kind = kind, image = kind[3], x = math.random(50, 750), y = math.random(50, 350)}
          end
          pickups:spawn(items)

          for name in next, in_room do
            render(name)
          end
        else
          lemonade.state = WAIT
          pickups:clear()
        end
      end)

      onEvent("PlayerDataParsed", function(player)
        if lemonade.state == WAIT then return end
        render(player)
      end)
    end
  end
end
