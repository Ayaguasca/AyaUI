-- AyaUI: druid. Resto, Boomkin and Feral.
-- Every list has its own order and ticks for each spec: a spec's name gives the place in
-- line, and anything without one starts unticked at the end. "only" ones aren't offered to other specs.
local ADDON, ns = ...

local MOONFIRE = { 8921, 8924, 8925, 8926, 8927, 8928, 8929, 9833, 9834, 9835 }
local SWARM = { 5570, 24974, 24975, 24976, 24977 }
local REJUV = { 774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299 }
local REGROWTH = { 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 }
local GROWTH = { 408120, 1238214, 1238215 }
local TRANQ = { 740, 8918, 9862, 9863 }
local MOONKIN = 24858

ns.CLASSES.DRUID = {
  name = "Druid",
  specs = { "resto", "boomkin", "feral" },
  SPEC_NAMES = { resto = "Resto", boomkin = "Boomkin", feral = "Feral" },
  tankWithRage = true,                   -- in Bear Form, for the threat colors
  healers = { resto = true },            -- in Test mode their target is a friend, with heal timers on
  -- Moonkin Form is the last Balance talent, so knowing it means you're Boomkin.
  detect = function()
    if ns.KnownSpell(MOONKIN) then return "boomkin" end
    return ns.TalentTree({ "boomkin", "feral", "resto" }) == "feral" and "feral" or "resto"
  end,
  detectNote = "Automatic picks Boomkin when you know Moonkin Form, and Feral when most of your points are there.",

  -- Cooldowns, by the first rank's ID. "extra" ones are only offered once you know them.
  COOLDOWNS = {
    { id = 18562, resto = 1, extra = true },               -- Swiftmend
    { id = 17116, resto = 2, boomkin = 4, extra = true },  -- Nature's Swiftness
    { id = 22812, resto = 3, boomkin = 1, feral = 7 },                -- Barkskin
    { id = 29166, resto = 4, boomkin = 2, feral = 9 },                -- Innervate
    { id = 16689, resto = 5, boomkin = 3 },                -- Nature's Grasp
    { id = 740, resto = 6 },                               -- Tranquility
    { id = "trinket1", resto = 7, boomkin = 5, feral = 10 },
    { id = "trinket2", resto = 8, boomkin = 6, feral = 11 },
    { id = "mana", resto = 9, boomkin = 7 },
    { id = "healing" },
    { id = "rune" },
    { id = "healthstone" },
    { id = 20484 },                                        -- Rebirth
    { id = 20549, extra = true },                          -- War Stomp
    { id = 5211, feral = 5 },                                         -- Bash
    { id = 16979, feral = 4, extra = true },                          -- Feral Charge
    { id = 1850, feral = 6 },                                         -- Dash
    { id = 22842, feral = 8 },                             -- Frenzied Regeneration
    { id = 5217, feral = 1, only = "feral" },              -- Tiger's Fury
    { id = 407995, feral = 2, only = "feral", extra = true },   -- Primal Bite
    { id = 1322605, feral = 3, only = "feral", extra = true },  -- Shifting Power
    { id = 5229, only = "feral" },                         -- Enrage
    { id = 6795, only = "feral" },                         -- Growl
    { id = 8998, only = "feral" },                         -- Cower
    { id = 5209, only = "feral" },                         -- Challenging Roar
  },

  -- Your debuffs on an enemy target or focus, with the ID of every rank.
  DEBUFFS = {
    { id = 339, resto = 1, boomkin = 4, name = "Entangling Roots", ids = { 339, 1062, 5195, 5196, 9852, 9853,
      19975, 19974, 19973, 19972, 19971, 19970 } },        -- the second row is the root from Nature's Grasp
    { id = 2637, resto = 2, boomkin = 5, name = "Hibernate", ids = { 2637, 18657, 18658 } },
    { id = 770, resto = 3, boomkin = 3, feral = 5, name = "Faerie Fire", ids = { 770, 778, 9749, 9907 } },
    { id = 8921, resto = 4, boomkin = 1, name = "Moonfire", ids = MOONFIRE },
    { id = 5570, resto = 5, boomkin = 2, name = "Insect Swarm", ids = SWARM },
    { id = 5211, resto = 6, boomkin = 6, feral = 7, name = "Bash", ids = { 5211, 6798, 8983 } },
    { id = 16914, name = "Hurricane", ids = { 16914, 17401, 17402 } },
    { id = 1822, feral = 1, only = "feral", name = "Rake", ids = { 1822, 1823, 1824, 9904 } },
    { id = 1079, feral = 2, only = "feral", name = "Rip", ids = { 1079, 9492, 9493, 9752, 9894, 9896 } },
    { id = 1328617, feral = 3, only = "feral", name = "Lacerate", ids = { 1328617, 1328616, 414644, 1235826, 1235827 } },
    { id = 9007, feral = 4, only = "feral", name = "Pounce Bleed", ids = { 9007, 9824, 9826 } },
    { id = 9005, feral = 6, only = "feral", name = "Pounce", ids = { 9005, 9823, 9827 } },
    { id = 99, only = "feral", name = "Demoralizing Roar", ids = { 99, 1735, 9490, 9747, 9898 } },
  },

  -- Your heals over time on a friendly target or focus.
  HOTS = {
    { id = 774, resto = 1, boomkin = 1, feral = 1, name = "Rejuvenation", ids = REJUV },
    { id = 8936, resto = 2, boomkin = 2, feral = 2, name = "Regrowth", ids = REGROWTH },
    { id = 408120, resto = 3, boomkin = 3, name = "Wild Growth", ids = GROWTH },
    { id = 2893, resto = 4, boomkin = 4, name = "Abolish Poison", ids = { 2893 } },
    { id = 740, name = "Tranquility", ids = TRANQ },
  },

  -- Buffs on you, from anyone.
  MINE = ns.WithOthers({
    { id = 16870, resto = 1, boomkin = 1, feral = 1, name = "Clearcasting", ids = { 16870 } },
    { id = 17116, resto = 2, boomkin = 3, name = "Nature's Swiftness", ids = { 17116 } },
    { id = 16886, resto = 3, boomkin = 2, name = "Nature's Grace", ids = { 16886 } },
    { id = 22812, resto = 4, boomkin = 4, feral = 5, name = "Barkskin", ids = { 22812 } },
    { id = 29166, resto = 5, boomkin = 5, feral = 6, name = "Innervate", ids = { 29166 } },
    -- Mana Tide is on you while you're near the totem. It has no time of its own, so no countdown.
    { id = 16191, resto = 5.1, boomkin = 5.1, name = "Mana Tide", ids = { 16191, 17355, 17360, 1325257 } },
    { id = 10060, resto = 5.2, boomkin = 5.2, name = "Power Infusion", ids = { 10060 } },
    { id = 16689, resto = 6, boomkin = 6, name = "Nature's Grasp", ids = { 16689, 16810, 16811, 16812, 16813, 17329 } },
    { id = 5217, feral = 2, only = "feral", name = "Tiger's Fury", ids = { 5217 } },
    { id = 22842, feral = 3, only = "feral", name = "Frenzied Regeneration", ids = { 22842 } },
    { id = 1850, feral = 4, only = "feral", name = "Dash", ids = { 1850, 9821 } },
    { id = 5229, only = "feral", name = "Enrage", ids = { 5229 } },
  }),

  BARS = {
    { id = "eclipse", boomkin = 1, name = "Eclipse charges (Boomkin)" },
    { id = "health", resto = 1, boomkin = 2, feral = 1, name = "Health" },
    { id = "mana", resto = 2, boomkin = 3, feral = 4, name = "Mana" },
    { id = "power", feral = 2, name = "Energy or rage" },
    { id = "combo", feral = 3, name = "Combo points" },
  },
  -- Here the energy or rage bar and combo points only show while you're a cat or a bear.
  formBars = { resto = true, boomkin = true },
  COLORS = { { "Mana", "mana" }, { "Mana cost", "cost" }, { "Eclipse", "eclipse" },
    { "Energy", "energy" }, { "Rage", "rage" }, { "Combo points", "combo" }, { "Full combo", "full" } },

  -- The Eclipse buff that speeds up Starfire. Each charge is one stack. It has its own bar.
  hidden = { [408255] = true },
  controlSamples = { 339, 853 },         -- Entangling Roots, Hammer of Justice
  controlText = "including your roots, Hibernate and stuns",

  -- what a spec's own settings start with
  start = {
    resto = { cdPerColumn = 2, showFriend = true },
    boomkin = { cdPerColumn = 2, showFriend = false },
    feral = { cdPerColumn = 2, showFriend = false },
  },
}
