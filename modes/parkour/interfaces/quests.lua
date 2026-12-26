-- The quests: daily (page 1), weekly (2) and milestones (3), a tab each at the bottom.
-- draw(player, page, data): data is the player's file.
do
	local X, Y = 174, 25 -- centered, under the 25px top bar
	local BACKGROUND = "1a2b364b97c.png" -- 452x375
	local TAB_HIGHLIGHT = {"1a2b364d923.png", "1a2b364e8c5.png", "1a2b364c982.png"} -- 145x32 and 143x32, per tab
	local TAB_X = {10, 155, 298}
	local COIN = "18b29f6977c.png"
	local SKIP, SKIPPED, COMPLETED = "18bab04d3a9.png", "1a2b359abdd.png", "18bdfe01bb3.png"
	local MILESTONE_DONE, MILESTONE_LEFT = "17797d878fa.png", "17797d860b6.png"
	local ids = {
		title = allocateId("textarea"), reset = allocateId("textarea"),
		prizes = allocateId("textarea"), skips = allocateId("textarea"), tab_links = allocateId("textarea"),
	}
	local tab_keys = {"daily", "weekly", "milestones"}
	local tab_ids, description_ids = {}, {}
	for index = 1, #tab_keys do
		tab_ids[index] = allocateId("textarea")
	end
	for index = 1, 4 do
		description_ids[index] = allocateId("textarea")
	end
	-- [player] = page
	local state = newSessionTable()

	local cooldowns = {"daily_quest_button", "weekly_quest_button", "milestone_quest_button"}
	local texts = {tabs = {}, tabs_on = {}}
	do
		-- the title, then a link over the close box (417-440 x 11-34)
		local function title(text)
			return "<textformat tabstops='[402]'><font size='16' color='#F5C451'><b>" .. text
				.. "</b></font><font size='22'>\t<a href='event:quests_close'>   </a>"
		end
		TR.style{
			daily_quests = title, weekly_quests = title, milestone_quests = title,
			-- on one line, under the title: beside it, long titles (French weekly) ran into it
			next_reset = function(text)
				return "<font size='11' color='#D8C8B8'>" .. string.gsub(text, "\n", " ")
			end,
		}
		-- the tabs' labels, the shown one gold
		for index = 1, #tab_keys do
			texts.tabs[index] = TR.derive(tab_keys[index], function(text)
				return "<p align='center'><font size='14' color='#D8C8B8'><b>" .. text
			end)
			texts.tabs_on[index] = TR.derive(tab_keys[index], function(text)
				return "<p align='center'><font size='14' color='#F5C451'><b>" .. text
			end)
		end
	end
	local titles = {"daily_quests", "weekly_quests", "milestone_quests"}

	-- the tabs are 11-154, 154-297 and 297-440 (y 332-363), 15 spaces at 22 are ~116px, centered in each.
	-- Some standalones draw spaces ~12% wider, and a link past a stop skips it: 18 put weekly's link on milestones.
	local tab_links = {}
	for index = 1, #tab_keys do
		tab_links[index] = "<a href='event:quests_tab:" .. index .. "'>" .. string.rep(" ", 15) .. "</a>"
	end
	tab_links = "<textformat tabstops='[143,286]'><font size='22'>" .. table.concat(tab_links, "\t")

	local function resetTime(page)
		local left = select(page, Quests.get_next_reset()) - os.time()
		local day, hour, minute = 24 * 60 * 60 * 1000, 60 * 60 * 1000, 60 * 1000
		if page == 1 then
			return string.format("%sh %sm", math.floor(left / hour), math.floor((left % hour) / minute))
		end
		return string.format(
			"%sd %sh %sm", math.floor(left / day), math.floor((left % day) / hour), math.floor((left % hour) / minute)
		)
	end

	QuestsInterface = Window.new(function(self, player, page, data)
		page = page or 1
		data = data or players_file[player]
		if not data then
			return self:remove(player)
		end
		state[player] = page

		local layer = self.layer
		layers.setImage(layer, player, "bg", BACKGROUND, ":1", X, Y, 1)
		layers.setImage(layer, player, "tab", TAB_HIGHLIGHT[page], ":2", X + TAB_X[page], Y + 332, 1)

		layers.setText(layer, player, ids.title, TR.get(titles[page], player), X + 14, Y + 7, 432, 32)
		layers.setText(
			layer, player, ids.reset, page ~= 3 and TR.get("next_reset", player, resetTime(page)) or nil,
			X + 14, Y + 30, 390, 18
		)

		-- the panels are 11-440 x 64, from y 49, 70 apart: the prize left, the skip button right.
		-- The prizes and the skip links are one textarea each, a line a panel.
		local prizes, links, any_link = {}, {}, false
		for row = 1, 4 do
			local top = Y + 49 + 70 * (row - 1)
			local coin, description, image
			links[row] = ""
			if page == 3 then
				description = Milestones[row].description(player, data)
				local completed = Milestones[row].completed(player, data)
				if completed ~= nil then
					image = completed and MILESTONE_DONE or MILESTONE_LEFT
				end
			else
				local index = row + (page == 2 and 4 or 0)
				local quest = Quests[data:questId(index)]
				coin = COIN
				prizes[row] = quest.prize(index > 4, data:questTarget(index), data:questExtra(index))
				description = quest.description(player, data, index)
				if data:questTs(index) > 0 then
					image = COMPLETED
				elseif Quests.skipped(data, index) then
					image = SKIPPED
				else
					image = SKIP
					links[row] = "<a href='event:quests_skip:" .. index .. "'>   </a>"
					any_link = true
				end
			end
			layers.setImage(layer, player, "coin" .. row, coin, ":2", X + 46, top + 22, 1, true)
			layers.setImage(layer, player, "state" .. row, image, ":2", X + 418, top + 32, 1, true)
			layers.setText(
				layer, player, description_ids[row],
				description ~= "" and "<font size='13' color='#D8C8B8'>" .. description or nil,
				page == 3 and X + 20 or X + 88, top + 14, page == 3 and 368 or 300, 50
			)
		end
		-- 70px lines: a line at 14 is ~17px plus leading 53, at 22 ~27px plus 43
		layers.setText(
			layer, player, ids.prizes,
			page ~= 3 and "<p align='center'><textformat leading='53'><font size='14' color='#FFFFFF'><b>"
				.. table.concat(prizes, "\n") or nil,
			X + 11, Y + 85, 70, 260
		)
		layers.setText(
			layer, player, ids.skips,
			any_link and "<textformat leading='43'><font size='22'>" .. table.concat(links, "\n") or nil,
			X + 407, Y + 67, 28, 270
		)

		local sent = false
		for tab = 1, #tab_keys do
			sent = layers.setText(
				layer, player, tab_ids[tab],
				TR.get((tab == page and texts.tabs_on or texts.tabs)[tab], player),
				X + 11 + 143 * (tab - 1), Y + 338, 143, 22
			) or sent
		end
		-- a label sent again would cover the links
		if not layers.setText(layer, player, ids.tab_links, tab_links, X + 22, Y + 329, 421, 38) and sent then
			layers.raise(layer, player, ids.tab_links, X + 22, Y + 329, 421, 38)
		end
	end, function(self, player)
		state[player] = nil
	end)

	onClick("quests_close", function(player)
		QuestsInterface:remove(player)
	end, {window = QuestsInterface})

	onClick("quests_tab", function(player, tab)
		if not tab_keys[tab] or tab == state[player] then return end
		if not checkCooldown(player, cooldowns[tab], 3000) then return end
		QuestsInterface:update(player, tab, players_file[player])
	end, {window = QuestsInterface, number = true, heavy = true})

	onClick("quests_skip", function(player, index)
		if not checkCooldown(player, "change_quest", 5000) then return end
		local data = players_file[player]
		if Quests.skip(player, data, index) then
			QuestsInterface:update(player, index > 4 and 2 or 1, data)
		end
	end, {window = QuestsInterface, number = true})
end
