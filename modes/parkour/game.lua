-- the colour each chat line starts with
TR.style{
	review_enabled = "<v>[#] <d>",
	review_disabled = "<v>[#] <d>",
	reached_level = "<d>",
	bad_outfit = "<r>",
	permbanned = "<r>",
	tempbanned = "<r>",
	quest_life_over = "<r>",
	smol_best = "<j>",
}

local min_save = 4
local grace_period = 5000

local check_position = 6
local player_count = DEBUG.fake_players or 0
local prev_player_count = 0
local victory_count = 0

local enough_player_till
stats_room = tfm_mode ~= "village" and not is_tribe and submode ~= "smol"
local stats_enabled = DEBUG.always_stats

nohelp_room = string.find(room.lowerName, 'nohelp', 1, true) and true
local disable_powers_default = nohelp_room or maps.polls_only or submode == "smol"
local disable_powers = disable_powers_default

local less_time = false
local victory = {_last_level = {}}
local online = {}
local hidden = {}
local bonusOffset = 0
local players_level = {}
local times = {
	map_start = 0,
	generated = {},
	level_start = {},
	movement = {},
	checkpoints = {}, -- [player] = {[checkpoint] = ms}
}
local cp_img = {
	[true] = "17797d878fa.png", -- soulmate
	[false] = "17797d860b6.png", -- no soulmate
}
local no_help, ghost, golem = {}, {}, {}
local spec_mode = {}
local checkpoints = {}
review_mode = false
local cp_available = {}
local map_name
-- the author shown (map name, name color): the xml's PKAUTHOR or the map's author
-- xmlMapInfo.author stays the game's (#Module for an xml the module loaded)
map_author = nil
local map_gravity = 10
cooldownMultiplier = 1

leaderboard, weekleaderboard, roomleaderboard, coinleaderboard = {}, {}, {}, {}

local death_count, skip_death_count = {}, {}
local less_life_quest = {}

local bans = {}

difficulty_color = { 'vp', 'j', 'ch2', 'ce', 'vi' }
local checkCooldown
local bindKeyboard

lastUniquePlayerCount = room.uniquePlayers

-- anniversary on march 6
do
	local now = os.time()
	local date_current = os.date("*t", now / 1000)

	local function anniversaryTime(day)
		return os.time({ year=date_current.year, month=3, day=6+day, hour=0 })
	end

	local date_anniversary = os.date("*t", anniversaryTime(0) / 1000)
	local wday = date_anniversary.wday - 1

	if wday == 0 then
		wday = 7
	end

	local week_before = anniversaryTime(1 - wday - 7)
	local anniversary_week = anniversaryTime(1 - wday)
	local week_after = anniversaryTime(7 + 1 - wday)
	local week_after_end = anniversaryTime(7 + 1 - wday + 3)

	is_before_anniversary = now >= week_before and now < anniversary_week
	is_anniversary = now >= anniversary_week and now < week_after
	is_after_anniversary = now >= week_after and now < week_after_end
end

do
	if tfm_mode ~= 'village' then
		local respawnPlayer = tfm.exec.respawnPlayer
		tfm.exec.respawnPlayer = function(player)
			local info = room.playerList[player]
			if info and info.look:find('327;', 1, true) == 1 then
				tfm.exec.setPlayerLook(player, info.look:gsub('327;', '1;'))
				TR.chat("bad_outfit", player)
			end
			return respawnPlayer(player)
		end
	end
end

local killPlayer
do
	local kill = tfm.exec.killPlayer
	killPlayer = function(player, dont_count)
		if dont_count and not victory[player] then
			local p = room.playerList[player]
			if p and not p.isDead then
				skip_death_count[player] = true
			end
		end

		kill(player)
	end
end

local function changePlayerSize(name, size)
	size = tonumber(size)
	if name and size and victory[name] and size > 1 then
		size = 1
	end
	return tfm.exec.changePlayerSize(name, size)
end

-- players who turned on standing on golems (space, while a golem is around)
-- -> the image under them
golem_riders = {}

-- collision other than the default: a joining client sees everyone at the
-- default, so these are sent again on join
local function customCollision(player)
	return ghost[player] or golem[player] or golem_riders[player]
end

local function updatePlayerCollision(player)
	if ghost[player] then
		tfm.exec.setPlayerCollision(player, 0)
	elseif golem[player] then
		tfm.exec.setPlayerCollision(player, -1, 1 + 512, 2 + 4 + 16 + 256)
	elseif golem_riders[player] then
		tfm.exec.setPlayerCollision(player, -1, 1 + 256, 2 + 4 + 16 + 512)
	else
		-- default is 2 + 4 + 16
		tfm.exec.setPlayerCollision(player, 1)
	end
end

local function addCheckpointImage(player, x, y)
	if not x then
		local level = levels[ players_level[player] + 1 ]
		if not level then return end
		x, y = level.x, level.y
	end

	local data = room.playerList[player]
	local img = cp_img[data and data.spouseId and true or false]
	checkpoints[player] = tfm.exec.addImage(img, "!1", x - 15, y - 15, player)
end

function updateStatsCount(left)
	-- DEBUG.always_stats never changes
	if DEBUG.always_stats then return end

	if stats_room and count_stats and not review_mode then
		if room.uniquePlayers >= min_save and player_count >= min_save then
			stats_enabled = true
			enough_player_till = nil -- no need for grace period anymore
		elseif enough_player_till then
			stats_enabled = true
		elseif left and stats_enabled then
			enough_player_till = os.time() + grace_period
		else
			stats_enabled = false
		end
	else
		stats_enabled = false
	end
end

function rewardSkin(player, id)
	local skin = shop_skins[id] or file_skins[id]
	if not skin then return end
	local pdata = players_file[player]
	if not pdata or not pdata:skinGive(id) then return end
	local power = shop_tabs[skin.tab]
	if not power then return end
	for _player in next, in_room do
		TR.chat("unlocked_skin", _player, player, TR.get(power, _player))
	end
	return true
end

function showStats()
	-- Shows if stats count or not

	if not map_name then return end

	local text = stats_enabled and
		(
			enough_player_till and
			string.format(
				"<fc>Stats count for %ss",
				math.max(0, math.ceil((enough_player_till - os.time()) / 1000))
			) or
			"<v>Stats count"
		) or
		(
			review_mode and
			"<bv>Review Mode" or
			"<r>Stats don't count"
		)
	local colortag = difficulty_color[current_difficulty]

	ui.setMapName(string.format(
		"%s%s<g>   |   %s",
		breakLinks(map_name),
		inreview_map and ' - <bv>In-Review' or
		colortag and string.format(
			' - <%s>%s',
			colortag,
			('★'):rep(current_difficulty)
		)
		or '',
		text
	))
end

function setSpecScore(player, current, mode)
	if mode == true then
		tfm.exec.setPlayerScore(player, 0, false)
	else -- nil or 2
		tfm.exec.setPlayerScore(player, players_level[player] or 1, false)

		if current == true then
			player_count = player_count + 1

			if victory[player] then
				victory_count = victory_count + 1
			end

			updateStatsCount()
		end
	end
end

function enableSpecMode(player, mode)
	local current = spec_mode[player]

	mode = mode or nil

	if current == mode then return end

	-- out of AFK some other way (!spec)
	if mode ~= true then
		leaveAfk(player)
	end

	spec_mode[player] = mode

	if mode then
		killPlayer(player, not times.generated[player])
		setSpecScore(player, current, mode)

		-- include in stats count
		if mode == 2 then return end

		player_count = player_count - 1
		if victory[player] then
			victory_count = victory_count - 1
		end

		updateStatsCount(true)
	else
		setSpecScore(player, current, mode)

		if (not levels) or (not players_level[player]) then return end

		local level = levels[ players_level[player] ]

		cp_available[player] = os.time() + 750
		tfm.exec.respawnPlayer(player)
		tfm.exec.movePlayer(player, level.x, level.y)
	end
end

local function checkBan(player, data, id)
	if not id then
		id = room.playerList[player]
		if not id or not in_room[player] then
			return
		end
		id = id.id
	end

	if data.banned and (data.banned == 2 or os.time() < data.banned) then
		bans[id] = data.lastsanction or 0

		enableSpecMode(player, true)

		if data.banned == 2 then
			TR.chat("permbanned", player)
		else
			local minutes = math.floor((data.banned - os.time()) / 1000 / 60)
			TR.chat("tempbanned", player, minutes)
		end
	elseif bans[id] then
		if not data.lastsanction or bans[id] > data.lastsanction then
			enableSpecMode(player, true)
		else
			bans[id] = nil
			enableSpecMode(player, false)
			return
		end
	elseif id == 0 then
		enableSpecMode(player, true)
	else
		return
	end

	leaveAfk(player)
end

function checkTitleAndNextFieldValue(player, title, sumValue, _playerData, _playerID)
	local field = _playerData[title.field]

	if field < title.requirement then
		local newValue = field + sumValue

		if newValue >= title.requirement then
			system.giveEventGift(player, title.code)

			sendPacket("common", 9, _playerID .. "\000" .. player .. "\000" .. title.code)
		end

		return newValue
	else
		return field
	end
end

-- Keys 0-2 are bound only while the first press on level 1 is awaited, or the player is in AFK.
-- The first press starts the run timer and unbinds them.
-- A press in AFK takes the player out.
-- Movement for the AFK check is read from playerList in the Loop.
local moveKeys = {}
do
	local bound = {}

	function moveKeys.bind(player)
		if bound[player] then return end
		bound[player] = true
		for key = 0, 2 do
			bindKeyboard(player, key, true, true)
		end
	end

	-- Unbinds them unless the run timer still waits for the first press
	function moveKeys.unbind(player)
		if not bound[player] then return end
		if players_level[player] == 1 and not times.generated[player] then return end
		bound[player] = nil
		for key = 0, 2 do
			bindKeyboard(player, key, true, false)
		end
	end

	-- bindKeyboard forgets the keys of a player who left
	function moveKeys.forget(player)
		bound[player] = nil
	end
end

-- Players in AFK, in spec mode until they press a movement key.
-- Their window is shown only while no other window is open: the Loop shows it once none is.
local afk_players = newSessionTable()

function enterAfk(player)
	afk_players[player] = true
	enableSpecMode(player, true)
	moveKeys.bind(player)
	if not anyInterfaceOpen(player) then
		AfkInterface:show(player)
	end
end

-- spawn: out of spec mode too (a ban keeps them in it)
function leaveAfk(player, spawn)
	if not afk_players[player] then return end
	afk_players[player] = nil
	AfkInterface:remove(player)
	moveKeys.unbind(player)
	if spawn then
		enableSpecMode(player, false)
	end
end

onEvent("NewPlayer", function(player, init)
	-- Auto kick duplicate souris accounts
	if player:sub(1, 1) == "*" then
		if not init and lastUniquePlayerCount == room.uniquePlayers then
			tfm.exec.kickPlayer(player)
		end
	end
	lastUniquePlayerCount = room.uniquePlayers

	spec_mode[player] = nil

	player_count = player_count + 1
	actual_player_count = actual_player_count + 1

	if not room.isTribeHouse and actual_player_count > room.moduleMaxPlayers then
		sendPacket(
			"common",
			packets.rooms.lock_fixed,
			room.shortName .. "\000" ..
			actual_player_count .. "\000" ..
			room.moduleMaxPlayers .. "\000" ..
			(lastPlayerLeft or "-") .. "\000" ..
			player
		)
		tfm.exec.setRoomMaxPlayers(room.moduleMaxPlayers)
	end

	cp_available[player] = 0
	times.movement[player] = os.time()
	moveKeys.bind(player)

	if levels and player:sub(1, 1) ~= "*" then
		tfm.exec.respawnPlayer(player)

		if victory[player] then
			victory_count = victory_count + 1
		end

		local level
		if players_level[player] then
			level = levels[ players_level[player] ]
			if level then
				tfm.exec.movePlayer(player, level.x, level.y)
			end
		else
			level = levels[1]
			players_level[player] = 1
			tfm.exec.movePlayer(player, levels[1].x, levels[1].y)
		end

		changePlayerSize(player, level.size)
		tfm.exec.setPlayerScore(player, players_level[player], false)

		if level.cheese then
			tfm.exec.giveCheese(player)
		elseif level.uncheese then
			tfm.exec.removeCheese(player)
		end

		local next_level = levels[ players_level[player] + 1 ]

		if next_level then
			addCheckpointImage(player, next_level.x, next_level.y)
			tfm.exec.addBonus(0, next_level.x, next_level.y, bonusOffset + players_level[player] + 1, 0, false, player)
		end
	end

	updateStatsCount()
	showStats()
end)

onEvent("Keyboard", function(player, key)
	if key >= 0 and key <= 2 then
		local now = os.time()
		if players_level[player] == 1 and not times.generated[player] then
			times.generated[player] = now
			times.level_start[player] = now
		end
		times.movement[player] = now

		leaveAfk(player, true)
		moveKeys.unbind(player)
	end
end)

-- player (nil: nobody) becomes the smol room leader, who can use !map
function setSmolLeader(player)
	smol_completions._maxName = player

	if player then
		TR.chat("smol_best", nil, player, smol_completions._max)
		tfm.exec.chatMessage("<v>[#] <d>You're the room leader: you can skip the map with <b>!map</b>, or pick its difficulty with <b>!map d1</b>, <b>d2</b> or <b>d3</b>.", player)
	end
end

onEvent("PlayerLeft", function(player)
	lastUniquePlayerCount = room.uniquePlayers

	if smol_completions then
		smol_completions[player] = nil
	end

	if smol_completions and smol_completions._maxName == player then
		smol_completions._max = 0
		local leader

		for name, score in next, smol_completions do
			if name ~= '_maxName' and score > smol_completions._max then
				smol_completions._max = score
				leader = name
			end
		end

		setSmolLeader(leader)
	end

	if players_file[player] then
		players_file[player]:forget()
	end
	players_file[player] = nil
	times.movement[player] = nil
	moveKeys.forget(player)
	lastPlayerLeft = player
	actual_player_count = actual_player_count - 1

	local mode = spec_mode[player]
	spec_mode[player] = nil

	if mode == true then return end

	player_count = player_count - 1

	if victory[player] then
		victory_count = victory_count - 1
	end

	updateStatsCount(true)
end)

onEvent("PlayerDied", function(player)
	if not victory[player] then
		if not skip_death_count[player] and times.generated[player] then
			local new_count = 1 + (death_count[player] or 0)
			local life = less_life_quest[player]

			if life then
				for i=1, #life do
					if life[i] == new_count then
						TR.chat("quest_life_over", player, new_count)

						if i == #life then
							less_life_quest[player] = nil
						end

						break
					end
				end
			end

			death_count[player] = new_count
		end

		skip_death_count[player] = false
	end

	local info = room.playerList[player]

	if not info then return end
	if bans[info.id] then return end
	if (not levels) or (not players_level[player]) then return end

	local level = levels[ players_level[player] ]
	tfm.exec.linkMice(player, player, false)

	if not spec_mode[player] then
		if pollHolds(player) then return end
		cp_available[player] = os.time() + 750
		tfm.exec.respawnPlayer(player)
		if level then
			tfm.exec.movePlayer(player, level.x, level.y)
		end
	end
end)

onEvent("PlayerWon", function(player, time, reltime)
	if not levels then return end
	-- bans isn't known before the first sanction load; the Loop retries the win
	if not sanction_ready then return end

	local info = room.playerList[player]
	if not info or bans[info.id] or victory[player] then return end

	local file = players_file[player]
	if not file then return end

	if time and time < 3000 then return end

	eventPlayerCompleted(player, info, file)
end)

onEvent("PlayerCompleted", function(player, info, file)
	if smol_completions and player:sub(1, 1) ~= "*" then
		smol_completions[player] = 1 + (smol_completions[player] or 0)

		if smol_completions[player] > smol_completions._max then
			smol_completions._max = smol_completions[player]

			if smol_completions._maxName ~= player then
				setSmolLeader(player)
			end
		end
	end

	victory_count = victory_count + 1
	victory._last_level[player] = false
	tfm.exec.linkMice(player, player, false)

	if victory_count == player_count and not less_time then
		tfm.exec.setGameTime(5)
		less_time = true
		return
	end
end)

onEvent("PlayerRespawn", function(player)
	cp_available[player] = os.time() + 750

	if not room.playerList[player] then return end
	if bans[room.playerList[player].id] then return tfm.exec.killPlayer(player) end
	if pollOwes(player) then return killPlayer(player, true) end
	if (not levels) or (not players_level[player]) then return end

	tfm.exec.linkMice(player, player, false)
	if customCollision(player) then
		updatePlayerCollision(player)
	end

	local level = levels[ players_level[player] ]
	if not level then return end
	tfm.exec.movePlayer(player, level.x, level.y)

	if level.cheese then
		tfm.exec.giveCheese(player)
	elseif level.uncheese then
		tfm.exec.removeCheese(player)
	end
end)

onEvent("NewGame", function()
	tfm.exec.disablePhysicalConsumables(true)
	tfm.exec.disableMinimalistMode(true)

	death_count, skip_death_count = {}, {}
	roomleaderboard = {}
	check_position = 6
	victory_count = 0
	victory = {_last_level = {}}
	players_level = {}
	times.generated = {}
	-- a checkpoint taken without a move first counts from the map's start
	times.level_start = {}
	times.checkpoints = {}
	times.map_start = os.time()
	bonusOffset = bonusOffset == 0 and 500 or 0

  local info = room.xmlMapInfo
  local xml = info and info.xml
  local code = room.currentMap
  local module_xml = info and info.author == '#Module'
  -- in smol rooms only the tinyfier loads an xml
  local smolified = module_xml and submode == "smol"
	-- a plain find first: only the events' maps have it, and a pattern searched over
	-- the whole xml costs several times more in TFM
	local original_author = xml and string.find(xml, 'PKAUTHOR="', 1, true)
	original_author = original_author and xml:match('%s+PKAUTHOR="(.-)"%s*', original_author - 1)

	if original_author and original_author ~= '#Module' then
		map_author = original_author:gsub('<', ''):gsub('&', '')
	-- a smol map keeps its full-size map's author
	elseif not smolified then
		map_author = info and info.author
	end

  code = code:sub(1, 1) == '@' and code:sub(2) or code

  -- xmlMapInfo doesn't reset if the map doesn't have an xml
  if xml and tostring(info.mapCode) == code and not smolified then
		-- an xml the module loaded has no code of its own (@0)
		map_name = module_xml and "<J>" .. map_author or ("<J>%s <BL>- %s"):format(map_author:gsub('#0000$', ''), room.currentMap)
		-- most maps have no G: a plain find first, like PKAUTHOR
		map_gravity = string.find(xml, 'G="', 1, true)
		map_gravity = tonumber(map_gravity and xml:match('G=".-,(.-)"', map_gravity)) or 10
	end

	less_time = false

	local start_x, start_y
	if levels then
		start_x, start_y = levels[2].x, levels[2].y
		tfm.exec.addBonus(0, start_x, start_y, bonusOffset + 2, 0, false)

		for player in next, in_room do
			if checkpoints[player] then
				tfm.exec.removeImage(checkpoints[player])
			end
			addCheckpointImage(player, start_x, start_y)
		end

		local size = levels[1].size
		for player in next, in_room do
			players_level[player] = 1
			moveKeys.bind(player)
			changePlayerSize(player, size)
			if spec_mode[player] ~= true then
				tfm.exec.setPlayerScore(player, 1, false)
			end
			tfm.exec.linkMice(player, player, false)
			tfm.exec.movePlayer(player, levels[1].x, levels[1].y)

			if levels[1].cheese then
				tfm.exec.giveCheese(player)
			elseif levels[1].uncheese then
				tfm.exec.removeCheese(player)
			end
		end
	end

	for player in next, spec_mode do
		killPlayer(player, true)
	end

	updateStatsCount()
	showStats()
end)

onEvent("Loop", function()
	if not levels then return end

	if prev_player_count ~= player_count then
		if player_count == victory_count and not less_time then
			tfm.exec.setGameTime(5)
			less_time = true
		end

		if player_count < min_save then
			local required = 4 - player_count
			local to_remove, count = {}, 0

			for name in next, afk_players do
				count = count + 1
				to_remove[count] = name

				if count == required then break end
			end

			for i=1, count do
				leaveAfk(to_remove[i], true)
			end

			updateStatsCount()
		end

		if not enough_player_till then
			showStats()
		end

		prev_player_count = player_count
	end

	if enough_player_till then
		if os.time() > enough_player_till then
			enough_player_till = nil
			updateStatsCount()
		end

		showStats()
	end

	if check_position > 0 then
		check_position = check_position - 1
	else
		for player, to_give in next, victory._last_level do
			if not victory[player] and to_give then
				eventPlayerWon(player)
			end
		end

		local now = os.time()
		local info
		for player in next, in_room do
			info = room.playerList[player]
			if info then
				if not info.isDead and (info.movingLeft or info.movingRight or info.isJumping) then
					times.movement[player] = now
				end

				if spec_mode[player] or bans[info.id] then
					if not info.isDead then
						killPlayer(player, not times.generated[player])
					end
				elseif (player_count > 4
						and not review_mode
						and not victory[player]
						and now >= times.movement[player] + 120000) then -- 2 mins afk
					enterAfk(player)
				end

				-- not shown while another window is open: back once none is
				if afk_players[player] and not AfkInterface.open[player] and not anyInterfaceOpen(player) then
					AfkInterface:show(player)
				end
			end
		end
	end
end)

onEvent("PlayerBonusGrabbed", function(player, bonus)
	if not levels then return end
	local checkpointIndex = bonus - bonusOffset
	local level = levels[checkpointIndex]
	if not level then return end
	if not players_level[player] then return end
	if checkpointIndex ~= players_level[player] + 1 then return end
	if os.time() < cp_available[player] or pollOwes(player) then
		return tfm.exec.addBonus(0, level.x, level.y, bonus, 0, false, player)
	end

	local now = os.time()
	local ms = now - (times.level_start[player] or times.map_start)
	local taken = ms / 1000
	times.level_start[player] = now
	players_level[player] = checkpointIndex

	local checkpoint, done = checkpointIndex - 1, times.checkpoints[player]
	if not done then
		done = {}
		times.checkpoints[player] = done
	end
	if not done[checkpoint] then
		done[checkpoint] = ms
		pollPassed(player, checkpoint)
	end

	if level.size ~= levels[ checkpointIndex - 1 ].size then
		-- need to change the size
		changePlayerSize(player, level.size)
	end

	if level.cheese then
		tfm.exec.giveCheese(player)
	elseif level.uncheese then
		tfm.exec.removeCheese(player)
	end

	if not victory[player] then
		tfm.exec.setPlayerScore(player, checkpointIndex, false)
	end
	if checkpoints[player] then
		tfm.exec.removeImage(checkpoints[player])
		checkpoints[player] = nil
	end
	tfm.exec.linkMice(player, player, false)

	if checkpointIndex == #levels then
		TR.chat("reached_level", player, checkpointIndex-1, taken)
		if not victory[player] then -- !cp
			victory._last_level[player] = true
			tfm.exec.giveCheese(player)
			tfm.exec.playerVictory(player)
			tfm.exec.respawnPlayer(player)
			tfm.exec.movePlayer(player, level.x, level.y)
			return
		end
	else
		TR.chat("reached_level", player, checkpointIndex-1, taken)

		local next_level = levels[checkpointIndex + 1]
		addCheckpointImage(player, next_level.x, next_level.y)

		tfm.exec.addBonus(0, next_level.x, next_level.y, bonus + 1, 0, false, player)
	end

	if level.stop then
		tfm.exec.movePlayer(player, 0, 0, true, 1, 1, false)
		killPlayer(player, true)
	end
end)

newCmd({ name = "review",
	fn = function(player, args)
		local tribe_cond = is_tribe and room.playerList[player].tribeName == string.sub(room.name, 3)
		local normal_cond = (perms[player] and
							perms[player].enable_review and
							(string.find(room.lowerName, "review") or
							ranks.admin[player]))
		if not tribe_cond and not normal_cond then
			return tfm.exec.chatMessage("<v>[#] <r>You can't toggle review mode in this room.", player)
		end

		count_stats = false
		review_mode = not review_mode
		cooldownMultiplier = 1

		if review_mode then
			TR.chat("review_enabled")
			pollReview()
		else
			TR.chat("review_disabled")
			tfm.exec.setRoomMaxPlayers(room_max_players)
			tfm.exec.chatMessage("<v>[#] <d>Room limit is restored to " .. room_max_players, player)

			if disable_powers ~= disable_powers_default then
				disable_powers = disable_powers_default
				if disable_powers then
					-- each power's key is unbound on its first press
					TR.chat("powers_disabled")
				else
					powersEnabled()
					TR.chat("powers_enabled")
				end
			end
		end

		updateStatsCount()
		showStats()
		chatlogCmd(cmd, player, args, ranks.mapper)
	end })

newCmd({ name = "cp",
	fn = function(player, args)
		if not levels then return end
		local checkpoint = tonumber(args[1])
		if not checkpoint then
			if players_level[args[1]] then
				checkpoint = players_level[args[1]]
			else
				return TR.chat("invalid_syntax", player)
			end
		end

		if checkpoint == 0 then
			checkpoint = #levels
		end
		
		if checkpoint < 0 and checkpoint >= #levels*-1 then
			checkpoint = #levels + checkpoint 
		end

		if not levels[checkpoint] then return end

		if not review_mode then
			if not victory[player] then return end
		end
		if not players_level[player] then return end

		tfm.exec.removeBonus(bonusOffset + players_level[player] + 1, player)
		cp_available[player] = os.time() + 750
		players_level[player] = checkpoint
		changePlayerSize(player, levels[checkpoint].size)
		times.level_start[player] = os.time()
		if checkpoint == 1 and not times.generated[player] then
			moveKeys.bind(player)
		end
		tfm.exec.killPlayer(player)
		if not victory[player] then
			tfm.exec.setPlayerScore(player, checkpoint, false)
		end

		if levels[checkpoint].cheese then
			tfm.exec.giveCheese(player)
		elseif levels[checkpoint].uncheese then
			tfm.exec.removeCheese(player)
		end

		local next_level = levels[checkpoint + 1]
		if checkpoints[player] then
			tfm.exec.removeImage(checkpoints[player])
		end
		if next_level then
			addCheckpointImage(player, next_level.x, next_level.y)
			tfm.exec.addBonus(0, next_level.x, next_level.y, bonusOffset + checkpoint + 1, 0, false, player)
		else
			victory._last_level[player] = true
		end
	end })

newCmd({ name = "counts",
	rank = "mod",
	fn = function(player, args, cmd)
		sendChatFmt("victory: %s\nplaying: %s\ntotal: %s\nunique: %s", player, victory_count, player_count, actual_player_count, room.uniquePlayers)
	end })

newCmd({ name = "spec",
	perm = "spectate",
	fn = function(player, args, cmd)
		local target = args[1]

		if target and target ~= "-1" then
			if not perms[player].set_spectate and not review_mode then return end
			if not in_room[target] or not players_file[target] then
				return sendChatFmt("<r>Player is not here.", player)
			end

			enableSpecMode(target, not spec_mode[target])
			chatlogCmd(cmd, player, args, ranks.mapper)
			logCmd(cmd, player, args)
		else
			local mode = target == "-1" or not spec_mode[player] and 2
			enableSpecMode(player, mode)

			if players_file[player] then
				players_file[player].spec = mode
				savePlayerData(player)
			end
		end
	end })

newCmd({ name = "time",
	min_args = 1,
	fn = function(player, args, cmd)
		if not perms[player] then return end
		if not perms[player].set_map_time then
			if perms[player].set_map_time_review then
				if not review_mode then
					return tfm.exec.chatMessage("<v>[#] <r>You can only change the map time with review mode enabled.", player)
				end
			else return end
		end

		local time = tonumber(args[1])
		if not time then
			return TR.chat("invalid_syntax", player)
		end

		tfm.exec.setGameTime(time)
		chatlogCmd(cmd, player, args, ranks.mapper)
	end })

newCmd({ name = "redo",
	fn = function(player, args)
		if not review_mode then return end
		if not players_level[player] then return end

		tfm.exec.removeBonus(bonusOffset + players_level[player] + 1, player)
		cp_available[player] = os.time() + 750
		players_level[player] = 1
		changePlayerSize(player, levels[1].size)
		times.generated[player] = nil
		times.level_start[player] = nil
		moveKeys.bind(player)

		if victory[player] then
			victory[player] = nil
			victory_count = victory_count - 1
		end

		tfm.exec.setPlayerScore(player, 1, false)
		tfm.exec.killPlayer(player)
		tfm.exec.respawnPlayer(player)

		if levels[1].cheese then
			tfm.exec.giveCheese(player)
		elseif levels[1].uncheese then
			tfm.exec.removeCheese(player)
		end

		local x, y = levels[2].x, levels[2].y
		if checkpoints[player] then
			tfm.exec.removeImage(checkpoints[player])
		end
		addCheckpointImage(player, x, y)
		tfm.exec.addBonus(0, x, y, bonusOffset + 2, 0, false, player)
	end })

newCmd({ name = "leader",
	fn = function(player)
		if smol_completions and smol_completions._maxName then
			sendChatFmt("<d>Room leader is %s with %s maps.", player, smol_completions._maxName, smol_completions._max)
		else
			sendChatFmt("<d>There is no room leader.", player)
		end
	end })

newCmd({ name = "info",
	fn = function(player, args, cmd)
		local features = {}

		for feature in next, map_features do
			features[1 + #features] = feature
		end

		sendChatFmt(
			"<BV>%s\nDiff: %s\nFeatures: %s",
			player,
			tostring(map_name),
			current_difficulty,
			table.concat(features, ' ')
		)
	end })

onEvent("PlayerDataParsed", function(player, data)
	local spec = data.spec

	if spec then
		enableSpecMode(player, spec)
		tfm.exec.chatMessage("<v>[#] <d>Your spec mode has been carried to this room since it's enabled.", player)
	end

	-- moderation.lua: their data follows the sanction file first
	syncJoinSanction(player, data)
	checkBan(player, data)
end)

onEvent("PlayerDataUpdated", function(player, data)
	checkBan(player, data)
end)

onEvent("GameStart", function()
	tfm.exec.disablePhysicalConsumables(true)
	tfm.exec.setRoomMaxPlayers(room_max_players)
	tfm.exec.setRoomPassword("")
	tfm.exec.disableAutoScore(true)
end)