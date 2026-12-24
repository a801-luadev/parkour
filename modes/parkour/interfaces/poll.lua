-- The map poll (ui.lua's current_poll): players rate the map once they've won it, and on a P42 poll map (or `!poll start cp`) each checkpoint they pass too.
-- A poll map's review is sent once, every page at once, as a poll_answer packet.
-- Staff with start_round_poll see the room's average stars, and `!poll see` opens it for them anytime.
do
	local X, Y = 220, 29 -- centered under the 25px top bar
	local BACKGROUND = "img@1a2a1229b3a" -- 360x367, the 15 grey stars drawn in
	local STAR = "img@1a2a122a080" -- 32x32, over a grey star
	local ICON = "img@1a2a122aa42" -- 26x26
	local STAR_X = {24, 94, 164, 233, 303}
	local STAR_Y = {127, 202, 277}
	-- a checkpoint's options, and the whole map's (checkpoint 0)
	local OPTIONS = {
		[true] = {"review_difficulty", "review_flow", "review_fairness"},
		[false] = {"review_fun", "review_creativity", "review_balance"},
	}
	local ids = {
		title = allocateId("textarea"), header = allocateId("textarea"), pages = allocateId("textarea"),
		stars = allocateId("textarea"), submit = allocateId("textarea"), links = allocateId("textarea"),
		icon = allocateId("textarea"),
	}
	local row_ids = {allocateId("textarea"), allocateId("textarea"), allocateId("textarea")}

	-- [player] = {
	--   [1] = the poll,
	--   passed = checkpoints passed,
	--   picks = {[checkpoint] = {stars, ...}},
	--   rated = pages with every row picked,
	--   seconds = the win's time,
	--   times = times.checkpoints[player] at the win,
	--   sent = the review was sent,
	--   page = the page shown,
	--   auto = the checkpoint the window opened on as it was passed, until the player turns a page or opens it,
	--   quiet = closed while auto: in a !poll start cp poll, a checkpoint passed shows only the button,
	--   held = dead owing the last checkpoint's stars, respawned once they're in,
	--   passing = killed by pollPassed, its death not come yet,
	--   carried = won but not sent when its map ended,
	-- }
	-- A review is of the room's poll, or carried from the last map's.
	-- It stays while the player is away, so who comes back can still vote, and only once.
	local reviews = {}
	-- the poll list's keys (pdata.lua's pollKeys), nil until the init file loads
	local poll_keys

	-- after maps.lua's listener, which sets maps.polls
	onEvent("GameDataLoaded", function(data)
		if data.map_polls then
			poll_keys = pdataFunctions.pollKeys(maps.polls)
		end
	end)

	-- who sent a poll map's review isn't asked again.
	-- A review with checkpoints adds what one without lacks, so poll41 holds back only those without.
	local function reviewedBefore(player, poll)
		local file = players_file[player]
		if not file then return false end
		local code = tonumber(string.sub(poll.map, 2))
		return file:pollReviewed("poll42", code) or poll.checkpoints == 0 and file:pollReviewed("poll41", code)
	end

	local function reviewOf(player)
		local review = reviews[player]
		if review and (review.carried or review[1] == current_poll) then
			return review
		end
		if not current_poll then return end
		review = {current_poll, passed = 0, picks = {}, rated = 0,
			sent = current_poll.auto and reviewedBefore(player, current_poll) or nil}
		-- the checkpoints passed before the poll started
		local done = times.checkpoints[player]
		if done then
			for checkpoint = 1, current_poll.checkpoints do
				if done[checkpoint] then
					review.passed = review.passed + 1
				end
			end
		end
		reviews[player] = review
		return review
	end

	-- pages are the checkpoints in order, then the whole map
	local function checkpointAt(review, page)
		return page <= review[1].checkpoints and page or 0
	end

	-- the whole map needs a win with every checkpoint passed
	local function canRate(player, review, checkpoint)
		if checkpoint ~= 0 then
			local done = review.times or times.checkpoints[player]
			return done ~= nil and done[checkpoint] ~= nil
		end
		return (review.carried or victory[player]) and review.passed == review[1].checkpoints
	end

	-- a poll map's poll: the last checkpoint passed needs its stars before the player goes on.
	-- The last of the map is the win.
	local function owes(player, review)
		if not review or review.carried or review.sent or review[1] ~= current_poll or not current_poll.auto
			or review.passed == 0 or review.passed == current_poll.checkpoints or victory[player] then
			return false
		end
		local picks = review.picks[review.passed]
		return not (picks and picks[1] and picks[2] and picks[3])
	end

	local function sendable(player, review)
		return not review.sent and review.rated > review[1].checkpoints and canRate(player, review, 0)
	end

	local texts = {rows = {[true] = {}, [false] = {}}, averages = {[true] = {}, [false] = {}}}
	do
		TR.style{
			review_checkpoint = "<font size='14' color='#CBE7EF'><b>",
			review_map = "<font size='14' color='#CBE7EF'><b>",
			review_rate_first = "<j>",
			review_no_stats = "<r>",
		}
		-- the option's name, its description under it; for staff the room's average after the name
		for checkpoint, options in next, OPTIONS do
			for index = 1, #options do
				local keys = {options[index], options[index] .. "_desc"}
				texts.rows[checkpoint][index] = TR.derive(keys, function(name, help)
					return "<textformat leading='2'><font size='12' color='#CBE7EF'><b>" .. name
						.. "</b></font>\n<font size='10' color='#94B0B7'>" .. help
				end)
				texts.averages[checkpoint][index] = TR.derive(keys, function(name, help)
					return "<textformat leading='2'><font size='12' color='#CBE7EF'><b>" .. string.gsub(name, "%%", "%%%%")
						.. "</b>  <font color='#FFD585'>%s</font></font>\n<font size='10' color='#94B0B7'>"
						.. string.gsub(help, "%%", "%%%%")
				end)
			end
		end
		-- the submit button, bright once every page has stars, else why it can't be sent
		local function on(text)
			return "<p align='center'><font size='12' color='#7FE5A5'><b>" .. text
		end
		local function off(text)
			return "<p align='center'><font size='12' color='#5E8C70'><b>" .. text
		end
		texts.submit = TR.derive("review_submit", on)
		texts.submit_off = TR.derive("review_submit", off)
		texts.sent = TR.derive("review_sent", off)
		texts.locked = TR.derive("review_locked", off)
		texts.locked_map = TR.derive("review_locked_map", off)
	end

	-- a link over each star (54px of the 70 between them), a line a row.
	-- 7 spaces at 22 are ~54px, and a line at 22 is ~27px, plus leading 48 makes the rows' 75.
	local star_links = {}
	for row = 1, 3 do
		local line = {}
		for star = 1, 5 do
			line[star] = "<a href='event:poll_star:" .. (5 * (row - 1) + star) .. "'>       </a>"
		end
		star_links[row] = table.concat(line, "\t")
	end
	star_links = "<textformat tabstops='[70,140,209,279]' leading='48'><font size='22'>" .. table.concat(star_links, "\n")
	-- the arrows (12-42 and 318-348) and submit (51-308) are 328-355 tall.
	-- 4 spaces at 22 are ~31px, 33 ~254px.
	local links_start = "<textformat tabstops='[39,306]'><font size='22'>"
	local send_link = "<a href='event:poll_send'>" .. string.rep(" ", 33) .. "</a>"

	-- the map's code centered on the window, then a link over the close box (326-348 x 12-34).
	-- The text starts at 12 and is left-aligned at its stop: a bold @ at 17 is ~16px, a digit ~11.
	-- 3 spaces at 22 are ~23px.
	local function titleText(code)
		return "<textformat tabstops='[" .. math.floor(168 - (5 + 11 * #code) / 2) .. ",314]'><font size='17' color='#FFD585'><b>\t"
			.. code .. "</b></font><font size='22'>\t<a href='event:poll_close'>   </a>"
	end

	local function average(poll, checkpoint, row)
		if poll.count == 0 then return "-" end
		return string.format("%.1f (%d)", poll.sums[checkpoint][row] / poll.count, poll.count)
	end

	-- page: a checkpoint's, or the whole map's after them.
	-- Without one, the checkpoint just passed, or the map once won.
	PollInterface = Window.new(function(self, player, page)
		local review = reviewOf(player)
		if not review then
			return self:remove(player)
		end
		local poll = review[1]
		local count = poll.checkpoints + 1
		if not page then
			local level = players_level[player]
			page = (review.carried or victory[player] or count == 1) and count or level and level > 1 and level - 1 or 1
		end
		page = math.max(1, math.min(count, page))
		review.page = page

		local checkpoint = checkpointAt(review, page)
		local picks = review.picks[checkpoint] or {}
		local rateable = canRate(player, review, checkpoint)

		local layer = self.layer
		layers.setImage(layer, player, "bg", BACKGROUND, ":1", X, Y, 1)
		for row = 1, 3 do
			for star = 1, 5 do
				layers.setImage(layer, player, 5 * (row - 1) + star, star <= (picks[row] or 0) and STAR or nil,
					":2", X + STAR_X[star], Y + STAR_Y[row], 1)
			end
		end

		if not poll.title then
			poll.title = titleText(poll.map)
		end
		-- wider than the text: a link past the edge goes to a line under it, out of sight
		layers.setText(layer, player, ids.title, poll.title, X + 10, Y + 6, 348, 32)
		local header
		if checkpoint == 0 then
			header = TR.get("review_map", player)
		else
			header = TR.get("review_checkpoint", player, checkpoint)
			-- a link to the checkpoint for who can use !cp: a winner, or anyone in review mode
			if not review.carried and (victory[player] or review_mode) then
				header = "<a href='event:poll_cp'>" .. header .. "</a>"
			end
		end
		layers.setText(layer, player, ids.header, header, X + 22, Y + 55, 220, 24)
		layers.setText(layer, player, ids.pages,
			count > 1 and "<p align='right'><font size='12' color='#94B0B7'><b>" .. page .. "/" .. count or nil,
			X + 235, Y + 57, 102, 22)

		local kind = checkpoint ~= 0
		local staff = perms[player] and perms[player].start_round_poll
		for row = 1, 3 do
			layers.setText(layer, player, row_ids[row],
				staff and TR.get(texts.averages[kind][row], player, average(poll, checkpoint, row)) or TR.get(texts.rows[kind][row], player),
				X + 22, Y + 89 + 75 * (row - 1), 316, 36)
		end
		layers.setText(layer, player, ids.stars, rateable and not review.sent and star_links or nil, X + 11, Y + 127, 340, 190)

		local ready = sendable(player, review)
		local label = review.sent and texts.sent
			or not rateable and (checkpoint == 0 and texts.locked_map or texts.locked)
			or ready and texts.submit or texts.submit_off
		local shown = layers.setText(layer, player, ids.submit, TR.get(label, player), X + 51, Y + 332, 257, 22)
		-- the arrows go round
		local links
		if count > 1 then
			links = links_start .. "<a href='event:poll_page:" .. ((page - 2) % count + 1) .. "'>    </a>\t"
				.. (ready and send_link or "")
				.. "\t<a href='event:poll_page:" .. (page % count + 1) .. "'>    </a>"
		elseif ready then
			links = links_start .. "\t" .. send_link
		end
		-- the label sent again would cover the links
		if not layers.setText(layer, player, ids.links, links, X + 10, Y + 325, 342, 32) and shown and links then
			layers.raise(layer, player, ids.links, X + 10, Y + 325, 342, 32)
		end
	end, function(self, player)
		local review = reviews[player]
		if review and review.auto then
			review.auto = nil
			review.quiet = true
		end
		if owes(player, review) then
			TR.chat("review_rate_first", player)
		end
	end)

	-- the button bottom right: passive, so Esc leaves it and powers fire while it's shown
	PollButton = Window.new(function(self, player)
		local review = reviews[player]
		if review and review.sent then
			return self:remove(player)
		end
		layers.setImage(self.layer, player, "icon", ICON, ":1", 766, 366, 1)
		layers.setText(self.layer, player, ids.icon,
			"<a href='event:poll_open'><font size='40'>  </font></a>", 764, 364, 30, 30)
	end)
	PollButton.passive = true

	-- a checkpoint passed, the first time this round (game.lua's PlayerBonusGrabbed)
	function pollPassed(player, checkpoint)
		local review = reviews[player]
		-- a carried review goes once the player plays on
		if review and review.carried then
			reviews[player] = nil
			PollInterface:remove(player)
			PollButton:remove(player)
		end
		if not current_poll or current_poll.checkpoints == 0 or not players_file[player] then return end
		local known = review and review[1] == current_poll
		review = reviewOf(player)
		if review.sent then return end
		-- a new review counts it with those passed before
		if known then
			review.passed = review.passed + 1
		end
		if review.quiet and not current_poll.auto then
			return PollButton:show(player)
		end
		-- a window the player opened moves to it, without closing on its stars
		if review.auto or not PollInterface.open[player] then
			review.auto = checkpoint
		end
		showPoll(player, checkpoint)
		-- the player waits dead for its stars, as banned
		if owes(player, review) then
			review.held = true
			review.passing = true
			killPlayer(player, true)
		end
	end

	-- a death (game.lua's PlayerDied): owing the last checkpoint's stars holds the respawn, the window on its page
	function pollHolds(player)
		local review = reviews[player]
		if not owes(player, review) then return false end
		-- pollPassed's kill: its window is open on the checkpoint already
		if review.passing then
			review.passing = nil
			return true
		end
		review.held = true
		review.auto = review.passed
		showPoll(player, review.passed)
		TR.chat("review_rate_first", player)
		return true
	end

	-- game.lua's PlayerRespawn and PlayerBonusGrabbed: who owes stars stays dead and grabs nothing
	function pollOwes(player)
		return owes(player, reviews[player])
	end

	-- review mode on (game.lua's !review): the poll map's poll goes on as a !poll start one, who waited respawns
	function pollReview()
		if not current_poll or not current_poll.auto then return end
		current_poll.auto = false
		for player, review in next, reviews do
			if review.held then
				review.held = nil
				if room.playerList[player] and not spec_mode[player] then
					tfm.exec.respawnPlayer(player)
				end
			end
		end
	end

	-- a win that counted (ui.lua's PlayerWon, which the Loop retries)
	function pollWon(player)
		local review = reviewOf(player)
		if review.seconds or review[1] ~= current_poll then return end
		review.seconds = (os.time() - (times.generated[player] or times.map_start)) / 1000
		-- kept for a review carried to the next map, which replaces times.checkpoints
		review.times = times.checkpoints[player]
		-- the whole map's page, unless the player is rating a page already
		if not review.sent and not PollInterface.open[player] then
			showPoll(player, current_poll.checkpoints + 1)
		end
	end

	-- the poll ends (ui.lua's endPoll): an automatic poll's review won but not sent stays for the next map
	function pollEnded()
		local dropped, count = {}, 0
		for player, review in next, reviews do
			if review.carried or review[1] ~= current_poll
				or not (current_poll.auto and review.seconds and not review.sent) then
				count = count + 1
				dropped[count] = player
			else
				review.carried = true
			end
		end
		local player
		for index = 1, count do
			player = dropped[index]
			reviews[player] = nil
			PollInterface:remove(player)
			PollButton:remove(player)
		end
	end

	-- a player's file loaded (ui.lua's PlayerDataParsed): the button while they can still vote
	function pollJoined(player)
		if poll_keys then
			players_file[player]:pollClean(poll_keys)
		end
		local review = reviews[player]
		-- a kill whose death never came, as they left
		if review then review.passing = nil end
		if review and review.carried or current_poll and (victory[player] or review and review[1] == current_poll) then
			if not reviewOf(player).sent then
				PollButton:show(player)
			end
		end
	end

	onClick("poll_open", function(player)
		toggleInterface(PollInterface, player)
		local review = reviews[player]
		if review and PollInterface.open[player] then
			review.auto = nil
		end
	end, {window = PollButton})

	onClick("poll_close", function(player)
		PollInterface:remove(player)
	end, {window = PollInterface})

	-- the page's checkpoint, as !cp (which checks who can)
	onClick("poll_cp", function(player)
		local review = reviewOf(player)
		local checkpoint = review and not review.carried and checkpointAt(review, review.page)
		if checkpoint and checkpoint > 0 then
			eventChatCommand(player, "cp " .. checkpoint)
		end
	end, {window = PollInterface})

	onClick("poll_page", function(player, page)
		local review = reviews[player]
		if review then
			review.auto = nil
		end
		PollInterface:update(player, page)
	end, {window = PollInterface, number = true, heavy = true})

	-- star: 5 a row, the rows in order.
	-- The page shown on passing a checkpoint closes once every row has stars, the last checkpoint's goes on to the map's.
	onClick("poll_star", function(player, star)
		if star < 1 or star > 15 then return end
		local review = reviewOf(player)
		local checkpoint = checkpointAt(review, review.page)
		if review.sent or not canRate(player, review, checkpoint) then return end

		local picks = review.picks[checkpoint]
		if not picks then
			picks = {}
			review.picks[checkpoint] = picks
		end
		local complete = picks[1] and picks[2] and picks[3]
		picks[math.ceil(star / 5)] = (star - 1) % 5 + 1
		if not complete and picks[1] and picks[2] and picks[3] then
			review.rated = review.rated + 1
			if review.held and checkpoint == review.passed then
				review.held = nil
				if not spec_mode[player] then
					tfm.exec.respawnPlayer(player)
				end
			end
			if review.auto == checkpoint then
				review.auto = nil
				if checkpoint ~= review[1].checkpoints then
					return PollInterface:remove(player)
				end
				return PollInterface:update(player, review.page + 1)
			end
		end
		PollInterface:update(player, review.page)
	end, {window = PollInterface, number = true})

	-- the whole map's stars and time, then each checkpoint's in order
	onClick("poll_send", function(player)
		local review = reviewOf(player)
		if not sendable(player, review) then return end
		local poll = review[1]
		-- an automatic poll's review goes to the bot, so only while stats count
		if poll.auto and not (count_stats and stats_enabled) then
			return TR.chat("review_no_stats", player)
		end
		review.sent = true

		local sums, picks = poll.sums
		poll.count = poll.count + 1
		for checkpoint = 0, poll.checkpoints do
			picks = review.picks[checkpoint]
			for row = 1, 3 do
				sums[checkpoint][row] = sums[checkpoint][row] + picks[row]
			end
		end

		local info, file = room.playerList[player], players_file[player]
		if poll.auto and info and info.id ~= 0 and file then
			local fields, ms = {}, review.times
			for checkpoint = 1, poll.checkpoints do
				picks = review.picks[checkpoint]
				fields[checkpoint + 1] = picks[1] .. "\001" .. picks[2] .. "\001" .. picks[3] .. "\001"
					.. math.floor(ms[checkpoint] / 1000 + 0.5)
			end
			picks = review.picks[0]
			fields[1] = picks[1] .. "\001" .. picks[2] .. "\001" .. picks[3] .. "\001" .. math.floor(review.seconds + 0.5)

			sendPacket("common", packets.rooms.poll_answer,
				info.id .. "\000" ..
				file.c .. "\000" ..
				poll.map .. "\000" ..
				table.concat(fields, "\000")
			)

			file:pollAdd(poll.checkpoints > 0 and "poll42" or "poll41", tonumber(string.sub(poll.map, 2)))
			savePlayerData(player)
		end

		PollButton:remove(player)
		PollInterface:update(player, review.page)
		-- staff watch the averages
		for viewer in next, PollInterface.open do
			if viewer ~= player and perms[viewer] and perms[viewer].start_round_poll then
				PollInterface:update(viewer, reviews[viewer] and reviews[viewer].page)
			end
		end
	end, {window = PollInterface})
end
