-- Test sanctions in the sanction file's format (tech/filemanager/sanction.lua):
-- ts in seconds, duration in minutes, mod an index into mods
local concat, floor = table.concat, math.floor
local now = os.time()

-- every row between \1s, empty: "\1"
local function wrap(rows)
  return "\1" .. concat(rows, "\1") .. (#rows > 0 and "\1" or "")
end

-- 100 temp bans of 1 to 30 days
local temp = {}
for i=1, 100 do
  temp[i] = concat({
    i,
    floor((now + math.random(-100000, 10000)) / 1000),
    60 * 24 * math.random(1, 30),
    1,
    1,
  }, '\2')
end

-- a 1 minute ban that ended a minute ago
local data = {
  concat({
    5419276,
    floor((now - 2 * 60 * 1000) / 1000),
    1,
    1,
    1,
  }, '\2'),
}

saveFile(files.sanction, {
  sanction = {
    ts = now,
    mods = { 'Lays#1146' },
    legacy = wrap({}),
    perma = wrap({}),
    temp = wrap(temp),
    data = wrap(data),
    archived = floor((now - 730 * 24 * 60 * 60 * 1000) / 1000),
  },
})
