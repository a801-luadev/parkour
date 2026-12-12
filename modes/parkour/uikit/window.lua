-- A window drawn on a layer (layers.lua), with what ui.lua calls on an
-- interface: open, showDefault, update and remove.
-- draw(self, player, ...) draws all of it every time, and the layer sends
-- only what changed.
-- Esc closes a player's windows: it's bound while one is open.
-- A passive window (passive = true) stays out of that: Esc leaves it, and
-- powers fire while it's open.
Window = {}
Window.__index = Window

local ESC = 27
-- each player's open windows (window -> true)
local opened = newSessionTable()

-- close(self, player): after it's removed
function Window.new(draw, close)
	return setmetatable({
		open = newSessionTable(),
		layer = layers.new(),
		draw = draw,
		close = close,
	}, Window)
end

function Window:show(player, ...)
	if self.open[player] then return end
	self.open[player] = true
	if not self.passive then
		local list = opened[player]
		if not list then
			list = {}
			opened[player] = list
			bindKeyboard(player, ESC, true, true)
		end
		list[self] = true
	end
	self:draw(player, ...)
end
Window.showDefault = Window.show

function Window:update(player, ...)
	if self.open[player] then
		self:draw(player, ...)
	end
end

function Window:remove(player)
	if not self.open[player] then return end
	self.open[player] = nil
	if not self.passive then
		local list = opened[player]
		list[self] = nil
		if not next(list) then
			opened[player] = nil
			bindKeyboard(player, ESC, true, false)
		end
	end
	layers.clear(self.layer, player)
	if self.close then
		self:close(player)
	end
end

-- whether Esc closes windows now: the power and hotkey handlers skip it then
function Window.anyOpen(player)
	return opened[player] ~= nil
end

-- registered at GameStart so it runs after every other Keyboard listener,
-- which still see the windows open
onEvent("GameStart", function()
	onEvent("Keyboard", function(player, key, down)
		if key ~= ESC or not down or not opened[player] then return end
		-- removing one takes it out of the list, so collect them first
		local list = {}
		for window in next, opened[player] do
			list[#list + 1] = window
		end
		for index = 1, #list do
			list[index]:remove(player)
		end
	end)
end)
