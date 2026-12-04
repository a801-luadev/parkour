-- Reads and writes the shop file's skins (data.shop.skins).
--
-- Skins are grouped by tab (a skin never changes tab: player data keeps
-- equipped skins by tab), each tab's in shop order (hidden first, then by
-- price, then id), so a load builds the shop's tab lists without sorting. The string is 11
-- columns, each ended by \1, values joined by \2:
--   counts      skins per tab, tabs 1 to ShopRW.TABS
--   ids         every skin, in that order
--   prices      every skin (-1: not sold)
--   imgs        every skin, empty for none (each value ends with \2)
--   hidden      the ids of hidden skins
--   shop_img, scale, shop_scale, x, y, so
--               id \2 value pairs, only for skins that set them
-- encode leaves defaults out (so: the tab's default object, scale and
-- shop_scale 1, x 0.5, y 0.52 except tab 4, shop_img = img).
-- A global since modules are close to the 200 locals limit.
do
  local gmatch, concat, sort = string.gmatch, table.concat, table.sort
  local tonumber, next = tonumber, next

  local SPARSE = {"shop_img", "scale", "shop_scale", "x", "y", "so"}
  ShopRW = {}

  -- the skin tabs (shop.lua's shop_tabs 1 to TABS; powers come after them)
  local TABS = 8
  ShopRW.TABS = TABS

  -- shop.lua's default_skins_by_cat: the default skin (and object) per tab
  ShopRW.DEFAULT_SO = {1, 2, 7, 28, 46, 57, 90, 34}
  local DEFAULT_SO = ShopRW.DEFAULT_SO

  -- The skins of str into items (id -> skin), reusing the tables already
  -- there; returns items, and the skins in the file's order and their count
  function ShopRW.decode(str, items)
    items = items or {}
    local cols, k = {}, 0
    for col in gmatch(str, "([^\1]*)\1") do
      k = k + 1
      cols[k] = col
    end

    local nextId, nextPrice, nextImg = gmatch(cols[2], "[^\2]+"), gmatch(cols[3], "[^\2]+"), gmatch(cols[4], "([^\2]*)\2")
    local order, n, tab = {}, 0, 0
    local id, price, img, item
    for count in gmatch(cols[1], "[^\2]+") do
      tab = tab + 1
      for _ = 1, tonumber(count) do
        id, price, img = tonumber(nextId()), tonumber(nextPrice()), nextImg()
        if img == "" then img = nil end
        item = items[id]
        if item then
          item.tab, item.price, item.img, item.hidden = tab, price, img, false
          item.shop_img, item.scale, item.shop_scale, item.x, item.y, item.so = nil, nil, nil, nil, nil, nil
        else
          item = { id = id, tab = tab, price = price, img = img, hidden = false }
          items[id] = item
        end
        n = n + 1
        order[n] = item
      end
    end

    for hid in gmatch(cols[5], "[^\2]+") do
      items[tonumber(hid)].hidden = true
    end
    for sid, value in gmatch(cols[6], "([^\2]+)\2([^\2]+)") do
      items[tonumber(sid)].shop_img = value
    end
    local key
    for index = 2, #SPARSE do
      key = SPARSE[index]
      for sid, value in gmatch(cols[5 + index], "([^\2]+)\2([^\2]+)") do
        items[tonumber(sid)][key] = tonumber(value)
      end
    end
    return items, order, n
  end

  -- hidden first (shown only to who owns them), then by price, then id
  local function byPrice(a, b)
    if (a.hidden or false) ~= (b.hidden or false) then return a.hidden == true end
    if a.price ~= b.price then return a.price < b.price end
    return a.id < b.id
  end

  -- the string for skins (any table of skins), defaults left out
  function ShopRW.encode(skins)
    local byTab = {}
    for tab = 1, TABS do byTab[tab] = {} end
    local list
    for _, item in next, skins do
      list = byTab[item.tab]
      list[#list + 1] = item
    end

    local counts, ids, prices, imgs, hidden = {}, {}, {}, {}, {}
    local sparse = {}
    for index = 1, #SPARSE do sparse[index] = {} end
    local n, h, value, s = 0, 0

    local function add(index, id, v)
      s = sparse[index]
      s[#s + 1] = id
      s[#s + 1] = v
    end

    for tab = 1, TABS do
      list = byTab[tab]
      for _, item in next, list do item.price = item.price or -1 end
      sort(list, byPrice)
      counts[tab] = #list
      for _, item in next, list do
        n = n + 1
        ids[n] = item.id
        prices[n] = item.price
        imgs[n] = item.img or ""
        if item.hidden then
          h = h + 1
          hidden[h] = item.id
        end
        value = item.shop_img
        if value and value ~= item.img then add(1, item.id, value) end
        value = item.scale
        if value and value ~= 1 then add(2, item.id, value) end
        value = item.shop_scale
        if value and value ~= 1 then add(3, item.id, value) end
        value = item.x
        if value and value ~= 0.5 then add(4, item.id, value) end
        value = item.y
        if value and (tab == 4 or value ~= 0.52) then add(5, item.id, value) end
        value = item.so
        if value and value ~= DEFAULT_SO[tab] then add(6, item.id, value) end
      end
    end

    local cols = {
      concat(counts, "\2"),
      concat(ids, "\2"),
      concat(prices, "\2"),
      n > 0 and (concat(imgs, "\2") .. "\2") or "",
      concat(hidden, "\2"),
    }
    for index = 1, #SPARSE do
      cols[5 + index] = concat(sparse[index], "\2")
    end
    return concat(cols, "\1") .. "\1"
  end
end
