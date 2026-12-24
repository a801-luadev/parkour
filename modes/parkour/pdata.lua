-- Player data's methods: files.lua sets pdataFunctions as the metatable of
-- every player's data, so they're called as data:method(...). A global: the
-- build is close to the 200 locals limit, and files.lua's migrations and
-- other files read it too.
--
-- Each name starts with what it works on:
--   ec      event coins: ec[id], 0 to ecLimit; ev, the event run they're from
--   power   shop powers: powers (ids) and powuse (their uses, 0 for no
--           limit) side by side
--   skin    skins: skins (bought) and cskins (equipped), bitfields
--   tester  tester mode: every item owned, equips kept apart, never saved
--   hour    maps completed in the last hour: hour, hour_r
--   poll    the poll maps reviewed: poll41, poll42
--   quest   daily and weekly quests: quests
--   key     key slots: keys, a char per slot
pdataFunctions = {}
pdataFunctions.__index = pdataFunctions

do
	local floor, byte, find, sub = math.floor, string.byte, string.find, string.sub

	-- base90 digits: the bytes 36 ($) to 126 (~) but 92 (\). JSON escapes none
	-- of them, and they sort like their values.
	local digit, value = {}, {}
	for code=36, 126 do
		if code ~= 92 then
			value[code] = code < 92 and code - 36 or code - 37
			digit[value[code]] = string.char(code)
		end
	end

	---------------------------------------------------------------- event coins

	local EC_LIMIT = 2000
	pdataFunctions.ecLimit = EC_LIMIT

	local currency_price = {}
	for _, currency in next, shop_currencies do
		currency_price[currency.id] = currency.price or 0
	end

	local event_run, event_run_ready

	-- events that use ec currencies set `ev` on their own table: the date they end (yymmdd)
	-- returns the running one, nil if none
	local function getEventRun()
		if event_run_ready then
			return event_run
		end

		event_run_ready = true

		for _, evt in next, activeEvents do
			if evt.ev and (not event_run or evt.ev < event_run) then
				event_run = evt.ev -- smallest wins so it's stable if several are forced on
			end
		end

		return event_run
	end

	-- converts all ec into coins when the stored run is missing or has ended
	-- returns the amount of coins given, nil if the stored run is still valid
	function pdataFunctions.ecSync(file)
		local run = getEventRun()
		local ev = file.ev

		if ev then
			if ev == run then
				return
			end

			-- stored run is still going, this room is just older than it
			-- (started before the event began), so don't touch anything
			local today = tonumber(os.date("%Y")) % 100 * 10000
				+ tonumber(os.date("%m")) * 100
				+ tonumber(os.date("%d"))

			if ev >= today then
				return
			end
		end

		local coins = 0
		for id=1, #file.ec do
			coins = coins + file.ec[id] * (currency_price[id] or 0)
		end

		if #file.ec > 0 then
			file.ec = {}
		end
		file.ev = run
		file.coins = file.coins + coins

		return coins
	end

	function pdataFunctions.ecGet(file, id)
		return file.ec[id] or 0
	end

	function pdataFunctions.ecFull(file, id)
		return (file.ec[id] or 0) >= EC_LIMIT
	end

	-- adds n (negative to take) within 0 and ecLimit, nothing gained at the
	-- limit; returns true when the amount changed
	function pdataFunctions.ecAdd(file, id, n)
		local ec = file.ec
		local old = ec[id] or 0
		if n > 0 and old >= EC_LIMIT then return end
		local new = math.max(0, math.min(old + n, EC_LIMIT))
		if new == old then return end

		ec[id] = new
		if new > 0 then
			-- fill the gaps
			for i=1, id - 1 do
				if not ec[i] then
					ec[i] = 0
				end
			end
		elseif id == #ec then
			-- remove fillers
			for i=id, 1, -1 do
				if ec[i] ~= 0 then break end
				ec[i] = nil
			end
		end
		return true
	end

	---------------------------------------------------------------- tester

	-- tester mode (!skins tester, set, new): every skin and power owned, and
	-- equips kept here ([tab] = id) instead of the data
	-- Keyed by file: file:forget() drops it.
	local testskins = {}

	function pdataFunctions.testerOn(file)
		return testskins[file] ~= nil
	end

	function pdataFunctions.testerSet(file, on)
		if on then
			testskins[file] = testskins[file] or {}
		else
			testskins[file] = nil
		end
	end

	-- a tester's pick for a tab (the game draws it in place of the tab's
	-- equipped skins), nil for none
	function pdataFunctions.testerPick(file, tab)
		local test = testskins[file]
		return test and test[tab]
	end

	---------------------------------------------------------------- powers

	-- the index of a bought power in powers / powuse
	local function powerIndex(file, id)
		local powers = file.powers
		for index=1, #powers do
			if powers[index] == id then
				return index
			end
		end
	end

	-- owners and testers own every power
	function pdataFunctions.powerOwns(file, id)
		if file.ownshop or testskins[file] then
			return true
		end
		return powerIndex(file, id) ~= nil
	end

	-- a bought power's uses (0: no limit), nil if it isn't bought (owners and
	-- testers own every power without buying it)
	function pdataFunctions.powerUses(file, id)
		if file.ownshop or testskins[file] then return end
		local index = powerIndex(file, id)
		return index and file.powuse[index]
	end

	-- adds n uses (negative to use them): a power not bought yet is bought
	-- with n uses (0: no limit), and one that runs out is taken. Returns true
	-- when the data changed.
	function pdataFunctions.powerAdd(file, id, n)
		if file.ownshop or testskins[file] then return end

		local index = powerIndex(file, id)
		if not index then
			if n < 0 then return end
			local powers = file.powers
			powers[#powers + 1] = id
			file.powuse[#powers] = n
			return true
		end

		local uses = file.powuse[index] + n
		-- no limit (0 uses) can't change
		if uses == n or uses > 1000000 then return end
		if uses > 0 then
			file.powuse[index] = uses
		else
			file:powerTake(id)
		end
		return true
	end

	function pdataFunctions.powerTake(file, id)
		local index = powerIndex(file, id)
		if not index or file.ownshop or testskins[file] then return end

		table.remove(file.powers, index)
		table.remove(file.powuse, index)
		return true
	end

	---------------------------------------------------------------- keys

	-- keys: a char per key slot (keys.lua), slot n at char n.
	-- "_" (and past the end) is the slot's default, "~" no key, else the
	-- key's char: letters and digits are themselves, the rest below.
	-- Saved data keeps chars, so one never changes or goes to another key.
	-- F1-F10 are the US layout's Shift + 1-0 (! @ # $ % ^ & * ( )), F11 and
	-- F12 { and }.
	-- A new key takes a free lowercase letter or symbol.
	-- Never " or \ (JSON escapes them).
	local KEY_DEFAULT, KEY_NONE = 95, 126
	local key_char, char_key = {}, {}
	for code, char in next, {
		[8] = "b", [9] = "t", [16] = "s", [17] = "c", [18] = "a", [20] = "l",
		[27] = "e", [32] = " ", [35] = "n", [36] = "h", [45] = "i", [46] = "d",
		[91] = "w", [92] = "r", [93] = "m",
		[112] = "!", [113] = "@", [114] = "#", [115] = "$", [116] = "%", [117] = "^",
		[118] = "&", [119] = "*", [120] = "(", [121] = ")", [122] = "{", [123] = "}",
		[186] = ";", [187] = "=", [188] = ",", [189] = "-", [190] = ".", [191] = "/",
		[192] = "`", [219] = "[", [220] = "|", [221] = "]", [222] = "'", [223] = "+",
		[226] = "<",
	} do
		key_char[code] = char
	end
	for code=48, 57 do key_char[code] = string.char(code) end
	for code=65, 90 do key_char[code] = string.char(code) end
	for code, char in next, key_char do
		char_key[byte(char)] = code
	end

	-- 0 no key, 1 the default, else a key code
	function pdataFunctions.keySlot(file, slot)
		local char = byte(file.keys, slot)
		if not char or char == KEY_DEFAULT then return 1 end
		if char == KEY_NONE then return 0 end
		return char_key[char] or 1
	end

	-- false (nothing set) for a key without a char
	function pdataFunctions.keySet(file, slot, value)
		local char = value == 0 and "~" or value == 1 and "_" or key_char[value]
		if not char then return false end
		local keys = file.keys
		if slot > #keys then
			if value == 1 then return true end
			file.keys = keys .. string.rep("_", slot - 1 - #keys) .. char
		else
			file.keys = sub(keys, 1, slot - 1) .. char .. sub(keys, slot + 1)
		end
		return true
	end

	-- whether a key code can be saved
	function pdataFunctions.keyStored(code)
		return key_char[code] ~= nil
	end

	---------------------------------------------------------------- skins

	-- skins (bought) and cskins (equipped) are bitfields of skin ids. Each
	-- char is a base90 digit 0-63 holding 6 ids: bit n of the char at index i
	-- (from 0) is the id 6 * i + n of its segment (its first id + 6 * i + n). A segment holds 2000 ids
	-- (0-1999, then 2000-3999 with the built-in event skins...) and ends at
	-- a "!"; zero digits ($) at a segment's end and empty segments at the
	-- field's end are left out. Default skins are owned without a bit; cskins
	-- can have them (equipped next to other skins of their tab).
	local SEGMENT, MAX_ID = 2000, 10000
	local BIT = {[0] = 1, 2, 4, 8, 16, 32}

	-- where id's segment is in field: its first and last index (last < first
	-- when it's empty), nil when the field ends before it
	local function segmentOf(field, id)
		local first = 1
		for _=1, floor(id / SEGMENT) do
			first = find(field, "!", first, true)
			if not first then return end
			first = first + 1
		end
		local stop = find(field, "!", first, true)
		return first, stop and stop - 1 or #field
	end

	local function hasBit(field, id)
		local first, last = segmentOf(field, id)
		if not first then return false end
		local offset = id % SEGMENT
		local at = first + floor(offset / 6)
		return at <= last and floor(value[byte(field, at)] / BIT[offset % 6]) % 2 == 1
	end

	-- the field with id's bit set (on) or cleared
	local function setBit(field, id, on)
		if hasBit(field, id) == on then return field end

		local first, last = segmentOf(field, id)
		if not first then
			-- empty segments up to id's
			local _, count = string.gsub(field, "!", "!")
			field = field .. string.rep("!", floor(id / SEGMENT) - count)
			first, last = #field + 1, #field
		end

		local offset = id % SEGMENT
		local at = first + floor(offset / 6)
		local segment = sub(field, first, last)
		if at > last then
			segment = segment .. string.rep("$", at - last)
		end
		local bits = value[byte(segment, at - first + 1)] + (on and BIT[offset % 6] or -BIT[offset % 6])
		segment = sub(segment, 1, at - first) .. digit[bits] .. sub(segment, at - first + 2)
		-- zero digits at the segment's end left out (a loop: a pattern for
		-- them retries from every digit of a long run)
		at = #segment
		while at > 0 and byte(segment, at) == 36 do
			at = at - 1
		end
		field = sub(field, 1, first - 1) .. sub(segment, 1, at) .. sub(field, last + 1)
		-- and empty segments at the field's end
		at = #field
		while at > 0 and byte(field, at) == 33 do
			at = at - 1
		end
		return sub(field, 1, at)
	end

	-- the ids in a field, in order
	local function bitIds(field)
		local ids, count, base, id = {}, 0, 0, 0
		local bits
		for at=1, #field do
			bits = byte(field, at)
			if bits == 33 then -- "!"
				base = base + SEGMENT
				id = base
			else
				bits = value[bits]
				for n=0, 5 do
					if bits == 0 then break end
					if bits % 2 == 1 then
						count = count + 1
						ids[count] = id + n
					end
					bits = floor(bits / 2)
				end
				id = id + 6
			end
		end
		return ids
	end

	local function validId(id)
		return type(id) == "number" and id >= 0 and id < MAX_ID and id % 1 == 0
	end

	-- a field with these ids (others than whole numbers 0-9999 left out)
	local function bitsOf(ids)
		local segments, last = {}, 0
		local id, index, chars, at, bit
		for i=1, #ids do
			id = tonumber(ids[i])
			if validId(id) then
				index = floor(id / SEGMENT) + 1
				chars = segments[index]
				if not chars then
					chars = {}
					segments[index] = chars
				end
				at, bit = floor(id % SEGMENT / 6) + 1, BIT[id % SEGMENT % 6]
				if floor((chars[at] or 0) / bit) % 2 == 0 then
					chars[at] = (chars[at] or 0) + bit
				end
				if index > last then
					last = index
				end
			end
		end

		local out, top = {}
		for index=1, last do
			chars = segments[index] or {}
			top = 0
			for at in next, chars do
				if at > top then top = at end
			end
			for at=1, top do
				chars[at] = digit[chars[at] or 0]
			end
			out[index] = table.concat(chars, "", 1, top)
		end
		return table.concat(out, "!")
	end

	-- for migrations, tests and commands
	pdataFunctions.skinBits = bitsOf
	pdataFunctions.skinIds = bitIds

	local function skinOf(id)
		return shop_skins[id] or file_skins[id] or room_skins[id]
	end

	-- each player's equipped skins by skin tab ([1 to SKIN_TABS] = ids): built
	-- from cskins and the shop's skins (their tabs) when first needed, kept
	-- with each equip. A skin never changes tab, so only lists that left out
	-- a skin the shop didn't know yet (unknown, before its file loaded) are
	-- dropped when the shop changes.
	-- Keyed by file: file:forget() drops it.
	local equipped = {}

	-- what's kept for a file outside its data, dropped by whatever drops the file
	function pdataFunctions.forget(file)
		testskins[file] = nil
		equipped[file] = nil
	end

	local function equippedOf(file)
		local tabs = equipped[file]
		if tabs then return tabs end

		tabs = {}
		for tab=1, SKIN_TABS do
			tabs[tab] = {}
		end
		local ids, skin, list = bitIds(file.cskins)
		for i=1, #ids do
			skin = skinOf(ids[i])
			-- a map count skin below its count (maps taken away) isn't worn
			if skin and skin.maps and file.c < skin.maps then
				file.cskins = setBit(file.cskins, ids[i], false)
			elseif skin then
				list = tabs[skin.tab]
				list[#list + 1] = ids[i]
			else
				tabs.unknown = true
			end
		end
		equipped[file] = tabs
		return tabs
	end

	-- shop.lua's indexShop, after every change to the shop's skins: the lists
	-- that left a skin out are built again when next needed
	shop_state.onIndex = function()
		local files = {}
		for file, tabs in next, equipped do
			if tabs.unknown then
				files[#files + 1] = file
			end
		end
		for i=1, #files do
			equipped[files[i]] = nil
		end
	end

	-- default skins are everyone's; owners and testers have them all.
	-- A skin with a map count (maps) is owned from that count, never bought.
	function pdataFunctions.skinOwns(file, id)
		if default_skins[id] or file.ownshop or testskins[file] then
			return true
		end
		local skin = skinOf(id)
		if skin and skin.maps then
			return file.c >= skin.maps
		end
		return hasBit(file.skins, id)
	end

	-- bought, so it can be refunded (owners and testers own every skin
	-- without buying it)
	function pdataFunctions.skinBought(file, id)
		if default_skins[id] or file.ownshop or testskins[file] then
			return false
		end
		local skin = skinOf(id)
		if skin and skin.maps then
			return false
		end
		return hasBit(file.skins, id)
	end

	-- a tab's skin while nothing else of it is equipped: the balloon's is the
	-- highest map count skin the player has, else the tab's default
	local function defaultOf(file, tab)
		if tab == TAB.balloon then
			local skin
			for i=#map_skins, 1, -1 do
				skin = shop_skins[ map_skins[i] ]
				if skin.tab == tab and file.c >= skin.maps then
					return map_skins[i]
				end
			end
		end
		return default_skins_by_cat[tab]
	end

	function pdataFunctions.skinGive(file, id)
		if not validId(id) or file:skinOwns(id) then return end
		file.skins = setBit(file.skins, id, true)
		return true
	end

	-- takes a bought skin, unequipped
	function pdataFunctions.skinTake(file, id)
		if not file:skinBought(id) then return end
		file.skins = setBit(file.skins, id, false)
		if hasBit(file.cskins, id) then
			file.cskins = setBit(file.cskins, id, false)
			equipped[file] = nil
		end
		return true
	end

	-- a tab's equipped skins (a list to read, not to change); empty when the
	-- tab has its default only (nothing else equipped)
	function pdataFunctions.skinEquipped(file, tab)
		return equippedOf(file)[tab]
	end

	-- on in cskins, or the tab's default while nothing else of its tab is;
	-- a skin the shop doesn't know (yet) isn't
	function pdataFunctions.skinIsEquipped(file, id)
		local skin = skinOf(id)
		if not skin then return false end
		local tab = skin.tab

		if #equippedOf(file)[tab] == 0 then
			return defaultOf(file, tab) == id
		end
		return hasBit(file.cskins, id)
	end

	-- one of the tab's equipped skins (a random one), for the game to draw
	function pdataFunctions.skinPick(file, tab)
		local test = testskins[file]
		if test and test[tab] then
			return test[tab]
		end

		local list = equippedOf(file)[tab]
		if #list == 0 then
			return defaultOf(file, tab)
		end
		return list[math.random(#list)]
	end

	-- equips an owned skin, next to its tab's others
	-- a tester's is their pick, the file's skins left as they are
	function pdataFunctions.skinEquip(file, id)
		local skin = skinOf(id)
		if not skin then return end

		local test = testskins[file]
		if test then
			if test[skin.tab] == id then return end
			test[skin.tab] = id
			return true
		end

		if file:skinIsEquipped(id) or not file:skinOwns(id) then return end
		-- the list as it was: built from the bit, it would have it already
		local list = equippedOf(file)[skin.tab]
		file.cskins = setBit(file.cskins, id, true)
		list[#list + 1] = id
		return true
	end

	-- a tab's default can't be unequipped while it's the only one
	-- a tester only takes off their pick
	function pdataFunctions.skinUnequip(file, id)
		local skin = skinOf(id)
		if not skin then return end

		local test = testskins[file]
		if test then
			if test[skin.tab] ~= id then return end
			test[skin.tab] = nil
			return true
		end

		if not file:skinIsEquipped(id) then return end
		local list = equippedOf(file)[skin.tab]
		for i=1, #list do
			if list[i] == id then
				table.remove(list, i)
				file.cskins = setBit(file.cskins, id, false)
				return true
			end
		end
	end

	-- every tab back to its default
	function pdataFunctions.skinUnequipAll(file)
		file.cskins = ""
		equipped[file] = nil
	end

	---------------------------------------------------------------- hour

	-- Maps completed in the last hour: hour has 2 chars per completion, its
	-- 10 s units after hour_r, oldest first, in base90.

	local function decode(hour, index)
		local high, low = byte(hour, index, index + 1)
		return value[high] * 90 + value[low]
	end

	local function encode(units)
		return digit[floor(units / 90)] .. digit[units % 90]
	end

	-- index in hour of the oldest completion in the hour before now
	-- (#hour + 1 if there's none)
	local function firstKept(file, now)
		local hour = file.hour
		local len = #hour
		if len == 0 then return 1 end

		-- units up to this one are an hour old
		local old = floor((now - 3600000 - file.hour_r) / 10000)
		if decode(hour, 1) > old then return 1 end
		if decode(hour, len - 1) <= old then return len + 1 end

		local index = 3
		while decode(hour, index) <= old do
			index = index + 2
		end
		return index
	end

	function pdataFunctions.hourCount(file, now)
		return (#file.hour - firstKept(file, now) + 1) / 2
	end

	-- adds a completion at now, returns the count
	function pdataFunctions.hourAdd(file, now)
		local hour = sub(file.hour, firstKept(file, now))
		local len = #hour
		if len == 0 then
			file.hour, file.hour_r = encode(0), now
			return 1
		end

		local units = floor((now - file.hour_r) / 10000)
		local last = decode(hour, len - 1)
		if units < last then -- this room's clock is behind the last one's
			units = last
		elseif units >= 8100 then -- past 2 chars (22.5 h): count from the oldest
			local oldest = decode(hour, 1)
			local list = {}
			for index=1, len - 1, 2 do
				list[#list + 1] = encode(decode(hour, index) - oldest)
			end
			hour = table.concat(list)
			file.hour_r = file.hour_r + oldest * 10000
			units = units - oldest
		end

		file.hour = hour .. encode(units)
		return len / 2 + 1
	end

	-- drops the completions over an hour old (less for hourCount to skip)
	function pdataFunctions.hourClean(file, now)
		file.hour = sub(file.hour, firstKept(file, now))
	end

	---------------------------------------------------------------- poll

	-- The poll maps reviewed: poll42 those reviewed with checkpoints, poll41
	-- without (nil for none). 2 chars per map, its code mod 8100 in base90.
	-- The bot keeps the poll list's codes apart mod 8100: two that share chars
	-- count as one.
	local function pollKey(code)
		code = code % 8100
		return digit[floor(code / 90)] .. digit[code % 90]
	end

	-- field: "poll41" or "poll42"
	function pdataFunctions.pollReviewed(file, field, code)
		local polled = file[field]
		if not polled then return false end
		local key, at = pollKey(code), 1
		while true do
			at = find(polled, key, at, true)
			if not at then return false end
			-- a key starts at an odd index, else it's the end of one and the start of the next
			if at % 2 == 1 then return true end
			at = at + 1
		end
	end

	function pdataFunctions.pollAdd(file, field, code)
		if not file:pollReviewed(field, code) then
			file[field] = (file[field] or "") .. pollKey(code)
		end
	end

	-- whether the map was in the field
	function pdataFunctions.pollRemove(file, field, code)
		local polled = file[field]
		if not polled then return false end
		local key = pollKey(code)
		-- gsub goes through the keys 2 chars at a time
		local kept = string.gsub(polled, "..", function(at)
			if at == key then return "" end
		end)
		file[field] = kept ~= "" and kept or nil
		return kept ~= polled
	end

	-- the poll list's keys, as a set
	function pdataFunctions.pollKeys(polls)
		local keys = {}
		for index = 1, polls._count do
			keys[pollKey(polls[index])] = true
		end
		return keys
	end

	local clean_keys

	local function dropKey(key)
		if not clean_keys[key] then return "" end
	end

	-- gsub goes through the keys 2 chars at a time
	local function keptKeys(polled)
		polled = string.gsub(polled, "..", dropKey)
		return polled ~= "" and polled or nil
	end

	-- drops the maps not in keys (pollKeys of the poll list)
	function pdataFunctions.pollClean(file, keys)
		if not file.poll41 and not file.poll42 then return end
		if not next(keys) then
			file.poll41, file.poll42 = nil, nil
			return
		end
		clean_keys = keys
		file.poll41 = file.poll41 and keptKeys(file.poll41)
		file.poll42 = file.poll42 and keptKeys(file.poll42)
	end

	---------------------------------------------------------------- quests

	-- quests: [1-2] daily / weekly skip time, [3-4] daily / weekly streak
	-- time, [5-6] completions, [7-8] streaks, then 5 per quest (1-4 daily,
	-- 5-8 weekly): id, completion time, target, progress, extra.
	-- Times are stored in minutes since 2020 (0: none) and read and written
	-- in ms. A time reads as the start of its minute, so it compares with a
	-- whole minute (a reset) like the ms did with >= (at or after) and <
	-- (before), not with > or <=.
	local QUEST_EPOCH = 1577836800000 -- 2020-01-01 00:00 UTC

	local function questField(field, daily, weekly, time)
		return function(file, index, new_value, add)
			local offset

			if field then
				offset = 8 + field + 5 * (index - 1)
			else
				offset = index > 4 and weekly or daily
			end

			local quests = file.quests
			if new_value then
				if time then
					new_value = new_value > 0 and math.max(1, floor((new_value - QUEST_EPOCH) / 60000)) or 0
				elseif add then
					new_value = new_value + quests[offset]
				end
				quests[offset] = new_value
			end

			local stored = quests[offset]
			if time and stored > 0 then
				return QUEST_EPOCH + stored * 60000
			end
			return stored
		end
	end

	pdataFunctions.questSkipped = questField(nil, 1, 2, true)
	pdataFunctions.questStreakTs = questField(nil, 3, 4, true)
	pdataFunctions.questCompletions = questField(nil, 5, 6)
	pdataFunctions.questStreak = questField(nil, 7, 8)

	-- a quest completed at now, in the period from last_reset (the one
	-- before it from prev_reset): the period's first completion goes on with
	-- a streak from the period before, or starts one again (none, or broken)
	function pdataFunctions.questStreakStep(file, index, now, prev_reset, last_reset)
		local ts = file:questStreakTs(index)
		if ts >= last_reset then return end
		file:questStreak(index, ts >= prev_reset and file:questStreak(index) + 1 or 1)
		file:questStreakTs(index, now)
	end

	pdataFunctions.questId = questField(1)
	pdataFunctions.questTs = questField(2, nil, nil, true)
	pdataFunctions.questTarget = questField(3)
	pdataFunctions.questProgress = questField(4)
	pdataFunctions.questExtra = questField(5)
end
