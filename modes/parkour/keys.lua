-- Key slots: what a player can put a key on.
-- Powers and hotkeys (ui.lua) each declare a slot, and maybe an `extra`:
-- a second slot with its own default, and a variant the power's fnc gets.
-- keySlots is built from them when the game starts.
-- Slot ids are saved (pdata's keys, a char per slot), so one never changes
-- or goes to something else.
-- New ones come after the last, without gaps.
--
-- A slot is 0 (no key), 1 (the default) or a key code.
-- A key has one slot.
-- A slot given a key takes it from the slot holding it, which gets no key.
-- When the data loads or the layout changes, a default on a key a custom
-- key holds gets no key, and the player is told.
-- Defaults are key names, or {QWERTY, AZERTY} where the layouts differ.
-- Two defaults on one key are an error when the game starts, so they never
-- meet in game.

-- slot -> {power = entry or hotkey = entry, variant, default, label, codes}
keySlots = {}

do
	-- each player's keys: slot -> code, and code -> slot
	local slotKey, keyOwner = {}, {}
	-- the slots whose default differs between the layouts
	local layoutSlots = {}

	local function defaultCode(file, slot)
		local codes = keySlots[slot].codes
		return codes and codes[file.settings[SET.qwerty] == 1 and 1 or 2]
	end

	-- hotkeys are bound here, all game.
	-- Power keys are bound only after a win, by bindNecessary.
	local function place(player, slot, code)
		slotKey[player][slot] = code
		keyOwner[player][code] = slot
		if keySlots[slot].hotkey then
			bindKeyboard(player, code, true, true)
		end
	end

	local function free(player, slot)
		local code = slotKey[player][slot]
		if not code then return end
		slotKey[player][slot] = nil
		keyOwner[player][code] = nil
		if keySlots[slot].hotkey then
			bindKeyboard(player, code, true, false)
		end
	end

	-- power keys are bound from the triggers, so they're unbound while the
	-- slots change and bound again after
	local function unbindPowers(player)
		if not keys.triggers[player] then return end
		unbind(player)
		return true
	end
	local function bindPowers(player, was)
		if was and not no_powers[player] then
			bindNecessary(player)
		end
	end

	-- puts a slot on a key, or adds it to lost if another slot holds it
	local function claim(player, slot, code, lost)
		if keyOwner[player][code] then
			lost[#lost + 1] = slot
		else
			place(player, slot, code)
		end
	end

	-- the slots that lost their key get no key, saved, and one message
	-- naming them
	local function unset(player, file, lost)
		if #lost == 0 then return end
		for index=1, #lost do
			file:keySet(lost[index], 0)
			lost[index] = translatedMessage(keySlots[ lost[index] ].label, player)
		end
		sendChatFmt(translatedMessage("key_unset", player, table.concat(lost, ", ")), player)
		savePlayerData(player)
	end

	-- places every slot: custom keys first (a key held twice stays on the
	-- first slot), then defaults on the keys left
	local function placeAll(player)
		local file = players_file[player]
		local powers_bound = unbindPowers(player)
		if keyOwner[player] then
			for code, slot in next, keyOwner[player] do
				if keySlots[slot].hotkey then
					bindKeyboard(player, code, true, false)
				end
			end
		end
		slotKey[player], keyOwner[player] = {}, {}

		local lost, value = {}
		for slot=1, #keySlots do
			value = file:keySlot(slot)
			if value > 1 then
				claim(player, slot, value, lost)
			end
		end
		for slot=1, #keySlots do
			value = file:keySlot(slot) == 1 and defaultCode(file, slot)
			if value then
				claim(player, slot, value, lost)
			end
		end

		unset(player, file, lost)
		bindPowers(player, powers_bound)
	end

	-- the key on a player's slot (nil: none)
	function keyOf(player, slot)
		local list = slotKey[player]
		return list and list[slot]
	end

	-- the hotkey a player's key fires
	function hotkeyAt(player, code)
		local list = keyOwner[player]
		local slot = list and list[code]
		return slot and keySlots[slot].hotkey
	end

	-- sets a slot and binds its key.
	-- A key another slot holds is taken from it: that slot gets no key, and
	-- the player is told.
	-- Returns false for a key that can't be saved.
	function setKey(player, slot, value)
		local file = players_file[player]
		if not file or not slotKey[player] then return false end
		if not file:keySet(slot, value) then return false end

		local powers_bound = unbindPowers(player)
		free(player, slot)

		local code = value == 1 and defaultCode(file, slot) or value > 1 and value
		if code then
			local holder = keyOwner[player][code]
			if holder then
				free(player, holder)
				file:keySet(holder, 0)
				sendChatFmt(translatedMessage(
					"key_taken", player,
					keyboard.bindings[code] or code,
					translatedMessage(keySlots[holder].label, player)
				), player)
			end
			place(player, slot, code)
		end

		savePlayerData(player)
		bindPowers(player, powers_bound)
		return true
	end

	-- sets the keyboard layout, moving the slots on a default that differs
	function setLayout(player, qwerty)
		local file = players_file[player]
		if not file or not slotKey[player] then return end
		file.settings[SET.qwerty] = qwerty and 1 or 0

		local powers_bound = unbindPowers(player)
		local lost, slot = {}
		for index=1, #layoutSlots do
			slot = layoutSlots[index]
			if file:keySlot(slot) == 1 then
				free(player, slot)
			end
		end
		for index=1, #layoutSlots do
			slot = layoutSlots[index]
			if file:keySlot(slot) == 1 then
				claim(player, slot, defaultCode(file, slot), lost)
			end
		end

		unset(player, file, lost)
		savePlayerData(player)
		bindPowers(player, powers_bound)
	end

	onEvent("GameStart", function()
		local function add(entry, what, kind)
			for _, slot in next, {entry, entry.extra} do
				local id = slot.slot
				if type(id) ~= "number" then
					error(what .. ": no slot")
				end
				if keySlots[id] then
					error(what .. ": slot " .. id .. " is taken")
				end
				keySlots[id] = {
					[kind] = entry,
					variant = slot.variant,
					default = slot.default,
					label = slot.label or entry.name,
				}
			end
		end

		for index=1, #powers.ids do
			add(powers[ powers.ids[index] ], "power " .. powers.ids[index], "power")
		end
		for name, hotkey in next, hotkeys do
			add(hotkey, "hotkey " .. name, "hotkey")
		end

		local last = 0
		for id in next, keySlots do
			last = math.max(last, id)
		end
		for id=1, last do
			if not keySlots[id] then
				error("slot " .. id .. " is missing (slots go up to " .. last .. ")")
			end
		end

		-- every key a slot can be put on has to be saved
		for code in next, keyboard.bindings do
			if type(code) == "number" and not pdataFunctions.keyStored(code) then
				error("key " .. code .. " has no char in pdata's keys")
			end
		end

		-- codes[1] QWERTY, codes[2] AZERTY
		local seen = {{}, {}}
		local slot, names, code
		for id=1, last do
			slot = keySlots[id]
			if slot.default then
				names = type(slot.default) == "table" and slot.default or {slot.default, slot.default}
				slot.codes = {}
				for layout=1, 2 do
					code = keyboard.bindings[ names[layout] ]
					if type(code) ~= "number" then
						error("slot " .. id .. ": unknown default key " .. tostring(names[layout]))
					end
					if seen[layout][code] then
						error("slot " .. id .. ": default key " .. names[layout] .. " is slot " .. seen[layout][code] .. "'s too")
					end
					seen[layout][code] = id
					slot.codes[layout] = code
				end
				if slot.codes[1] ~= slot.codes[2] then
					layoutSlots[#layoutSlots + 1] = id
				end
			end
		end
	end)

	onEvent("PlayerDataParsed", function(player)
		placeAll(player)
	end)

	onEvent("PlayerLeft", function(player)
		slotKey[player], keyOwner[player] = nil, nil
	end)
end
