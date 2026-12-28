local next_xml
local chair_x, chair_y
-- the halved map is playing with its chair
local chair_shown
-- the chair's x on screen: the game flips the map, not what the module adds
local shown_x
local chair_prop = {
	type = 14,
	width = 32,
	height = 11,
	friction = 0.3,
	restitution = 0.2
}

local function tinyfy(prop, val)
	return prop .. '="' .. (tonumber(val) / 2) .. '"'
end

local function tinyfyPoints(prop, x, y)
	return " " .. prop .. '="' .. (tonumber(x) / 2) .. "," .. (tonumber(y) / 2) .. '"'
end

onEvent("NewPlayer", function(player)
	if chair_shown then
		tfm.exec.addImage(
			"176c51d7288.png", "_51",
			shown_x - 18, chair_y - 31,
			player
		)
		tfm.exec.addPhysicObject(0, shown_x, chair_y - 7, chair_prop)
	end
	if not string.find(room.name, "test", 1, true) then
		-- has to be disabled, because size is already handled by normal parkour
		tfm.exec.changePlayerSize(player, 0.5)
	end
end)

onEvent("NewGame", function()
	chair_shown = false

	-- a map the module asked for (maps.lua's current_map): halve it
	if current_map then
		-- another map was asked for since (invalidMap): don't halve this one
		if requested_map or queued_newgame then return end

		next_xml = string.gsub(
			room.xmlMapInfo.xml, '([XYLH])%s*=%s*"([^"]+)"', tinyfy
		)
		next_xml = next_xml:gsub(' (P%d)%s*=%s*"(.-),(.-)"', tinyfyPoints) -- joints

		local chair = string.match(
			next_xml,
			'<P[^>]+T="19"[^>]+C="329cd2"[^>]+/>'
		) or string.match(
			next_xml,
			'<P[^>]+C%s*=%s*"329cd2"[^>]+T%s*=%s*"19"[^>]+/>'
		)

		chair_x, chair_y = nil, nil
		if chair then
			for prop, val in string.gmatch(chair, '([XY])%s*=%s*"([^"]+)"') do
				if prop == "X" then
					chair_x = tonumber(val)
				else
					chair_y = tonumber(val)
				end
			end

			-- remove chair (a plain find: the tag isn't a pattern)
			local at = string.find(next_xml, chair, 1, true)
			next_xml = string.sub(next_xml, 1, at - 1) .. string.sub(next_xml, at + #chair)
			-- replace with nail
			next_xml = string.gsub(
				next_xml,
				"</O>",
				'<O C="22" X="' .. chair_x .. '" P="0" Y="' .. (chair_y - 20) .. '" /></O>'
			)
		end

		-- loads 3.1 s after this map, unless another map is asked for first
		loadMap(next_xml, room.mirroredMap)

	-- the halved map: in smol rooms only the tinyfier loads an xml (#Module)
	elseif chair_x and chair_y and room.xmlMapInfo and room.xmlMapInfo.author == "#Module" then
		chair_shown = true
		-- the chair's nail, the last level, flipped with the map by maps.lua
		shown_x = levels[#levels].x
		tfm.exec.addImage(
			"176c51d7288.png", "_51",
			shown_x - 18, chair_y - 31
		)
		tfm.exec.addPhysicObject(0, shown_x, chair_y - 7, chair_prop)
	end
end)