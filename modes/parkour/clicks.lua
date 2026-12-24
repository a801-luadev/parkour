-- Textarea links: each callback name has one handler, run by the
-- TextAreaCallback listener below.
-- A link's callback is "name" or "name:arg" (event:shop_page:3).
-- Each handler is its own event (TextAreaCallback:<name>), so the pause
-- reports show which clicks took the runtime, at the line onClick was called.
do
	local clicks = {}
	-- player -> when their next click is taken (one every 500 ms)
	local nextClick = newSessionTable()
	-- player -> when their next heavy action and window open are taken
	local nextHeavy = newSessionTable()
	local nextOpen = newSessionTable()

	-- A heavy action draws most of a window (a page, a tab, opening one):
	-- one a second per player (an open one every 1.5 s), and none while the
	-- room is ahead of its pace, 20 ms of the breaker's 30 spread over its
	-- 4.1 s cycle (usedRuntime > 20 * (now % 4100) / 4100).
	-- Both cooldowns are checked before either is set.
	function heavyAction(player, open)
		local now = os.time()
		if nextHeavy[player] and now < nextHeavy[player] then return false end
		if open and nextOpen[player] and now < nextOpen[player] then return false end
		if usedRuntime * 205 > now % 4100 then return false end
		nextHeavy[player] = now + 1000
		if open then
			nextOpen[player] = now + 1500
		end
		return true
	end

	-- fn(player, arg, id). opts:
	--   window: dropped unless the window is open for the player
	--   number: arg is a whole number, dropped otherwise
	--   heavy: draws most of the window, dropped unless heavyAction allows it
	function onClick(name, fn, opts)
		local event = "TextAreaCallback:" .. name
		onEvent(event, fn, 3)
		clicks[name] = {
			event = _G["event" .. event],
			window = opts and opts.window,
			number = opts and opts.number,
			heavy = opts and opts.heavy,
		}
	end

	-- every link click: checked here, then its handler
	onEvent("TextAreaCallback", function(id, player, callback)
		local now = os.time()
		if nextClick[player] and now < nextClick[player] then return end
		nextClick[player] = now + 500

		if not players_file[player] then return end

		-- a link in a text breakLinks broke
		if string.find(callback, "\226\128\139", 1, true) then
			callback = string.gsub(callback, "\226\128\139", "")
		end
		local position = string.find(callback, ":", 1, true)
		local click = clicks[position and string.sub(callback, 1, position - 1) or callback]
		if not click then return end
		if click.window and not click.window.open[player] then return end

		local arg = position and string.sub(callback, position + 1)
		if click.number then
			arg = tonumber(arg)
			if not arg or arg % 1 ~= 0 then return end
		end
		if click.heavy and not heavyAction(player) then return end
		click.event(player, arg, id)
	end)
end
