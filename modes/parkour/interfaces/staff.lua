do
	local X, Y = 120, 37 -- centered under the 25px top bar
	local BACKGROUND = "img@1a2740d2b6c" -- 560x350
	local TAB_HIGHLIGHT = {"img@1a2740d39c8", "img@1a2740d4282", "img@1a2740d4282", "img@1a2740d3062"} -- 28x24, per tab
	local ROWS, COLUMNS = 16, 2
	local ids = {header = allocateId("textarea"), power = allocateId("textarea")}
	local tabs = {
		{rank = "mod", label = "moderators"},
		{rank = "mapper", label = "mappers"},
		{rank = "manager", label = "managers"},
		{rank = "admin", label = "administrators"},
	}
	local column_ids = {}
	for index = 1, COLUMNS do
		column_ids[index] = allocateId("textarea")
	end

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

	local nameCache = {}
	local function formatName(name)
		if nameCache[name] then
			return nameCache[name]
		end

		nameCache[name] = string.gsub(
			string.gsub(name, "(#%d%d%d%d)", "<font size='11'><g>%1</g></font>"),
			"([Hh]t)tp", "%1<->tp"
		)
		return nameCache[name]
	end

	-- a textarea with "http" in it isn't shown, so a link has "H$p" for it
	local linkCache = {}
	local function nameLink(name)
		if not linkCache[name] then
			linkCache[name] = "<a href='event:staff:w:" .. string.gsub(name, "([Hh])[Tt][Tt]([Pp])", "%1$%2") .. "'>" .. formatName(name) .. "</a>"
		end
		return linkCache[name]
	end

	local texts = {headers = {}}
	do
		-- each tab's title, then links over the tab icons (27px apart from x 381), the report button (496) and close (526).
		-- The text starts at x 14, and 3 spaces at 22 are ~23px.
		-- The longest title is ~160px, short of the first stop.
		local links = {}
		for index = 1, #tabs do
			links[index] = "<a href='event:staff:tab:" .. index .. "'>   </a>"
		end
		links = "</b></font><font size='22'>\t" .. table.concat(links, "\t")
			.. "\t<a href='event:staff:report'>   </a>\t<a href='event:staff:close'>   </a>"
		for index = 1, #tabs do
			texts.headers[index] = TR.derive(tabs[index].label, function(text)
				return "<textformat tabstops='[367,394,421,448,482,512]'><font size='17' color='#F5C451'><b>" .. text .. links
			end)
		end
		TR.style{staff_power = function(text)
			return "<p align='center'><font size='12' color='#FFE8D8'>" .. text
		end}
	end

	-- the last tab picked, kept between opens
	local tab = newSessionTable()

	Staff = Window.new(function(self, player, picked)
		picked = tabs[picked] and picked or tab[player] or 1
		tab[player] = picked

		local layer = self.layer
		layers.setImage(layer, player, "bg", BACKGROUND, ":1", X, Y, 1)
		layers.setImage(layer, player, "tab", TAB_HIGHLIGHT[picked], ":2", X + 380 + 27 * (picked - 1), Y + 11, 1)

		layers.setText(layer, player, ids.header, TR.get(texts.headers[picked], player), X + 12, Y + 6, 544, 32)
		layers.setText(layer, player, ids.power, TR.get("staff_power", player), X + 23, Y + 63, 514, 22)

		if online_staff.next_show ~= 0 then
			-- the members are loading (!staff): no flags, a sign over the names
			for index = 1, ROWS * COLUMNS do
				layers.setImage(layer, player, "flag" .. index)
			end
			layers.setText(layer, player, column_ids[1], "<p align='center'><font size='24' color='#D8C8B8'>• • •", X + 12, Y + 190, 536, 40)
			layers.setText(layer, player, column_ids[2])
			return
		end

		local show_hidden = perms[player] and (
			perms[player].see_hidden_staff or
			picked == 2 and perms[player].see_hidden_mapper
		)
		local rank = self.sorted_members[tabs[picked].rank] or {_count = 0}

		-- 2 columns 230px apart, centered under staff_power, ~15px lines (12px text)
		local names, column, row, member, commu = {}, 1, 0, nil, nil
		local stop = false
		for index = 1, ROWS * COLUMNS do
			member = not stop and index <= rank._count and rank[index]
			if member and hidden[member] and not show_hidden then
				-- hidden members are sorted last
				member, stop = nil, true
			end
			column = math.ceil(index / ROWS)
			row = index - ROWS * (column - 1)
			if row == 1 then
				names[column] = {}
			end
			if member then
				names[column][row] = nameLink(member)
				if hidden[member] then
					names[column][row] = "<r>" .. names[column][row] .. "</r>"
					commu = hidden[member]
				else
					commu = online[member]
				end
			end
			layers.setImage(
				layer, player, "flag" .. index, member and (community_images[commu] or community_images.xx), ":2",
				X + 66 + 230 * (column - 1), Y + 102 + math.floor(14.85 * (row - 1) + 0.5), 1, true
			)
		end
		for index = 1, COLUMNS do
			layers.setText(layer, player, column_ids[index], "<font size='12'><v>" .. table.concat(names[index], "\n"),
				X + 76 + 230 * (index - 1), Y + 93, 200, 244)
		end
	end)

	onEvent("ParsedTextAreaCallback", function(id, player, action, args)
		if action ~= "staff" or not Staff.open[player] then return end
		if args == "close" then
			Staff:remove(player)
			return
		elseif args == "report" then
			-- as the menu's report button: !report stops in tribe houses and for new accounts
			toggleInterface(ReportInterface, player)
			return
		end

		local name = string.match(args, "^w:([%w_+#*$]+)$")
		if name then
			-- the whisper command to copy, "http" broken by <-> as in the names
			tfm.exec.chatMessage("<j>/w " .. string.gsub(name, "%$", "t<->t"), player)
			return
		end

		local value = tonumber(string.match(args, "^tab:(%d+)$"))
		if value and tabs[value] and value ~= tab[player] then
			Staff:update(player, value)
		end
	end)

	Staff.sorted_members = {}
end
