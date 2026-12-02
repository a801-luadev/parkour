local HelpInterface
do
	local background = "img@1a23ac129a1" -- 800x375, menu slots and the X drawn in
	local highlighter = "img@1a23ac130ea" -- 111x36, over the active menu slot
	local slot_y = {9, 49, 89, 129, 169, 209, 249, 289, 329} -- menu slots, x = 9
	-- a menu line at menu_size and an empty line at gap_size fill a slot (40px)
	local menu_size, gap_size = 12, 21

	local menus = { -- {page, label translation}
		main = {
			{"help", "help"},
			{"staff", "staff"},
			{"contribute", "contribute"},
			{"changelog", "changelog"},
			{"rules", "rules"},
		},
		rules = {
			{"help", nil}, -- back
			{"rules", "rules"},
			{"rules2", "report_troll"},
			{"rules3", "tab_misc"},
			{"rules4", "report_hack"},
			{"rules5", "tab_ban"},
		},
	}
	local page_menu = {
		help = "main", staff = "main", contribute = "main", changelog = "main",
		rules = "rules", rules2 = "rules", rules3 = "rules", rules4 = "rules", rules5 = "rules",
	}
	local page_slot = {
		help = 1, staff = 2, contribute = 3, changelog = 4,
		rules = 2, rules2 = 3, rules3 = 4, rules4 = 5, rules5 = 6,
	}

	local menu_texts = {} -- [lang][menu name] = text
	local highlights = {} -- [player] = image id

	local function menuText(player, name)
		local lang = player_langs[player]
		local cache = menu_texts[lang]
		if not cache then
			cache = {}
			menu_texts[lang] = cache
		end
		if cache[name] then return cache[name] end

		local menu = menus[name]
		local lines = {}
		for index = 1, #menu do
			lines[index] = string.format(
				"<a href='event:help_page:%s'>%s</a>",
				menu[index][1],
				menu[index][2] and translatedMessage(menu[index][2], player) or "«"
			)
		end
		cache[name] = string.format(
			"<p align='center'><font size='%d'>%s</font></p>",
			menu_size,
			table.concat(lines, string.format("\n<font size='%d'>\n</font>", gap_size))
		)
		return cache[name]
	end

	HelpInterface = Interface.new(0, 25, 800, 375, true) -- under the 25px top bar
		:setDefaultArgs("help")
		:avoidDoubleUpdates()

		:addImage({
			image = background,
			target = ":1",
			x = 0, y = 0
		})

		:onUpdate(function(self, player, page)
			if self.open[player] then -- a page change, not the show
				-- added again, not updated: updateTextArea keeps the old text's format
				local data
				for _, name in next, {"page", "close"} do -- close stays above the page
					data = self.elements[name]
					ui.addTextArea(
						data.id,
						data.text_str or data:text_fnc(player, page),
						player,
						data.x, data.y, data.width, data.height,
						data.background, data.border, data.alpha,
						self.fixed
					)
				end
			end

			if highlights[player] then
				tfm.exec.removeImage(highlights[player])
			end
			highlights[player] = tfm.exec.addImage(
				highlighter, ":2", self.x + 9, self.y + slot_y[page_slot[page]], player
			)
		end)
		:onRemove(function(self, player)
			if highlights[player] then
				tfm.exec.removeImage(highlights[player])
				highlights[player] = nil
			end
		end)

		-- Menu
		:addTextArea({
			x = 9, y = 17,
			width = 111, height = 348,
			canUpdate = true,
			text = function(self, player, page)
				return menuText(player, page_menu[page])
			end,
			alpha = 0
		})

		-- Page (added again on a page change, in onUpdate)
		:addTextArea({
			name = "page",
			x = 142, y = 12,
			width = 644, height = 351,
			text = function(self, player, page)
				return translatedMessage("help_" .. page, player)
			end,
			alpha = 0
		})

		-- Close button: the X box is 763-795, 5-37
		:addTextArea({
			name = "close",
			text = "<a href='event:close_help'><font size='60'>    </font></a>",
			x = 758, y = 0,
			width = 42, height = 42,
			alpha = 0
		})

	onEvent("PlayerLeft", function(player)
		highlights[player] = nil
	end)

	onEvent("RawTextAreaCallback", function(id, player, cb)
		if cb == "close_help" then
			if not checkCooldown(player, "close_help", 1000) then return end
			HelpInterface:remove(player)
		end
	end)

	onEvent("ParsedTextAreaCallback", function(id, player, action, args)
		if action ~= "help_page" or not page_menu[args] then return end
		HelpInterface:update(player, args)
	end)
end
