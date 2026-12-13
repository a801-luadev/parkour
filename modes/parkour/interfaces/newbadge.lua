-- A window like the others: it closes the open ones, Esc or a click anywhere
-- on it closes it
NewBadgeInterface = Window.new()
do
	local X, Y = 280, 80 -- centered on the 800x400 screen
	local BACKGROUND = "img@1a2720d20e7" -- 240x240
	local ids = {text = allocateId("textarea"), close = allocateId("textarea")}
	local layer = NewBadgeInterface.layer

	-- each badge's description, under the big badge, [group][index]
	local texts = {}
	for group, list in next, badges do
		texts[group] = {}
		for index = 1, #list do
			texts[group][index] = badgeText(group, index, function(text)
				return "<p align='center'><vp>" .. text
			end)
		end
	end

	-- spaces in a big font, over the whole window: the link is the click area
	local line = string.rep(" ", 16) .. "\n"
	local close_text = "<a href='event:close_badge'><font size='40'>" .. string.rep(line, 5) .. "</font></a>"

	function NewBadgeInterface:draw(player, group, badge)
		layers.setImage(layer, player, 1, BACKGROUND, ":1", X, Y, 1)
		layers.setImage(layer, player, 2, badges[group][badge][2], ":2", X + 120, Y + 85, 1, true)
		layers.setText(
			layer, player, ids.text,
			TR.get(texts[group][badge], player),
			X + 15, Y + 155, 210, 70
		)
		-- added last, so it's over the text too
		layers.setText(layer, player, ids.close, close_text, X, Y, 240, 240)
	end

	-- a badge while it's open replaces the one shown
	function NewBadgeInterface:show(player, group, badge)
		if self.open[player] then
			self:draw(player, group, badge)
		else
			-- another window's text areas would show through it
			closeAllInterfaces(player)
			Window.show(self, player, group, badge)
		end
	end

	onEvent("RawTextAreaCallback", function(id, player, cb)
		if cb == "close_badge" then
			NewBadgeInterface:remove(player)
		end
	end)
end
