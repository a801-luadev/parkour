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
  local is_lemonade_time = DEBUG.lemonade or month == 8 or month == 9

  local function isLemonadeRoom()
    local roomName = room.lowerName
    local isLemonade = string.find(roomName, "lemonade", 1, true)
    local isVillage = string.find(roomName, "village", 1, true)
    return isLemonade and not isVillage
  end

  if is_lemonade_time then
    local WAIT, COLLECT, TRADE = 0, 1, 2
    local lemonade = {
      ev = tonumber(os.date("%Y")) % 100 * 10000 + 930, -- end date (yymmdd), see ecSync
      hint = {},
      hint2 = {},
      bonus = {},
      bonus_rev = {},
      collectibles = {
        -- ec index, image
        { EC.ice, "ice", "img@197ed411401" },
        { EC.sugar, "sugar", "img@197ed41077c" },
        { EC.water, "water", "img@197ed410214" },
        { EC.lemon, "lemon", "img@197ed3a7e0a" },
      },
      jug = {
        -- ids = {},
        -- progress = {},
        x = 571, y = 431,
        "img@198241a0cb3", -- empty
        "img@198241a1567", -- lemon
        "img@198241a22cd", -- water
        "img@198241a2d2a", -- sugar
        "img@198241a380c", -- mix
        "img@198241a4666", -- ice
      },
      countTA = {
        -- x, y, id, width
        [EC.lemonade] = { 650, 395, nil, 40 },
        [EC.ice] = { 817, 390 },
        [EC.sugar] = { 471, 395 },
        [EC.water] = { 791, 380 },
        [EC.lemon] = { 505, 395 },
      },
      buttonTA = {
        -- progress, ec index, x, y, w, h, ta id
        lemon = { 1, EC.lemon, 505, 425, 25, 20 },
        water = { 2, EC.water, 793, 402, 25, 41 },
        sugar = { 3, EC.sugar, 475, 425, 20, 20 },
        mix = { 4, nil, 612, 418, 28, 27 },
        ice = { 5, EC.ice, 824, 410, 24, 34 },
        glass = { 6, nil, 704, 417, 23, 28 },
      },
      state = WAIT,
    }
    activeEvents.lemonade = lemonade

    -- counter ta ids
    for i=EC.lemonade, EC.lemon do
      lemonade.countTA[i][3] = allocateId("textarea", 40000)
    end

    -- button ta ids
    for _, ta in next, lemonade.buttonTA do
      ta[7] = allocateId("textarea", 40000)
    end

    -- bonus id for item pickups
    for i=1, 3 do
      lemonade.bonus_rev[i] = allocateId("bonus:event", 20000)
      lemonade.bonus[lemonade.bonus_rev[i]] = i
    end

    local xml = [[<C><P L="1500" H="600" PKAUTHOR="Lemonade Festival"/><Z><S><S T="0" X="750" Y="545" L="1502" H="10" P="0,0,0.3,0.2,0,0,0,0" N="" m=""/><S T="12" X="748" Y="274" L="1495" H="546" P="0,0,0.3,0.2,0,0,0,0" o="324650" c="4" i="0,0,19ecc87a0f6.png"/><S T="0" X="-5" Y="263" L="11" H="568" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="4" X="517" Y="479" L="33" H="10" P="0,0,20,0.2,0,0,0,0" m=""/><S T="4" X="560" Y="479" L="34" H="10" P="0,0,20,0.2,0,0,0,0" m=""/><S T="4" X="626" Y="479" L="33" H="10" P="0,0,20,0.2,0,0,0,0" m=""/><S T="4" X="692" Y="479" L="32" H="10" P="0,0,20,0.2,0,0,0,0" m=""/><S T="4" X="769" Y="479" L="68" H="10" P="0,0,20,0.2,0,0,0,0" m=""/><S T="0" X="666" Y="310" L="269" H="48" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="16" X="256" Y="374" L="10" H="116" P="0,0,0.3,0.2,55,0,0,0" m=""/><S T="16" X="311" Y="404" L="10" H="206" P="0,0,0.3,0.2,90,0,0,0" m=""/><S T="16" X="355" Y="369" L="10" H="128" P="0,0,0.3,0.2,120,0,0,0" m=""/><S T="16" X="305" Y="331" L="10" H="20" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="4" X="1040" Y="264" L="10" H="401" P="0,0,20,0.2,0,0,0,0" m=""/><S T="0" X="1140" Y="520" L="156" H="10" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="0" X="1338" Y="520" L="153" H="10" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="0" X="1507" Y="265" L="10" H="573" P="0,0,0.3,0.2,0,0,0,0" m=""/><S T="12" X="750" Y="-40" L="1500" H="70" P="0,0,0.3,0.2,0,0,0,0" o="6A7495" N=""/><S T="4" X="331" Y="223" L="10" H="238" P="0,0,20,0.2,0,0,0,0" m=""/></S><D><P X="142" Y="519" T="68" P="0,0"/><P X="157" Y="519" T="68" P="0,0"/><P X="800" Y="-15" T="19" C="329cd2" P="0,0"/><DS X="1454" Y="524"/></D><O><O X="600" Y="-40" C="22" P="0"/></O><L/></Z></C>]]
    lemonade.map = xml

    if isLemonadeRoom() then
      lemonade.state = TRADE

      newMap = function()
        tfm.exec.newGame(xml)
      end
    end

    function lemonade.resetWait()
      lemonade.state = WAIT
      lemonade.can_collect = nil
      lemonade.jug.ids = nil
      lemonade.jug.progress = nil
      lemonade.items = nil
    end

    function lemonade.resetRound()
      lemonade.rounds = math.random(2, 4)
      lemonade.timestamp = os.time() + math.random(15, 35) * 60 * 1000
    end

    function lemonade.reset()
      lemonade.resetWait()
      lemonade.resetRound()
    end

    function lemonade.debug(player, cmd, quantity, args)
      lemonade.rounds = 0
      lemonade.timestamp = 0
      tfm.exec.chatMessage("<J>Lemonade items will appear next round", player)
    end

    function lemonade.renderJug(player)
      local jug = lemonade.jug
      if jug.ids[player] then
        tfm.exec.removeImage(jug.ids[player], true)
      end
      jug.ids[player] = tfm.exec.addImage(
        jug[jug.progress[player]], "!999",
        jug.x, jug.y, player, 1, 1, 0, 1, 0.5, 0.5, true
      )
    end

    function lemonade.render(target)
      if not target then
        for name in next, in_room do
          lemonade.render(name)
        end
        return
      end

      local file = players_file[target]
      if not file then return end

      if file.settings[SET.welcome] == 1 then
        TR.chat("lemonade_welcome", target)
      end

      if lemonade.state == COLLECT then
        local items, item, collectible = lemonade.items
        local seen = {}
        for i=1, #items do
          item = items[i]
          collectible = lemonade.collectibles[item.i]

          if lemonade.can_collect[i][target] ~= false then
            lemonade.can_collect[i][target] = tfm.exec.addImage(collectible[3], "!999", item.x, item.y, target, 1, 1, 0, 1, 0.5, 0.5)
            tfm.exec.addBonus(0, item.x, item.y, lemonade.bonus_rev[i], 0, false, target)

            if not seen[item.i] then
              seen[item.i] = true
              TR.chat("lemonade_" .. collectible[2], target)
            end
          else
            tfm.exec.addImage(collectible[3], "!999", item.x, item.y, target, 1, 1, 0, 0.3, 0.5, 0.5)
          end
        end
      elseif lemonade.state == TRADE then
        map_name = nil
        ui.setMapName("Lemonade Festival")

        lemonade.jug.progress[target] = 1
        lemonade.renderJug(target)

        for ecIndex, ta in next, lemonade.countTA do
          ui.addTextArea(
            ta[3], "<vp><p align='center'><font color='#000000' size='18'>" .. file:ecGet(ecIndex),
            target, ta[1], ta[2], ta[4] or 30, nil, 0, 0, 0, false
          )
        end

        for kind, ta in next, lemonade.buttonTA do
          ui.addTextArea(
            ta[7], "<a href='event:lemonade_" .. kind .. "'><font size='50'>  ",
            target, ta[3], ta[4], ta[5], ta[6], 0, 0, 0, false
          )
        end
      end
    end

    function lemonade.updateCounter(target, ecIndex)
      local ta = lemonade.countTA[ecIndex]
      local file = players_file[target]
      if not ta or not file then return end
      ui.updateTextArea(ta[3], "<vp><p align='center'><font color='#000000' size='18'>" .. file:ecGet(ecIndex), target)
    end

    function lemonade.initTrade()
      lemonade.reset()
      lemonade.state = TRADE
      lemonade.jug.ids = {}
      lemonade.jug.progress = {}
      lemonade.render()
      tfm.exec.setGameTime(360)
    end

    function lemonade.initRound()
      lemonade.rounds = lemonade.rounds - 1

      if lemonade.rounds > 0 or lemonade.timestamp > os.time() then
        lemonade.resetWait()
        return
      end

      lemonade.resetRound()
      lemonade.state = COLLECT
      lemonade.can_collect = {}

      lemonade.generate(current_difficulty)

      for i=1, 3 do
        lemonade.can_collect[i] = {}
      end

      lemonade.render()
    end

    function lemonade.generate(difficulty)
      difficulty = math.max(1, math.min(3, difficulty))

      lemonade.items = {}
      for i=1, difficulty do
        lemonade.items[i] = {
          i = math.random(1, #lemonade.collectibles),
          x = math.random(50, 750),
          y = math.random(50, 350),
        }
      end
    end

    function lemonade.getCollectible(player, index)
      local item = lemonade.items[index]
      if not item then return end
      local img = lemonade.can_collect[index][player]
      if not img then return end
      local collectible = lemonade.collectibles[item.i]
      return collectible, item, img
    end

    function lemonade.collect(player, index)
      local collectible, item, img = lemonade.getCollectible(player, index)
      tfm.exec.removeImage(img, true)
      tfm.exec.addImage(collectible[3], "!999", item.x, item.y, player, 1, 1, 0, 0.3, 0.5, 0.5, true)
      lemonade.can_collect[index][player] = false
    end

    lemonade.reset()

    onEvent("NewGame", function()
      if isLemonadeRoom() then
        lemonade.initTrade()
        return
      end

      if stats_enabled then
        lemonade.initRound()
      else
        lemonade.resetWait()
      end
    end)

    onEvent("PlayerDataParsed", function(player, init)
      if lemonade.state == WAIT then return end
      lemonade.render(player)
    end)

    onEvent("PlayerBonusGrabbed", function(player, bonus)
      if lemonade.state ~= COLLECT or review_mode then return end

      local index = lemonade.bonus[bonus]
      if not index then return end

      local pdata = players_file[player]
      if not pdata then return end

      local collectible = lemonade.getCollectible(player, index)
      local ecIndex = collectible and collectible[1]
      if not ecIndex then return end

      if pdata:ecFull(ecIndex) then
        TR.chat("lemonade_toomuch", player)
        return
      end

      lemonade.collect(player, index)
      pdata:ecAdd(ecIndex, 1)
      savePlayerData(player)
      TR.chat("lemonade_found", player)

      if not lemonade.hint[player] then
        TR.chat("lemonade_craft_hint", player)
        lemonade.hint[player] = true
      end
    end)

    onEvent("TextAreaCallback", function(id, player, event)
      if lemonade.state ~= TRADE or review_mode then return end
      if event:sub(1, 9) ~= "lemonade_" then return end
      if not checkCooldown(player, "lemonadeta", 500) then return end
      local param = event:sub(10)

      local file = players_file[player]
      if not file then return end

      local btn = lemonade.buttonTA[param]
      local p = tfm.get.room.playerList[player]
      if not btn or not p or btn[7] ~= id then return end

      -- make sure it has the item
      if btn[2] and file:ecGet(btn[2]) < 1 then
        return
      end

      if lemonade.jug.progress[player] ~= btn[1] then
        return
      end

      if lemonade.jug.progress[player] == 6 then
        lemonade.jug.progress[player] = 1
        lemonade.renderJug(player)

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
        for i=EC.lemonade, EC.lemon do lemonade.updateCounter(player, i) end
        savePlayerData(player)

        if not lemonade.hint2[player] then
          TR.chat("lemonade_reward_hint", player)
          lemonade.hint2[player] = true
        end
        return
      end

      lemonade.jug.progress[player] = lemonade.jug.progress[player] + 1
      lemonade.renderJug(player)
    end)
  end
end
