-- the colour each NPC message starts with
TR.style{
	npc_sell_power = "<v>",
	npc_sell_badge = "<v>",
	npc_sell_skin = "<v>",
	npc_sell_skin_sale = "<v>",
	halloween_npc_8 = "<O>",
	halloween_npc_9 = "<O>",
	halloween_npc_10 = "<O>",
	halloween_npc_11 = "<O>",
	halloween_npc_12 = "<O>",
	halloween_npc_13 = "<O>",
	halloween_npc_14 = "<O>",
	halloween_npc_15 = "<O>",
	halloween_npc_16 = "<O>",
}

do
local closeButton = Button.new()
NPCInterface = Interface.new(200, 35, 400, 350, true)
	:loadTemplate(WindowBackground)
	:setShowCheck(function(self, player)
		return true
	end)

	:addTextArea({ -- Title
		x = 10, y = 5,
		width = 380, height = 30,
		canUpdate = true,
		text = function(self, player, data)
			return "<p align='center'><font size='20'><B><D>" .. data.name
		end,
		alpha = 0
	})

	:addTextArea({ -- Message Background
		x = 10, y = 45,
		width = 380, height = 40,
		alpha = 1,
		color = {0x314e57, 0x314e57},
		canUpdate = true,
		text = function(self, player, data, message)
			return '<p align="center">' ..  TR.get(message and message or data.message, player)
		end
	})

	:addTextArea({ -- Left Background
		x = 10, y = 105,
		width = 180, height = 200,
		alpha = 1,
		color = {0x314e57, 0x314e57}
	})
	:addImage({ -- Left Image
		image = function(self, player, data)
			return data.left_image
		end,
		target = "~10",
		x = 100, y = 195,
		anchorX = 0.5, anchorY = 0.5,
	})
	:addTextArea({ -- Left Amount
		x = 10, y = 105,
		width = 180, height = 20,
		alpha = 0,
		canUpdate = true,
		text = function(self, player, data)
			return "<p align='right'><font color='#ffffff' size='14' face='Verdana'><b>" .. (data.left_amount or "")
		end
	})
	:loadComponent(
		Button.new()
		:setText(function(self, player)
			local data = self.parent.args[player][1]
			local confirming = self.parent.args[player][3]
			if not data.left_button then return '' end
			if confirming == true then return TR.get('yes', player) end
			return TR.get(data.left_button, player)
		end)
		:onClick(function(self, player)
			if eventTradeNPC then
				local data = self.parent.args[player][1]
				local confirming = self.parent.args[player][3]
				if confirming ~= true then
					self.parent:update(player, data, nil, true)
					return
				end
				eventTradeNPC(player, data, true)
			end
		end)
		:canUpdate(true):onUpdate(function(self, player)
			local data = self.parent.args[player][1]
			if data.left_disabled then
				self:disable(player)
			else
				self:enable(player)
			end
		end)
		:setPosition(25, 285):setSize(150, 15)
	)

	:addTextArea({ -- Right Background
		x = 210, y = 105,
		width = 180, height = 200,
		alpha = 1,
		color = {0x314e57, 0x314e57}
	})
	:addImage({ -- Right Image
		canUpdate = true,
		image = function(self, player, data)
			return data.right_image
		end,
		target = "~10",
		x = 300, y = 195,
		anchorX = 0.5, anchorY = 0.5,
	})
	:addTextArea({ -- Right Amount
		x = 210, y = 105,
		width = 180, height = 20,
		alpha = 0,
		canUpdate = true,
		text = function(self, player, data)
			return "<p align='right'><font color='#ffffff' size='14' face='Verdana'><b>" .. (data.right_amount or "")
		end
	})
	:loadComponent(
		Button.new()
		:setText(function(self, player)
			local data = self.parent.args[player][1]
			if not data.right_button then return '' end
			local confirming = self.parent.args[player][3]
			if confirming == false then return TR.get('yes', player) end
			return TR.get(data.right_button, player)
		end)
		:onClick(function(self, player)
			if eventTradeNPC then
				local data = self.parent.args[player][1]
				local confirming = self.parent.args[player][3]
				if confirming ~= false then
					confirming = false
					self.parent:update(player, data, nil, false)
					return
				end
				eventTradeNPC(player, data, false)
			end
		end)
		:canUpdate(true):onUpdate(function(self, player)
			local data = self.parent.args[player][1]
			if data.right_disabled then
				self:disable(player)
			else
				self:enable(player)
			end
		end)
		:setPosition(225, 285):setSize(150, 15)
	)

	-- Close Button
	:loadComponent(
		Button.new():setTranslation("close")
		:onClick(function(self, player)
			self.parent:remove(player)
		end)
		:setPosition(100, 325):setSize(200, 15)
	)

	-- Left Button
	:loadComponent(
		Button.new():setText("&lt;&lt;")
		:onClick(function(self, player)
			local data = self.parent.args[player][1]
			if data.prev then
				-- pick: the player's own page (a badge group's next step)
				if data.prev.pick then
					self.parent:update(player, data.prev.pick(player))
				else
					self.parent:update(player, data.prev)
				end
			end
		end)
		:canUpdate(true):onUpdate(function(self, player)
			local data = self.parent.args[player][1]
			if data.prev then
				self:enable(player)
			else
				self:disable(player)
			end
		end)
		:setPosition(10, 325):setSize(75, 15)
	)

	-- Right Button
	:loadComponent(
		Button.new():setText(">>")
		:onClick(function(self, player)
			local data = self.parent.args[player][1]
			if data.next then
				if data.next.pick then
					self.parent:update(player, data.next.pick(player))
				else
					self.parent:update(player, data.next)
				end
			end
		end)
		:canUpdate(true):onUpdate(function(self, player)
			local data = self.parent.args[player][1]
			if data.next then
				self:enable(player)
			else
				self:disable(player)
			end
		end)
		:setPosition(315, 325):setSize(75, 15)
	)
end