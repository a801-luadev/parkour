do
	local callbacks = {}
	local lastId = -1

	Button = {}
	Button.__index = Button

	function Button.new()
		lastId = lastId + 1
		return setmetatable({
			callback = "component_button_" .. lastId
		}, Button)
	end

	function Button:setText(text)
		if type(text) == "function" then
			self.text_fnc = text
		else
			self.text_str = text .. "\n"
		end
		return self
	end

	function Button:setTranslation(translation)
		self.translation = translation
		-- the label with the button's link, and without it while it's disabled
		local callback = self.callback
		self.texts = {
			[true] = TR.derive(translation, function(text)
				return "<a href='event:" .. callback .. "'><p align='center'>" .. text .. "\n"
			end),
			[false] = TR.derive(translation, function(text)
				return "<p align='center'>" .. text .. "\n"
			end),
		}
		return self
	end

	function Button:canUpdate(enabled)
		self.update = enabled
		return self
	end

	function Button:onClick(callback)
		self.clickCallback = callback
		return self
	end

	function Button:onUpdate(callback)
		self.updateCallback = callback
		return self
	end

	function Button:setPosition(x, y)
		self.x = x
		self.y = y
		return self
	end

	function Button:setSize(width, height)
		self.width = width
		self.height = height
		return self
	end

	function Button:setImage(image, width, height)
		self.image = image

		if not width or not height then
			return self
		end

		local xr = math.ceil(width / 91.25)
		local yr = math.ceil(height / 71.25)

		self.imageOnly = true
		self.text_str = "<font face='Verdana' size='60'>" .. string.rep(string.rep("\t", xr) .. "\n", yr)
		self.width = width + 10
		self.height = height + 10

		image.target = image.target or "~10"

		return self
	end

	function Button:asTemplate(interface)
		local enabled_prefix = "<a href='event:" .. self.callback .. "'><p align='center'>" 
		local disabled_prefix = "<p align='center'>"
		local imageOnly = self.imageOnly
		local textarea = {
			image = self.image,

			x = self.x, y = self.y,
			width = self.width, height = self.height,

			canUpdate = self.update,
			text = "",
			color = {0x314e57, 0x314e57, 1},
			onUpdate = self.updateCallback,

			enabled = {},
			disable = function(self, player)
				-- already drawn this way (show always redraws, open is set after it)
				if self.enabled[player] == false and interface.open[player] then return end
				self.enabled[player] = false
				if imageOnly then return end
				ui.addTextArea(
					self.id,
					self.text_str,
					player,

					self.x, self.y,
					self.width, self.height,

					0x2a424b, 0x2a424b, self.alpha,
					interface.fixed
				)
			end,
			enable = function(self, player)
				if self.enabled[player] == true and interface.open[player] then return end
				self.enabled[player] = true
				if imageOnly then return end
				ui.addTextArea(
					self.id,
					self.text_str,
					player,

					self.x, self.y,
					self.width, self.height,

					self.background, self.border, self.alpha,
					interface.fixed
				)
			end
		}
		local text = {
			image = self.image,

			x = self.x, y = self.y,
			width = self.width, height = self.height + 2,

			canUpdate = self.update,
			text = function(txt, player, arg1, arg2, arg3, arg4)
				if textarea.enabled[player] == nil then
					textarea.enabled[player] = true
				end

				if self.translation then
					return TR.get(self.texts[textarea.enabled[player]], player)
				end
				local prefix = textarea.enabled[player] and enabled_prefix or disabled_prefix
				if self.text_fnc then
					return prefix .. self.text_fnc(textarea, player, arg1, arg2, arg3, arg4) .. "\n"
				else
					return prefix .. self.text_str
				end
			end,
			alpha = 0,

			disable = function(self, player)
				return textarea:disable(player)
			end,
			enable = function(self, player)
				return textarea:enable(player)
			end
		}
		callbacks[self.callback] = {
			fnc = self.clickCallback,
			class = textarea
		}

		if self.image then
			self.image.button = textarea
			self.image.x = self.image.x or (self.x + 5)
			self.image.y = self.image.y or (self.y + 5)
			interface:addImage(self.image)
		end

		if self.imageOnly then
			textarea.color = nil
			textarea.alpha = 0
			interface:addTextArea(textarea):addTextArea(text)
			return
		end

		interface:addTextArea({
			x = self.x - 1, y = self.y - 1,
			width = self.width, height = self.height,

			canUpdate = self.update,
			color = {0x7a8d93, 0x7a8d93, 1}
		}):addTextArea({
			x = self.x + 1, y = self.y + 1,
			width = self.width, height = self.height,

			canUpdate = self.update,
			color = {0x0e1619, 0x0e1619, 1}
		}):addTextArea(textarea):addTextArea(text)
	end

	onEvent("RawTextAreaCallback", function(id, player, cb)
		local callback = callbacks[cb]
		if callback and callback.class.enabled[player] and callback.class.parent.open[player] then
			callback.fnc(callback.class, player)
		end
	end)
end