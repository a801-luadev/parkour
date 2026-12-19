-- Textarea links: each callback name has one handler, run by the
-- TextAreaCallback listener below.
-- A link's callback is "name" or "name:arg" (event:shop_page:3).
-- Each handler is its own event (TextAreaCallback:<name>), so the pause
-- reports show which clicks took the runtime, at the line onClick was called.
do
	local clicks = {}
	-- player -> when their next click is taken (one every 500 ms)
	local nextClick = newSessionTable()

	-- fn(player, arg, id). opts:
	--   window: dropped unless the window is open for the player
	--   number: arg is a whole number, dropped otherwise
	function onClick(name, fn, opts)
		local event = "TextAreaCallback:" .. name
		onEvent(event, fn, 3)
		clicks[name] = {
			event = _G["event" .. event],
			window = opts and opts.window,
			number = opts and opts.number,
		}
	end

	-- every link click: checked here, then its handler
	onEvent("TextAreaCallback", function(id, player, callback)
		local now = os.time()
		if nextClick[player] and now < nextClick[player] then return end
		nextClick[player] = now + 500

		if not players_file[player] then return end

		local position = string.find(callback, ":", 1, true)
		local click = clicks[position and string.sub(callback, 1, position - 1) or callback]
		if not click then return end
		if click.window and not click.window.open[player] then return end

		local arg = position and string.sub(callback, position + 1)
		if click.number then
			arg = tonumber(arg)
			if not arg or arg % 1 ~= 0 then return end
		end
		click.event(player, arg, id)
	end)
end
