-- AyaUI: warrior. Arms, Fury and Protection.
-- A spec's name with a number is ticked for that spec, at that place in line. The rest starts unticked at the end.
local ADDON, ns = ...

ns.CLASSES.WARRIOR = {
  name = "Warrior",
  specs = { "arms", "fury", "protection" },
  SPEC_NAMES = { arms = "Arms", fury = "Fury", protection = "Protection" },
  tanks = { protection = true },     -- for the threat colors
  detect = function() return ns.TalentTree({ "arms", "fury", "protection" }) or "arms" end,
  detectNote = "Automatic picks the talent tree with the most points, or Arms while you have none.",

  -- Cooldowns, by the first rank's ID. "extra" ones are only offered once you know them.
  COOLDOWNS = {
    { id = 12294, arms = 1, extra = true },  -- Mortal Strike
    { id = 7384, arms = 2 },  -- Overpower
    { id = 12292, arms = 3, extra = true },  -- Sweeping Strikes
    { id = 1310222, arms = 4, extra = true },  -- Spearing Strike
    { id = 1680, arms = 5, fury = 2 },  -- Whirlwind
    { id = 6552, arms = 6, fury = 6 },  -- Pummel
    { id = 100, arms = 7 },  -- Charge
    { id = 20252, arms = 8, fury = 7 },  -- Intercept
    { id = 18499, arms = 9, fury = 8 },  -- Berserker Rage
    { id = "trinket1", arms = 10, fury = 10, protection = 10 },
    { id = "trinket2", arms = 11, fury = 11, protection = 11 },
    { id = 23881, fury = 1, extra = true },  -- Bloodthirst
    { id = 12328, fury = 3, extra = true },  -- Death Wish
    { id = 1329555, fury = 4, extra = true },  -- Reckless Swings
    { id = 1719, fury = 5 },  -- Recklessness
    { id = 2687, fury = 9 },  -- Bloodrage
    { id = 23922, protection = 1, extra = true },  -- Shield Slam
    { id = 6572, protection = 2 },  -- Revenge
    { id = 2565, protection = 3 },  -- Shield Block
    { id = 72, protection = 4 },  -- Shield Bash
    { id = 12809, protection = 5, extra = true },  -- Concussion Blow
    { id = 355, protection = 6 },  -- Taunt
    { id = 12975, protection = 7, extra = true },  -- Last Stand
    { id = 871, protection = 8 },  -- Shield Wall
    { id = 676, protection = 9 },  -- Disarm
    { id = 402927 },  -- Victory Rush
    { id = 6343 },  -- Thunder Clap
    { id = 5246 },  -- Intimidating Shout
    { id = 20230 },  -- Retaliation
    { id = 1161 },  -- Challenging Shout
    { id = 694 },  -- Mocking Blow
    { id = 1464 },  -- Slam
    { id = "healing" },
    { id = "healthstone" },
  },

  -- Your debuffs on an enemy target or focus, with the ID of every rank.
  DEBUFFS = {
    { id = 12294, arms = 1, name = "Mortal Strike", ids = { 12294, 21551, 21552, 21553 } },
    { id = 772, arms = 2, name = "Rend", ids = { 772, 6546, 6547, 6548, 11572, 11573, 11574 } },
    { id = 1715, arms = 3, fury = 1, name = "Hamstring", ids = { 1715, 7372, 7373 } },
    { id = 7386, arms = 4, fury = 2, protection = 1, name = "Sunder Armor", ids = { 7386, 7405, 8380, 11596, 11597 } },
    { id = 12323, fury = 3, name = "Piercing Howl", ids = { 12323 } },
    { id = 6343, protection = 2, name = "Thunder Clap", ids = { 6343, 8198, 8204, 8205, 11580, 11581 } },
    { id = 1160, protection = 3, name = "Demoralizing Shout", ids = { 1160, 6190, 11554, 11555, 11556 } },
    { id = 676, protection = 4, name = "Disarm", ids = { 676 } },
    { id = 12809, protection = 5, name = "Concussion Blow", ids = { 12809 } },
    { id = 5246, name = "Intimidating Shout", ids = { 5246 } },
    { id = 694, name = "Mocking Blow", ids = { 694, 7400, 7402, 20559, 20560 } },
  },

  -- Buffs on you, from anyone.
  MINE = ns.WithOthers({
    { id = 1289681, arms = 1, name = "Overpower ready (Bloodthrill)", ids = { 1289681 } },
    { id = 12292, arms = 2, name = "Sweeping Strikes", ids = { 12292 } },
    { id = 18499, arms = 3, fury = 5, protection = 4, name = "Berserker Rage", ids = { 18499 } },
    { id = 1719, arms = 4, fury = 6, name = "Recklessness", ids = { 1719 } },
    { id = 20230, arms = 5, name = "Retaliation", ids = { 20230 } },
    { id = 12966, arms = 6, fury = 2, name = "Flurry", ids = { 12966 } },
    { id = 12880, fury = 1, name = "Enrage", ids = { 12880 } },
    { id = 12328, fury = 3, name = "Death Wish", ids = { 12328 } },
    { id = 1329555, fury = 4, name = "Reckless Swings", ids = { 1329555 } },
    { id = 2565, protection = 1, name = "Shield Block", ids = { 2565 } },
    { id = 12976, protection = 2, name = "Last Stand", ids = { 12976 } },
    { id = 871, protection = 3, name = "Shield Wall", ids = { 871 } },
    { id = 1323969, name = "Gore Drinker", ids = { 1323969 } },
    { id = 6673, name = "Battle Shout", ids = { 6673, 5242, 6192, 11549, 11550, 11551, 25289 } },
  }),

  BARS = {
    { id = "health", on = true, name = "Health" },
    { id = "power", on = true, name = "Rage" },
    { id = "swing", on = true, name = "Swing timers" },
  },
  COLORS = { { "Rage", "rage" }, { "Main hand", "swing" }, { "Off hand", "offhand" }, { "Ranged", "ranged" } },

  controlSamples = { 12809, 853 },        -- Concussion Blow, Hammer of Justice
  controlText = "including your stuns, Intimidating Shout and Disarm",

  -- what a spec's own settings start with
  start = {
    arms = { cdPerColumn = 2, showFriend = false },
    fury = { cdPerColumn = 2, showFriend = false },
    protection = { cdPerColumn = 2, showFriend = false },
  },
}
