-- the colour each chat line starts with
TR.style{
	leaderboard_not_loaded = "<r>",
}

do
	local X, Y = 150, 25 -- under the 25px top bar
	local BACKGROUND = "img@1a2714ca61a" -- 500x375
	local TAB_HIGHLIGHT = {"img@1a2714c5330", "img@1a2714c0fa7", "img@1a2714c0fa7", "img@1a2714c5826"} -- 28x24, per tab
	local PAGE_HIGHLIGHT = "img@1a2714b9d86" -- 24x24
	local ROWS = 14 -- badges are given per page
	local MAX_PAGES = 9
	local ids = {
		title = allocateId("textarea"), tabs = allocateId("textarea"), buttons = allocateId("textarea"),
		position_header = allocateId("textarea"), name_header = allocateId("textarea"),
		community_header = allocateId("textarea"), value_header = allocateId("textarea"),
		positions = allocateId("textarea"), names = allocateId("textarea"), values = allocateId("textarea"),
		pages = allocateId("textarea"),
	}

	local community_images = {
		xx = "1651b327097.png",
		ar = "1651b32290a.png",
		bg = "1651b300203.png",
		br = "1651b3019c0.png",
		cn = "1651b3031bf.png",
		cz = "1651b304972.png",
		de = "1651b306152.png",
		ee = "1651b307973.png",
		en = "1723dc10ec2.png",
		e2 = "1723dc10ec2.png",
		es = "1651b309222.png",
		fi = "1651b30aa94.png",
		fr = "1651b30c284.png",
		gb = "1651b30da90.png",
		hr = "1651b30f25d.png",
		hu = "1651b310a3b.png",
		id = "1651b3121ec.png",
		he = "1651b3139ed.png",
		it = "1651b3151ac.png",
		jp = "1651b31696a.png",
		lt = "1651b31811c.png",
		lv = "1651b319906.png",
		nl = "1651b31b0dc.png",
		ph = "1651b31c891.png",
		pl = "1651b31e0cf.png",
		pt = "17459ce7e29.png",
		ro = "1651b31f950.png",
		ru = "1651b321113.png",
		tr = "1651b3240e8.png",
		vk = "1651b3258b3.png"
	}

	local texts = {
		title = TR.derive("leaderboard", function(text)
			return "<p align='center'><font size='17' color='#F5C451'><b>" .. text
		end),
	}
	-- the column headers
	local function header(text)
		return "<p align='center'><font size='12' color='#93C9CF'><b>" .. text
	end
	TR.style{position = header, username = header, community = header, completed = header, coins = header, time = header}

	-- the boards are read when drawn: the globals get replaced.
	-- shown: the rows the old window showed
	local ROOM = 4
	local tabs = {
		{board = function() return leaderboard end, header = "completed", shown = 70},
		{board = function() return weekleaderboard end, header = "completed", shown = 28},
		{board = function() return coinleaderboard end, header = "coins", shown = 70},
		{board = function() return roomleaderboard end, header = "time", shown = 98},
	}

	-- [player] = {tab, page}
	local shown = newSessionTable()

	local function pageCount(total)
		return math.max(1, math.min(MAX_PAGES, math.ceil(total / ROWS)))
	end

	-- 27px apart from x 12; 3 spaces at 22 are ~23px
	local tab_links = "<textformat tabstops='[27,54,81]'><font size='22'>"
		.. "<a href='event:lb:tab:1'>   </a>\t"
		.. "<a href='event:lb:tab:2'>   </a>\t"
		.. "<a href='event:lb:tab:3'>   </a>\t"
		.. "<a href='event:lb:tab:4'>   </a>"

	-- prev, the circles and next, 30px apart from x 88.
	-- A link wider than 30px skips the next stop, and some players draw spaces wider.
	local page_stops = {}
	for index = 1, MAX_PAGES + 1 do
		page_stops[index] = 30 * index
	end
	page_stops = "<textformat tabstops='[" .. table.concat(page_stops, ",") .. "]'><font size='13'>"

	local function pagesText(page, count)
		local parts = {
			page > 1 and "<a href='event:lb:page:" .. (page - 1) .. "'>    </a>" or "",
		}
		for index = 1, MAX_PAGES do
			if index > count then
				parts[index + 1] = ""
			elseif index == page then
				parts[index + 1] = "  <font color='#F5C451'><b>" .. index .. "</b></font>"
			else
				parts[index + 1] = "<a href='event:lb:page:" .. index .. "'>  <font color='#C8D8DA'>" .. index .. "</font> </a>"
			end
		end
		parts[MAX_PAGES + 2] = page < count and "<a href='event:lb:page:" .. (page + 1) .. "'>    </a>" or ""
		return page_stops .. table.concat(parts, "\t")
	end

	LeaderboardInterface = Window.new(function(self, player, tab, page)
		tab = tabs[tab] and tab or 1
		if not loaded_leaderboard then
			tab = ROOM
		end
		local board = tabs[tab].board()
		local total = math.min(#board, tabs[tab].shown)
		local count = pageCount(total)
		page = math.max(1, math.min(count, tonumber(page) or 1))
		shown[player] = {tab, page}

		local layer = self.layer
		layers.setImage(layer, player, "bg", BACKGROUND, ":1", X, Y, 1)
		layers.setImage(layer, player, "tab", TAB_HIGHLIGHT[tab], ":2", X + 11 + 27 * (tab - 1), Y + 11, 1)
		layers.setImage(layer, player, "page", PAGE_HIGHLIGHT, ":2", X + 118 + 30 * (page - 1), Y + 340, 1)

		layers.setText(layer, player, ids.title, TR.get(texts.title, player), X + 130, Y + 10, 240, 26)
		layers.setText(layer, player, ids.tabs, tab_links, X + 10, Y + 8, 112, 30)
		-- profile 438-460, close 466-488 (y 12-34)
		layers.setText(layer, player, ids.buttons, "<textformat tabstops='[28]'><font size='22'>"
			.. "<a href='event:profile:" .. player .. "'>   </a>\t<a href='event:lb:close'>   </a>", X + 436, Y + 8, 60, 30)

		layers.setText(layer, player, ids.position_header, TR.get("position", player), X + 6, Y + 38, 68, 20)
		layers.setText(layer, player, ids.name_header, TR.get("username", player), X + 75, Y + 38, 222, 20)
		-- wider than its column, around the same center: "Comunidade", "Społeczność" wrap in 82px on some clients
		layers.setText(layer, player, ids.community_header, TR.get("community", player), X + 284, Y + 38, 110, 20)
		layers.setText(layer, player, ids.value_header, TR.get(tabs[tab].header, player), X + 381, Y + 38, 108, 20)

		local hide_names = tab == 3 and not ranks.admin[player]
		local positions, names, values = {}, {}, {}
		local first = ROWS * (page - 1)
		local row, name
		for index = 1, ROWS do
			row = first + index <= total and board[first + index]
			positions[index] = "#" .. (first + index)
			if not row then
				-- filler rows keep every page 14 rows long
				names[index] = TR.get("unknown", player)
				values[index] = 0
			else
				if hide_names then
					name = TR.get("hidden_player", player)
				else
					name = "<a href='event:profile:" .. row[2] .. "'>" .. row[2] .. "</a>"
				end
				if first + index == 1 then
					name = "<cs>" .. name .. "</cs>"
				elseif first + index == 2 then
					name = "<n>" .. name .. "</n>"
				elseif first + index == 3 then
					name = "<ce>" .. name .. "</ce>"
				end
				names[index] = name
				values[index] = row[3]
			end
			layers.setImage(
				layer, player, "flag" .. index, row and community_images[row[4]] or community_images.xx, ":2",
				X + 339, Y + 72 + math.floor(18.85 * (index - 1) + 0.5), 1, true
			)
		end
		-- ~19px lines, 14 fit.
		-- They stop at the page circles so they can't cover their links.
		local rows_font = "<p align='center'><textformat leading='4'><font size='12'>"
		layers.setText(layer, player, ids.positions, rows_font .. "<font color='#8CC4C9'>" .. table.concat(positions, "\n"), X + 12, Y + 62, 57, 278)
		layers.setText(layer, player, ids.names, rows_font .. "<t>" .. table.concat(names, "\n"), X + 76, Y + 62, 221, 278)
		layers.setText(layer, player, ids.values, rows_font .. "<vp>" .. table.concat(values, "\n"), X + 382, Y + 62, 107, 278)

		layers.setText(layer, player, ids.pages, pagesText(page, count), X + 84, Y + 341, 330, 24)
	end, function(self, player)
		shown[player] = nil
	end)

	onEvent("ParsedTextAreaCallback", function(id, player, action, args)
		if action ~= "lb" or not LeaderboardInterface.open[player] then return end
		local state = shown[player]
		if args == "close" then
			LeaderboardInterface:remove(player)
			return
		end

		local kind, value = string.match(args, "^(%a+):(%d+)$")
		value = tonumber(value)
		if kind == "tab" and tabs[value] then
			if value == state[1] then return end
			if value ~= ROOM and not loaded_leaderboard then
				TR.chat("leaderboard_not_loaded", player)
				return
			end
			LeaderboardInterface:update(player, value, 1)
		elseif kind == "page" and value then
			if value == state[2] then return end
			LeaderboardInterface:update(player, state[1], value)
		end
	end)
end
