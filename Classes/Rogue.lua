-- AyaUI: rogue. Taken over from Pockets HUD.
local ADDON, ns = ...

ns.CLASSES.ROGUE = {
  name = "Rogue",
  specs = { "assassination", "combat", "subtlety" },
  SPEC_NAMES = { assassination = "Assassination", combat = "Combat", subtlety = "Subtlety" },
  detect = function() return ns.TalentTree({ "assassination", "combat", "subtlety" }) or "combat" end,
  detectNote = "Automatic picks the talent tree with the most points, or Combat while you have none.",
  replaces = "PocketsHUD",               -- never two HUDs at once: AyaUI waits while this addon runs
  replacesName = "Pockets HUD",
  oldSettings = "PocketsHUDDB",
  ownLayout = true,                      -- a layout of its own instead of the shared one
  listOrder = true,                      -- unticked entries keep their place in the list

  -- Cooldowns, by the first rank's ID. "extra" ones are only offered once you know them. "on" is
  -- ticked for every spec, a spec's name just for that one.
  COOLDOWNS = {
    { id = 1766, on = true },    -- Kick
    { id = 1776, on = true },    -- Gouge
    { id = 408, on = true },     -- Kidney Shot
    { id = 2094, on = true },    -- Blind
    { id = 1856, on = true },    -- Vanish
    { id = 5277, on = true },    -- Evasion
    { id = 2983, on = true },    -- Sprint
    { id = 1725 },               -- Distract
    { id = 1966 },               -- Feint
    { id = 1784 },               -- Stealth
    { id = 14251, extra = true, combat = true },  -- Riposte
    { id = 14278, extra = true, subtlety = true },  -- Ghostly Strike
    { id = 13877, extra = true, combat = true },  -- Blade Flurry
    { id = 13750, extra = true, combat = true },  -- Adrenaline Rush
    { id = 14177, extra = true, assassination = true },  -- Cold Blood
    { id = 14185, extra = true, subtlety = true },  -- Preparation
    { id = 14183, extra = true, subtlety = true },  -- Premeditation
    { id = 1316709, extra = true, subtlety = true },  -- Death Mark
    { id = 7744, extra = true },   -- Will of the Forsaken
    { id = 20577, extra = true },  -- Cannibalize
    { id = 20572, extra = true },  -- Blood Fury
    { id = 20554, extra = true },  -- Berserking
    { id = "trinket1" },
    { id = "trinket2" },
    { id = "healing" },
    { id = "healthstone" },
    { id = "tea" },
  },

  -- Your debuffs on the target and focus, with the ID of every rank.
  DEBUFFS = {
    { id = 6770, on = true, name = "Sap", ids = { 6770, 2070, 11297 } },
    { id = 1833, on = true, name = "Cheap Shot", ids = { 1833 } },
    { id = 1776, on = true, name = "Gouge", ids = { 1776, 1777, 8629, 11285, 11286 } },
    { id = 408, on = true, name = "Kidney Shot", ids = { 408, 8643 } },
    { id = 2094, on = true, name = "Blind", ids = { 2094 } },
    { id = 703, name = "Garrote", ids = { 703, 8631, 8632, 8633, 11289, 11290 } },
    { id = 1943, name = "Rupture", ids = { 1943, 8639, 8640, 11273, 11274, 11275 } },
    { id = 8647, name = "Expose Armor", ids = { 8647, 8649, 8650, 11197, 11198 } },
    { id = 1316709, name = "Death Mark", ids = { 1316709, 1325756, 1325757, 1325758 } },
    { id = 16511, name = "Hemorrhage", ids = { 16511 } },
    { id = 3409, name = "Crippling Poison", ids = { 3409, 11201 } },
    { id = 2818, name = "Deadly Poison", ids = { 2818, 2819, 11353, 11354, 25349 } },
    { id = 5760, name = "Mind-numbing Poison", ids = { 5760, 8692, 11398 } },
    { id = 13218, name = "Wound Poison", ids = { 13218, 13222, 13223, 13224 } },
  },

  -- Buffs on you, from anyone. Slice and Dice has its own bar, so it starts unticked.
  MINE = ns.WithOthers({
    { id = 5277, on = true, name = "Evasion", ids = { 5277 } },
    { id = 2983, on = true, name = "Sprint", ids = { 2983, 8696, 11305 } },
    { id = 13750, on = true, name = "Adrenaline Rush", ids = { 13750 } },
    { id = 13877, on = true, name = "Blade Flurry", ids = { 13877 } },
    { id = 14177, on = true, name = "Cold Blood", ids = { 14177 } },
    { id = 1856, on = true, name = "Vanish", ids = { 1856, 1857, 11327, 11329 } },
    { id = 5171, name = "Slice and Dice", ids = { 5171, 6774 } },
  }),

  BARS = {
    { id = "health", on = true, name = "Health" },
    { id = "combo", on = true, name = "Combo points" },
    { id = "energy", on = true, name = "Energy" },
    { id = "snd", on = true, name = "Slice and Dice" },
    { id = "swing", on = true, name = "Swing timers" },
  },
  COLORS = {
    { "Energy", "energy" }, { "Combo points", "combo" }, { "Full combo", "full" }, { "Slice and Dice", "snd" },
    { "Main hand", "swing" }, { "Off hand", "offhand" }, { "Ranged", "ranged" },
  },

  sap = 6770,                            -- gets an icon on the boxes while you're stealthed
  controlSamples = { 408, 853 },         -- Kidney Shot, Hammer of Justice
  controlText = "including Kidney Shot, Gouge, Blind and Sap",

  -- where its own layout differs from the usual one
  layout = {
    y = -170, alwaysShow = false, healthH = 14, buffMax = 6, debuffSide = "Right",
    buffLine = true, debuffsUnder = true,
    pos = { cooldowns = { 0, 0 }, target = { 0, 0 }, focus = { 0, 0 }, tot = { 0, 0 }, focustot = { 0, 0 }, mine = { 0, 0 } },
  },
  start = {
    assassination = { cdPerColumn = 3, showFriend = false },
    combat = { cdPerColumn = 3, showFriend = false },
    subtlety = { cdPerColumn = 3, showFriend = false },
  },
}
