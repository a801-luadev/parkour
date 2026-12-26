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
  local is_christmas_time = DEBUG.christmas
  if is_christmas_time == nil then
    is_christmas_time = (month == 12 and day >= 15) or (month == 1 and day <= 15)
  end

  if is_christmas_time then
    cp_img = {
      [true] = "1a2b35b7532.png", -- soulmate
      [false] = "1a2b35b8558.png", -- no soulmate
    }

    powers[12].piggies = {
      "1a2b35be6b3.png", -- angry
      "1a2b35ba5f3.png", -- crying
      "1a2b35bb6a9.png", -- love
      "1a2b35b9588.png", -- normal
      "1a2b35bc65d.png", -- glasses
      "1a2b35bd714.png", -- roasted
    }
    powers[12].cooldown_img = "1a2b35bf654.png"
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

    local christmas = newEvent({
      name = "christmas",
      every_rounds = {2, 4},
      every_minutes = {15, 30},
      -- end date (yymmdd), see ecSync
      -- the run that starts in december ends in january of the next year
      ev = (tonumber(os.date("%Y")) % 100 + (month == 12 and 1 or 0)) * 10000 + 115,
      prizes = { 10, 50, 100, 250, 500, 750, 1000, 0 },
      chances = { 8600, 1000, 200, 139, 49, 10, 1, 1 },
    })

    local function openGift(player)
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

      local pdata = players_file[player]
      if pdata then
        pdata.coins = pdata.coins + prize
        pdata:ecAdd(EC.gifts, 1)
        if pdata:ecGet(EC.gifts) >= 30 then
          TR.chat("christmas_village", player)
        end
        savePlayerData(player)
      end
      return true
    end

    local gift = Collectibles.new({target = "!999", faded = 0.5, grab = openGift})

    local function showGift(player)
      gift:render(player)
      if gift.items[1] and not gift:isTaken(player, 1) then
        TR.chat(christmas.msg, player)
      end
    end

    onEvent("NewGame", function()
      if not christmas:due(stats_enabled) then
        gift:clear()
        return
      end

      local x, y = math.random(50, 1580), math.random(50, 700)
      christmas.msg = "find_gift" .. math.random(1, 5)
      gift:spawn({{x = x, y = y, image = "18c73e40d6d.png"}})
      for player in next, in_room do
        showGift(player)
      end
    end)

    onEvent("NewPlayer", function(player, init)
      showGift(player)
    end)
  end
end
