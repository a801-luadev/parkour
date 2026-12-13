-- The map poll (ui.lua's current_poll): "do you like this map?", yes / no / I don't know.
-- Only those who completed the map vote, once each.
-- Staff with start_round_poll see the results, and `!poll see` opens it for them anytime.
do
	local X, Y = 190, 117 -- centered under the 25px top bar
	local BACKGROUND = "img@1a277d34871" -- 420x190
	local buttons = {"yes", "no", "idk"}
	local ids = {title = allocateId("textarea"), labels = allocateId("textarea"), links = allocateId("textarea")}

	-- the title, then a link over the close box (385-408 x 13-36)
	TR.style{
		like_map = function(text)
			return "<textformat tabstops='[370]'><font size='16' color='#F5C451'><b>" .. text
				.. "</b></font><font size='22'>\t<a href='event:poll:close'>   </a>"
		end,
	}

	-- the option boxes are 20-399, 34 tall, from y 56, 40 apart.
	-- The labels and the links are one textarea each, a line a box.
	-- A line at 14 is ~17px plus leading 23, at 22 ~27px plus 13.
	-- 44 spaces at 22 are ~340px.
	local links = {}
	for index = 1, #buttons do
		links[index] = "<a href='event:poll:vote:" .. index .. "'>" .. string.rep(" ", 44) .. "</a>"
	end
	links = "<textformat leading='13'><font size='22'>" .. table.concat(links, "\n")

	PollInterface = Window.new(function(self, player)
		local poll = current_poll
		if not poll then
			return self:remove(player)
		end
		local results = perms[player] and perms[player].start_round_poll and poll.results

		local layer = self.layer
		layers.setImage(layer, player, "bg", BACKGROUND, ":1", X, Y, 1)
		layers.setText(layer, player, ids.title, TR.get("like_map", player), X + 14, Y + 9, 400, 32)

		local labels = {}
		for index = 1, #buttons do
			labels[index] = TR.get(buttons[index], player)
			if results then
				local percentage = results.total > 0 and math.floor(100 * results[index] / results.total + 0.5) or 0
				labels[index] = labels[index] .. "  <font color='#F5C451'>" .. percentage .. "% (" .. results[index] .. ")</font>"
			end
		end
		local sent = layers.setText(
			layer, player, ids.labels,
			"<p align='center'><textformat leading='23'><font size='14' color='#D8C8B8'><b>" .. table.concat(labels, "\n"),
			X + 20, Y + 63, 380, 120
		)

		local vote = victory[player] and not poll.voters[player] and links or nil
		-- the labels sent again would cover the links
		if not layers.setText(layer, player, ids.links, vote, X + 20, Y + 58, 400, 120) and sent and vote then
			layers.raise(layer, player, ids.links, X + 20, Y + 58, 400, 120)
		end
	end)

	onEvent("ParsedTextAreaCallback", function(id, player, action, args)
		if action ~= "poll" or not PollInterface.open[player] then return end

		if args == "close" then
			PollInterface:remove(player)
			return
		end
		local button = tonumber(string.match(args, "^vote:(%d)$"))
		if buttons[button] then
			eventPollVote(player, button)
		end
	end)
end
