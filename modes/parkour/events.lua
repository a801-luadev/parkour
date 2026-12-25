-- the events on now, by name: each events/ file adds its own with newEvent
activeEvents = {}

-- An event with every_rounds and every_minutes runs on a schedule, once both that many maps with stats and minutes have passed.
-- Each is a random count between its two numbers, drawn again after every run.
-- Its NewGame asks due, except in the event's own room, which runs its own way.
do
	local Event = {}
	Event.__index = Event

	-- evt: the event's table, with name, ev (its coins' end date, see ecSync), the schedule and its own fields
	function newEvent(evt)
		setmetatable(evt, Event)
		if evt.every_rounds then
			evt:schedule()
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
end

newCmd({ name = {"event", "e"},
	rank = "admin",
	fn = function(player, args)
    if args._len == 0 then
      local names = {}
      for name in next, activeEvents do
        names[#names + 1] = name
      end
      sendChatFmt('Active events: <j>%s', player, table.concat(names, ' '))
      return
    end

    local name = args[1]
    local evt = activeEvents[name]

    if name == "next" and not evt then
      local names = {}
      for _name, _evt in next, activeEvents do
        if _evt.every_rounds then
          _evt.forced = true
          names[#names + 1] = _name
        end
      end
      return sendChatFmt('<j>On the next map: <n>%s', player, table.concat(names, ' '))
    end

    if args._len == 1 then
      if evt then
        local rel = '-'
        if evt.timestamp then
          rel = math.ceil((evt.timestamp - os.time()) / 1000) / 60
          rel = ' (in ' .. rel .. ' minutes)'
        end
        sendChatFmt(
          '<j>state: <n>%s\n<j>rounds: <n>%s\n<j>timestamp: <n>%s%s', player,
          tostring(evt.state), tostring(evt.rounds), tostring(evt.timestamp), rel
        )
        return
      end

      local file = players_file[name]
      if not file or not file.ec then
        return sendChatFmt('<r>Player not found', player)
      end
      return sendChatFmt('%s event coins: <n>%s', player, name,  table.concat(file.ec, ' '))
    end

    if not evt then
      return sendChatFmt('<r>Invalid event name', player)
    end

    if args[2] == "next" and evt.every_rounds then
      evt.forced = true
      return sendChatFmt('<j>%s runs on the next map', player, name)
    end

    if not evt.debug then
      return sendChatFmt('<r>Event has no debug function', player)
    end

    evt.debug(player, args[0], args._len, args)
  end
})

newCmd({ name = "snow",
	fn = function()
		tfm.exec.snow(0, 10)
	end })
