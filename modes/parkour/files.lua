-- the colour each chat line starts with
TR.style{
	corrupt_data = "<r>",
	event_over = "<j>",
}

WEEKLY_RESET_INIT = 1722204000000
local no_powers
local unbind
local bindNecessary

-- player settings (pdata's settings list) by name, in the options' order:
SET = {
	qwerty = 1, -- QWERTY (1) or AZERTY (0)
	cooldowns = 2, -- power cooldowns
	buttons = 3, -- interface buttons
	welcome = 4, -- welcome message
	announcements = 5, -- map completion announcements
	nohelp = 6, -- the no help symbol
}

do
local settings_length = 6

-- sanction second: wins wait for its first load
local file_queue = { files.init, files.sanction, files.shop, files.leaderboard }
local file_schedule
local total_files = #file_queue
local file_index = 1
local next_file_load

function scheduleFile(name)
	if not files[name] then return end
	if file_schedule then
		file_schedule[name] = true
	else
		file_schedule = {[name] = true}
	end
	return true
end

-- [group][index] = {small image, big image}.
-- A badge's description is help_badge_<group>_<index>,
-- or text (a key it shares with others) filled with number.
badges = {
	[1] = { -- former staff
		{"1745f43783e.png", "1745f432e33.png"},
	},
	[2] = { -- leaderboard
		{"17435b0098c.png", "1745a88ffce.png"}, -- 1
		{"17435b03030.png", "1745a892d25.png"}, -- 2
		{"17435b06052.png", "1745a89eb17.png"}, -- 3
		{"17435af7df1.png", "1745a89bc52.png"}, -- 4
		{"17435afd7c2.png", "1745a899776.png"}, -- 5
	},
	[3] = { -- weekly podium
		{"1745a660504.png", "1745a6bfa2c.png"},
	},
	[4] = { -- hour records
		{"1745a5547a9.png", "1745afa8577.png", text = "help_badge_hourly", number = 30},
		{"1745a53f4c9.png", "1745afac029.png", text = "help_badge_hourly", number = 35},
		{"1745a5506b3.png", "1745afaf043.png", text = "help_badge_hourly", number = 40},
		{"1745a54a1e3.png", "1745afb4333.png", text = "help_badge_hourly", number = 45},
		{"1745a541bdd.png", "1745afc2c32.png", text = "help_badge_hourly", number = 50},
		{"1745a54869e.png", "1745afc5c2e.png", text = "help_badge_hourly", number = 55},
		{"img@19fbafba2e9", "img@19fbafb9def", text = "help_badge_hourly", number = 60},
		{"img@19fbafbacec", "img@19fbafba7b4", text = "help_badge_hourly", number = 65},
		{"img@19fbafbbcac", "img@19fbafbb1ce", text = "help_badge_hourly", number = 70},
	},
	[5] = { -- discord
		{"1746ef93af1.png", "1746ef8f813.png"},
	},
	[6] = { -- records
		{"1755b8540b8.png", "1755b851704.png"}, -- 1
		{"1755b858a36.png", "1755b85628e.png", text = "help_badge_fastest", number = 5},
		{"1755b85f345.png", "1755b85cc7e.png", text = "help_badge_fastest", number = 10},
		{"1755b865284.png", "1755b861ef0.png", text = "help_badge_fastest", number = 15},
		{"1755baac7c8.png", "1755baa9e31.png", text = "help_badge_fastest", number = 20},
		{"1755bab889c.png", "1755bab5995.png", text = "help_badge_fastest", number = 25},
		{"1755babf3c0.png", "1755babbd2d.png", text = "help_badge_fastest", number = 30},
		{"1755bac4ab9.png", "1755bac1ed3.png", text = "help_badge_fastest", number = 35},
		{"1755bacbdd6.png", "1755bac996d.png", text = "help_badge_fastest", number = 40},
		{"img@19fbaf8e63a", "img@19fbaf51523", text = "help_badge_fastest", number = 45},
		{"img@19fbaf8d35c", "img@19fbaf51cbd", text = "help_badge_fastest", number = 50},
		{"img@19fbaf8dacf", "img@19fbaf521e0", text = "help_badge_fastest", number = 55},
		{"img@19fbaf8dfab", "img@19fbaf526c6", text = "help_badge_fastest", number = 60},
	},
	[7] = { -- Lemonade Event
		{"img@197eae1e011", "img@197eae1cec8"},
	},
	[8] = { -- Halloween Event
		{"img@19a0404cea1", "img@19a04047b46"},
	},
	[9] = { -- Christmas Event
		{"img@1a24e4b3c3a", "img@1a24e4b3617"},
	},
	[10] = { -- map reviews
		{"img@1a2b29532ac", "img@1a2b294d26f", text = "help_badge_reviews", number = 10},
		{"img@1a2b29507e7", "img@1a2b294cbea", text = "help_badge_reviews", number = 20},
		{"img@1a2b2952981", "img@1a2b294c6d2", text = "help_badge_reviews", number = 30},
		{"img@1a2b2952242", "img@1a2b294c1a9", text = "help_badge_reviews", number = 40},
		{"img@1a2b294f600", "img@1a2b294bbb9", text = "help_badge_reviews", number = 50},
		{"img@1a2b2951a72", "img@1a2b294b443", text = "help_badge_reviews", number = 60},
		{"img@1a2b294f0e2", "img@1a2b294abf0", text = "help_badge_reviews", number = 70},
		{"img@1a2b294ec01", "img@1a2b2947ceb", text = "help_badge_reviews", number = 80},
		{"img@1a2b294e077", "img@1a2b2949a43", text = "help_badge_reviews", number = 90},
		{"img@1a2b294db7b", "img@1a2b2948ba7", text = "help_badge_reviews", number = 100},
	},
}

-- a badge's description in every language, styled by fn (TR.derive)
function badgeText(group, index, fn)
	local badge = badges[group][index]
	return TR.derive(badge.text or "help_badge_" .. group .. "_" .. index, function(text)
		return fn(badge.number and string.format(text, badge.number) or text)
	end)
end

function giveBadge(file, player, group, badge, best)
	local list = badges[group]
	if not list or badge ~= 0 and not list[badge] then return false end

	local current = file.badges[group]
	if current == badge or best and current > badge then return false end

	file.badges[group] = badge
	if badge > 0 then
		NewBadgeInterface:show(player, group, badge)
	end
	return true
end

function actionTarget(name)
	return in_room[name] and room.playerList[name] and players_file[name]
end

-- tells the bots a packet's change is in a player's saved data, and where
function actionSaved(kind, name, key)
	sendPacket(
		"common", packets.rooms.action_saved,
		kind .. "\000" .. name .. "\000" .. key .. "\000" .. room.shortName
	)
end

titles = {
	piglet = {
		code = "T_496",
		requirement = 6000,
		field = "tc" -- map count
	},
	checkpoint = {
		code = "T_497",
		requirement = 3000,
		field = "cc" -- checkpoint count
	},
	press_m = {
		code = "T_498",
		requirement = 1500,
		field = "tc"
	}
}

local data_migrations = {
	["0.0"] = function(player, data)
		data.parkour = data.modules.parkour
		data.drawbattle = data.modules.drawbattle

		data.modules = nil

		data.parkour.v = "0.1" -- version
		data.parkour.c = data.parkour.cm -- completed maps

		data.parkour.cm = nil
	end,
	["0.1"] = function(player, data)
		data.parkour.v = "0.2"
		data.parkour.ckpart = 1 -- particles for checkpoints (1 -> true, 0 -> false)
		data.parkour.mort = 1 -- /mort hotkey
		data.parkour.pcool = 1 -- power cooldowns
		data.parkour.pbut = 1 -- powers button
		data.parkour.keyboard = (room.playerList[player] or room).community == "fr" and 0 or 1 -- 1 -> qwerty, 0 -> azerty
	end,
	["0.2"] = function(player, data)
		data.parkour.v = "0.3"
		data.parkour.killed = 0
	end,
	["0.3"] = function(player, data)
		data.parkour.v = "0.4"
		data.parkour.hbut = 1 -- help button

		data.parkour.congrats = 1 -- congratulations message
	end,

	["0.4"] = function(player, data)


		data.parkour.v = "0.5"
		data.parkour.troll = 0
	end,
	["0.5"] = function(player, data)
		data.parkour.v = "0.6"
		data.parkour.week_c = 0 -- completed maps this week
		data.parkour.week_r = last_weekly_reset_ts -- last week reset
		data.parkour.hour_c = 0 -- completed maps this hour
		data.parkour.hour_r = os.time() + 60 * 60 * 1000 -- next hour reset
		data.parkour.help = 0 -- doesn't want help?
	end,
	["0.6"] = function(player, data)
		data.parkour.v = "0.7"
		data.parkour.keys = {}
		data.parkour.badges = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0}
	end,
	["0.7"] = function(player, data)
		data.parkour.v = "0.8"
		data.parkour.badges[13] = 0
		data.parkour.badges[14] = 0
	end,
	["0.8"] = function(player, data)
		data.parkour.v = "0.9"

		local old_badges = data.parkour.badges
		local new_badges = {0, 0, 0, 0, 0, 0}

		-- the old list's index of each group's badges (staff, leaderboard, weekly, hour records, discord)
		local old_ids = {{1}, {2, 3, 4, 5, 6}, {7}, {8, 9, 10, 11, 12, 13}, {14}}
		for i = 1, 5 do
			for j = #old_ids[i], 1, -1 do
				if old_badges[ old_ids[i][j] ] == 1 then
					new_badges[i] = j
					break
				end
			end
		end

		data.parkour.badges = new_badges
	end,
	["0.9"] = function(player, data)
		data.v = 0 -- better

		data.c = data.parkour.c -- completed maps
		data.killed = data.parkour.killed -- sanction end
		data.kill = data.parkour.troll -- last sanction duration
		data.keys = data.parkour.keys -- power keys
		data.week = {data.parkour.week_c, data.parkour.week_r} -- maps this week
		data.hour_r = os.time()
		data.hour = {} -- maps in the last hour
		data.badges = data.parkour.badges -- badges
		data.settings = {
			data.parkour.ckpart, -- particle checkpoints (1) or flags (0)
			data.parkour.mort, -- M (1) or DEL (0) or /mort
			data.parkour.pcool, -- show power cooldowns
			data.parkour.pbut, -- show powers button
			data.parkour.keyboard, -- qwerty (1) or azerty (0)
			data.parkour.hbut, -- show help button
			data.parkour.congrats, -- show congratulations messages
			data.parkour.help -- show no help line
		}
		-- data.commu = "en"
		-- data.room = "en-#parkour1"
		-- data.langue = "en"
		-- data.spec = nil
		-- data.banned = nil
		-- data.private_maps = nil
		-- data.hidden = nil

		data.parkour = nil
		data.drawbattle = nil
	end,
	[0] = function(player, data)
		data.v = 1

		data.report = true
		-- data.namecolor = nil
	end,
	[1] = function(player, data)
		data.v = 2

		for index = 1, 8 do
			if not data.settings[index] then
				if index == 5 then -- keyboard
					data.settings[index] = (room.playerList[player] or room).community == "fr" and 0 or 1
				elseif index >= 1 and index <= 7 then
					data.settings[index] = 1
				else
					data.settings[index] = 0
				end
			end
		end
	end,
	[2] = function(player, data)
		data.v = 3

		data.tc = 0 -- map counter for titles
		data.cc = 0 -- checkpoint counter for titles
	end,
	[3] = function(player, data)
		data.v = 4

		data.settings[2] = (data.settings[2] == 1 and 77 or 46)
	end,
	[4] = function(player, data)
		data.v = 5

		data.bancount = 0
		data.lastsanction = nil
		data.bannedby = nil
		--data.playerid = tfm.get.room.playerList[player].id
	end,
	[5] = function(player, data)
		data.v = 6

		data.coins = math.floor(data.c * 0.10)
		data.skins = { ["1"] = 1, ["2"] = 1, ["7"] = 1, ["28"] = 1, ["46"] = 1 }

		-- small box, big box, trampoline, balloon, choco, cloud, rip
		data.cskins = { 1, 2, 7, 28, 46 }
	end,
	[6] = function(player, data)
		data.v = 7
		data.quests = {}
		--data.killedby
	end,
	[7] = function(player, data)
		data.v = 8
		data.namecolor = nil
		data.settings[4] = 1
		data.settings[6] = 1

		local skins = {}

		for key in next, data.skins do
			if not default_skins[tonumber(key)] then
				skins[1 + #skins] = tonumber(key)
			end
		end

		data.skins = skins
		--data.gifts = nil
		--data.karma = nil -- who last changed report (!karma)
	end,
	[8] = function(player, data)
		data.v = 9
		data.cskins[6] = 57
		data.cskins[7] = 90
	end,
	[9] = function(player, data)
		data.v = 10
		data.cskins[8] = 1
		data.powers = {}
	end,
	[10] = function(player, data)
		data.v = 11
		data.cskins[9] = 34
		--data.ownshop = nil
		--data.claim = nil
		--data.kick = nil -- the kick's end (ms), 1 forever
	end,
	[11] = function(player, data)
		data.v = 12
		data.cpower = data.cskins[8] -- currently equipped shop power

		-- reset equipped skins
		data.cskins = {}
		data.cslen = {0,0,0,0,0,0,0,0,0}

		local powers = data.powers
		local powuse = {}

		for i=1, #powers do
			powuse[i] = math.floor(((powers[i] * 100) % 100) + 0.5)
			powers[i] = math.floor(powers[i])
		end

		data.powuse = powuse
		data.ec = {data.gifts or 0} -- event coins
		data.ec[1] = data.ec[1] % 30 -- subtract gifts "spent"
		if data.ec[1] == 0 then data.ec[1] = nil end
		data.gifts = nil

		-- migrate skin ids
		local migrate_id
		for i=1, #data.skins do
			migrate_id = shop_migrate_ids[tostring(data.skins[i])]
			if migrate_id then
				data.skins[i] = migrate_id
			end
		end
	end,
	[12] = function(player, data)
		data.v = 13

		local old_quests = data.quests
		local new_quests = {
			0, -- daily skip ts
			0, -- weekly skip ts
			0, -- daily streak ts
			0, -- weekly streak ts
			0, -- daily completions
			0, -- weekly completions
			0, -- daily streak
			0, -- weekly streak
		}
		local quest, offset

		for i=1, 8 do
			quest = old_quests and old_quests[i]
			offset = 8 + 5 * (i - 1)

			if quest then
				new_quests[1 + offset] = quest.id -- quest type/id
				new_quests[2 + offset] = quest.ts or 0 -- completion timestamp
				new_quests[3 + offset] = quest.tg -- target
				new_quests[4 + offset] = quest.pg -- current progress
				new_quests[5 + offset] = quest.pr or 0 -- extra (e.g. power id)

				if quest.skp then
					new_quests[i > 4 and 2 or 1] = quest.skp
				end
			else
				new_quests[1 + offset] = 0
				new_quests[2 + offset] = 0
				new_quests[3 + offset] = 0
				new_quests[4 + offset] = 0
				new_quests[5 + offset] = 0
			end
		end

		data.quests = new_quests
		data.dc = { 0, 0, 0, 0, 0 } -- completions for each diff
	end,
	[13] = function(player, data)
		data.v = 14
		--data.ev = nil -- the event run ec is from (ecSync)

		-- refund items at their previous prices
		local potion = shop_currencies.halloween_potion.id
		local refund, tab, first = 0
		for id=2014, 2017 do
			tab, first = shop_skins[id].tab, 1
			for i=1, tab - 1 do
				first = first + data.cslen[i]
			end
			if table.removeValue(data.skins, id, 1, #data.skins) then
				refund = refund + 10
			elseif table.removeValue(data.cskins, id, first, first + data.cslen[tab] - 1) then
				data.cslen[tab] = data.cslen[tab] - 1
				refund = refund + 10
			end
		end

		if refund > 0 then
			data.ec[potion] = data.ec[potion] + refund
			for i=1, potion - 1 do
				data.ec[i] = data.ec[i] or 0
			end
		end
	end,
	[14] = function(player, data)
		data.v = 15
		-- data.be = nil -- badge group shown with F2, nil for a random one
		-- data.poll41, data.poll42 = nil -- poll maps reviewed without and with checkpoints (pdata.lua's poll)
		-- data.trackx, data.tracky = nil -- the power tracker's position, nil
		-- for the default (175, 25); from tracki (1 left, 2 center, 3 right)
		if data.tracki == 1 then
			data.trackx = -225
		elseif data.tracki == 3 then
			data.trackx = 575
		end
		data.tracki = nil

		-- hour: from a list of 10 s units after hour_r (negative ones too, as
		-- hour_r moved forward) to a string, by adding each completion again
		local list, reset = data.hour, data.hour_r
		data.hour = ""
		if type(list) == "table" and type(reset) == "number" then
			for i=1, #list do
				if type(list[i]) == "number" then
					pdataFunctions.hourAdd(data, reset + list[i] * 10000)
				end
			end
		end

		-- skins: bought (skins, and cskins' skins but the defaults) and
		-- equipped (cskins) as bitfields; cslen is gone.
		-- The balloon tab's default (28) was the bubble from 400 maps, which
		-- is its own skin now (2019).
		local bubble = (tonumber(data.c) or 0) >= 400
		local bought, worn = {}, {}
		if type(data.skins) == "table" then
			for i=1, #data.skins do
				bought[#bought + 1] = data.skins[i]
			end
		end
		if type(data.cskins) == "table" then
			for i=1, #data.cskins do
				worn[i] = data.cskins[i]
				if not default_skins[worn[i]] then
					bought[#bought + 1] = worn[i]
				elseif bubble and worn[i] == 28 then
					worn[i] = 2019
				end
			end
		end
		data.skins = pdataFunctions.skinBits(bought)
		data.cskins = pdataFunctions.skinBits(worn)
		data.cslen = nil

		-- quests: times in minutes since 2020, written again in ms
		local quests = data.quests
		if type(quests) == "table" then
			for i=1, 8 do
				pdataFunctions.questTs(data, i, tonumber(quests[10 + 5 * (i - 1)]) or 0)
			end
			for _, i in next, {1, 5} do
				pdataFunctions.questSkipped(data, i, tonumber(quests[i > 4 and 2 or 1]) or 0)
				pdataFunctions.questStreakTs(data, i, tonumber(quests[i > 4 and 4 or 3]) or 0)
			end
		end

		-- keys: a char per key slot (pdata.lua's keySet).
		-- Powers 1-16 keep their slots, and their old 0 (the default) is "_".
		-- Kill key (was settings[2]) goes to slot 26.
		-- Interfaces are slots 19-24 (settings[9] turned them all off).
		local old, settings = data.keys, data.settings
		local keys, count = {}, {}
		if type(old) == "table" then
			for i=1, #old do
				local code = tonumber(old[i]) or 0
				keys[i] = code > 0 and code or 1
				count[keys[i]] = (count[keys[i]] or 0) + 1
			end
		end
		-- the keys a hotkey fired before: the menus (unless turned off), F
		-- and the kill key
		local menu_off = settings[9] == 1
		local kill = tonumber(settings[2]) or 77
		local live = {[70] = true, [kill] = true}
		if not menu_off then
			for _, code in next, {72, 76, 79, 80, 190, 188} do
				live[code] = true
			end
		end
		data.keys = ""
		for i=1, math.min(#keys, 16) do
			local code = keys[i]
			-- powers put on one spare key together (two could share one) are
			-- unwanted, and a hotkey keeps its key
			if code > 1 and (count[code] > 1 or live[code]) then
				code = 0
			end
			pdataFunctions.keySet(data, i, code)
		end
		-- Slot 3 fired the equipped shop power (cpower) and is snowball's now.
		-- That power's slot (28 + its id, no default) gets slot 3's key, and
		-- snowball gets none.
		local cpower = tonumber(data.cpower)
		if cpower and cpower >= 2 and cpower <= 8 then
			local code = pdataFunctions.keySlot(data, 3)
			pdataFunctions.keySet(data, 28 + cpower, code == 1 and 69 or code)
			pdataFunctions.keySet(data, 3, 0)
		end
		data.cpower = nil
		if menu_off then
			for slot=19, 24 do
				pdataFunctions.keySet(data, slot, 0)
			end
		end
		if kill ~= 77 then
			pdataFunctions.keySet(data, 26, kill)
		end

		-- settings: in the options' order (SET), without the checkpoint style
		-- (never read), the kill key (keys) and the menu keys' switch
		data.settings = {}
		for i, old_index in next, {5, 3, 4, 6, 7, 8} do
			data.settings[i] = tonumber(settings[old_index]) or (old_index == 8 and 0 or 1)
		end
	end,
}

slow_save_logs = 0 -- debug_log packets sent about slow saves, at most 3 a room

function savePlayerData(player, immediate)
	if not players_file[player] then return end
	if not immediate then
		save_queue = save_queue or {}
		save_queue[player] = true
		queueAfter()
		return
	end

	-- each step timed: a save sometimes stalls for ~40 ms, report which step
	local started = os.time()
	eventPlayerDataUpdated(player, players_file[player])
	local encoding = os.time()
	local raw = json.flat_encode(players_file[player])
	local saving = os.time()
	system.savePlayerData(player, raw)
	local now = os.time()

	if now - started >= 10 and slow_save_logs < 3 then
		slow_save_logs = slow_save_logs + 1
		sendPacket(
			"common", packets.rooms.debug_log,
			room.shortName .. "\000" ..
			"slow save: " .. player .. ", updated " .. (encoding - started) ..
			" ms, encode " .. (saving - encoding) ..
			" ms, savePlayerData " .. (now - saving) ..
			" ms, " .. #raw .. " bytes, unique " .. (room.uniquePlayers or 0)
		)
	end
end

local function updateData(player, data)
	-- migrations can use file functions (e.g. hourAdd)
	setmetatable(data, pdataFunctions)

	if not data.v and not data.parkour then
		if data.modules then
			data.parkour = {v = "0.0"}
		else
			data.parkour = {
				v = "0.1", -- version
				c = 0 -- completed maps
			}
		end
	end

	local migration = data_migrations[data.v or data.parkour.v or "0.0"]
	while migration do
		migration(player, data)
		migration = data_migrations[data.v or data.parkour.v]
	end
end

-- Player data is a flat object (strings, numbers, booleans and lists of
-- numbers), json.flat_decode reads it much faster than json.decode, which is
-- only used for what it can't read (escaped strings, nested tables...).
-- Returns nil if the data is corrupt.
local function decodePlayerData(raw)
	local data = json.flat_decode(raw)
	if data then return data end

	local done
	done, data = pcall(json.decode, raw)
	if done and type(data) == "table" then
		return data
	end
	print(data)
end

-- Parses the data of a player who isn't in the room (used by requestPlayerData)
-- Returns nil if the data is corrupt
function parseOutPlayerData(player, data)
	if data == "" then
		data = {}
	else
		data = decodePlayerData(data)
		if not data then return end
	end

	if data.v ~= data_version then
		updateData(player, data)
	end

	data.settings.__len = settings_length
	setmetatable(data, pdataFunctions)
	data:hourClean(os.time())
	return data
end

-- Parses the data of a player who joined the room (used by requestPlayerData)
function parseRoomPlayerData(player, data)
	if players_file[player] then return end

	if data == "" then
		data = {}
	else
		data = decodePlayerData(data)

		if not data then
			TR.chat("corrupt_data", player)
			return
		end
	end

	if data.v ~= data_version then
		updateData(player, data)
	end

	if ranks.hidden[player] then
		data.hidden = true
	end

	local commu = data.commu or room.community
	if not data.hidden then
		online[player] = commu
	else
		hidden[player] = commu
	end

	players_file[player] = data
	data.room = room.name
	data.settings.__len = settings_length
	data.badges.__len = #badges
	setmetatable(data, pdataFunctions)

	local playerObj = room.playerList[player]

	if playerObj then
		data.commu = playerObj.community
		data.playerid = playerObj.id
	end

	local event_coins = data:ecSync()
	if event_coins and event_coins > 0 then
		TR.chat("event_over", player, event_coins)
	end

	Quests.trigger_load(player, data)
	data:hourClean(os.time())
	savePlayerData(player)
	eventPlayerDataParsed(player, data)
end

onEvent("SavingFile", function(id, data, name)
	id = id or tostring(files[name])
	local new_data = filemanagers[id]:dump(data)
	if not new_data then return end
	system.saveFile(new_data, id)
end)

-- While the server doesn't answer file loads (e.g. a community server
-- restart), it holds them and answers them all at once when it's back, and
-- decoding every answer in one cycle pauses the room. So a new load waits for
-- the previous one's answer (or FILE_LOAD_TIMEOUT), and an answer that comes
-- within FILE_ANSWER_GAP of a decoded one is dropped: loads are 10.5s+ apart,
-- so only held answers come that close.
local FILE_LOAD_TIMEOUT = 60000
local FILE_ANSWER_GAP = 5000
local file_requested -- when the load nobody answered yet was requested
local file_decoded -- when the last answer was decoded

onEvent("FileLoaded", function(id, data)
	local now = os.time()
	file_requested = nil
	if file_decoded and now - file_decoded < FILE_ANSWER_GAP then return end
	file_decoded = now
	-- the next load's answer must not be dropped
	if next_file_load < now + FILE_ANSWER_GAP then
		next_file_load = now + FILE_ANSWER_GAP
	end

	data = filemanagers[id]:load(data)
	eventGameDataLoaded(data, id)
end)

onEvent("Loop", function()
	local now = os.time()
	if file_requested and now < file_requested + FILE_LOAD_TIMEOUT then return end
	if now >= next_file_load then
		local file_id
		if file_schedule then
			local name = next(file_schedule)
			if name then
				file_id = files[name]
				file_schedule[name] = nil
			end
			if not next(file_schedule) then
				file_schedule = nil
			end
		end
		if not file_id then
			file_id = file_queue[file_index]
			file_index = file_index % total_files + 1
		end
		system.loadFile(file_id)
		file_requested = now
		next_file_load = now + math.random(10500, 13000)
	end
end)

-- this event is called after an event that queued a save (queueAfter)
-- we save here using 2nd parameter (immediate save)
-- this is to avoid saving same player too many times in a single event
onEvent("After", function()
	if not save_queue then return end
	for player in next, save_queue do
		savePlayerData(player, true)
	end
	save_queue = nil
end)

onEvent("GameStart", function()
	system.loadFile(file_queue[file_index])
	local ts = os.time()
	file_requested = ts

	next_file_load = ts + math.random(10500, 15500)
	file_index = file_index % total_files + 1

	-- os.date is weird in tfm, *t accepts seconds, %d/%m/%Y accepts ms
	-- so we just don't use it here
	local a_week = 7 * 24 * 60 * 60 * 1000
	last_weekly_reset_ts = WEEKLY_RESET_INIT + a_week * math.floor((ts - WEEKLY_RESET_INIT) / a_week)
end)

onEvent("NewPlayer", function(player)
	players_file[player] = nil -- don't cache lol

	if player:sub(1, 1) == "*" then
		enableSpecMode(player, true)
	else
		requestPlayerData(player, PDATA_JOIN)
	end
end)

onEvent("PlayerDataParsed", function(player, data)
	if data.week[2] ~= last_weekly_reset_ts then
		-- TODO can remove this after aug 5 
		if not tonumber(data.week[2]) and last_weekly_reset_ts == WEEKLY_RESET_INIT then
			return
		end

		data.week[1] = 0
		data.week[2] = last_weekly_reset_ts
		savePlayerData(player)
	end
end)

onEvent("PacketReceived", function(channel, id, packet)
	if channel ~= "bots" then return end

	if id == packets.bots.remote_command then
		local targetPlayer, targetRoom, command, executer = string.match(packet, "([^\000]+)\000([^\000]+)\000([^\000]+)\000([^\000]*)")

		if not in_room[targetPlayer] and targetRoom ~= room.name then
			return
		end

		executer = executer == "" and "Parkour#0568" or executer
		eventChatCommand(executer, command)

	elseif id == packets.bots.update_pdata then
		local player, fields = string.match(packet, "([^\000]+)\000([^\000]+)")
		local pdata = players_file[player]
		if not in_room[player] or not pdata then
			return
		end

		local key, value, done, parsed
		for fieldPair in fields:gmatch('([^\001]+)') do
			key, value = fieldPair:match('([^\002]+)\002([^\002]+)')
			done, parsed = pcall(json.decode, value)
			if not done then
				sendPacket(
					"common", packets.rooms.update_error,
					player .. "\000" .. key .. "\000" .. value
				)
				return
			end

			if key == "badges" then
				local p_badges = pdata.badges
				for index = 1, #parsed do
					if parsed[index] ~= p_badges[index] then
						NewBadgeInterface:show(
							player, index, math.max(parsed[index] or 1, 1)
						)
					end
				end
			end

			pdata[key] = parsed

			if key == "killed" then
				checkKill(player)
			end
		end

		pdata:hourClean(os.time())
		savePlayerData(player)
	end
end)
end