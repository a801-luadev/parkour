local keyboard

no_powers = {}
local used_powers = {_count = 0}
local power_collisions = {_id=0}
-- powers that help without a contact, by name: their tracker id -> players
-- (a global: the main chunk is at its 200 locals)
power_users = {link = {}, booster = {}}
local first_player = nil

local keys
local powers
local checkKill
-- player -> the completion packet's flag bits this map: 2 touched a power,
-- 8 linked by a soulmate, 16 pushed by a booster, 32 joined mid-map
local runFlags = {}

do
local facing = {}
local cooldowns = {}
local secondary_power_effects = {}
local obj_whitelist = {_count = 0, _index = 1}
local keybindings = {}
local cooldownSlots = {}
local booster = {}
local golem_message_ts = 0
-- players with space bound: those who haven't won, while a golem is around
local space_bound = {}

local function addRunFlag(player, bit)
	local flags = runFlags[player] or 0
	if flags % (bit + bit) < bit then
		runFlags[player] = flags + bit
	end
end

-- Keep track of the times the key has been binded and wrap system.bindKeyboard
function bindKeyboard(player, key, down, active)
	if not keybindings[player] then
		if not active then return end

		keybindings[player] = {
			[key] = {
				[down] = 0,
				[not down] = 0
			}
		}
	end

	local keyInfo = keybindings[player][key]
	if not keyInfo then
		if not active then return end

		keyInfo = {
			[down] = 0,
			[not down] = 0
		}
		keybindings[player][key] = keyInfo
	end

	-- the game is told only when the first one binds or the last one unbinds
	local count = keyInfo[down]
	if active then
		keyInfo[down] = count + 1
		if count == 0 then
			system.bindKeyboard(player, key, down, true)
		end
	elseif count > 0 then
		keyInfo[down] = count - 1
		if count == 1 then
			system.bindKeyboard(player, key, down, false)
		end
	end
end

-- Space turns standing on golems on and off (golem_riders), with an image
-- under the player while it's on
-- (death removes the image: it's added again on respawn)
local function addRideImage(player)
	golem_riders[player] = tfm.exec.addImage("17948da0435.png", "$" .. player, 0, 20, nil, 25, 2, 0, 1, 0.5, 0.5)
end

local function golemRide(player, on)
	if on then
		addRideImage(player)
	else
		tfm.exec.removeImage(golem_riders[player])
		golem_riders[player] = nil
	end
	updatePlayerCollision(player)
end

local function bindGolemSpace(player, active)
	if not space_bound[player] == not active then return end
	space_bound[player] = active or nil
	bindKeyboard(player, 32, true, active)
	if not active and golem_riders[player] then
		golemRide(player, false)
	end
end

-- returns the golem's start time, which its despawn checks
local function golemStarted(player)
	local first = not next(golem)
	local since = os.time()
	golem[player] = since
	updatePlayerCollision(player)
	if first then
		for target in next, in_room do
			if not victory[target] and target:sub(1, 1) ~= "*" then
				bindGolemSpace(target, true)
			end
		end
	end
	return since
end

-- the golem despawned, died or left: the last one unbinds space and resets
-- the riders
local function golemEnded(player)
	golem[player] = nil
	if next(golem) then return end

	local bound, riders = space_bound, golem_riders
	space_bound, golem_riders = {}, {}
	for target in next, bound do
		bindKeyboard(target, 32, true, false)
	end
	for target, img in next, riders do
		tfm.exec.removeImage(img)
		updatePlayerCollision(target)
	end
end

local function addShamanObject(id, x, y, ...)
	obj_whitelist._count = obj_whitelist._count + 1
	obj_whitelist[obj_whitelist._count] = {id, x, y}
	local obj = tfm.exec.addShamanObject(id, x, y, ...)
	-- If failed to spawn, remove from whitelist
	if not obj then
		obj_whitelist[obj_whitelist._count] = nil
		obj_whitelist._count = obj_whitelist._count - 1
	end
	return obj
end

local function clearCooldownSlot(player, index, id)
	local slots = cooldownSlots[player]
	-- The slot may have been reset (player left) and reused since
	if not slots or slots[index] ~= id then return end
	tfm.exec.removeImage(id, true)
	slots[index] = nil
end

function checkCooldown(player, name, long, img, scale, show)
	if cooldowns[player] then
		if cooldowns[player][name] and os.time() < cooldowns[player][name] then
			return false
		end
		cooldowns[player][name] = os.time() + long
	else
		cooldowns[player] = {
			[name] = os.time() + long
		}
	end

	if show then
		if not cooldownSlots[player] then
			cooldownSlots[player] = {}
		end

		local slotIndex = #cooldownSlots[player] + 1
		local id = tfm.exec.addImage(img, ":1", slotIndex * 30, 384, player, scale, scale, 0, 1, 0.5, 0.5)
		cooldownSlots[player][slotIndex] = id
		addNewTimer(long, clearCooldownSlot, player, slotIndex, id)
	end

	return true
end

local function despawnableObject(when, id, ...)
	if not id then return end
	local obj = addShamanObject(id, ...)
	if obj then
		addNewTimer(when, tfm.exec.removeObject, obj)
	end
	return obj
end

function spawnSkinObj2(when, so, skin, tab, ...)
	skin = skin and (shop_skins[skin] or file_skins[skin] or room_skins[skin])
	so = so or skin and skin.so or default_skins_by_cat[tab]
	if not so then return end

	local obj = despawnableObject(when, so, ...)
	if not obj then return end
	if not skin or not skin.img then return obj end
	tfm.exec.addImage(
		skin.img,
		"#"..obj,
		0, 0, nil,
		skin.scale or 1, skin.scale or 1, 0, 1,
		skin.x or 0.5, skin.y or 0.52
	)
	return obj
end

local function spawnSkinObj(when, player, tab, ...)
	local skin = players_file[player] and players_file[player]:skinPick(tab)
	return spawnSkinObj2(when, nil, skin, tab, ...)
end

local shop_powers = {}
shop_powers[1] = {
	name = "snowball",
	cooldown_img = "17127e6674c.png",
	cooldown = 12500,

	cond = function(player, key, down, x, y)
		return not isAieMap
	end,

	fnc = function(self, player, key, down, x, y)
		local right = facing[player]
		return spawnSkinObj(5000, player, TAB.snowball, x + (right and 20 or -20), y, right and 0 or 180, right and 10 or -10, 0, false, {
			contactListener = true,
		})
	end
}
shop_powers[2] = {
	name = "snowmouse",
	cooldown_img = "1507c1da0e8.png",
	cooldown_scale = 0.36,
	cooldown = 15000,

	fnc = function(self, player, key, down, x, y)
		local id = allocateId("textarea", 1000, 10000)
		local antiGrav = map_gravity <= 0
		local img = tfm.exec.addImage("1507c1da0e8.png", "_101", x, y - 10, nil, 0.8, 0.8 * (antiGrav and -1 or 1), 0, 1, 0.5, antiGrav and -0.5 or 0.5)
		local img2 = tfm.exec.addImage("img@194284eba8d", "!101", x, y - 10, nil, 0.5, 0.5, math.random(400) / 100, 1, 0.5, 0.5)

		local g1 = allocateId("ground", 1000, 10000)
		local g2 = allocateId("ground", 1000, 10000)
		local g3 = allocateId("ground", 1000, 10000)
		local j1 = allocateId("joint", 1000, 10000)
		local j2 = allocateId("joint", 1000, 10000)
		local j3 = allocateId("joint", 1000, 10000)

		tfm.exec.addPhysicObject(g1, x, y, {
			type = 14,
			miceCollision = false,
			groundCollision = false,
		})
		tfm.exec.addPhysicObject(g2, x, y - 20, {
			type = 14,
			miceCollision = false,
			groundCollision = false,
			dynamic = true,
			mass = 1,
			foreground = true,
		})
		tfm.exec.addPhysicObject(g3, x, y - 40, {
			type = 14,
			miceCollision = false,
			groundCollision = false,
			dynamic = true,
			mass = 1,
		})

		tfm.exec.addImage("img@194284eba8d", "+" .. g2, 0, 0, nil, 0.5, 0.5, math.random(400) / 100, 1, 0.5, 0.5)

		tfm.exec.addJoint(j1, g2, g1, {type = 1, axis = "0,1"})
		tfm.exec.addJoint(j2, g3, g1, {
			type = 3, forceMotor = 50, speedMotor = 1,
			point1 = x .. "," .. (y - 30),
		})
		tfm.exec.addJoint(j3, g3, g2, {type = 0})

		ui.addTextArea(id, "<a href='event:freeze'>\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n", nil, x - 32, y - 26, 64, 56, 0, 0, 0)
		addNewTimer(self.cooldown, self.despawn, id, img, img2, g1, g2, g3)
	end,

	despawn = function(id, img, img2, g1, g2, g3)
		ui.removeTextArea(id)
		tfm.exec.removeImage(img)
		tfm.exec.removeImage(img2)
		tfm.exec.removePhysicObject(g1)
		tfm.exec.removePhysicObject(g2)
		tfm.exec.removePhysicObject(g3)
	end
}
shop_powers[3] = {
	name = "ghost",
	cooldown_img = "149c068e42f.png",
	cooldown_scale = 0.5,
	cooldown = 2 * 60 * 1000,
	noChairCooldown = true,

	cond = function(player, key, down, x, y)
		return not ghost[player] and not golem[player]
	end,

	fnc = function(self, player, key, down, x, y)
		local scale = facing[player] and 1 or -1
		ghost[player] = tfm.exec.addImage("16ddff86413.png", "%" .. player, 0, 0, nil, scale, 1, 0, 1, scale * 0.5, 0.5)
		tfm.exec.setPlayerGravityScale(player, 0, 0)
		updatePlayerCollision(player)
		bindKeyboard(player, 1, true, true)
		bindKeyboard(player, 3, true, true)
	end
}
shop_powers[4] = {
	name = "campfire",
	cooldown_img = "173dee98c61.png",
	cooldown_scale = 0.4,
	cooldown = 30000,

	fnc = function(self, player, key, down, x, y)
		local id = allocateId("textarea", 1000, 10000)
		local antiGrav = map_gravity <= 0
		local img = tfm.exec.addImage("17426539be5.png", "_101", x, y, nil, 1, antiGrav and -1 or 1, 0, 1, 0.5, antiGrav and -0.5 or 0.5)
		ui.addTextArea(id, "<a href='event:emote:11'>\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n", nil, x - 32, y - 26, 64, 56, 0, 0, 0)
		addNewTimer(self.cooldown, self.despawn, img, id)
	end,

	despawn = function(img, id)
		tfm.exec.removeImage(img)
		ui.removeTextArea(id)
	end
}
shop_powers[5] = {
	name = "booster",
	booster_image = "img@1943409e46e",
	cooldown_img = "img@1943409e46e",
	cooldown_scale = 0.5,
	cooldown = 10 * 1000,
	despawn_time = 30 * 1000,

	fnc = function(self, player, key, down, x, y, vx, vy)
		local right = facing[player]
		local id = allocateId("bonus", 1000, 10000)
		local angle = vx and vy and (vx ~= 0 or vy ~= 0) and math.atan2(vy, vx) or (right and 0 or math.pi)
		x = x + (right and 20 or -20)
		local img = {}
		local boost = {angle,x,y,img}
		booster[id] = boost
		power_users.booster[id] = {}
		for target in next, in_room do
			img[target] = tfm.exec.addImage(self.booster_image, "!99", x, y, target, 1, 1, angle, 1, 0.5, 0.5)
			tfm.exec.addBonus(0, boost[2], boost[3], id, 0, false, target)
		end
		addNewTimer(self.despawn_time, self.despawn, id)
		return id
	end,

	despawn = function(id)
		local boost = booster[id]
		if not boost then return end
		local img = boost[4]
		for target in next, in_room do
			tfm.exec.removeImage(img[target])
		end
		tfm.exec.removeBonus(id)
		booster[id] = nil
	end
}
shop_powers[6] = {
	name = "arrow",
	cooldown_img = "16d67f42439.png",
	cooldown_scale = 0.7,
	cooldown = 5000,

	fnc = function(self, player, key, down, x, y)
		despawnableObject(5000, 0, x, y + 5)
	end
}
shop_powers[7] = {
	name = "golem",
	cooldown_img = "img@199beb124bf",
	cooldown_scale = 0.5,
	cooldown = 2 * 60 * 1000,
	despawn_time = 30 * 1000,

	cond = function(player, key, down, x, y)
		local skinID = players_file[player]:skinPick(TAB.rip)
		local skin = skinID and (shop_skins[skinID] or file_skins[skinID] or room_skins[skinID])
		return skin and not ghost[player] and not golem[player]
	end,

	fnc = function(self, player, key, down, x, y)
		local skinID = players_file[player]:skinPick(TAB.rip)
		local skin = skinID and (shop_skins[skinID] or file_skins[skinID] or room_skins[skinID])
		if not skin then return end
		local imgID = tfm.exec.addImage(
			skin.img or "img@196c5a94386",
			"$" .. player,
			0, 0, nil,
			skin.scale or 1, skin.scale or 1, 0, 1,
			skin.x or 0.5, skin.y or 0.52,
			true
		)
		local since = golemStarted(player)
		addNewTimer(self.despawn_time - 1000, self.fadeOutImage, imgID)
		addNewTimer(self.despawn_time, self.despawn, player, since)

		if golem_message_ts < os.time() then
			golem_message_ts = os.time() + 5 * 60 * 1000
			translatedChatMessage("golem_around", nil)
		end
	end,

	fadeOutImage = function(imgID)
		tfm.exec.removeImage(imgID, true)
	end,

	-- since: a golem that died, or a newer one, isn't this one
	despawn = function(player, since)
		if golem[player] ~= since then return end
		golemEnded(player)
		updatePlayerCollision(player)
	end
}
shop_powers[8] = {
	name = "golem_balloon",
	cooldown_img = "img@199beb0acb7",
	cooldown_scale = 0.5,
	cooldown = 2 * 60 * 1000,
	despawn_time = 30 * 1000,

	cond = function(player, key, down, x, y)
		local skinID = players_file[player]:skinPick(TAB.rip)
		local skin = skinID and (shop_skins[skinID] or file_skins[skinID] or room_skins[skinID])
		return skin and not ghost[player] and not golem[player]
	end,

	fnc = function(self, player, key, down, x, y)
		local skinID = players_file[player]:skinPick(TAB.balloon)
		local skin = skinID and (shop_skins[skinID] or file_skins[skinID] or room_skins[skinID])
		if not skin then return end
		local imgID = tfm.exec.addImage(
			skin.img or skin.shop_img or "1752b1aa57c.png",
			"$" .. player,
			0, 0, nil,
			skin.scale or 1, skin.scale or 1, 0, 1,
			skin.x or 0.5, skin.y or 0.5,
			true
		)
		local since = golemStarted(player)
		addNewTimer(self.despawn_time - 1000, self.fadeOutImage, imgID)
		addNewTimer(self.despawn_time, self.despawn, player, since)
		tfm.exec.setPlayerGravityScale(player, 0.5, 0.5)

		if golem_message_ts < os.time() then
			golem_message_ts = os.time() + 5 * 60 * 1000
			translatedChatMessage("golem_around", nil)
		end
	end,

	fadeOutImage = function(imgID)
		tfm.exec.removeImage(imgID, true)
	end,

	-- since: a newer golem isn't this one
	despawn = function(player, since)
		if golem[player] then
			if golem[player] ~= since then return end
			golemEnded(player)
			updatePlayerCollision(player)
		end
		tfm.exec.setPlayerGravityScale(player, 1, 1)
	end
}

-- in small x: positive -> towards the sides, negative -> towards the center
powers = {
	[1] = {
		name = "fly", maps = 5,
		id = 1, slot = 1,
		isVisual = true,

		small = "173db50edf6.png", big = "173db512e9c.png", -- icons
		lockedSmall = "173db51091f.png", lockedBig = "173db5151fd.png",
		smallX = 0, smallY = -10,
		bigX = 0, bigY = -10,

		cooldown = nil,
		default = "SPACE",

		fnc = function(player, key, down, x, y)
			if ghost[player] then
				tfm.exec.movePlayer(player, 0, 0, true, 0, 0, false)
			else
				tfm.exec.movePlayer(player, 0, 0, true, nil, -50 * (map_gravity == 0 and 0 or (map_gravity > 0 and 1 or -1)), false)
			end
		end
	},
	[2] = {
		name = "speed", maps = 10,
		id = 2, slot = 2,
		isVisual = true,

		small = "173db21af6a.png", big = "173db214773.png",
		lockedSmall = "173db21d270.png", lockedBig = "173db217990.png",
		smallX = 0, smallY = 0,
		bigX = 0, bigY = 0,

		cooldown_img = "17127e682ff.png",

		cooldown = 1000,
		default = "Shift",

		fnc = function(player, key, down, x, y)
			tfm.exec.movePlayer(player, 0, 0, true, facing[player] and 60 or -60, 0, true)
		end
	},
	[3] = {
		name = "shop_power", maps = 15,
		id = 3, slot = 3,

		small = "173db1165c1.png", big = "173db111ba4.png",
		lockedSmall = "173db118b89.png", lockedBig = "173db114395.png",
		smallX = 0, smallY = 0,
		bigX = 0, bigY = 0,

		cooldown_img = "17127e6674c.png",

		proxyFor = function(player)
			local power_id = players_file[player]:powerEquipped()
			local power = shop_powers[power_id]
			return power
		end,
		default = "E",

		fnc = function(player, key, down, x, y, vx, vy)
			local file = players_file[player]
			local id = file:powerEquipped()
			local power = shop_powers[id]
			if not power then return end
			if not review_mode then
				local updated = file:powerAdd(id, -1)
				if updated then
					savePlayerData(player)
				end
			end
			return power:fnc(player, key, down, x, y, vx, vy)
		end
	},
	[4] = {
		name = "balloon", maps = 20,
		id = 4, slot = 4,

		small = "173db033fb8.png", big = "173db02a545.png",
		lockedSmall = "173db039519.png", lockedBig = "173db035f01.png",
		smallX = 0, smallY = -10,
		bigX = 0, bigY = 0,

		cooldown_img = "17127e5b2d5.png",

		cooldown = 10000,
		default = {"Q", "A"},

		physics_default = {
			contactListener = true,
		},

		physics_antigrav = {
			fixedYSpeed = 0.8,
			contactListener = true,
		},

		physics_nograv = {
			fixedYSpeed = 0.1,
			contactListener = true,
		},

		fnc = function(player, key, down, x, y)
			local antiGrav = map_gravity <= 0
			return spawnSkinObj(2000, player, TAB.balloon, x, y + 10 * (antiGrav and -1 or 1), antiGrav and 180 or 0, 0, 0, false, antiGrav and (map_gravity == 0 and powers.balloon.physics_nograv or powers.balloon.physics_antigrav) or powers.balloon.physics_default)
		end,

		upgrades = {
			{
				name = "masterBalloon", maps = 200,
				id = 4,

				small = "173db167a26.png", big = "173db165783.png",
				smallX = 0, smallY = 10,
				bigX = 0, bigY = 10,

				cooldown_img = "17127e5b2d5.png",

				fnc = function(player, key, down, x, y)
					local antiGrav = map_gravity <= 0
					return spawnSkinObj(3000, player, TAB.balloon, x, y + 10 * (antiGrav and -1 or 1), antiGrav and 180 or 0, 0, 0, false, antiGrav and (map_gravity == 0 and powers.balloon.physics_nograv or powers.balloon.physics_antigrav) or powers.balloon.physics_default)
				end
			},
			{
				name = "bubble", maps = 400,
				id = 4,

				small = "173db16a824.png", big = "173db175547.png",
				smallX = 0, smallY = 0,
				bigX = 0, bigY = 0,

				cooldown_img = "17127e5b2d5.png",

				fnc = function(player, key, down, x, y)
					local skinID = players_file[player]:skinPick(TAB.balloon)
					local antiGrav = map_gravity <= 0
					return spawnSkinObj2(4000, skinID == 28 and 59 or nil, skinID, TAB.balloon, x, y + 10 * (antiGrav and -1 or 1), antiGrav and 180 or 0, 0, 0, false, antiGrav and (map_gravity == 0 and powers.balloon.physics_nograv or powers.balloon.physics_antigrav) or powers.balloon.physics_default)
				end
			},
		}
	},
	[5] = {
		name = "teleport", maps = 35,
		id = 5, slot = 5,
		isVisual = true,

		small = "173db226b7a.png", big = "173db21f2b7.png",
		lockedSmall = "173db22ee81.png", lockedBig = "173db223336.png",
		smallX = 10, smallY = 0,
		bigX = 0, bigY = 0,

		cooldown_img = "17127e73965.png",

		cooldown = 10000,
		click = {},

		fnc = tfm.exec.movePlayer
	},
	[6] = {
		name = "smallbox", maps = 50,
		id = 6, slot = 6,

		small = "173db0ecb64.png", big = "173db0cd7fb.png",
		lockedSmall = "173db0d3c0b.png", lockedBig = "173db0d172b.png",
		smallX = 10, smallY = 0,
		bigX = 0, bigY = 0,

		cooldown_img = "17127e77dbe.jpg",

		cooldown = 10000,
		default = {"Z", "W"},

		fnc = function(player, key, down, x, y)
			local antiGrav = map_gravity <= 0
			return spawnSkinObj(3000, player, TAB.smallbox, x, y + 10 * (antiGrav and -1 or 1), antiGrav and 180 or 0, 0, 0, false, {
				contactListener = true,
			})
		end
	},
	[7] = {
		name = "cloud", maps = 100,
		id = 7, slot = 7,

		small = "173db14a1d6.png", big = "173db145497.png",
		lockedSmall = "173db15baf3.png", lockedBig = "173db15868b.png",
		smallX = 0, smallY = 10,
		bigX = 0, bigY = 20,

		cooldown_img = "17127e5f927.png",

		cooldown = 10000,
		default = "X",

		fnc = function(player, key, down, x, y)
			local antiGrav = map_gravity <= 0
			return spawnSkinObj(2000, player, TAB.cloud, x, y + 10 * (antiGrav and -1 or 1), antiGrav and 180 or 0, 0, 0, false, {
				contactListener = true,
			})
		end
	},
	[8] = {
		name = "rip", maps = 700,
		id = 8, slot = 8,

		small = "173db33e169.png", big = "173db33602c.png",
		lockedSmall = "173db3407b0.png", lockedBig = "173db33ac9c.png",
		smallX = 0, smallY = 0,
		bigX = 0, bigY = 0,

		cooldown_img = "17127e69ea4.png",

		cooldown = 10000,
		default = "V",

		fnc = function(player, key, down, x, y)
			local antiGrav = map_gravity <= 0
			return spawnSkinObj(4000, player, TAB.rip, x, y + 10 * (antiGrav and -1 or 1), antiGrav and 180 or 0, 0, 0, false, {
				contactListener = true,
			})
		end
	},
	[9] = {
		name = "choco", maps = 1500,
		id = 9, slot = 9,

		small = "173db2812bc.png", big = "173db27b241.png",
		lockedSmall = "173db2853a0.png", lockedBig = "173db27dba6.png",
		smallX = 0, smallY = 0,
		bigX = 0, bigY = 0,

		cooldown_img = "17127fc6b27.png",

		cooldown = 25000,
		default = "Ctrl",
		extra = {slot = 17, variant = "flat", label = "chocoFlat"},

		-- variant "flat": lying under the player (the extra key)
		fnc = function(player, key, down, x, y, vx, vy, variant)
			if variant == "flat" then
				local antiGrav = map_gravity <= 0
				return spawnSkinObj(4000, player, TAB.choco, x, y + 10 * (antiGrav and -1 or 1), 0, 0, 0, false, {
					contactListener = true,
				})
			end
			return spawnSkinObj(4000, player, TAB.choco, x + 20 * (facing[player] and 1 or -1), y - 30, 90, 0, 0, false, {
				contactListener = true,
			})
		end
	},
	[10] = {
		name = "bigBox", maps = 2500,
		id = 10, slot = 10,

		small = "173db0ecb64.png", big = "173db0cd7fb.png",
		lockedSmall = "173db0d3c0b.png", lockedBig = "173db0d172b.png",
		smallX = 0, smallY = 0,
		bigX = 0, bigY = 0,

		cooldown_img = "17127e77dbe.jpg",

		cooldown = 25000,
		default = "B",

		fnc = function(player, key, down, x, y)
			local antiGrav = map_gravity <= 0
			return spawnSkinObj(4000, player, TAB.bigBox, x, y + 10 * (antiGrav and -1 or 1), antiGrav and 180 or 0, 0, 0, false, {
				contactListener = true,
			})
		end
	},
	[11] = {
		name = "trampoline", maps = 4000,
		id = 11, slot = 11,

		small = "173db3307ed.png", big = "173db3288d3.png",
		lockedSmall = "173db3335b7.png", lockedBig = "173db32e496.png",
		smallX = 0, smallY = 0,
		bigX = 0, bigY = 0,

		cooldown_img = "171cd9f5188.png",

		cooldown = 25000,
		default = "N",

		fnc = function(player, key, down, x, y)
			local antiGrav = map_gravity <= 0
			return spawnSkinObj(4000, player, TAB.trampoline, x, y + 10 * (antiGrav and -1 or 1), antiGrav and 180 or 0, 0, 0, false, {
				contactListener = true,
			})
		end
	},
	[12] = {
		name = "pig", maps = 5000,
		id = 12, slot = 12,

		small = "173deea75bd.png", big = "173deea2cc0.png",
		lockedSmall = "173deea9a02.png", lockedBig = "173deea4edc.png",
		smallX = 0, smallY = 20,
		bigX = 0, bigY = 15,

		cooldown_img = "1741cfb9868.png",

		cooldown = 30000,
		default = "K",

		piggies = {
			"17404198506.png", -- angry
			"174042180f2.png", -- crying
			"174042d5ba0.png", -- love
			"174042eda4f.png", -- blushed
			"174043b0085.png", -- clown
			"1740455e72a.png", -- glasses
			"1740455bd82.png", -- smoking
			"17404561700.png", -- glasses blushed
			"1745e9316ae.png", -- roasted
		},

		circlesPhysics = {
			type = 14,
			friction = 0.3,
			contactListener = true,
		},
		crownImg = "17797e8de0d.png",

		fnc = function(player, key, down, x, y)
			local id1 = allocateId("ground", 1000, 10000)
			local id2 = allocateId("ground", 1000, 10000)
			local sprite = powers.pig.piggies[math.random(#powers.pig.piggies)]
			local yScale = map_gravity <= 0 and -1 or 1
			local img = tfm.exec.addImage(sprite, "_101", x + 5, y + 5, nil, 1, yScale, 0, 1, 0.5, 0.5 * yScale)

			tfm.exec.addPhysicObject(id1, x + 13, y, powers.pig.circlesPhysics)
			tfm.exec.addPhysicObject(id2, x - 5, y + 2, powers.pig.circlesPhysics)
			power_collisions[id1] = {}
			power_collisions[id2] = power_collisions[id1]

			secondary_power_effects[id1] = true
			addNewTimer(5000, powers.pig.explode, id1, id2, img, x, y)
			if yScale == 1 and powers.pig.crownImg then
				addNewTimer(
					5000,
					tfm.exec.removeImage,
					tfm.exec.addImage(powers.pig.crownImg, "_102", x - 30, y - 28)
				)
			end
			return id1
		end,

		explode = function(id1, id2, img, x, y)
			if not secondary_power_effects[id1] then return end

			tfm.exec.removePhysicObject(id1)
			tfm.exec.removePhysicObject(id2)
			tfm.exec.removeImage(img)

			for confetti = 1, 10 do
				tfm.exec.displayParticle(math.random(21, 24), x, y, math.random(-10, 10), math.random(-10, 10))
			end
			tfm.exec.explosion(x, y, 10, 100, true)
		end
	},
	[13] = {
		name = "link", maps = 6000,
		id = 13, slot = 13,
		noChairCooldown = true,

		small = "18a1f4da09f.png", big = "18a1f4d198c.png",
		lockedSmall = "18a1f563110.png", lockedBig = "18a1f4e3528.png",
		smallX = 0, smallY = 10,
		bigX = 0, bigY = 20,

		cooldown_img = "18a1f569408.png",

		cooldown = 60000,
		default = "U",

		cond = function(player, key, down, x, y)
			local soulmate = tfm.get.room.playerList[player].spouseName
			soulmate = soulmate and capitalize(soulmate)

			if not soulmate or not in_room[soulmate] then return false end

			local soulmateInfo = tfm.get.room.playerList[soulmate]
			local distance = math.sqrt(math.pow(x - soulmateInfo.x, 2) + math.pow(y - soulmateInfo.y, 2))

			local soulmate_check = not soulmateInfo.isDead and distance < 200

			return soulmate_check
		end,

		fnc = function(player, key, down, x, y)
			local soulmate = tfm.get.room.playerList[player].spouseName
			tfm.exec.linkMice(player, soulmate, true)
			soulmate = capitalize(soulmate)
			addRunFlag(soulmate, 8)
			local links = power_users.link
			links[#links + 1] = {[soulmate] = true}
			return #links
		end
	},
	[14] = {
		name = "sink", ranking = 70,
		id = 14, slot = 14,

		small = "173deeb1e05.png", big = "173deeac174.png",
		lockedSmall = "173deeb3dac.png", lockedBig = "173deeaf781.png",
		smallX = 0, smallY = 10,
		bigX = 5, bigY = 10,

		cooldown_img = "1741cfd281e.png",

		cooldown = 30000,
		default = "C",

		fnc = function(player, key, down, x, y)
			local id = allocateId("ground", 1000, 10000)
			local img = tfm.exec.addImage("17426b19d76.png", "_101", x - 20, y - 10)
			tfm.exec.addPhysicObject(id, x, y + 13, {
				type = 14,
				friction = 0.3,
				width = 30,
				contactListener = true,
			})

			addNewTimer(5000, powers.sink.despawn, id, img)
			return id
		end,

		despawn = function(id, img)
			tfm.exec.removePhysicObject(id)
			tfm.exec.removeImage(img)
		end,

		upgrades = {
			{
				name = "toilet", ranking = 56,
				id = 14,

				small = "173db3f2c95.png", big = "173db3f0d81.png",
				smallX = 0, smallY = -10,
				bigX = 10, bigY = 0,

				cooldown_img = "171cd9e02d3.png",

				fnc = function(player, key, down, x, y)
					local id = allocateId("ground", 1000, 10000)
					local img = tfm.exec.addImage("171cd3eddf1.png", "_101", x - 20, y - 20)
					tfm.exec.addPhysicObject(id, x, y + 13, {
						type = 14,
						friction = 0.3,
						width = 30
					})
					secondary_power_effects[id] = true
					addNewTimer(5000, powers.toilet.water, img, id, x, y)
				end,

				water = function(img, id, x, y)
					if not secondary_power_effects[id] then return end

					tfm.exec.removeImage(img)

					local obj = addShamanObject(63, x, y)
					tfm.exec.addPhysicObject(id, x, y - 20, {
						type = 9,
						width = 30,
						height = 60,
						miceCollision = false,
						groundCollision = false,
						foreground = true
					})

					addNewTimer(5000, powers.toilet.despawn, id, obj)
				end,

				despawn = function(id, obj)
					tfm.exec.removePhysicObject(id)
					tfm.exec.removeObject(obj)
				end
			},
			{
				name = "bathtub", ranking = 42,
				id = 14,

				small = "173deeb8924.png", big = "173deeb6576.png",
				smallX = 0, smallY = 5,
				bigX = 5, bigY = 10,

				cooldown_img = "1741cfd8396.png",

				fnc = function(player, key, down, x, y)
					local id = allocateId("ground", 1000, 10000)
					local img = tfm.exec.addImage("17426f98ce6.png", "!1", x - 48, y - 65)
					tfm.exec.addPhysicObject(id, x, y + 13, {
						type = 14,
						friction = 0.3,
						width = 80
					})
					secondary_power_effects[id] = true
					addNewTimer(5000, powers.bathtub.water, img, id, x, y)
				end,

				water = function(img, id, x, y)
					if not secondary_power_effects[id] then return end

					tfm.exec.removeImage(img)

					tfm.exec.addPhysicObject(id, x, y - 40, {
						type = 9,
						width = 90,
						height = 80,
						miceCollision = false,
						groundCollision = false,
						foreground = true
					})

					addNewTimer(5000, powers.bathtub.despawn, id)
				end,

				despawn = function(id, obj)
					tfm.exec.removePhysicObject(id)
				end
			},
		}
	},
	[15] = {
		name = "ladder", ranking = 28,
		id = 15, slot = 15,

		small = "img@19461bc077d", big = "img@19461bc077d",
		lockedSmall = "img@19530ca5bbe", lockedBig = "img@19530ca5bbe",
		smallScale = 0.75,
		smallX = 15, smallY = 10,
		bigX = 20, bigY = 0,

		cooldown_img = "img@19461bc077d",
		cooldown_scale = 0.4,

		cooldown = 30000,
		default = "J",

		fnc = function(player, key, down, x, y)
			local id = allocateId("ground", 1000, 10000)
			tfm.exec.addPhysicObject(id, x, y, {
				height = 100,
				width = 30,
				type = 9,
				miceCollision = false,
			})
			local img = tfm.exec.addImage("img@19461bc077d", "+" .. id, 0, 0, nil, 1, 1, 0, 1, 0.5, 0.5)
			addNewTimer(5000, powers.ladder.despawn, img, id)
		end,

		despawn = function(img, id)
			tfm.exec.removeImage(img)
			tfm.exec.removePhysicObject(id)
		end
	},
	[16] = {
		name = "chair", ranking = 14,
		id = 16, slot = 16,

		small = "1745a769e88.png", big = "1745a765105.png",
		lockedSmall = "1745a76c506.png", lockedBig = "1745a7675e6.png",
		smallX = 0, smallY = 10,
		bigX = 10, bigY = 10,

		cooldown_img = "17459a21979.png",

		cooldown = 15000,
		default = "G",

		fnc = function(player, key, down, x, y)
			local id = allocateId("ground", 1000, 10000)
			local yScale = map_gravity <= 0 and -1 or 1
			local img = tfm.exec.addImage("17459a230e9.png", "_101", x - 1, y + 10, nil, 1, yScale, 0, 1, 0.5, 0.5 * yScale)
			tfm.exec.addPhysicObject(id, x - 5, y + 10 + 10 * yScale, {
				type = 14,
				friction = 0.3,
				width = 32,
				contactListener = true,
			})

			addNewTimer(14000, powers.chair.despawn, id, img)
			return id
		end,

		despawn = function(id, img)
			tfm.exec.removePhysicObject(id)
			tfm.exec.removeImage(img)
		end
	},
	[19] = {
		name = "badge_emote", maps = 0,
		id = 19, slot = 18,
		isVisual = true,

		small = "150ab0c288e.png", big = "150ab0c288e.png",
		lockedSmall = "150ab0c288e.png", lockedBig = "150ab0c288e.png",
		smallX = 0, smallY = 0,
		bigX = 0, bigY = 0,

		default = "F2",

		-- the chosen badge (emoteBadge) or a random one, over the head
		fnc = function(player, key, down, x, y)
			if not checkCooldown(player, "badgeSmiley", 5000) then return end
			local pbg = players_file[player] and players_file[player].badges
			if not pbg then return end

			local index = emoteBadge(player)
			if not index then
				local available = {}
				for index=1, #badges do
					if badges[index] and pbg[index] and pbg[index] > 0 then
						available[1 + #available] = index
					end
				end

				if #available == 0 then return end

				index = available[math.random(#available)]
			end
			local badge = badges[index][pbg[index]]

			addNewTimer(
				3000,
				tfm.exec.removeImage,
				tfm.exec.addImage(badge[2], '$'..player, 0, -40, nil, 1, 1, 0, 1, 0.5, 0.5, false)
			)
		end
	},
}

-- the power ids in order, since the list has gaps.
-- A power's slot (keys.lua) is saved data, so it never changes.
powers.ids = {}
for id in next, powers do
	if type(id) == "number" then
		powers.ids[#powers.ids + 1] = id
	end
end
table.sort(powers.ids)

-- triggers: each player's power keys while bound (bindNecessary)
-- held: players whose click power has a key, so a click needs it held
keys = {
	triggers = {},
	held = {},
}

function getPowerUpgrade(completed, pos, power, strict, with_review)
	if with_review then
		if not power.upgrades then return power end
		return power.upgrades[#power.upgrades]
	end

	if strict then
		if power.ranking and power.ranking < pos then return end
		if not power.ranking and completed < power.maps then return end
	end

	if not power.upgrades then return power end

	local upgrade
	for index = #power.upgrades, 1, -1 do
		upgrade = power.upgrades[index]
		if upgrade.ranking then
			if upgrade.ranking >= pos then
				return upgrade
			end
		elseif (completed or 0) >= upgrade.maps then
			return upgrade
		end
	end

	return power
end

-- Binds or unbinds the keys of a player's triggers, the same keys both ways
-- as long as the triggers don't change in between
local function bindTriggers(player, triggers, active)
	bindKeyboard(player, 0, true, active)
	bindKeyboard(player, 2, true, active)

	for key, trigger in next, triggers do
		bindKeyboard(player, key, true, active)
		-- a click power needs the key held
		if trigger[1].click then
			bindKeyboard(player, key, false, active)
		end
	end
end

-- triggers: key code -> {power (its upgrade), variant} for the powers the
-- player has, on their slots' keys (keys.lua)
function bindNecessary(player)
	local file = players_file[player]
	if not file or keys.triggers[player] then return end

	local triggers = {}
	local completed = file.c
	local pos = leaderboard[player] or max_leaderboard_rows + 1

	local slot, power, code
	for id = 1, #keySlots do
		slot = keySlots[id]
		power = slot.power and getPowerUpgrade(completed, pos, slot.power, true, review_mode or is_anniversary)

		if power and (power.isVisual or submode ~= "smol") then
			code = keyOf(player, id)
			if power.click then
				system.bindMouse(player, true)
				-- with a key, a click needs it held
				keys.held[player] = code and true
			end

			if code then
				triggers[code] = {power, slot.variant}
			end
		end
	end

	bindTriggers(player, triggers, true)
	keys.triggers[player] = triggers
end

function unbind(player)
	if not keys.triggers[player] then return end

	bindTriggers(player, keys.triggers[player], false)
	system.bindMouse(player, false)

	keys.triggers[player] = nil
	keys.held[player] = nil
end

function checkKill(player)
	local data = players_file[player]
	if not data then return end

	local had_powers = not no_powers[player]
	no_powers[player] = data.killed > os.time() or nil
	if no_powers[player] then
		translatedChatMessage("kill_minutes", player, math.ceil((data.killed - os.time()) / 1000 / 60))
	end

	if victory[player] then
		if had_powers then
			unbind(player)
		end
		if not no_powers[player] then
			bindNecessary(player)
		end
	end
end

local function addTracklist(power, player, x, y, id)
	if not power.isVisual then
		local item = {player, power.name, x, y, id or 0, power_collisions._id}
		used_powers._count = used_powers._count + 1
		used_powers[ used_powers._count ] = item

		local keep = used_powers.keep
		if keep then
			keep._count = keep._count + 1
			keep[ keep._count ] = item
		end

		if id and not power_users[power.name] and not power_collisions[id] then
			power_collisions[id] = {}
		end
	end
end

do
local function usePower(player, _power, key, down, x, y, chairCd, onlyVisual, vx, vy, variant)
	local power = _power.proxyFor and _power.proxyFor(player) or _power

	if key == -1 then -- mouse click
		if power.click and not power.click[player] and keys.held[player] then
			return
		end
	else
		if power.click then
			power.click[player] = down
			return
		end
	end

	if not down then return end
	if onlyVisual and not power.isVisual then return end
	if chairCd and not power.isVisual and not power.noChairCooldown then return end
	if power.cond and not power.cond(player, key, down, x, y) then return end

	if power.cooldown and not checkCooldown(
		player, power.name, power.cooldown * cooldownMultiplier,
		power.cooldown_img, power.cooldown_scale,
		players_file[player].settings[SET.cooldowns] == 1
	) then return end

	local id

	if key == -1 then -- mouse click
		id = _power.fnc(player, x, y)
	else
		id = _power.fnc(player, key, down, x, y, vx, vy, variant)
	end

	addTracklist(power, player, x, y, id)

	if stats_enabled then
		Quests.trigger_power(player, power.id)
	end
end

onEvent("ContactListener", function(player, id, pos)
	local col = power_collisions[id]
	if col and not col[player] then
		col[player] = no_help[player] or true
		addRunFlag(player, 2)
	end
end)

onEvent("Keyboard", function(player, key, down, x, y, vx, vy)
	if victory[player] then return end
	if key == 32 then
		if down and space_bound[player] then
			golemRide(player, not golem_riders[player])
		end
		return
	end
end)

onEvent("Keyboard", function(player, key, down, x, y, vx, vy)
	if not victory[player] or not players_file[player] or not keys.triggers[player] then return end
	if spec_mode[player] then return end

	if key == 0 or key == 2 then
		local prev = facing[player]
		facing[player] = key == 2
		if ghost[player] and prev ~= facing[player] then
			if ghost[player] ~= -1 then
				tfm.exec.removeImage(ghost[player])
			end
			local scale = facing[player] and 1 or -1
			ghost[player] = tfm.exec.addImage("16ddff86413.png", "%" .. player, 0, 0, nil, scale, 1, 0, 1, scale * 0.5, 0.5)
		end
		return
	end

	if key == 1 or key == 3 then
		if ghost[player] then
			tfm.exec.movePlayer(player, 0, 0, true, nil, (key - 2) * 50, false)
		end
		return
	end

	if mapIsAboutToChange then return end

	local trigger = keys.triggers[player][key]
	if trigger then
		local chairCd = victory[player] > os.time() and
			chair_pos and ((x - chair_pos[1]) ^ 2 + (y - chair_pos[2]) ^ 2) <= 10000
		local onlyVisual = disable_powers or submode == "smol"
		usePower(player, trigger[1], key, down, x, y, chairCd, onlyVisual, vx, vy, trigger[2])
	end
end)

onEvent("Mouse", function(player, x, y)
	if not victory[player] or not players_file[player] then return end
	if mapIsAboutToChange then return end

	local power = powers.teleport
	local chairCd = victory[player] > os.time() and
		chair_pos and ((x - chair_pos[1]) ^ 2 + (y - chair_pos[2]) ^ 2) <= 10000
	local onlyVisual = disable_powers or submode == "smol"
	if players_file[player].c >= power.maps or review_mode then
		usePower(player, power, -1, true, x, y, chairCd, onlyVisual)
	end
end)
end

onEvent("GameStart", function()
	local upgrade, power
	for index = 1, #powers.ids do
		power = powers[ powers.ids[index] ]
		powers[power.name] = power

		if power.upgrades then
			for _index = 1, #power.upgrades do
				upgrade = power.upgrades[_index]
				powers[ upgrade.name ] = upgrade

				upgrade.cooldown_x = power.cooldown_x
				upgrade.cooldown_y = power.cooldown_y
				upgrade.cooldown = power.cooldown
			end
		end
	end
end)

onEvent("PlayerLeft", function(player)
	keys.triggers[player] = nil
	keys.held[player] = nil
	keybindings[player] = nil
	powers.teleport.click[player] = nil
	ghost[player] = nil
	golem_riders[player] = nil
	space_bound[player] = nil
	if golem[player] then
		golemEnded(player)
	end
	cooldownSlots[player] = nil
end)

onEvent("PlayerDataParsed", function(player, data)
	checkKill(player)
end)

onEvent("PlayerDataUpdated", function(player, data)
	checkKill(player)
end)

onEvent("PlayerCompleted", function(player, info, file)
	local id = info.id

	if stats_enabled and room.xmlMapInfo and room.xmlMapInfo.permCode == 42 then
		-- P42 (in review): coins only, no map, title, weekly, hourly or
		-- quest progress
		file.coins = file.coins + (is_anniversary and 2 or 1) * (inreview_map and 4 or current_difficulty)
		savePlayerData(player)
	elseif stats_enabled then
		local earned_coins = (is_anniversary and 2 or 1) * (inreview_map and 4 or current_difficulty)

		file.c = file.c + 1
		file.coins = file.coins + earned_coins

		if file.dc[current_difficulty] then
			file.dc[current_difficulty] = 1 + file.dc[current_difficulty]
		end

		file.tc = math.max(
			checkTitleAndNextFieldValue(player, titles.press_m, 1, file, id),
			checkTitleAndNextFieldValue(player, titles.piglet, 1, file, id)
		)

		file.cc = checkTitleAndNextFieldValue(player, titles.checkpoint, #levels - 1 --[[total checkpoints but spawn]], file, id)

		file.week[1] = file.week[1] + 1

		local hour_count = file:hourAdd(os.time())

		if hour_count >= 30 and hour_count % 5 == 0 then
			if hour_count >= 35 then
				sendPacket("common", packets.rooms.hourly_record,
					room.shortName .. "\000" ..
					id .. "\000" ..
					player .. "\000" ..
					hour_count .. "\000" ..
					(room.uniquePlayers or 1) .. "\000" ..
					room.currentMap .. "\000" ..
					(room.xmlMapInfo and room.xmlMapInfo.permCode or -1) .. "\000" ..
					file.c
				)
			end

			giveBadge(file, player, 4, math.ceil((hour_count - 29) / 5), true)
		end

		if first_player == nil then
			first_player = player
		end

		Quests.trigger_completion(player, file)
		savePlayerData(player)
	end

	bindGolemSpace(player, false)

	if not no_powers[player] then
		bindNecessary(player)
	end
end)

onEvent("NewGame", function()
	local now = os.time()
	first_player = nil
	power_collisions = {_id=1+power_collisions._id}
	power_users = {link = {}, booster = {}}

	runFlags = {}

	local to_remove, count = {}, 0
	for player in next, no_powers do
		if not players_file[player] or players_file[player].killed <= now then
			count = count + 1
			to_remove[count] = player
		end
	end

	for index = 1, count do
		no_powers[to_remove[index]] = nil
	end

	booster = {}
	facing = {}
	cooldowns = {}
	secondary_power_effects = {}
	obj_whitelist = {_count = 0, _index = 1}

	setmetatable(room.objectList, {
		__newindex = function(self, key, value)
			if self[key] == value then return end

			rawset(self, key, value)

			local index = obj_whitelist._index
			local obj = obj_whitelist[index]
			if obj then
				if obj[1] ~= value.type or obj[2] ~= value.x or obj[3] ~= value.y then
					tfm.exec.removeObject(key)
				else
					obj_whitelist._index = index + 1
				end
			else
				tfm.exec.removeObject(key)
			end
		end
	})

	-- a new map resets collision to the default, but ghosts could still fall
	-- through the ground on spawn, so they're reset here too
	local ghosts = ghost
	for player in next, ghost do
		bindKeyboard(player, 1, true, false)
		bindKeyboard(player, 3, true, false)
	end
	for player in next, space_bound do
		bindKeyboard(player, 32, true, false)
	end
	ghost, golem, golem_riders, space_bound = {}, {}, {}, {}

	for player in next, in_room do
		unbind(player)
	end
	for player in next, ghosts do
		updatePlayerCollision(player)
	end
end)

onEvent("NewPlayer", function(player, init)
	if levels and not init then
		addRunFlag(player, 32)
	end

	-- the joining client sees everyone at the default collision
	for player2 in next, ghost do
		updatePlayerCollision(player2)
		tfm.exec.setPlayerGravityScale(player2, 0, 0)
	end
	for player2 in next, golem do
		updatePlayerCollision(player2)
	end
	for player2 in next, golem_riders do
		updatePlayerCollision(player2)
	end

	-- skip souris
	if player:sub(1, 1) == "*" then return end

	if next(golem) then
		bindGolemSpace(player, true)
	end
end)

-- a player who isn't a winner anymore (!redo) while a golem is around
onEvent("PlayerRespawn", function(player)
	if golem_riders[player] then
		addRideImage(player)
	elseif next(golem) and not victory[player] and player:sub(1, 1) ~= "*" then
		bindGolemSpace(player, true)
	end
end)

-- a respawn resets collision to the default
onEvent("PlayerDied", function(player)
	if ghost[player] then
		ghost[player] = nil
		bindKeyboard(player, 1, true, false)
		bindKeyboard(player, 3, true, false)
	end
	if golem[player] then
		golemEnded(player)
	end
end)

newCmd({ name = "disablepowers",
	rank = "mapper",
	fn = function(player, args, cmd)
		if not ranks.admin[player] and not review_mode then
			return tfm.exec.chatMessage("<v>[#] <r>Enable review mode first.", player) 
		end
		if disable_powers then
			return tfm.exec.chatMessage("<v>[#] <r>Powers are already disabled.", player) 
		end
		disable_powers = true
		translatedChatMessage("powers_disabled")
		chatlogCmd(cmd, player, args, ranks.mapper)
	end })

newCmd({ name = "enablepowers",
	rank = "mapper",
	fn = function(player, args, cmd)
		if not ranks.admin[player] and not review_mode then
			return tfm.exec.chatMessage("<r>[#] Enable review mode first.", player) 
		end
		if not disable_powers then
			return tfm.exec.chatMessage("<v>[#] <r>Powers are already enabled.", player) 
		end
		disable_powers = false
		translatedChatMessage("powers_enabled")
		chatlogCmd(cmd, player, args, ranks.mapper)
	end })

newCmd({ name = "cooldown",
	rank = "mapper",
	fn = function(player, args, cmd)
		if not ranks.admin[player] and not review_mode then
			return tfm.exec.chatMessage("<v>[#] <r>Enable review mode first.", player) 
		end
		cooldownMultiplier = tonumber(args[1]) or 1
		tfm.exec.chatMessage("<v>[#] <d>Cooldown multiplier = " .. cooldownMultiplier, player)
		chatlogCmd(cmd, player, args, ranks.mapper)
	end })

newCmd({ name = "unlink",
	fn = function(player, args, cmd)
		if args._len > 0 then
			if not ranks.admin[player] then return end
			tfm.exec.linkMice(args[1], args[2] or args[1], false)
			return
		end
		tfm.exec.linkMice(player, player, false)
	end })

onEvent("PlayerBonusGrabbed", function(player, bonus)
	local boost = booster[bonus]
	if not boost then return end
	tfm.exec.removeBonus(bonus, player)
	local spawnTime = times.generated[player] and (os.time() - times.generated[player]) or 0
	if no_help[player] or spawnTime < 5000 then
		addNewTimer(spawnTime < 5000 and 5000 or 1000, tfm.exec.addBonus, 0, boost[2], boost[3], bonus, 0, false, player)
		return
	end
	if boost[4][player] then
		tfm.exec.removeImage(boost[4][player], true)
	end
	-- a faded one stays where it was, removed with the others on despawn
	boost[4][player] = tfm.exec.addImage(shop_powers[5].booster_image, "!99", boost[2], boost[3], player, 1, 1, boost[1], 0.3, 0.5, 0.5)
	local vx, vy = math.cos(boost[1]), math.sin(boost[1])
	tfm.exec.movePlayer(player, 0, 0, true, vx * 120, vy * 120, true)
	addRunFlag(player, 16)
	local users = power_users.booster[bonus]
	if users then
		users[player] = true
	end
end)

end
