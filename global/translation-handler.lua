local player_langs = {}

-- the translations' functions, local to the build: event-handler.lua declares it, as it uses them first
TR = {}

do
	local community = tfm.get.room.community
	-- what is a key or a text TR.derive made
	function TR.get(what, who, ...)
		-- translations gives en for a language it lacks
		local lang = who and player_langs[who] or translations[community]
		local text
		if type(what) == "table" then
			text, what = what[lang], what.name
		else
			text = lang[what] or translations.en[what]
		end
		if not text then
			return "%" .. what .. "%"
		elseif select("#", ...) == 0 then
			return text
		end
		local done, result = pcall(string.format, text, ...)
		if not done then
			-- the key and who asked for it: the event's error has neither
			error(debug.traceback(what .. "," .. result))
		end
		return result
	end
end

-- a text made of fn(texts of from's keys) in every language
function TR.derive(from, fn)
	if type(from) ~= "table" then
		from = {from}
	end
	local made, texts = {name = table.concat(from, "+")}, {}
	for _, lang in next, translations do
		for index = 1, #from do
			texts[index] = lang[from[index]] or translations.en[from[index]]
			if not texts[index] then
				error("TR.derive: no " .. from[index])
			end
		end
		made[lang] = fn(table.unpack(texts, 1, #from))
	end
	return made
end

-- Changes keys in place, in every language: styles[key] is what the text starts with, {start, end},
-- or a function of the text. For a key only one place shows, or the same in every place.
function TR.style(styles)
	local styled = {} -- a language under two names is styled once
	for _, lang in next, translations do
		if not styled[lang] then
			styled[lang] = true
			for key, style in next, styles do
				if lang[key] then
					if type(style) == "function" then
						lang[key] = style(lang[key])
					elseif type(style) == "table" then
						lang[key] = style[1] .. lang[key] .. style[2]
					else
						lang[key] = style .. lang[key]
					end
				end
			end
		end
	end
end

do
	local chatMessage = tfm.exec.chatMessage
	function TR.chat(what, who, ...)
		if not who then
			for player in next, player_langs do
				TR.chat(what, player, ...)
			end
			return
		end
		local msg = TR.get(what, who, ...)
		local length = #msg

		while length > 1000 do
			chatMessage(string.sub(msg, 1, 1000), who)
			msg = string.sub(msg, 1001)
			length = length - 1000
		end
		if length > 0 then
			chatMessage(msg, who)
		end
	end
end

onEvent("NewPlayer", function(player)
	if room.debugLanguage then
		player_langs[player] = translations[room.debugLanguage]
	elseif room.playerList[player] then
		player_langs[player] = translations[room.playerList[player].community]
	else
		player_langs[player] = translations[room.community]
	end
end)

onEvent("PlayerLeft", function(player)
	player_langs[player] = nil
end)