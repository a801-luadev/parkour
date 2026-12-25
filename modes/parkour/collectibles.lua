-- Items on the map each player grabs once: an image over a bonus, both per player.
-- A taken item stays faded where it was.
-- A new map removes the images and bonuses, so a set is spawned or cleared on every NewGame.
Collectibles = {}
Collectibles.__index = Collectibles

do
	-- bonus id -> {set, index}
	local by_bonus = {}

	-- opts.target: the images' layer, opts.faded: a taken item's alpha
	-- opts.grab(player, item, index): true when the player takes it
	function Collectibles.new(opts)
		return setmetatable({
			target = opts.target,
			faded = opts.faded,
			grab = opts.grab,
			items = {},
			-- a bonus id per index, kept for the next spawns
			ids = {},
			-- player -> index -> true, kept when they leave so a rejoin can't take an item again
			taken = {},
			-- player -> index -> image, drawn this map
			images = newSessionTable(),
		}, Collectibles)
	end

	-- items: {x = ..., y = ..., image = ..., and the event's own fields}
	-- Nothing is drawn until render.
	function Collectibles:spawn(items)
		self.items = items
		self.taken = {}
		self.images = clearSessionTable(self.images)
		local id
		for index = #self.ids + 1, #items do
			id = allocateId("bonus")
			self.ids[index] = id
			by_bonus[id] = {self, index}
		end
	end

	function Collectibles:clear()
		self.items = {}
		self.taken = {}
		self.images = clearSessionTable(self.images)
	end

	function Collectibles:isTaken(player, index)
		local taken = self.taken[player]
		return taken and taken[index] or false
	end

	-- draws the items for a player, once a map
	function Collectibles:render(player)
		if self.images[player] or not self.items[1] then return end
		local images, taken = {}, self.taken[player]
		self.images[player] = images
		local item
		for index = 1, #self.items do
			item = self.items[index]
			if taken and taken[index] then
				images[index] = tfm.exec.addImage(item.image, self.target, item.x, item.y, player, 1, 1, 0, self.faded, 0.5, 0.5, true)
			else
				images[index] = tfm.exec.addImage(item.image, self.target, item.x, item.y, player, 1, 1, 0, 1, 0.5, 0.5, true)
				tfm.exec.addBonus(0, item.x, item.y, self.ids[index], 0, false, player)
			end
		end
	end

	onEvent("PlayerBonusGrabbed", function(player, bonus)
		local entry = by_bonus[bonus]
		if not entry then return end
		local set, index = entry[1], entry[2]
		local item = set.items[index]
		if not item or set:isTaken(player, index) then return end
		if not set.grab(player, item, index) then return end

		local taken = set.taken[player]
		if not taken then
			taken = {}
			set.taken[player] = taken
		end
		taken[index] = true

		-- the client doesn't always remove a taken bonus
		tfm.exec.removeBonus(bonus, player)
		local images = set.images[player]
		if images then
			if images[index] then
				tfm.exec.removeImage(images[index], true)
			end
			images[index] = tfm.exec.addImage(item.image, set.target, item.x, item.y, player, 1, 1, 0, set.faded, 0.5, 0.5, true)
		end
	end)
end
