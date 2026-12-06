-- File migration, built with: python builder.py --migrate 261206_npc_52
-- The npcs in file 52's format (body, when, action, message, items) from
-- scripts/file_npc.lua; file 51 isn't read or changed, so rooms on the
-- module before this keep their npcs: run it before the update.
{% require-package "tech/filemanager" %}
{% require-file "modes/parkour/filemanagers.lua" %}

local function saveFile(id, data)
  system.saveFile(filemanagers[tostring(id)]:dump(data), id)
end

function npc_52()
  {% require-file "scripts/file_npc.lua" %}
end

npc_52()
