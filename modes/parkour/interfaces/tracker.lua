-- A passive Window drawn at the player's position: Esc leaves it and powers
-- fire while it's open. The position is pdata's trackx and tracky, nil for
-- the default (center_x, top)
PowerTracker = Window.new()
PowerTracker.passive = true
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
	local layer = PowerTracker.layer
	local pageIndex = newSessionTable() -- [player] = index of the top entry, nil for the newest
	local touched = newSessionTable() -- [player] = the players of the object they clicked last
	local unsaved = newSessionTable() -- [player] = true: moved, saved on close
	local list -- the powers list shown
	local tracked, tracked_count -- the list and count refresh saw last

	-- Moves (left, up, down, right: 230-254, 255-278, 279-302, 303-326),
	-- places (left, center, right: 332-356, 357-379, 380-404) and close
	-- (411-436), all 14-40; tabstops from the text's start, 2px in. 3 spaces
	-- at 21 are ~22px: a link wider than its box would skip the next stop
	local header = "<textformat tabstops='[25,49,73,102,127,150,181]'><font size='21'>"
		.. "<a href='event:track_left'>   </a>\t"
		.. "<a href='event:track_up'>   </a>\t"
		.. "<a href='event:track_down'>   </a>\t"
		.. "<a href='event:track_right'>   </a>\t"
		.. "<a href='event:track_place:1'>   </a>\t"
		.. "<a href='event:track_place:2'>   </a>\t"
		.. "<a href='event:track_place:3'>   </a>\t"
		.. "<a href='event:track_close'>   </a>"
	-- First page, newer, older: 334-364, 370-400, 406-436 (335-361)
	local footer = "<textformat tabstops='[36,72]'><font size='27'>"
		.. "<a href='event:track_first'>   </a>\t"
		.. "<a href='event:track_newer'>   </a>\t"
		.. "<a href='event:track_older'>   </a>"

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
					"<a href='event:track_show:%d'>%s%s</a>",
					index, power[2],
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

	local function clamp(value, low, high)
		return math.max(low, math.min(high, tonumber(value) or low))
	end

	-- the window's x and y, kept on the screen
	local function position(player)
		local file = players_file[player]
		return clamp(file.trackx or center_x, min_x, max_x), clamp(file.tracky or top, min_y, max_y)
	end

	-- draws all of it, the layer sends only what changed
	local function draw(player)
		local x, y = position(player)
		layers.setImage(layer, player, 1, background, ":1", x, y, 1)

		-- Player names on the left, their powers on the right; the text's
		-- second line centered on the second row (79-98)
		local names, items = playerPage(player)
		layers.setText(layer, player, ids.names, names, x + 18, y + 59, 220, 266)
		layers.setText(layer, player, ids.items, items, x + 238, y + 59, 195, 266)
		layers.setText(layer, player, ids.header, header, x + 228, y + 14, 210, 27)
		layers.setText(layer, player, ids.footer, footer, x + 332, y + 335, 106, 27)
		-- the clicked object's players: the strip left of the buttons (14-328,
		-- 330-370), two lines
		layers.setText(layer, player, ids.touched, touched[player] or "", x + 14, y + 330, 314, 40)
	end

	-- The layer compares only the texts: forgotten, they're all added again,
	-- which moves them (the image moves with its x and y).
	local function redraw(player)
		layer.texts[player] = nil
		draw(player)
	end

	-- moves the window, saved on close; nil at the default
	local function setPosition(player, x, y)
		local file = players_file[player]
		file.trackx = x ~= center_x and x or nil
		file.tracky = y ~= top and y or nil
		unsaved[player] = true
		redraw(player)
	end

	-- powers: the list shown, when it's opened
	function PowerTracker:draw(player, powers)
		if powers then
			list = powers
		end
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
		draw(player)
	end

	function PowerTracker:close(player)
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
			redraw(player)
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
				draw(player)
			elseif not pageIndex[player] then
				draw(player)
			end
		end
	end

	-- an entry of the list shown, by its index (track_show's argument):
	-- {name, power, x, y, id, pcid}, nil for a round's separator
	function PowerTracker.entry(index)
		local entry = list and list[index]
		return type(entry) == "table" and entry or nil
	end

	local options = {window = PowerTracker}
	-- the clicks that draw the rows again or move the window
	local heavy = {window = PowerTracker, heavy = true}

	onClick("track_close", function(player)
		PowerTracker:remove(player)
	end, options)

	onClick("track_first", function(player)
		if not pageIndex[player] then return end
		pageIndex[player] = nil
		draw(player)
	end, heavy)

	for _, side in next, {"newer", "older"} do
		onClick("track_" .. side, function(player)
			local start = pageIndex[player] or list._count
			if side == "newer" then
				start = math.min(start + rows, list._count)
			else
				start = math.max(start - rows, math.min(rows, list._count))
			end
			if start == (pageIndex[player] or list._count) then return end
			pageIndex[player] = start
			draw(player)
		end, heavy)
	end

	for name, move in next, moves do
		onClick("track_" .. name, function(player)
			local x, y = position(player)
			local new_x = clamp(x + move[1], min_x, max_x)
			local new_y = clamp(y + move[2], min_y, max_y)
			if new_x == x and new_y == y then return end
			setPosition(player, new_x, new_y)
		end, heavy)
	end

	-- a place: the window's x snaps to it, y stays
	onClick("track_place", function(player, index)
		local place = places[index]
		if not place then return end
		local x, y = position(player)
		if x == place then return end
		setPosition(player, place, y)
	end, {window = PowerTracker, number = true, heavy = true})

	-- the tracker's entry (its index in the list): the players that touched its object
	onClick("track_show", function(player, index)
		local entry = PowerTracker.entry(index)
		if entry then showPowerTouches(player, entry) end
	end, {window = PowerTracker, number = true})

	newCmd({ name = "track",
		perm = "use_tracker",
		fn = function(player, args)
			if args[1] == "reset" then
				PowerTracker:place(player)
				return
			end
			local x, y = tonumber(args[1]), tonumber(args[2])
			if x and y and x == x and y == y then -- not nan
				PowerTracker:place(player, x, y)
				return
			end

			if PowerTracker.open[player] then
				-- moved off screen: the command closes it
				PowerTracker:remove(player)
				return
			end

			closeAllInterfaces(player)
			PowerTracker:show(player, used_powers)
		end })
end
