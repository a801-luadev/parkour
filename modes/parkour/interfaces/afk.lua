-- Shown while a player is in AFK, until they press a movement key (game.lua).
-- Passive, so Esc and other windows leave it: closing it would leave them in AFK.
-- Hidden by closeAllInterfaces (ui.lua), drawn again by the Loop once no window is open.
do
	local X, Y = 140, 68 -- centered under the 25px top bar
	local BACKGROUND = "img@1a277389ced" -- 520x289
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
		.. "<a href='event:discord'>   </a>\t<a href='event:github'>   </a>"

	AfkInterface = Window.new(function(self, player)
		moveKeys.bind(player)
		layers.setImage(self.layer, player, 1, BACKGROUND, ":1", X, Y, 1)
		layers.setText(self.layer, player, ids.title, TR.get("afk_title", player), X + 15, Y + 20, 490, 40)
		layers.setText(self.layer, player, ids.text, TR.get("afk_popup", player), X + 20, Y + 76, 480, 145)
		layers.setText(self.layer, player, ids.links, links, X + 14, Y + 236, 500, 40)
	end, function(self, player)
		moveKeys.unbind(player)
	end)
	AfkInterface.passive = true
end
