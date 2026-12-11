-- A window drawn on a layer (layers.lua), with what ui.lua calls on an
-- interface: open, showDefault, update and remove.
-- draw(self, player, ...) draws all of it every time, and the layer sends
-- only what changed.
Window = {}
Window.__index = Window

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
	layers.clear(self.layer, player)
	if self.close then
		self:close(player)
	end
end
