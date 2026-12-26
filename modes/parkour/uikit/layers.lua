-- What an interface shows each player (a layer), so an update only makes the
-- game calls for what changed.
-- Windows with art have textareas without a background (the images are the
-- background), so adding one again can't cover an image.
-- A window without art can give a textarea a background: it's the box, sent
-- before what goes over it.
layers = {}

do
	local map_layers = {}

	-- map: textareas on the map (not fixed), which scroll with it.
	-- A new map removes the map's images and textareas, so the layer forgets them.
	function layers.new(map)
		local layer = {texts = newSessionTable(), images = newSessionTable(), fixed = not map}
		if map then
			map_layers[#map_layers + 1] = layer
		end
		return layer
	end

	-- registered as uikit loads, so it runs before the NewGame listeners of
	-- the interfaces and events that draw on the new map
	onEvent("NewGame", function()
		local layer
		for index = 1, #map_layers do
			layer = map_layers[index]
			layer.texts = clearSessionTable(layer.texts)
			layer.images = clearSessionTable(layer.images)
		end
	end)
end

-- adds, replaces or (text nil) removes a textarea.
-- background, border, alpha: none by default, sent again only with a new text.
-- Returns true when it sent it: a textarea sent again goes on top, over the
-- links of any added before it (see layers.raise).
function layers.setText(layer, player, id, text, x, y, width, height, background, border, alpha)
	local texts = layer.texts[player]
	if not texts then
		texts = {}
		layer.texts[player] = texts
	end
	if texts[id] == text then return end
	texts[id] = text
	if text then
		ui.addTextArea(id, text, player, x, y, width, height, background or 0, border or 0, alpha or 0, layer.fixed)
	else
		ui.removeTextArea(id, player)
	end
	return true
end

-- setText for a text with outside data in it (names, room names, typed text).
-- It's kept as sent, so the same text again sends nothing.
function layers.setSafeText(layer, player, id, text, x, y, width, height)
	return layers.setText(layer, player, id, text and limitText(breakLinks(text), id), x, y, width, height)
end

-- replaces the text of a textarea every player who has it sees the same, in
-- one call for the room
function layers.setTextAll(layer, id, text)
	local changed
	for _, texts in next, layer.texts do
		if texts[id] and texts[id] ~= text then
			texts[id] = text
			changed = true
		end
	end
	if changed then
		ui.updateTextArea(id, text)
	end
end

-- sends a shown textarea again, so it's on top of those sent after it
function layers.raise(layer, player, id, x, y, width, height, background, border, alpha)
	local texts = layer.texts[player]
	local text = texts and texts[id]
	if text then
		ui.addTextArea(id, text, player, x, y, width, height, background or 0, border or 0, alpha or 0, layer.fixed)
	end
end

-- adds, replaces or (image nil) removes the image of a slot.
-- center: anchored at its center.
-- scaleY: when it differs from scale.
-- fadeIn: it fades in as it's added; fadeOut: out as it's replaced or removed.
-- shown: {image id, image, target, x, y, scale, rotation, scaleY, alpha, fadeOut}
function layers.setImage(layer, player, slot, image, target, x, y, scale, center, rotation, scaleY, alpha, fadeIn, fadeOut)
	local images = layer.images[player]
	if not images then
		images = {}
		layer.images[player] = images
	end
	scaleY = scaleY or scale
	alpha = alpha or 1
	local old = images[slot]
	if old then
		if old[2] == image and old[3] == target and old[4] == x and old[5] == y and old[6] == scale and old[7] == rotation and old[8] == scaleY and old[9] == alpha then
			return
		end
		tfm.exec.removeImage(old[1], old[10])
		images[slot] = nil
	end
	if image then
		local anchor = center and 0.5 or 0
		images[slot] = {
			tfm.exec.addImage(image, target, x, y, player, scale, scaleY, rotation or 0, alpha, anchor, anchor, fadeIn),
			image, target, x, y, scale, rotation, scaleY, alpha, fadeOut,
		}
	end
end

function layers.clear(layer, player)
	local texts, images = layer.texts[player], layer.images[player]
	if texts then
		for id in next, texts do
			ui.removeTextArea(id, player)
		end
		layer.texts[player] = nil
	end
	if images then
		for _, image in next, images do
			tfm.exec.removeImage(image[1], image[10])
		end
		layer.images[player] = nil
	end
end
