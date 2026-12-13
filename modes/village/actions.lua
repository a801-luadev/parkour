-- the colour each chat line starts with
TR.style{
  npc_already_have = "<r>",
  npc_thanks = "<j>",
}

-- a currency's image on an npc's page
local function currencyImage(currency)
  return currency.npc_img or currency.img
end

-- an npc's message key, nil when it has none
-- one ending in _<first>-<last> is one of key_<first> to key_<last>
local function npcLine(message)
  if message == "" then return end
  local key, first, last = message:match("^(.-)_(%d+)%-(%d+)$")
  if key then
    return key .. "_" .. math.random(tonumber(first), tonumber(last))
  end
  return message
end

-- one shop item (see filemanagers.lua) into a page, nil when it's unknown
local function shopPage(npc, item)
  local page = {
    name = npc.name,
    left_disabled = true,
    right_amount = 1,
    right_button = "buy",
  }

  local id = item:match("^skin (%d+)$")
  if id then
    local skin = shop_skins[tonumber(id)]
    local currency = skin and shop_currencies[skin.currency or "coins"]
    if not currency or not skin.price or skin.price < 0 then return end
    page.reward = "skin"
    page.skin_id = tonumber(id)
    page.right_image = skin.shop_img or skin.img
    page.coin_type = currency.id
    page.left_image = currencyImage(currency)
    page.left_amount = skin.price
    return page
  end

  local kind, a, b, currency, price = item:match("^(%a+) (%d+)[%.x](%d+) (%S+) (%d+)$")
  currency = shop_currencies[currency]
  if not currency then return end
  a, b = tonumber(a), tonumber(b)
  page.coin_type = currency.id
  page.left_image = currencyImage(currency)
  page.left_amount = tonumber(price)

  if kind == "badge" and item:find("^badge %d+%.") then
    local badge = badges[a] and badges[a][b]
    if not badge then return end
    page.reward = "badge"
    page.badge_group = a
    page.badge_index = b
    page.right_image = badge[2]
    return page
  elseif kind == "power" and item:find("^power %d+x") then
    local power = table.findBy(shop_items[TAB.powers], "id", a)
    if not power then return end
    page.reward = "power"
    page.power_id = a
    page.right_amount = b
    page.right_image = power.img
    return page
  end
end

-- a badge group's steps share a page: each player sees the lowest step
-- above the badge they have, the top one once they have it
local function ladderPick(steps)
  return function(player)
    local file = players_file[player]
    local have = file and file.badges[steps[1].badge_group] or 0
    for i = 1, #steps do
      if steps[i].badge_index > have then
        return steps[i]
      end
    end
    return steps[#steps], "npc_already_have"
  end
end

-- the page a player sees for page (a badge step picks theirs)
local function pageFor(player, page)
  if page.pick then
    return page.pick(player)
  end
  return page
end

-- a shop npc's pages, nil when none of its items is known
function npc_builders.shop(npc)
  local slots, count, ladders = {}, 0, {}
  local page, steps

  for item in npc.items:gmatch("[^;]+") do
    page = shopPage(npc, item)
    if page then
      -- npc_sell_skin, npc_sell_badge or npc_sell_power
      page.message = "npc_sell_" .. page.reward
    end
    if page and page.reward == "badge" then
      steps = ladders[page.badge_group]
      if steps then
        steps[#steps + 1] = page
        page = nil
      else
        steps = {page}
        ladders[page.badge_group] = steps
      end
    end
    if page then
      count = count + 1
      slots[count] = page
    end
  end
  if count == 0 then return end

  for _, steps in next, ladders do
    table.sort(steps, function(a, b) return a.badge_index < b.badge_index end)
    local pick = ladderPick(steps)
    for i = 1, #steps do
      steps[i].pick = pick
    end
  end

  -- pages go round, a badge group's steps all link to its neighbours and share its number
  if count > 1 then
    local prev, nxt
    for i = 1, count do
      prev = slots[i == 1 and count or i - 1]
      nxt = slots[i == count and 1 or i + 1]
      steps = slots[i].reward == "badge" and ladders[slots[i].badge_group] or {slots[i]}
      for j = 1, #steps do
        steps[j].prev = prev
        steps[j].next = nxt
        steps[j].index = i
        steps[j].count = count
      end
    end
  end

  return slots[1]
end

-- the message greets until another page is shown, each page has its item's line
function npc_actions.shop(player, npc)
  local page, message = pageFor(player, npc.data)
  NPCInterface:show(player, page, message or npcLine(npc.message))
end

function npc_actions.chat(player, npc)
  if not checkCooldown(player, "npc_" .. npc.name, 5000) then return end
  local key = npcLine(npc.message)
  if not key then return end
  tfm.exec.chatMessage("<V>[" .. npc.name .. "]</V> <O>" .. TR.get(key, player), player)
end

onEvent("TradeNPC", function(player, shop)
  local file = players_file[player]
  if not shop or not file then return end

  -- badges: never a downgrade
  if shop.reward == 'badge' and (file.badges[shop.badge_group] or 0) >= shop.badge_index
  or shop.reward == 'skin' and file:skinOwns(shop.skin_id) then
    if NPCInterface.open[player] then
      NPCInterface:update(player, shop, "npc_already_have")
    end
    return TR.chat("npc_already_have", player)
  end

  if shop.coin_type == 0 then
    if file.coins < shop.left_amount then
      NPCInterface:update(player, shop, "insufficient_coins")
      return
    end
  else
    if file:ecGet(shop.coin_type) < shop.left_amount then
      NPCInterface:update(player, shop, "insufficient_event_coins")
      return
    end
  end

  if shop.reward == 'power' then
    if not file:powerAdd(shop.power_id, shop.right_amount) then return end
    TR.chat("npc_thanks", player)
  elseif shop.reward == 'badge' then
    file.badges[shop.badge_group] = shop.badge_index
    NewBadgeInterface:show(player, shop.badge_group, shop.badge_index)
  elseif shop.reward == 'skin' then
    if not rewardSkin(player, shop.skin_id) then return end
  else
    return
  end

  if shop.coin_type == 0 then
    file.coins = file.coins - shop.left_amount
  else
    file:ecAdd(shop.coin_type, -shop.left_amount)
  end

  savePlayerData(player)

  if NPCInterface.open[player] then
    -- a badge group's next step
    NPCInterface:update(player, (pageFor(player, shop)), "npc_thanks")
  end
end)
