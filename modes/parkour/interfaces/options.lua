do
	local X, Y = 210, 25
	local BACKGROUND = "img@1a27121a555"
	local KNOB_ON, KNOB_OFF = "img@1a270b73ca0", "img@1a270b745ce" -- 12x12
	local ids = {header = allocateId("textarea"), labels = allocateId("textarea")}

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

	local texts = {}
	do
		-- the title, then the header buttons (profile, keybinds, close) over the drawn ones.
		-- The profile link takes the player's name.
		TR.style{options = function(text)
			return "<textformat tabstops='[273,303,333]'><font size='18'><b>"
				.. string.gsub(text, "%%", "%%%%") .. "</b></font><font size='16'>"
				.. "\t<a href='event:profile:%s'>    </a>"
				.. "\t<a href='event:hotkeys'>    </a>"
				.. "\t<a href='event:option:close'>    </a></font></textformat>"
		end}
		-- The rows' links, the switch then the label from x 66.
		-- 12px lines with leading 24 match the 38.6px rows (bigger fonts are drawn bigger in some clients).
		texts.labels = TR.derive(labels, function(...)
			local lines = {}
			for row = 1, #labels do
				lines[row] = "<a href='event:option:" .. row .. "'>\t" .. select(row, ...) .. string.rep(" ", 20) .. "</a>"
			end
			-- a click below the last line goes to it, so the empty row gets a line with no link
			lines[#labels + 1] = " "
			return "<textformat tabstops='[43]' leading='24'><font size='12'>" .. table.concat(lines, "\n") .. "</font></textformat>"
		end)
	end

	OptionsInterface = Window.new(function(self, player)
		local file = players_file[player]
		if not file then return end
		local layer = self.layer
		layers.setImage(layer, player, 1, BACKGROUND, ":1", X, Y, 1)
		layers.setText(layer, player, ids.header, TR.get("options", player, player), X + 10, Y + 7, 360, 30)
		layers.setText(layer, player, ids.labels, TR.get(texts.labels, player), X + 21, Y + 57, 345, 310)
		-- knobs 2px inside the switches, 38.6px apart
		for row = 1, #labels do
			layers.setImage(
				layer, player, 1 + row, isOn(file, row) and KNOB_ON or KNOB_OFF, ":1",
				X + (isOn(file, row) and 48 or 34), Y + math.floor(66.5 + 38.6 * (row - 1) + 0.5), 1, true
			)
		end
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
				TR.chat("nohelp", player)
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
