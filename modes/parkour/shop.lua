-- the colour each chat line starts with
TR.style{
	shop_loaded = "<j>",
}

-- per tab: the skin tabs' default skins, then the powers' (power 1)
default_skins_by_cat = {1, 2, 7, 28, 46, 57, 90, 34, 1}
default_skins = {}

do
	for i=1, #default_skins_by_cat do
		default_skins[default_skins_by_cat[i]] = true
	end
end

-- items here are reused in event tab of shop_items, ids are indices
-- event: the activeEvents name whose currency it is (the shop's currency bar, prizes)
shop_currencies = {
	coins = {
		img = "18b2a0bc298.png",
		npc_img = "18b29f6977c.png", -- on village npcs' pages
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
		coin_img = "1a2b357cf36.png",
		price = 5,
		img = "1a2b357e2c1.png",
		id = 2,
		event = "lemonade",
	},
	ice = {
		price = 1,
		img = "1a2b357ab67.png",
		id = 3,
		event = "lemonade",
	},
	sugar = {
		price = 1,
		img = "1a2b3579bc4.png",
		id = 4,
		event = "lemonade",
	},
	water = {
		price = 1,
		img = "1a2b3578b91.png",
		id = 5,
		event = "lemonade",
	},
	lemon = {
		price = 1,
		img = "1a2b3577bef.png",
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
	-- Valentine
	rose = {
		price = 1,
		img = "1a2b35d143e.png",
		id = 14,
		event = "valentine",
	},
	ribbon = {
		price = 3,
		img = "1a2b35d0414.png",
		id = 15,
		event = "valentine",
	},
	chocolate = {
		price = 3,
		img = "1a2b34635d3.png",
		id = 16,
		event = "valentine",
	},
	envelope = {
		price = 5,
		img = "1a2b35ce3a9.png",
		id = 17,
		event = "valentine",
	},
	ring = {
		price = 10,
		img = "1a2b35cf3e3.png",
		id = 18,
		event = "valentine",
	},
}
-- the skin tabs (1 to SKIN_TABS, saved in the shop file), then powers;
-- the shop interface's views come after them
shop_tabs = { [0]="event", "smallbox", "bigBox", "trampoline", "balloon", "choco", "cloud", "rip", "snowball", "powers" }
-- ids by name, from the lists above: TAB.powers (9), EC.halloween_potion (13)
TAB, EC = {}, {}
SKIN_TABS = ShopRW.TABS
do
	for tab = 0, #shop_tabs do TAB[shop_tabs[tab]] = tab end
	for name, currency in next, shop_currencies do EC[name] = currency.id end
end
-- the power whose settings a tab's gear opens
shop_tab_to_power = { 6, 10, 11, 4, 9, 7, 8, 3, 20 }
shop_items = {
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
	{ -- snowball
	},
	{ -- shop power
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
			img = "1a2b354df4b.png",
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
			img = "1a2b35a6e9f.png",
			id = 7,
			uses = 10,
		},
		{
			price = 300,
			img = "1a2b35a5e36.png",
			id = 8,
			uses = 10,
		},
	},
}

shop_migrate_ids = {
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

shop_skins = {
-- Defaults
[1] = {
	price = 0,
	shop_img = '18b59d0c458.png',
	shop_scale = 0.5,
	tab = TAB.smallbox
},
[2] = {
	price = 0,
	shop_img = '18b59d0c458.png',
	tab = TAB.bigBox
},
[7] = {
	price = 0,
	shop_img = '18b2b460ab3.png',
	tab = TAB.trampoline
},
[28] = {
	price = 0,
	shop_img = '18b31269b0a.png',
	tab = TAB.balloon
},
[34] = {
	price = 0,
	shop_img = '173db111ba4.png',
	shop_scale = 0.4,
	tab = TAB.snowball
},
[46] = {
	price = 0,
	shop_img = '173db2812bc.png',
	tab = TAB.choco
},
[57] = {
	price = 0,
	shop_img = '173db14a1d6.png',
	tab = TAB.cloud
},
[90] = {
	price = 0,
	shop_img = '173db33602c.png',
	shop_scale = 0.65,
	tab = TAB.rip
},

-- Christmas
[3] = {
	currency = 'gifts',
	date = 202412,
	img = '1a2b35276ef.png',
	price = 30,
	shop_img = '1a2b35266b0.png',
	shop_scale = 0.7,
	tab = TAB.rip
},
[4] = {
	currency = 'gifts',
	date = 202412,
	img = '1a2b352476c.png',
	price = 30,
	shop_scale = 0.7,
	tab = TAB.cloud,
	y = 0.7
},
[5] = {
	currency = 'gifts',
	date = 202412,
	img = '1a2b352570f.png',
	price = 30,
	tab = TAB.bigBox
},
[2007] = {
	currency = 'gifts',
	date = 202512,
	img = '1a2b35c05f5.png',
	price = 60,
	tab = TAB.cloud,
	shop_scale = 0.7,
	y = 0.35
},
[2008] = {
	currency = 'gifts',
	date = 202512,
	img = '1a2b35c1597.png',
	price = 60,
	tab = TAB.cloud,
	shop_scale = 0.7
},
[2009] = {
	currency = 'gifts',
	date = 202512,
	img = '1a2b358b6f9.png',
	price = 60,
	tab = TAB.bigBox,
},


-- Lemonade
[213] = {
	currency = 'lemonade',
	date = 202507,
	img = '1a2b3575ca8.png',
	price = 10,
	tab = TAB.balloon
},
[214] = {
	currency = 'lemonade',
	date = 202507,
	img = '1a2b3576c50.png',
	price = 20,
	shop_scale = 0.7,
	tab = TAB.cloud
},
[215] = {
	currency = 'lemonade',
	date = 202507,
	img = '1a2b3574cfd.png',
	price = 30,
	shop_scale = 0.7,
	tab = TAB.rip,
	y = 0.55
},

-- Halloween
[2001] = {
	currency = 'halloween_potion',
	date = 202510,
	img = '1a2b35adf63.png',
	price = 20,
	shop_scale = 0.7,
	tab = TAB.cloud,
},
[2002] = {
	currency = 'halloween_potion',
	date = 202510,
	img = '1a2b35aef87.png',
	price = 10,
	tab = TAB.rip,
},
[2003] = {
	currency = 'halloween_potion',
	date = 202510,
	img = '1a2b35aaee6.png',
	price = 10,
	tab = TAB.bigBox,
},
[2004] = {
	currency = 'halloween_potion',
	date = 202510,
	img = '1a2b35abf38.png',
	price = 5,
	tab = TAB.bigBox,
},
[2005] = {
	currency = 'halloween_potion',
	date = 202510,
	img = '1a2b35acfc4.png',
	price = 5,
	tab = TAB.balloon,
},
[2006] = {
	currency = 'halloween_potion',
	date = 202510,
	img = '1a2b35affec.png',
	shop_img = '1a2b35b301e.png',
	price = 20,
	tab = TAB.trampoline,
	y = 0.3,
},

-- Lemonade 2026
[2010] = {
	currency = 'lemonade',
	date = 202607,
	img = '1a2b35f11dc.png',
	shop_img = '1a2b35f5200.png',
	price = 60,
	tab = TAB.choco,
},
[2011] = {
	currency = 'lemonade',
	date = 202607,
	img = '1a2b35f222c.png',
	shop_img = '1a2b35f61a0.png',
	price = 60,
	tab = TAB.trampoline,
	y = 0.45,
},
[2012] = {
	currency = 'lemonade',
	date = 202607,
	img = '1a2b35f425e.png',
	shop_img = '1a2b35f425e.png',
	price = 60,
	tab = TAB.balloon,
},
[2013] = {
	currency = 'lemonade',
	date = 202607,
	img = '1a2b35f32be.png',
	shop_img = '1a2b35f32be.png',
	price = 60,
	tab = TAB.bigBox,
	shop_scale = 0.9,
},

-- Halloween 2026
[2014] = {
	currency = 'halloween_potion',
	date = 202610,
	img = '1a12b1849e9.png',
	shop_img = '1a2b36051ae.png',
	price = 15,
	tab = TAB.trampoline,
	y = 0.6,
},
[2015] = {
	currency = 'halloween_potion',
	date = 202610,
	img = '1a12b186158.png',
	price = 15,
	tab = TAB.balloon,
	y = 0.5,
},
[2016] = {
	currency = 'halloween_potion',
	date = 202610,
	img = '1a12b1878ca.png',
	price = 15,
	tab = TAB.bigBox,
	shop_scale = 0.9,
},
[2017] = {
	currency = 'halloween_potion',
	date = 202610,
	img = '1a12b1918e3.png',
	price = 15,
	tab = TAB.smallbox,
	scale = 0.5,
	shop_scale = 0.5,
},

-- the balloon's old upgrades: owned from a map count (maps), shown to who
-- owns them
[2018] = {
	maps = 200,
	so = 2804,
	price = 0,
	hidden = true,
	shop_img = '173db165783.png',
	tab = TAB.balloon,
},
[2019] = {
	maps = 400,
	so = 59,
	price = 0,
	hidden = true,
	shop_img = '1a2b3636acf.png',
	tab = TAB.balloon,
},

-- Christmas 2026
[2020] = {
	currency = 'gifts',
	date = 202612,
	img = '1a2c461d1be.png',
	price = 60,
	tab = TAB.rip,
},
[2021] = {
	currency = 'gifts',
	date = 202612,
	img = '1a2b3620c1a.png',
	price = 60,
	tab = TAB.bigBox,
},
[2022] = {
	currency = 'gifts',
	date = 202612,
	img = '1a2b3621bbb.png',
	price = 60,
	tab = TAB.smallbox,
},
[2023] = {
	currency = 'gifts',
	date = 202612,
	img = '1a2c461b3c5.png',
	shop_scale = 0.8,
	price = 30,
	tab = TAB.cloud,
},
[2024] = {
	currency = 'gifts',
	date = 202612,
	img = '1a2b361cd94.png',
	price = 30,
	tab = TAB.trampoline,
},
[2025] = {
	currency = 'gifts',
	date = 202612,
	img = '1a2b361dd37.png',
	price = 30,
	tab = TAB.choco,
},
}

-- the skins owned from a map count, by count
map_skins = {}
for id, skin in next, shop_skins do
	if skin.maps then
		map_skins[#map_skins + 1] = id
	end
end
table.sort(map_skins, function(a, b) return shop_skins[a].maps < shop_skins[b].maps end)
file_skins = {}
shop_state = {}
room_skins = {}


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
		for i=0, #shop_tabs do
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
		for i=1, SKIN_TABS do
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
		for tab=1, SKIN_TABS do
			list = shop_items[tab]
			lens[tab] = list._len
			list._len = 0
			for _, skin in ipairs(heads[tab]) do
				list._len = list._len + 1
				list[list._len] = skin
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
		for tab=1, SKIN_TABS do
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
			into = tab ~= TAB.event and hidden(skin) and hide or public
			into._len = into._len + 1
			into[into._len], into.tabs[into._len] = skin, tab
		end
		list.public, list.hidden = public, hide
	end
	-- the event coins (0) and powers (9) are built-in only: the shop
	-- interface builds their lists once, at GameStart (after events like
	-- christmas unhide theirs)
	shop_state.indexTab = indexTab

	-- The file's tabs' lists, and the new skins (shop_items.new, above
	-- new_after, newest first). Built after every change to them: a file
	-- load, !skins new / edit / delete / save / newafter.
	local function indexShop()
		local list, public, hide, skin
		for tab=1, SKIN_TABS do
			indexTab(tab)
		end

		local after, new = shop_state.new_after or 0, {}
		if after > 0 then
			for tab=1, SKIN_TABS do
				list = shop_items[tab]
				for index=1, list._len do
					skin = list[index]
					-- not the event prizes or the skins a map count unlocks
					if not skin.currency and not skin.maps and skin.id > after then
						new[#new + 1] = skin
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
		-- player data sorts equipped skins into tabs by the shop's skins (pdata.lua)
		if shop_state.onIndex then
			shop_state.onIndex()
		end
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
		TR.chat("shop_loaded")
	end)

	local actions, pactions = {}, {}

	-- a command's tab: a skin tab by number or name, the others (event,
	-- powers) by name only, so commands don't depend on their ids
	local function tabArg(arg)
		if not arg then return end
		local tab = tonumber(arg)
		if tab then
			return tab % 1 == 0 and tab >= 1 and tab <= SKIN_TABS and tab or nil
		end
		arg = arg:lower()
		return TAB[arg == "bigbox" and "bigBox" or arg]
	end

	-- tester mode isn't saved, so the bar (it marks testers) is told here
	local function setTester(player, pdata, on)
		pdata:testerSet(on)
		if shop_state.barChanged then
			shop_state.barChanged(player)
		end
	end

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
			"\townshop = %s\n" ..
			"\ttester = %s",
			player, target,
			tostring(pdata.coins), table.concat(pdata.ec, ' '),
			table.concat(pdata.skinIds(pdata.skins), ' '), table.concat(pdata.skinIds(pdata.cskins), ' '),
			table.concat(pdata.powers, ' '), table.concat(pdata.powuse, ' '),
			tostring(pdata.ownshop), tostring(pdata:testerOn())
		)
		return true
	end

	pactions.default = true
	function actions.default(player, args)
		local target, pdata = args.target, args.pdata
		sendChatFmt("(before) %s.cskins = %s", player, target, table.concat(pdata.skinIds(pdata.cskins), ' '))
		pdata:skinUnequipAll()
		savePlayerData(target)
		sendChatFmt("(default) %s.cskins = %s", player, target, table.concat(pdata.skinIds(pdata.cskins), ' '))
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
		setTester(target, pdata, not pdata:testerOn())
		sendChatFmt("%s.tester = %s", player, target, tostring(pdata:testerOn()))
	end

	function actions.new(player, args)
		if not shop_state.parsed then
			sendChatFmt("<r>Shop is not loaded yet", player)
			return true
		end

		if args._len < 3 then
			sendChatFmt("Usage: !%s %s [tab] [image] ([scale] [x] [y] [shop_scale])", player, args[0], args[1])
			return true
		end

		local category = tabArg(args[2])
		if not category or category < 1 or category > SKIN_TABS then
			sendChatFmt("<r>Tab must be a skin tab: 1-%s or its name", player, SKIN_TABS)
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
		setTester(player, pdata, true)
		pdata:skinEquip(skin.id)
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
	-- equip / unequip / set <id>: a skin (its tab is its own)
	function actions.equip(player, args)
		local target, pdata = args.target, args.pdata
		local id = tonumber(args[3])
		if not id then
			sendChatFmt("Usage: !%s %s %s [id]", player, args[0], args[1], args[2])
			return true
		end

		if args.action == "unequip" then
			if not pdata:skinUnequip(id) then
				sendChatFmt("<r>Not equipped", player)
				return true
			end
		else
			if args.action == "set" then
				setTester(target, pdata, true)
			end

			if not pdata:skinEquip(id) then
				sendChatFmt("<r>Can't equip it", player)
				return -- log anyway because tester mode is enabled
			end
		end

		if args.action == "set" then
			sendChatFmt("Equipped skin %s on %s (tester mode, not saved).", player, id, target)
			return
		end

		savePlayerData(target)
		sendChatFmt(args.action == "unequip" and "Unequipped skin %s from %s." or "Equipped skin %s on %s.", player, id, target)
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

		local added
		if powerUse then
			added = not pdata:powerOwns(id) and pdata:powerAdd(id, powerUse)
		else
			added = pdata:skinGive(id)
		end
		if not added then
			sendChatFmt("<r>Player already have the skin %s", player, id)
			return true
		end

		savePlayerData(target)
		if powerUse then
			sendChatFmt("Gave power %s with %s uses to %s.", player, id, powerUse, target)
		else
			sendChatFmt("Gave skin %s to %s.", player, id, target)
		end
	end
	pactions.addpower = true
	actions.addpower = actions.add

	pactions.remove = true
	function actions.remove(player, args)
		if args._len < 4 then
			sendChatFmt("Usage: !%s %s %s [id] [tab: 1-%s, its name, event or powers]", player, args[0], args[1], args[2], SKIN_TABS)
			return true
		end

		local target, pdata = args.target, args.pdata
		local id = tonumber(args[3])

		if not id then
			sendChatFmt("<r>Invalid id", player)
			return true
		end

		local tab = tabArg(args[4])
		if not tab then
			sendChatFmt("<r>Invalid tab", player)
			return true
		end

		local removed
		if tab == TAB.event then
			removed = pdata:ecAdd(id, -pdata:ecGet(id))
		elseif tab == TAB.powers then
			removed = pdata:powerTake(id)
		else
			removed = pdata:skinTake(id)
		end
		if not removed then
			sendChatFmt("<r>Player doesn't have that skin", player)
			return true
		end

		savePlayerData(target)
		sendChatFmt(
			"Removed %s %s from %s.", player,
			tab == TAB.event and "event coin" or tab == TAB.powers and "power" or "skin", id, target
		)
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
			-- tester mode is your own unless you name a player
			if action == "tester" and not target then
				target = player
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