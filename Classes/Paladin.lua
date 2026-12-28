-- AyaUI: paladin. Holy, Protection and Retribution.
-- A spec's name with a number is ticked for that spec, at that place in line. The rest starts unticked at the end.
local ADDON, ns = ...

ns.CLASSES.PALADIN = {
  name = "Paladin",
  specs = { "holy", "protection", "retribution" },
  SPEC_NAMES = { holy = "Holy", protection = "Protection", retribution = "Retribution" },
  tanks = { protection = true },     -- for the threat colors
  detect = function() return ns.TalentTree({ "holy", "protection", "retribution" }) or "holy" end,
  detectNote = "Automatic picks the talent tree with the most points, or Holy while you have none.",
  healers = { holy = true },        -- in Test mode their target is a friend, with heal timers on

  -- Cooldowns, by the first rank's ID. "extra" ones are only offered once you know them.
  COOLDOWNS = {
    { id = 1311606, holy = 1, extra = true },  -- Holy Shock
    { id = 1310911, holy = 2, extra = true },  -- Light's Vigil
    { id = 20216, holy = 3, extra = true },  -- Divine Favor
    { id = 20271, holy = 4, protection = 1, retribution = 1 },  -- Judgement
    { id = 633, holy = 5, protection = 8, retribution = 8 },  -- Lay on Hands
    { id = 1022, holy = 6 },  -- Blessing of Protection
    { id = 642, holy = 7, protection = 9, retribution = 9 },  -- Divine Shield
    { id = 853, holy = 8, protection = 7, retribution = 7 },  -- Hammer of Justice
    { id = "trinket1", holy = 9, protection = 10, retribution = 10 },
    { id = "trinket2", holy = 10, protection = 11, retribution = 11 },
    { id = "mana", holy = 11 },
    { id = 20925, protection = 2, extra = true },  -- Holy Shield
    { id = 26573, protection = 3, retribution = 6 },  -- Consecration
    { id = 679, protection = 4, retribution = 2 },  -- Holy Strike
    { id = 1311015, protection = 5, extra = true },  -- Templar's Bulwark
    { id = 1310994, protection = 6, extra = true },  -- Swift Judgement
    { id = 20066, retribution = 3, extra = true },  -- Repentance
    { id = 24275, retribution = 4 },  -- Hammer of Wrath
    { id = 879, retribution = 5 },  -- Exorcism
    { id = 1044 },  -- Blessing of Freedom
    { id = 498 },  -- Divine Protection
    { id = 2812 },  -- Holy Wrath
    { id = 2878 },  -- Turn Undead
    { id = 19752 },  -- Divine Intervention
    { id = "healing" },
    { id = "rune" },
    { id = "healthstone" },
  },

  -- Your debuffs on an enemy target or focus, with the ID of every rank.
  DEBUFFS = {
    { id = 853, holy = 1, protection = 1, retribution = 1, name = "Hammer of Justice", ids = { 853, 5588, 5589, 10308 } },
    { id = 20185, holy = 2, protection = 2, name = "Judgement of Light", ids = { 20185, 20344, 20345, 20346 } },
    { id = 20186, holy = 3, protection = 3, retribution = 4, name = "Judgement of Wisdom", ids = { 20186, 20354, 20355 } },
    { id = 20184, protection = 4, name = "Judgement of Justice", ids = { 20184 } },
    { id = 20066, retribution = 2, name = "Repentance", ids = { 20066 } },
    { id = 21183, retribution = 3, name = "Judgement of the Crusader", ids = { 21183, 20188, 20300, 20301, 20302, 20303 } },
    { id = 67, name = "Vindication", ids = { 67 } },
    { id = 2878, name = "Turn Undead", ids = { 2878, 5627, 10326 } },
  },

  -- What you put on a friendly target or focus.
  HOTS = {
    { id = 1310909, holy = 1, protection = 1, retribution = 1, name = "Light's Vigil", ids = { 1310909, 1310910, 1311593, 1311594, 1311597, 1311599 } },
    { id = 1044, holy = 2, protection = 2, retribution = 2, name = "Blessing of Freedom", ids = { 1044 } },
    { id = 1022, holy = 3, name = "Blessing of Protection", ids = { 1022, 5599, 10278 } },
    { id = 6940, holy = 4, name = "Blessing of Sacrifice", ids = { 6940, 20729 } },
  },

  -- Buffs on you, from anyone.
  MINE = ns.WithOthers({
    { id = 437063, holy = 1, name = "Infusion of Light", ids = { 53672, 437063 } },
    { id = 20216, holy = 2, name = "Divine Favor", ids = { 20216 } },
    { id = 20165, holy = 3, protection = 6, retribution = 5, name = "Seal of Light", ids = { 20165, 20347, 20348, 20349 } },
    { id = 20166, holy = 4, protection = 7, retribution = 6, name = "Seal of Wisdom", ids = { 20166, 20356, 20357 } },
    { id = 16191, holy = 5, name = "Mana Tide", ids = { 16191, 17355, 17360, 1325257 } },
    { id = 10060, holy = 6, name = "Power Infusion", ids = { 10060 } },
    { id = 20925, protection = 1, name = "Holy Shield", ids = { 20925, 20927, 20928, 1239570 } },
    { id = 20128, protection = 2, name = "Redoubt", ids = { 20128 } },
    { id = 1311015, protection = 3, name = "Templar's Bulwark", ids = { 1311015 } },
    { id = 20163, protection = 4, name = "Seal of Fury", ids = { 20163, 1311649, 1311656, 20419, 20421, 20422, 20423 } },
    { id = 20154, protection = 5, retribution = 3, name = "Seal of Righteousness", ids = { 20154, 21084, 20287, 20288, 20289, 20290, 20291, 20292, 20293 } },
    { id = 20050, retribution = 1, name = "Vengeance", ids = { 20050 } },
    { id = 20375, retribution = 2, name = "Seal of Command", ids = { 20375, 20915, 20918, 20919, 20920 } },
    { id = 21082, retribution = 4, name = "Seal of the Crusader", ids = { 21082, 20162, 20305, 20306, 20307, 20308 } },
    { id = 20164, name = "Seal of Justice", ids = { 20164 } },
    { id = 642, name = "Divine Shield", ids = { 642, 1020 } },
    { id = 498, name = "Divine Protection", ids = { 498, 5573 } },
    { id = 1044, name = "Blessing of Freedom", ids = { 1044 } },
  }),

  BARS = {
    { id = "health", on = true, name = "Health" },
    { id = "mana", on = true, name = "Mana" },
    { id = "swing", protection = 3, retribution = 3, name = "Swing timers" },
  },
  COLORS = { { "Mana", "mana" }, { "Mana cost", "cost" }, { "Main hand", "swing" }, { "Off hand", "offhand" } },

  controlSamples = { 853, 408 },        -- Hammer of Justice, Kidney Shot
  controlText = "including Hammer of Justice and Repentance",

  -- what a spec's own settings start with
  start = {
    holy = { cdPerColumn = 2, showFriend = true },
    protection = { cdPerColumn = 2, showFriend = false },
    retribution = { cdPerColumn = 2, showFriend = false },
  },
}
