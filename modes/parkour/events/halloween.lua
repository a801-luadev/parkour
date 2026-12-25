-- the colour each chat line starts with
TR.style{
  halloween_msg_1 = "<CE>",
  halloween_msg_2 = "<J>",
  halloween_msg_3 = "<CE>",
  halloween_msg_4 = "<J>",
  halloween_msg_5 = "<CE>",
  halloween_collect_hint = "<ROSE>",
  halloween_cauldron_hint = "<ROSE>",
  halloween_cauldron_top_contributor = "<ROSE>",
  halloween_cauldron_need_players = "<R>",
  halloween_cauldron_no_offerings = "<R>",
  halloween_cauldron_fizzles = "<R>",
  halloween_cauldron_ritual_begin = "<VP>",
  halloween_cauldron_ritual_end = "<VP>",
  halloween_cauldron_complete = "<VP>",
  halloween_cauldron_reward = "<BV>",
  halloween_material_limit = "<R>",
  halloween_materials_limited = "<ROSE>",
  halloween_deposits_disabled = "<R>",
  halloween_insufficient_materials = "<R>",
  halloween_potion_limit_reached = "<R>",
  halloween_all_deposits_cleared = "<VP>",
  halloween_all_materials_selected = "<VP>",
}

-- material names go inside other lines: closed
TR.style{
  halloween_bone = {"<N>", "</N>"},
  halloween_spider_silk = {"<N>", "</N>"},
  halloween_bat_wing = {"<PT>", "</PT>"},
  halloween_ghost_dust = {"<PT>", "</PT>"},
  halloween_pumpkin_seed = {"<FC>", "</FC>"},
  halloween_crystal_shard = {"<FC>", "</FC>"},
}

do
  local function is_halloween_time()
    if DEBUG.halloween then return true end
    local month = tonumber(os.date("%m"))
    local day = tonumber(os.date("%d"))
    return month == 10 and day >= 20 or month == 11 and day <= 20
  end

  if is_halloween_time() then
    local chairs = {
      "img@1a15cf3bfd0",
      "img@1a15bbd740f",
      "img@1a15bc745ba",
      "img@1a15bd92cf6",
      "img@1a15bf4b06f",
    }

    chair_img = chairs[math.random(#chairs)]
    cp_img = {
      [true] = "img@19a0879fecd", -- soulmate
      [false] = "img@19a087a2182", -- no soulmate
    }

    local WAIT, COLLECT, DEPOSIT, DISTRIBUTING = 0, 1, 2, 3

    local function HalloweenInterface(halloween)
      local cauldron = {}
      local CLEAR_ALL_BUTTON = allocateId("textarea")
      local ADD_ALL_BUTTON = allocateId("textarea")
      local READY_BUTTON = allocateId("textarea")

      local materials = halloween.materials
      local material_count = halloween.materialTypes
      local deposits = {}
      local isOpen = {}

      local cauldronTAs = {}
      local matCountTAs = {}
      local images = {}

      -- the buttons
      local function button(callback, color)
        return function(text)
          return "<p align='center'><a href='event:" .. callback .. "'><font size='12' color='" .. color .. "'><B>" .. text .. "</B></font></a>"
        end
      end
      TR.style{
        -- the ritual's time left, after its label
        halloween_ritual = function(text)
          return "<p align='center'><font size='13'><B><N>" .. string.gsub(text, "%%", "%%%%") .. ": %02d:%02d</B></font></p>"
        end,
        halloween_deposits_disabled_ui = function(text)
          return "<p align='center'><font size='12' color='#ffffff'><B>" .. text .. "</B></font></p>"
        end,
        halloween_add_all = button("cauldron_add_all", "#ffffff"),
        halloween_remove_all = button("cauldron_clear_all", "#ffffff"),
        halloween_ready = button("cauldron_ready", "#ffffff"),
        halloween_cancel = button("cauldron_ready", "#32CD32"),
      }

      for i=1, material_count do
        cauldronTAs[i] = allocateId("textarea")
        matCountTAs[i] = allocateId("textarea")
        deposits[i] = {}
      end

      function cauldron.show(player)
        local file = players_file[player]
        if not file then return end

        isOpen[player] = true

        local currentTime = os.time()
        local remaining = halloween.cauldron.endTime - currentTime
        local remainingSeconds = math.floor(remaining / 1000)
        local mm = math.floor(remainingSeconds / 60)
        local ss = remainingSeconds % 60
        local timeLabel = TR.get("halloween_ritual", player, mm, ss)
        ui.addTextArea(halloween.cauldron.labels.timerTA, timeLabel, player, 300, 25, 200, 18, 0, 0, 0, false)

        images[player] = {
          [1] = tfm.exec.addImage("199c8c59d72.png", "!10", 25, 54, player, 1, 1, 0, 1, 0, 0, true),
        }

        local count, row, col, x, y, material
        for i=1, material_count do
          material = materials[i]
          count = file:ecGet(material.ec)
          x = 90 + (i - 1) * 110
          y = 60

          images[player][1 + i] = tfm.exec.addImage(material.image, "!10", x, y, player, 1, 1, 0, 1, 0, 0, true)
          ui.addTextArea(matCountTAs[i], "<p align='center'><font color='#ffffff' size='15'><B>" .. count .. "</B></font></p>", player, x + 20, y + 2, 60, 30, 0, 0, 0, false)

          row = math.floor((i - 1) / 3)
          col = (i - 1) % 3
          x = 350 + col * 40
          y = 260 + row * 25

          images[player][1 + material_count + i] = tfm.exec.addImage(material.image, "!10", x, y, player, 0.5, 0.5, 0, 1, 0, 0, true)
          ui.addTextArea(cauldronTAs[i], "<p align='left'><font size='10'><B>0</B></font></p>", player, x + 15, y, 30, 30, 0, 0, 0, false)
        end
        local last_index = 1 + material_count * 2

        ui.addTextArea(ADD_ALL_BUTTON, TR.get("halloween_add_all", player), player, 90, 127, 120, 30, 0, 0, 0, false)
        images[player][last_index + 1] = tfm.exec.addImage("199c8c5ece8.png", "!10", 50, 100, player, 1, 1, 0, 1, 0, 0, true)

        ui.addTextArea(CLEAR_ALL_BUTTON, TR.get("halloween_remove_all", player), player, 640, 127, 120, 30, 0, 0, 0, false)
        images[player][last_index + 2] = tfm.exec.addImage("199c8c6076f.png", "!10", 600, 100, player, 1, 1, 0, 1, 0, 0, true)

        ui.addTextArea(READY_BUTTON, TR.get(halloween.cauldron.ready[player] and "halloween_cancel" or "halloween_ready", player), player, 365, 117, 80, 30, 0, 0, 0, false)
        images[player][last_index + 3] = tfm.exec.addImage("19a07dad74e.png", "!10", 332, 110, player, 1, 1, 0, 1, 0, 0, true)

        images[player]._len = last_index + 3
      end

      function cauldron.hide(player)
        isOpen[player] = nil

        ui.removeTextArea(halloween.cauldron.labels.potTA, player)
        --ui.removeTextArea(halloween.cauldron.labels.timerTA, player)

        for i=1, material_count do
          ui.removeTextArea(cauldronTAs[i], player)
        end

        ui.removeTextArea(CLEAR_ALL_BUTTON, player)
        ui.removeTextArea(ADD_ALL_BUTTON, player)
        ui.removeTextArea(READY_BUTTON, player)

        local img = images[player]
        if img then
          for i=1, img._len do
            tfm.exec.removeImage(img[i])
          end
          images[player] = nil
        end

        for i=1, material_count do
          ui.removeTextArea(matCountTAs[i], player)
        end
      end
      
      local function hasDeposits(player)
        for i=1, material_count do
          if deposits[i][player] then
            return true
          end
        end
      end

      local function hasAvailableMaterials(player)
        local file = players_file[player]
        if not file then return false end

        for i=1, material_count do
          if file:ecGet(materials[i].ec) > 0 then
            return true
          end
        end
        return false
      end

      function cauldron.clearAll(player)
        if not checkCooldown(player, "cauldron_clear", 1000) or not hasDeposits(player) then
          return
        end

        if halloween.cauldron.active then
          local remaining = halloween.cauldron.endTime - os.time()
          if math.floor(remaining / 1000) <= 10 then
            TR.chat("halloween_deposits_disabled", player)
            return
          end
        end

        halloween.cauldron.depositCount = halloween.cauldron.depositCount - 1
        if halloween.cauldron.ready[player] then
          halloween.cauldron.readyCount = halloween.cauldron.readyCount - 1
          halloween.cauldron.ready[player] = nil
        end

        for i=1, material_count do
          deposits[i][player] = nil
        end

        cauldron.updateCauldronDisplay()
        TR.chat("halloween_all_deposits_cleared", player)
      end

      function cauldron.clearAllDeposits()
        for i=1, material_count do
          deposits[i] = {}
        end
      end

      local function calculatePotionValue(_deposits)
        local total, max, amount, rarity = 0, 1200
        for i=1, material_count do
          amount = _deposits[i]
          if amount then
            rarity = materials[i].rarity
            total = total + (amount * rarity)
          end
        end
        return total * 100 / max
      end

      local function adjustDepositsForPotionLimit(currentPotion, _deposits, potionFromDeposits)
        potionFromDeposits = math.floor(potionFromDeposits)
        if potionFromDeposits < 1 then
          return
        end
        
        local maxGain = pdataFunctions.ecLimit - currentPotion
        if maxGain < 1 then
          return
        end
        
        local totalVal = 0
        for i = 1, material_count do
          if _deposits[i] then
            totalVal = totalVal + _deposits[i] * materials[i].rarity
          end
        end
        
        local refund = 0
        for i = 1, material_count do
          if _deposits[i] then
            local amt = _deposits[i]
            local r = materials[i].rarity
            local contribution = amt * r
            
            local newVal = totalVal - contribution
            local newPotions = math.floor(newVal / 12)
            local currentPotions = math.floor(totalVal / 12)
            
            if newPotions == currentPotions and newPotions >= 1 then
              totalVal = newVal
              refund = refund + amt
              _deposits[i] = nil
            elseif newPotions < currentPotions then
              local targetPotions = math.min(currentPotions, maxGain)
              local targetVal = targetPotions * 12
              local excess = totalVal - targetVal
              
              if excess > 0 then
                local toRemove = math.min(amt, math.floor(excess / r))
                if toRemove > 0 then
                  _deposits[i] = amt - toRemove
                  totalVal = totalVal - toRemove * r
                  refund = refund + toRemove
                end
              end
            end
          end
        end
        
        local finalPotions = math.floor(totalVal / 12)
        if finalPotions < 1 then
          return nil
        end
        
        return math.min(finalPotions, maxGain), refund
      end

      function cauldron.disableDeposits()
        local disabledText
        for player in next, isOpen do
          disabledText = TR.get("halloween_deposits_disabled_ui", player)
          ui.updateTextArea(ADD_ALL_BUTTON, disabledText, player)
          ui.updateTextArea(CLEAR_ALL_BUTTON, disabledText, player)
        end
      end

      function cauldron.addAll(player)
        if not checkCooldown(player, "cauldron_add", 1000) or hasDeposits(player) or not hasAvailableMaterials(player) then
          return
        end

        if halloween.cauldron.active then
          local remaining = halloween.cauldron.endTime - os.time()
          if math.floor(remaining / 1000) <= 10 then
            TR.chat("halloween_deposits_disabled", player)
            return
          end
        end
      
      local file = players_file[player]
      if not file then return end
      
        local _deposits = {}
        for i=1, material_count do
          _deposits[i] = file:ecGet(materials[i].ec)
          if _deposits[i] == 0 then _deposits[i] = nil end
        end

        local potionFromDeposits = calculatePotionValue(_deposits)
        if potionFromDeposits < 1 then
          TR.chat("halloween_insufficient_materials", player)
          return
        end

        local currentPotion = file:ecGet(EC.halloween_potion)
        local potionGain, refundAmount = adjustDepositsForPotionLimit(currentPotion, _deposits, potionFromDeposits)
        if not potionGain then
          TR.chat("halloween_potion_limit_reached", player)
          return
        end

        for i=1, material_count do
          if _deposits[i] then
            deposits[i][player] = _deposits[i]
          end
        end

        halloween.cauldron.depositCount = halloween.cauldron.depositCount + 1

        cauldron.updateCauldronDisplay()

        if refundAmount and refundAmount > 0 then
          TR.chat("halloween_materials_limited", player, potionGain)
        else
          TR.chat("halloween_all_materials_selected", player)
        end
      end

      function cauldron.updateCauldronDisplay()
        local sum
        for i=1, material_count do
          sum = 0
          for _, count in next, deposits[i] do
            sum = sum + count
          end
          ui.updateTextArea(cauldronTAs[i], "<p align='left'><font size='10'><B>" .. sum .. "</B></font></p>")
        end
      end
      
      function cauldron.getAllDeposits()
        return deposits
      end

      function cauldron.clearPlayerDeposits(player)
        for i=1, material_count do
          deposits[i][player] = nil
        end
      end

      function cauldron.hasDeposits(player)
        return hasDeposits(player)
      end

      function cauldron.isOpen(player)
        return isOpen[player]
      end

      function cauldron.updateReadyButton(player)
        if not isOpen[player] then return end
        ui.updateTextArea(READY_BUTTON, TR.get(halloween.cauldron.ready[player] and "halloween_cancel" or "halloween_ready", player), player)
      end

      return cauldron
    end

    local halloween = {
      ev = tonumber(os.date("%Y")) % 100 * 10000 + 1120, -- end date (yymmdd), see ecSync
      state = WAIT,
      materialTypes = 6,
      minPlayers = 2,
      materials = {
        { name = "halloween_bone", ec = EC.bone, rarity = 1, weight = 30, image = "199f896d411.png" },
        { name = "halloween_spider_silk", ec = EC.spider_silk, rarity = 1, weight = 25, image = "199f89752fb.png" },
        { name = "halloween_bat_wing", ec = EC.bat_wing, rarity = 2, weight = 20, image = "199f896b77a.png" },
        { name = "halloween_ghost_dust", ec = EC.ghost_dust, rarity = 2, weight = 15, image = "199f89719a6.png" },
        { name = "halloween_pumpkin_seed", ec = EC.pumpkin_seed, rarity = 3, weight = 7, image = "199f8973539.png" },
        { name = "halloween_crystal_shard", ec = EC.crystal_shard, rarity = 3, weight = 3, image = "199f896f0ea.png" },
      },
      collect = { items = {}, bonus = {}, bonus_rev = {}, images = {}, collected={} },
      cauldron = {
        active = false,
        endTime = 0,
        duration = 300000,
        ready = {},
        readyCount = 0,
        depositCount = 0,
        labels = {
          potTA = allocateId("textarea"),
          timerTA = allocateId("textarea"),
        },
      },
    }
    activeEvents.halloween = halloween
    local halloween_cauldron = HalloweenInterface(halloween)

    local function compareContribution(a, b)
      return a.value > b.value
    end

    function halloween.reset()
      halloween.rounds = math.random(2, 4)
      halloween.timestamp = os.time() + math.random(15, 30) * 60 * 1000
      halloween.state = WAIT
      halloween.cauldron.active = false
    end

    function halloween.resetForceFlags()
      halloween.forceNext = false
      halloween.forceCollect = false
      halloween.forceCauldron = false
    end

    function halloween.isCauldronAllowed()
      local roomName = room.lowerName
      local isCauldron = string.find(roomName, "cauldron", 1, true)
      local isVillage = string.find(roomName, "village", 1, true)
      return isCauldron and not isVillage
    end

    if halloween.isCauldronAllowed() then
      newMap = function()
        loadMap('<C><P PKAUTHOR="Halloween Ritual"/><Z><S><S T="12" X="400" Y="200" L="800" H="400" P="0,0,0.3,0.2,0,0,0,0" o="324650" c="4" i="0,0,199af526a9c.png"/><S T="12" X="408" Y="399" L="800" H="20" P="0,0,0.3,0.2,0,0,0,0" o="324650" m=""/><S T="12" X="359" Y="243" L="10" H="28" P="0,0,0.3,0.2,-20,0,0,0" o="324650" m=""/><S T="12" X="362" Y="322" L="10" H="28" P="0,0,0.5,0.2,20,0,0,0" o="324650" m=""/><S T="12" X="410" Y="328" L="10" H="28" P="0,0,0.3,0.2,0,0,0,0" o="324650" m=""/><S T="12" X="448" Y="323" L="10" H="32" P="0,0,0.5,0.2,-40,0,0,0" o="324650" m=""/><S T="12" X="460" Y="239" L="10" H="28" P="0,0,0.3,0.2,30,0,0,0" o="324650" m=""/><S T="13" X="380" Y="279" L="40" P="0,0,0.3,0.2,0,0,0,0" o="324650" m=""/><S T="13" X="434" Y="278" L="40" P="0,0,0.3,0.2,0,0,0,0" o="324650" m=""/><S T="13" X="406" Y="290" L="40" P="0,0,0.3,0.2,0,0,0,0" o="324650" m=""/><S T="12" X="407" Y="241" L="100" H="12" P="0,0,0.3,0,0,0,0,0" o="324650" m=""/><S T="12" X="400" Y="-5" L="1500" H="10" P="0,0,0.3,0.2,0,0,0,0" o="324650" m=""/><S T="13" X="155" Y="301" L="31" P="0,0,0.3,0.2,0,0,0,0" o="324650" m=""/><S T="13" X="631" Y="299" L="29" P="0,0,0.3,0.2,0,0,0,0" o="324650" m=""/><S T="13" X="675" Y="346" L="24" P="0,0,0.3,0.2,0,0,0,0" o="324650" m=""/><S T="12" X="223" Y="349" L="19" H="38" P="0,0,0.3,0.2,-10,0,0,0" o="324650" m=""/><S T="12" X="564" Y="323" L="19" H="38" P="0,0,0.3,0.2,10,0,0,0" o="324650" m=""/><S T="12" X="60" Y="238" L="20" H="101" P="0,0,0.3,0.2,-10,0,0,0" o="324650" m=""/></S><D><P X="428" Y="-316" T="19" C="329cd2" P="0,0"/><DS X="408" Y="225"/></D><O/><L/></Z></C>')
        ui.setMapName("Halloween Ritual")
      end
    end

    newCmd({ name = "halloween",
      rank = "admin",
      fn = function(player, args, cmd)
        local subcmd = args[1]

        if subcmd == "collect" then
          halloween.forceCollect = true
          halloween.forceNext = true
          tfm.exec.chatMessage("<J>Halloween collection phase will be forced on next map", player)

        elseif subcmd == "reset" then
          halloween.reset()
          halloween.resetForceFlags()
          tfm.exec.chatMessage("<J>Halloween event reseted.", player)

        elseif subcmd == "timer" then
        local duration = tonumber(args[2])
        if not duration or duration < 1 then
            tfm.exec.chatMessage("<R>Usage: !halloween timer <seconds>", player)
          return
        end

        if halloween.cauldron.active then
          halloween.cauldron.endTime = os.time() + (duration * 1000)
          tfm.exec.setGameTime(duration)
            tfm.exec.chatMessage("<J>Cauldron timer set to " .. duration .. " seconds.", player)
          else
            tfm.exec.chatMessage("<R>No active cauldron session!", player)
          end

        elseif subcmd == "give" then
          local targetPlayer = args[2]
          local amount = tonumber(args[3])

          if not targetPlayer or not amount then
            tfm.exec.chatMessage("<R>Usage: !halloween give <player> <amount>", player)
            return
          end

          if not in_room[targetPlayer] then
            tfm.exec.chatMessage("<R>Player not found in room!", player)
            return
          end

          local file = players_file[targetPlayer]
          if not file then
            tfm.exec.chatMessage("<R>Player data not loaded!", player)
            return
          end

          file:ecAdd(EC.halloween_potion, amount)
          savePlayerData(targetPlayer)

          tfm.exec.chatMessage("<J>Gave " .. amount .. " potions to " .. targetPlayer, player)

        elseif subcmd == "setmat" then
          local targetPlayer = args[2]

          if not targetPlayer then
            tfm.exec.chatMessage("<R>Usage: !halloween setmat <player>", player)
            return
          end

          if not in_room[targetPlayer] then
            tfm.exec.chatMessage("<R>Player not found in room!", player)
            return
          end

          local file = players_file[targetPlayer]
          if not file then
            tfm.exec.chatMessage("<R>Player data not loaded!", player)
            return
          end

          local count = tonumber(args[3]) or 99
          local index = tonumber(args[4])

          local material
          for i = 1, halloween.materialTypes do
            if not index or index == i then
              material = halloween.materials[i]
              file:ecAdd(material.ec, count)
            end
          end

          savePlayerData(targetPlayer)
          tfm.exec.chatMessage("<J>Set materials to " .. count .. " for " .. targetPlayer, player)

        elseif subcmd == "status" then
          local stateNames = {"WAIT", "COLLECT", "DEPOSIT", "DISTRIBUTING"}
          local stateName = stateNames[halloween.state + 1] or "UNKNOWN"
          local roomName = room.lowerName or room.name or "unknown"
          local isCauldronRoom = string.find(roomName, "cauldron", 1, true) ~= nil

          tfm.exec.chatMessage("<J>State: " .. stateName .. " | Room: " .. roomName .. " (Cauldron: " .. tostring(isCauldronRoom) .. ") | Rounds: " .. tostring(halloween.rounds) .. " | Active: " .. tostring(halloween.cauldron.active) .. " | Time: " .. tostring(halloween.timestamp) .. "/" .. tostring(os.time()), player)
        else
          tfm.exec.chatMessage("<J>!halloween [collect, reset, timer, give, setmat, status]", player)
      end
    end })

    local function selectMaterial(difficulty)
      local totalWeight = 0
      for i=1, halloween.materialTypes do
        local mat = halloween.materials[i]
        local weight = mat.weight
        if mat.rarity == 2 then
          weight = weight * (1 + (difficulty - 1) * 0.8)
        elseif mat.rarity == 3 then
          weight = weight * (1 + (difficulty - 1) * 1.5)
        end
        totalWeight = totalWeight + weight
      end

      local random = math.random() * totalWeight
      local current = 0
      for i=1, halloween.materialTypes do
        local mat = halloween.materials[i]
        local weight = mat.weight
        if mat.rarity == 2 then
          weight = weight * (1 + (difficulty - 1) * 0.8)
        elseif mat.rarity == 3 then
          weight = weight * (1 + (difficulty - 1) * 1.5)
        end
        current = current + weight
        if random <= current then
          return i
        end
      end
      return 1
    end

    function halloween.createCollectibles()
      local difficulty = current_difficulty or 1
      local num = 3
      local item

      for i=1, num do
        item = { x = math.random(50, 1580), y = math.random(50, 700), type = selectMaterial(difficulty) }
        halloween.collect.items[i] = item
        if not halloween.collect.bonus_rev[i] then
          halloween.collect.bonus_rev[i] = allocateId("bonus")
          halloween.collect.bonus[halloween.collect.bonus_rev[i]] = i
        end
      end
      halloween.collect.items._len = num

      local msgIndex = math.min(5, math.random(1, 5))
      TR.chat("halloween_msg_" .. msgIndex)
      TR.chat("halloween_collect_hint")
    end

    function halloween.resetRound()
      for i=1, 3 do
        halloween.collect.images[i] = {}
        halloween.collect.items[i] = {}
        halloween.collect.collected[i] = {}
      end
      halloween.state = WAIT
    end

    function halloween.initRound()
      halloween.rounds = halloween.rounds - 1

      if halloween.rounds > 0 or halloween.timestamp > os.time() then
        halloween.resetRound()
        return
      end

      halloween.reset()
      halloween.state = COLLECT
      halloween.createCollectibles()
      halloween.render()
    end

    function halloween.render(target)
      if not target then
        for name in next, in_room do
          halloween.render(name)
        end
        return
      end

      if halloween.state == COLLECT and halloween.collect.items._len then
        local item, material
        local images = halloween.collect.images
        for i=1, halloween.collect.items._len do
          item = halloween.collect.items[i]
          material = halloween.materials[item.type]
          if not halloween.collect.collected[i][target] then
            images[i][target] = tfm.exec.addImage(material.image, "!999", item.x, item.y, target, 1, 1, 0, 1, 0.5, 0.5, true)
            tfm.exec.addBonus(0, item.x, item.y, halloween.collect.bonus_rev[i], 0, false, target)
          else
            tfm.exec.addImage(material.image, "!999", item.x, item.y, target, 1, 1, 0, 0.3, 0.5, 0.5, true)
          end
        end
      end
    end

    local function startCauldronSession()
      halloween.state = DEPOSIT
      halloween.cauldron.active = true
      halloween.cauldron.endTime = os.time() + halloween.cauldron.duration
      halloween.cauldron.ready = {}
      halloween.cauldron.readyCount = 0
      halloween.cauldron.depositCount = 0
      halloween_cauldron.clearAllDeposits()
      halloween_cauldron.updateCauldronDisplay()
      tfm.exec.setGameTime(600)

      for name in next, in_room do
        halloween_cauldron.hide(name)
        halloween_cauldron.show(name)
      end

      TR.chat("halloween_cauldron_ritual_begin")
    end

    local function finalizeCauldronSession()
      if halloween.state == DISTRIBUTING then
        return
      end

      halloween.cauldron.active = false
      halloween.state = DISTRIBUTING

      local allDeposits = halloween_cauldron.getAllDeposits()
      local hasDeposits = false

      for i=1, halloween.materialTypes do
        for _, amount in next, allDeposits[i] do
          if amount > 0 then
            hasDeposits = true
            break
          end
        end
        if hasDeposits then break end
      end

      if not hasDeposits then
        TR.chat("halloween_cauldron_no_offerings")
        ui.removeTextArea(halloween.cauldron.labels.potTA)
        --ui.removeTextArea(halloween.cauldron.labels.timerTA)
        return
      end

      local maxPossibleValue = 0
      for i=1, halloween.materialTypes do
        maxPossibleValue = maxPossibleValue + (100 * halloween.materials[i].rarity)
      end

      local playerValues, remove = {}, {}
      local totalValue = 0
      local file, material

      for i=1, halloween.materialTypes do
        material = halloween.materials[i]
        for player, amount in next, allDeposits[i] do
          file = players_file[player]
          if file and in_room[player] and file:ecGet(material.ec) >= amount then
            playerValues[player] = (playerValues[player] or 0) + (amount * material.rarity)
          else
            remove[player] = true
            allDeposits[i][player] = 0
          end
        end
      end

      for player, playerValue in next, playerValues do
        if not remove[player] then
          totalValue = totalValue + playerValue
        end
      end

      for player in next, remove do
        playerValues[player] = nil
      end

      if totalValue <= 0 then
        TR.chat("halloween_cauldron_fizzles")
        return
      end

      local potionRatio = 100 / maxPossibleValue
      local totalPotion = math.floor(totalValue * potionRatio)
      local topContributors = {}
      local participants, contributionRatio, potionReward = 0
      local actualTotalPotions = 0
      local amount

      for player, playerValue in next, playerValues do
        participants = participants + 1
        file = players_file[player]
        contributionRatio = playerValue / totalValue
        potionReward = math.ceil(totalPotion * contributionRatio)

        for i=1, halloween.materialTypes do
          amount = allDeposits[i][player]
          if amount and amount > 0 and halloween.materials[i] then
            file:ecAdd(halloween.materials[i].ec, -amount)
          end
        end

        if potionReward > 0 then
          file:ecAdd(EC.halloween_potion, potionReward)
          actualTotalPotions = actualTotalPotions + potionReward
        end

        savePlayerData(player)
        TR.chat("halloween_cauldron_reward", player, potionReward, math.floor(contributionRatio * 100))

        table.insert(topContributors, {
          name = player,
          value = playerValue,
          ratio = math.floor(contributionRatio * 100),
          reward = potionReward
        })
      end

      table.sort(topContributors, compareContribution)
      TR.chat("halloween_cauldron_complete", nil, participants, actualTotalPotions)

      for i = 1, math.min(3, #topContributors) do
        local contributor = topContributors[i]
        TR.chat("halloween_cauldron_top_contributor", nil, i, contributor.name, contributor.ratio, contributor.reward)
      end

      halloween_cauldron.clearAllDeposits()

      for name in next, in_room do
        halloween_cauldron.hide(name)
      end

      ui.removeTextArea(halloween.cauldron.labels.potTA)
      TR.chat("halloween_cauldron_ritual_end")
      TR.chat("halloween_cauldron_hint")
      halloween.cauldron.endTime = os.time() + 30000
      tfm.exec.setGameTime(30)
    end

    local function updateCauldronTimer()
      local currentTime = os.time()
      local remaining = halloween.cauldron.endTime - currentTime

      if halloween.state == DEPOSIT and halloween.cauldron.active then
        if remaining <= 0 then
          finalizeCauldronSession()
          return
        end
        local remainingSeconds = math.floor(remaining / 1000)
        
        if remainingSeconds == 10 then
          if actual_player_count < halloween.minPlayers then
            TR.chat("halloween_cauldron_need_players")
            halloween.cauldron.endTime = os.time() + 300000
            tfm.exec.setGameTime(30)
            return
          end
        end
        
        if remainingSeconds <= 10 then
          halloween_cauldron.disableDeposits()
          finalizeCauldronSession()
          return
        end
        
        local mm = math.floor(remainingSeconds / 60)
        local ss = remainingSeconds % 60
        local label = string.format("<p align='center'><font size='13'><B><N>%02d:%02d", mm, ss)
        ui.updateTextArea(halloween.cauldron.labels.timerTA, label)

      elseif halloween.state == DISTRIBUTING then
        if remaining <= 0 then
          startCauldronSession()
        else
          local remainingSeconds = math.floor(remaining / 1000)
          local mm = math.floor(remainingSeconds / 60)
          local ss = remainingSeconds % 60
          local label = string.format("<p align='center'><font size='13'><B><R>%02d:%02d", mm, ss)

          ui.updateTextArea(halloween.cauldron.labels.timerTA, label)
        end
      elseif remaining <= 0 and halloween.cauldron.endTime > 0 then
        startCauldronSession()
      end
    end

    halloween.reset()
    halloween.resetForceFlags()

    onEvent("NewGame", function()
      if halloween.isCauldronAllowed() then
        startCauldronSession()
        return
      end

      local shouldRun = stats_enabled or halloween.forceNext or halloween.forceCollect or halloween.forceCauldron

      if shouldRun then
        if halloween.forceCauldron then
          halloween.state = DEPOSIT
          startCauldronSession()
          halloween.forceCauldron = false
        elseif halloween.forceCollect then
          halloween.state = COLLECT
          halloween.createCollectibles()
          halloween.render()
          halloween.forceCollect = false
        else
          halloween.initRound()
        end
        halloween.resetForceFlags()
      else
        halloween.resetRound()
      end
    end)

    onEvent("PlayerBonusGrabbed", function(player, bonus)
      if halloween.state ~= COLLECT then return end
      local cindex = halloween.collect.bonus[bonus]
      if not cindex then return end
      local item = halloween.collect.items[cindex]
      if not item then return end
      if halloween.collect.collected[cindex][player] then return end

      local pdata = players_file[player]
      if not pdata then return end

      local material = halloween.materials[item.type]

      if pdata:ecFull(material.ec) then
        TR.chat("halloween_material_limit", player)
        return
      end

      halloween.collect.collected[cindex][player] = true
      pdata:ecAdd(material.ec, 1)
      savePlayerData(player)

      local mat = halloween.materials[item.type]
      local materialName = TR.get(mat.name, player)
      TR.chat("halloween_found_material", player, materialName)

      local images = halloween.collect.images[cindex]
      if images[player] then
        tfm.exec.removeImage(images[player], true)
        tfm.exec.addImage(mat.image, "!999", item.x, item.y, player, 1, 1, 0, 0.3, 0.5, 0.5, true)
        images[player] = nil
      end
    end)

    onEvent("PlayerDataParsed", function(player, init)
      if halloween.isCauldronAllowed() then
        if halloween.cauldron.active and halloween.state == DEPOSIT then
          halloween_cauldron.hide(player)
          halloween_cauldron.show(player)
        end
        return
      end
      if halloween.state == WAIT then return end
      
      if halloween.state == COLLECT then
        TR.chat("halloween_collect_hint", player)
      end
      
      halloween.render(player)
    end)

    onEvent("NewPlayer", function(player)
      if halloween.state == COLLECT then
        local msgIndex = math.min(5, math.random(1, 5))
        TR.chat("halloween_msg_" .. msgIndex, player)
      end
    end)

    onEvent("PlayerLeft", function(player)
      for i=1, 3 do
        if halloween.collect.images[i] then
          halloween.collect.images[i][player] = nil
        end
      end

      if halloween.state == DEPOSIT and halloween.cauldron.active then
        if halloween_cauldron.hasDeposits(player) then
          halloween.cauldron.depositCount = halloween.cauldron.depositCount - 1
          if halloween.cauldron.ready[player] then
            halloween.cauldron.readyCount = halloween.cauldron.readyCount - 1
          end
        end
        halloween.cauldron.ready[player] = nil
        halloween_cauldron.clearPlayerDeposits(player)
        halloween_cauldron.updateCauldronDisplay()
      end
    end)

    -- a client can send these at any time: only while the ritual's UI is up
    local function cauldronOpen(player)
      return halloween.state == DEPOSIT and halloween.cauldron.active and halloween_cauldron.isOpen(player)
    end

    onClick("cauldron_clear_all", function(player)
      if not cauldronOpen(player) then return end
      halloween_cauldron.clearAll(player)
    end)

    onClick("cauldron_add_all", function(player)
      if not cauldronOpen(player) then return end
      halloween_cauldron.addAll(player)
    end)

    onClick("cauldron_ready", function(player)
      if not cauldronOpen(player) then return end
      if not checkCooldown(player, "cauldron_ready", 1000) then return end
      if not halloween_cauldron.hasDeposits(player) then
        return
      end
      
      if halloween.cauldron.ready[player] then
        halloween.cauldron.ready[player] = nil
        halloween.cauldron.readyCount = halloween.cauldron.readyCount - 1
        halloween_cauldron.updateReadyButton(player)
        return
      end
      
      halloween.cauldron.ready[player] = true
      halloween.cauldron.readyCount = halloween.cauldron.readyCount + 1
      halloween_cauldron.updateReadyButton(player)
      
      if halloween.cauldron.depositCount > 0 and halloween.cauldron.readyCount == halloween.cauldron.depositCount then
        local remaining = halloween.cauldron.endTime - os.time()
        if math.floor(remaining / 1000) > 15 then
          halloween.cauldron.endTime = os.time() + 15000
          tfm.exec.setGameTime(15)
        end
      end
    end)

    onEvent("Loop", function()
      if halloween.state == DEPOSIT or halloween.state == DISTRIBUTING then
        updateCauldronTimer()
      end
    end)
  end
end