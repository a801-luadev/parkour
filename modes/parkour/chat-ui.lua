-- Stuff related to the chat (not keyboard nor interface)

-- the colour each chat line starts with, for lines sent from many files, global/ or init.lua
TR.style{
	insufficient_coins = "<v>[#] <r>",
	killed = "<v>[#] <r>",
	cooldown = "<v>[#] <r>",
	new_lang = "<v>[#] <d>",
	verify_sent = "<v>[#] <j>",
	min_players = "<r>",
	tribe_house = "<r>",
	invalid_syntax = "<r>",
	emergency_mode = "<r>",
	insufficient_event_coins = "<r>",
	nohelp = "<r>",
	powers_disabled = "<r>",
	mod_apps = "<j>",
	mapper_apps = "<j>",
	report = "<j>",
	tribe_house_review = "<j>",
	donate = "<vp>",
	powers_enabled = "<vp>",
	finished = "<d>",
	unlocked_power = "<ce>",
	unlocked_skin = "<ce>",
	welcome = "<n>",
	resumed_events = "<n2>",
	paused_events = "<cep>",
	mapper_event = "<CE>",
	forum_topic = "<rose>",
	anniversary_start = "<rose>",
	anniversary_end = "<rose>",
	anniversary = "<bv>",
	room_name_length = "<ROSE>",
}

local fastest = {}

local setNameColor

do
local fetching_player_room = {}
local roompw = {}
local init_time = os.time()
local visitors = { _len=0 }

onEvent("RoomDataLoaded", function(player, commu, room_name)
	local requesters = fetching_player_room[player]
	if not requesters then return end
	fetching_player_room[player] = nil

	for requester in next, requesters do
		if commu then
			sendChatFmt("<d>%s<n>'s community: <d>%s", requester, player, commu)
		end
		if room_name then
			sendChatFmt("<d>%s<n>'s room: <d>%s", requester, player, room_name)
		end
	end
end)

onEvent("PlayerDataTimeout", function(player, kind)
	if kind ~= PDATA_ROOM then return end

	local requesters = fetching_player_room[player]
	if not requesters then return end
	fetching_player_room[player] = nil

	for requester in next, requesters do
		sendChatFmt("<d>%s<n> is offline.", requester, player)
	end
end)

onEvent("NewGame", function()
	fastest = {}

	if is_tribe then
		TR.chat("tribe_house")
		TR.chat("tribe_house_review")
	elseif room.uniquePlayers < min_save then
		TR.chat("min_players", nil, room.uniquePlayers, min_save)
	end

	less_life_quest = {}

	for player in next, in_room do
		if player:sub(1, 1) ~= "*" then
			Quests.trigger_map(player)
		end
	end
end)

onEvent("NewPlayer", function(player)
	if levels then
		if is_tribe then
			TR.chat("tribe_house", player)
			TR.chat("tribe_house_review", player)
		elseif room.uniquePlayers < min_save then
			TR.chat("min_players", player, room.uniquePlayers, min_save)
		end
	end
	
	if not visitors[player] and visitors._len < 50 then
		visitors[player] = os.time()
		visitors._len = visitors._len + 1
		visitors[visitors._len] = player
	end

	if roompw and roompw.password then
		tfm.exec.setRoomPassword(roompw.password)
	end
end)

onEvent("PlayerLeft", function(player)
	if roompw and roompw.password then
		tfm.exec.setRoomPassword(roompw.password)
	end
end)

onEvent("PlayerCompleted", function(player, info, file)
	local id = info.id

	victory[player] = os.time() + 10000 * (1 + math.max(0, file.bancount or 0))

	-- If the player joined the room after the map started,
	-- eventPlayerWon's time is wrong. Also, eventPlayerWon's time sometimes bug.
	local taken = (os.time() - (times.generated[player] or times.map_start)) / 1000
	local first = not fastest.record

	if first or taken < fastest.record then
		local old = fastest.player

		fastest.record = taken
		fastest.player = player
		fastest.submitted = nil

		if old and in_room[old] then
			setNameColor(old)
		end
	end

	setNameColor(player) -- just in case PlayerRespawn triggers first

	if file.settings[SET.announcements] == 0 then
		TR.chat("finished", player, player, taken)
	end

	for _player in next, in_room do
		if players_file[_player] and players_file[_player].settings[SET.announcements] == 1 then
			TR.chat("finished", _player, player, taken)
		end
	end

	eventLeaderboardUpdate(player, taken)

	if stats_enabled then
		local map = tonumber((string.gsub(room.currentMap, "@", "", 1)))
		local packedTime = taken * 1000
		local flags = (first and 1 or 0) + (disable_powers and 4 or 0) + (runFlags[player] or 0)
		local place = roomleaderboard.place

		if taken < 30 then
			sendPacket("common", packets.rooms.suspicious,
				player .. "\000" ..
				id .. "\000" ..
				file.c .. "\000" ..
				packedTime .. "\000" ..
				map .. "\000" ..
				room.shortName .. "\000" ..
				room.uniquePlayers .. "\000" ..
				flags .. "\000" ..
				place
			)
		else
			sendPacket("victory", -1,
				player .. "\001" ..
				id .. "\001" ..
				file.c .. "\001" ..
				packedTime .. "\001" ..
				map .. "\001" ..
				room.shortName .. "\001" ..
				room.uniquePlayers .. "\001" ..
				flags .. "\001" ..
				place .. "\000"
			)
		end
	end

	if is_tribe then
		TR.chat("tribe_house", player)

	elseif not stats_enabled and (room.uniquePlayers < min_save or player_count < min_save) then
		TR.chat(
			"min_players",
			player,
			math.min(room.uniquePlayers, player_count),
			min_save
		)

	elseif stats_enabled then
		local power
		for id = 1, #powers do
			power = powers[id]

			if file.c == power.maps then
				for _player in next, in_room do
					TR.chat("unlocked_power", _player, player, TR.get(power.name, _player))
				end
				break
			end
		end

		local skin
		for index = 1, #map_skins do
			skin = shop_skins[ map_skins[index] ]
			if file.c == skin.maps then
				for _player in next, in_room do
					TR.chat("unlocked_skin", _player, player, TR.get(shop_tabs[skin.tab], _player))
				end
			end
		end
	end
end)

do
	local function fn(player, args)
		local link = links[args[0]]
		if not link then return end
		tfm.exec.chatMessage("<rose>" .. link, player)
	end

	for name in next, links do
		newCmd({ name = name, fn = fn })
	end

	onEvent("RawTextAreaCallback", function(id, player, callback)
		if links[callback] then
			tfm.exec.chatMessage("<rose>" .. links[callback], player)
		end
	end)
end

newCmd({ name = "verify",
	fn = function(player, args)
		if args._len < 1 or #args[1] > 60 or args[1]:sub(1, 3) ~= "tfm" then
			return TR.chat("invalid_syntax", player)
		end
		if not checkCooldown(player, "verify", 120 * 1000) then
			return TR.chat("cooldown", player)
		end
		local info = room.playerList[player]
		sendPacket("common", packets.rooms.verify, player .. "\000" .. (info and info.id or 0) .. "\000" .. args[1])
		TR.chat("verify_sent", player)
	end
})

newCmd({ name = {"version", "v"},
	fn = function(player, args)
		-- builder.py replaces the placeholder with the build's version
		tfm.exec.chatMessage("<v>[#] <d>__BUILD_VERSION__", player)
	end })

newCmd({ name = "pause",
	rank = "admin",
	log = true,
	fn = function(player, args)
		local total = tonumber(args[1]) or 31
		local finish = os.time() + (total - usedRuntime)
		while os.time() < finish do end
		tfm.exec.chatMessage("<v>[#] <d>used " .. (total - usedRuntime) .. "ms of runtime", player)
	end })

newCmd({ name = "runtime",
	rank = "admin",
	fn = function(player, args)
		tfm.exec.chatMessage("<v>[#] <d>used " .. usedRuntime .. "ms for cycle " .. (cycleId - startCycle) .. " and spent total of " .. totalRuntime .. "ms", player)
	end })

newCmd({ name = "crash",
	rank = "admin",
	fn = function(player, args)
		-- Puts the room in emergency mode, to test it.
		-- It can't be logged as a command since it never returns, so the
		-- crash message tells who did it
		local msg = args._len > 0 and table.concat(args, " ") or "test crash"
		error(msg .. " (by " .. player .. ")", 0)
	end })

newCmd({ name = "afk",
	rank = "admin",
	fn = function(player, args)
		enterAfk(player)
	end })

newCmd({ name = "npcwin",
	rank = "admin",
	fn = function(player, args)
		-- three pages going round, like a village shop's: trading does nothing outside villages
		local coins, gifts = shop_currencies.coins, shop_currencies.gifts
		local pages = {
			{message = "npc_sell_badge", left_image = coins.npc_img, left_amount = 450, right_image = badges[2][1][2], right_amount = 1},
			{message = "npc_sell_skin", left_image = gifts.img, left_amount = 30, right_image = shop_skins[1].shop_img, right_amount = 1},
			{message = "npc_sell_power", left_image = coins.npc_img, left_amount = 100, right_image = shop_currencies.lemonade.img, right_amount = 5, right_disabled = true},
		}
		for index = 1, 3 do
			local page = pages[index]
			page.name = args[1] or "Parkour"
			page.right_button = "buy"
			page.index, page.count = index, 3
			page.prev = pages[index == 1 and 3 or index - 1]
			page.next = pages[index == 3 and 1 or index + 1]
		end
		NPCInterface:show(player, pages[1])
	end })

newCmd({ name = "completequest",
	rank = "admin",
	fn = function(player, args)
		-- the completed quest window for 5s, like a real completion's: !completequest [weekly] [prize]
		local isWeekly = args[1] == "weekly"
		local prize = tonumber(args[isWeekly and 2 or 1]) or (isWeekly and 100 or 20)
		CompletedQuestsInterface:show(player, isWeekly, prize)
		addNewTimer(5000, function()
			if CompletedQuestsInterface.open[player] then
				CompletedQuestsInterface:remove(player)
			end
		end)
	end })

do
	-- a whole number from a command argument
	local function integer(arg)
		local n = tonumber(arg)
		return n and n % 1 == 0 and n
	end

	-- an event coin by its name or id (shop_currencies, coins aren't one): its name and id
	local function eventCoin(arg)
		local id = integer(arg)
		arg = string.lower(arg)
		for name, currency in next, shop_currencies do
			if currency.id > 0 and (currency.id == id or name == arg) then
				return name, currency.id
			end
		end
	end

	local function colorText(color)
		return color and string.format("<font color='#%06x'>#%06x</font>", color, color) or "none"
	end

	-- what !give <name> <thing> changes: {its arguments, fn}
	-- fn returns what changed, false when nothing is to be saved,
	-- or nil and why (nil alone: the usage line)
	local give = {
		coins = {"<amount>", function(player, target, file, args)
			local amount = integer(args[3])
			if not amount then return end
			local old = file.coins
			file.coins = old + amount
			return string.format("coins %s → %s", old, file.coins)
		end},

		maps = {"[add|sub|set] <count>", function(player, target, file, args)
			local action, count = args[3] and args[3]:lower(), integer(args[4])
			-- just a count: added
			if integer(args[3]) then
				action, count = "add", integer(args[3])
			end
			if not count then return end
			local old = file.c
			if action == "add" then file.c = old + count
			elseif action == "sub" then file.c = old - count
			elseif action == "set" then file.c = count
			else return end
			return string.format("maps %s → %s", old, file.c)
		end},

		badge = {"<group> <badge>", function(player, target, file, args)
			local group, badge = integer(args[3]), integer(args[4])
			if not group or not badge then return end
			local old = file.badges[group]
			if giveBadge(file, target, group, badge) then
				return string.format("badge %s: %s → %s", group, tostring(old), badge)
			elseif old == badge then
				return nil, "they already have that badge"
			end
			return nil, string.format("there's no badge %s in group %s", badge, group)
		end},

		ec = {"<name|id> <amount>", function(player, target, file, args)
			local amount = integer(args[4])
			if not amount then return end
			local name, id = eventCoin(args[3])
			if not name then
				return nil, string.format("there's no event coin %s", args[3])
			end
			local old = file.ec[id] or 0
			if not file:ecAdd(id, amount) then
				return nil, string.format("%s stay %s", name, old)
			end
			return string.format("%s %s → %s", name, old, file.ec[id] or 0)
		end},

		namecolor = {"[#rrggbb|nil]", function(player, target, file, args)
			if not perms[player].set_name_color then
				return nil, "you can't set a player's name color"
			end
			if not args[3] then
				ui.showColorPicker(room.playerList[target].id, player, file.namecolor, target .. "'s namecolor")
				return false
			end

			local old = file.namecolor
			if args[3]:lower() == "nil" then
				file.namecolor = nil
			else
				local color = args[3]:match("^#?(%x%x%x%x%x%x)$")
				if not color then return end
				file.namecolor = tonumber(color, 16)
			end
			setNameColor(target)
			return "name color " .. colorText(old) .. " → " .. colorText(file.namecolor)
		end},
	}

	-- a usage line for the chat: its <args> shown as text
	local function usage(text, player)
		sendChatFmt("<r>!give " .. string.gsub(text, "<", "&lt;"), player)
	end

	newCmd({ name = "give",
		perm = "give_command",
		min_args = 2,
		fn = function(player, args, cmd)
			local target = capitalize(args[1])
			if not string.find(target, "#", 1, true) then
				target = target .. "#0000"
			end
			local file = actionTarget(target)
			if not file then
				return sendChatFmt("<r>%s isn't here, or their data hasn't loaded", player, target)
			end

			local name = string.lower(args[2])
			local thing = give[name]
			if not thing then
				return usage("<name> <coins|maps|badge|ec|namecolor> ...", player)
			end
			local changed, why = thing[2](player, target, file, args)
			if changed == false then return end
			if not changed then
				if why then return sendChatFmt("<r>" .. why, player) end
				return usage("<name> " .. name .. " " .. thing[1], player)
			end

			sendChatFmt("%s: %s", player, target, changed)
			savePlayerData(target)
			chatlogCmd(cmd, player, args)
			logCmd(cmd, player, args)
		end })
end

newCmd({ name = {"creators", "visitors"},
	perm = "view_creators",
	fn = function(player, args)
		local startIndex = math.max(1, tonumber(args[1]) or 1)
		local endIndex = math.min(startIndex + 9, visitors._len)
	
		local creatorsEndIndex = startIndex - 1

		for i=startIndex, endIndex do
			if visitors[visitors[i]] < init_time + 1000 then
				creatorsEndIndex = i
			end
		end

		tfm.exec.chatMessage(
			("<v>[#] <j>Visitors %s-%s/%s: <ch>%s <bl>%s"):format(
				startIndex, endIndex, visitors._len,
				table.concat(visitors, " ", startIndex, creatorsEndIndex),
				table.concat(visitors, " ", creatorsEndIndex + 1, endIndex)
			), player
		)
	end })

newCmd({ name = "pw?",
	rank = "admin",
	fn = function(player, args)
		tfm.exec.chatMessage("<v>[#] <d>owner: <bl>" .. tostring(roompw.owner), player)
		tfm.exec.chatMessage("<v>[#] <d>password: <bl>" .. tostring(roompw.password), player)
	end })

newCmd({ name = "pw",
	perm = "enable_review",
	fn = function(player, args)
		if not review_mode and not ranks.admin[player] then
			return tfm.exec.chatMessage("<v>[#] <r>You can't set the password of a room without review mode.", player)
		end

		if roompw.owner and roompw.owner ~= player and not ranks.admin[player] then
			return tfm.exec.chatMessage("<v>[#] <r>You can't set the password of this room. Ask " .. roompw.owner .. " to do so.", player)
		end

		local password = table.concat(args, " ")
		tfm.exec.setRoomPassword(password)

		if password == "" then
			roompw.owner = nil
			roompw.password = nil
			return tfm.exec.chatMessage("<v>[#] <d>Room password disabled by " .. player .. ".")
		end
		tfm.exec.chatMessage("<v>[#] <d>Room password changed by " .. player .. ".")
		tfm.exec.chatMessage("<v>[#] <d>You set the room password to: " .. password, player)

		if not roompw.owner then
			roompw.owner = player
		end
		roompw.password = password
	end })

newCmd({ name = "roomlimit",
	min_args = 1,
	fn = function(player, args, cmd)
		if not perms[player] or not perms[player].set_room_limit and not perms[player].set_room_limit_review then return end

		local limit = tonumber(args[1])
		if not limit then
			return TR.chat("invalid_syntax", player)
		end

		local review_only = not perms[player].set_room_limit and perms[player].set_room_limit_review
		if review_only and not review_mode then
			return tfm.exec.chatMessage("<r>Enable review mode first.", player)
		end

		tfm.exec.setRoomMaxPlayers(limit)
		tfm.exec.chatMessage("<v>[#] <d>Set room max players to " .. limit .. ".", player)

		chatlogCmd(cmd, player, args)
		logCmd(cmd, player, args)
	end })

newCmd({ name = {"langue", "lang"},
	fn = function(player, args, cmd)
		if args._len == 0 then
			tfm.exec.chatMessage("<v>[#] <d>Available languages:", player)
			for name, data in next, translations do
				if name ~= "pt" then
					tfm.exec.chatMessage("<d>" .. name .. " - " .. data.fullname, player)
				end
			end
			tfm.exec.chatMessage("<d>Type <b>!langue ID</b> to switch your language.", player)
		elseif players_file[player] then
			local lang = string.lower(args[1])
			if translations[lang] then
				player_langs[player] = translations[lang]
				players_file[player].langue = lang
				TR.chat("new_lang", player)

				savePlayerData(player)
			else
				tfm.exec.chatMessage("<v>[#] <r>Unknown language: <b>" .. lang .. "</b>", player)
			end
		end
	end })

local function forceStats(player)
	count_stats = true
	if player then
		sendChatFmt("count_stats set to true", player)
	end
	updateStatsCount()
	showStats()
end

newCmd({ name = "forcestats",
	perm = "force_stats",
	log = true,
	chatlog = true,
	fn = function(player, args)
		args[1] = room.currentMap
		args[2] = room.xmlMapInfo and room.xmlMapInfo.permCode or -1
		forceStats(player)
	end })

newCmd({ name = "room",
	fn = function(player, args, cmd)
		if args._len == 0 or capitalize(args[1]) == player then
			tfm.exec.chatMessage("<v>[#] <d>" .. room.name, player)
			return
		end

		if not perms[player] or not perms[player].get_player_room then return end

		local fetching = capitalize(args[1])
		if in_room[fetching] then
			tfm.exec.chatMessage("<v>[#] <d>" .. fetching .. " is here ._.", player)
			return
		end

		if not fetching_player_room[fetching] then
			fetching_player_room[fetching] = {}
		end
		fetching_player_room[fetching][player] = true
		requestPlayerData(fetching, PDATA_ROOM)
		logCmd(cmd, player, args)
	end })

onEvent("ColorPicked", function(id, player, color)
	if not perms[player] or not perms[player].set_name_color then return end
	if color == -1 then return end

	for name, data in next, room.playerList do
		if data.id == id then
			local file = players_file[name]
			if not file then
				return tfm.exec.chatMessage("<v>[#] <r>" .. name .. " has left the room :(", player)
			end
			eventChatCommand(player, string.format("give %s namecolor #%06x", name, color))
			return
		end
	end
end)

-- the help lines the profile's [?] links print, as chat lines, by what follows help_
local help_lines = {}
for key in next, translations.en do
	if string.sub(key, 1, 5) == "help_" then
		help_lines[string.sub(key, 6)] = TR.derive(key, function(text)
			return "<v>[#] <d>" .. text
		end)
	end
end

onEvent("ParsedTextAreaCallback", function(id, player, action, args)
	if action == "_help" then
		if help_lines[args] then
			TR.chat(help_lines[args], player)
		end
	elseif action == "room" then
		if args == "nohelp" then
			tfm.exec.chatMessage("<v>[#] <d>*#parkour0nohelp", player)
		else
			tfm.exec.chatMessage("<v>[#] <d>" .. room.name, player)
		end
	end
end)

onEvent("PlayerDataParsed", function(player, data)
	if data.langue and translations[data.langue] then
		player_langs[player] = translations[data.langue]
	end

	Quests.trigger_map(player)

	if data.settings[SET.welcome] == 1 then
		TR.chat("welcome", player)
		tfm.exec.chatMessage("<rose>" .. links.discord, player)
		--TR.chat("forum_topic", player, links.forum)
		TR.chat("report", player)
		--TR.chat("donate", player)

		local now = os.time()
		for key, t in next, app_times do
			if now < t then
				TR.chat(key, player, links[key])
			end
		end
	
		if is_before_anniversary then
			TR.chat("anniversary", player)
		elseif is_anniversary then
			TR.chat("anniversary_start", player)
		elseif is_after_anniversary then
			TR.chat("anniversary_end", player)
		end

		if disable_powers then
			TR.chat("powers_disabled", player)
		end
	end
end)

onEvent("PacketReceived", function(channel, id, packet)
	if channel ~= "bots" then return end

	if id == 4 then -- !announce
		tfm.exec.chatMessage("<vi>[#parkour] <d>" .. packet)
	elseif id == 5 then -- !cannounce
		local commu, msg = string.match(packet, "^([^\000]+)\000(.+)$")
		if commu == room.community then
			tfm.exec.chatMessage("<vi>[" .. commu .. "] [#parkour] <d>" .. msg)
		end
	elseif id == 6 then -- pw request
		if packet == room.shortName then
			if roompw.password then
				sendPacket("common", 5, room.shortName .. "\000" .. roompw.password .. "\000" .. roompw.owner)
			else
				sendPacket("common", 5, room.shortName .. "\000")
			end
		end
	elseif id == 7 then -- remote room announcement
		local targetRoom, targetPlayer, msg = string.match(
			packet,
			"^([^\000]+)\000([^\000]+)\000(.+)$"
		)
		-- an announcement might target a room, a player or both
		if room.name == targetRoom then
			-- targets a room
			tfm.exec.chatMessage(msg)

		elseif players_file[targetPlayer] then
			-- targets a player (regardless of the room)
			tfm.exec.chatMessage(msg, targetPlayer)
		end
	elseif id == packets.bots.player_list then
		if packet ~= "" and room.name ~= packet and string.sub(room.name, 1, #packet + 1) ~= packet .. "-" then
			return
		end

		local names, ids, n = {}, {}, 0
		local pl = room.playerList

		for name in next, in_room do
			n = 1 + n
			names[n] = name
			ids[n] = pl[name] and pl[name].id or 0
		end

		sendPacket(
			"common",
			packets.rooms.player_list,
			room.shortName .. "\000" ..
			room.uniquePlayers .. "\000" ..
			table.concat(names, "\001") .. "\000" ..
			table.concat(ids, "\001")
		)
	elseif id == packets.bots.creators then
		if packet ~= "" and room.name ~= packet and string.sub(room.name, 1, #packet + 1) ~= packet .. "-" then
			return
		end

		local names, n = {}, 0
		local pl = room.playerList
		local name

		for i=1, math.min(visitors._len, 12) do
			name = visitors[i]

			if visitors[name] < init_time + 1000 then
				n = 1 + n
				names[n] = name
			end
		end

		sendPacket(
			"common",
			packets.rooms.creators,
			room.shortName .. "\000" ..
			table.concat(names, "\001")
		)
	elseif id == packets.bots.give_badge then
		local target, group, badge, best = packetFields(packet)
		local file = actionTarget(target)
		group, badge = tonumber(group), tonumber(badge)
		if not group or not badge or not file then return end

		if giveBadge(file, target, group, badge, best == "1") then
			savePlayerData(target)
			actionSaved("badge", target, group .. ":" .. badge)
		end
	elseif id == packets.bots.force_stats then
		local map, mapper = packetFields(packet)
		if map ~= room.currentMap then return end
		forceStats(in_room[mapper] and mapper)
	end
end)
end