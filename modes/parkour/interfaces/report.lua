ReportValidReasons = { "troll", "force", "hack", "bug" }
do
	local X, Y = 120, 37 -- centered under the 25px top bar
	local BACKGROUND = "1a2b3641c6e.png" -- 560x350
	local TAB_HIGHLIGHT = {"1a2b3645bb5.png", "1a2b3643bb1.png", "1a2b3643bb1.png", "1a2b3644be5.png"} -- 135/136x28, per tab
	local TAB_X = {11, 145, 279, 414}
	local PLAYER_HIGHLIGHT = "1a2b3642c11.png" -- 252x28
	local ROWS = 4 -- 25px rows over the 28px player highlighter
	local reasons = ReportValidReasons
	local ids = {
		header = allocateId("textarea"), intro = allocateId("textarea"),
		tab_links = allocateId("textarea"), players = allocateId("textarea"), pages = allocateId("textarea"),
		reason = allocateId("textarea"), room = allocateId("textarea"),
		send = allocateId("textarea"), send_link = allocateId("textarea"),
	}
	local tab_ids = {}
	for index = 1, #reasons do
		tab_ids[index] = allocateId("textarea")
	end

	ReportValidReasons = {}
	for index = 1, #reasons do
		ReportValidReasons[reasons[index]] = index
	end

	-- [player] = {reason, selected, page}
	local state = newSessionTable()

	local texts = {reasons = {}, tabs = {}, tabs_on = {}}
	do
		-- the title, then links over the shield (staff, x 496-518) and close (526-548) buttons.
		-- The longest title is ~310px, short of the first stop.
		TR.style{
			report_title = function(text)
				return "<textformat tabstops='[482,512]'><font size='17' color='#F5C451'><b>" .. text
					.. "</b></font><font size='22'>\t<a href='event:report_staff'>   </a>\t<a href='event:report_close'>   </a>"
			end,
			report_window = function(text)
				return "<font size='11' color='#D8C8B8'>" .. text
			end,
			-- the room's name after its label
			report_room = function(text)
				return "<font size='12'><r><b>" .. string.gsub(text, "%%", "%%%%") .. "</b> <n>%s"
			end,
		}
		-- the send button, bright once it can be sent
		texts.send = TR.derive("report_send", function(text)
			return "<p align='center'><font size='14' color='#FFF0E0'><b>" .. text
		end)
		texts.send_off = TR.derive("report_send", function(text)
			return "<p align='center'><font size='14' color='#B89890'>" .. text
		end)
		-- the reason box: its label, then the picked reason's help (at 12 the force help is too long in some languages)
		texts.reason = TR.derive("report_reason", function(text)
			return "<font size='11'><r><b>" .. text .. "</b> <n>"
		end)
		for index = 1, #reasons do
			local reason = reasons[index]
			texts.reasons[reason] = TR.derive({"report_reason", "report_" .. reason .. "_desc"}, function(text, help)
				return "<font size='11'><r><b>" .. text .. "</b> <n>" .. help
			end)
			-- the tabs' labels, the picked one gold. Not bold: Polish labels are too wide for the box in bold.
			texts.tabs[reason] = TR.derive("report_" .. reason, function(text)
				return "<p align='center'><font size='11' color='#D8C8B8'>" .. text
			end)
			texts.tabs_on[reason] = TR.derive("report_" .. reason, function(text)
				return "<p align='center'><font size='11' color='#D8C8B8'><font color='#F5C451'>" .. text .. "</font>"
			end)
		end
	end

	-- the boxes are 134px apart from x 12, and 14 spaces at 22 are ~108px
	local tab_links = {}
	for index = 1, #reasons do
		tab_links[index] = "<a href='event:report_reason:" .. index .. "'>              </a>"
	end
	tab_links = "<textformat tabstops='[134,268,402]'><font size='22'>" .. table.concat(tab_links, "\t")

	-- the players !report accepts: in the room, not you, not souris, not banned
	local function reportable(player, name)
		local info = in_room[name] and room.playerList[name]
		return info and name ~= player and info.id ~= 0 and string.byte(name) ~= 42 and not bans[info.id]
	end

	-- sorted so the pages stay put
	local function playerList(player)
		local list, count = {}, 0
		for name in next, in_room do
			if reportable(player, name) then
				count = count + 1
				list[count] = name
			end
		end
		table.sort(list)
		return list, count
	end

	ReportInterface = Window.new(function(self, player, reason, selected, page)
		local list, count = playerList(player)
		local pages = math.max(1, math.ceil(count / ROWS))
		if selected then
			local found
			for index = 1, count do
				if list[index] == selected then
					found = index
					break
				end
			end
			if not found then
				-- they left the room
				selected = nil
			elseif not page then
				page = math.ceil(found / ROWS)
			end
		end
		page = math.max(1, math.min(pages, page or 1))
		state[player] = {reason, selected, page}

		local layer = self.layer
		layers.setImage(layer, player, "bg", BACKGROUND, ":1", X, Y, 1)
		local tab = ReportValidReasons[reason]
		layers.setImage(layer, player, "tab", tab and TAB_HIGHLIGHT[tab], ":2", X + TAB_X[tab or 1], Y + 126, 1)

		layers.setText(layer, player, ids.header, TR.get("report_title", player), X + 12, Y + 6, 544, 32)
		layers.setText(layer, player, ids.intro, TR.get("report_window", player), X + 16, Y + 50, 528, 67)

		local sent = false
		for index = 1, #reasons do
			sent = layers.setText(
				layer, player, tab_ids[index],
				TR.get((index == tab and texts.tabs_on or texts.tabs)[reasons[index]], player),
				X + 12 + 134 * (index - 1), Y + 131, 134, 20
			) or sent
		end
		-- a label sent again would cover the links
		if not layers.setText(layer, player, ids.tab_links, tab_links, X + 10, Y + 123, 540, 32) and sent then
			layers.raise(layer, player, ids.tab_links, X + 10, Y + 123, 540, 32)
		end

		-- 25px lines (12px text, leading 10), one per highlighter row
		local names, name, row = {}, nil, nil
		local first = ROWS * (page - 1)
		for index = 1, math.min(ROWS, count - first) do
			name = list[first + index]
			if name == selected then
				row = index
				names[index] = "<font color='#4EC990'><b>" .. formatName(name) .. "</b></font>"
			else
				names[index] = "<a href='event:report_player:" .. name .. "'>" .. formatName(name) .. "</a>"
			end
		end
		layers.setImage(layer, player, "player", row and PLAYER_HIGHLIGHT, ":2", X + 18, Y + 165 + 25 * ((row or 1) - 1), 1)
		-- taller than its 4 rows, as some players draw lines taller and cut the 4th.
		-- It reaches into the page row, whose links are sent again after it.
		sent = layers.setSafeText(layer, player, ids.players, "<p align='center'><textformat leading='10'><font size='12' color='#D8C8B8'>"
			.. table.concat(names, "\n"), X + 18, Y + 168, 252, 125)
		-- links over the drawn arrows (x 14-32 and 255-273), the page between them.
		-- 3 spaces at 18 are ~19px.
		-- The page is left-aligned at its stop, so it starts half its width early (a bold digit at 12 is ~7px).
		local page_text = page .. "/" .. pages
		local middle = math.floor(129.5 - 3.5 * #page_text + 0.5)
		if not layers.setText(layer, player, ids.pages, "<textformat tabstops='[" .. middle .. ",241]'><font size='18'>"
			.. (page > 1 and "<a href='event:report_page:" .. (page - 1) .. "'>   </a>" or "")
			.. "\t<font size='12' color='#D8C8B8'><b>" .. page_text .. "</b></font>\t"
			.. (page < pages and "<a href='event:report_page:" .. (page + 1) .. "'>   </a>" or ""),
			X + 12, Y + 271, 268, 26) and sent then
			layers.raise(layer, player, ids.pages, X + 12, Y + 271, 268, 26)
		end

		layers.setText(layer, player, ids.reason, TR.get(reason and texts.reasons[reason] or texts.reason, player),
			X + 292, Y + 170, 250, 120)
		layers.setSafeText(layer, player, ids.room, TR.get("report_room", player, room.name), X + 14, Y + 311, 350, 22)

		-- send 370-548 x 304-338, a link only once it can be sent
		local ready = reason and selected
		sent = layers.setText(layer, player, ids.send, TR.get(ready and texts.send or texts.send_off, player),
			X + 370, Y + 311, 178, 24)
		if not layers.setText(layer, player, ids.send_link, ready and "<font size='24'><a href='event:report_send'>                         </a>" or nil,
			X + 368, Y + 303, 182, 36) and sent then
			layers.raise(layer, player, ids.send_link, X + 368, Y + 303, 182, 36)
		end
	end, function(self, player)
		state[player] = nil
	end)

	onClick("report_close", function(player)
		ReportInterface:remove(player)
	end, {window = ReportInterface})

	onClick("report_staff", function(player)
		eventChatCommand(player, "staff")
	end, {window = ReportInterface, heavy = true})

	onClick("report_send", function(player)
		local current = state[player]
		if not current[1] or not current[2] then return end
		eventChatCommand(player, "report " .. current[2] .. " " .. current[1])
		ReportInterface:remove(player)
	end, {window = ReportInterface})

	onClick("report_reason", function(player, index)
		local current, reason = state[player], reasons[index]
		if not reason or reason == current[1] then return end
		ReportInterface:update(player, reason, current[2], current[3])
	end, {window = ReportInterface, number = true})

	onClick("report_player", function(player, name)
		local current = state[player]
		if not name or not reportable(player, name) or name == current[2] then return end
		ReportInterface:update(player, current[1], name, current[3])
	end, {window = ReportInterface})

	onClick("report_page", function(player, page)
		local current = state[player]
		if page == current[3] then return end
		-- a page change drops the picked player, who'd be off the page
		ReportInterface:update(player, current[1], nil, page)
	end, {window = ReportInterface, number = true, heavy = true})
end
