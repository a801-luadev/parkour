-- One window drawn at the player's position, not an Interface (its
-- coordinates are fixed when it's made). The position is pdata's trackx and
-- tracky, nil for the default (center_x, top)
PowerTracker = {open = {}}
do
	local background = "img@1a25190da1c" -- 450x375, the title, boxes and buttons drawn in
	local rows = 13 -- the list box 14-437, 55-325: a 23px row, then 12 of ~20px
	local list_font = "<textformat leading='5'><font size='12'>" -- ~20px lines
	-- the place buttons' x: centered on the left border, the screen's
	-- center, the right border; y under the 25px top bar
	local places = {-225, 175, 575}
	local center_x, top = places[2], 25
	local step = 50 -- a move button's shift
	-- the window's x and y limits: generous, a big screen shows far past the
	-- 800x400 game area (!track and !track reset bring a lost window back)
	local min_x, max_x, min_y, max_y = -1000, 2600, -1000, 2600
	local moves = {
		left = {-step, 0}, right = {step, 0},
		up = {0, -step}, down = {0, step},
	}

	local ids = {
		names = allocateId("textarea"),
		items = allocateId("textarea"),
		header = allocateId("textarea"),
		footer = allocateId("textarea"),
		touched = allocateId("textarea"),
	}
	local images = {} -- [player] = the background's image id
	local pageIndex = {} -- [player] = index of the top entry, nil for the newest
	local touched = {} -- [player] = the players of the object they clicked last
	local unsaved = {} -- [player] = true: moved, saved on close
	local list -- the powers list shown
	local tracked, tracked_count -- the list and count refresh saw last

	-- Moves (left, up, down, right: 230-254, 255-278, 279-302, 303-326),
	-- places (left, center, right: 332-356, 357-379, 380-404) and close
	-- (411-436), all 14-40; tabstops from the text's start, 2px in. 3 spaces
	-- at 21 are ~22px: a link wider than its box would skip the next stop
	local header = "<textformat tabstops='[25,49,73,102,127,150,181]'><font size='21'>"
		.. "<a href='event:track:left'>   </a>\t"
		.. "<a href='event:track:up'>   </a>\t"
		.. "<a href='event:track:down'>   </a>\t"
		.. "<a href='event:track:right'>   </a>\t"
		.. "<a href='event:track:1'>   </a>\t"
		.. "<a href='event:track:2'>   </a>\t"
		.. "<a href='event:track:3'>   </a>\t"
		.. "<a href='event:track:close'>   </a>"
	-- First page, newer, older: 334-364, 370-400, 406-436 (335-361)
	local footer = "<textformat tabstops='[36,72]'><font size='27'>"
		.. "<a href='event:track:first'>   </a>\t"
		.. "<a href='event:track:newer'>   </a>\t"
		.. "<a href='event:track:older'>   </a>"

	local nameCache = {}
	local function formatName(name)
		if nameCache[name] then
			return nameCache[name]
		end

		nameCache[name] = string.gsub(
			string.gsub(name, "(#%d%d%d%d)", "<font size='10'><g>%1</g></font>"),
			"([Hh]t)tp", "%1<->tp"
		)
		return nameCache[name]
	end

	-- the two columns' texts for a page, the last one built kept: every
	-- player on the first page gets the same texts
	local cache_powers, cache_count, cache_start, cache_names, cache_items
	local function pageTexts(powers, start)
		if powers == cache_powers and powers._count == cache_count and start == cache_start then
			return cache_names, cache_items
		end

		local names, items, count = {}, {}, 0
		local power
		for index = start, math.max(start - rows + 1, 1), -1 do
			power = powers[index]
			count = count + 1
			if power == '-' then
				names[count] = "<R>------ NEW ROUND ------</R>"
				items[count] = "<R>------</R>"
			else
				names[count] = formatName(power[1])
				items[count] = string.format(
					"<a href='event:showpow:%s:%s:%s:%s:%s'>%s%s</a>",
					power[3], power[4], power[5], power[6], power[2], power[2],
					power[5] ~= 0 and " #" .. power[5] or ""
				)
			end
		end

		cache_powers, cache_count, cache_start = powers, powers._count, start
		cache_names = list_font .. "<v>" .. table.concat(names, "\n")
		cache_items = "<p align='right'>" .. list_font .. "<n>" .. table.concat(items, "\n")
		return cache_names, cache_items
	end

	local function playerPage(player)
		local start = math.min(pageIndex[player] or list._count, list._count)
		if start == list._count then
			pageIndex[player] = nil
		end
		return pageTexts(list, start)
	end

	local function sendPage(player)
		local names, items = playerPage(player)
		ui.updateTextArea(ids.names, names, player)
		ui.updateTextArea(ids.items, items, player)
	end

	local function clamp(value, low, high)
		return math.max(low, math.min(high, tonumber(value) or low))
	end

	-- the window's x and y, kept on the screen
	local function position(player)
		local file = players_file[player]
		return clamp(file.trackx or center_x, min_x, max_x), clamp(file.tracky or top, min_y, max_y)
	end

	-- adds the window, or moves it: a textarea added again with its id moves
	local function draw(player)
		local x, y = position(player)
		if images[player] then
			tfm.exec.removeImage(images[player])
		end
		images[player] = tfm.exec.addImage(background, ":1", x, y, player, 1, 1, 0, 1)

		-- Player names on the left, their powers on the right; the text's
		-- second line centered on the second row (79-98)
		local names, items = playerPage(player)
		ui.addTextArea(ids.names, names, player, x + 18, y + 59, 220, 266, 0, 0, 0, true)
		ui.addTextArea(ids.items, items, player, x + 238, y + 59, 195, 266, 0, 0, 0, true)
		ui.addTextArea(ids.header, header, player, x + 228, y + 14, 210, 27, 0, 0, 0, true)
		ui.addTextArea(ids.footer, footer, player, x + 332, y + 335, 106, 27, 0, 0, 0, true)
		-- the clicked object's players: the strip left of the buttons (14-328,
		-- 330-370), two lines
		ui.addTextArea(ids.touched, touched[player] or "", player, x + 14, y + 330, 314, 40, 0, 0, 0, true)
	end

	-- moves the window, saved on close; nil at the default
	local function setPosition(player, x, y)
		local file = players_file[player]
		file.trackx = x ~= center_x and x or nil
		file.tracky = y ~= top and y or nil
		unsaved[player] = true
		draw(player)
	end

	function PowerTracker:show(player, powers)
		if self.open[player] then return end
		self.open[player] = true
		list = powers
		draw(player)
	end

	-- players: name -> true when they didn't get help (red otherwise), from
	-- the showpow click
	function PowerTracker:showTouched(player, players)
		if not self.open[player] then return end

		local names, count = {}, 0
		for name, nohelp in next, players do
			count = count + 1
			names[count] = nohelp == true and formatName(name) or ("<R>" .. formatName(name) .. "</R>")
		end
		touched[player] = "<font size='11'><v>" .. table.concat(names, " ")
		ui.updateTextArea(ids.touched, touched[player], player)
	end

	function PowerTracker:remove(player)
		if not self.open[player] then return end
		self.open[player] = nil

		for _, id in next, ids do
			ui.removeTextArea(id, player)
		end
		tfm.exec.removeImage(images[player])
		images[player] = nil
		pageIndex[player] = nil
		touched[player] = nil
		if unsaved[player] then
			unsaved[player] = nil
			savePlayerData(player)
		end
	end

	-- !track x y, and !track reset (no x and y): the default; kept on the
	-- screen, saved now
	function PowerTracker:place(player, x, y)
		x = x and clamp(math.floor(x), min_x, max_x) or center_x
		y = y and clamp(math.floor(y), min_y, max_y) or top
		local file = players_file[player]
		file.trackx = x ~= center_x and x or nil
		file.tracky = y ~= top and y or nil
		unsaved[player] = nil
		savePlayerData(player)
		if self.open[player] then
			draw(player)
		end
	end

	-- Called every loop: on a new entry, only players on the first page get
	-- it (a page further down keeps its entries); a new list goes to everyone
	function PowerTracker.refresh(powers)
		if powers == tracked and powers._count == tracked_count then return end
		local newList = powers ~= tracked
		tracked, tracked_count = powers, powers._count
		list = powers

		for player in next, PowerTracker.open do
			if newList then
				pageIndex[player] = nil
				sendPage(player)
			elseif not pageIndex[player] then
				sendPage(player)
			end
		end
	end

	onEvent("PlayerLeft", function(player)
		PowerTracker.open[player] = nil
		images[player] = nil
		pageIndex[player] = nil
		touched[player] = nil
		unsaved[player] = nil
	end)

	onEvent("ParsedTextAreaCallback", function(id, player, action, args)
		if action ~= "track" then return end
		if not PowerTracker.open[player] then return end
		if args == "close" then
			PowerTracker:remove(player)
		elseif args == "first" then
			if not pageIndex[player] then return end
			pageIndex[player] = nil
			sendPage(player)
		elseif args == "newer" or args == "older" then
			local start = pageIndex[player] or list._count
			if args == "newer" then
				start = math.min(start + rows, list._count)
			else
				start = math.max(start - rows, math.min(rows, list._count))
			end
			if start == (pageIndex[player] or list._count) then return end
			pageIndex[player] = start
			sendPage(player)
		elseif moves[args] then
			local x, y = position(player)
			local new_x = clamp(x + moves[args][1], min_x, max_x)
			local new_y = clamp(y + moves[args][2], min_y, max_y)
			if new_x == x and new_y == y then return end
			setPosition(player, new_x, new_y)
		else
			-- a place: the window's x snaps to it, y stays
			local place = places[tonumber(args)]
			if not place then return end
			local x, y = position(player)
			if x == place then return end
			setPosition(player, place, y)
		end
	end)
end
