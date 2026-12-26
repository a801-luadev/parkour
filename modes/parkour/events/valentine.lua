-- the colour each chat line starts with
TR.style{
  valentine_msg_1 = "<ROSE>",
  valentine_msg_2 = "<ROSE>",
  valentine_msg_3 = "<ROSE>",
  valentine_kiss_hint = "<CE>",
  valentine_finish_first = "<v>[#] <r>",
  valentine_found = "<ROSE>",
  valentine_collect_hint = "<CE>",
  valentine_village_hint = "<CE>",
  valentine_material_limit = "<R>",
  valentine_welcome_craft = {"<BV><b>", "</b>"},
  valentine_materials_selected = "<VP>",
  valentine_selection_cleared = "<VP>",
  valentine_insufficient_materials = "<R>",
  valentine_ring_limit = "<R>",
  valentine_fountain_begin = "<VP>",
  valentine_fountain_end = "<VP>",
  valentine_fountain_no_offerings = "<R>",
  valentine_fountain_fizzles = "<R>",
  valentine_need_players = "<R>",
  valentine_fountain_reward = "<ROSE>",
  valentine_fountain_complete = "<VP>",
  valentine_top_contributor = "<ROSE>",
}

do
  local function is_valentine_time()
    if DEBUG.valentine ~= nil then return DEBUG.valentine end
    local month = tonumber(os.date("%m"))
    local day = tonumber(os.date("%d"))
    return month == 1 and day >= 31 or month == 2 or month == 3 and day <= 1
  end

  if is_valentine_time() then
    local WAIT, KISS, DEPOSIT, RESULT = "wait", "kiss", "deposit", "result"

    local fountain_room = string.find(room.lowerName, "valentine", 1, true) and not string.find(room.lowerName, "village", 1, true)

    -- endTime: when the session or the wait for the next one ends
    local session = { endTime = 0, ready = {}, readyCount = 0, depositCount = 0 }

    local valentine = newEvent({
      name = "valentine",
      every_rounds = {2, 4},
      every_minutes = {15, 30},
      ev = tonumber(os.date("%Y")) % 100 * 10000 + 301, -- end date (yymmdd), see ecSync
      state = WAIT,
      commands = fountain_room and {
        -- the session's time left, to see its end without waiting
        fountain = function(valentine, player, args)
          local seconds = tonumber(args[2])
          if not seconds or seconds < 1 then
            return tfm.exec.chatMessage("<R>Usage: !e fountain <seconds>", player)
          end
          if valentine.state ~= DEPOSIT then
            return tfm.exec.chatMessage("<R>No fountain session running", player)
          end
          session.endTime = os.time() + seconds * 1000
          tfm.exec.setGameTime(seconds)
          tfm.exec.chatMessage("<J>Fountain timer set to " .. seconds .. " seconds", player)
        end,
      } or nil,
    })

    local materials = {
      { name = "valentine_rose", ec = EC.rose, rarity = 1, weight = 30, image = shop_currencies.rose.img },
      { name = "valentine_ribbon", ec = EC.ribbon, rarity = 1, weight = 25, image = shop_currencies.ribbon.img },
      { name = "valentine_chocolate", ec = EC.chocolate, rarity = 2, weight = 35, image = shop_currencies.chocolate.img },
      { name = "valentine_envelope", ec = EC.envelope, rarity = 3, weight = 10, image = shop_currencies.envelope.img },
    }
    local material_count = #materials

    if fountain_room then
      -- a ring's worth in gift rarity
      local RING_COST = 12
      local MIN_PLAYERS = 2
      local SESSION_DURATION = 300000
      local RESULT_DURATION = 30000
      local BACKGROUND = "1a2b33f216a.png"
      local NPC_X, NPC_Y = 680, 249

      -- deposits[player] = {amount of each material}
      local deposits = {}

      local PANEL_X, PANEL_Y, SLOT_W, ROW_H = 7, 28, 58, 20
      local PANEL_W = SLOT_W * material_count + 8
      local BUTTON_W, BUTTON_GAP = 70, 14
      local BUTTON_Y = PANEL_Y + ROW_H + 14
      -- the boxes' colours, until the panel has art
      local STRIP_BG, BUTTON_BG, BORDER, BOX_ALPHA = 0x070707, 0x24101A, 0x6B3550, 0.75

      local STRIP = allocateId("textarea")
      local ADD_ALL_BUTTON = allocateId("textarea")
      local CLEAR_ALL_BUTTON = allocateId("textarea")
      local READY_BUTTON = allocateId("textarea")
      local countTAs = {}
      for i=1, material_count do
        countTAs[i] = allocateId("textarea")
      end

      -- halloween's button keys, with the fountain's links
      local function button(callback, color)
        return function(text)
          return "<p align='center'><a href='event:" .. callback .. "'><font size='10' color='" .. color .. "'><b>" .. text .. "</b></font></a></p>"
        end
      end
      local texts = {
        add_all = TR.derive("halloween_add_all", button("fountain_add_all", "#FFFFFF")),
        remove_all = TR.derive("halloween_remove_all", button("fountain_clear_all", "#FF9AA2")),
        ready = TR.derive("halloween_ready", button("fountain_ready", "#7EE08F")),
        cancel = TR.derive("halloween_cancel", button("fountain_ready", "#B5F2C0")),
      }

      local panel = Window.new(function(self, player)
        local file = players_file[player]
        local layer = self.layer

        -- the strip first: the counts go over it
        layers.setText(layer, player, STRIP, "", PANEL_X, PANEL_Y, PANEL_W, ROW_H, STRIP_BG, BORDER, BOX_ALPHA)

        -- once deposited, the counts are what's in the fountain
        local deposit = deposits[player]
        local material, x
        for i=1, material_count do
          material = materials[i]
          x = PANEL_X + 6 + (i - 1) * SLOT_W
          layers.setImage(layer, player, i, material.image, "~1", x, PANEL_Y + 3, 0.5, nil, nil, nil, nil, true)
          layers.setText(layer, player, countTAs[i], "<p align='left'><font size='11' color='" .. (deposit and "#FF9AA2" or "#FFFFFF") .. "'><b>x" .. (deposit and deposit[i] or file:ecGet(material.ec)) .. "</b></font></p>", x + 18, PANEL_Y + 2, SLOT_W - 20, ROW_H - 4)
        end

        layers.setText(layer, player, ADD_ALL_BUTTON, TR.get(texts.add_all, player), PANEL_X, BUTTON_Y, BUTTON_W, ROW_H, BUTTON_BG, BORDER, BOX_ALPHA)
        layers.setText(layer, player, CLEAR_ALL_BUTTON, TR.get(texts.remove_all, player), PANEL_X + BUTTON_W + BUTTON_GAP, BUTTON_Y, BUTTON_W, ROW_H, BUTTON_BG, BORDER, BOX_ALPHA)
        layers.setText(layer, player, READY_BUTTON, TR.get(session.ready[player] and texts.cancel or texts.ready, player), PANEL_X + (BUTTON_W + BUTTON_GAP) * 2, BUTTON_Y, BUTTON_W, ROW_H, BUTTON_BG, BORDER, BOX_ALPHA)
      end)
      panel.passive = true
      panel.layer = layers.new(true)

      local function showPanel(player)
        if not players_file[player] then return end
        -- still open from a session on the last map, whose new map took it away
        if panel.open[player] then
          panel:update(player)
        else
          panel:show(player)
        end
      end

      local function dropDeposit(player)
        if not deposits[player] then return end
        deposits[player] = nil
        session.depositCount = session.depositCount - 1
        if session.ready[player] then
          session.ready[player] = nil
          session.readyCount = session.readyCount - 1
        end
      end

      -- the rings a deposit makes, and its worth
      local function ringsOf(amounts)
        local total = 0
        for i=1, material_count do
          total = total + (amounts[i] or 0) * materials[i].rarity
        end
        return math.floor(total / RING_COST), total
      end

      local function addAll(player)
        local file = players_file[player]
        if not file or deposits[player] or not checkCooldown(player, "fountain_add", 1000) then return end

        local amounts = {}
        for i=1, material_count do
          amounts[i] = file:ecGet(materials[i].ec)
        end

        local rings, total = ringsOf(amounts)
        if rings < 1 then
          return TR.chat("valentine_insufficient_materials", player)
        end

        local maxGain = pdataFunctions.ecLimit - file:ecGet(EC.ring)
        if maxGain < 1 then
          return TR.chat("valentine_ring_limit", player)
        end
        rings = math.min(rings, maxGain)

        -- what the rings don't need stays with the player, cheapest first
        local needed = rings * RING_COST
        local value, remove
        for i=1, material_count do
          value = materials[i].rarity
          remove = math.min(amounts[i], math.floor((total - needed) / value))
          if remove > 0 then
            amounts[i] = amounts[i] - remove
            total = total - remove * value
          end
        end

        deposits[player] = amounts
        session.depositCount = session.depositCount + 1
        panel:update(player)
        TR.chat("valentine_materials_selected", player, rings)
      end

      local function clearAll(player)
        if not deposits[player] or not checkCooldown(player, "fountain_clear", 1000) then return end
        dropDeposit(player)
        panel:update(player)
        TR.chat("valentine_selection_cleared", player)
      end

      local function compareContribution(a, b)
        return a.points > b.points
      end

      local function startSession()
        valentine.state = DEPOSIT
        session.endTime = os.time() + SESSION_DURATION
        session.ready = {}
        session.readyCount = 0
        session.depositCount = 0
        deposits = {}
        tfm.exec.setGameTime(SESSION_DURATION / 1000)

        for name in next, in_room do
          showPanel(name)
        end

        TR.chat("valentine_fountain_begin")
      end

      -- gives each depositor their share of the rings
      -- returns whether any ring was made
      local function distribute()
        local list, count, totalPoints = {}, 0, 0
        local file, ok, points, amount

        for name, amounts in next, deposits do
          file = players_file[name]
          ok = file and in_room[name]
          points = 0

          if ok then
            for i=1, material_count do
              amount = amounts[i]
              -- spent since the deposit
              if amount > 0 and file:ecGet(materials[i].ec) < amount then
                ok = false
                break
              end
              points = points + amount * materials[i].rarity
            end
          end

          if ok and points > 0 then
            count = count + 1
            list[count] = { name = name, points = points }
            totalPoints = totalPoints + points
          end
        end

        if count == 0 then
          TR.chat("valentine_fountain_no_offerings")
          return
        end

        local totalRings = math.floor(totalPoints / RING_COST)
        if totalRings < 1 then
          TR.chat("valentine_fountain_fizzles")
          return
        end

        local given = 0
        local entry, share, reward
        for i=1, count do
          entry = list[i]
          file = players_file[entry.name]
          share = entry.points / totalPoints
          reward = math.max(0, math.min(
            math.ceil(totalRings * share),
            pdataFunctions.ecLimit - file:ecGet(EC.ring)
          ))

          for m=1, material_count do
            amount = deposits[entry.name][m]
            if amount > 0 then
              file:ecAdd(materials[m].ec, -amount)
            end
          end

          if reward > 0 then
            file:ecAdd(EC.ring, reward)
            given = given + reward
          end

          savePlayerData(entry.name)

          entry.share = math.floor(share * 100)
          entry.reward = reward
          TR.chat("valentine_fountain_reward", entry.name, reward, entry.share)
        end

        table.sort(list, compareContribution)
        TR.chat("valentine_fountain_complete", nil, count, given)

        for i=1, math.min(3, count) do
          entry = list[i]
          TR.chat("valentine_top_contributor", nil, i, entry.name, entry.share, entry.reward)
        end
        return true
      end

      local function endSession()
        valentine.state = RESULT

        if distribute() then
          TR.chat("valentine_fountain_end")
          TR.chat("valentine_village_hint")
        end

        deposits = {}
        for name in next, in_room do
          panel:remove(name)
        end
        session.endTime = os.time() + RESULT_DURATION
        tfm.exec.setGameTime(RESULT_DURATION / 1000)
      end

      local function spawnCupid(target)
        tfm.exec.addNPC("Cupid", {
          title = 432,
          look = "298;0,58_ffffff+ff7979+ff7979+ff7979+ffffff+ffffff+ffffff+ffffff+ffffff,50_ffffff+ffc1c1+ffffff+ffffff,0,53_ffffff+ffffff+ffffff+ffffff+ffffff+ffffff+ffffff+ffffff,111_ffffff+fdfdfd+ffffff+ffffff+ffffff+ffffff+ffd3d3+ffd3d3,0,84,37,0,0,0",
          x = NPC_X,
          y = NPC_Y,
          female = false,
          lookLeft = true,
        }, target)
      end

      newMap = function()
        loadMap('<C><P PKAUTHOR="♥ ' .. TR.get("valentine_event_name") .. ' ♥"/><Z><S><S T="12" X="115" Y="285" L="230" H="40" P="0,0,0.3,0.2,0,0,0,0"/><S T="12" X="685" Y="285" L="230" H="40" P="0,0,0.3,0.2,0,0,0,0"/><S T="12" X="400" Y="315" L="270" H="40" P="0,0,0.3,0.2,0,0,0,0"/><S T="12" X="400" Y="305" L="35" H="35" P="0,0,0.3,0.2,45,0,0,0"/><S T="12" X="-5" Y="200" L="10" H="800" P="0,0,0,0.2,0,0,0,0"/><S T="12" X="805" Y="200" L="10" H="800" P="0,0,0,0.2,0,0,0,0"/><S T="12" X="275" Y="280" L="11" H="39" P="0,0,0.3,0.2,0,0,0,0"/><S T="12" X="525" Y="280" L="11" H="39" P="0,0,0.3,0.2,0,0,0,0"/></S><D><P X="380" Y="527" T="19" C="329cd2" P="0,0"/><DS X="100" Y="249"/></D><O/><L/></Z></C>')
      end

      onEvent("NewGame", function()
        tfm.exec.addImage(BACKGROUND, "?1", 0, 0)
        spawnCupid()
        startSession()
      end)

      onEvent("NewPlayer", function(player, init)
        -- the room's first players get them at NewGame
        if init then return end
        tfm.exec.addImage(BACKGROUND, "?1", 0, 0, player)
        spawnCupid(player)
        TR.chat("valentine_welcome_craft", player)
      end)

      onEvent("PlayerDataParsed", function(player)
        if valentine.state == DEPOSIT then
          showPanel(player)
        end
      end)

      onEvent("PlayerLeft", function(player)
        dropDeposit(player)
      end)

      -- a client can send these at any time: only while the panel is up
      onClick("fountain_add_all", function(player)
        if valentine.state ~= DEPOSIT then return end
        addAll(player)
      end, {window = panel})

      onClick("fountain_clear_all", function(player)
        if valentine.state ~= DEPOSIT then return end
        clearAll(player)
      end, {window = panel})

      onClick("fountain_ready", function(player)
        if valentine.state ~= DEPOSIT or not deposits[player] then return end
        if not checkCooldown(player, "fountain_ready", 500) then return end

        if session.ready[player] then
          session.ready[player] = nil
          session.readyCount = session.readyCount - 1
        else
          session.ready[player] = true
          session.readyCount = session.readyCount + 1
        end
        panel:update(player)

        -- everyone who deposited is ready: 15 s left at most
        if session.readyCount == session.depositCount and session.endTime - os.time() > 15000 then
          session.endTime = os.time() + 15000
          tfm.exec.setGameTime(15)
        end
      end, {window = panel})

      onEvent("Loop", function()
        if valentine.state == DEPOSIT then
          -- it ends with 10 s left on the game's clock
          if session.endTime - os.time() > 10000 then return end

          if actual_player_count < MIN_PLAYERS then
            TR.chat("valentine_need_players")
            session.endTime = os.time() + SESSION_DURATION
            tfm.exec.setGameTime(SESSION_DURATION / 1000)
            return
          end

          endSession()
        elseif valentine.state == RESULT and session.endTime <= os.time() then
          startSession()
        end
      end)
    else
      local KISS_EMOTE = 3
      local HEART_PARTICLE = 5
      local GIFTS_PER_KISS = 3

      -- who kissed on this map
      local kissed = {}
      local msgIndex = 1

      -- each material's chance on this map, rarer ones likelier on harder maps
      local weights, totalWeight = {}, 0
      local function setWeights(difficulty)
        local weight, mat
        totalWeight = 0
        for i=1, material_count do
          mat = materials[i]
          weight = mat.weight
          if mat.rarity == 2 then
            weight = weight * (1 + (difficulty - 1) * 0.8)
          elseif mat.rarity == 3 then
            weight = weight * (1 + (difficulty - 1) * 1.5)
          end
          weights[i] = weight
          totalWeight = totalWeight + weight
        end
      end

      local function selectMaterial()
        local random = math.random() * totalWeight
        local current = 0
        for i=1, material_count do
          current = current + weights[i]
          if random <= current then
            return i
          end
        end
        return 1
      end

      local function claim(player)
        local file = players_file[player]
        if not file then return end

        kissed[player] = true

        local gained, gainedCount = {}, 0
        local index, material

        for _ = 1, GIFTS_PER_KISS do
          index = selectMaterial()
          material = materials[index]
          if file:ecAdd(material.ec, 1) then
            gained[index] = (gained[index] or 0) + 1
            gainedCount = gainedCount + 1
          end
        end

        if gainedCount == 0 then
          return TR.chat("valentine_material_limit", player)
        end

        savePlayerData(player)

        local names, count = {}, 0
        for i=1, material_count do
          if gained[i] then
            count = count + 1
            names[count] = TR.get(materials[i].name, player) .. " x" .. gained[i]
          end
        end

        TR.chat("valentine_found", player, table.concat(names, ", "))
        TR.chat("valentine_collect_hint", player)

        -- hearts over the player
        local info = room.playerList[player]
        if info then
          for i = -2, 2 do
            tfm.exec.displayParticle(HEART_PARTICLE, info.x + i * 14, info.y - 12 - (2 - math.abs(i)) * 6, 0, -1.2, 0, 0)
          end
        end
      end

      onEvent("NewGame", function()
        kissed = {}
        if valentine:due(stats_enabled) then
          valentine.state = KISS
          setWeights(math.max(1, current_difficulty or 1))
          msgIndex = math.random(1, 3)
          TR.chat("valentine_msg_" .. msgIndex)
        else
          valentine.state = WAIT
        end
      end)

      onEvent("NewPlayer", function(player)
        if valentine.state == KISS then
          TR.chat("valentine_msg_" .. msgIndex, player)
        end
      end)

      onEvent("PlayerCompleted", function(player)
        if valentine.state ~= KISS or review_mode or kissed[player] then return end
        TR.chat("valentine_kiss_hint", player)
      end)

      onEvent("EmotePlayed", function(player, emote)
        if emote ~= KISS_EMOTE or valentine.state ~= KISS then return end
        if review_mode or spec_mode[player] or kissed[player] then return end

        if not victory[player] then
          if checkCooldown(player, "valentine_kiss", 5000) then
            TR.chat("valentine_finish_first", player)
          end
          return
        end

        claim(player)
      end)
    end
  end
end
