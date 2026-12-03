local default_skins_by_cat = {1, 2, 7, 28, 46, 57, 90, 1, 34}
local default_skins = {}

do
	for i=1, #default_skins_by_cat do
		default_skins[default_skins_by_cat[i]] = true
	end
end

local function findValueTbl(arr, key, val)
	for i=1, #arr do
		if arr[i][key] == val then
			return arr[i]
		end
	end
end

-- items here are reused in event tab of shop_items, ids are indices
-- event: the activeEvents name whose currency it is (the shop's currency bar, prizes)
local shop_currencies = {
	coins = {
		img = "18b2a0bc298.png",
		id = 0,
	},
	-- Christmas
	gifts = {
		coin_scale = 0.5,
		price = 1,
		img = "18c73e40d6d.png",
		id = 1,
		event = "christmas",
	},
	-- Lemonade
	lemonade = {
		coin_img = "img@198008a0320",
		price = 5,
		img = "img@198008a0cb4",
		id = 2,
		event = "lemonade",
	},
	ice = {
		price = 1,
		img = "img@197ed411401",
		id = 3,
		event = "lemonade",
	},
	sugar = {
		price = 1,
		img = "img@197ed41077c",
		id = 4,
		event = "lemonade",
	},
	water = {
		price = 1,
		img = "img@197ed410214",
		id = 5,
		event = "lemonade",
	},
	lemon = {
		price = 1,
		img = "img@197ed3a7e0a",
		id = 6,
		event = "lemonade",
	},
	-- Halloween Materials
	bone = {
		price = 1,
		img = "199afb51582.png",
		id = 7,
		event = "halloween",
	},
	spider_silk = {
		price = 1,
		img = "199afb45ff4.png",
		id = 8,
		event = "halloween",
	},
	bat_wing = {
		price = 2,
		img = "199afb4823a.png",
		id = 9,
		event = "halloween",
	},
	ghost_dust = {
		price = 2,
		img = "199afb4f2ba.png",
		id = 10,
		event = "halloween",
	},
	pumpkin_seed = {
		price = 3,
		img = "199afb4d0bf.png",
		id = 11,
		event = "halloween",
	},
	crystal_shard = {
		price = 3,
		img = "199afb4a9ed.png",
		id = 12,
		event = "halloween",
	},
	halloween_potion = {
		coin_scale = 0.5,
		price = 15,
		img = "199c9e183ac.png",
		id = 13,
		event = "halloween",
	},
}
local shop_tabs = { [0]="event", "smallbox", "bigBox", "trampoline", "balloon", "choco", "cloud", "rip", "powers", "snowball" }
local shop_tab_to_power = { 6, 10, 11, 4, 9, 7, 8, 3, 3 }
local shop_items = {
	[0] = { -- Event
	},
	{ -- smallbox
	},
	{ -- bigbox
	},
	{ -- trampoline
	},
	{ -- balloon
	},
	{ -- plank
	},
	{ -- cloud
	},
	{ -- tombstone
	},
	{ -- shop power
		{
			price = 0,
			img = "173db111ba4.png",
			id = 1,
			shop_scale = 0.6,
		},
		{
			price = 0,
			img = "1507c1da0e8.png",
			id = 2,
			shop_scale = 0.6,
			hidden = true,
		},
		{
			price = 10,
			img = "16d67f42439.png",
			uses = 10,
			id = 6,
		},
		{
			price = 20,
			img = "173dee98c61.png",
			id = 4,
			uses = 10,
			shop_scale = 0.7,
		},
		{
			price = 50,
			img = "img@1943409e46e",
			id = 5,
			uses = 10,
		},
		{
			price = 100,
			img = "149c068e42f.png",
			id = 3,
			uses = 10,
			shop_scale = 0.8,
		},
		{
			price = 200,
			img = "img@199beb124bf",
			id = 7,
			uses = 10,
		},
		{
			price = 300,
			img = "img@199beb0acb7",
			id = 8,
			uses = 10,
		},
	},
	{ -- snowball
	},
}

local shop_migrate_ids = {
['2.2'] = 132,
['2.3'] = 191,
['2.4'] = 50,
['2.5'] = 40,
['28.2'] = 6,
['28.3'] = 75,
['28.4'] = 39,
['28.5'] = 54,
['28.6'] = 19,
['28.7'] = 204,
['28.8'] = 173,
['28.9'] = 55,
['28.11'] = 71,
['34.1'] = 68,
['34.2'] = 94,
['34.3'] = 212,
['34.4'] = 148,
['34.5'] = 104,
['34.6'] = 110,
['34.7'] = 72,
['34.8'] = 51,
['34.9'] = 97,
['34.11'] = 123,
['34.12'] = 65,
['34.13'] = 70,
['57.1'] = 4,
['57.2'] = 199,
['57.3'] = 178,
['57.4'] = 63,
['57.5'] = 69,
['57.6'] = 145,
['57.7'] = 11,
['57.8'] = 29,
['57.9'] = 27,
['57.11'] = 209,
['57.12'] = 208,
['57.13'] = 102,
['57.14'] = 115,
['57.15'] = 207,
['90.1'] = 198,
['90.2'] = 206,
['90.3'] = 205,
['90.4'] = 38,
['90.5'] = 14,
['90.6'] = 18,
['90.7'] = 193,
['100.1'] = 182,
['100.2'] = 109,
['100.3'] = 103,
['109'] = 83,
['116'] = 56,
['138'] = 23,
['140'] = 127,
['142'] = 82,
['147'] = 32,
['154'] = 16,
['157'] = 98,
['162'] = 121,
['164'] = 36,
['165'] = 43,
['172'] = 159,
['180'] = 139,
['181'] = 85,
['200.1'] = 5,
['203'] = 118,
['212'] = 114,
['219'] = 113,
['222'] = 35,
['228'] = 84,
['229'] = 122,
['230'] = 124,
['241'] = 211,
['244'] = 78,
['246'] = 117,
['248'] = 45,
['249'] = 74,
['250'] = 183,
['251'] = 26,
['253'] = 175,
['256'] = 162,
['257'] = 172,
['260'] = 203,
['261'] = 151,
['263'] = 201,
['273'] = 105,
['274'] = 196,
['275'] = 189,
['279'] = 157,
['280'] = 138,
['281'] = 194,
['309'] = 192,
['313'] = 177,
['314'] = 180,
['317'] = 52,
['319'] = 116,
['324'] = 176,
['325'] = 188,
['327'] = 66,
['333'] = 171,
['336'] = 181,
['347'] = 190,
['350'] = 164,
['351'] = 25,
['355'] = 22,
['358'] = 186,
['360'] = 202,
['361'] = 152,
['701'] = 89,
['702'] = 80,
['703'] = 101,
['704'] = 210,
['705'] = 91,
['706'] = 136,
['707'] = 96,
['708'] = 111,
['709'] = 81,
['710'] = 129,
['711'] = 120,
['712'] = 170,
['713'] = 59,
['714'] = 119,
['715'] = 112,
['716'] = 58,
['717'] = 53,
['718'] = 135,
['719'] = 169,
['720'] = 168,
['721'] = 47,
['722'] = 41,
['723'] = 73,
['724'] = 155,
['1028'] = 3,
['2800.1'] = 76,
['2801'] = 88,
['2805'] = 106,
['2806'] = 93,
['2807'] = 165,
['2820'] = 87,
['2823'] = 79,
['2824'] = 99,
['2825'] = 8,
['2827'] = 187,
['2833'] = 48,
['2838'] = 13,
['2840'] = 12,
['2841'] = 30,
['2842'] = 61,
['2844'] = 107,
['2855'] = 141,
['2857'] = 137,
['2859'] = 134,
['2863'] = 60,
['2864'] = 92,
['2866'] = 142,
['2867'] = 184,
['2868'] = 143,
['2869'] = 49,
['2870'] = 44,
['2871'] = 108
}

local shop_skins = {
-- Defaults
[1] = {
	price = 0,
	shop_img = '18b59d0c458.png',
	shop_scale = 0.5,
	tab = 1
},
[2] = {
	price = 0,
	shop_img = '18b59d0c458.png',
	tab = 2
},
[7] = {
	price = 0,
	shop_img = '18b2b460ab3.png',
	tab = 3
},
[28] = {
	price = 0,
	shop_img = '18b31269b0a.png',
	shop_img_fnc = function(player, file)
		if file.c >= 400 then
			return "173db16a824.png"
		end
	end,
	tab = 4
},
[34] = {
	price = 0,
	shop_img = '173db111ba4.png',
	shop_scale = 0.4,
	tab = 9
},
[46] = {
	price = 0,
	shop_img = '173db2812bc.png',
	tab = 5
},
[57] = {
	price = 0,
	shop_img = '173db14a1d6.png',
	tab = 6
},
[90] = {
	price = 0,
	shop_img = '173db33602c.png',
	shop_scale = 0.65,
	tab = 7
},

-- Christmas
[3] = {
	currency = 'gifts',
	img = 'img@193c20b2a55',
	price = 30,
	shop_img = 'img@193c1e22110',
	shop_scale = 0.7,
	tab = 7
},
[4] = {
	currency = 'gifts',
	img = 'img@193b7a44117',
	price = 30,
	shop_scale = 0.7,
	tab = 6,
	y = 0.7
},
[5] = {
	currency = 'gifts',
	img = 'img@193c1beb7b2',
	price = 30,
	tab = 2
},
[2007] = {
	currency = 'gifts',
	img = 'img@19b2f3f55d0',
	price = 60,
	tab = 6,
	shop_scale = 0.7,
	y = 0.35
},
[2008] = {
	currency = 'gifts',
	img = 'img@19b2f3f71a3',
	price = 60,
	tab = 6,
	shop_scale = 0.7
},
[2009] = {
	currency = 'gifts',
	img = 'img@198299bd98f',
	price = 60,
	tab = 2,
},


-- Lemonade
[213] = {
	currency = 'lemonade',
	img = 'img@197ed06bf10',
	price = 10,
	tab = 4
},
[214] = {
	currency = 'lemonade',
	img = 'img@197ed06d073',
	price = 20,
	shop_scale = 0.7,
	tab = 6
},
[215] = {
	currency = 'lemonade',
	img = 'img@197ecff508b',
	price = 30,
	shop_scale = 0.7,
	tab = 7,
	y = 0.55
},

-- Halloween
[2001] = {
	currency = 'halloween_potion',
	img = 'img@19a03dc061c',
	price = 20,
	shop_scale = 0.7,
	tab = 6,
},
[2002] = {
	currency = 'halloween_potion',
	img = 'img@19a03e34014',
	price = 10,
	tab = 7,
},
[2003] = {
	currency = 'halloween_potion',
	img = 'img@19a03db56c4',
	price = 10,
	tab = 2,
},
[2004] = {
	currency = 'halloween_potion',
	img = 'img@19a03db742d',
	price = 5,
	tab = 2,
},
[2005] = {
	currency = 'halloween_potion',
	img = 'img@19a03db81d5',
	price = 5,
	tab = 4,
},
[2006] = {
	currency = 'halloween_potion',
	img = 'img@19a03f68aa1',
	shop_img = 'img@19a04a02e1e',
	price = 20,
	tab = 3,
	y = 0.3,
},

-- Lemonade 2026
[2010] = {
	currency = 'lemonade',
	img = 'img@19f7dc847db',
	shop_img = 'img@19f7dd06c32',
	price = 60,
	tab = 5,
},
[2011] = {
	currency = 'lemonade',
	img = 'img@19f7dc8559a',
	shop_img = 'img@19f7dd29ee3',
	price = 60,
	tab = 3,
	y = 0.45,
},
[2012] = {
	currency = 'lemonade',
	img = 'img@19f7dc88896',
	shop_img = 'img@19f7dc88896',
	price = 60,
	tab = 4,
},
[2013] = {
	currency = 'lemonade',
	img = 'img@19f7dc8750c',
	shop_img = 'img@19f7dc8750c',
	price = 60,
	tab = 2,
	shop_scale = 0.9,
},

-- Halloween 2026
[2014] = {
	currency = 'halloween_potion',
	img = '1a12b1849e9.png',
	shop_img = 'img@1a14ce2ecec',
	price = 15,
	tab = 3,
	y = 0.6,
},
[2015] = {
	currency = 'halloween_potion',
	img = '1a12b186158.png',
	price = 15,
	tab = 4,
	y = 0.5,
},
[2016] = {
	currency = 'halloween_potion',
	img = '1a12b1878ca.png',
	price = 15,
	tab = 2,
	shop_scale = 0.9,
},
[2017] = {
	currency = 'halloween_potion',
	img = '1a12b1918e3.png',
	price = 15,
	tab = 1,
	scale = 0.5,
	shop_scale = 0.5,
},
}
local file_skins = {}
local shop_state = {}
local room_skins = {}

local spawnSkinObj2

do
	local event_items = shop_items[0]

	for _, currency in next, shop_currencies do
		if currency.id ~= 0 then
			event_items[currency.id] = currency
		end
	end

	local sort, max = table.sort, math.max
	local last_id = 0
	local should_save = false
	local room_skins_last_id = 9000

	-- Each shop tab is its built-in skins without a currency (the default),
	-- the room's unsaved skins, the file's skins in the file's order (shop
	-- order, by price), then the built-in currency skins: no sort on load.
	-- heads / tails: the built-in skins without / with a currency, per tab
	local heads, tails = {}, {}

	-- the tab's default first, then by price
	local function byPrice(a, b)
		if a == b then return false end
		if default_skins_by_cat[a.tab] == a.id then return true end
		if default_skins_by_cat[b.tab] == b.id then return false end
		return a.price < b.price
	end

	local function prepareSkins()
		for i=0, 9 do
			shop_items[i]._len = #shop_items[i]
			heads[i], tails[i] = {}, {}
		end
		local list
		for id, skin in next, shop_skins do
			skin.id = id
			skin.price = skin.price or -1
			skin.so = skin.so or default_skins_by_cat[skin.tab] or 0
			list = skin.currency and tails[skin.tab] or heads[skin.tab]
			list[#list + 1] = skin
			last_id = max(last_id, id)
		end
		for i=1, 9 do
			sort(heads[i], byPrice)
			sort(tails[i], byPrice)
			-- the event prizes: built-in, they never change
			shop_items[i].prizes = tails[i]
		end
		shop_state.last_id = last_id
	end

	prepareSkins()

	-- order: the file's skins in the file's order (ShopRW.decode)
	local function fillTabs(order, count)
		local list, old
		local lens = {}
		for tab=1, 9 do
			if tab ~= 8 then
				list = shop_items[tab]
				lens[tab] = list._len
				list._len = 0
				for _, skin in ipairs(heads[tab]) do
					list._len = list._len + 1
					list[list._len] = skin
				end
			end
		end
		for _, skin in next, room_skins do
			list = shop_items[skin.tab]
			list._len = list._len + 1
			list[list._len] = skin
		end
		local skin
		for index=1, count do
			skin = order[index]
			-- a built-in skin's id in the file: the built-in one is listed
			if not shop_skins[skin.id] then
				list = shop_items[skin.tab]
				list._len = list._len + 1
				list[list._len] = skin
			end
		end
		for tab=1, 9 do
			if tab ~= 8 then
				list = shop_items[tab]
				for _, skin in ipairs(tails[tab]) do
					list._len = list._len + 1
					list[list._len] = skin
				end
				for index=list._len + 1, lens[tab] do
					list[index] = nil
				end
			end
		end
	end

	local function hidden(skin)
		return skin.hidden or room_skins[skin.id]
	end

	local function newestFirst(a, b)
		return a.id > b.id
	end

	-- A tab's lists for the shop: what everyone sees (public, in shop
	-- order) and the hidden skins (shown to who owns them).
	local function indexTab(tab)
		local list = shop_items[tab]
		local public, hide, skin, into = {_len = 0, tabs = {}}, {_len = 0, tabs = {}}
		for index=1, list._len do
			skin = list[index]
			-- event coins are never hidden
			into = tab ~= 0 and hidden(skin) and hide or public
			into._len = into._len + 1
			into[into._len], into.tabs[into._len] = skin, tab
		end
		list.public, list.hidden = public, hide
	end
	-- the event coins (0) and powers (8) are built-in only: the shop
	-- interface builds their lists once, at GameStart (after events like
	-- christmas unhide theirs)
	shop_state.indexTab = indexTab

	-- The file's tabs' lists, and the new skins (shop_items.new, above
	-- new_after, newest first). Built after every change to them: a file
	-- load, !skins new / edit / delete / save / newafter.
	local function indexShop()
		local list, public, hide, skin
		for tab=1, 9 do
			if tab ~= 8 then
				indexTab(tab)
			end
		end

		local after, new = shop_state.new_after or 0, {}
		if after > 0 then
			for tab=1, 9 do
				if tab ~= 8 then
					list = shop_items[tab]
					for index=1, list._len do
						skin = list[index]
						if not skin.currency and skin.id > after then
							new[#new + 1] = skin
						end
					end
				end
			end
			-- only the new ones, once per change
			sort(new, newestFirst)
		end
		public, hide = {_len = 0, tabs = {}}, {_len = 0, tabs = {}}
		for index=1, #new do
			skin = new[index]
			list = hidden(skin) and hide or public
			list._len = list._len + 1
			list[list._len], list.tabs[list._len] = skin, skin.tab
		end
		shop_items.new = {public = public, hidden = hide}
	end

	-- the built-in skins until the file loads
	fillTabs({}, 0)
	indexShop()

	onEvent("GameDataLoaded", function(data)
		local shop = data.shop
		if not shop then return end

		if shop_state.ts and shop_state.ts >= shop.ts then
			-- the file we have: the room's skins can be saved into it
			if should_save then
				should_save = false

				local last_id = shop_state.last_id
				for key, skin in next, room_skins do
					last_id = last_id + 1
					skin.id = last_id
					file_skins[last_id] = skin
				end
				-- they're in file_skins now, and stay where they are in the tabs
				room_skins = {}
				room_skins_last_id = 9000
				indexShop()

				shop.skins = ShopRW.encode(file_skins)
				shop.last_id = last_id
				-- none set: the skins saved now are the new ones
				shop_state.new_after = shop_state.new_after or shop_state.last_id
				shop.new_after = shop_state.new_after
				shop_state.new_after_unsaved = nil
				shop.ts = os.time()
				-- what we save is what we have: no decode when it loads back
				shop_state.last_id, shop_state.ts = last_id, shop.ts

				eventSavingFile(nil, data, "shop")

				for player in next, in_room do
					if ranks.admin[player] then
						sendChatFmt("<rose>Room skins have been saved, new shop last_id is %s", player, last_id)
					end
				end
			end
			return
		end

		shop_state.ts, shop_state.last_id = shop.ts, shop.last_id
		-- a value set with !skins newafter waits for !skins save
		if not shop_state.new_after_unsaved then
			shop_state.new_after = shop.new_after
		end
		-- the same tables for skins already here (equipped skins, tabs)
		local _, order, count = ShopRW.decode(shop.skins, file_skins)
		fillTabs(order, count)
		indexShop()
		shop_state.parsed = true
		translatedChatMessage("shop_loaded")
	end)

	local actions, pactions = {}, {}

	pactions.show = true
	function actions.show(player, args)
		local target, pdata = args.target, args.pdata
		sendChatFmt(
			"[Skins %s]\n" ..
			"\tcoins = %s\n" ..
			"\tec = %s\n" ..
			"\tskins = %s\n" ..
			"\tcskins = %s\n" ..
			"\tpowers = %s\n" ..
			"\tpowuse = %s\n" ..
			"\tcpower = %s\n" ..
			"\townshop = %s\n" ..
			"\ttester = %s",
			player, target,
			tostring(pdata.coins), table.concat(pdata.ec, ' '),
			table.concat(pdata.skins, ' '), table.concat(pdata.cskins, ' '),
			table.concat(pdata.powers, ' '), table.concat(pdata.powuse, ' '),
			tostring(pdata.cpower), tostring(pdata.ownshop), tostring(pdata:tester())
		)
		return true
	end

	pactions.default = true
	function actions.default(player, args)
		local target, pdata = args.target, args.pdata
		sendChatFmt("(before) %s.cskins = %s", player, target, table.concat(pdata.cskins, ' '))
		pdata:resetEquipped()
		savePlayerData(target)
		sendChatFmt("(default) %s.cskins = %s", player, target, table.concat(pdata.cskins, ' '))
	end

	function actions.ownshop(player)
		local pdata = players_file[player]
		if pdata then
			pdata.ownshop = not pdata.ownshop or nil
			savePlayerData(player)
			sendChatFmt("%s.ownshop = %s", player, player, tostring(pdata.ownshop))
		end
		return true
	end

	pactions.tester = true
	function actions.tester(player, args)
		local target, pdata = args.target, args.pdata
		pdata:setTester(not pdata:tester())
		sendChatFmt("%s.tester = %s", player, target, tostring(pdata:tester()))
	end

	function actions.new(player, args)
		if not shop_state.parsed then
			sendChatFmt("<r>Shop is not loaded yet", player)
			return true
		end

		if args._len < 3 then
			sendChatFmt("Usage: !%s %s [category] [image] ([scale] [x] [y] [shop_scale])", player, args[0], args[1])
			return true
		end

		local category = tonumber(args[2])
		if not category and args[2] then
			category = args[2]:lower()
			if category == "bigbox" then
				category = "bigBox"
			end
			category = table_find(shop_tabs, category)
		end

		category = category and math.floor(category)
		if not category or category < 1 or category > 9 or category == 8 then
			sendChatFmt("<r>Category must be 1-9 except 8", player)
			return true
		end

		local image = args[3]
		local testId = tfm.exec.addImage(image, "!1", 0, 0, "Tigrounette")
		if not testId then
			sendChatFmt("<r>Invalid image", player)
			return true
		end

		local skin = {
			tab = category,
			price = -1,
			hidden = true,
		}

		room_skins_last_id = room_skins_last_id + 1
		skin.id = room_skins_last_id
		room_skins[skin.id] = skin

		local scale = tonumber(args[4])
		local x = tonumber(args[5])
		local y = tonumber(args[6])
		local shopScale = tonumber(args[7]) or scale

		skin.img = image
		skin.scale = scale
		skin.x = x
		skin.y = y
		skin.shop_scale = shopScale

		local tab = shop_items[category]
		tab._len = tab._len + 1
		table.insert(tab, 2, skin)
		indexShop()
		sendChatFmt("<j>Room skin %s has been added to tab %s", player, skin.id, category)

		local pdata = players_file[player]
		pdata:setTester(true)
		pdata:equip(category, skin.id)
	end

	local key_fn = {
		img = tostring,
		price = tonumber,
		scale = tonumber,
		hidden = function(x) return x == "true" or x == "yes" or x == "1" end,
		shop_img = function(x) return x ~= "-" and x or nil end,
		shop_scale = tonumber,
		x = tonumber,
		y = tonumber,
		so = tonumber,
	}
	local key_list = {}
	for key in next, key_fn do
		key_list[#key_list + 1] = key
	end
	key_list = table_concat(key_list, ' ')
	function actions.edit(player, args)
		if not shop_state.parsed then
			sendChatFmt("<r>Shop is not loaded yet", player)
			return true
		end

		if args._len < 4 then
			sendChatFmt("Usage: !%s %s [id] [key] [value]", player, args[0], args[1])
			return true
		end

		local id = tonumber(args[2])
		local file_skin = file_skins[id]
		local skin = file_skin or room_skins[id]
		if not skin then
			if shop_skins[id] then
				sendChatFmt("<r>Cannot edit this skin", player)
			else
				sendChatFmt("<r>Skin not found", player)
			end
			return true
		end

		local key = args[3]:lower()
		local fn = key_fn[key]
		if not fn then
			sendChatFmt("<r>Invalid key, available keys: %s", player, key_list)
			return true
		end

		local value = args[4]
		-- saved with the room's skins (!shop save); ShopRW.encode leaves
		-- defaults out
		skin[key] = fn(value)
		indexShop()

		sendChatFmt("skin_%s.%s = %s", player, id, key, tostring(skin[key]))
	end

	function actions.delete(player, args)
		if args._len < 2 then
			sendChatFmt("Usage: !%s %s [id]", player, args[0], args[1])
			return true
		end

		local id = tonumber(args[2])
		local skin = room_skins[id]
		if not skin then
			sendChatFmt("<r>Skin not found", player)
			return true
		end

		-- Remove from shop_items
		local tab = shop_items[skin.tab]
		if tab then
			for i=1, tab._len do
				if tab[i].id == id then
					table.remove(tab, i)
					tab._len = tab._len - 1
					break
				end
			end
		end

		room_skins[id] = nil
		indexShop()
		sendChatFmt("skins[%s] = nil", player, id)
	end

	function actions.save(player, args)
		if not shop_state.parsed then
			sendChatFmt("<r>Shop is not loaded yet", player)
			return true
		end

		should_save = true
		sendChatFmt("Room skins will be saved soon", player)
	end

	-- the shop's "new" view lists skins with an id above it
	function actions.newafter(player, args)
		local id = tonumber(args[2])
		if not id then
			sendChatFmt(
				"new_after = %s%s (usage: !%s %s [id], saved with !%s save)", player,
				tostring(shop_state.new_after), shop_state.new_after_unsaved and " (not saved)" or "",
				args[0], args[1], args[0]
			)
			return true
		end

		shop_state.new_after = math.floor(id)
		indexShop()
		shop_state.new_after_unsaved = true
		sendChatFmt("new_after = %s, saved with !%s save", player, shop_state.new_after, args[0])
	end

	function actions.preview(player, args)
		if not review_mode then
			sendChatFmt("<r>Only available in review mode", player)
			return true
		end

		if args._len < 2 then
			sendChatFmt("Usage: !%s %s [id] ([seconds] [x] [y])", player, args[0], args[1])
			return true
		end

		local id = tonumber(args[2])
		if not id then
			sendChatFmt("<r>Invalid id", player)
			return true
		end

		local time = (tonumber(args[3]) or 10) * 1000
		local skin = shop_skins[id] or file_skins[id] or room_skins[id]
		if not skin then
			sendChatFmt("<r>Skin not found", player)
			return true
		end

		local x, y = tonumber(args[4]), tonumber(args[5])
		if not x or not y then
			local pos = room.playerList[player]
			if not pos then return end
			x, y = x or pos.x, y or pos.y + 20
		end	

		spawnSkinObj2(time, nil, skin.id, skin.tab, x, y)
	end

	local inspect_kind = { shop = shop_skins, file = file_skins, room = room_skins }
	function actions.inspect(player, args)
		local id = tonumber(args[2])
		local kind = args[3] and args[3]:lower()
		local skin
		if kind then
			if inspect_kind[kind] then
				skin = inspect_kind[kind][id]
			else
				sendChatFmt("<r>Invalid kind, available: shop file room", player)
				return true
			end
		else
			skin = shop_skins[id] or file_skins[id] or room_skins[id]
		end
		if not skin then
			sendChatFmt("Skin not found", player)
			return true
		end
		sendChatFmt(
			"Skin %d\n" ..
			"\ttab = %s\n" ..
			"\timg = %s\n" ..
			"\tprice = %s\n" ..
			"\tscale = %s\n" ..
			"\thidden = %s\n" ..
			"\tshop_img = %s\n" ..
			"\tshop_scale = %s\n" ..
			"\tx = %s\n" ..
			"\ty = %s\n" ..
			"\tso = %s",
			player,
			tostring(skin.id),
			tostring(skin.tab),
			tostring(skin.img),
			tostring(skin.price),
			tostring(skin.scale),
			tostring(skin.hidden),
			tostring(skin.shop_img),
			tostring(skin.shop_scale),
			tostring(skin.x),
			tostring(skin.y),
			tostring(skin.so)
		)
		return true
	end

	function actions.list(player, args)
		local type = args[2] and args[2]:lower()

		if type and type ~= "shop" and type ~= "file" and type ~= "room" then
			sendChatFmt("<r>Invalid type, available: shop file room", player)
			return true
		end

		local list, count

		if not type or type == "shop" then
			list, count = {}, 0
			for id in next, shop_skins do
				count = 1 + count
				list[count] = id
			end

			sendChatFmt("Shop Skin list:", player)
			printList(list, 20, count, player)
		end

		if not type or type == "file" then
			list, count = {}, 0
			for id in next, file_skins do
				count = 1 + count
				list[count] = id
			end

			sendChatFmt("File Skin list:", player)
			printList(list, 20, count, player)
		end

		if not type or type == "room" then
			list, count = {}, 0
			for id in next, room_skins do
				count = 1 + count
				list[count] = id
			end

			sendChatFmt("Room Skin list:", player)
			printList(list, 20, count, player)
		end

		return true
	end

	pactions.equip = true
	function actions.equip(player, args)
		if args._len < 4 then
			sendChatFmt("Usage: !%s %s %s [tab] [id]", player, args[0], args[1], args[2])
			return true
		end

		local target, pdata = args.target, args.pdata
		local index = tonumber(args[3])
		local id = tonumber(args[4])

		if not index or not id then
			sendChatFmt("<r>Invalid tab or id", player)
			return true
		end

		if args.action == "unequip" then
			if not pdata:unequip(index, id) then
				sendChatFmt("<r>Invalid index", player)
				return true
			end
		else
			if args.action == "set" then
				pdata:setTester(true)
			end

			if not pdata:equip(index, id) then
				sendChatFmt("<r>Invalid index", player)
				return -- log anyway because tester mode is enabled
			end
		end

		if args.action ~= "set" then
			savePlayerData(target)
		end

		sendChatFmt("Done.", player)
	end
	pactions.unequip = true
	actions.unequip = actions.equip
	pactions.set = true
	actions.set = actions.equip
	
	pactions.add = true
	function actions.add(player, args)
		if args.action == "add" then
			if args._len < 3 then
				sendChatFmt("Usage: !%s %s %s [id]", player, args[0], args[1], args[2])
				return true
			end
		else
			if args._len < 4 then
				sendChatFmt("Usage: !%s %s %s [id] [use]", player, args[0], args[1], args[2])
				return true
			end
		end

		local target, pdata = args.target, args.pdata
		local id = tonumber(args[3])
		if not id then
			sendChatFmt("<r>Invalid id", player)
			return true
		end

		local powerUse

		if args.action == "addpower" then
			powerUse = tonumber(args[4])

			if not powerUse or powerUse < 0 then
				sendChatFmt("<r>Invalid power use", player)
				return true
			end
		end

		if not pdata:addItem(id, powerUse and 8, powerUse) then
			sendChatFmt("<r>Player already have the skin %s", player, id)
			return true
		end

		savePlayerData(target)
		sendChatFmt("Done.", player)
	end
	pactions.addpower = true
	actions.addpower = actions.add

	pactions.remove = true
	function actions.remove(player, args)
		if args._len < 4 then
			sendChatFmt("Usage: !%s %s %s [id] [tab]", player, args[0], args[1], args[2])
			return true
		end

		local target, pdata = args.target, args.pdata
		local id = tonumber(args[3])

		if not id then
			sendChatFmt("<r>Invalid id", player)
			return true
		end

		local tab = tonumber(args[4])
		if not tab then
			sendChatFmt("<r>Invalid tab", player)
			return true
		end

		if not pdata:removeItem(id, tab) then
			sendChatFmt("<r>Player doesn't have that skin", player)
			return true
		end

		savePlayerData(target)
		sendChatFmt("Done.", player)
	end

	local actions_list = {}
	for action in next, actions do
		actions_list[#actions_list + 1] = action
	end
	actions_list = table_concat(actions_list, ' ')

	newCmd({ name = {"skins", "coins"},
		rank = "admin",
		min_args = 1,
		fn = function(player, args, cmd)
			local action = args[1]:lower()
			local target = args[2]

			if not actions[action] then
				if args._len == 1 then
					if in_room[args[1]] then
						action = "show"
						target = args[1]
					end
				else
					action = args[2]:lower()
					target = args[1]
				end
			end

			if not actions[action] then
				return sendChatFmt("Invalid action. Available: %s", player, actions_list)
			end

			if pactions[action] then
				if not target then
					return sendChatFmt("<r>You must specify the target player.", player)
				end

				local pdata = players_file[target]

				if not in_room[target] or not pdata then
					return sendChatFmt("<r>%s is not here.", player, tostring(target))
				end

				args.target = target
				args.pdata = pdata
			end

			args.action = action

			if actions[action](player, args) then
				return
			end

			chatlogCmd(cmd, player, args)
		end
	})
end