-- AyaUI: mage. Arcane, Fire and Frost.
-- A spec's name with a number is ticked for that spec, at that place in line. The rest starts unticked at the end.
local ADDON, ns = ...

ns.CLASSES.MAGE = {
  name = "Mage",
  specs = { "arcane", "fire", "frost" },
  SPEC_NAMES = { arcane = "Arcane", fire = "Fire", frost = "Frost" },
  detect = function() return ns.TalentTree({ "arcane", "fire", "frost" }) or "arcane" end,
  detectNote = "Automatic picks the talent tree with the most points, or Arcane while you have none.",

  -- Cooldowns, by the first rank's ID. "extra" ones are only offered once you know them.
  COOLDOWNS = {
    { id = 1326079, arcane = 1, extra = true },  -- Arcane Wrath
    { id = 12042, arcane = 2, extra = true },  -- Arcane Power
    { id = 12043, arcane = 3, extra = true },  -- Presence of Mind
    { id = 12051, arcane = 4, fire = 4, frost = 6 },  -- Evocation
    { id = 2139, arcane = 5, fire = 5, frost = 7 },  -- Counterspell
    { id = 1953, arcane = 6, fire = 6, frost = 8 },  -- Blink
    { id = 122, arcane = 7, fire = 7, frost = 9 },  -- Frost Nova
    { id = 2136, arcane = 8, fire = 1 },  -- Fire Blast
    { id = "trinket1", arcane = 9, fire = 9, frost = 10 },
    { id = "trinket2", arcane = 10, fire = 10, frost = 11 },
    { id = "mana", arcane = 11, fire = 11, frost = 12 },
    { id = 11129, fire = 2, extra = true },  -- Combustion
    { id = 11113, fire = 3, extra = true },  -- Blast Wave
    { id = 120, fire = 8, frost = 5 },  -- Cone of Cold
    { id = 1312002, frost = 1, extra = true },  -- Ice Lance
    { id = 11426, frost = 2, extra = true },  -- Ice Barrier
    { id = 11958, frost = 3, extra = true },  -- Ice Block
    { id = 12472, frost = 4, extra = true },  -- Cold Snap
    { id = 543 },  -- Fire Ward
    { id = 6143 },  -- Frost Ward
    { id = "healing" },
    { id = "rune" },
    { id = "healthstone" },
  },

  -- Your debuffs on an enemy target or focus, with the ID of every rank.
  DEBUFFS = {
    { id = 118, arcane = 1, fire = 4, frost = 6, name = "Polymorph", ids = { 118, 12824, 12825, 12826, 28270, 28271, 28272 } },
    { id = 122, arcane = 2, fire = 5, frost = 3, name = "Frost Nova", ids = { 122, 865, 6131, 10230 } },
    { id = 116, arcane = 3, frost = 1, name = "Frostbolt", ids = { 116, 205, 837, 7322, 8406, 8407, 8408, 10179, 10180, 10181, 25304 } },
    { id = 22959, fire = 1, name = "Fire Vulnerability", ids = { 22959 } },
    { id = 11366, fire = 2, name = "Pyroblast", ids = { 11366, 12505, 12522, 12523, 12524, 12525, 12526, 18809 } },
    { id = 133, fire = 3, name = "Fireball", ids = { 133, 143, 145, 3140, 8400, 8401, 8402, 10148, 10149, 10150, 10151, 25306 } },
    { id = 11113, fire = 6, name = "Blast Wave", ids = { 11113, 13018, 13019, 13020, 13021 } },
    { id = 12579, frost = 2, name = "Winter's Chill", ids = { 12579 } },
    { id = 12494, frost = 4, name = "Frostbite", ids = { 12494 } },
    { id = 120, frost = 5, name = "Cone of Cold", ids = { 120, 8492, 10159, 10160, 10161 } },
    { id = 12355, name = "Impact", ids = { 12355 } },
    { id = 2120, name = "Flamestrike", ids = { 2120, 2121, 8422, 8423, 10215, 10216 } },
    { id = 12484, name = "Improved Blizzard", ids = { 12484 } },
  },

  -- Buffs on you, from anyone.
  MINE = ns.WithOthers({
    { id = 12536, arcane = 1, fire = 1, frost = 4, name = "Clearcasting", ids = { 12536 } },
    { id = 1326083, arcane = 2, name = "Missile Barrage", ids = { 400589, 1326083 } },
    { id = 400573, arcane = 3, name = "Arcane Blast", ids = { 400573 } },
    { id = 12042, arcane = 4, name = "Arcane Power", ids = { 12042 } },
    { id = 12043, arcane = 5, name = "Presence of Mind", ids = { 12043 } },
    { id = 48108, fire = 2, name = "Hot Streak", ids = { 48108 } },
    { id = 400625, fire = 3, name = "Heating Up", ids = { 400625 } },
    { id = 28682, fire = 4, name = "Combustion", ids = { 11129, 28682 } },
    { id = 400669, frost = 1, name = "Fingers of Frost", ids = { 400669, 400670 } },
    { id = 11426, frost = 2, name = "Ice Barrier", ids = { 11426, 13031, 13032, 13033 } },
    { id = 11958, frost = 3, name = "Ice Block", ids = { 11958 } },
    { id = 1463, name = "Mana Shield", ids = { 1463, 8494, 8495, 10191, 10192, 10193 } },
    { id = 543, name = "Fire Ward", ids = { 543, 8457, 8458, 10223, 10225 } },
    { id = 6143, name = "Frost Ward", ids = { 6143, 8461, 8462, 10177, 28609 } },
    { id = 12051, name = "Evocation", ids = { 12051 } },
    { id = 16191, name = "Mana Tide", ids = { 16191, 17355, 17360, 1325257 } },
    { id = 10060, name = "Power Infusion", ids = { 10060 } },
  }),

  BARS = {
    { id = "health", on = true, name = "Health" },
    { id = "mana", on = true, name = "Mana" },
  },
  COLORS = { { "Mana", "mana" }, { "Mana cost", "cost" } },

  controlSamples = { 118, 853 },        -- Polymorph, Hammer of Justice
  controlText = "including Polymorph, Frost Nova and Counterspell",

  -- what a spec's own settings start with
  start = {
    arcane = { cdPerColumn = 2, showFriend = false },
    fire = { cdPerColumn = 2, showFriend = false },
    frost = { cdPerColumn = 2, showFriend = false },
  },
}
