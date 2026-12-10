OptionsInterface = Interface.new(168, 46, 465, 330, true)
OptionsInterface
	:loadTemplate(WindowBackground)
	:addTextArea({
		text = function(self, player)
			return translatedMessage("options", player)
				:format((keyboard.bindings[ keyOf(player, hotkeys.kill.slot) or 77 ] or "?"):gsub('\n', ' '))
		end,
		alpha = 0
	})
	:loadComponent(
		Button.new():setTranslation("close")
		:onClick(function(self, player)
			self.parent:remove(player)
		end)
		:setPosition(10, 305):setSize(445, 15)
	)
	:onRemove(function(self, player)
		savePlayerData(player)
	end)

	:loadComponent(
		Toggle.new(435, 55, false)
		:onToggle(function(self, player, state) -- qwerty or azerty keyboard
			setLayout(player, state)
		end)
		:onUpdate(function(self, player)
			local setting = players_file[player].settings[SET.qwerty] == 1
			if (self.state[player] and not setting) or (not self.state[player] and setting) then
				self:toggle(player)
			end
		end)
	)
	:loadComponent(
		Toggle.new(435, 81, false)
		:onToggle(function(self, player, state) -- the kill key (off: DEL only)
			setKey(player, hotkeys.kill.slot, state and 1 or 0)

			OptionsInterface:remove(player)
			OptionsInterface:show(player)
		end)
		:onUpdate(function(self, player)
			local setting = keyOf(player, hotkeys.kill.slot) ~= nil
			if (self.state[player] and not setting) or (not self.state[player] and setting) then
				self:toggle(player)
			end
		end)
	)
	:loadComponent(
		Toggle.new(435, 107, false)
		:onToggle(function(self, player, state) -- powers cooldown
			players_file[player].settings[SET.cooldowns] = state and 1 or 0
		end)
		:onUpdate(function(self, player)
			local setting = players_file[player].settings[SET.cooldowns] == 1
			if (self.state[player] and not setting) or (not self.state[player] and setting) then
				self:toggle(player)
			end
		end)
	)
	:loadComponent(
		Toggle.new(435, 133, false)
		:onToggle(function(self, player, state) -- interface buttons
			players_file[player].settings[SET.buttons] = state and 1 or 0

			if state then
				GameInterface:show(player)
			else
				GameInterface:remove(player)
			end
		end)
		:onUpdate(function(self, player)
			local setting = players_file[player].settings[SET.buttons] == 1
			if (self.state[player] and not setting) or (not self.state[player] and setting) then
				self:toggle(player)
			end
		end)
	)
	:loadComponent(
		Toggle.new(435, 159, false)
		:onToggle(function(self, player, state) -- welcome message
			players_file[player].settings[SET.welcome] = state and 1 or 0
		end)
		:onUpdate(function(self, player)
			local setting = players_file[player].settings[SET.welcome] == 1
			if (self.state[player] and not setting) or (not self.state[player] and setting) then
				self:toggle(player)
			end
		end)
	)
	:loadComponent(
		Toggle.new(435, 185, false)
		:onToggle(function(self, player, state) -- congrats messages
			players_file[player].settings[SET.announcements] = state and 1 or 0
		end)
		:onUpdate(function(self, player)
			local setting = players_file[player].settings[SET.announcements] == 1
			if (self.state[player] and not setting) or (not self.state[player] and setting) then
				self:toggle(player)
			end
		end)
	)
	:loadComponent(
		Toggle.new(435, 211, false)
		:onToggle(function(self, player, state) -- no help indicator
			players_file[player].settings[SET.nohelp] = state and 1 or 0

			if not state then
				if no_help[player] then
					tfm.exec.removeImage(no_help[player])
					no_help[player] = nil
				end
			else
				no_help[player] = tfm.exec.addImage("1722eeef19f.png", "$" .. player, -10, -35)
				translatedChatMessage("nohelp", player)
			end
		end)
		:onUpdate(function(self, player)
			local setting = players_file[player].settings[SET.nohelp] == 1
			if (self.state[player] and not setting) or (not self.state[player] and setting) then
				self:toggle(player)
			end
		end)
	)
	:loadComponent(
		Toggle.new(435, 237, false)
		:onToggle(function(self, player, state) -- the menu hotkeys off
			for _, hotkey in next, hotkeys do
				if hotkey.interface then
					setKey(player, hotkey.slot, state and 0 or 1)
				end
			end
		end)
		:onUpdate(function(self, player)
			local file, setting = players_file[player], true
			for _, hotkey in next, hotkeys do
				if hotkey.interface and file:keySlot(hotkey.slot) ~= 0 then
					setting = false
				end
			end
			if (self.state[player] and not setting) or (not self.state[player] and setting) then
				self:toggle(player)
			end
		end)
	)

onEvent("ParsedTextAreaCallback", function(id, player, action, args)
	if not OptionsInterface.open[player] then return end

	if action == "keyboardmort" then
		if not checkCooldown(player, "changeKeys", 1000) then return end

		if Keyboard.open[player] then
			Keyboard:remove(player)
			return
		end

		local qwerty = players_file[player] and players_file[player].settings[SET.qwerty] == 1

		Keyboard:show(player, qwerty, nil, keyboard.bindings[ keyOf(player, hotkeys.kill.slot) or 0 ])
	elseif Keyboard.open[player] and action == "keyboard" then
		if not checkCooldown(player, "changeKeys", 1000) then return end

		local binding = keyboard.bindings[args]
		if not binding then return end
		if not players_file[player] then return end

		setKey(player, hotkeys.kill.slot, binding)

		Keyboard:remove(player)

		-- Update key
		OptionsInterface:remove(player)
		OptionsInterface:show(player)
	end
end)