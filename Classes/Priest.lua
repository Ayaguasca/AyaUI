-- AyaUI: priest. Discipline, Holy and Shadow.
-- A spec's name with a number is ticked for that spec, at that place in line. The rest starts unticked at the end.
local ADDON, ns = ...

ns.CLASSES.PRIEST = {
  name = "Priest",
  specs = { "discipline", "holy", "shadow" },
  SPEC_NAMES = { discipline = "Discipline", holy = "Holy", shadow = "Shadow" },
  detect = function() return ns.TalentTree({ "discipline", "holy", "shadow" }) or "discipline" end,
  detectNote = "Automatic picks the talent tree with the most points, or Discipline while you have none.",
  healers = { discipline = true, holy = true },        -- in Test mode their target is a friend, with heal timers on

  -- Cooldowns, by the first rank's ID. "extra" ones are only offered once you know them.
  COOLDOWNS = {
    { id = 402174, discipline = 1, extra = true },  -- Penance
    { id = 10060, discipline = 2, extra = true },  -- Power Infusion
    { id = 14751, discipline = 3, holy = 3, shadow = 6, extra = true },  -- Inner Focus
    { id = 8122, discipline = 4, holy = 4, shadow = 7 },  -- Psychic Scream
    { id = 586, discipline = 5, holy = 5, shadow = 8 },  -- Fade
    { id = 6346, discipline = 6, holy = 6, extra = true },  -- Fear Ward
    { id = "trinket1", discipline = 7, holy = 7, shadow = 9 },
    { id = "trinket2", discipline = 8, holy = 8, shadow = 10 },
    { id = "mana", discipline = 9, holy = 9, shadow = 11 },
    { id = 401859, holy = 1, extra = true },  -- Prayer of Mending
    { id = 724, holy = 2, extra = true },  -- Lightwell
    { id = 8092, shadow = 1 },  -- Mind Blast
    { id = 401955, shadow = 2 },  -- Shadow Word: Death
    { id = 15286, shadow = 3, extra = true },  -- Vampiric Embrace
    { id = 15487, shadow = 4, extra = true },  -- Silence
    { id = 2944, shadow = 5, extra = true },  -- Devouring Plague
    { id = 13908, extra = true },  -- Desperate Prayer
    { id = 1277370, extra = true },  -- Divine Grace
    { id = 1277331, extra = true },  -- Chastise
    { id = 1277455, extra = true },  -- Confounding Flash
    { id = 1277462, extra = true },  -- Contingency Plan
    { id = 2651, extra = true },  -- Elune's Grace
    { id = 10797, extra = true },  -- Starshards
    { id = 13896, extra = true },  -- Feedback
    { id = 1277324, extra = true },  -- Dark Sacrifice
    { id = "healing" },
    { id = "rune" },
    { id = "healthstone" },
  },

  -- Your debuffs on an enemy target or focus, with the ID of every rank.
  DEBUFFS = {
    { id = 589, discipline = 1, holy = 1, shadow = 1, name = "Shadow Word: Pain", ids = { 589, 594, 970, 992, 2767, 10892, 10893, 10894 } },
    { id = 14914, discipline = 2, holy = 2, name = "Holy Fire", ids = { 14914, 15262, 15263, 15264, 15265, 15266, 15267, 15261 } },
    { id = 8122, discipline = 3, holy = 3, shadow = 7, name = "Psychic Scream", ids = { 8122, 8124, 10888, 10890 } },
    { id = 9484, discipline = 4, name = "Shackle Undead", ids = { 9484, 9485, 10955 } },
    { id = 1277331, holy = 4, name = "Chastise", ids = { 1277331, 1277332, 1277333, 1277334, 1277335 } },
    { id = 2944, shadow = 2, name = "Devouring Plague", ids = { 2944, 19276, 19277, 19278, 19279, 19280 } },
    { id = 15286, shadow = 3, name = "Vampiric Embrace", ids = { 15286 } },
    { id = 15258, shadow = 4, name = "Shadow Weaving", ids = { 15258 } },
    { id = 15407, shadow = 5, name = "Mind Flay", ids = { 15407, 17311, 17312, 17313, 17314, 18807 } },
    { id = 15487, shadow = 6, name = "Silence", ids = { 15487 } },
    { id = 9035, name = "Hex of Weakness", ids = { 9035, 19281, 19282, 19283, 19284, 19285 } },
    { id = 15269, name = "Blackout", ids = { 15269 } },
    { id = 605, name = "Mind Control", ids = { 605, 10911, 10912 } },
  },

  -- What you put on a friendly target or focus.
  HOTS = {
    { id = 17, discipline = 1, holy = 1, shadow = 1, name = "Power Word: Shield", ids = { 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 } },
    { id = 139, discipline = 2, holy = 2, shadow = 2, name = "Renew", ids = { 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 } },
    { id = 401859, discipline = 3, holy = 3, name = "Prayer of Mending", ids = { 401859, 1240826, 1240827, 401877 } },
    { id = 10060, discipline = 4, holy = 4, name = "Power Infusion", ids = { 10060 } },
    { id = 6346, discipline = 5, holy = 5, name = "Fear Ward", ids = { 6346 } },
    { id = 552, discipline = 6, holy = 6, name = "Abolish Disease", ids = { 552 } },
    { id = 1277462, discipline = 7, holy = 7, name = "Contingency Plan", ids = { 1277462, 1277634, 1277638, 1277639, 1277640 } },
  },

  -- Buffs on you, from anyone.
  MINE = ns.WithOthers({
    { id = 14751, discipline = 1, holy = 1, shadow = 2, name = "Inner Focus", ids = { 14751 } },
    { id = 27828, discipline = 2, holy = 2, shadow = 3, name = "Focused Casting", ids = { 27828 } },
    { id = 586, discipline = 3, holy = 3, shadow = 4, name = "Fade", ids = { 586, 9578, 9579, 9592, 10941, 10942 } },
    { id = 16191, discipline = 4, holy = 4, name = "Mana Tide", ids = { 16191, 17355, 17360, 1325257 } },
    { id = 10060, discipline = 5, holy = 5, name = "Power Infusion", ids = { 10060 } },
    { id = 15271, shadow = 1, name = "Spirit Tap", ids = { 15271 } },
    { id = 588, name = "Inner Fire", ids = { 588, 7128, 602, 1006, 10951, 10952 } },
    { id = 2651, name = "Elune's Grace", ids = { 2651 } },
  }),

  BARS = {
    { id = "health", on = true, name = "Health" },
    { id = "mana", on = true, name = "Mana" },
  },
  COLORS = { { "Mana", "mana" }, { "Mana cost", "cost" } },

  controlSamples = { 8122, 853 },        -- Psychic Scream, Hammer of Justice
  controlText = "including Psychic Scream, Silence and Shackle Undead",

  -- what a spec's own settings start with
  start = {
    discipline = { cdPerColumn = 2, showFriend = true },
    holy = { cdPerColumn = 2, showFriend = true },
    shadow = { cdPerColumn = 2, showFriend = false },
  },
}
