-- What an interface shows each player (a layer), so an update only makes the
-- game calls for what changed.
-- Textareas have no background (the images are the background), so adding
-- one again can't cover an image.
layers = {}

function layers.new()
	return {texts = newSessionTable(), images = newSessionTable()}
end

-- adds, replaces or (text nil) removes a textarea.
-- Returns true when it sent it: a textarea sent again goes on top, over the
-- links of any added before it (see layers.raise).
function layers.setText(layer, player, id, text, x, y, width, height)
	local texts = layer.texts[player]
	if not texts then
		texts = {}
		layer.texts[player] = texts
	end
	if texts[id] == text then return end
	texts[id] = text
	if text then
		ui.addTextArea(id, text, player, x, y, width, height, 0, 0, 0, true)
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

-- sends a shown textarea again, so it's on top of those sent after it
function layers.raise(layer, player, id, x, y, width, height)
	local texts = layer.texts[player]
	local text = texts and texts[id]
	if text then
		ui.addTextArea(id, text, player, x, y, width, height, 0, 0, 0, true)
	end
end

-- adds, replaces or (image nil) removes the image of a slot.
-- center: anchored at its center.
-- scaleY: when it differs from scale.
-- shown: {image id, image, target, x, y, scale, rotation, scaleY}
function layers.setImage(layer, player, slot, image, target, x, y, scale, center, rotation, scaleY, alpha)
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
		tfm.exec.removeImage(old[1])
		images[slot] = nil
	end
	if image then
		local anchor = center and 0.5 or 0
		images[slot] = {
			tfm.exec.addImage(image, target, x, y, player, scale, scaleY, rotation or 0, alpha, anchor, anchor),
			image, target, x, y, scale, rotation, scaleY, alpha,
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
			tfm.exec.removeImage(image[1])
		end
		layer.images[player] = nil
	end
end
