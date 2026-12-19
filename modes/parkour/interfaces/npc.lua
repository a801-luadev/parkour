-- A shop NPC's page (village/actions.lua): what you pay on the left, what you get on the right.
-- draw(player, page, message, confirm): confirm once the trade button was clicked once.
-- It closes the open windows, Esc closes it.
do
	local X, Y = 170, 57 -- centered, under the currency bar (interfaces/shop.lua, 25-57)
	local BACKGROUND = "img@1a28d1509e2" -- 460x340
	local ids = {
		name = allocateId("textarea"), close = allocateId("textarea"), message = allocateId("textarea"),
		pay = allocateId("textarea"), get = allocateId("textarea"),
		trade = allocateId("textarea"), trade_link = allocateId("textarea"),
		page = allocateId("textarea"), page_links = allocateId("textarea"),
	}
	-- [player] = {page, confirm, message}
	local state = newSessionTable()

	-- the close box is 423-446 x 17-40
	local close_link = "<font size='22'><a href='event:npc_close'>   </a>"
	-- the trade bar is 13-447 x 251-287, 43 spaces at 28 are ~430px
	local trade_link = "<font size='28'><a href='event:npc_trade'>" .. string.rep(" ", 43) .. "</a>"
	-- the << and >> boxes start at x 13 and 367 (y 299-327), 8 spaces at 28 are ~80px
	local page_links = "<textformat tabstops='[351]'><font size='28'>"
		.. "<a href='event:npc_prev'>        </a>\t<a href='event:npc_next'>        </a>"

	-- a panel's amount, at its top right
	local function amount(value, color)
		return value and "<p align='right'><font size='18' color='" .. color .. "'><b>×" .. value
	end

	NPCInterface = Window.new(function(self, player, page, message, confirm)
		state[player] = {page, confirm, message}
		local layer = self.layer
		layers.setImage(layer, player, 1, BACKGROUND, ":1", X, Y, 1)
		-- the panels are 13-204 and 256-447 x 100-243
		layers.setImage(layer, player, 2, page.left_image, ":2", X + 108, Y + 171, 1, true)
		layers.setImage(layer, player, 3, page.right_image, ":3", X + 351, Y + 171, 1, true)

		layers.setText(layer, player, ids.name, "<font size='18' color='#F5C451'><b>" .. page.name, X + 14, Y + 16, 400, 30)
		layers.setText(layer, player, ids.close, close_link, X + 422, Y + 13, 28, 32)
		-- the message box is 13-447 x 55-89: two lines at 11.
		-- White: the colour a chat line starts with (npc_thanks) is dropped.
		layers.setText(
			layer, player, ids.message,
			"<p align='center'><font size='11' color='#FFFFFF'>" .. string.gsub(TR.get(message or page.message, player), "^<%a+>", ""),
			X + 20, Y + 59, 420, 30
		)
		layers.setText(layer, player, ids.pay, amount(page.left_amount, "#F0A898"), X + 18, Y + 104, 180, 26)
		layers.setText(layer, player, ids.get, amount(page.right_amount, "#FFD585"), X + 261, Y + 104, 180, 26)

		local label, link = page.right_button
		if label then
			label = "<p align='center'><font size='15' color='" .. (page.right_disabled and "#B8A070" or "#FFF0C0") .. "'><b>"
				.. TR.get(confirm and "yes" or label, player)
			link = not page.right_disabled and trade_link or nil
		end
		-- the label sent again would cover the link
		if layers.setText(layer, player, ids.trade, label, X + 13, Y + 258, 434, 24) then
			layers.raise(layer, player, ids.trade_link, X + 14, Y + 250, 432, 38)
		end
		layers.setText(layer, player, ids.trade_link, link, X + 14, Y + 250, 432, 38)

		local number = page.count and page.count > 1 and page.index
		layers.setText(
			layer, player, ids.page,
			number and "<p align='center'><font size='12' color='#A89878'>" .. number .. " / " .. page.count,
			X + 100, Y + 304, 260, 20
		)
		layers.setText(layer, player, ids.page_links, (page.prev or page.next) and page_links or nil, X + 14, Y + 295, 432, 36)
	end, function(self, player)
		state[player] = nil
		shop_state.npcBar(player, false)
	end)

	-- another NPC while it's open replaces the page shown
	function NPCInterface:show(player, page, message)
		if self.open[player] then
			self:draw(player, page, message)
		else
			-- another window's text areas would show through it
			closeAllInterfaces(player)
			Window.show(self, player, page, message)
			shop_state.npcBar(player, true)
		end
	end

	onClick("npc_close", function(player)
		NPCInterface:remove(player)
	end, {window = NPCInterface})

	onClick("npc_trade", function(player)
		local page, confirm, message = state[player][1], state[player][2], state[player][3]
		if not page.right_button or page.right_disabled then return end
		-- the first click asks to confirm, the message stays
		if not confirm then
			NPCInterface:update(player, page, message, true)
		elseif eventTradeNPC then
			eventTradeNPC(player, page)
		end
	end, {window = NPCInterface})

	for _, side in next, {"prev", "next"} do
		onClick("npc_" .. side, function(player)
			local to = state[player][1][side]
			if not to then return end
			-- pick: the player's own page (a badge group's next step)
			if to.pick then
				NPCInterface:update(player, to.pick(player))
			else
				NPCInterface:update(player, to)
			end
		end, {window = NPCInterface, heavy = true})
	end
end
