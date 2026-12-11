do
	local X, Y = 210, 25
	local BACKGROUND = "img@1a26c49e880"
	local ids = {header = allocateId("textarea"), labels = allocateId("textarea"), knobs = allocateId("textarea")}

	-- row n: settings[n] for 1-6, private_maps for 7, 8 is empty
	local labels = {
		"option_qwerty", "option_cooldowns", "option_buttons",
		"option_welcome", "option_announcements", "option_nohelp",
		"option_private_maps",
	}

	local function isOn(file, row)
		if row == 7 then return file.private_maps ~= nil end
		return file.settings[row] == 1
	end

	-- the header buttons (profile, keybinds, close) over the drawn ones
	local function header(player)
		return "<textformat tabstops='[273,303,333]'><font size='18'><b>"
			.. translatedMessage("options", player) .. "</b></font><font size='16'>"
			.. "\t<a href='event:profile:" .. player .. "'>    </a>"
			.. "\t<a href='event:powers'>    </a>"
			.. "\t<a href='event:option:close'>    </a></font></textformat>"
	end

	-- the labels, from x 68.
	-- 12px lines with leading 24 match the 38.6px rows.
	local function labelsText(player)
		local lines = {}
		for row = 1, #labels do
			lines[row] = translatedMessage(labels[row], player)
		end
		return "<textformat leading='24'><font size='12'>" .. table.concat(lines, "\n") .. "</font></textformat>"
	end

	-- 32px lines match the 38.6px rows
	local function knobsText(file)
		local lines = {}
		for row = 1, #labels do
			lines[row] = "<a href='event:option:" .. row .. "'>"
				.. (isOn(file, row) and "\t\t<font color='#3bd16f'>●</font>" or "\t<font color='#e0505e'>●</font>\t")
				.. string.rep(" ", 32) .. "</a>"
		end
		return "<textformat tabstops='[1,18]'><font size='32'>"
			.. table.concat(lines, "\n") .. "</font></textformat>"
	end

	OptionsInterface = Window.new(function(self, player)
		local file = players_file[player]
		if not file then return end
		local layer = self.layer
		layers.setImage(layer, player, 1, BACKGROUND, ":1", X, Y, 1)
		layers.setText(layer, player, ids.header, header(player), X + 10, Y + 7, 360, 30)
		layers.setText(layer, player, ids.labels, labelsText(player), X + 66, Y + 57, 300, 310)
		layers.setText(layer, player, ids.knobs, knobsText(file), X + 21, Y + 40, 350, 310)
	end, function(self, player)
		savePlayerData(player)
	end)

	-- what a row does besides its setting
	local effects = {
		[SET.buttons] = function(player, on)
			if on then
				GameInterface:show(player)
			else
				GameInterface:remove(player)
			end
		end,
		[SET.nohelp] = function(player, on)
			if not on then
				if no_help[player] then
					tfm.exec.removeImage(no_help[player])
					no_help[player] = nil
				end
			else
				no_help[player] = tfm.exec.addImage("1722eeef19f.png", "$" .. player, -10, -35)
				translatedChatMessage("nohelp", player)
			end
		end,
	}

	onEvent("ParsedTextAreaCallback", function(id, player, action, args)
		if not OptionsInterface.open[player] then return end

		if action ~= "option" then return end
		if args == "close" then
			OptionsInterface:remove(player)
			return
		end

		local row = tonumber(args)
		local file = players_file[player]
		if not row or not labels[row] or not file then return end

		local on = not isOn(file, row)
		if row == SET.qwerty then
			setLayout(player, on)
		elseif row == 7 then
			eventParsedTextAreaCallback(0, player, "prof_maps", on and "private" or "public")
		else
			file.settings[row] = on and 1 or 0
			if effects[row] then
				effects[row](player, on)
			end
		end
		OptionsInterface:update(player)
	end)
end
