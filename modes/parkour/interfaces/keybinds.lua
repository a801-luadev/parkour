-- The keybinds window: a grid of the key slots (powers or hotkeys), the
-- selected one's info, and the keyboard to put it on a key.
do
	local X, Y = 0, 23
	local BACKGROUND = "img@1a27126421f"
	local CELL_HIGHLIGHT = "img@1a26d6851f6"
	local MODE_HIGHLIGHT = {"img@1a26d67ed42", "img@1a26d67beb3"}
	local PROGRESS = "img@1a26d68a0a5"
	local HOTKEY_ICONS = "img@1a26d954e13"
	-- a key's highlight by the key's width
	local KEY_HIGHLIGHT = {
		[26] = "img@1a26d6a931e", [30] = "img@1a26d6ae301", [33] = "img@1a26d6b294a", [35] = "img@1a26d6b6f84", [39] = "img@1a26d6b7465",
		[43] = "img@1a26d6be7de", [59] = "img@1a26d6c9572", [63] = "img@1a26d6bfed0", [214] = "img@1a26d68e32f",
	}
	local COLOR = {free = "#c8d3e0", power = "#4ad98a", hotkey = "#6fa8ff", none = "#4a5568"}
	local KEYS_X = 279 -- the keyboard's left edge
	-- keys drawn as a symbol, in a font that has it (the key keeps its name elsewhere)
	local SYMBOLS = {Home = "<font face='Segoe UI Symbol'>⌂</font>"}
	local CELLS = 9 -- a grid row

	local ids = {}
	for _, name in next, {"name", "progress", "stats", "toolbar", "buttons", "status", "grid", "side"} do
		ids[name] = allocateId("textarea")
	end
	ids.rows = {}
	for row = 1, #keyboard.rows do
		ids.rows[row] = allocateId("textarea")
	end

	-- every key drawn, numbered across the rows: kb_key's argument
	local keyList, firstKey = {}, {}
	for row = 1, #keyboard.rows do
		firstKey[row] = #keyList
		for index = 1, #keyboard.rows[row] do
			keyList[#keyList + 1] = keyboard.rows[row][index]
		end
	end

	-- the slots each mode lists (1 powers, with their extras, 2 hotkeys)
	local lists = {{}, {}}
	-- [layout][code] = the key, to find a slot's key in the window
	local keyAt = {{}, {}}

	local mode = newSessionTable()
	local selected = newSessionTable() -- the index in the mode's list
	local scroll = newSessionTable() -- the first grid row shown
	local status = newSessionTable()
	-- a key or the layout changed: saved when the window closes, once
	local changed = newSessionTable()

	-- a label's width at 9px bold, to center it in its key
	local SPACE = 3.1
	local NARROW, WIDE = {}, {}
	for char in ("Iijl1|.,;:!'`"):gmatch(".") do NARROW[char] = true end
	for char in ("mwMW"):gmatch(".") do WIDE[char] = true end
	local function labelWidth(label)
		local width = 0
		for char in label:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
			if NARROW[char] then
				width = width + 3.6
			elseif WIDE[char] then
				width = width + 8.5
			elseif char == " " then
				width = width + SPACE
			elseif char:find("%l") then
				width = width + 5.6
			else
				width = width + 6.5
			end
		end
		return width
	end

	local function layoutOf(file)
		return file.settings[SET.qwerty] == 1 and 1 or 2
	end

	-- [layout][row]: the row's start, and each key's code and its text before
	-- and after its color (built at GameStart, as only the color is a player's)
	local rowCells = {{}, {}}

	-- a row's keys, each a link as wide as its key: its label centered by
	-- spaces, colored by what holds it.
	-- The tabs are 18px, so the line and its links are as tall as a key.
	-- The stops are 1px in: a tab at 0 goes on to the next stop.
	local function buildRow(layout, row)
		local cells, stops = {}, {}
		local key, label, code, width, size, left, right
		for index = 1, #keyboard.rows[row] do
			key = keyboard.rows[row][index]
			label = keyboard.pick(key[3], layout)
			code = keyboard.pick(key[4], layout)
			-- a symbol is about as wide as a capital
			width, size = SYMBOLS[label] and 6.5 or labelWidth(label), 9
			-- too wide for its key: down to 7px
			while size > 7 and width * size / 9 > key[2] - 5 do
				size = size - 1
			end
			width = width * size / 9
			left = math.floor((key[2] - 2 - width) / 2 / SPACE + 0.5)
			right = math.floor((key[2] - 2 - width) / SPACE) - left
			label = string.rep(" ", left) .. (SYMBOLS[label] or label:gsub("<", "&lt;")) .. string.rep(" ", right) .. "</font>"
			stops[index] = key[1] - KEYS_X + 1
			cells[index] = {
				code,
				"\t" .. (code and "<a href='event:kb_key:" .. (firstKey[row] + index) .. "'>" or "") .. "<font size='" .. size .. "' color='",
				"'>" .. label .. (code and "</a>" or ""),
			}
		end
		cells.start = "<textformat tabstops='[" .. table.concat(stops, ",") .. "]'><font size='18'><b>"
		return cells
	end

	local function rowText(player, layout, row)
		local cells, parts = rowCells[layout][row], {}
		local cell, code, slot
		for index = 1, #cells do
			cell = cells[index]
			code = cell[1]
			slot = code and slotAt(player, code)
			parts[index] = cell[2] .. (not code and COLOR.none
				or slot and (keySlots[slot].power and COLOR.power or COLOR.hotkey)
				or COLOR.free) .. cell[3]
		end
		return cells.start .. table.concat(parts) .. "</b></font></textformat>"
	end

	-- the toolbar: QWERTY / AZERTY (the current one bright), no key, default
	local function toolbarText(layout)
		local function name(text, this)
			return "<font color='" .. (layout == this and "#ffffff" or "#6b7a90") .. "'>" .. text .. "</font>"
		end
		return "<textformat tabstops='[4,58,113,143]'><font size='16'>"
			.. "\t<a href='event:kb_qwerty'><font size='9'><b>" .. name("QWERTY", 1) .. "</b></font></a>"
			.. "\t<a href='event:kb_azerty'><font size='9'><b>" .. name("AZERTY", 2) .. "</b></font></a>"
			.. "\t<a href='event:kb_none'>    </a>\t<a href='event:kb_default'>    </a>"
			.. "</font></textformat>"
	end

	local BUTTONS_TEXT = "<textformat tabstops='[30,60]'><font size='16'>"
		.. "<a href='event:profile'>    </a>"
		.. "\t<a href='event:kb_options'>    </a>\t<a href='event:kb_close'>    </a>"
		.. "</font></textformat>"

	-- the mode switch (23px lines) and the scroll buttons (about 50px)
	local SIDE_TEXT = "<font size='19'><a href='event:kb_mode:1'>    </a>\n<a href='event:kb_mode:2'>    </a></font>\n"
		.. "<font size='46'><a href='event:kb_up'>  </a></font>\n<font size='41'><a href='event:kb_down'>  </a></font>"

	-- 2 rows of 9 cells, 83px apart, 71px rows (56px lines and leading 3)
	local function gridText(count, first)
		local lines = {}
		for row = 0, 1 do
			local parts = {}
			for cell = 1, CELLS do
				local index = first + row * CELLS + cell
				parts[cell] = (cell > 1 and "\t" or "")
					.. (index <= count and "<a href='event:kb_cell:" .. index .. "'>    </a>" or "    ")
			end
			lines[row + 1] = table.concat(parts)
		end
		return "<textformat leading='3' tabstops='[83,166,249,332,415,498,581,664]'><font size='56'>"
			.. table.concat(lines, "\n") .. "</font></textformat>"
	end

	-- the stats, and each slot's name (keyed by its label)
	local texts = {names = {}}
	do
		-- the three stats, each label then its value at the stop.
		-- The labels' spaces don't break: a space before a tab wraps the line.
		texts.stats = TR.derive({"maps_info", "weekly_info", "overall_info"}, function(maps, weekly, overall)
			local function nbsp(text)
				return (string.gsub(string.gsub(text, "%%", "%%%%"), " ", "\194\160"))
			end
			return "<textformat leading='5' tabstops='[190]'><font size='11'>"
				.. nbsp(maps) .. "\t<v>%s</v>\n"
				.. nbsp(weekly) .. "\t<bl>%s</bl>\n"
				.. nbsp(overall) .. "\t<bl>%s</bl>"
				.. "</font></textformat>"
		end)
	end

	local function statsText(player, file)
		return TR.get(
			texts.stats, player, file.c,
			weekleaderboard[player] and "#" .. weekleaderboard[player] or "N/A",
			leaderboard[player] and "#" .. leaderboard[player] or "N/A"
		)
	end

	-- how far a power is from being unlocked (0 to 1) and its line
	local function progress(player, file, power)
		if power.shop then
			if not file:powerOwns(power.shop) then
				return 0, TR.get("keybinds_shop", player)
			end
			local uses = file:powerUses(power.shop)
			if not uses or uses == 0 then
				return 1, TR.get("keybinds_unlimited", player)
			end
			return 1, TR.get("keybinds_uses", player, uses)
		end
		if power.ranking then
			local position = leaderboard[player]
			return (position and position <= power.ranking) and 1 or 0,
				TR.get("keybinds_rank", player, power.ranking, position and "#" .. position or "N/A")
		end
		if power.maps == 0 then return 1, "" end
		return math.min(file.c / power.maps, 1),
			TR.get("keybinds_maps", player, power.maps, math.min(file.c, power.maps), power.maps)
	end

	local function icon(player, slot)
		local entry = keySlots[slot]
		local power = entry.power
		if power then
			local unlocked = powerUnlocked(player, power)
			-- a variant with its own icon is that icon, faded while locked
			local own = entry.variant and power.extra.icon
			if own then
				return own, 1, unlocked and 1 or 0.5
			end
			-- a locked shop power is its shop image, faded
			return unlocked and power.icon or power.lockedIcon, power.iconScale or 1,
				not unlocked and power.shop and 0.5 or 1
		end
		return entry.hotkey.icon, 1, 1
	end

	-- the selected slot shown in the grid: scroll to its row
	local function choose(player, list, index)
		selected[player] = index
		local row = math.floor((index - 1) / CELLS)
		local first = scroll[player] or 0
		if row < first then
			scroll[player] = row
		elseif row > first + 1 then
			scroll[player] = row - 1
		end
	end

	KeybindsInterface = Window.new(function(self, player, power)
		local file = players_file[player]
		if not file then return end
		local layer = self.layer
		local setImage, setText = layers.setImage, layers.setText

		-- opened on the hotkeys (the options window)
		if power == "hotkeys" then
			mode[player], selected[player], scroll[player] = 2, 1, 0
		-- opened on a power (!powers <id>, the shop)
		elseif power and powers[power] then
			mode[player] = 1
			for index, slot in ipairs(lists[1]) do
				if slot == powers[power].slot then choose(player, lists[1], index) break end
			end
		end
		local m = mode[player] or 1
		local list = lists[m]
		local index = selected[player] or 1
		local slot = list[index]
		local entry = keySlots[slot]
		local first = (scroll[player] or 0) * CELLS
		local layout = layoutOf(file)
		local code = keyOf(player, slot)

		setImage(layer, player, 1, BACKGROUND, ":1", X, Y, 1)

		-- the grid
		local strip = m == 2 and first == 0
		setImage(layer, player, 6, strip and HOTKEY_ICONS or nil, ":3", X + 13, Y + 222, 1)
		local cell, x, y, image, scale, alpha
		for n = 1, 2 * CELLS do
			cell = n - 1
			x = X + 13 + 83 * (cell % CELLS)
			y = Y + (cell < CELLS and 221 or 292)
			if list[first + n] and not (strip and n <= CELLS) then
				image, scale, alpha = icon(player, list[first + n])
			else
				image = nil
			end
			setImage(layer, player, 10 + n, image, ":3", x + 40, y + 34, scale, true, nil, nil, alpha)
			if first + n == index then
				setImage(layer, player, 2, CELL_HIGHLIGHT, ":2", x, y, 1)
			end
		end
		if index <= first or index > first + 2 * CELLS then
			setImage(layer, player, 2, nil)
		end
		setImage(layer, player, 3, MODE_HIGHLIGHT[m], ":2", X + 767, Y + (m == 1 and 214 or 237), 1)

		-- the slot's key
		local key = code and keyAt[layout][code]
		if key then
			setImage(layer, player, 4, KEY_HIGHLIGHT[key[2]], ":2", X + key[1], Y + key.top, 1)
		else
			setImage(layer, player, 4, nil)
		end

		-- the info: a power's progress, or only a hotkey's name
		setText(layer, player, ids.name, TR.get(texts.names[entry.label], player), X + 16, Y + 12, 240, 30)
		if entry.power then
			local done, line = progress(player, file, entry.power)
			setImage(layer, player, 5, done > 0 and PROGRESS or nil, ":2", X + 18, Y + 47, 235 * done, false, nil, 1)
			setText(layer, player, ids.progress, "<font size='11'>" .. line .. "</font>", X + 16, Y + 56, 240, 40)
		else
			setImage(layer, player, 5, nil)
			setText(layer, player, ids.progress, nil)
		end
		setText(layer, player, ids.stats, statsText(player, file), X + 16, Y + 144, 240, 60)

		setText(layer, player, ids.toolbar, toolbarText(layout), X + KEYS_X - 2, Y + 14, 170, 24)
		setText(layer, player, ids.buttons, BUTTONS_TEXT, X + 705, Y + 9, 90, 24)
		setText(layer, player, ids.status, status[player] and "<font size='10'>" .. status[player] .. "</font>" or nil,
			X + 450, Y + 15, 250, 28)

		local top
		for row = 1, #keyboard.rows do
			top = keyboard.tops[row]
			setText(layer, player, ids.rows[row], rowText(player, layout, row), X + KEYS_X - 2, Y + top - 5, 520, 26)
		end

		setText(layer, player, ids.grid, gridText(#list, first), X + 11, Y + 219, 750, 145)
		setText(layer, player, ids.side, SIDE_TEXT, X + 765, Y + 212, 30, 160)
	end, function(self, player)
		status[player] = nil
		if changed[player] then
			changed[player] = nil
			savePlayerData(player)
		end
	end)

	-- what a key change did, for the status line
	local function keyName(code, layout)
		local key = keyAt[layout][code]
		return key and keyboard.pick(key[3], layout) or tostring(code)
	end

	local options = {window = KeybindsInterface}
	local withNumber = {window = KeybindsInterface, number = true}
	-- the clicks that change every cell
	local heavy = {window = KeybindsInterface, heavy = true}

	onClick("kb_close", function(player)
		KeybindsInterface:remove(player)
	end, options)

	onClick("kb_options", function(player)
		toggleInterface(OptionsInterface, player)
	end, options)

	for _, name in next, {"qwerty", "azerty"} do
		onClick("kb_" .. name, function(player)
			setLayout(player, name == "qwerty")
			changed[player] = true
			KeybindsInterface:update(player)
		end, options)
	end

	onClick("kb_mode", function(player, m)
		if not lists[m] then return end
		mode[player], selected[player], scroll[player] = m, 1, 0
		KeybindsInterface:update(player)
	end, {window = KeybindsInterface, number = true, heavy = true})

	onClick("kb_cell", function(player, index)
		local list = lists[mode[player] or 1]
		if not list[index] then return end
		choose(player, list, index)
		KeybindsInterface:update(player)
	end, withNumber)

	for _, side in next, {"up", "down"} do
		onClick("kb_" .. side, function(player)
			local rows = math.ceil(#lists[mode[player] or 1] / CELLS)
			scroll[player] = math.max(0, math.min(rows - 2, (scroll[player] or 0) + (side == "up" and -1 or 1)))
			KeybindsInterface:update(player)
		end, heavy)
	end

	-- the selected slot's key: value 0 none, 1 default, else a key code
	local function setSlotKey(player, value)
		local slot = lists[mode[player] or 1][selected[player] or 1]
		local label = TR.get(keySlots[slot].label, player)
		local layout = layoutOf(players_file[player])
		-- the slot's key again: no key
		if value > 1 and keyOf(player, slot) == value then value = 0 end
		local done, holder = setKey(player, slot, value)
		if not done then return end
		changed[player] = true
		local code = keyOf(player, slot)
		local lines = {}
		if holder then
			lines[1] = TR.get("key_taken", player,
				keyName(code, layout), TR.get(keySlots[holder].label, player))
		end
		if not code then
			lines[#lines + 1] = TR.get("key_unset", player, label)
		elseif value == 1 then
			lines[#lines + 1] = TR.get("key_default", player, label, keyName(code, layout))
		end
		status[player] = lines[1] and table.concat(lines, "\n")
		KeybindsInterface:update(player)
	end

	onClick("kb_none", function(player)
		setSlotKey(player, 0)
	end, options)

	onClick("kb_default", function(player)
		setSlotKey(player, 1)
	end, options)

	onClick("kb_key", function(player, index)
		local key = keyList[index]
		local code = key and keyboard.pick(key[4], layoutOf(players_file[player]))
		if not code then return end
		setSlotKey(player, code)
	end, withNumber)

	onEvent("GameStart", function()
		for id = 1, #powers do
			lists[1][#lists[1] + 1] = powers[id].slot
			if powers[id].extra then
				lists[1][#lists[1] + 1] = powers[id].extra.slot
			end
		end
		for slot = 1, #keySlots do
			if keySlots[slot].hotkey then
				lists[2][#lists[2] + 1] = slot
			end
			-- the slot's name over its info (keySlots is built at GameStart, after the files load)
			texts.names[keySlots[slot].label] = TR.derive(keySlots[slot].label, function(text)
				return "<font size='16' color='#4ad98a'><b>" .. text .. "</b></font>"
			end)
		end

		local code
		for layout = 1, 2 do
			for row = 1, #keyboard.rows do
				rowCells[layout][row] = buildRow(layout, row)
				for _, key in ipairs(keyboard.rows[row]) do
					key.top = keyboard.tops[row]
					code = keyboard.pick(key[4], layout)
					if code then
						keyAt[layout][code] = key
					end
				end
			end
		end
	end)
end
