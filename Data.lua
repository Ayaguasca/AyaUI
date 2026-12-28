-- AyaUI: what every class shares. Items, crowd control and other people's buffs on you.
local ADDON, ns = ...

ns.CLASSES = {}          -- one file per class in the Classes folder fills this in

-- Trinket slots, and kinds of items with the best one first. Anything you add yourself is
-- saved as "item:" and its ID.
ns.ITEMS = {
  trinket1 = { name = "Top trinket", slot = 13 },
  trinket2 = { name = "Bottom trinket", slot = 14 },
  mana = { name = "Mana potion", ids = { 13444, 18841, 13443, 18253, 6149, 3827, 3385, 2455 } },
  healing = { name = "Healing potion", ids = { 13446, 18839, 3928, 1710, 929, 858, 118 } },
  rune = { name = "Dark or Demonic Rune", ids = { 20520, 12662 } },
  healthstone = { name = "Healthstone", ids = { 19013, 19012, 9421, 19011, 19010, 5510, 19009, 19008, 5509,
    19007, 19006, 5511, 19005, 19004, 5512 } },
  tea = { name = "Thistle Tea", ids = { 7676 } },
}

-- Stuns, fears, polymorphs, roots and silences of every class. The game marks most of these as
-- crowd control itself; this list catches the ones it doesn't.
ns.CONTROL = {
  339, 1062, 5195, 5196, 9852, 9853, 19975, 19974, 19973, 19972, 19971, 19970,      -- Entangling Roots
  2637, 18657, 18658, 5211, 6798, 8983, 9005, 9823, 9827, 19675, 16922,             -- druid
  118, 12824, 12825, 12826, 28270, 28271, 28272, 18469, 12355,                      -- mage
  122, 865, 6131, 10230, 12494,                                                     -- Frost Nova, Frostbite
  5782, 6213, 6215, 5484, 17928, 6789, 17925, 17926, 6358, 24259, 710, 18647, 18093, 22703,   -- warlock
  8122, 8124, 10888, 10890, 15487, 15269, 605, 10911, 10912, 9484, 9485, 10955,     -- priest
  6770, 2070, 11297, 1776, 1777, 8629, 11285, 11286, 1833, 408, 8643, 2094, 18425,  -- rogue
  853, 5588, 5589, 10308, 20066, 20170, 2878, 5627, 10326,                          -- paladin
  3355, 14308, 14309, 19503, 19386, 24132, 24133, 24394, 1513, 14326, 14327,        -- hunter
  19410, 19229, 19306, 20909, 20910,
  7922, 20253, 20614, 20615, 12809, 5246, 20511, 5530, 12798, 23694, 18498, 676,    -- warrior
  1277331, 1277332, 1277333, 1277334, 1277335, 1277455, 1238289, 19185,             -- new in Forever: Chastise, Confounding Flash, Earthbound; Entrapment
  20549, 835, 13327, 4068, 19769,                                                   -- War Stomp and items
}
local control = {}
for _, id in ipairs(ns.CONTROL) do control[id] = true end
function ns.IsControl(id) return control[id] or false end

-- Heals and shields on you from anyone, with the ID of every rank. They follow the class's own
-- buffs in its list.
ns.FROM_OTHERS = {
  { id = 774, on = true, name = "Rejuvenation", ids = { 774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299 } },
  { id = 8936, on = true, name = "Regrowth", ids = { 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 } },
  { id = 408120, on = true, name = "Wild Growth", ids = { 408120, 1238214, 1238215 } },
  { id = 17, on = true, name = "Power Word: Shield", ids = { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 } },
  { id = 139, on = true, name = "Renew", ids = { 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 } },
  -- 401877 is the buff's own ID in Season of Discovery, in case Forever kept it
  { id = 401859, on = true, name = "Prayer of Mending", ids = { 401859, 1240826, 1240827, 401877 } },
  { id = 724, on = true, name = "Lightwell Renew", ids = { 7001, 27873, 27874 } },
  { id = 408521, on = true, name = "Riptide", ids = { 408521, 1239242, 1239243 } },
  { id = 1022, on = true, name = "Blessing of Protection", ids = { 1022, 5599, 10278 } },
  { id = 6940, on = true, name = "Blessing of Sacrifice", ids = { 6940, 20729 } },
  { id = 8178, on = true, name = "Grounding Totem", ids = { 8178 } },
  { id = 6346, name = "Fear Ward", ids = { 6346 } },
}

function ns.WithOthers(list)
  for _, e in ipairs(ns.FROM_OTHERS) do list[#list + 1] = e end
  return list
end

-- Racials with a cooldown, for every class. Only offered once you know them.
ns.RACIALS = {
  7744, 20577, 20572, 20554, 20549, 20594, 20600, 20589, 20580,   -- Will of the Forsaken, Cannibalize, Blood Fury,
  1299026, 1259718, 1259799, 1259812, 1259705, 1259686, 1259416,  -- Berserking, War Stomp, Stoneform, Perception,
}                                                                 -- Escape Artist, Shadowmeld, and the new ones
function ns.WithRacials(list)
  local have = {}
  for _, e in ipairs(list) do have[e.id] = true end
  for _, id in ipairs(ns.RACIALS) do
    if not have[id] then list[#list + 1] = { id = id, extra = true } end
  end
  return list
end
