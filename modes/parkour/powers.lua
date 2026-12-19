-- the colour each chat line starts with
TR.style{
	golem_around = "<CH>",
	kill_minutes = "<R>",
	power_off_map = "<R>",
	power_chair = "<R>",
}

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
-- 8 linked by a soulmate, 16 pushed by a booster, 32 joined mid-map,
-- 64 a water power was out, 128 a power that can reach players was spawned,
-- 256 rode a golem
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
-- player -> the win (its victory time) they were told about the chair for
local chair_told = {}
-- players with space bound: those who haven't won, while a golem is around
local space_bound = {}

-- when the last power that set 128 was spawned: a player joining while it may
-- still be out gets it too
local spawnedAt = 0

local function addRunFlag(player, bit)
	local flags = runFlags[player] or 0
	if flags % (bit + bit) < bit then
		runFlags[player] = flags + bit
	end
end

-- the bit for everyone still running the map
local function addRunnersFlag(bit)
	for target in next, in_room do
		if not victory[target] then
			addRunFlag(target, bit)
		end
	end
end

-- whether the run had help or could have: any bit but 1 first, 4 powers
-- disabled and 32 joined mid-map
function runHelped(player)
	local flags = runFlags[player] or 0
	return flags % 4 >= 2 or flags % 32 >= 8 or flags >= 64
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
		addRunFlag(player, 256)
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

-- removes a power's ground, and its image and object if it has them
local function despawnGround(id, img, obj)
	tfm.exec.removePhysicObject(id)
	if img then tfm.exec.removeImage(img) end
	if obj then tfm.exec.removeObject(obj) end
end

-- turns a power's ground into water (its image goes), and returns whether
-- it did
local function groundToWater(id, img, x, y, width, height)
	-- the map changed since
	if not secondary_power_effects[id] then return false end
	addRunnersFlag(64)
	tfm.exec.removeImage(img)
	tfm.exec.addPhysicObject(id, x, y, {
		type = 9,
		width = width,
		height = height,
		miceCollision = false,
		groundCollision = false,
		foreground = true
	})
	return true
end

-- in small x: positive -> towards the sides, negative -> towards the center
-- noRunFlag: using it doesn't flag others' runs (128), as it can't reach them
-- or their use of it is flagged (link, booster, golem ride)
powers = {
	[1] = {
		name = "fly", maps = 5,
		id = 1, slot = 1,
		isVisual = true,

		icon = "173db50edf6.png", -- the keybinds window's icons
		lockedIcon = "173db51091f.png",
		iconScale = 0.95,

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

		icon = "173db21af6a.png",
		lockedIcon = "173db21d270.png",

		cooldown_img = "17127e682ff.png",

		cooldown = 1000,
		default = "Shift",

		fnc = function(player, key, down, x, y)
			tfm.exec.movePlayer(player, 0, 0, true, facing[player] and 60 or -60, 0, true)
		end
	},
	[3] = {
		name = "snowball", maps = 15,
		id = 3, slot = 3,

		icon = "173db1165c1.png",
		lockedIcon = "173db118b89.png",

		cooldown_img = "17127e6674c.png",

		cooldown = 12500,
		default = "E",

		cond = function(player, key, down, x, y)
			return not isAieMap
		end,
		condMessage = "power_off_map",

		fnc = function(player, key, down, x, y)
			local right = facing[player]
			return spawnSkinObj(5000, player, TAB.snowball, x + (right and 20 or -20), y, right and 0 or 180, right and 10 or -10, 0, false, {
				contactListener = true,
			})
		end
	},
	[4] = {
		name = "balloon", maps = 20,
		id = 4, slot = 4,

		icon = "173db033fb8.png",
		lockedIcon = "173db039519.png",
		iconScale = 0.8,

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

		-- the look is the balloon tab's skin: map count skins took the old
		-- upgrades' places (shop.lua's 2018, 2019)
		fnc = function(player, key, down, x, y)
			local antiGrav = map_gravity <= 0
			return spawnSkinObj(4000, player, TAB.balloon, x, y + 10 * (antiGrav and -1 or 1), antiGrav and 180 or 0, 0, 0, false, antiGrav and (map_gravity == 0 and powers.balloon.physics_nograv or powers.balloon.physics_antigrav) or powers.balloon.physics_default)
		end,
	},
	[5] = {
		name = "teleport", maps = 35,
		id = 5, slot = 5,
		isVisual = true,

		icon = "173db226b7a.png",
		lockedIcon = "173db22ee81.png",

		cooldown_img = "17127e73965.png",

		cooldown = 10000,
		click = {},

		fnc = tfm.exec.movePlayer
	},
	[6] = {
		name = "smallbox", maps = 50,
		id = 6, slot = 6,

		icon = "1752b1b1cc6.png",
		lockedIcon = "img@1a26d4130db",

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

		icon = "173db14a1d6.png",
		lockedIcon = "173db15baf3.png",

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

		icon = "173db33e169.png",
		lockedIcon = "173db3407b0.png",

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

		icon = "173db2812bc.png",
		lockedIcon = "173db2853a0.png",

		cooldown_img = "17127fc6b27.png",

		cooldown = 25000,
		default = "Ctrl",
		extra = {slot = 17, variant = "flat", label = "chocoFlat", icon = "img@1a27b2a845c"},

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

		icon = "173db0ecb64.png",
		lockedIcon = "173db0d3c0b.png",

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

		icon = "173db3307ed.png",
		lockedIcon = "173db3335b7.png",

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

		icon = "173deea75bd.png",
		lockedIcon = "173deea9a02.png",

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
		noRunFlag = true,
		id = 13, slot = 13,
		noChairCooldown = true,

		icon = "18a1f4da09f.png",
		lockedIcon = "18a1f563110.png",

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

		icon = "173deeb1e05.png",
		lockedIcon = "173deeb3dac.png",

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

			addNewTimer(5000, despawnGround, id, img)
			return id
		end,
	},
	[15] = {
		name = "toilet", ranking = 56,
		id = 15, slot = 28,

		icon = "173db3f2c95.png",
		lockedIcon = "img@1a26d62bca6",

		cooldown_img = "171cd9e02d3.png",

		cooldown = 30000,
		default = ";",

		fnc = function(player, key, down, x, y)
			local id = allocateId("ground", 1000, 10000)
			local img = tfm.exec.addImage("171cd3eddf1.png", "_101", x - 20, y - 20)
			tfm.exec.addPhysicObject(id, x, y + 13, {
				type = 14,
				friction = 0.3,
				width = 30,
				contactListener = true,
			})
			secondary_power_effects[id] = true
			addNewTimer(5000, powers.toilet.water, img, id, x, y)
			return id
		end,

		water = function(img, id, x, y)
			if not groundToWater(id, img, x, y - 20, 30, 60) then return end
			addNewTimer(5000, despawnGround, id, nil, addShamanObject(63, x, y))
		end
	},
	[16] = {
		name = "bathtub", ranking = 42,
		id = 16, slot = 29,

		icon = "173deeb8924.png",
		lockedIcon = "img@1a26d62b51a",

		cooldown_img = "1741cfd8396.png",

		cooldown = 30000,
		-- AZERTY's 222 is left of 1, so its key next to Enter instead
		default = {"'", "\\"},

		fnc = function(player, key, down, x, y)
			local id = allocateId("ground", 1000, 10000)
			local img = tfm.exec.addImage("17426f98ce6.png", "!1", x - 48, y - 65)
			tfm.exec.addPhysicObject(id, x, y + 13, {
				type = 14,
				friction = 0.3,
				width = 80,
				contactListener = true,
			})
			secondary_power_effects[id] = true
			addNewTimer(5000, powers.bathtub.water, img, id, x, y)
			return id
		end,

		water = function(img, id, x, y)
			if not groundToWater(id, img, x, y - 40, 90, 80) then return end
			addNewTimer(5000, despawnGround, id)
		end
	},
	[17] = {
		name = "ladder", ranking = 28,
		id = 17, slot = 15,

		icon = "img@19461bc077d",
		lockedIcon = "img@19530ca5bbe",
		iconScale = 0.6,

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
			addRunnersFlag(64)
			local img = tfm.exec.addImage("img@19461bc077d", "+" .. id, 0, 0, nil, 1, 1, 0, 1, 0.5, 0.5)
			addNewTimer(5000, despawnGround, id, img)
		end
	},
	[18] = {
		name = "chair", ranking = 14,
		id = 18, slot = 16,

		icon = "1745a769e88.png",
		lockedIcon = "1745a76c506.png",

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

			addNewTimer(14000, despawnGround, id, img)
			return id
		end
	},
	[19] = {
		name = "badge_emote", maps = 0,
		id = 19, slot = 18,
		isVisual = true,

		icon = "150ab0c288e.png",
		lockedIcon = "150ab0c288e.png",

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
				tfm.exec.addImage(badge[1], '$'..player, 0, -40, nil, 1, 1, 0, 1, 0.5, 0.5, false)
			)
		end
	},

	-- shop powers: `shop` is their id in shop_items[TAB.powers] and in
	-- pdata's powers, and their slot is 28 + shop.
	-- They have no default key.
	[20] = {
		name = "snowmouse", shop = 2,
		noRunFlag = true,
		id = 20, slot = 30,

		cooldown_img = "1507c1da0e8.png",
		cooldown_scale = 0.36,
		cooldown = 15000,

		fnc = function(player, key, down, x, y)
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
			addNewTimer(powers.snowmouse.cooldown, powers.snowmouse.despawn, id, img, img2, g1, g2, g3)
		end,

		despawn = function(id, img, img2, g1, g2, g3)
			ui.removeTextArea(id)
			tfm.exec.removeImage(img)
			tfm.exec.removeImage(img2)
			tfm.exec.removePhysicObject(g1)
			tfm.exec.removePhysicObject(g2)
			tfm.exec.removePhysicObject(g3)
		end
	},
	[21] = {
		name = "ghost", shop = 3,
		noRunFlag = true,
		id = 21, slot = 31,

		cooldown_img = "149c068e42f.png",
		cooldown_scale = 0.5,
		cooldown = 2 * 60 * 1000,
		noChairCooldown = true,

		cond = function(player, key, down, x, y)
			return not ghost[player] and not golem[player]
		end,

		fnc = function(player, key, down, x, y)
			local scale = facing[player] and 1 or -1
			ghost[player] = tfm.exec.addImage("16ddff86413.png", "%" .. player, 0, 0, nil, scale, 1, 0, 1, scale * 0.5, 0.5)
			tfm.exec.setPlayerGravityScale(player, 0, 0)
			updatePlayerCollision(player)
			bindKeyboard(player, 1, true, true)
			bindKeyboard(player, 3, true, true)
		end
	},
	[22] = {
		name = "campfire", shop = 4,
		noRunFlag = true,
		id = 22, slot = 32,

		cooldown_img = "173dee98c61.png",
		cooldown_scale = 0.4,
		cooldown = 30000,

		fnc = function(player, key, down, x, y)
			local id = allocateId("textarea", 1000, 10000)
			local antiGrav = map_gravity <= 0
			local img = tfm.exec.addImage("17426539be5.png", "_101", x, y, nil, 1, antiGrav and -1 or 1, 0, 1, 0.5, antiGrav and -0.5 or 0.5)
			ui.addTextArea(id, "<a href='event:emote:11'>\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n", nil, x - 32, y - 26, 64, 56, 0, 0, 0)
			addNewTimer(powers.campfire.cooldown, powers.campfire.despawn, img, id)
		end,

		despawn = function(img, id)
			tfm.exec.removeImage(img)
			ui.removeTextArea(id)
		end
	},
	[23] = {
		name = "booster", shop = 5,
		noRunFlag = true,
		id = 23, slot = 33,

		booster_image = "img@1943409e46e",
		cooldown_img = "img@1943409e46e",
		cooldown_scale = 0.5,
		cooldown = 10 * 1000,
		despawn_time = 30 * 1000,

		fnc = function(player, key, down, x, y, vx, vy)
			local right = facing[player]
			local id = allocateId("bonus", 1000, 10000)
			local angle = vx and vy and (vx ~= 0 or vy ~= 0) and math.atan2(vy, vx) or (right and 0 or math.pi)
			x = x + (right and 20 or -20)
			local img = {}
			local boost = {angle,x,y,img}
			booster[id] = boost
			power_users.booster[id] = {}
			for target in next, in_room do
				img[target] = tfm.exec.addImage(powers.booster.booster_image, "!99", x, y, target, 1, 1, angle, 1, 0.5, 0.5)
				tfm.exec.addBonus(0, boost[2], boost[3], id, 0, false, target)
			end
			addNewTimer(powers.booster.despawn_time, powers.booster.despawn, id)
			return id
		end,

		despawn = function(id)
			local boost = booster[id]
			if not boost then return end
			-- players who joined after it was placed have no image
			for _, img in next, boost[4] do
				tfm.exec.removeImage(img)
			end
			tfm.exec.removeBonus(id)
			booster[id] = nil
		end
	},
	[24] = {
		name = "arrow", shop = 6,
		noRunFlag = true,
		id = 24, slot = 34,

		cooldown_img = "16d67f42439.png",
		cooldown_scale = 0.7,
		cooldown = 5000,

		fnc = function(player, key, down, x, y)
			despawnableObject(5000, 0, x, y + 5)
		end
	},
	[25] = {
		name = "golem", shop = 7,
		noRunFlag = true,
		id = 25, slot = 35,

		cooldown_img = "img@199beb124bf",
		cooldown_scale = 0.5,
		cooldown = 2 * 60 * 1000,
		despawn_time = 30 * 1000,

		cond = function(player, key, down, x, y)
			local skinID = players_file[player]:skinPick(TAB.rip)
			local skin = skinID and (shop_skins[skinID] or file_skins[skinID] or room_skins[skinID])
			return skin and not ghost[player] and not golem[player]
		end,

		fnc = function(player, key, down, x, y)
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
			addNewTimer(powers.golem.despawn_time - 1000, powers.golem.fadeOutImage, imgID)
			addNewTimer(powers.golem.despawn_time, powers.golem.despawn, player, since)

			if golem_message_ts < os.time() then
				golem_message_ts = os.time() + 5 * 60 * 1000
				TR.chat("golem_around", nil)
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
	},
	[26] = {
		name = "golem_balloon", shop = 8,
		noRunFlag = true,
		id = 26, slot = 36,

		cooldown_img = "img@199beb0acb7",
		cooldown_scale = 0.5,
		cooldown = 2 * 60 * 1000,
		despawn_time = 30 * 1000,

		cond = function(player, key, down, x, y)
			local skinID = players_file[player]:skinPick(TAB.rip)
			local skin = skinID and (shop_skins[skinID] or file_skins[skinID] or room_skins[skinID])
			return skin and not ghost[player] and not golem[player]
		end,

		fnc = function(player, key, down, x, y)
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
			addNewTimer(powers.golem_balloon.despawn_time - 1000, powers.golem_balloon.fadeOutImage, imgID)
			addNewTimer(powers.golem_balloon.despawn_time, powers.golem_balloon.despawn, player, since)
			tfm.exec.setPlayerGravityScale(player, 0.5, 0.5)

			if golem_message_ts < os.time() then
				golem_message_ts = os.time() + 5 * 60 * 1000
				TR.chat("golem_around", nil)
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
	},
}

-- triggers: each player's power keys while bound (bindNecessary)
-- held: players whose click power has a key, so a click needs it held
keys = {
	triggers = {},
	held = {},
}

function powerUnlocked(player, power)
	-- a shop power while it's bought
	if power.shop then return players_file[player]:powerOwns(power.shop) end
	-- the others from their rank or map count, all in these rooms
	if review_mode or is_anniversary then return true end
	if power.ranking then
		return (leaderboard[player] or max_leaderboard_rows + 1) <= power.ranking
	end
	return players_file[player].c >= power.maps
end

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

-- triggers: key code -> {power, variant} for the powers the player has,
-- on their slots' keys (keys.lua)
function bindNecessary(player)
	local file = players_file[player]
	if not file or keys.triggers[player] then return end

	local triggers = {}
	local slot, power, code
	for id = 1, #keySlots do
		slot = keySlots[id]
		power = slot.power
		if power and not powerUnlocked(player, power) then
			power = nil
		end
		-- bound with powers disabled too: the first press says so
		if power then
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
		TR.chat("kill_minutes", player, math.ceil((data.killed - os.time()) / 1000 / 60))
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

-- powers enabled again: binds the keys unbound on a press again
function powersEnabled()
	-- unbind takes them out of triggers: not inside its next loop
	local bound, count = {}, 0
	for player in next, keys.triggers do
		count = count + 1
		bound[count] = player
	end
	for index = 1, count do
		unbind(bound[index])
		bindNecessary(bound[index])
	end
end

do
-- a pressed key whose power can't fire this map, once the player is told why.
-- The trigger goes first, so a press already on its way finds none.
local function unbindPressed(player, key)
	keys.triggers[player][key] = nil
	bindKeyboard(player, key, true, false)
end

-- window: one is open, so only visual powers fire
local function usePower(player, power, key, down, x, y, window, vx, vy, variant)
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
	if (disable_powers or window) and not power.isVisual then
		-- powers disabled, not only a window open (clicks are only teleport)
		if disable_powers and key ~= -1 then
			TR.chat("powers_disabled", player)
			unbindPressed(player, key)
		end
		return
	end
	if not power.isVisual and not power.noChairCooldown and victory[player] > os.time()
		and chair_pos and ((x - chair_pos[1]) ^ 2 + (y - chair_pos[2]) ^ 2) <= 10000 then
		-- the key stays bound, as it works again soon: told once a win
		if chair_told[player] ~= victory[player] then
			chair_told[player] = victory[player]
			TR.chat("power_chair", player)
		end
		return
	end
	if power.cond and not power.cond(player, key, down, x, y) then
		-- a cond with a message is the map's (snowball on AIE maps)
		if power.condMessage then
			TR.chat(power.condMessage, player, TR.get(power.name, player))
			unbindPressed(player, key)
		end
		return
	end

	if power.cooldown and not checkCooldown(
		player, power.name, power.cooldown * cooldownMultiplier,
		power.cooldown_img, power.cooldown_scale,
		tfm_mode ~= "village" and players_file[player].settings[SET.cooldowns] == 1
	) then return end

	local id

	if key == -1 then -- mouse click
		id = power.fnc(player, x, y)
	else
		id = power.fnc(player, key, down, x, y, vx, vy, variant)
	end

	if not power.isVisual and not power.noRunFlag then
		spawnedAt = os.time()
		addRunnersFlag(128)
	end

	-- a shop power's use is spent, except in review rooms
	if power.shop and not review_mode then
		local file = players_file[player]
		if file:powerAdd(power.shop, -1) then
			savePlayerData(player)
			-- the last one took it: bound again without it
			if not file:powerOwns(power.shop) then
				unbind(player)
				bindNecessary(player)
			end
		end
	end

	addTracklist(power, player, x, y, id)

	if stats_enabled then
		Quests.trigger_power(player, power.id)
	end
end

-- a used_powers entry (the tracker's): marks its object for the player and
-- lists who touched it
function showPowerTouches(player, entry)
	if not perms[player] or not perms[player].use_tracker then return end
	local power, x, y, id, pcid = entry[2], entry[3], entry[4], entry[5], entry[6]
	addNewTimer(
		1000,
		tfm.exec.removeImage,
		tfm.exec.addImage("img@19aea039025", "!9999", x, y, player, 1, 1, 0, 1, 0.5, 0.5),
		true
	)
	local cols = power_users[power]
	if cols then
		cols = cols[id]
	else
		cols = power_collisions[id]
	end
	if power_collisions._id == pcid and cols then
		PowerTracker:showTouched(player, cols)
		local list, len = {}, 0
		for name, nohelp in next, cols do
			len = 1 + len
			list[len] = nohelp == true and name or ('<R>' .. name .. '</R>')
		end
		if len > 0 then
			sendChatFmt("Players that touched %s #%s:", player, power, id)
			printList(list, 10, len, player)
		else
			sendChatFmt("No players has touched %s #%s", player, power, id)
		end
	end
end

-- snowman power
onClick("freeze", function(player)
	if not victory[player] then return end
	tfm.exec.freezePlayer(player, true, true)
end)

onClick("emote", function(player, emote)
	tfm.exec.playEmote(player, emote)
end, {number = true})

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
	-- only visual powers while a window is open, none on Esc (it closes the windows)
	local window = Window.anyOpen(player)
	if trigger and not (window and key == 27) then
		usePower(player, trigger[1], key, down, x, y, window, vx, vy, trigger[2])
	end
end)

onEvent("Mouse", function(player, x, y)
	if not victory[player] or not players_file[player] then return end
	if mapIsAboutToChange or Window.anyOpen(player) then return end

	local power = powers.teleport
	if powerUnlocked(player, power) then
		usePower(player, power, -1, true, x, y)
	end
end)
end

onEvent("GameStart", function()
	-- loops go over 1, #powers, so the ids have no gaps.
	-- A power's id is only its place in the list.
	-- Its slot (keys.lua) is saved data, so that never changes.
	for id in next, powers do
		if type(id) == "number" and id > 1 and not powers[id - 1] then
			error("power " .. id .. ": no power " .. (id - 1))
		end
	end
	local power, item
	for id = 1, #powers do
		power = powers[id]
		powers[power.name] = power
		-- a shop power is drawn with its shop image
		if power.shop then
			item = table.findBy(shop_items[TAB.powers], "id", power.shop)
			item.power = power
			power.icon, power.lockedIcon = item.img, item.img
			power.iconScale = item.shop_scale
		end
	end
end)

onEvent("PlayerLeft", function(player)
	keys.triggers[player] = nil
	keys.held[player] = nil
	chair_told[player] = nil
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
	spawnedAt = 0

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
		-- the longest a spawned power stays out is the chair's 14 s
		if os.time() - spawnedAt < 15000 then
			addRunFlag(player, 128)
		end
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
		TR.chat("powers_disabled")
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
		powersEnabled()
		TR.chat("powers_enabled")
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
	-- no run timer without levels (villages): never just spawned
	local spawnTime = times.generated[player] and (os.time() - times.generated[player]) or (levels and 0 or 5000)
	if no_help[player] or spawnTime < 5000 then
		addNewTimer(spawnTime < 5000 and 5000 or 1000, tfm.exec.addBonus, 0, boost[2], boost[3], bonus, 0, false, player)
		return
	end
	if boost[4][player] then
		tfm.exec.removeImage(boost[4][player], true)
	end
	-- a faded one stays where it was, removed with the others on despawn
	boost[4][player] = tfm.exec.addImage(powers.booster.booster_image, "!99", boost[2], boost[3], player, 1, 1, boost[1], 0.3, 0.5, 0.5)
	local vx, vy = math.cos(boost[1]), math.sin(boost[1])
	tfm.exec.movePlayer(player, 0, 0, true, vx * 120, vy * 120, true)
	addRunFlag(player, 16)
	local users = power_users.booster[bonus]
	if users then
		users[player] = true
	end
end)

end
