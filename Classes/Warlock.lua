-- AyaUI: warlock. Affliction, Demonology and Destruction.
-- A spec's name with a number is ticked for that spec, at that place in line. The rest starts unticked at the end.
local ADDON, ns = ...

ns.CLASSES.WARLOCK = {
  name = "Warlock",
  specs = { "affliction", "demonology", "destruction" },
  SPEC_NAMES = { affliction = "Affliction", demonology = "Demonology", destruction = "Destruction" },
  detect = function() return ns.TalentTree({ "affliction", "demonology", "destruction" }) or "affliction" end,
  detectNote = "Automatic picks the talent tree with the most points, or Affliction while you have none.",

  -- Cooldowns, by the first rank's ID. "extra" ones are only offered once you know them.
  COOLDOWNS = {
    { id = 18288, affliction = 1, extra = true },  -- Amplify Curse
    { id = 6789, affliction = 2, demonology = 3, destruction = 4 },  -- Death Coil
    { id = 5484, affliction = 3, demonology = 4, destruction = 5 },  -- Howl of Terror
    { id = 603, affliction = 4 },  -- Bane of Doom
    { id = 6229, affliction = 5, demonology = 5, destruction = 6 },  -- Shadow Ward
    { id = "healthstone", affliction = 6, demonology = 6, destruction = 7 },
    { id = "trinket1", affliction = 7, demonology = 7, destruction = 8 },
    { id = "trinket2", affliction = 8, demonology = 8, destruction = 9 },
    { id = "mana", affliction = 9, demonology = 9, destruction = 10 },
    { id = 18708, demonology = 1, extra = true },  -- Fel Domination
    { id = 6353, demonology = 2, destruction = 3 },  -- Soul Fire
    { id = 1293817, destruction = 1, extra = true },  -- Conflagrate
    { id = 17877, destruction = 2, extra = true },  -- Shadowburn
    { id = 19244 },  -- Spell Lock
    { id = 1122 },  -- Inferno
    { id = 18540 },  -- Ritual of Doom
    { id = "healing" },
    { id = "rune" },
  },

  -- Your debuffs on an enemy target or focus, with the ID of every rank.
  DEBUFFS = {
    { id = 172, affliction = 1, demonology = 1, name = "Corruption", ids = { 172, 6222, 6223, 7648, 11671, 11672, 25311 } },
    { id = 980, affliction = 2, demonology = 3, name = "Bane of Agony", ids = { 980, 6217, 11711, 11712, 11713 } },
    { id = 18265, affliction = 3, name = "Siphon Life", ids = { 18265, 18879, 18880, 18881 } },
    { id = 1316697, affliction = 4, name = "Wrack", ids = { 1316697 } },
    { id = 348, affliction = 5, demonology = 2, destruction = 1, name = "Immolate", ids = { 348, 707, 1094, 2941, 11665, 11667, 11668, 25309 } },
    { id = 18223, affliction = 6, name = "Curse of Exhaustion", ids = { 18223 } },
    { id = 5782, affliction = 7, demonology = 5, destruction = 6, name = "Fear", ids = { 5782, 6213, 6215 } },
    { id = 440892, demonology = 4, destruction = 5, name = "Curse of the Elements", ids = { 440892, 1311676, 1311677, 1311680 } },
    { id = 1225228, destruction = 2, name = "Bane of Havoc", ids = { 1225228 } },
    { id = 17877, destruction = 3, name = "Shadowburn", ids = { 17877, 18867, 18868, 18869, 18870, 18871 } },
    { id = 17794, destruction = 4, name = "Shadow Vulnerability", ids = { 17794 } },
    { id = 603, name = "Bane of Doom", ids = { 603 } },
    { id = 702, name = "Curse of Weakness", ids = { 702, 1108, 6205, 7646, 11707, 11708 } },
    { id = 704, name = "Curse of Recklessness", ids = { 704, 7658, 7659, 11717 } },
    { id = 1714, name = "Curse of Tongues", ids = { 1714, 11719 } },
    { id = 1010, name = "Curse of Idiocy", ids = { 1010 } },
    { id = 5484, name = "Howl of Terror", ids = { 5484, 17928 } },
    { id = 6789, name = "Death Coil", ids = { 6789, 17925, 17926 } },
    { id = 710, name = "Banish", ids = { 710, 18647 } },
    { id = 6358, name = "Seduction", ids = { 6358 } },
  },

  -- Buffs on you, from anyone.
  MINE = ns.WithOthers({
    { id = 17941, affliction = 1, name = "Shadow Trance", ids = { 17941 } },
    { id = 18288, affliction = 2, name = "Amplify Curse", ids = { 18288 } },
    { id = 6229, affliction = 3, demonology = 3, destruction = 1, name = "Shadow Ward", ids = { 6229, 11739, 11740, 28610 } },
    { id = 440873, demonology = 1, name = "Decimation", ids = { 440873 } },
    { id = 18708, demonology = 2, destruction = 2, name = "Fel Domination", ids = { 18708 } },
    { id = 7812, name = "Sacrifice", ids = { 7812, 19438, 19440, 19441, 19442, 19443 } },
    { id = 16191, name = "Mana Tide", ids = { 16191, 17355, 17360, 1325257 } },
    { id = 10060, name = "Power Infusion", ids = { 10060 } },
  }),

  BARS = {
    { id = "health", on = true, name = "Health" },
    { id = "mana", on = true, name = "Mana" },
  },
  COLORS = { { "Mana", "mana" }, { "Mana cost", "cost" } },

  controlSamples = { 5782, 853 },        -- Fear, Hammer of Justice
  controlText = "including Fear, Death Coil and Howl of Terror",

  -- what a spec's own settings start with
  start = {
    affliction = { cdPerColumn = 2, showFriend = false },
    demonology = { cdPerColumn = 2, showFriend = false },
    destruction = { cdPerColumn = 2, showFriend = false },
  },
}
