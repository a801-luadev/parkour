do
	local X, Y = 0, 25 -- under the 25px top bar
	local BACKGROUND = "img@1a2712122a7" -- 800x375, the menu icons and the X drawn in
	local HIGHLIGHTER = "img@1a270a18129" -- 114x28, over the active menu row
	local ids = {
		menu = allocateId("textarea"), sub = allocateId("textarea"),
		version = allocateId("textarea"), page = allocateId("textarea"), close = allocateId("textarea"),
	}

	-- {page, label translation}: the menu rows, then the rules subpages under Rules
	local menu = {
		{"help", "help"},
		{"staff", "staff"},
		{"contribute", "contribute"},
		{"rules", "rules"},
	}
	local sub = {
		{"rules2", "report_troll"},
		{"rules3", "tab_misc"},
		{"rules4", "report_hack"},
		{"rules5", "tab_ban"},
	}
	local rows = {} -- [page] = {menu or sub, index}
	local pages = {} -- every page, numbered: help_page's argument
	for index = 1, #menu do
		rows[menu[index][1]] = {menu, index}
		pages[#pages + 1] = menu[index][1]
	end
	for index = 1, #sub do
		rows[sub[index][1]] = {sub, index}
		pages[#pages + 1] = sub[index][1]
	end
	local pageNumber = {}
	for index = 1, #pages do
		pageNumber[pages[index]] = index
	end

	-- builder.py replaces the placeholder with the build's version
	local version_text = string.format(
		"<font size='9' color='#8C82AA'><a href='event:news'>%s</a></font>",
		(string.gsub("__BUILD_VERSION__", "%+", "\n", 1)) -- date and sha on their own lines
	)

	-- a menu's rows with page's row lit, from the rows' labels
	local function rowsText(list, page, labels, size, leading, chars)
		local lines = {}
		local label, count
		for index = 1, #list do
			label = labels[index]
			count = #string.gsub(label, "[\128-\191]", "")
			-- a long label drops bold and a size, a longer one two (hu Hozzájárulás, pl Przeszkadzanie)
			if count > chars then
				label = string.format("<font size='%d'>%s</font>", count > chars + 2 and size - 2 or size - 1, label)
			else
				label = "<b>" .. label .. "</b>"
			end
			-- the tab before the label makes the icon part of the link, the spaces after it the rest of the row
			lines[index] = string.format(
				"<a href='event:help_page:%d'>\t<font color='%s'>%s</font>%s</a>",
				pageNumber[list[index][1]],
				list[index][1] == page and "#FFFFFF" or "#BDB3D6",
				label,
				string.rep(" ", 12)
			)
		end
		return string.format(
			"<textformat tabstops='[23]' leading='%d'><font size='%d'>%s</font></textformat>",
			leading, size, table.concat(lines, "\n")
		)
	end

	-- per page: its menu, subpage rows and text
	local texts = {menu = {}, sub = {}, page = {}}
	do
		-- 11px lines with leading 17 match the menu's 30px rows, 10px with 14 the subpages' 26px ones
		local function deriveRows(name, list, size, leading, chars)
			local keys = {}
			for index = 1, #list do
				keys[index] = list[index][2]
			end
			for page in next, rows do
				texts[name][page] = TR.derive(keys, function(...)
					return rowsText(list, page, {...}, size, leading, chars)
				end)
			end
		end
		deriveRows("menu", menu, 11, 17, 12)
		deriveRows("sub", sub, 10, 14, 10)

		for page in next, rows do
			texts.page[page] = TR.derive("help_" .. page, function(text)
				-- the rules pages are the longest: at 10 they fit in every language
				if rows[page][1] == sub or page == "rules" then
					text = "<font size='10'>" .. text .. "</font>"
				end
				-- Lines are drawn a bit wider than the game wraps them, and it varies by player.
				-- The margin leaves room before the textarea clips them.
				return "<textformat rightmargin='14'>" .. text .. "</textformat>"
			end)
		end
	end

	HelpInterface = Window.new(function(self, player, page)
		if not rows[page] then
			page = "help"
		end
		local layer = self.layer
		local list, index = rows[page][1], rows[page][2]
		layers.setImage(layer, player, 1, BACKGROUND, ":1", X, Y, 1)
		if list == menu then
			-- rows 30px apart from y 16
			layers.setImage(layer, player, 2, HIGHLIGHTER, ":1", X + 16, Y + 16 + 30 * (index - 1), 1)
		else
			-- rows 26px apart from y 137, the highlighter at 85%
			layers.setImage(layer, player, 2, HIGHLIGHTER, ":1", X + 34, Y + 137 + 26 * (index - 1), 0.85)
		end
		-- The textareas reach the panel's edge: a label that breaks onto a second line moves the rows below.
		layers.setText(layer, player, ids.menu, TR.get(texts.menu[page], player), X + 18, Y + 21, 118, 120)
		layers.setText(layer, player, ids.sub, TR.get(texts.sub[page], player), X + 34, Y + 140, 102, 110)
		layers.setText(layer, player, ids.version, version_text, X + 37, Y + 332, 95, 28)
		-- The page stops at the close link, so it can't take its clicks.
		-- Its margin keeps the lines left of the X's notch.
		layers.setText(layer, player, ids.page, TR.get(texts.page[page], player), X + 150, Y + 12, 612, 352)
		-- the X box is 767-790, 9-33
		layers.setText(layer, player, ids.close, "<a href='event:help_close'><font size='18'>     </font></a>", X + 765, Y + 8, 28, 26)
	end)

	onClick("help_close", function(player)
		HelpInterface:remove(player)
	end, {window = HelpInterface})

	onClick("help_page", function(player, index)
		if not pages[index] then return end
		HelpInterface:update(player, pages[index])
	end, {window = HelpInterface, number = true, heavy = true})
end
