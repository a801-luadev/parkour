-- the colour each chat line starts with
TR.style{
	shop_cart_full = "<v>[#] <r>",
}

do
	-- in a function of its own: its locals would go over the build's 200
	local function init()
		local IMG = {
			bar = "1a2b3616cbb.png", -- 800x32, the currency bar
			bg = "1a2b3617db9.png", -- 800x339: menu slots, header boxes, cards and page boxes drawn in
			menu = "1a2b3613bf1.png", -- 39x28, over the shown view's menu slot
			page = "1a2b3612892.png", -- 42x28, over the shown page's box
			buy = "1a2b3614c47.png", -- 78x129, around a card in the cart to buy
			refund = "1a2b3615c7c.png", -- 78x129, around a card in the cart to refund
		}

		-- where things are in the images (shop coordinates are from the shop's top left)
		local G = {
			bar_y = 25, -- under the game's top bar
			shop_y = 60, -- under the currency bar
			menu_y = {5, 36, 66, 97, 127, 158, 188, 218, 249, 279, 310}, -- menu slots, x 5, 39x24
			card_x = 57, card_dx = 82, card_y = {50, 174}, -- cards 78x120, 9 a row
			page_x = {}, page_y = 302, -- page boxes 40x27, prev at 57 and next at 759 (32x27)
			-- views: 1-9 the shop tabs, 0 the event coins (from the bar)
			NEW = 10, PRIZES = 11, CART = 12, EQUIPPED = 13, OWNED = 14,
			REFUND = 0.7,
			-- a 100x~15 image turned 45 degrees is ~81 across: 0.72 fits it in 60
			DIAGONAL = math.pi / 4, DIAGONAL_SCALE = 0.72,
		}
		for i=1, 15 do
			G.page_x[i] = 93 + math.floor((i - 1) * 44.43 + 0.5)
		end
		-- each card's top left on screen
		G.card = {}
		for k=1, 18 do
			G.card[k] = {G.card_x + G.card_dx * ((k - 1) % 9), G.shop_y + G.card_y[k <= 9 and 1 or 2]}
		end

		-- the menu, top to bottom: new items, event prizes, the tabs
		local menu = {G.NEW, G.PRIZES, 1, 2, 3, 4, 5, 6, 7, TAB.powers, TAB.snowball}
		local menu_slot = {[0] = 2} -- the event coins under the prizes
		local view_title = {[0] = "shop_event_coins", [G.NEW] = "shop_new", [G.PRIZES] = "shop_prizes", [G.CART] = "shop_cart", [G.EQUIPPED] = "shop_equipped", [G.OWNED] = "shop_owned"}

		local texts = {titles = {}}
		do
			-- the views' and tabs' titles: the views' keys styled, the tabs' made (chat lines name the tabs too)
			local function title(text)
				return "<font size='18' color='#f5c451'><b>" .. text
			end
			local styles = {
				-- an owned card's label
				equip = function(text)
					return "<font color='#ffffff'>" .. text .. "</font>"
				end,
				equipped = function(text)
					return "<font color='#8fe07a'><font size='10'>" .. text .. "</font></font>"
				end,
			}
			for _, key in next, view_title do
				styles[key], texts.titles[key] = title, key
			end
			-- a tester's pick: the label in pink
			texts.pick_equip = TR.derive("equip", function(text)
				return "<rose>" .. text .. "</rose>"
			end)
			texts.pick_equipped = TR.derive("equipped", function(text)
				return "<rose><font size='10'>" .. text .. "</font></rose>"
			end)
			TR.style(styles)
			for tab = 0, #shop_tabs do
				texts.titles[shop_tabs[tab]] = TR.derive(shop_tabs[tab], title)
			end
		end

		-- textarea ids and image slot names
		local TA = {card = {}}
		local SLOT = {item = {}, coin = {}, mark = {}, ec = {}}
		for _, name in next, {"title", "cart", "buttons", "menu", "pages", "bar"} do
			TA[name] = allocateId("textarea")
		end
		for i=1, 11 do
			menu_slot[menu[i]] = i
		end
		for i=1, 18 do
			TA.card[i] = allocateId("textarea")
			SLOT.item[i], SLOT.coin[i], SLOT.mark[i] = "item" .. i, "coin" .. i, "mark" .. i
		end
		for i=1, 8 do
			SLOT.ec[i] = "ec" .. i
		end

		-- links over boxes drawn in the background: spaces in a big font
		local function link(event, size, spaces)
			return "<a href='event:" .. event .. "'><font size='" .. size .. "'>" .. string.rep(" ", spaces) .. "</font></a>"
		end
		-- Several links in one textarea: tabstops place them across, and line
		-- heights down (a Verdana line is ~1.215 times its font size). Tabstops
		-- count from the text's start, 2px into the textarea.
		local static = {
			-- tick, hanger, gear, X: boxes at 651, 687, 723, 759 (31 wide);
			-- 3 spaces at size 30 are ~32px
			buttons = "<textformat tabstops='[34,70,106]'>" ..
				link("shop_confirm", 30, 3) .. "\t" .. link("shop_equipped", 30, 3) .. "\t" ..
				link("shop_settings", 30, 3) .. "\t" .. link("shop_close", 30, 3) .. "</textformat>",
			-- prev and next around the page numbers, at size 13 (7 spaces ~32px)
			prev = link("shop_prev", 13, 7),
			next = link("shop_next", 13, 7),
		}
		-- the menu: a line of link per slot; 25 makes 30.4px lines for slots
		-- 30.5px apart
		local lines = {}
		for i=1, 11 do
			lines[i] = link("shop_view:" .. menu[i], 25, 5)
		end
		static.menu = table.concat(lines, "\n")

		-- what's shown, per player (uikit/layers.lua)
		local shop_layer, bar_layer = layers.new(), layers.new()
		local setText, setImage, clearLayer = layers.setText, layers.setImage, layers.clear

		local lists = newSessionTable() -- the shown view's items, read with at() (buildList)
		local carts = newSessionTable() -- [i] = {item, tab, kind}, keys[tab * 1000000 + id] = entry
		local CART_LIMIT = 100 -- a checkout's work stays small
		local confirming = newSessionTable() -- the cart total shows the confirmation text
		local unsaved_equip = newSessionTable() -- an equip made with the shop open, saved when it closes
		local last = newSessionTable() -- view * 1000 + page when the shop closed
		-- the bar comes with the shop and with an NPC's page
		local bar_open = newSessionTable()
		local bar_seen = newSessionTable() -- the numbers the bar shows

		-- the running event's currencies (names by id, for the bar) and the
		-- currencies of the prizes view: the running event's, or every event's
		local EV
		local function eventCurrencies()
			if EV then return EV end
			local running, ev
			for name, evt in next, activeEvents do
				if evt.ev and (not ev or evt.ev < ev) then
					running, ev = name, evt.ev -- like files.lua's getEventRun
				end
			end
			EV = {names = {}, running = {}, all = {}}
			for name, currency in next, shop_currencies do
				if currency.event then
					EV.all[name] = true
					if currency.event == running then
						EV.names[#EV.names + 1] = name
						EV.running[name] = true
					end
				end
			end
			table.sort(EV.names, function(a, b) return shop_currencies[a].id < shop_currencies[b].id end)
			EV.prizes = running and EV.running or EV.all
			return EV
		end

		local function cartOf(player)
			local cart = carts[player]
			if not cart then
				cart = {_len = 0, keys = {}}
				carts[player] = cart
			end
			return cart
		end

		-- a tab's item: a power (TAB.powers) or a skin
		local function owns(file, item, tab)
			if tab == TAB.powers then return file:powerOwns(item.id) end
			return file:skinOwns(item.id)
		end

		-- a power is equipped while it has a key (powers.lua sets item.power)
		local function isEquipped(file, item, tab)
			if tab == TAB.powers then
				return file:powerOwns(item.id) and file:keySlot(item.power.slot) > 1
			end
			return file:skinIsEquipped(item.id)
		end

		local function canBuy(file, item, tab)
			return tab ~= TAB.event and not item.currency and item.price > 0 and not owns(file, item, tab)
		end

		-- bought (not a default, a tester's or an owner's skin) with coins;
		-- powers aren't refunded
		local function canRefund(file, item, tab)
			if tab == TAB.event or tab == TAB.powers or item.currency or item.price <= 0 then return false end
			return file:skinBought(item.id)
		end

		-- coins an entry gives (refunds, event coins), negative for a purchase
		local function entryValue(file, entry)
			local item = entry.item
			if entry.kind == "buy" then
				return -item.price
			elseif entry.kind == "refund" then
				return math.floor(item.price * G.REFUND)
			end
			return file:ecGet(item.id) * (item.price or 0)
		end

		-- adds an item to the cart (to buy, to refund, or all of an event coin to
		-- sell), or takes it out; nil when it can't go in
		local function toggleCart(player, file, item, tab)
			local cart = cartOf(player)
			local key = tab * 1000000 + item.id
			local entry = cart.keys[key]
			if entry then
				for index=1, cart._len do
					if cart[index] == entry then
						table.remove(cart, index)
						break
					end
				end
				cart._len = cart._len - 1
				cart.keys[key] = nil
				return true
			end

			if cart._len >= CART_LIMIT then
				TR.chat("shop_cart_full", player)
				return
			end

			local kind
			if tab == TAB.event then
				if file:ecGet(item.id) <= 0 then return end
				kind = "ec"
			elseif canRefund(file, item, tab) then
				kind = "refund"
			elseif canBuy(file, item, tab) then
				kind = "buy"
			else
				return
			end
			entry = {item = item, tab = tab, kind = kind}
			cart._len = cart._len + 1
			cart[cart._len] = entry
			cart.keys[key] = entry
			return true
		end

		-- refunds and event coins first, then purchases; saves once
		local function checkout(player, file)
			local cart = cartOf(player)
			local coins = file.coins
			-- entries that no longer apply (the item was bought or lost since) go
			local valid = {_len = 0, keys = {}}
			local entry, ok
			for index=1, cart._len do
				entry = cart[index]
				if entry.kind == "buy" then
					ok = canBuy(file, entry.item, entry.tab)
				elseif entry.kind == "refund" then
					ok = canRefund(file, entry.item, entry.tab)
				else
					ok = file:ecGet(entry.item.id) > 0
				end
				if ok then
					valid._len = valid._len + 1
					valid[valid._len] = entry
					valid.keys[entry.tab * 1000000 + entry.item.id] = entry
					coins = coins + entryValue(file, entry)
				end
			end
			carts[player] = valid
			confirming[player] = nil

			if valid._len == 0 then return end
			if coins < 0 then
				TR.chat("insufficient_coins", player)
				return
			end

			local item, value, bought
			for pass=1, 2 do
				for index=1, valid._len do
					entry = valid[index]
					item = entry.item
					value = entryValue(file, entry)
					if pass == 1 and entry.kind == "refund" then
						if file:skinTake(item.id) then
							file.coins = file.coins + value
						end
					elseif pass == 1 and entry.kind == "ec" then
						if file:ecAdd(item.id, -file:ecGet(item.id)) then
							file.coins = file.coins + value
						end
					elseif pass == 2 and entry.kind == "buy" then
						-- a refund counted above that didn't apply can't pay for it
						if file.coins + value >= 0 then
							if entry.tab == TAB.powers then
								bought = file:powerAdd(item.id, item.uses or 0)
							else
								bought = file:skinGive(item.id)
							end
							if bought then
								file.coins = file.coins + value
							end
						end
					end
				end
			end

			carts[player] = nil
			unsaved_equip[player] = nil
			savePlayerData(player)
		end

		-- equip or unequip an owned skin, or open an owned power's keys
		local function clickLabel(player, file, item, tab)
			if tab == TAB.event or not owns(file, item, tab) then return end
			if tab == TAB.powers then
				eventChatCommand(player, "powers " .. item.power.id)
				return
			end
			-- a tester's click picks or unpicks, the file's skins left as they are
			local tester, on = file:testerOn()
			if tester then
				on = file:testerPick(tab) == item.id
			else
				on = isEquipped(file, item, tab)
			end
			if on then
				file:skinUnequip(item.id)
			else
				file:skinEquip(item.id)
			end
			if not tester then
				unsaved_equip[player] = true
			end
			return true
		end

		-- hidden to everyone but who owns it (testers own everything)
		local function hidden(item)
			return item.hidden or room_skins[item.id]
		end

		local function add(list, item, tab)
			list._len = list._len + 1
			list[list._len], list.tabs[list._len] = item, tab
		end

		-- the prizes view's lists: the tabs' built-in currency skins priced in
		-- the event's coins (or any event's); built at start, neither changes
		local prize_lists
		local function prizeLists()
			if prize_lists then return prize_lists end
			prize_lists = {public = {_len = 0, tabs = {}}, hidden = {_len = 0, tabs = {}}}
			local prizes, items, all = eventCurrencies().prizes, nil, {}
			for tab=1, SKIN_TABS do
				items = shop_items[tab].prizes
				for index=1, items and #items or 0 do
					if prizes[items[index].currency] then
						all[#all + 1] = items[index]
					end
				end
			end
			-- across the tabs: the newest event (date, yyyymm) first, then by price, then the newest id
			table.sort(all, function(a, b)
				if a.date ~= b.date then return a.date > b.date end
				if a.price ~= b.price then return a.price < b.price end
				return a.id > b.id
			end)
			for index=1, #all do
				add(hidden(all[index]) and prize_lists.hidden or prize_lists.public, all[index], all[index].tab)
			end
			return prize_lists
		end

		-- a power or a skin of a tab by its id
		local function itemOf(tab, id)
			if tab == TAB.powers then
				local items = shop_items[TAB.powers]
				for index=1, items._len do
					if items[index].id == id then return items[index] end
				end
				return
			end
			local item = shop_skins[id] or file_skins[id] or room_skins[id]
			return item and item.tab == tab and item or nil
		end

		-- the file's skins the equipped and owned views list: not defaults or
		-- map count skins
		local function listedSkin(id)
			local skin = shop_skins[id] or file_skins[id] or room_skins[id]
			if skin and not skin.maps and not default_skins[id] then
				return skin
			end
		end

		-- The equipped view's list: the equipped skins by tab (each tab's in
		-- equip order). The owned view shows it with the other owned skins
		-- after it (addOwned), so both views share one list: _len is
		-- equipped (the equipped part) or owned.
		local function equippedList(file)
			local list, ids, item = {_len = 0, tabs = {}}
			for tab=1, SKIN_TABS do
				ids = file:skinEquipped(tab)
				for index=1, #ids do
					item = listedSkin(ids[index])
					if item then
						add(list, item, tab)
					end
				end
			end
			list.equipped = list._len
			return list
		end

		-- the other bought skins by tab and id, after the equipped part
		local function addOwned(file, list)
			local shown = {}
			for index=1, list.equipped do
				shown[list[index]] = true
			end
			list._len = list.equipped
			-- the ids come in order, so each tab's do too
			local by_tab, ids, item = {}, pdataFunctions.skinIds(file.skins)
			for tab=1, SKIN_TABS do
				by_tab[tab] = {}
			end
			for index=1, #ids do
				item = listedSkin(ids[index])
				if item and not shown[item] then
					by_tab[item.tab][#by_tab[item.tab] + 1] = item
				end
			end
			for tab=1, SKIN_TABS do
				for index=1, #by_tab[tab] do
					add(list, by_tab[tab][index], tab)
				end
			end
			list.owned = list._len
		end

		local function buildList(player, file, view)
			local list

			if view == G.EQUIPPED or view == G.OWNED then
				list = equippedList(file)
				if view == G.OWNED then
					addOwned(file, list)
				end
				return list
			end

			if view == G.CART then
				list = {_len = 0, tabs = {}}
				local cart = cartOf(player)
				for index=1, cart._len do
					add(list, cart[index].item, cart[index].tab)
				end
				return list
			end

			-- shop.lua's shared lists (indexShop), with the hidden ones the
			-- player owns: in a tab right after its default, in the new
			-- items first
			local shared
			if view == G.PRIZES then
				shared = prizeLists()
			elseif view == G.NEW then
				shared = shop_items.new
			else
				shared = shop_items[view]
			end
			local hidden_list, owned = shared.hidden
			for index=1, hidden_list._len do
				if owns(file, hidden_list[index], hidden_list.tabs[index]) then
					owned = owned or {_len = 0, tabs = {}}
					add(owned, hidden_list[index], hidden_list.tabs[index])
				end
			end
			local public = shared.public
			if not owned then
				return public
			end

			-- not copied: at() reads the owned ones after public's first head
			return {
				public = public, owned = owned,
				head = view <= TAB.powers and math.min(1, public._len) or 0,
				_len = public._len + owned._len,
			}
		end

		-- a list's item and its tab by index, a merged list's (buildList) too
		local function at(list, index)
			local public = list.public
			if not public then
				return list[index], list.tabs[index]
			end
			local head, owned = list.head, list.owned
			if index > head then
				if index <= head + owned._len then
					return owned[index - head], owned.tabs[index - head]
				end
				index = index - owned._len
			end
			return public[index], public.tabs[index]
		end

		local function fold(value, k_from, m_from, decimals)
			local size = math.abs(value)
			local unit, suffix
			if m_from and size >= m_from then
				unit, suffix = 1000000, "M"
			elseif k_from and size >= k_from then
				unit, suffix = 1000, "K"
			else
				return tostring(value)
			end
			local scale = 10 ^ decimals
			local text = string.format("%." .. decimals .. "f", math.floor(size / (unit / scale)) / scale)
			if decimals > 0 then
				text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
			end
			return (value < 0 and "-" or "") .. text .. suffix
		end

		-- prices and amounts on a card: K from 10K, 5 digits don't fit
		local function priceText(value)
			return fold(value, 10000, 1000000, 1)
		end

		-- what's the same for every card of a render
		local function cardContext(player, file)
			local tester = file:testerOn()
			return {
				cart = cartOf(player),
				-- testers and owners see the ids
				marked = tester or file.ownshop,
				tester = tester,
				equip = TR.get("equip", player),
				equipped = TR.get("equipped", player),
				pick_equip = tester and TR.get(texts.pick_equip, player),
				pick_equipped = tester and TR.get(texts.pick_equipped, player),
			}
		end

		local function renderCard(player, file, ctx, k, item, tab)
			local layer = shop_layer
			local x, y = G.card[k][1], G.card[k][2]
			local entry = ctx.cart.keys[tab * 1000000 + item.id]
			local owned = tab ~= TAB.event and owns(file, item, tab)

			setImage(
				layer, player, SLOT.mark[k],
				entry and (entry.kind == "buy" and IMG.buy or IMG.refund),
				":11", x, y - 4
			)
			-- a trampoline or plank without a shop image is its in-game image,
			-- 100 wide: turned 45 degrees and scaled down to fit the card's 60x60
			local scale, rotation = item.shop_scale
			if not item.shop_img and (tab == TAB.trampoline or tab == TAB.choco) then
				scale, rotation = scale or G.DIAGONAL_SCALE, -G.DIAGONAL
			end
			setImage(
				layer, player, SLOT.item[k],
				item.shop_img or item.img,
				":12", x + 39, y + 35, scale, true, rotation
			)

			-- the label
			local label, action
			if tab == TAB.event then
				-- how many event coins
				label = "x" .. file:ecGet(item.id)
			elseif owned then
				-- equip / equipped: a click equips or unequips a skin, and
				-- opens a power's keys
				-- a tester's pick in pink, and a click picks any skin
				local pick = ctx.tester and file:testerPick(tab) == item.id
				if not isEquipped(file, item, tab) then
					label, action = pick and ctx.pick_equip or ctx.equip, true
				else
					label = pick and ctx.pick_equipped or ctx.equipped
					-- not the tab's default when it's on as the tab has nothing else
					action = ctx.tester or tab == TAB.powers or not (#file:skinEquipped(tab) == 0 and default_skins_by_cat[tab] == item.id)
				end
				if action then
					label = "<a href='event:shop_label:" .. k .. "'>" .. label .. "</a>"
				end
			elseif tab == TAB.powers and item.uses then
				-- the uses a purchase gives
				label = "<j>x" .. item.uses .. "</j>"
			end
			-- testers see the id too, on the gap line
			local id = ctx.marked and "<rose>" .. item.id .. "</rose>" or " "

			-- the price: what the cart would take or give
			local currency = shop_currencies[item.currency] or shop_currencies.coins
			local value, active, align, price, refund
			local uses = tab == TAB.powers and item.uses and file:powerUses(item.id)
			if uses then
				-- how many the player has, in place of the price
				align, price = "center", priceText(uses)
			elseif entry then
				value, active = math.abs(entryValue(file, entry)), true
				refund = entry.kind == "refund"
			elseif tab == TAB.event then
				value = file:ecGet(item.id) * (item.price or 0)
				active = value > 0
			elseif item.currency then
				value = item.price
			elseif canRefund(file, item, tab) then
				value, active, refund = math.floor(item.price * G.REFUND), true, true
			elseif item.price > 0 then
				value, active = item.price, not owned
			end
			if value and value < 0 then value = nil end
			-- the price of an item not bought yet goes on the label's bar, empty then
			local up = not label and value
			setImage(
				layer, player, SLOT.coin[k],
				value and (currency.coin_img or currency.img),
				":12", x + 16, up and y + 80 or y + 105, currency.coin_scale, true
			)
			if not price then
				if not value then
					align, price = "center", "-"
				elseif active then
					-- spaces over the coin icon, a refund in orange
					align, price = "left", "<a href='event:shop_price:" .. k .. "'>     "
						.. (refund and "<font color='#F5A65B'>" .. priceText(value) .. "</font>" or priceText(value)) .. "   </a>"
				else
					align, price = "left", "     " .. priceText(value)
				end
			end

			-- one textarea: the label line (11: 13.4px) centered on its bar
			-- (y+70, 20 tall), a gap line (9: 10.9px) with a tester's id, the
			-- price line (12) centered on its bar (y+95)
			local top = "<p align='center'><font size='11' color='#ffffff'><b>" .. (label or " ") .. "</b></font></p>"
			if up then
				top = "<p align='left'><font size='12' color='#ffffff'><b>" .. price .. "</b></font></p>"
				align, price = "center", " "
			end
			setText(
				layer, player, TA.card[k],
				top ..
				"<p align='center'><font size='9'><b>" .. id .. "</b></font></p>" ..
				"<p align='" .. align .. "'><font size='12' color='#ffffff'><b>" .. price .. "</b></font></p>",
				x + 5, y + 71, 67, 50
			)
		end

		local function clearCard(player, k)
			local layer = shop_layer
			setImage(layer, player, SLOT.mark[k])
			setImage(layer, player, SLOT.item[k])
			setImage(layer, player, SLOT.coin[k])
			setText(layer, player, TA.card[k])
		end

		local function renderBar(player)
			local file = players_file[player]
			if not file then return end
			local layer, y = bar_layer, G.bar_y

			-- numbers first, the text only when one changed
			local names = eventCurrencies().names
			local marked = file.ownshop or file:testerOn()
			local seen = bar_seen[player]
			if seen and seen.coins == file.coins and seen.marked == marked then
				local index = 1
				while index <= #names and seen[index] == file:ecGet(shop_currencies[names[index]].id) do
					index = index + 1
				end
				if index > #names then return end
			end
			if not seen then
				seen = {}
				bar_seen[player] = seen
			end
			seen.coins, seen.marked = file.coins, marked
			for index=1, #names do
				seen[index] = file:ecGet(shop_currencies[names[index]].id)
			end

			setImage(layer, player, "bar", IMG.bar, ":0", 0, y)
			setImage(layer, player, "coins", shop_currencies.coins.img, ":0", 16, y + 16, nil, true)
			-- one textarea from the coin icon (x 4), all of it one link to the
			-- event coins view: the coins (in rose for owners and testers, who
			-- see everything as owned), then the event's coins, each at its
			-- icon (120 + 68 each); spaces over the icons
			local currency
			local text, tabs = {}, {}
			for index=1, math.min(#names, #SLOT.ec) do
				currency = shop_currencies[names[index]]
				setImage(layer, player, SLOT.ec[index], currency.coin_img or currency.img, ":0", 130 + 68 * (index - 1), y + 16, currency.coin_scale, true)
				tabs[index] = 114 + 68 * (index - 1)
				-- room for the digits: M only
				text[index] = "      " .. fold(file:ecGet(currency.id), nil, 1000000, 2)
			end
			local coins = fold(file.coins, nil, 1000000, 2)
			setText(
				layer, player, TA.bar,
				"<textformat tabstops='[" .. table.concat(tabs, ",") .. "]'><font size='15' color='#ffffff'><b>" ..
				"<a href='event:shop_ec'>    " .. (marked and "<rose>" .. coins .. "</rose>" or coins) ..
				(#text > 0 and "\t" .. table.concat(text, "\t") or "") .. "</a></b></font></textformat>",
				4, y + 5, 796, 24
			)
		end

		local function showBar(player)
			bar_open[player] = true
			renderBar(player)
		end

		local function hideBar(player)
			bar_open[player] = nil
			bar_seen[player] = nil
			clearLayer(bar_layer, player)
		end

		local function renderTotal(player, file, cart)
			local total
			if confirming[player] then
				total = TR.get("yes", player)
			elseif cart._len == 0 then
				total = "" -- the box stays a link to the cart view
			else
				total = 0
				for index=1, cart._len do
					total = total + entryValue(file, cart[index])
				end
				-- the cart box: K from 100K
				total = (total > 0 and "+" or "") .. fold(total, 100000, 1000000, 1)
			end
			setText(
				shop_layer, player, TA.cart,
				"<p align='right'><a href='event:shop_cart'><font size='13' color='#ffffff'><b>       " .. total .. " </b></font></a>",
				553, G.shop_y + 14, 97, 24
			)
		end

		-- a page click (same_list) keeps the view's list: only the page changes
		local function render(player, view, page, same_list)
			local file = players_file[player]
			if not file then return end
			local layer, top = shop_layer, G.shop_y

			local list = same_list and lists[player] or buildList(player, file, view)
			lists[player] = list
			local pages = math.max(1, math.ceil(list._len / 18))
			page = math.max(1, math.min(page, pages))
			ShopInterface.args[player][2] = page

			-- header
			setText(
				layer, player, TA.title,
				TR.get(texts.titles[view_title[view] or shop_tabs[view]], player),
				57, top + 12, 450, 30
			)
			local ctx = cardContext(player, file)
			renderTotal(player, file, ctx.cart)
			setText(layer, player, TA.buttons, static.buttons, 651, top + 10, 140, 30)

			-- menu
			-- its lines centered on the slots: the first (5-29) in 0-30, under a 2px margin
			setText(layer, player, TA.menu, static.menu, 3, top, 44, 336)
			local slot = menu_slot[view]
			setImage(layer, player, "menu", slot and IMG.menu, ":11", 5, top + G.menu_y[slot or 1] - 2)

			-- cards
			local first, item, tab = (page - 1) * 18
			for k=1, 18 do
				item, tab = at(list, first + k)
				if item then
					renderCard(player, file, ctx, k, item, tab)
				else
					clearCard(player, k)
				end
			end

			-- pages: up to 15 boxes, around the shown page when there are more;
			-- one textarea from the prev box (57) to the next box (759), each
			-- number centered on its box (a bold digit at 13 is ~9px)
			local from = pages > 15 and math.min(math.max(page - 7, 1), pages - 14) or 1
			local text, tabs = {static.prev}, {}
			local number, digits
			for index=1, math.min(15, pages - from + 1) do
				number = from + index - 1
				digits = number < 10 and 1 or number < 100 and 2 or 3
				tabs[index] = G.page_x[index] + 20 - math.floor(digits * 4.5 + 0.5) - 59
				text[index + 1] = "<font color='" .. (number == page and "#f5c451" or "#ffffff") .. "'>" ..
					"<a href='event:shop_page:" .. number .. "'>" .. number .. "</a></font>"
			end
			tabs[#tabs + 1] = 759 - 59
			text[#text + 1] = static.next
			setText(
				layer, player, TA.pages,
				"<textformat tabstops='[" .. table.concat(tabs, ",") .. "]'><font size='13' color='#ffffff'><b>" ..
				table.concat(text, "\t") .. "</b></font></textformat>",
				57, top + G.page_y + 4, 734, 20
			)
			setImage(layer, player, "page", IMG.page, ":11", G.page_x[page - from + 1] - 1, top + G.page_y)
		end

		local function refresh(player, slots)
			local file, list = players_file[player], lists[player]
			if not file or not list then return end
			local ctx = cardContext(player, file)
			renderTotal(player, file, ctx.cart)
			local first, item, tab = (ShopInterface.args[player][2] - 1) * 18
			for index=1, #slots do
				item, tab = at(list, first + slots[index])
				if item then
					renderCard(player, file, ctx, slots[index], item, tab)
				end
			end
		end

		ShopInterface = Window.new(function(self, player, view, page, same_list)
			if not view then
				-- reopens where it was, the new items the first time
				local saved = last[player]
				view, page = saved and math.floor(saved / 1000) or G.NEW, saved and saved % 1000 or 1
			end
			local args = self.args[player]
			if not args then
				args = {}
				self.args[player] = args
			end
			args[1], args[2] = view, page

			setImage(shop_layer, player, "bg", IMG.bg, ":10", 0, G.shop_y, 1)
			if not bar_open[player] then
				showBar(player)
			end
			render(player, view, page, same_list)
		end, function(self, player)
			if unsaved_equip[player] then
				savePlayerData(player)
				unsaved_equip[player] = nil
			end

			local args = self.args[player]
			if args[1] then
				last[player] = args[1] * 1000 + args[2]
			end
			confirming[player] = nil
			lists[player] = nil

			hideBar(player)
		end)
		ShopInterface.layer = shop_layer
		-- [player] = {view, page}
		ShopInterface.args = newSessionTable()

		-- the built-in lists, while the module loads (its init time, not a
		-- player's click): GameStart comes after every file is loaded, so
		-- events have registered and changed their items (christmas unhides
		-- a power)
		onEvent("GameStart", function()
			shop_state.indexTab(TAB.event)
			shop_state.indexTab(TAB.powers)
			prizeLists()
		end)

		onEvent("PlayerDataParsed", function(player)
			if bar_open[player] then
				-- new data: the shop stays open
				renderBar(player)
			end
		end)

		-- coins and event coins change in many places (events, quests,
		-- commands), and every change is saved: the bar is drawn when the
		-- data is (files.lua's After, once per player and event, however
		-- many changes). Tester mode isn't saved: shop.lua's commands call
		-- shop_state.barChanged.
		local function barChanged(player)
			if bar_open[player] then
				renderBar(player)
			end
		end
		shop_state.barChanged = barChanged
		-- an NPC's page opens or closes (interfaces/npc.lua), the shop is closed then
		shop_state.npcBar = function(player, open)
			if open then
				if not bar_open[player] then
					showBar(player)
				end
			elseif not ShopInterface.open[player] then
				hideBar(player)
			end
		end
		onEvent("PlayerDataUpdated", barChanged)

		onClick("shop_ec", function(player)
			if ShopInterface.open[player] then
				-- closed, the command opens it (a heavy action there)
				if not heavyAction(player) then return end
				confirming[player] = nil
				ShopInterface:update(player, 0, 1)
			else
				last[player] = 1 -- view 0, page 1
				eventChatCommand(player, "shop")
			end
		end)

		local options = {window = ShopInterface}
		local withNumber = {window = ShopInterface, number = true}
		-- the clicks that draw most of the window
		local heavy = {window = ShopInterface, heavy = true}
		local heavyNumber = {window = ShopInterface, number = true, heavy = true}

		onClick("shop_close", function(player)
			ShopInterface:remove(player)
		end, options)

		onClick("shop_cart", function(player)
			confirming[player] = nil
			ShopInterface:update(player, G.CART, 1)
		end, heavy)

		-- the equipped view, then the owned view and back: one list
		onClick("shop_equipped", function(player)
			confirming[player] = nil
			local view, list = ShopInterface.args[player][1], lists[player]
			if view == G.EQUIPPED and list then
				if not list.owned then
					addOwned(players_file[player], list)
				end
				list._len = list.owned
				ShopInterface:update(player, G.OWNED, 1, true)
			elseif view == G.OWNED and list then
				list._len = list.equipped
				ShopInterface:update(player, G.EQUIPPED, 1, true)
			else
				ShopInterface:update(player, G.EQUIPPED, 1)
			end
		end, heavy)

		onClick("shop_confirm", function(player)
			local file = players_file[player]
			if cartOf(player)._len == 0 then return end
			if confirming[player] then
				local args = ShopInterface.args[player]
				checkout(player, file)
				renderBar(player)
				ShopInterface:update(player, args[1], args[2])
			else
				-- only the cart total changes
				confirming[player] = true
				refresh(player, {})
			end
		end, heavy)

		onClick("shop_settings", function(player)
			local view = ShopInterface.args[player][1]
			local power = view >= 1 and view <= TAB.powers and shop_tab_to_power[view]
			if power then
				eventChatCommand(player, "powers " .. power)
			end
		end, options)

		onClick("shop_prev", function(player)
			local args = ShopInterface.args[player]
			if args[2] > 1 then
				ShopInterface:update(player, args[1], args[2] - 1, true)
			end
		end, heavy)

		onClick("shop_next", function(player)
			local args, list = ShopInterface.args[player], lists[player]
			if list and args[2] * 18 < list._len then
				ShopInterface:update(player, args[1], args[2] + 1, true)
			end
		end, heavy)

		onClick("shop_view", function(player, n)
			if n < 0 or n > G.OWNED then return end
			confirming[player] = nil
			ShopInterface:update(player, n, 1)
		end, heavyNumber)

		onClick("shop_page", function(player, n)
			local args = ShopInterface.args[player]
			if n == args[2] then return end
			ShopInterface:update(player, args[1], n, true)
		end, heavyNumber)

		-- a card's item, by its place on the page
		local function cardItem(player, n)
			local page, list = ShopInterface.args[player][2], lists[player]
			if not list or n < 1 or n > 18 then return end
			return at(list, (page - 1) * 18 + n)
		end

		onClick("shop_price", function(player, n)
			local item, tab = cardItem(player, n)
			if not item or not toggleCart(player, players_file[player], item, tab) then return end
			confirming[player] = nil
			-- only this card and the total: the list stays, so an item taken
			-- out in the cart view can go back in
			refresh(player, {n})
		end, withNumber)

		onClick("shop_label", function(player, n)
			local item, tab = cardItem(player, n)
			if not item then return end
			local file = players_file[player]
			local tester = file:testerOn()
			local before = tester and file:testerPick(tab)
			if not clickLabel(player, file, item, tab) then return end
			local slots, list, first = {n}, lists[player], (ShopInterface.args[player][2] - 1) * 18
			local other, other_tab
			for k=1, 18 do
				other, other_tab = at(list, first + k)
				if not other then break end
				if k ~= n and other_tab == tab and (tester and other.id == before or not tester and (default_skins[other.id] or other.maps)) then
					slots[#slots + 1] = k
				end
			end
			refresh(player, slots)
		end, withNumber)
	end
	init()
end
