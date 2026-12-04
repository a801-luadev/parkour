-- File migration, built with: python builder.py --migrate 261129_shop_grouped
-- The shop from file 54 (rows of 11 fields) to file 64 in ShopRW's format:
-- grouped by tab in shop order, columns, defaults left out. Drops the
-- file's copy of built-in skins (90, the default rip skin, which shop.lua
-- defines itself), and moves the snowball skins from tab 9 to 8 (powers,
-- tab 8 then, aren't in the file and became tab 9). File 54 isn't changed, so rooms on the module before
-- this keep their shop: run it before the update, which reads file 64.
-- !load reads file 54 and shows what file 64 will hold, !save writes it.
{% require-package "tech/filemanager" %}
{% require-file "modes/parkour/filemanagers.lua" %}

local function saveFile(id, data)
  system.saveFile(filemanagers[tostring(id)]:dump(data), id)
end

function shop_grouped_2611()
  local name = "261129_shop_grouped"
  local from_id, to_id = 54, 64
  -- ids shop.lua defines itself
  local built_in = {
    [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [7] = true, [28] = true,
    [34] = true, [46] = true, [57] = true, [90] = true, [213] = true, [214] = true, [215] = true,
  }
  local old_tab = {1, 2, 3, 4, 5, 6, 7, nil, 8}
  local row_pattern = "^" .. string.rep("([^\2]+)\2", 10) .. "([^\2]+)$"
  -- the shop's "new" view: skins with a greater id
  local new_after = 282
  -- file 54: ts, last_id, skins (file 64's layout before new_after)
  local manager = FileManager.new({
    type = "dictionary",
    map = {
      {
        name = "shop",
        type = "dictionary",
        map = {
          { name = "ts", type = "number" },
          { name = "last_id", type = "number" },
          { name = "skins", type = "string" },
        }
      }
    }
  }):disableValidityChecks():prepare()

  -- file 54's data with its skins in ShopRW's format, after !load
  local converted

  local function convert(data)
    local skins, count, dropped, bad = {}, 0, 0, 0
    for row in data.shop.skins:gmatch("[^\1]+") do
      local id, tab, img, price, scale, hidden, shop_img, shop_scale, x, y, so = row:match(row_pattern)
      id, tab = tonumber(id), tonumber(tab)
      -- file 54's tabs: 1-7, 9 snowball (8 was powers)
      tab = old_tab[tab]
      if not id or not tab then
        bad = bad + 1
      elseif built_in[id] then
        dropped = dropped + 1
      else
        skins[id] = {
          id = id,
          tab = tab,
          img = img ~= "." and img or nil,
          price = tonumber(price) or -1,
          scale = scale ~= "." and tonumber(scale) or nil,
          hidden = hidden ~= "0",
          shop_img = shop_img ~= "." and shop_img or nil,
          shop_scale = shop_scale ~= "." and tonumber(shop_scale) or nil,
          x = x ~= "." and tonumber(x) or nil,
          y = y ~= "." and tonumber(y) or nil,
          so = so ~= "." and tonumber(so) or nil,
        }
        count = count + 1
      end
    end
    if bad > 0 then
      tfm.exec.chatMessage("<r>" .. bad .. " malformed rows in file " .. from_id .. ", nothing to save.")
      return
    end

    local before = #data.shop.skins
    data.shop.skins = ShopRW.encode(skins)
    data.shop.new_after = new_after
    converted = data
    tfm.exec.chatMessage(string.format("Shop: %d skins (%d built-in dropped), file %d %d B -> file %d %d B, last_id %s, new_after %s.",
      count, dropped, from_id, before, to_id, #data.shop.skins, tostring(data.shop.last_id), new_after))
    tfm.exec.chatMessage("Type !save to write file " .. to_id .. ".")
  end

  function eventLoop()end

  function eventFileLoaded(fileNumber, fileData)
    if tonumber(fileNumber) == from_id then
      convert(manager:load(fileData))
    end
  end

  function eventChatCommand(playerName, command)
    if command == "load" then
      system.loadFile(from_id)
    elseif command == "save" then
      if not converted then
        tfm.exec.chatMessage("Nothing loaded, type !load first.")
        return
      end
      converted.shop.ts = os.time()
      saveFile(to_id, converted)
      tfm.exec.chatMessage("Saved file " .. to_id .. ".")
    end
  end

  tfm.exec.chatMessage("Migration " .. name .. ": type !load to read file " .. from_id .. ".")
end

shop_grouped_2611()
