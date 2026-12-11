-- The keyboard the keybinds window draws: each key's place in the window
-- and its code.
-- A key is {x, width, label, code}, with the label and the code as
-- {QWERTY, AZERTY} where the layouts differ.
-- A key without a code is drawn dimmed and can't be picked: TFM sends
-- nothing for Enter, and RShift, AltGr and RCtrl send the left keys' codes.
-- Every code needs its char in pdata.lua's keys (keys.lua checks).
keyboard = {}

-- the rows' tops in the window, 22px tall boxes
keyboard.tops = {47, 73, 99, 124, 150, 176}

do
	-- xs: each key's left edge, as drawn (the gaps aren't all equal)
	local function row(xs, width, labels, codes)
		local keys = {}
		for index = 1, #labels do
			keys[index] = {xs[index], width, labels[index], codes[index]}
		end
		return keys
	end
	local function add(keys, key)
		keys[#keys + 1] = key
		return keys
	end
	local function after(keys, list)
		for index = 1, #list do
			keys[#keys + 1] = list[index]
		end
		return keys
	end

	keyboard.rows = {
		row({279, 309, 339, 368, 398, 428, 458, 488, 518, 547, 577, 607, 637, 667, 697, 726, 756}, 26,
			{"Esc", "F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12", "Ins", "Del", "Home", "End"},
			{27, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 45, 46, 36, 35}
		),
		add(row({279, 313, 347, 381, 414, 448, 482, 516, 550, 584, 617, 651, 685}, 30,
			{{"`", "²"}, "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", {"-", ")"}, "="},
			{{192, 222}, 49, 50, 51, 52, 53, 54, 55, 56, 57, 48, {189, 219}, 187}
		), {719, 63, "BACKSPACE", 8}),
		after({{279, 39, "Tab", 9}}, add(row({322, 356, 390, 424, 458, 492, 525, 559, 593, 627, 661, 695}, 30,
			{{"Q", "A"}, {"W", "Z"}, "E", "R", "T", "Y", "U", "I", "O", "P", {"[", "^"}, {"]", "$"}},
			{{81, 65}, {87, 90}, 69, 82, 84, 89, 85, 73, 79, 80, {219, 221}, {221, 186}}
		), {729, 53, "ENTER"})),
		after({{279, 59, "Caps Lock", 20}}, row({342, 376, 410, 444, 478, 512, 545, 579, 613, 647, 681, 715}, 30,
			{{"A", "Q"}, "S", "D", "F", "G", "H", "J", "K", "L", {";", "M"}, {"'", "ù"}, {"\\", "*"}},
			{{65, 81}, 83, 68, 70, 71, 72, 74, 75, 76, {186, 77}, {222, 192}, 220}
		)),
		add(after({{279, 43, "Shift", 16}}, row({326, 362, 399, 435, 472, 508, 545, 581, 618, 654, 691}, 33,
			{"<", {"Z", "W"}, "X", "C", "V", "B", "N", {"M", ","}, {",", ";"}, {".", ":"}, {"/", "!"}},
			{226, {90, 87}, 88, 67, 86, 66, 78, {77, 188}, {188, 190}, {190, 191}, {191, 223}}
		)), {727, 55, "RShift"}),
		{
			{279, 39, "Ctrl", 17}, {322, 35, "LWin", 91}, {361, 35, "Alt", 18},
			{400, 214, "SPACE", 32}, {618, 43, "AltGr"}, {665, 35, "RWin", 92},
			{704, 35, "OPT", 93}, {743, 39, "RCtrl"},
		},
	}

	-- a key's label or code on a layout (1 QWERTY, 2 AZERTY)
	function keyboard.pick(value, layout)
		if type(value) == "table" then return value[layout] end
		return value
	end

	-- name -> code (the defaults' names, either layout's label), and
	-- code -> its QWERTY label (AZERTY's where QWERTY has no key with it)
	keyboard.bindings = {}
	local bindings = keyboard.bindings
	local key, code, label
	for layout = 1, 2 do
		for r = 1, #keyboard.rows do
			for index = 1, #keyboard.rows[r] do
				key = keyboard.rows[r][index]
				code = keyboard.pick(key[4], layout)
				if code then
					label = keyboard.pick(key[3], layout)
					bindings[label] = bindings[label] or code
					bindings[code] = bindings[code] or label
				end
			end
		end
	end
end
