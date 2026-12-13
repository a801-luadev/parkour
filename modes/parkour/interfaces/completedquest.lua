-- Shown for 5s on completing a quest (quests.lua): the coins it gave and the message.
-- Passive, so Esc leaves it and powers fire while it's open.
do
	local X, Y = 420, 325 -- bottom right, 20 from the right, 10 from the bottom
	local BACKGROUND = "img@1a277e93cbd" -- 360x65
	local COIN = "18b29f6977c.png" -- 30x30
	local ids = {prize = allocateId("textarea"), text = allocateId("textarea")}

	CompletedQuestsInterface = Window.new(function(self, player, isWeekly, prize)
		if not prize then
			return self:remove(player)
		end

		-- the icon box is 12-53 x 12-52: the coin at 0.8 (24px) on top, the prize under it
		local layer = self.layer
		layers.setImage(layer, player, "bg", BACKGROUND, ":1", X, Y, 1)
		layers.setImage(layer, player, "coin", COIN, ":2", X + 21, Y + 13, 0.8)
		layers.setText(layer, player, ids.prize, "<p align='center'><font size='11'><b>" .. prize, X + 12, Y + 35, 42, 18)
		-- two lines of 12 (~30px), centered on the box
		layers.setText(
			layer, player, ids.text,
			TR.get(isWeekly and "quest_completed_weekly" or "quest_completed_daily", player),
			X + 64, Y + 16, 284, 36
		)
	end)
	CompletedQuestsInterface.passive = true
end
