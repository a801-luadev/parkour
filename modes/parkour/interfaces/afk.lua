-- Shown while a player is in AFK (game.lua's afk_players), until they press a movement key.
-- Passive, so Esc leaves it.
-- Closed by closeAllInterfaces (ui.lua), shown again by the Loop once no window is open.
do
	local X, Y = 140, 68 -- centered under the 25px top bar
	local BACKGROUND = "1a2b364a9da.png" -- 520x289
	local ids = {title = allocateId("textarea"), text = allocateId("textarea"), links = allocateId("textarea")}

	TR.style{
		afk_title = function(text)
			return "<p align='center'><font size='22' color='#FFD585'><b>" .. text
		end,
		-- the first line tells them to move, the second is the reminders' heading, the rest the reminders
		afk_popup = function(text)
			local move, heading, reminders = string.match(text, "^([^\n]*)\n([^\n]*)\n?(.*)$")
			return "<p align='center'><font size='22'><b>" .. move
				.. "</b></font>\n\n<font size='16'><t><u>" .. heading
				.. "</u></t></font>\n<font size='14'><r>" .. reminders
		end,
	}

	-- the Discord and GitHub boxes start at x 16 and 60 (y 238-273)
	-- 3 spaces at 28 are ~30px and a line ~34px
	local links = "<textformat tabstops='[44]'><font size='28'>"
		.. "<a href='event:link:discord'>   </a>\t<a href='event:link:github'>   </a>"

	AfkInterface = Window.new(function(self, player)
		layers.setImage(self.layer, player, 1, BACKGROUND, ":1", X, Y, 1)
		layers.setText(self.layer, player, ids.title, TR.get("afk_title", player), X + 15, Y + 20, 490, 40)
		layers.setText(self.layer, player, ids.text, TR.get("afk_popup", player), X + 20, Y + 76, 480, 145)
		layers.setText(self.layer, player, ids.links, links, X + 14, Y + 236, 500, 40)
	end)
	AfkInterface.passive = true
end
