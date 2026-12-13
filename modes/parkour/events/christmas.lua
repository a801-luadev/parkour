-- the colour each chat line starts with
TR.style{
  christmas_village = "<ROSE>",
  find_gift1 = "<ch>",
  find_gift2 = "<ch>",
  find_gift3 = "<ch>",
  find_gift4 = "<ch>",
  find_gift5 = "<ch>",
  found_gift1 = "<ch>",
  found_gift2 = "<ch>",
  found_gift3 = "<ch>",
  found_gift4 = "<ch>",
  found_gift5 = "<ch>",
}

do
  local day = tonumber(os.date("%d"))
  local month = tonumber(os.date("%m"))
  local is_christmas_time = DEBUG.christmas or (month == 12 and day >= 15) or (month == 1 and day <= 15)

  if is_christmas_time then
    cp_img = {
      [true] = "img@19af1ca9ec8", -- soulmate
      [false] = "img@19af1cac163", -- no soulmate
    }

    powers[12].piggies = {
      "img@19b2f18bd83", -- angry
      "img@19b2f18570e", -- crying
      "img@19b2f186f79", -- love
      "img@19b2f183ee9", -- normal
      "img@19b2f188e0b", -- glasses
      "img@19b2f18a327", -- roasted
    }
    powers[12].cooldown_img = "img@19b2f344c4d"
    powers[12].circlesPhysics = {
      type = 14,
      friction = 0.3,
      width = 10,
      height = 10,
      contactListener = true,
    }
    powers[12].crownImg = nil

    shop_skins[1].img = "18c72bad79e.png"
    shop_skins[1].shop_img = "18c72bd8ad1.png"
    shop_skins[2].img = "18c72ba3321.png"
    shop_skins[2].shop_img = "18c72bd3975.png"
    shop_skins[7].img = "18c72bb2589.png"
    shop_skins[7].shop_img = "18c72bddd28.png"
    shop_skins[28].img = "18c72bccb7c.png"
    shop_skins[28].shop_img = "18b401ac8c7.png"
    shop_skins[46].img = "18c72ba881a.png"
    shop_skins[46].shop_img = "18c72bfa272.png"

    table.findBy(shop_items[TAB.powers], "id", 2).hidden = false

    local christmas = {
      -- end date (yymmdd), see ecSync
      -- the run that starts in december ends in january of the next year
      ev = (tonumber(os.date("%Y")) % 100 + (month == 12 and 1 or 0)) * 10000 + 115,
      bonusId = allocateId("bonus:event", 20000),
      imageName = "18c73e40d6d.png",
      imageTarget = "!999",
      prizes = { 10, 50, 100, 250, 500, 750, 1000, 0 },
      chances = { 8600, 1000, 200, 139, 49, 10, 1, 1 },
    }
    activeEvents.christmas = christmas

    christmas.reset = function()
      christmas.rounds = math.random(2, 4)
      christmas.timestamp = os.time() + math.random(15, 30) * 60 * 1000
    end

    christmas.debug = function(player, cmd, quantity, args)
      christmas.rounds = 0
      christmas.timestamp = 0
      tfm.exec.chatMessage("<J>Christmas gifts will appear next round", player)
    end

    christmas.createGift = function(player)
      if not christmas.isGiftRound then
        return
      end

      if christmas.collected[player] then
        tfm.exec.addImage(
          christmas.imageName, christmas.imageTarget,
          christmas.gift_x, christmas.gift_y, player,
          1, 1, 0, 0.5, 0.5, 0.5, true
        )
        return
      end

      christmas.images[player] = tfm.exec.addImage(
        christmas.imageName, christmas.imageTarget,
        christmas.gift_x, christmas.gift_y, player,
        1, 1, 0, 1, 0.5, 0.5, true
      )
      tfm.exec.addBonus(0, christmas.gift_x, christmas.gift_y, christmas.bonusId, 0, false, player)
      TR.chat(christmas.msg, player)
    end

    christmas.resetRound = function()
      christmas.isGiftRound = false
    end

    christmas.initRound = function()
      christmas.rounds = christmas.rounds - 1

      if christmas.rounds > 0 or christmas.timestamp > os.time() then
        christmas.resetRound()
        return
      end

      christmas.isGiftRound = true
      christmas.collected = {}
      christmas.images = {}
      christmas.gift_x = math.random(50, 1580) 
      christmas.gift_y = math.random(50, 700)
      christmas.msg = "find_gift" .. math.random(1, 5)

      for player in next, in_room do
        christmas.createGift(player)
      end

      christmas.reset()
    end

    christmas.collectGift = function(player)
      if not christmas.isGiftRound or christmas.collected[player] then
        return
      end

      christmas.collected[player] = true

      local randomValue = math.random(0, 100 * 100)
      local totalChance = 0
      local prize = 0

      for i=1, #christmas.chances do
        totalChance = totalChance + christmas.chances[i]

        if randomValue <= totalChance then
          prize = christmas.prizes[i]
          break
        end
      end

      local msg = math.random(1, 5)
      if prize > 50 or prize == 0 then
        TR.chat("found_gift" .. msg, nil, player, prize)
        sendPacket(
          "common",
          packets.rooms.christmas_gift,
          room.shortName .. "\000" ..
          player .. "\000" ..
          prize .. "\000" ..
          msg
        )
      else
        TR.chat("found_gift" .. msg, player, player, prize)
      end

      tfm.exec.removeBonus(christmas.bonusId, player)
      tfm.exec.removeImage(christmas.images[player], true)
      tfm.exec.addImage(
        christmas.imageName, christmas.imageTarget,
        christmas.gift_x, christmas.gift_y, player,
        1, 1, 0, 0.5, 0.5, 0.5, true
      )

      return prize
    end

    christmas.reset()

    onEvent("NewGame", function()
      if stats_enabled then
        christmas.initRound()
      else
        christmas.resetRound()
      end
    end)

    onEvent("NewPlayer", function(player, init)
      christmas.createGift(player)
    end)

    onEvent("PlayerBonusGrabbed", function(player, bonus)
      if christmas.bonusId == bonus then
        local prize = christmas.collectGift(player)
        local pdata = players_file[player]
        if pdata and prize then
          pdata.coins = pdata.coins + prize
          pdata:ecAdd(EC.gifts, 1)
          if pdata:ecGet(EC.gifts) >= 30 then
            TR.chat("christmas_village", player)
          end
          savePlayerData(player)
        end
        return
      end
    end)
  end
end
