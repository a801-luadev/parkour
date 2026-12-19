-- The buttons top right (the buttons setting), each a link over its icon.
-- Passive, so Esc leaves it and powers fire while it's shown.
do
	-- right to left: icon, its x and y, the link's x and callback
	local buttons = {
		{"1713705576b.png", 772, 32, 767, "menu_options"},
		{"18b597a932a.png", 744, 32, 739, "menu_shop"},
		{"18c3b94e9a4.png", 714, 32, 709, "menu_quests"},
		{"17136ef539e.png", 684, 32, 679, "menu_powers"},
		{"17136f9eefd.png", 654, 32, 649, "menu_help"},
		{"img@1996c1e72c9", 629, 35, 624, "menu_report"},
	}
	for index = 1, #buttons do
		local button = buttons[index]
		button.id = allocateId("textarea")
		button.text = "<a href='event:" .. button[5] .. "'><font size='50'>  </font></a>"
	end

	GameInterface = Window.new(function(self, player)
		local layer = self.layer
		for index = 1, #buttons do
			local button = buttons[index]
			layers.setImage(layer, player, index, button[1], ":1", button[2], button[3], 1)
			layers.setText(layer, player, button.id, button.text, button[4], 32, 32, 30)
		end
	end)
	GameInterface.passive = true
end
