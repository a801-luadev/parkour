-- file 52's npcs (fields in modes/parkour/filemanagers.lua); migration
-- 261206_npc_52 writes them
local parkour_npc = {
  ["Tiger Potter"] = {
    body = "2524;549;212;0;8;0,0,18,24,0,0,0,5,10_ff8900+ff9216+c96af0+f0e16b,0,0,0",
    when = "always",
    action = "shop",
    message = "npc_sell_power",
    items = "power 3x100 coins 900",
  },
  ["Nettoork"] = {
    body = "1974;257;46;0;71;223,0,0,76,0,0,0,35,0,0,0,0",
    when = "always",
    action = "shop",
    message = "npc_sell_power",
    items = "power 4x100 coins 150",
  },
  ["Mckeydown"] = {
    body = "1684;527;348;0;222;225_e1e1e1+ffffff+a4a4a4,0,0,0,103_bfbfbf+a2a6ac+9a9a9a+afafaf+aeaeaf+9d9d9e+23262a+a3a39e+9b9a96,130_bdbdbd+c2c0c0+bdb9b6+b3b2b0+d4d4d4+c9c9c9+d6d6d6,0,110,0,0,0,0",
    when = "always",
    action = "shop",
    message = "npc_sell_power",
    items = "power 5x100 coins 450",
  },
  ["Tocutoeltuco"] = {
    body = "2256;381;325;0;1;0,0,0,0,0,0,0,0,0,0,0,0",
    when = "always",
    action = "shop",
    message = "npc_sell_power",
    items = "power 7x100 coins 1500",
  },
  ["Twitch"] = {
    body = "2218;120;425;1;1;240,0,0,0,0,65,0,83,1,0,0,0",
    when = "always",
    action = "chat",
    message = "halloween_npc_8-16",
    items = "",
  },
  ["Happy Deer"] = {
    body = "2677;692;480;1;1;251,0,0,0,0,0,0,0,0,0,0,0",
    when = "event christmas",
    action = "shop",
    message = "npc_sell_skin",
    items = "skin 3;skin 4;skin 5;skin 2007;skin 2008;skin 2009",
  },
  ["Head Deer"] = {
    body = "3033;699;480;0;1;41,0,0,0,0,0,0,0,0,0,0,0",
    when = "event christmas",
    action = "shop",
    message = "npc_sell_skin",
    items = "",
  },
  ["Santa"] = {
    body = "977;233;130;0;1;21,0,0,0,3,0,0,0,0,0,0,0",
    when = "event christmas",
    action = "shop",
    message = "christmas_badge",
    items = "badge 9.1 gifts 100",
  },
  ["Gravey"] = {
    body = "2856;720;212;0;110;12_f8a500+f8a500+f8a500+f8a500+f8a500+f8a500,0,18,24,0,0,0,5,68,0,0,0",
    when = "event lemonade",
    action = "shop",
    message = "npc_sell_skin",
    items = "skin 213;skin 214;skin 215",
  },
  ["Lemonade"] = {
    body = "1734;760;615;1;135;0,0,41,0,0,0,0,0,0,0,0,0",
    when = "event lemonade",
    action = "shop",
    message = "npc_sell_skin",
    items = "skin 2010;skin 2011;skin 2012;skin 2013",
  },
  ["Sunny"] = {
    body = "2242;381;509;0;229;0,0,18_0+0,0,123_ffebd3+494949+ffebd3+494949+ffebd3+ffebd3+494949+ffebd3,39_c0a17d+ffebd3+494949+494949,0,125,0,0,0,0",
    when = "event lemonade",
    action = "shop",
    message = "lemonade_badge",
    items = "badge 7.1 lemonade 40",
  },
  ["Vyntra the Venomous"] = {
    body = "2268;644;425;1;217;0,0,0,15_0+dced69+336423+336423+dced69+1f4b1d+558f2a+113110,105_113110+292045+336423+113110+1d192b+1d192b,103_558f2a+336423+1f4b1d+336423+1f4b1d+7bb634+336423+558f2a+1f4b1d+558f2a,77_1f4b1d+292045+336423+1d192b+2e2e2e+211917,149_1d192b,0,0,0,0",
    when = "event halloween",
    action = "shop",
    message = "npc_sell_skin",
    items = "skin 2001;skin 2002;skin 2003;skin 2004;skin 2005;skin 2006",
  },
  ["Lilra the Screech"] = {
    body = "2133;644;425;1;323;233_c272d5+c272d5+390747+390747+c272d5+c272d5,66_0+5d246d+0+e072ff+0,68_390747+c272d5+c272d5+390747+390747+390747+c272d5+390747,0,105_390747+390747+c272d5+c272d5+c272d5+c272d5,132_390747+c272d5,92_2f2a35+414141+c272d5+c272d5+c272d5+390747,72_414141+0,90_414141+390747+390747+390747+c272d5+c272d5,0,0,0",
    when = "event halloween",
    action = "shop",
    message = "npc_sell_skin",
    items = "skin 2014;skin 2015;skin 2016;skin 2017",
  },
  ["Mirvale Sigilbrew"] = {
    body = "3031;699;425;1;286;293_1B1B1B+282031+634C7E+4D3D5F+7A199C+AD5ECA+282031,0,113_252229+AD5ECA+252229+AD5ECA+252229+AD5ECA+252229,0,21_282031+1B1B1B+9A80B8+4D3D5F,132_252229+AD5ECA,41_7A199C+532563+26242D,150_252229,55_F99B3F+AD5ECA+E759F4+AE31DB+7A199C+9A80B8,0,0,9_4D3D5F+532563+1B1B1B",
    when = "event halloween",
    action = "shop",
    message = "halloween_npc_7",
    items = "badge 8.1 halloween_potion 50",
  },
}

saveFile(files.npc, {
  npc = parkour_npc,
})
