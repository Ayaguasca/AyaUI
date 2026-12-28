-- AyaUI: hunter. Beast Mastery, Marksmanship and Survival.
-- A spec's name with a number is ticked for that spec, at that place in line. The rest starts unticked at the end.
local ADDON, ns = ...

ns.CLASSES.HUNTER = {
  name = "Hunter",
  specs = { "beast", "marksmanship", "survival" },
  SPEC_NAMES = { beast = "Beast Mastery", marksmanship = "Marksmanship", survival = "Survival" },
  detect = function() return ns.TalentTree({ "beast", "marksmanship", "survival" }) or "beast" end,
  detectNote = "Automatic picks the talent tree with the most points, or Beast Mastery while you have none.",

  -- Cooldowns, by the first rank's ID. "extra" ones are only offered once you know them.
  COOLDOWNS = {
    { id = 19434, beast = 1, marksmanship = 1, survival = 6 },  -- Aimed Shot
    { id = 2643, beast = 2, marksmanship = 3, survival = 7 },  -- Multi-Shot
    { id = 19574, beast = 3, extra = true },  -- Bestial Wrath
    { id = 19577, beast = 4, extra = true },  -- Intimidation
    { id = 1293241, beast = 5, extra = true },  -- Summon Hawk
    { id = 3045, beast = 6, marksmanship = 6 },  -- Rapid Fire
    { id = 5116, beast = 7, marksmanship = 7 },  -- Concussive Shot
    { id = 1499, beast = 8, marksmanship = 8, survival = 8 },  -- Freezing Trap
    { id = 5384, beast = 9, marksmanship = 9, survival = 10 },  -- Feign Death
    { id = "trinket1", beast = 10, marksmanship = 10, survival = 11 },
    { id = "trinket2", beast = 11, marksmanship = 11, survival = 12 },
    { id = 1310687, marksmanship = 2, extra = true },  -- Sniper Shot
    { id = 3044, marksmanship = 4 },  -- Arcane Shot
    { id = 19503, marksmanship = 5, extra = true },  -- Scatter Shot
    { id = 2973, survival = 1 },  -- Raptor Strike
    { id = 1495, survival = 2 },  -- Mongoose Bite
    { id = 19306, survival = 3, extra = true },  -- Counterattack
    { id = 1317257, survival = 4, extra = true },  -- Strider Kick
    { id = 19263, survival = 5, extra = true },  -- Deterrence
    { id = 13795, survival = 9 },  -- Immolation Trap
    { id = 13809 },  -- Frost Trap
    { id = 13813 },  -- Explosive Trap
    { id = 781 },  -- Disengage
    { id = 3034 },  -- Viper Sting
    { id = 1510 },  -- Volley
    { id = 1543 },  -- Flare
    { id = 1513 },  -- Scare Beast
    { id = 20736 },  -- Distracting Shot
    { id = 19801 },  -- Tranquilizing Shot
    { id = "mana" },
    { id = "healing" },
    { id = "rune" },
    { id = "healthstone" },
  },

  -- Your debuffs on an enemy target or focus, with the ID of every rank.
  DEBUFFS = {
    { id = 1130, beast = 1, marksmanship = 1, survival = 1, name = "Hunter's Mark", ids = { 1130, 14323, 14324, 14325 } },
    { id = 1978, beast = 2, marksmanship = 2, survival = 2, name = "Serpent Sting", ids = { 1978, 13549, 13550, 13551, 13552, 13553, 13554, 13555, 25295 } },
    { id = 5116, beast = 3, marksmanship = 4, name = "Concussive Shot", ids = { 5116 } },
    { id = 24394, beast = 4, name = "Intimidation", ids = { 24394 } },
    { id = 3355, beast = 5, marksmanship = 6, survival = 6, name = "Freezing Trap", ids = { 3355, 14308, 14309 } },
    { id = 3034, marksmanship = 3, name = "Viper Sting", ids = { 3034, 14279, 14280 } },
    { id = 19503, marksmanship = 5, name = "Scatter Shot", ids = { 19503 } },
    { id = 2974, survival = 3, name = "Wing Clip", ids = { 2974, 14267, 14268 } },
    { id = 1310536, survival = 4, name = "Lacerating Strikes", ids = { 1310536 } },
    { id = 19306, survival = 5, name = "Counterattack", ids = { 19306, 1242634, 20909, 20910 } },
    { id = 3043, name = "Scorpid Sting", ids = { 3043 } },
    { id = 13810, name = "Frost Trap", ids = { 13810 } },
    { id = 13797, name = "Immolation Trap", ids = { 13797, 14298, 14299, 14300, 14301 } },
    { id = 1513, name = "Scare Beast", ids = { 1513, 14326, 14327 } },
    { id = 19229, name = "Improved Wing Clip", ids = { 19229 } },
  },

  -- Buffs on you, from anyone.
  MINE = ns.WithOthers({
    { id = 3045, beast = 1, marksmanship = 1, survival = 4, name = "Rapid Fire", ids = { 3045 } },
    { id = 6150, beast = 2, marksmanship = 4, name = "Quick Shots", ids = { 6150 } },
    { id = 415407, marksmanship = 2, name = "Rapid Killing", ids = { 415407 } },
    { id = 1310687, marksmanship = 3, name = "Sniper Shot", ids = { 1310687, 1310785, 1310786 } },
    { id = 1310726, survival = 1, name = "Mongoose Bite ready (Expose Prey)", ids = { 1310726 } },
    { id = 19263, survival = 2, name = "Deterrence", ids = { 19263 } },
    { id = 1317257, survival = 3, name = "Strider Kick", ids = { 1317257 } },
    { id = 16191, name = "Mana Tide", ids = { 16191, 17355, 17360, 1325257 } },
    { id = 10060, name = "Power Infusion", ids = { 10060 } },
  }),

  BARS = {
    { id = "health", on = true, name = "Health" },
    { id = "mana", on = true, name = "Mana" },
    { id = "swing", on = true, name = "Swing timers" },
  },
  COLORS = { { "Mana", "mana" }, { "Mana cost", "cost" }, { "Main hand", "swing" }, { "Off hand", "offhand" }, { "Ranged", "ranged" } },

  controlSamples = { 3355, 853 },        -- Freezing Trap, Hammer of Justice
  controlText = "including your Freezing Trap, Scatter Shot and stuns",

  -- what a spec's own settings start with
  start = {
    beast = { cdPerColumn = 2, showFriend = false },
    marksmanship = { cdPerColumn = 2, showFriend = false },
    survival = { cdPerColumn = 2, showFriend = false },
  },
}
