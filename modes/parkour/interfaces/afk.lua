AfkInterface = Interface.new(100, 50, 600, 300, true)
	:loadTemplate(WindowBackground)
	:addTextArea({
		x = 0, y = 0,
		width = 600, height = 300,
		alpha = 0,
		translation = "afk_popup"
	})
	-- a press closes it (game.lua's Keyboard listener)
	:onUpdate(function(self, player)
		moveKeys.bind(player)
	end)
	:onRemove(function(self, player)
		moveKeys.unbind(player)
	end)