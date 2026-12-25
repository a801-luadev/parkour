-- the events on now, by name: each events/ file adds its own with newEvent
activeEvents = {}

-- An event with every_rounds and every_minutes runs on a schedule, once both that many maps with stats and minutes have passed.
-- Each is a random count between its two numbers, drawn again after every run.
-- Its NewGame asks due, except in the event's own room, which runs its own way.
do
	local Event = {}
	Event.__index = Event

	-- every event's commands, run as !e <name>: next is !e's own
	local commands = {next = true}

	-- evt: the event's table, with name, ev (its coins' end date, see ecSync), the schedule, commands and its own fields
	-- commands: name -> fn(evt, player, args), args[1] the command's name
	function newEvent(evt)
		setmetatable(evt, Event)
		if evt.every_rounds then
			evt:schedule()
		end
		assert(not commands[evt.name], "event name '" .. evt.name .. "' is a command")
		for name, fn in next, evt.commands or {} do
			assert(not commands[name] and not activeEvents[name], "event command '" .. name .. "' is taken")
			commands[name] = function(player, args) fn(evt, player, args) end
		end
		activeEvents[evt.name] = evt
		return evt
	end

	function Event:schedule()
		self.rounds = math.random(self.every_rounds[1], self.every_rounds[2])
		self.timestamp = os.time() + math.random(self.every_minutes[1], self.every_minutes[2]) * 60 * 1000
	end

	-- whether the new map runs the event, and if so the next run is drawn
	-- counted: the map counts toward every_rounds
	function Event:due(counted)
		-- forced (!e next): this map, stats or not
		if self.forced then
			self.forced = nil
		elseif not counted then
			return false
		else
			self.rounds = self.rounds - 1
			if self.rounds > 0 or self.timestamp > os.time() then return false end
		end
		self:schedule()
		return true
	end

	-- !e: the events on
	-- !e <event>: its state and next run
	-- !e next [event]: the next map runs them (all with a schedule, or one)
	-- !e <command> ...: an event's command
	-- !e <player>: their event coins
	newCmd({ name = {"event", "e"},
		rank = "admin",
		fn = function(player, args)
			local arg = args[1]
			if not arg then
				local names = {}
				for name in next, activeEvents do
					names[#names + 1] = name
				end
				return sendChatFmt("<j>Active events: <v>%s", player, table.concat(names, " "))
			end

			if arg == "next" then
				local names = {}
				for name, evt in next, activeEvents do
					if evt.every_rounds and (not args[2] or args[2] == name) then
						evt.forced = true
						names[#names + 1] = name
					end
				end
				return sendChatFmt("<j>On the next map: <n>%s", player, table.concat(names, " "))
			end

			local evt = activeEvents[arg]
			if evt then
				local next_run = "-"
				if evt.timestamp then
					next_run = string.format("%s rounds, %s min", evt.rounds, math.ceil((evt.timestamp - os.time()) / 60000))
				end
				return sendChatFmt("<j>%s: <n>%s<j>, next run: <n>%s", player, arg, tostring(evt.state), next_run)
			end

			if commands[arg] then
				return commands[arg](player, args)
			end

			local file = players_file[arg]
			if not file then
				return sendChatFmt("<r>No event, event command or player %s", player, arg)
			end

			sendChatFmt("<j><v>%s</v>'s event coins:", player, arg)

			local coins
			for name, currency in next, shop_currencies do
				coins = file:ecGet(currency.id)
				if currency.id > 0 and coins > 0 then
					sendChatFmt("<v>%s <n>%s", player, name, coins)
				end
			end
		end
	})
end

newCmd({ name = "snow",
	fn = function()
		tfm.exec.snow(0, 10)
	end })
