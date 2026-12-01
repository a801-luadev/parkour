local addTextArea
do
	local add = ui.addTextArea
	local gsub = string.gsub
	function addTextArea(id, data, target)
		return add(id, gsub(gsub(data, "([Hh][Tt])([Tt][Pp])", "%1<%2"), "://", ":/</"), target)
	end
end

local loading_file_time = os.time()
local pdata_requested = {}
local pdata_updates = {}
local file_updates

local bit = bit or bit32
local callbacks = {
	send_room = bit.lshift(2, 8) + 255,
	load_map = bit.lshift(11, 8) + 255,
	load_file = bit.lshift(40, 8) + 255,
	load_pdata = bit.lshift(41, 8) + 255,
	send_update = bit.lshift(42, 8) + 255,
	update_file = bit.lshift(43, 8) + 255,
	update_pdata_bot = bit.lshift(44, 8) + 255,
	show_textarea = bit.lshift(45, 8) + 255,
	get_password = bit.lshift(46, 8) + 255,
}
local textareas = {
	heartbeat = 1 + 255,
	file_action_status = 2 + 255,
	pdata_update_status = 3 + 255,
	bot_room_pw = 4 + 255,
}

local parkour_bot = "Parkour#0568"
-- has its own bot room: can ask for the password, nothing else (no pipes)
local module_bot = "Parkour#5522"
local room_password -- one per load, set on the first bot join

-- the bots don't keep it: they ask with get_password
local function lock_room()
	if not room_password then
		room_password = generateRandomString(10)
		tfm.exec.setRoomPassword(room_password)
	end
end

-- id's sanction file row in the shape the bot reads (ms): info is the
-- moderator's index (0 = unknown), mod their name ("-" if unknown); nil if none
local function sanction_row(sanction, id)
	local ts, time, mod, level = SanctionRW.find(sanction, id)
	if not ts then return end
	return {
		id = id,
		timestamp = ts,
		time = time,
		info = mod,
		mod = SanctionRW.modName(sanction, mod),
		level = level,
	}
end

-- set_skin's fields and their types (ShopRW's skin fields)
local skin_fields = {
	id = "number", tab = "number", price = "number", img = "string", hidden = "boolean",
	shop_img = "string", scale = "number", shop_scale = "number", x = "number", y = "number", so = "number",
}

local function apply_file_operation(data, operation, file, raw_data)
	local action = operation[2]
	if action == 'fetch' then
		tfm.exec.playMusic('file:' .. tostring(file), tostring(raw_data), 0, false, false, parkour_bot)
		return
	elseif action == 'backup' then
		system.saveFile(raw_data, operation[3])
		return
	elseif action == 'fetch_field' then
		local current = data
		for j=3, #operation do
			if not current[operation[j]] then
				return "field not found"
			end
			current = current[operation[j]]
		end

		tfm.exec.playMusic(
			'field:' .. tostring(file) .. ':' .. table.concat(operation, '.', 3),
			json.encode(current),
			0, false, false, parkour_bot
		)
		return
	elseif action == 'set_field' then
		local done, parsed = pcall(json.decode, operation[3])
		if not done then
			return "invalid value: " .. tostring(operation[3])
		end

		local current = data
		for j=4, #operation-1 do
			if not current[operation[j]] then
				return "field not found: " .. tostring(operation[j])
			end
			current = current[operation[j]]
		end

		current[operation[#operation]] = parsed

		return
	elseif action == 'get_skin' then
		if not data.shop then return "no shop field" end
		local id = tonumber(operation[3])
		if not id then return "invalid id" end

		local skin = ShopRW.decode(data.shop.skins)[id]

		tfm.exec.playMusic(
			'skin:' .. tostring(id),
			json.encode(skin),
			0, false, false, parkour_bot
		)
		return
	elseif action == 'set_skin' then
		if not data.shop then return "no shop field" end
		local done, fields = pcall(json.decode, operation[3])
		if not done or type(fields) ~= "table" then
			return "invalid value: " .. tostring(operation[3])
		end

		-- the given fields over the skin's current ones; no id: a new skin
		local skins = ShopRW.decode(data.shop.skins)
		local id = tonumber(fields.id) or data.shop.last_id + 1
		local skin = skins[id] or {id = id, price = -1, hidden = false}
		for key, value in next, fields do
			local kind = skin_fields[key]
			if not kind then return "unknown field: " .. tostring(key) end
			if kind == "number" then
				value = tonumber(value)
				if not value then return "not a number: " .. key end
			elseif kind == "boolean" then
				value = value == true
			else
				value = tostring(value)
			end
			-- a skin never changes tab: player data keeps equipped skins by tab
			if key == "tab" and skins[id] and value ~= skin.tab then
				return "a skin can't change tab"
			end
			skin[key] = value
		end
		skin.id = id
		if not skin.tab then return "need tab" end
		if skin.tab < 1 or skin.tab > 9 or skin.tab == 8 or skin.tab % 1 ~= 0 then
			return "tab must be 1-9 except 8"
		end
		skins[id] = skin

		data.shop.ts = os.time()
		data.shop.last_id = math.max(data.shop.last_id, id)
		data.shop.skins = ShopRW.encode(skins)

		tfm.exec.playMusic(
			'skin:' .. tostring(id),
			json.encode(skin),
			0, false, false, parkour_bot
		)
		return
	elseif action == 'get_sanction' then
		if not data.sanction then
			return "no sanction field"
		end

		local playerid = tonumber(operation[3])
		if not playerid then
			return "invalid player id"
		end

		tfm.exec.playMusic(
			'sanctiondata:' .. tostring(playerid),
			json.encode(sanction_row(data.sanction, playerid)),
			0, false, false, parkour_bot
		)
		return
	elseif action == 'sanction' then
		if not data.sanction then
			return "no sanction field"
		end

		local playerid, moderator = operation[3], operation[4]
		playerid = tonumber(playerid)
		if not playerid then
			return "invalid player id"
		end
		if not moderator then
			return "invalid moderator"
		end

		local sanction = data.sanction
		local prev_sanction = sanction_row(sanction, playerid)
		local time, level = tonumber(operation[5]), tonumber(operation[6])
		local now = os.time()
		local ts = SanctionRW.fileTs(now)

		local sanctionLevel = prev_sanction and prev_sanction.level or 0
		if level then
			if operation[6]:sub(1,1) == '+' or operation[6]:sub(1,1) == '-' then
				sanctionLevel = math.min(4, math.max(0, sanctionLevel + level))
			else
				sanctionLevel = level
			end
		end

		if not time then
			if sanctionLevel == 1 then
				time = ts + 86400000 -- 1 day
			elseif sanctionLevel == 2 then
				time = ts + 86400000 * 7
			elseif sanctionLevel == 3 then
				time = ts + 86400000 * 30
			elseif sanctionLevel == 4 then
				time = 2 -- permanent ban
			else
				time = 0 -- unban
			end
		end
		-- perma bans are always level 4
		if time == 2 then
			sanctionLevel = 4
		end

		SanctionRW.write(sanction, playerid, ts, time, SanctionRW.modIndex(sanction, moderator), sanctionLevel)
		sanction.ts = now

		tfm.exec.playMusic(
			'sanction:' .. tostring(playerid),
			json.encode({
				prev = prev_sanction,
				-- as stored: a temp ban's end is ts + whole minutes
				current = sanction_row(sanction, playerid),
			}),
			0, false, false, parkour_bot
		)
		return
	elseif action == 'ensure_ban' then
		-- a row a room logged: written if the file lost it (a room's save
		-- went over it), never over a newer row
		if not data.sanction then
			return "no sanction field"
		end

		local playerid, ts, time = tonumber(operation[3]), tonumber(operation[4]), tonumber(operation[5])
		local moderator, level = operation[6], tonumber(operation[7])
		if not playerid then
			return "invalid player id"
		end
		if not (ts and time and level) then
			return "invalid sanction"
		end

		local sanction = data.sanction
		ts = SanctionRW.fileTs(ts)
		local pts = SanctionRW.find(sanction, playerid)
		local result
		if pts and pts > ts then
			result = "newer"
		elseif pts == ts then
			result = "already"
		else
			result = "applied"
			SanctionRW.write(sanction, playerid, ts, time, SanctionRW.modIndex(sanction, moderator), time == 2 and 4 or level)
			sanction.ts = os.time()
		end

		tfm.exec.playMusic('ensure_ban:' .. tostring(playerid), result, 0, false, false, parkour_bot)
		return
	elseif action == 'addmap' then
		local list = data[operation[3]]
		if not list then
			return "list not found"
		end
		local mapcode
		for i=4, #operation do
			mapcode = tonumber(operation[i])
			if not mapcode then
				return "invalid mapcode " .. operation[i]
			end
			list[1+#list] = mapcode
		end
		return
	elseif action == 'removemap' then
		local list = data[operation[3]]
		if not list then
			return "list not found"
		end
		local mapcode
		local indexList = {}
		local index
		for i=4, #operation do
			mapcode = tonumber(operation[i])
			if not mapcode then
				return "invalid mapcode " .. operation[i]
			end
			index = table_find(list, mapcode)
			if index then
				indexList[#indexList + 1] = index
			end
		end
		table.sort(indexList)
		for i=#indexList, 1, -1 do
			table.remove(list, indexList[i])
		end
		return
	end
	return "invalid action"
end

onEvent("NewPlayer", function(player)
	if player == module_bot then
		lock_room()
		return
	end
	if player ~= parkour_bot then
		return
	end

	channels.canRead = true
	file_updates = nil
	-- every id the bot exchanges with the module: it uses what the module names
	tfm.exec.playMusic('bot_init', json.encode({
		protocol = 1,
		files = files, packets = packets, callbacks = callbacks, textareas = textareas,
	}), 0, false, false, parkour_bot)
	lock_room()
end)

onEvent("PlayerLeft", function(player)
	if player == parkour_bot then
		channels.canRead = false
	end
end)

onEvent("TextAreaCallback", function(id, player, data)
	if id == callbacks.get_password and (player == parkour_bot or player == module_bot) then
		lock_room()
		addTextArea(textareas.bot_room_pw, room_password, player)
		return
	end
	if player ~= parkour_bot then return end

	if id == callbacks.send_room then
		local packet_id, packet = string.match(data, "^(%d+)\000(.*)$")
		packet_id = tonumber(packet_id)
		if not packet_id then return end

		eventSendingPacket(packet_id, packet)

	elseif id == callbacks.send_update then
		local seconds = tonumber(data)
		if not seconds then return end

		eventSendingPacket(packets.bots.game_update, tostring(os.time() + seconds * 1000))

	elseif id == callbacks.load_map then
		tfm.exec.newGame(data)

	elseif id == callbacks.load_file then
		local file_id = tonumber(data)

		if not file_id or file_id < 0 or file_id > 100 then
			addTextArea(
				textareas.file_action_status,
				tostring(data) .. "\000invalid file id",
				parkour_bot
			)
			return
		end

		if os.time() < loading_file_time then
			addTextArea(
				textareas.file_action_status,
				file_id .. "\000too early",
				parkour_bot
			)
			return
		end

		loading_file_time = os.time() + 11000
		system.loadFile(file_id)

	elseif id == callbacks.load_pdata then
		pdata_requested[data] = os.time() + 2000
		system.loadPlayerData(data)

	elseif id == callbacks.update_file then
		if data == "" then
			file_updates = nil
			return
		end

		local params = {}

		for value in data:gmatch('[^\000]+') do
			params[1 + #params] = value
		end

		if not file_updates then
			file_updates = {}
		end

		file_updates[1 + #file_updates] = params

	elseif id == callbacks.update_pdata_bot then
		local player, fields = string.match(data, "([^\000]+)\000([^\000]+)")
		pdata_updates[player] = fields
		if not pdata_requested[player] then
			pdata_requested[player] = os.time() + 2000
			system.loadPlayerData(player)
		end

	elseif id == callbacks.show_textarea then
		local id, target, text = string.match(data, "([^\000]+)\000([^\000]+)\000([^\000]+)")
		ui.addTextArea(id, text, target, 0, 30, nil, nil, 1, 0, 0.8, true)

	end
end)

onEvent("SendingPacket", function(id, packet)
	if id == packets.bots.announce then -- !announcement
		tfm.exec.chatMessage("<vi>[#parkour] <d>" .. packet)
	end

	sendPacket("bots", id, packet)
end)

onEvent("RawPacketsReceived", function(channel, pipe, data)
	tfm.exec.playMusic('channel:' .. channel .. ':' .. pipe, data, 0, false, false, parkour_bot)
end)

-- packets that don't come from a pipe (paused_events in event-handler.lua)
onEvent("PacketReceived", function(channel, id, packet)
	if channel == "common" and id <= 255 then -- see textareas
		addTextArea(id, packet, parkour_bot)
	end
end)

onEvent("Loop", function()
	addTextArea(textareas.heartbeat, "", parkour_bot)

	local clear = {}
	local now = os.time()
	for name, ts in next, pdata_requested do
		if now > ts then
			clear[1+#clear] = name
		end
	end
	for i=1, #clear do
		pdata_requested[clear[i]] = nil
		pdata_updates[clear[i]] = nil
	end
end)

onEvent("FileLoaded", function(file, raw_data)
	if not file_updates then
		tfm.exec.playMusic('file:' .. tostring(file), tostring(raw_data), 0, false, false, parkour_bot)
		return
	end

	local manager = filemanagers[tostring(file)]
	if not manager then
		file_updates = nil
		addTextArea(
			textareas.file_action_status,
			file .. '\000no manager',
			parkour_bot
		)
		return
	end

	local data = manager:load(raw_data, true)
	local reason, operation

	for i=1, #file_updates do
		operation = file_updates[i]
		if operation[1] ~= file then
			file_updates = nil
			addTextArea(
				textareas.file_action_status,
				file .. '\000file id mismatch: ' .. tostring(operation[1]) .. ' at ' .. i,
				parkour_bot
			)
			return
		end

		reason = apply_file_operation(data, operation, file, raw_data)
		if reason then
			file_updates = nil
			addTextArea(
				textareas.file_action_status,
				file .. '\000' .. reason,
				parkour_bot
			)
			return
		end
	end

	file_updates = nil
	data = manager:dump(data)
	if data then
		system.saveFile(data, file)
	end

	addTextArea(
		textareas.file_action_status,
		file .. '\000',
		parkour_bot
	)
end)

onEvent("PlayerDataLoaded", function(player, file)
	if not pdata_requested[player] then return end
	pdata_requested[player] = nil
	tfm.exec.playMusic('pdata:' .. tostring(player), tostring(file), 0, false, false, parkour_bot)

	if not pdata_updates[player] then
		return
	end
	local fields = pdata_updates[player]
	pdata_updates[player] = nil

	local done, data = pcall(json.decode, file)
	if not done then
		addTextArea(
			textareas.pdata_update_status,
			player .. '\000Invalid json',
			parkour_bot
		)
		return
	end

	if data.v ~= data_version then
		addTextArea(
			textareas.pdata_update_status,
			player .. '\000Invalid version',
			parkour_bot
		)
		return
	end

	local key, value, done, parsed
	for fieldPair in fields:gmatch('([^\001]+)') do
		key, value = fieldPair:match('([^\002]+)\002([^\002]+)')
		done, parsed = pcall(json.decode, value)
		if not done then
			addTextArea(
				textareas.pdata_update_status,
				player .. '\000Invalid value ' .. tostring(value) .. ' at ' .. tostring(key),
				parkour_bot
			)
			return
		end

		data[key] = parsed
	end

	system.savePlayerData(
		player,
		json.encode(data)
	)
	addTextArea(
		textareas.pdata_update_status,
		player .. '\000',
		parkour_bot
	)
end)

tfm.exec.disableAutoNewGame(true)
tfm.exec.disableAutoTimeLeft(true)
tfm.exec.disableAfkDeath(true)
tfm.exec.disableAutoShaman(true)
tfm.exec.disableMortCommand(true)
tfm.exec.newGame(0)
tfm.exec.setRoomMaxPlayers(50)
