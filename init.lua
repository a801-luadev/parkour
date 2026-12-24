--
-- Parkour v2
-- MIT License

-- Copyright (c) 2020 Iván Gabriel (Tocutoeltuco)

-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:

-- The above copyright notice and this permission notice shall be included in all
-- copies or substantial portions of the Software.

-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
-- SOFTWARE.
--


math.randomseed(os.time())
DEBUG = DEBUG or {} -- dev build settings (dev-flags.lua)
local data_version = 15
local room = tfm.get.room
local links = {
	-- keys here become commands (e.g. !donate)
	-- and links, event:link:<key> (check chat-ui.lua)
	donate = "https://a801-luadev.github.io/?redirect=parkour",
	github = "https://github.com/a801-luadev/parkour",
	discord = "https://discord.gg/eMmFyptwbs",
	map_submission = "https://atelier801.com/topic?f=6&t=898915",
	records = "https://tfmrecords.com/",
	forum = "https://atelier801.com/topic?f=6&t=892086",
	mod_apps = "https://tinyurl.com/pkmodapps",
	mapper_apps = "https://discord.gg/eMmFyptwbs",
	mapper_event = "https://atelier801.com/topic?f=6&t=898915&p=1#m2",
	news = "https://parkour-news.web.app/",
}
local app_times = {
	mapper_apps = 1756267200000,
	mod_apps = 1784764800000,
}

local starting = string.sub(room.name, 1, 2)

local is_tribe = starting == "*\003"
local tribe, module_name, submode, tfm_mode

room.starting = starting
room.lowerName = string.lower(room.name)
room.shortName = string.gsub(room.name, "%-?#parkour", "", 1)

if is_tribe then
	tribe = string.sub(room.name, 3)
else
	local modes = {"bootcamp", "survivor", "vanilla", "racing", "defilante", "village"}
	for i=1, #modes do
		if room.lowerName:find(modes[i], 1, true) then
			tfm_mode = modes[i]
			break
		end
	end
end

local function enlargeName(name)
	if string.sub(name, 1, 1) == "*" then
		return "*#parkour" .. string.sub(name, 2)
	else
		return string.sub(name, 1, 2) .. "-#parkour" .. string.sub(name, 3)
	end
end

local function generateRandomString(length)
    local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    local randomString = ""
    
    for i = 1, length do
        local randomIndex = math.random(1, #chars)
        randomString = randomString .. string.sub(chars, randomIndex, randomIndex)
    end
    
    return randomString
end

function table.find(tbl, value)
	for index=1, #tbl do
		if tbl[index] == value then
			return index
		end
	end
end

-- the first item whose `key` is `value`
function table.findBy(tbl, key, value)
	for index=1, #tbl do
		if tbl[index][key] == value then
			return tbl[index]
		end
	end
end

function table.removeValue(list, value, first, last)
	for i=last, first, -1 do
		if list[i] == value then
			table.remove(list, i)
			return true
		end
	end
end

local function printList(list, col, len, player)
	for i=1, len, col do
		tfm.exec.chatMessage(table.concat(list, ' ', i, math.min(i+col-1, len)), player)
	end
end

-- A textarea with "http" (any case) or "://" in it isn't shown, so a zero
-- width space goes in them.
-- Links strip it from callbacks (clicks.lua).
function breakLinks(text)
	if string.find(text, "[Hh][Tt][Tt][Pp]") then
		text = string.gsub(text, "([Hh][Tt])([Tt][Pp])", "%1\226\128\139%2")
	end
	if string.find(text, "://", 1, true) then
		text = string.gsub(text, "://", ":\226\128\139//")
	end
	return text
end

-- a player's name for a textarea: its #tag 3 smaller than the text and grey, links broken
do
	local nameCache = {}
	function formatName(name)
		if not nameCache[name] then
			nameCache[name] = breakLinks(string.gsub(name, "(#%d%d%d%d)", "<font size='-3'><g>%1</g></font>"))
		end
		return nameCache[name]
	end
end

-- A textarea over 2000 characters (UTF-16 units: a 4-byte character is 2)
-- isn't shown: an error in dev builds, cut live (with any tag the cut left open).
-- Bytes are never fewer than characters, so most texts stop at the first check.
function limitText(text, id)
	if #text <= 2000 then return text end
	local length = #text - select(2, string.gsub(text, "[\128-\191]", "")) + select(2, string.gsub(text, "[\240-\247]", ""))
	if length <= 2000 then return text end
	if DEBUG.text_errors then
		error("textarea " .. tostring(id) .. " is " .. length .. " characters, over 2000", 3)
	end
	local count, stop = 0, 0
	for char in string.gmatch(text, "[%z\1-\127\192-\247][\128-\191]*") do
		count = count + (#char == 4 and 2 or 1)
		if count > 2000 then break end
		stop = stop + #char
	end
	return (string.gsub(string.sub(text, 1, stop), "<[^>]*$", ""))
end

-- for text with outside data in it (names, room names, typed text)
function safeTextArea(id, text, player, x, y, width, height, background, border, alpha, fixed)
	return ui.addTextArea(id, limitText(breakLinks(text), id), player, x, y, width, height, background, border, alpha, fixed)
end

function safeUpdateTextArea(id, text, player)
	return ui.updateTextArea(id, limitText(breakLinks(text), id), player)
end

local function sendChatFmt(msg, player, a, ...)
	local message
	if a == nil then
		message = "<v>[#] <bl>" .. msg
	else
		message = string.format("<v>[#] <bl>" .. msg, a, ...)
	end

	if #message > 1000 then
		-- Potential bug: this ignores empty lines
		for line in message:gmatch("([^\n]+)") do
			tfm.exec.chatMessage(line:sub(1, 1000):gsub('<[^>]+$', ''), player)
		end
	else
		tfm.exec.chatMessage(message:gsub('<[^>]+$', ''), player)
	end
end

local function capitalize(str)
	local first = string.sub(str, 1, 1)
	if first == "+" then
		return "+" .. string.upper(string.sub(str, 2, 2)) .. string.lower(string.sub(str, 3))
	else
		return string.upper(first) .. string.lower(string.sub(str, 2))
	end
end

local function migrateSubmode(onEvent, new_module, new_submode)
	if not module_name then return end

	local prefix = starting

	if prefix ~= "*#" and prefix ~= "@#" then
		prefix = room.name:sub(1, 3)
	end

	local pos = 1 + #prefix + #module_name
	local before = string.match(room.name, "^([^a-zA-Z]-)[a-z_]+", pos)
	local after = string.sub(room.name, pos + #before + #submode)
	local new_room

	if new_submode then
		new_room = "<rose>/room " .. prefix .. new_module .. before .. new_submode .. after
	else
		new_room = "<rose>/room " .. prefix .. new_module .. after
	end

	onEvent("NewPlayer", function(player)
		tfm.exec.chatMessage(new_room, player)
	end)

	onEvent("PlayerDataParsed", function(player)
		tfm.exec.chatMessage(new_room, player)
	end)
end

do
	local savePlayerData = system.savePlayerData
	system.savePlayerData = function(playerName, ...)
		if not playerName then return end
		if tostring(playerName):sub(1, 1) == '*' then return end
		return savePlayerData(playerName, ...)
	end
end

do
	room.moduleMaxPlayers = 50
	local setRoomMaxPlayers = tfm.exec.setRoomMaxPlayers
	function tfm.exec.setRoomMaxPlayers(maxPlayers)
		local ret = setRoomMaxPlayers(maxPlayers)
		room.moduleMaxPlayers = room.maxPlayers
		return ret
	end
end

{% require-package "translations" %}
{% require-package "global" %}

local function initialize_parkour() -- so it uses less space after building
	{% require-package "modes/parkour" %}

	if tfm_mode == "village" then
		{% require-package "modes/village" %}
	end

	if submode == "smol" then
		{% require-package "modes/smol" %}

	-- migrated modules
	elseif submode == "freezertag" then
		migrateSubmode(onEvent, "freezertag")
	elseif submode == "rocketlaunch" then
		migrateSubmode(onEvent, "freezertag", "rocketlaunch")
	elseif submode == "records" then
		migrateSubmode(onEvent, "records", "parkour")
	end

	eventGameStart()
end

if is_tribe then
	initialize_parkour()
else
	local pos
	if starting == "*#" then
		module_name = string.match(room.name, "^%*#([a-z]+)")
		pos = #module_name + 3
	elseif starting == "@#" then
		module_name = string.match(room.name, "^@#([a-z]+)")
		pos = #module_name + 3
	else
		module_name = string.match(room.name, "^[a-z][a-z]%-#([a-z]+)")
		pos = #module_name + 5
	end

	submode = string.match(room.name, "^[^a-zA-Z]-([a-z_]+)", pos)

	local nameLength = string.len(room.name)
	local control_chars = string.find(room.name, "%c")
	if nameLength > 45 or control_chars then 
		local password = generateRandomString(10)
		tfm.exec.setRoomPassword(password)
		TR.chat("room_name_length")
		return 
	end

	if starting == "@#" then
		{% require-package "modes/bots" %}
	else
		initialize_parkour()
	end
end

for player in next, room.playerList do
	eventNewPlayer(player, true)
end

initializingModule = false