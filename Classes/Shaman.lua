-- AyaUI: shaman. Elemental, Enhancement and Restoration.
-- A spec's name with a number is ticked for that spec, at that place in line. The rest starts unticked at the end.
local ADDON, ns = ...

ns.CLASSES.SHAMAN = {
  name = "Shaman",
  specs = { "elemental", "enhancement", "restoration" },
  SPEC_NAMES = { elemental = "Elemental", enhancement = "Enhancement", restoration = "Restoration" },
  detect = function() return ns.TalentTree({ "elemental", "enhancement", "restoration" }) or "elemental" end,
  detectNote = "Automatic picks the talent tree with the most points, or Elemental while you have none.",
  healers = { restoration = true },        -- in Test mode their target is a friend, with heal timers on

  -- Cooldowns, by the first rank's ID. "extra" ones are only offered once you know them.
  COOLDOWNS = {
    { id = 8042, elemental = 1, enhancement = 2, restoration = 4 },  -- Earth Shock
    { id = 421, elemental = 2 },  -- Chain Lightning
    { id = 16166, elemental = 3, extra = true },  -- Lightning Mastery
    { id = 408341, elemental = 4, enhancement = 4 },  -- Fire Nova
    { id = 8177, elemental = 5, enhancement = 5, restoration = 5 },  -- Grounding Totem
    { id = 2484, elemental = 6, enhancement = 6, restoration = 6 },  -- Earthbind Totem
    { id = 5730, elemental = 7, enhancement = 7 },  -- Stoneclaw Totem
    { id = "trinket1", elemental = 8, enhancement = 8, restoration = 7 },
    { id = "trinket2", elemental = 9, enhancement = 9, restoration = 8 },
    { id = "mana", elemental = 10, restoration = 9 },
    { id = 17364, enhancement = 1, extra = true },  -- Stormstrike
    { id = 425336, enhancement = 3, extra = true },  -- Rage of the Farseer
    { id = 408521, restoration = 1, extra = true },  -- Riptide
    { id = 16188, restoration = 2, extra = true },  -- Nature's Swiftness
    { id = 16190, restoration = 3, extra = true },  -- Mana Tide Totem
    { id = 437009 },  -- Totemic Call
    { id = 20608 },  -- Reincarnation
    { id = "healing" },
    { id = "rune" },
    { id = "healthstone" },
  },

  -- Your debuffs on an enemy target or focus, with the ID of every rank.
  DEBUFFS = {
    { id = 8050, elemental = 1, enhancement = 2, restoration = 1, name = "Flame Shock", ids = { 8050, 8052, 8053, 10447, 10448, 29228 } },
    { id = 8056, elemental = 2, enhancement = 3, restoration = 2, name = "Frost Shock", ids = { 8056, 8058, 10472, 10473 } },
    { id = 3600, elemental = 3, enhancement = 5, restoration = 3, name = "Earthbind", ids = { 3600 } },
    { id = 17364, enhancement = 1, name = "Stormstrike", ids = { 17364 } },
    { id = 8034, enhancement = 4, name = "Frostbrand", ids = { 8034, 8037, 10458, 16352, 16353 } },
    { id = 1238289, name = "Earthbound", ids = { 1238289 } },
  },

  -- What you put on a friendly target or focus.
  HOTS = {
    { id = 408521, elemental = 1, enhancement = 1, restoration = 1, name = "Riptide", ids = { 408521, 1239242, 1239243 } },
    { id = 16177, elemental = 2, enhancement = 2, restoration = 2, name = "Ancestral Fortitude", ids = { 16177 } },
  },

  -- Buffs on you, from anyone.
  MINE = ns.WithOthers({
    { id = 16246, elemental = 1, name = "Clearcasting", ids = { 16246 } },
    { id = 16166, elemental = 2, name = "Lightning Mastery", ids = { 16166 } },
    { id = 324, elemental = 3, enhancement = 4, name = "Lightning Shield", ids = { 324, 325, 905, 945, 8134, 10431, 10432 } },
    { id = 408505, enhancement = 1, name = "Maelstrom Weapon", ids = { 408505 } },
    { id = 16257, enhancement = 2, name = "Flurry", ids = { 16257 } },
    { id = 425336, enhancement = 3, name = "Rage of the Farseer", ids = { 425336 } },
    { id = 16188, restoration = 1, name = "Nature's Swiftness", ids = { 16188 } },
    { id = 408510, restoration = 2, name = "Water Shield", ids = { 408510 } },
    { id = 16191, restoration = 3, name = "Mana Tide", ids = { 16191, 17355, 17360, 1325257 } },
    { id = 10060, restoration = 4, name = "Power Infusion", ids = { 10060 } },
  }),

  BARS = {
    { id = "health", on = true, name = "Health" },
    { id = "mana", on = true, name = "Mana" },
    { id = "swing", enhancement = 3, name = "Swing timers" },
  },
  COLORS = { { "Mana", "mana" }, { "Mana cost", "cost" }, { "Main hand", "swing" }, { "Off hand", "offhand" } },

  controlSamples = { 1238289, 853 },        -- Earthbound, Hammer of Justice
  controlText = "including your roots",

  -- what a spec's own settings start with
  start = {
    elemental = { cdPerColumn = 2, showFriend = false },
    enhancement = { cdPerColumn = 2, showFriend = false },
    restoration = { cdPerColumn = 2, showFriend = true },
  },
}
