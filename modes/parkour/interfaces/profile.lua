do
	local background = "img@1a25136bdbc" -- 500x375, the badge panel and the X drawn in
	local highlighter = "img@1a25136b247" -- 40x40, under the badge used with F2
	-- badge panel: 3 columns of 40px cells, from 29, 69 (inside 14-164, 55-361)
	local cell_x, cell_y, columns = 29, 69, 3

	local nameCache = {}
	local function formatName(name)
		if nameCache[name] then
			return nameCache[name]
		end

		nameCache[name] = string.gsub(
			string.gsub(name, "(#%d%d%d%d)", "<font size='15'><g>%1</g></font>"),
			"([Hh]t)tp", "%1<->tp"
		)
		return nameCache[name]
	end

	local staff = {
		{"admin", "172e0cf7ce5.png"},
		{"bot", "172e0cf7ce5.png"},
		{"mod", "173eeb6cd94.png"},
		{"mapper", "17323cc35d1.png"},
		{"translator", "173f3263916.png"}
	}
	local images = {}
	local highlights = {} -- [player] = image id
	local bigBadges = {} -- [player] = image id
	local slots = {} -- [player] = {[group] = cell index} of the profile shown
	local unsaved = {} -- [player] = true: their F2 badge changed, saved on close

	local function hasBadge(file, group)
		local pbg = file and file.badges
		return badges[group] and pbg and pbg[group] and pbg[group] > 0
	end

	-- the badge group a player shows with F2, nil for a random one
	function emoteBadge(player)
		local file = players_file[player]
		local group = file and file.be
		if group and not hasBadge(file, group) then
			file.be = nil -- the badge is gone: saved with the next save
			return
		end
		return group
	end

	-- the badge group described: the clicked one, else the last one they have
	local function shownGroup(file, group)
		if group and hasBadge(file, group) then
			return group
		end
		for index = #badges, 1, -1 do
			if hasBadge(file, index) then
				return index
			end
		end
	end

	local function infoText(player, profile, data, group)
		local file = data or players_file[profile]
		group = shownGroup(file, group)
		if not group then
			return ""
		end
		return "<v>" .. translatedMessage("help_badge_" .. badges[group][file.badges[group]][1], player)
	end

	-- the badges' links, one textarea over the panel: a line per row (a size
	-- 33 Verdana line is ~40px), tabstops for the columns (40px apart, from
	-- the text's start 2px into the textarea); 3 spaces at 33 are ~35px
	local function badgeLinks(file)
		local lines, line, count = {}, {}, 0
		for index = 1, #badges do
			if hasBadge(file, index) then
				count = count + 1
				line[#line + 1] = "<a href='event:big_badge:" .. index .. "'>   </a>"
				if count % columns == 0 then
					lines[#lines + 1] = table.concat(line, "\t")
					line = {}
				end
			end
		end
		if #line > 0 then
			lines[#lines + 1] = table.concat(line, "\t")
		end
		return "<textformat tabstops='[40,80]'><font size='33'>" .. table.concat(lines, "\n") .. "</font></textformat>"
	end

	-- the shown badge's 100x100 image at the bottom right (388-488, 261-361)
	local function drawBigBadge(player)
		if bigBadges[player] then
			tfm.exec.removeImage(bigBadges[player])
			bigBadges[player] = nil
		end

		local shown = Profile.args[player]
		local file = shown[2] or players_file[ shown[1] ]
		local group = shownGroup(file, shown[3])
		if not group then return end

		bigBadges[player] = tfm.exec.addImage(
			badges[group][file.badges[group]][3], ":3",
			Profile.x + 388, Profile.y + 261, player
		)
	end

	-- the highlighter under the F2 badge, own profile only
	local function drawEmoteChoice(player)
		if highlights[player] then
			tfm.exec.removeImage(highlights[player])
			highlights[player] = nil
		end

		local group = Profile.args[player][1] == player and emoteBadge(player)
		local slot = group and slots[player] and slots[player][group]
		if not slot then return end

		highlights[player] = tfm.exec.addImage(
			highlighter, ":2",
			Profile.x + cell_x + 40 * ((slot - 1) % columns),
			Profile.y + cell_y + 40 * math.floor((slot - 1) / columns),
			player
		)
	end

	Profile = Interface.new(150, 25, 500, 375, true) -- under the 25px top bar
		:setShowCheck(function(self, player, profile, data)
			local file = data or players_file[profile]
			return (file
					and file.v == data_version)
		end)

		:addImage({
			image = background,
			target = ":1",
			x = 0, y = 0
		})

		:addTextArea({
			alpha = 0,
			x = 13, y = 8,
			width = 310,
			height = 34,
			canUpdate = true,
			text = function(self, player, profile)
				return "<font size='20' face='Verdana'><v><b>" .. formatName(profile)
			end
		})

		:onUpdate(function(self, player, profile, data)
			local container = images[player]
			if not container then
				container = {_count = 0}
				images[player] = container
			else
				for index = 1, container._count do
					tfm.exec.removeImage(container[index])
				end
				container._count = 0
			end

			local x = self.x + 427
			if not (data or players_file[profile]).hidden then
				for index = 1, #staff do
					if ranks[ staff[index][1] ][profile] then
						container._count = container._count + 1
						container[ container._count ] = tfm.exec.addImage(staff[index][2], ":3", x, self.y + 14, player)
						x = x - 25
					end
				end
			end

			local slot = {}
			slots[player] = slot
			local file = data or players_file[profile]
			local count = 0
			for index = 1, #badges do
				if hasBadge(file, index) then
					count = count + 1
					slot[index] = count
					container._count = container._count + 1
					container[ container._count ] = tfm.exec.addImage(
						badges[index][file.badges[index]][2], ":3",
						self.x + cell_x + 5 + 40 * ((count - 1) % columns),
						self.y + cell_y + 5 + 40 * math.floor((count - 1) / columns),
						player
					)
				end
			end

			drawEmoteChoice(player)
			drawBigBadge(player)
		end)
		:onRemove(function(self, player, profile)
			for index = 1, images[player]._count do
				tfm.exec.removeImage(images[player][index])
			end
			images[player]._count = 0
			if highlights[player] then
				tfm.exec.removeImage(highlights[player])
				highlights[player] = nil
			end
			if bigBadges[player] then
				tfm.exec.removeImage(bigBadges[player])
				bigBadges[player] = nil
			end
			slots[player] = nil
			if unsaved[player] then
				unsaved[player] = nil
				savePlayerData(player)
			end
		end)

		-- Badge links over the panel's cells (cell_x, cell_y)
		:addTextArea({
			x = cell_x + 3, y = cell_y - 2,
			width = 40 * columns, height = 290,
			canUpdate = true,
			text = function(self, player, profile, data)
				return badgeLinks(data or players_file[profile])
			end,
			alpha = 0
		})

		:addTextArea({
			name = "stats",
			x = 175, y = 52,
			width = 315, height = 205,
			canUpdate = true,
			text = function(self, player, profile, data)
				local file = (data or players_file[profile])
				local displayStats = (not file.private_maps or player == profile or (perms[player] and perms[player].see_private_maps))

				return translatedMessage(
					"profile", player,
					file.private_maps and translatedMessage("private_maps", player) or "",

					displayStats and string.format(
						"<%s>★ %s</%s> <G>-</G> <%s>★★ %s</%s> <G>-</G> <%s>★★★ %s</%s>\n\n",
						difficulty_color[1], file.dc[1], difficulty_color[1],
						difficulty_color[2], file.dc[2], difficulty_color[2],
						difficulty_color[3], file.dc[3], difficulty_color[3]
					) or "",

					displayStats and translatedMessage("map_count", player, file.c, file.week[1], file:hourCount(os.time())) or "",

					profile == player and string.format(
						"<a href='event:prof_maps:%s'><j>[%s]</j></a>",
						file.private_maps and "public" or "private",
						translatedMessage(file.private_maps and "make_public" or "make_private", player)
					) or "",

					leaderboard[profile] and ("#" .. leaderboard[profile]) or "N/A",

					weekleaderboard[profile] and ("#" .. weekleaderboard[profile]) or "N/A",

					displayStats and translatedMessage("title_count", player, file.tc, file.cc) or "",

					displayStats and translatedMessage(
						"quest_stats",
						player,
						file:questCompletions(5), file:questCompletions(1),
						file:questStreak(5), file:questStreak(1)
					) or ""
				)
			end,
			alpha = 0
		})

		-- Badges: the help text, or the clicked badge's (args[3]), left of its
		-- big image
		:addTextArea({
			name = "info",
			x = 175, y = 261,
			width = 205, height = 100,
			canUpdate = true,
			text = function(self, player, profile, data, group)
				return infoText(player, profile, data, group)
			end,
			alpha = 0
		})

		-- Close button: the X box is 459-486, 13-40
		:addTextArea({
			text = "<a href='event:hideprofile'><font size='50'>   </font></a>",
			alpha = 0,
			x = 454, y = 8,
			width = 37, height = 37
		})

	onEvent("PlayerLeft", function(player)
		images[player] = nil
		highlights[player] = nil
		bigBadges[player] = nil
		slots[player] = nil
		unsaved[player] = nil
	end)

	onEvent("ParsedTextAreaCallback", function(id, player, action, args)
		if action == "big_badge" then
			if not Profile.open[player] then return end
			if not checkCooldown(player, "big_badge", 1000) then return end
			local group = tonumber(args)
			local shown = Profile.args[player]
			local file = shown[2] or players_file[ shown[1] ]
			if not group or not hasBadge(file, group) then
				return
			end
			if shownGroup(file, shown[3]) ~= group then
				shown[3] = group
				ui.updateTextArea(
					Profile.elements.info.id,
					infoText(player, shown[1], shown[2], group),
					player
				)
				drawBigBadge(player)
			end

			-- own profile: the clicked badge is shown with F2, the chosen one
			-- clicked again goes back to random
			if shown[1] == player and players_file[player] then
				local file = players_file[player]
				if emoteBadge(player) == group then
					file.be = nil
				else
					file.be = group
				end
				unsaved[player] = true
				drawEmoteChoice(player)
			end
		elseif action == "prof_maps" then
			if not checkCooldown(player, "mapsToggle", 500) then return end
			if not players_file[player] then return end

			if args == "public" then
				players_file[player].private_maps = nil
			else
				players_file[player].private_maps = true
			end

			savePlayerData(player)

			-- only the stats change: the rest isn't redrawn
			local shown = Profile.open[player] and Profile.args[player]
			if shown and shown[1] == player then
				local stats = Profile.elements.stats
				ui.updateTextArea(stats.id, stats:text_fnc(player, player, shown[2]), player)
			end
		end
	end)
end
