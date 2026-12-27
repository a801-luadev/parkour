--[[
	The map quantity is HUGE (over 300). We need a system that:
	- Picks a random map quickly
	- Does NOT repeat maps unless the whole rotation has played
	- Is able to switch the map list quickly (add/remove maps)

	This system uses sections:
	Every section is a pointer to the index of a map, depending
	on the maps per section quantity. If it is 10, section 0
	points to the maps 1-10, section 1 to the maps 11-20 and so
	on.

	The sections do NOT point to the map, but to the index.
	This way we can update the maps easily.

	We shuffle these sections when they're calculated, and keep
	a pointer to the next section, which we increase every time
	we want to select a map. Every section has an internal
	counter too, and it works the same way.

	When a section is selected, if the maps it contains weren't
	shuffled, they will be shuffled at that moment. When all
	the maps are played, the sections will reshuffle and their
	maps will be flagged as unshuffled.
	This way we can do small shuffles without the need of
	shuffling a big array with a lot of elements. Due to the
	runtime limitations in transformice lua, this is way better
]]

-- the colour each chat line starts with
TR.style{
	corrupt_map = "<r>",
	corrupt_map_no_perm = "<r>",
	corrupt_map_hole = "<r>",
	corrupt_map_vanilla = "<r>",
	corrupt_map_mouse_start = "<r>",
	corrupt_map_needing_chair = "<r>",
	corrupt_map_missing_checkpoints = "<r>",
}

global_poll = false
first_data_load = true
maps_per_section = math.random(10, 20)
local maps = {
	polls = {_count = 0},
	poll_sections = {
		_count = 0,
		_pointer = 0,
		_map_pointer = 1,
	},
	-- review rooms play only the poll maps, or this map (not a parkour map)
	-- while there are none
	polls_only = string.find(room.lowerName, "review", 1, true) and true,
	no_polls_map = 7987170,
}
local current_difficulty = 0
local inreview_map = false
local maplist_index = 0
local mapIsAboutToChange
local map_features = {}
local chair_img

for i=1,5 do
	maps[i] = {
		sections = {
			_count = 0,
			_pointer = 0,
			_map_pointer = 1,
		},
		list = {7171137},
		count = 1,
		odds = 100,
		odd_mult = 1,
	}
end

maps[2].odd_mult = 2
maps[4].odd_mult = 2

local count_stats = true

-- the map playing, its code without @, if the module asked for it (nil after /np or an xml)
current_map = nil
-- when loadMap last called tfm.exec.newGame
-- the game refuses another call within 3 s, even after a map that doesn't load
last_newgame = 0
-- {code without @ or xml, stats} of the map asked for, until a NewGame
requested_map = nil
-- {code, reversed, no_stats} of the last map asked for within those 3 s, loaded from the Loop
queued_newgame = nil

-- loads a map, or queues it until 3.1 s after the last load (the last map asked for wins)
-- no_stats: its round counts no stats (!map with a code or a difficulty)
function loadMap(code, reversed, no_stats)
	if os.time() < last_newgame + 3100 then
		queued_newgame = {code, reversed, no_stats}
		return
	end
	queued_newgame = nil
	last_newgame = os.time()
	requested_map = {(string.gsub(tostring(code), "^@", "")), not no_stats}
	tfm.exec.newGame(code, reversed)
end

local chair_pos
local levels
local review_mode
local smol_completions = submode == "smol" and { _max = 0, _maxName = nil }
local isAieMap

function selectMap(sections, list, count)
	if sections._map_pointer > maps_per_section then
		-- All maps played, reset sections
		sections._map_pointer = 1
		sections._pointer = 0
		sections._count = 0
	end

	if sections._count == 0 then
		-- No sections, calculate them
		local quantity = math.ceil(count / maps_per_section)

		local section, start, limit
		for i = 1, quantity do
			start = maps_per_section * (i - 1)
			limit = math.min(maps_per_section * i, count)

			section = {}
			for j = 1, limit - start do
				section[j] = j + start
			end

			sections[i] = section
		end

		-- shuffle sections
		local current, swap
		for index = 1, quantity do
			swap = math.random(index, quantity)

			current = sections[index]
			sections[index] = sections[swap]
			sections[swap] = current
		end

		sections._count = quantity
	end

	-- make pointer go through 1 to _count
	-- 0 -> 1, _count -> 1, x -> x + 1
	sections._pointer = sections._pointer % sections._count + 1

	local section = sections[sections._pointer]
	if not section._count then -- the section has not been shuffled!
		section._count = #section

		local current, swap
		for index = 1, section._count do
			swap = math.random(index, section._count)

			current = section[index]
			section[index] = section[swap]
			section[swap] = current
		end
	end

	-- the short section (sections are shuffled, so it can be anywhere) has no
	-- map left at this pointer: move on to the next section
	if sections._map_pointer > section._count then
		if sections._pointer == sections._count then
			-- the last section moves the map pointer, as below
			sections._map_pointer = sections._map_pointer + 1
		end
		return selectMap(sections, list, count)
	end

	local map = section[sections._map_pointer]

	if sections._pointer == sections._count then
		-- if it is the last section, the next map pointer has to be increased
		sections._map_pointer = sections._map_pointer + 1
	end

	maplist_index = map
	return list[map]
end

function newMap(difficulty, max_difficulty, no_stats)
	if next_map then
		loadMap(next_map)
		next_map = nil
		return
	end

	local map

	if not difficulty and maps.polls_only then
		if maps.polls._count > 0 then
			map = selectMap(maps.poll_sections, maps.polls, maps.polls._count)
		else
			map = maps.no_polls_map
		end
		loadMap(map, math.random(3000000) <= 1000000)
		return
	end

	difficulty = difficulty or 1
	max_difficulty = max_difficulty or 3

	if difficulty ~= max_difficulty then
		local chosen = math.random(maps[max_difficulty].odds)
		for i=difficulty, max_difficulty do
			if chosen <= maps[i].odds then
				difficulty = i
				break
			end
		end
	end

	map = selectMap(maps[difficulty].sections, maps[difficulty].list, maps[difficulty].count)

	loadMap(map, math.random(3000000) <= 1000000, no_stats)
end

do
local firstCall = true
invalidMap = function(arg)
	levels = nil
	if tfm_mode == "village" then return end
	if firstCall then
		firstCall = nil
	else
		tfm.exec.chatMessage("<r>" .. room.currentMap)
		TR.chat("corrupt_map")
		TR.chat("corrupt_map_" .. arg)
	end
	-- before the maps load, their load changes the map
	if not review_mode and not first_data_load then
		newMap()
	end
end
end

function getTagProperties(tag)
	local properties = {}
	for name, value in string.gmatch(tag, '(%S+)%s*=%s*"([^"]*)"') do
		properties[name] = tonumber(value) or value
	end
	return properties
end

function renderMapImages(player)
	if chair_img and chair_pos and submode ~= "smol" then
		tfm.exec.addImage(chair_img, chair_pos[3], chair_pos[1], chair_pos[2] + 10, player, 1, 1, 0, 1, 0.5, 0.5)
	end

	if not map_images then return end
	for index = 1, map_images._len do
		local image = map_images[index]
		tfm.exec.addImage(image[4], image[1], image[2], image[3], player, 1, 1, 0, 1, 0, 0, false)
	end
end

function parseMapImages(params, images, limit, target)
	if params then
		local match, addImage, tonumber = string.match, tfm.exec.addImage, tonumber
		local sub = string.sub

		local count = 0
		local testId, image, x, y

		for parts in string.gmatch(params, '[^;]+') do
			image, x, y = match(parts, "^([^,]+),([^,]+),([^,]+)$")

			if x and y and image and (#image == 11 or #image == 15) then
				if sub(image, -4) ~= ".png" then
					image = "img@" .. image
				end

				testId = addImage(image, "!0", x, y, "Tigrounette")
				if testId then
					images[1 + #images] = {
						target,
						tonumber(x) or 0,
						tonumber(y) or 0,
						image
					}
				end
			end

			count = 1 + count

			if count > limit then
				break
			end
		end
	end
end

-- !addmap / !removemap changes waiting for the init file: {add, key, codes, player}
maps.changes = {_count = 0}

do
local rotation_keys = {
	diff1 = "maps", diff2 = "maps2", diff3 = "maps3", diff4 = "maps4", diff5 = "maps5",
	d1 = "maps", d2 = "maps2", d3 = "maps3", d4 = "maps4", d5 = "maps5",
	["1"] = "maps", ["2"] = "maps2", ["3"] = "maps3", ["4"] = "maps4", ["5"] = "maps5",
}

newCmd({ name = {"addmap", "removemap"},
	perm = "manage_maps",
	min_args = 2,
	fn = function(player, args)
	local key = rotation_keys[args[1]]
	if not key then
		tfm.exec.chatMessage("<v>[#] <r>Type a valid difficulty: diff1-5", player)
		return
	end

	if first_data_load then
		tfm.exec.chatMessage("<v>[#] <r>Maps aren't loaded yet, try again later.", player)
		return
	end

	local list = maps[tonumber(key:sub(5, 5)) or 1].list -- "maps" is difficulty 1
	local add = args[0] == "addmap"
	local codes, seen = {}, {}
	local code, in_rotation

	for i = 2, args._len do
		code = tonumber((args[i]:gsub("^@", "")))
		if not code then
			return tfm.exec.chatMessage("<v>[#] <r>Invalid map code: " .. args[i], player)
		end

		if not seen[code] then
			in_rotation = table.find(list, code)

			if add and in_rotation then
				tfm.exec.chatMessage("<v>[#] <r>Map @" .. code .. " is already in rotation.", player)
				return
			elseif not add and not in_rotation then
				tfm.exec.chatMessage("<v>[#] <r>Map @" .. code .. " is not in rotation.", player)
				return
			end

			seen[code] = true
			codes[#codes + 1] = code
		end
	end

	local changes = maps.changes
	changes._count = changes._count + 1
	changes[changes._count] = {add, key, codes, player}

	tfm.exec.chatMessage("<v>[#] <j>Scheduled map update job.", player)
	chatlogCmd(cmd, player, args, ranks.mapper)
	logCmd(cmd, player, args)
end })

-- applies the queued changes by code, against the file's lists (another room
-- may have changed them since the command checked the room's rotation)
local function applyMapChanges(data)
	local changes = maps.changes
	if changes._count == 0 then return end

	local change, list, codes, code, index, done, player
	for i = 1, changes._count do
		change = changes[i]
		changes[i] = nil
		list, codes, player = data[change[2]], change[3], change[4]
		if not list then
			list = {}
			data[change[2]] = list
		end

		done = {}
		for j = 1, #codes do
			code = codes[j]
			index = table.find(list, code)

			if change[1] then
				if index then
					tfm.exec.chatMessage("<v>[#] <r>Map @" .. code .. " is already in rotation.", player)
				else
					list[#list + 1] = code
					done[#done + 1] = code
				end
			elseif index then
				table.remove(list, index)
				done[#done + 1] = code
			else
				tfm.exec.chatMessage("<v>[#] <r>Map @" .. code .. " is not in rotation.", player)
			end
		end

		if done[1] then
			table.sort(done)
			tfm.exec.chatMessage("<v>[#] <j>Updated maps: " .. table.concat(done, ' '), player)
			maps.init_changed = true -- saved by ranks.lua's listener, which runs after this one
		end
	end
	changes._count = 0
end

-- the list behind these sections now has count maps: reset the sections if
-- they no longer fit it
local function fitSections(sections, count)
	if sections._count == 0 then return end

	if sections._count ~= math.ceil(count / maps_per_section) then
		sections._map_pointer = maps_per_section + 1 -- reset everything

	else
		-- same number of sections, but the last one has to match the new length
		-- (# since _count is only set once a section is shuffled)
		local modulo = count % maps_per_section

		if modulo == 0 then
			modulo = maps_per_section
		end

		if #sections[sections._count] ~= modulo then
			sections._map_pointer = maps_per_section + 1
		end
	end
end

onEvent("GameDataLoaded", function(data)
	-- before the maps, so the first map of a review room is a poll map
	if data.map_polls then
		maps.polls = data.map_polls

		-- even if we are modifying the file object, internally it's an array
		-- so _count will be ignored
		maps.polls._count = #data.map_polls
		fitSections(maps.poll_sections, maps.polls._count)

		-- poll maps came: leave the map played while there were none
		if (maps.polls_only and not first_data_load and not review_mode
			and tonumber(current_map) == maps.no_polls_map and maps.polls._count > 0) then
			newMap()
		end
	end

	if data.maps then
		applyMapChanges(data)

		local in_file = { data.maps, data.maps2, data.maps3, data.maps4, data.maps5 }
		local memory

		for i=1, 5 do
			if in_file[i] then
				memory = maps[i]
				memory.list = in_file[i]
				memory.count = #in_file[i]
				memory.odds = memory.count * memory.odd_mult

				if memory.count == 0 then
					memory.list = {7171137}
					memory.count = 1
				end

				fitSections(memory.sections, memory.count)
			end
		end

		for i=2, 5 do
			memory = maps[i]
			memory.odds = memory.odds + maps[i - 1].odds
		end

		if first_data_load then
			newMap()
			first_data_load = false
		end
	end
end)
end

onEvent("NewGame", function()
	local map_code_num = tonumber(tostring(room.currentMap):sub(2))

	-- the map loaded, if it's the one asked for
	-- a map loaded from outside (/np) is nil and counts no stats
	local requested = requested_map
	requested_map = nil
	current_map = string.gsub(room.currentMap, "^@", "")
	current_map = requested and requested[1] == current_map and current_map or nil
	count_stats = current_map and requested[2] and not review_mode or false

	map_images = nil
	map_features = {}
	current_difficulty = 0

	for i=1, 5 do
		if table.find(maps[i].list, map_code_num) then
			current_difficulty = i
			break
		end
	end

	inreview_map = current_difficulty == 0 and room.xmlMapInfo and room.xmlMapInfo.permCode == 42

	-- When a map is loaded, this function reads the XML to know where the
	-- checkpoints are

	levels = nil

	if map_code_num == maps.no_polls_map then
		-- not a parkour map: no levels, so nobody completes it, in any room
		-- and whatever its perm or XML
		inreview_map = false
		global_poll = false
		return
	end

	if not room.xmlMapInfo or not room.xmlMapInfo.xml or tonumber(room.currentMap) or tonumber(room.xmlMapInfo.mapCode) ~= map_code_num then
		if not room.xmlMapInfo then
			return
		end
		return invalidMap("vanilla")
	end
	local info = room.xmlMapInfo
	local xml = info.xml

	-- Plain finds where possible: in TFM, a pattern searched over the whole
	-- xml costs several times what a plain find does
	if string.find(xml, '<T ', 1, true) then
		return invalidMap("hole")
	end

	-- the start of the tag around position at
	local function tagStart(at)
		while at > 1 and string.byte(xml, at) ~= 60 do -- "<"
			at = at - 1
		end
		return at
	end

	local count = 1
	local mouse_start = string.find(xml, '<DS ', 1, true)
	mouse_start = mouse_start and string.match(xml, '^<DS%s+(.-)%s*/>', mouse_start)

	if not mouse_start then
		return invalidMap("mouse_start")
	end

	isAieMap = xml:find('aie="')
	levels = {}

	local properties = getTagProperties(mouse_start)
	levels[count] = {
		x = properties.X, y = properties.Y,
		size = tonumber(properties.size) or 1,
		cheese = properties.cheese and properties.cheese ~= 0,
		uncheese = properties.cheese == 0,
	}

	for tag in string.gmatch(xml, '<O%s+(.-)%s*/>') do
		properties = getTagProperties(tag)

		if properties.C == 22 then
			-- checkpoint bonus ids alternate between two blocks of 500
			if count > 400 then break end
			count = count + 1
			levels[count] = {
				x = properties.X, y = properties.Y,
				stop = properties.stop, size = tonumber(properties.size),
				cheese = properties.cheese and properties.cheese ~= 0,
				uncheese = properties.cheese == 0,
			}
		end
	end

	local props = string.match(xml, '<P( .-)/>')
	local map_width = 800

	if props then
		map_width = tonumber(string.match(props, ' L="([^"]+)"'))
		map_width = math.floor(math.max(0, map_width or 800) + 0.5)
	end

	chair_pos = nil
	local at, start, tag = 0
	while true do
		-- the chair's colour, then the decoration it's in
		at = string.find(xml, '"329cd2"', at + 1, true)
		if not at then break end
		start = tagStart(at)
		tag = string.sub(xml, start, start + 2) == "<P " and string.match(xml, '^<P%s+(.-)%s*/>', start)
		properties = tag and getTagProperties(tag)

		if properties and properties.T == 19 and properties.C == "329cd2" then
			local foreground = properties.P and (properties.P == "1" or properties.P:sub(1, 2) == "1,")

			chair_pos = { properties.X, properties.Y - 40, foreground and "!999" or "_999" }
			count = count + 1
			levels[count] = {
				x = properties.X, y = properties.Y - 40,
				size = 1
			}
			break
		end
	end

	if submode == "smol" then
		local level
		for i = 1, count do
			level = levels[i]
			if level.size then
				level.size = level.size / 2
			else
				level.size = levels[i - 1].size
			end
		end
	else
		local level
		for i = 1, count do
			level = levels[i]
			if not level.size then
				level.size = levels[i - 1].size
			end
		end
	end

	if info.author ~= "#Module" then
		if not chair_pos or count < 3 then -- start, at least one nail and end chair
			return invalidMap(not chair_pos and "needing_chair" or "missing_checkpoints")
		end
	end

	if room.mirroredMap then
		for index = 1, count do
			levels[index].x = map_width - levels[index].x
		end

		-- a #Module map may have no chair (smol's halved map)
		if chair_pos then
			chair_pos[1] = map_width - chair_pos[1]
		end
	end

	if chair_img and chair_pos and submode ~= "smol" then
		tfm.exec.addImage(chair_img, chair_pos[3], chair_pos[1], chair_pos[2] + 10, nil, 1, 1, 0, 1, 0.5, 0.5)
	end

	-- a ground of type t: each T="t", back to its tag
	local function hasGround(t)
		local needle, at, start = 'T="' .. t .. '"', 0
		while true do
			at = string.find(xml, needle, at + 1, true)
			if not at then return false end
			start = tagStart(at)
			if string.sub(xml, start, start + 2) == "<S " then return true end
		end
	end

	if hasGround(19) then
		map_features.acid = true
	end

	if string.find(xml, ' friction="', 1, true) or hasGround(20) then
		map_features.honey = true
	end

	if string.find(xml, ' name="', 1, true) and string.find(xml, ' target="', 1, true) then
		map_features.galaxy = true
	end

	if string.find(xml, ' archAcc="', 1, true) or string.find(xml, ' archCheeseMax="', 1, true) or string.find(xml, ' archMax="', 1, true) then
		map_features.water = true
	end

	if string.find(xml, ' dodue=""', 1, true) then
		map_features.cheese = true
	end

	if string.find(xml, ' aie="', 1, true) then
		map_features.aie = true
	end

	if string.find(xml, ' mgoc="-1"', 1, true) then
		map_features.mgoc = true
	end

	tfm.exec.setGameTime(1080)

	local polled = false
	local map = tonumber((string.gsub(room.currentMap, "@", "", 1)))
	for index = 1, maps.polls._count do
		if maps.polls[index] == map then
			polled = true
			break
		end
	end

	if (count_stats
		and not is_tribe
		and not review_mode
		and info.permCode ~= 41
		-- review rooms also play the P42 poll maps that aren't in rotation
		and not (polled and maps.polls_only and info.permCode == 42)
		and info.author ~= "#Module") then
		global_poll = false
		invalidMap("no_perm")
		return
	end

	-- poll starts in modes/parkour/ui.lua
	global_poll = polled

	if review_mode or info.permCode == 41 or info.permCode == 42 then
		if not xml:find(' d="', 1, true) and not xml:find(' D="', 1, true) then
			return
		end

		if info.author == "#Module" then
			return
		end

		if not props then
			return
		end

		local background = string.match(props, ' D="([^"]+)"')
		local foreground = string.match(props, ' d="([^"]+)"')
	
		if background or foreground then
			local images = {}

			parseMapImages(background, images, 60, "_0")
			parseMapImages(foreground, images, 60, "!0")

			if #images > 0 then
				images._len = #images
				map_images = images
				renderMapImages()
			end
		end
	end
end)

onEvent("Loop", function(elapsed, remaining)
	local now = os.time()
	if queued_newgame and now >= last_newgame + 3100 then
		loadMap(queued_newgame[1], queued_newgame[2], queued_newgame[3])
	end

	if review_mode then return end

	mapIsAboutToChange = remaining < 1500

	-- the time is up (once: the map asked for waits for its NewGame)
	-- or the map asked for didn't load in 10 s
	if (requested_map and now >= last_newgame + 10000
		or remaining < 500 and not requested_map and not queued_newgame) then
		newMap()
	end
end)

newCmd({ name = "setchair",
	rank = "admin",
	min_args = 1,
	fn = function(playerName, args, cmd)
	if args[1] == "none" then
		chair_img = nil
	else
		chair_img = args[1]
	end
	chatlogCmd(cmd, playerName, args)
end })

newCmd({ name = "map",
	fn = function(player, args, cmd)
		local tribe_cond = is_tribe and room.playerList[player].tribeName == string.sub(room.name, 3)
		local normal_cond = perms[player] and perms[player].change_map
		local smol_cond = smol_completions and smol_completions._maxName == player
		if not tribe_cond and not normal_cond and not smol_cond then return end

		-- !map, !map dN (a map of difficulty N), !map poll (a poll map) or !map <code> [flipped]
		local poll = args[1] and args[1]:lower() == "poll"
		local difficulty = not poll and args[1] and args[1]:match("^[dD](.*)")
		local code = not difficulty and not poll and args[1]
		if difficulty then
			difficulty = tonumber(difficulty)
			if not difficulty then return TR.chat("invalid_syntax", player) end
			difficulty = math.max(1, math.min(5, math.floor(difficulty)))
		end

		-- a difficulty or a code needs load_custom_map, the smol leader picks d1 to d3
		local custom = tribe_cond or perms[player] and perms[player].load_custom_map
		if args[1] and not custom and not (smol_cond and difficulty and difficulty <= 3) then
			return tfm.exec.chatMessage("<v>[#] <r>You can't load a custom map.", player)
		end
		if code and (tonumber(code) or tonumber(code:sub(2)) or 0) < 1000 then
			return TR.chat("invalid_syntax", player)
		end
		if poll and maps.polls._count == 0 then
			return tfm.exec.chatMessage("<v>[#] <r>There are no poll maps.", player)
		end

		-- every variant waits 20 s from the last load, admins never
		if not ranks.admin[player] and not review_mode and os.time() < last_newgame + 20000 then
			return tfm.exec.chatMessage("<v>[#] <r>You need to wait a few seconds before changing the map.", player)
		end

		local mirrored = args[2] and args[2]:lower() == "flipped"

		if difficulty then
			newMap(difficulty, difficulty, true)
		elseif poll then
			loadMap(selectMap(maps.poll_sections, maps.polls, maps.polls._count), mirrored, true)
		elseif code then
			loadMap(code, mirrored, true)
		else
			newMap()
		end

		chatlogCmd(cmd, player, args, ranks.mapper)
		-- staff powers are logged, except in review mode by who can enable it
		if normal_cond and not tribe_cond and not (review_mode and perms[player].enable_review) then
			logCmd(cmd, player, args)
		end
	end })

onEvent("NewPlayer", renderMapImages)

onEvent("GameStart", function()
	tfm.exec.disableAutoNewGame(true)
	tfm.exec.disableAutoShaman(true)
	tfm.exec.disableAfkDeath(true)
	tfm.exec.disableAutoTimeLeft(true)
	tfm.exec.setAutoMapFlipMode(false)
end)
