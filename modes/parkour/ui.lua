-- Stuff related to the keyboard and game interface (not chat)

-- the colour each chat line starts with
TR.style{
	cant_load_bot_profile = "<v>[#] <r>",
	cant_load_profile = "<v>[#] <r>",
	module_update = "<r>",
}

local interfaces = {
	[72] = HelpInterface,
	[76] = LeaderboardInterface,
	[79] = OptionsInterface,
	[80] = KeybindsInterface,
	[190] = ShopInterface,
	[188] = QuestsInterface,
}
-- hotkeys: keys bound all game, each toggles its interface or calls its fn.
-- A hotkey's slot (keys.lua) is saved data, so it never changes.
-- A default is a key name, or {QWERTY, AZERTY}.
-- icon: the keybinds window's (the interface buttons' images and others).
hotkeys = {
	help = {name = "help", slot = 19, default = "H", interface = HelpInterface, icon = "17136f9eefd.png"},
	leaderboard = {name = "leaderboard", slot = 20, default = "L", interface = LeaderboardInterface, icon = "img@199eabf292b"},
	options = {name = "settings", slot = 21, default = "O", interface = OptionsInterface, icon = "1713705576b.png"},
	powers = {name = "powers", slot = 22, default = "P", interface = KeybindsInterface, icon = "17136ef539e.png"},
	shop = {name = "hotkey_shop", slot = 23, default = ".", interface = ShopInterface, icon = "18b597a932a.png"},
	quests = {name = "hotkey_quests", slot = 24, default = ",", interface = QuestsInterface, icon = "18c3b94e9a4.png"},
	noHelp = {name = "hotkey_noHelp", slot = 25, default = "F", icon = "1722eeef19f.png"},
	kill = {
		name = "hotkey_kill", slot = 26, default = "M", icon = "181dbfe8470.png",
		extra = {slot = 27, default = "Del", label = "hotkey_kill2"},
	},
}
interfaces_ordered = {_count = 0}
update_at = 0
online_staff = {
	next_request = 0,
	next_show = 0,
}
shown_ranks = {"trainee", "mod", "mapper", "manager", "admin"}

function closeAllInterfaces(player)
	for index = 1, interfaces_ordered._count do
		if interfaces_ordered[index].open[player] then
			interfaces_ordered[index]:remove(player)
			break
		end
	end

	if Profile.open[player] then
		Profile:remove(player)
	end
	PowerTracker:remove(player)
	NewBadgeInterface:remove(player)
	if Staff.open[player] then
		Staff:remove(player)
	end
	if NPCInterface.open[player] then
		NPCInterface:remove(player)
	end
	if ReportInterface.open[player] then
		ReportInterface:remove(player)
	end
	PollInterface:remove(player)
	-- they're still in AFK: game.lua's Loop shows it again
	AfkInterface:remove(player)
end

-- whether a window closeAllInterfaces closes is open
function anyInterfaceOpen(player)
	return Window.anyOpen(player)
end

do
	-- player -> who asked for their profile while it loads
	local requests = {}

	local function showTo(player, profile, data)
		if Profile.open[player] then
			Profile:update(player, profile, data)
		else
			closeAllInterfaces(player)
			Profile:show(player, profile, data)
		end
	end

	-- a player's profile (the name as typed), or with no name the player's own
	function showProfile(player, name)
		if not checkCooldown(player, "interfaceTrigger", 500) then return end
		if not heavyAction(player, not Profile.open[player]) then return end
		if not name then return showTo(player, player) end

		local request = capitalize(name)
		if not string.find(request, "#", 1, true) then
			request = request .. "#0000"
		end

		if channels[request] then
			return TR.chat("cant_load_bot_profile", player)
		end

		if players_file[request] then
			showTo(player, request)
		else
			if not requests[request] then
				requests[request] = {}
			end
			requests[request][player] = true
			requestPlayerData(request, PDATA_FULL)
		end
	end

	onEvent("OutPlayerDataParsed", function(player, data)
		local requesters = requests[player]
		if not requesters then return end
		requests[player] = nil

		for requester in next, requesters do
			showTo(requester, player, data)
		end
	end)

	onEvent("PlayerDataTimeout", function(player, kind)
		if kind ~= PDATA_FULL then return end

		local requesters = requests[player]
		if not requesters then return end
		requests[player] = nil

		for requester in next, requesters do
			TR.chat("cant_load_profile", requester, player)
		end
	end)

	newCmd({ name = {"profile", "p"},
		fn = function(player, args)
			showProfile(player, args[1])
		end })
end

function toggleInterface(interface, player, arg1, arg2, arg3, arg4)
	if not players_file[player] then return end
	if not checkCooldown(player, "interfaceTrigger", 500) then return end

	if not interface.open[player] then
		-- opening redraws a whole window
		if not heavyAction(player, true) then return end
		closeAllInterfaces(player)

		interface:showDefault(player, arg1, arg2, arg3, arg4)
	else
		interface:remove(player)
	end
end

function setNameColor(player)
    local file = players_file[player]
		if not file then return end
		local author = map_author
		if author and not author:find('#') then
			author = author .. "#0000"
		end

    tfm.exec.setNameColor(
        player,

        fastest.player == player and 0xFFFFFF -- fastest
        or victory[player] and 0xFFFF00 -- has won

        or file and not file.hidden and (
            file.namecolor -- custom
            or (ranks.admin[player] or ranks.bot[player]) and 0xE7342A -- admin / bot
            or ranks.manager[player] and 0xD0A9F0 -- manager
            or (ranks.mod[player] or ranks.trainee[player]) and 0xFFAAAA -- moderator
            or ranks.mapper[player] and 0x25C059 -- mapper
            or ranks.translator[player] and 0xE0B856 -- translator
        )
        
        or player == author and 0x10FFF3 -- author of the map
        or 0x148DE6 -- default
    )
end

-- the window on that page (interfaces/poll.lua), and its button
function showPoll(player, page)
	if not current_poll then return end

	PollButton:show(player)
	if PollInterface.open[player] then
		PollInterface:update(player, page)
	else
		PollInterface:show(player, page)
	end
end

-- auto: a poll map's, sent to the bot. With checkpoints, each one is rated too.
-- count: reviews sent, sums: [checkpoint] = their stars' sums, for staff
local function startPoll(auto, checkpoints)
	current_poll = {
		auto = auto, map = room.currentMap,
		checkpoints = checkpoints and levels and #levels - 1 or 0,
		count = 0, sums = {},
	}
	for checkpoint = 0, current_poll.checkpoints do
		current_poll.sums[checkpoint] = {0, 0, 0}
	end
end

-- a poll map's review won but not sent stays for the next map (pollEnded)
local function endPoll()
	pollEnded()
	current_poll = nil
end

onEvent("GameStart", function()
	for key, interface in next, interfaces do
		interfaces_ordered._count = interfaces_ordered._count + 1
		interfaces_ordered[ interfaces_ordered._count ] = interface
	end
end)

-- the no help line
hotkeys.noHelp.fn = function(player)
	if not players_file[player] then return end
	if not checkCooldown(player, "keyHelp", 3000) then return end

	local file = players_file[player]

	if file.settings[SET.nohelp] == 1 then
		file.settings[SET.nohelp] = 0

		if no_help[player] then
			tfm.exec.removeImage(no_help[player])
			no_help[player] = nil
		end
	else
		file.settings[SET.nohelp] = 1

		no_help[player] = tfm.exec.addImage("1722eeef19f.png", "$" .. player, -10, -35)
		TR.chat("nohelp", player)
	end

	savePlayerData(player)
end
-- kill, on either of its keys
hotkeys.kill.fn = function(player)
	if not checkCooldown(player, "keyMort", 1000) then return end

	tfm.exec.killPlayer(player)
end

onEvent("Keyboard", function(player, key, down, x, y)
	local hotkey = hotkeyAt(player, key)
	if not hotkey then return end
	-- Esc closes the open windows instead
	if key == 27 and Window.anyOpen(player) then return end

	if hotkey.interface then
		if not players_file[player] then return end
		toggleInterface(hotkey.interface, player)
	else
		hotkey.fn(player)
	end
end)

do
	local cmds = {
		lb = LeaderboardInterface,
		help = HelpInterface,
		op = OptionsInterface,
		shop = ShopInterface,
		quests = QuestsInterface,
		powers = KeybindsInterface,
	}
	cmds.leaderboard = cmds.lb
	cmds.options = cmds.op
	cmds.settings = cmds.op

	local function fn(player, args)
		local page
		if args[0] == "powers" then
			page = math.floor(tonumber(args[1]) or 1)
			if not powers[page] then
				page = 1
			end
		end

		toggleInterface(cmds[args[0]], player, page)
	end

	for name in next, cmds do
		newCmd({ name = name, fn = fn })
	end
end

newCmd({ name = "poll",
	perm = "start_round_poll",
	min_args = 1,
	fn = function(player, args)
		local action = string.lower(args[1])
		if action == "start" then
			if current_poll then
				return tfm.exec.chatMessage(
					"<v>[#] <r>There is already an ongoing poll on this map. Use <b>!poll see</b> to see the results.", player
				)
			end

			-- !poll start cp: each checkpoint too
			startPoll(false, args[2] and string.lower(args[2]) == "cp")
			-- only those who completed the map vote, staff included
			for player in next, in_room do
				if victory[player] and players_file[player] then
					showPoll(player)
				end
			end
			tfm.exec.chatMessage("<v>[#] <d>Poll started" .. (current_poll.checkpoints > 0 and ", checkpoints too" or "")
				.. ": who completed the map can vote. Use <b>!poll see</b> to see the results.", player)

		elseif action == "see" then
			if not current_poll then
				return tfm.exec.chatMessage(
					"<v>[#] <r>There is not an active poll on this map. Use <b>!poll start</b> to start a quick one.", player
				)
			end

			showPoll(player)

		elseif action == "stop" then
			if not current_poll then
				return tfm.exec.chatMessage(
					"<v>[#] <r>There is not an active poll on this map. Use <b>!poll start</b> to start a quick one.", player
				)
			end

			if global_poll then
				return tfm.exec.chatMessage(
					"<v>[#] <r>The current poll is automated. You can't stop it.", player
				)
			end

			endPoll()
			tfm.exec.chatMessage("<v>[#] <d>Poll stopped.", player)

		else
			return tfm.exec.chatMessage("<v>[#] <r>Unknown action: <b>" .. action .. "</b>.", player)
		end
	end })

-- !clearpolls <name> [@code ...]: forgets the poll maps a player reviewed (all, or the codes'), so they're asked again
newCmd({ name = "clearpolls",
	rank = "admin",
	min_args = 1,
	fn = function(player, args, cmd)
		local target = capitalize(args[1])
		if not string.find(target, "#", 1, true) then
			target = target .. "#0000"
		end
		local file = actionTarget(target)
		if not file then
			return sendChatFmt("<r>%s isn't here, or their data hasn't loaded", player, target)
		end

		local codes = {}
		for index = 2, args._len do
			codes[index - 1] = tonumber(string.match(args[index], "^@?(%d+)$"))
			if not codes[index - 1] then
				return sendChatFmt("<r>!clearpolls &lt;name> [@code ...]", player)
			end
		end

		local count41, count42 = #(file.poll41 or "") / 2, #(file.poll42 or "") / 2
		if #codes == 0 then
			file.poll41, file.poll42 = nil, nil
		else
			for index = 1, #codes do
				file:pollRemove("poll41", codes[index])
				file:pollRemove("poll42", codes[index])
			end
		end

		local left41, left42 = #(file.poll41 or "") / 2, #(file.poll42 or "") / 2
		if left41 == count41 and left42 == count42 then
			return sendChatFmt("%s: no poll maps to clear", player, target)
		end
		sendChatFmt("%s: poll41 %s → %s maps, poll42 %s → %s maps", player, target, count41, left41, count42, left42)
		savePlayerData(target)
		chatlogCmd(cmd, player, args)
		logCmd(cmd, player, args)
	end })

newCmd({ name = "staff",
	fn = function(player)
		if Staff.open[player] then return end

		local now = os.time()
		if now >= online_staff.next_request then
			online_staff = {
				next_request = now + 60000,
				next_show = now + 1000,
			}
			online = {}
			hidden = {}

			local requested = {}
			local member
			for _, rank in next, shown_ranks do
				for index = 1, ranks[rank]._count do
					member = ranks[rank][index]

					if not requested[member] then
						requested[member] = true
						requestPlayerData(member, PDATA_STAFF)
					end
				end
			end
		end

		-- until next_show it says the members are loading
		closeAllInterfaces(player)
		Staff:show(player)
	end })

newCmd({ name = "hide",
	perm = "hide",
	fn = function(player)
		if ranks.hidden[player] then
			return tfm.exec.chatMessage("<v>[#] <r>You're a hidden staff. You can't use this command.", player)
		end

		if not players_file[player] then return end

		players_file[player].hidden = not players_file[player].hidden

		if players_file[player].hidden then
			tfm.exec.chatMessage("<v>[#] <d>You're now hidden. Your nickname will be blue and you won't appear in staff list.", player)
		else
			tfm.exec.chatMessage("<v>[#] <d>You're now visible. Everything's back to normal.", player)
		end
		setNameColor(player)

		savePlayerData(player)
	end })

onEvent("GameStart", function()
	tfm.exec.disableMinimalistMode(true)
end)

-- the top buttons (interfaces/game.lua)
onClick("menu_options", function(player) toggleInterface(OptionsInterface, player) end)
onClick("menu_help", function(player) toggleInterface(HelpInterface, player) end)
onClick("menu_powers", function(player) toggleInterface(KeybindsInterface, player) end)
onClick("menu_shop", function(player) toggleInterface(ShopInterface, player) end)
onClick("menu_quests", function(player) toggleInterface(QuestsInterface, player) end)
onClick("menu_report", function(player) toggleInterface(ReportInterface, player) end)

onClick("option_hotkeys", function(player)
	toggleInterface(KeybindsInterface, player, "hotkeys")
end)

onEvent("NewPlayer", function(player)
	for _player, img in next, no_help do
		tfm.exec.addImage("1722eeef19f.png", "$" .. _player, -10, -35, player)
	end

	for _player in next, in_room do
		setNameColor(_player)
	end
end)

onEvent("PlayerWon", function(player)
	-- a win that didn't count can't vote, the Loop retries it
	if current_poll and victory[player] then
		pollWon(player)
	end
	
	if QuestsInterface.open[player] then
		QuestsInterface:remove(player)
	end
end)

onEvent("PlayerRespawn", function(player)
	if no_help[player] then
		no_help[player] = tfm.exec.addImage("1722eeef19f.png", "$" .. player, -10, -35)
	end
	setNameColor(player)
end)

onEvent("NewGame", function(player)
	used_powers.keep = {_count=0}
	used_powers._count = used_powers._count + 1
	used_powers[used_powers._count] = '-'
	no_help = {}

	if current_poll then
		endPoll()
	end

	-- a P42 (in review) poll map's checkpoints are rated too.
	-- In review mode it's a !poll start one.
	if global_poll then
		startPoll(not review_mode, room.xmlMapInfo and room.xmlMapInfo.permCode == 42)
	end

	for player in next, in_room do
		if players_file[player] and players_file[player].settings[SET.nohelp] == 1 then
			no_help[player] = tfm.exec.addImage("1722eeef19f.png", "$" .. player, -10, -35)
		end
		setNameColor(player)
	end
end)

onEvent("PlayerDataParsed", function(player, data)
	if data.settings[SET.nohelp] == 1 then
		no_help[player] = tfm.exec.addImage("1722eeef19f.png", "$" .. player, -10, -35)
	end

	setNameColor(player)

	if data.settings[SET.buttons] == 1 then
		GameInterface:show(player)
	end

	pollJoined(player)
end)

onEvent("StaffDataLoaded", function(player, commu, isHidden)
	if isHidden then
		hidden[player] = commu or "xx"
	else
		online[player] = commu or "xx"
	end
end)

onEvent("Loop", function(elapsed)
	local now = os.time()

	if used_powers.keep and elapsed >= 27000 then
		used_powers = used_powers.keep
	end

	PowerTracker.refresh(used_powers)

	if update_at >= now then
		local minutes = math.floor((update_at - now) / 60000)
		local seconds = math.floor((update_at - now) / 1000) % 60
		for player in next, in_room do
			ui.addTextArea(-1, TR.get("module_update", player, minutes, seconds), player, 0, 380, 800, 20, 1, 1, 0.7, true)
		end
	end

	if online_staff.next_show ~= 0 and now >= online_staff.next_show then
		online_staff.next_show = 0

		local room_commu = room.community
		local rank_lists = {}
		local commu, players, list
		local rank_name, rank, info
		local player, tbl, hide

		for i = 1, #shown_ranks do
			rank_name = shown_ranks[i]
			rank = ranks[rank_name]

			if rank_name == "trainee" then
				rank_name = "mod"
			end

			info = rank_lists[rank_name]
			if info then
				players, list, hide = info.players, info.list, info.hide
			else
				players, list, hide = {_count = 0}, {_count = 0}, {_count = 0}
				rank_lists[rank_name] = {
					players = players,
					list = list,
					hide = hide
				}
			end

			for index = 1, rank._count do
				player = rank[index]
				commu = online[player]

				if commu then
					if commu == room_commu then
						tbl = list
					else
						tbl = players
					end
				elseif hidden[player] then
					tbl = hide
					commu = true
				end

				if commu then
					tbl._count = tbl._count + 1
					tbl[ tbl._count ] = player
				end
			end
		end

		local offset
		for rank_name, data in next, rank_lists do
			tbl = {_count = data.list._count + data.players._count + data.hide._count}

			for i = 1, data.list._count do
				tbl[i] = data.list[i]
			end

			offset = data.list._count
			for i = 1, data.players._count do
				tbl[i + offset] = data.players[i]
			end

			offset = offset + data.players._count
			for i = 1, data.hide._count do
				tbl[i + offset] = data.hide[i]
			end

			Staff.sorted_members[rank_name] = tbl
		end

		for player in next, Staff.open do
			Staff:update(player)
		end
	end
end)

onEvent("PacketReceived", function(channel, id, packet)
	if channel ~= "bots" then return end

	if id == 1 then -- game update
		update_at = tonumber(packet)
	end
end)