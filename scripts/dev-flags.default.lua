-- Settings for dev builds (builder.py --dev), read by scripts/dev.lua and the module.
-- builder.py copies scripts/dev-flags.default.lua to dev-flags.lua (not tracked) when that's missing:
-- edit that one.
DEBUG = {
  -- Events: true on and false off whatever the date, nil by the date
  christmas = nil,
  halloween = nil,
  lemonade = nil,
  valentine = nil,

  -- Stats count with any number of players
  always_stats = true,
  -- Counted as playing on top of the real players: AFK and the stats need more than 4
  fake_players = 0,

  -- Room
  unique_players = 4, -- room.uniquePlayers, nil for the real count
  language = nil, -- every player's language, e.g. "tr"
  room_name = nil, -- e.g. "*#parkour444"

  -- Player data of players without data saved this session:
  -- "default" a player with data, "empty" a new player
  pdata = "default",

  -- A safe textarea over 2000 characters is an error, not cut
  text_errors = true,

  -- Prints
  print_pdata_loads = false,
  print_pdata_saves = false,
  print_file_loads = false,
  print_file_saves = false,
  print_ui = false, -- addImage, addTextArea and updateTextArea calls
  time_file_loads = false, -- every file load: the decode and the GameDataLoaded handlers
  time_file_saves = false, -- every file save: the encode
  time_events = nil, -- ms: every listener call that takes this long or longer (its own time, without the events it calls)
  print_pauses = true, -- where the runtime limit paused the module, and the paused cycle's listeners when it resumes
}
