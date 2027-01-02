-- AyaUI: where the settings live.
--
-- A layout is everything general: places, sizes, opacity, colors, fonts. There's one that all
-- classes share, and a class or a spec can have one of its own. A spec also has its own lists
-- (bars, cooldowns, debuffs, buffs) and how its cooldown icons are arranged.
--
-- AyaUIProfiles is saved for the whole account. AyaUIChar only says whether AyaUI is on for this
-- character, and which spec was picked by hand. AyaUIDB is what AyaUI 0.7 saved for the druid: it's
-- read once and never changed, so going back to that version still works.
local ADDON, ns = ...

local DEFAULTS = {
  point = "CENTER", relPoint = "CENTER", x = 0, y = -100,
  scale = 1,
  alwaysShow = true, healthWarn = true, manaCost = true,
  width = 180, healthH = 20, gap = 3,
  eclipseH = 8, manaH = 14, comboH = 8, energyH = 14, powerH = 14, swingH = 3, sndH = 10,
  boxWidth = 150, boxH = 14, castH = 10, boxGap = 10, classColors = true,
  threat = true,                        -- mobs and bosses: health colored by threat, in a group
  barText = "Number and percent", boxText = "Number and percent",
  nameAbove = true,                     -- level and name on a line above the health bar, or inside it
  boxPower = true, boxPowerH = 10,      -- their mana, energy or rage, under their health
  combatIcon = true, sapIcon = true,    -- crossed swords while they're in combat; Sap while you're stealthed
  castBelow = true,                     -- health, then timers and buffs, then the cast bar
  texture = "Flat", border = "Thin", font = "Game font", textSize = 11,
  colors = {
    health = { 0.20, 0.65, 0.25 }, mana = { 0.18, 0.40, 0.85 }, cost = { 0.70, 0.85, 1.00 }, eclipse = { 0.50, 0.60, 1.00 },
    combo = { 0.85, 0.65, 0.15 }, full = { 0.90, 0.12, 0.12 }, energy = { 0.45, 0.25, 0.80 }, snd = { 0.95, 0.55, 0.15 },
    rage = { 0.80, 0.25, 0.10 }, swing = { 0.90, 0.90, 0.90 }, offhand = { 0.60, 0.60, 0.60 }, ranged = { 0.30, 0.70, 0.95 },
    cast = { 0.90, 0.60, 0.10 }, noKick = { 0.45, 0.45, 0.45 },
    enemy = { 0.70, 0.18, 0.15 }, friend = { 0.20, 0.55, 0.25 },       -- health in the target and focus boxes
  },
  cdSize = 22, cdAlways = false, cdFlash = true,
  debuffSize = 20, debuffSide = "Below",
  totOn = true,
  barAlpha = 1, textAlpha = 1, totalAlpha = 1, healthSolid = true,
  barOwn = {},                          -- bars with an opacity of their own: id = { barAlpha, textAlpha }
  healthSolidAt = 0.30,                 -- fully solid from this much health down; fades in over the 0.20 above
  cdOwn = false,                        -- cooldowns in a spot of their own, or beside your bars
  controlOn = true, controlSize = 26,
  debuffsUnder = false,                 -- timers on the right: under the control icons, or control above the box
  buffs = true, buffMagic = true, buffShort = true, buffSize = 18, buffMax = 3,
  buffLine = false,                     -- enemy buffs on a line of their own, or sharing one with your timers
  mineOn = true, mineSize = 20, mineOther = true,
  harmOn = true, harmMax = 4, harmKind = "All",      -- debuffs on you
  pos = { cooldowns = { 0, 0 }, target = { 0, 50 }, focus = { 0, 50 }, tot = { 0, 0 }, focustot = { 0, 0 }, mine = { 0, 0 }, harm = { 0, 0 } },
}
ns.DEFAULTS = DEFAULTS

-- How far each number may go, for the sliders and for codes from someone else.
local LIMITS = {
  scale = { 0.5, 2 }, width = { 100, 400 }, healthH = { 6, 40 }, gap = { 0, 12 },
  manaH = { 6, 40 }, eclipseH = { 4, 30 }, comboH = { 4, 30 }, energyH = { 6, 40 }, powerH = { 6, 40 }, swingH = { 1, 20 }, sndH = { 6, 30 },
  boxWidth = { 80, 300 }, boxH = { 8, 40 }, boxPowerH = { 6, 30 }, castH = { 6, 30 }, boxGap = { 0, 80 }, textSize = { 8, 20 },
  cdSize = { 12, 60 }, debuffSize = { 12, 60 }, controlSize = { 12, 60 }, mineSize = { 12, 60 }, buffSize = { 10, 40 },
  buffMax = { 1, 12 }, harmMax = { 1, 8 }, barAlpha = { 0, 1 }, textAlpha = { 0, 1 }, totalAlpha = { 0.1, 1 }, healthSolidAt = { 0.1, 0.8 },
}
ns.LIMITS = LIMITS

local LISTS = { bars = "BARS", cooldowns = "COOLDOWNS", debuffs = "DEBUFFS", hots = "HOTS", mine = "MINE" }

-- What belongs to a spec. The rest is layout.
local START = { threatRole = "Automatic", hotsOn = false, showFriend = false, cdPerColumn = 2, cdIsOwn = false }
local ARRANGE = { cdPerColumn = "number", cdVertical = "boolean", cdLines = "number",
  cdOtherPer = "number", cdOtherVertical = "boolean", cdOtherLines = "number", cdIsOwn = "boolean" }
local SPEC_KEYS = { threatRole = true, hotsOn = true, showFriend = true }
for key in pairs(LISTS) do SPEC_KEYS[key] = true end
for key in pairs(ARRANGE) do SPEC_KEYS[key] = true end

local account, class, set, layout

---------------------------------------------------------------------------
-- Tables
---------------------------------------------------------------------------
local function Copy(v)
  if type(v) ~= "table" then return v end
  local t = {}
  for k, x in pairs(v) do t[k] = Copy(x) end
  return t
end
ns.Copy = Copy

local function Fill(t, defaults)
  for k, v in pairs(defaults) do
    if t[k] == nil then t[k] = Copy(v) elseif type(v) == "table" and type(t[k]) == "table" then Fill(t[k], v) end
  end
  return t
end

local function Same(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return a == b end
  for k, v in pairs(a) do if not Same(v, b[k]) then return false end end
  for k in pairs(b) do if a[k] == nil then return false end end
  return true
end

-- Same table, other contents: whoever holds on to it keeps up.
local function Replace(t, with)
  for k in pairs(t) do t[k] = nil end
  for k, v in pairs(with) do t[k] = Copy(v) end
end

-- The tracked things in the order this spec starts with. "only" keeps one to a single spec.
local function Ordered(known, spec)
  local list, inPlace = {}, ns.class.listOrder
  for n, e in ipairs(known) do
    local place = e[spec]
    if not e.only or e.only == spec then
      list[#list + 1] = { id = e.id, on = e.on == true or place ~= nil,
        at = type(place) == "number" and place or (e.on or inPlace) and n or 100 + n }
    end
  end
  table.sort(list, function(a, b) return a.at < b.at end)
  return list
end

-- Saved order and on/off for a list; anything new goes in behind its usual neighbor.
local function MergeList(saved, known, spec)
  local seen = {}
  for _, e in ipairs(saved) do seen[e.id] = true end
  local usual = Ordered(known, spec)
  for n, e in ipairs(usual) do
    if not seen[e.id] then
      local at = #saved + 1
      for i, s in ipairs(saved) do
        if usual[n - 1] and s.id == usual[n - 1].id then at = i + 1 end
      end
      table.insert(saved, at, { id = e.id, on = e.on })
    end
  end
  return saved
end

local function FillSpec(t, spec)
  for key, known in pairs(LISTS) do t[key] = MergeList(t[key] or {}, ns[known], spec) end
  Fill(t, ns.class.start[spec])
  return Fill(t, START)
end

local function ClassLayout() return Fill(Copy(ns.class.layout or {}), DEFAULTS) end

---------------------------------------------------------------------------
-- Settings from before there was one addon
---------------------------------------------------------------------------
-- One settings table with everything in it, split into a layout and what belongs to a spec.
local function Split(old)
  local general, own = {}, {}
  for k, v in pairs(old) do
    if SPEC_KEYS[k] then own[k] = Copy(v) elseif DEFAULTS[k] ~= nil or k == "cdSpot" then general[k] = Copy(v) end
  end
  own.cdIsOwn = old.cdOwn or false
  return general, own
end

-- AyaUI 0.7 had a full set for each spec. Resto's layout becomes the shared one. Boomkin keeps its
-- own if it was set up differently.
local function FromDruid(old)
  local specs = {}
  local boomkinStart = { showFriend = false, debuffSize = 24, buffMax = 2 }
  for _, spec in ipairs({ "resto", "boomkin" }) do
    local before = Copy(old[spec] or {})
    if spec == "boomkin" then Fill(before, boomkinStart) end
    if not old.controlMoved then           -- 0.7.1: these moved to the crowd control icons
      for _, e in ipairs(before.debuffs or {}) do if ns.IsControl(e.id) then e.on = true end end
    end
    local general, own = Split(before)
    Fill(general, DEFAULTS)
    if spec == "resto" then
      Replace(account.shared, general)
    else
      local untouched = Fill(Split(boomkinStart), DEFAULTS)
      if not Same(general, account.shared) and not Same(general, untouched) then own.use, own.layout = "spec", general end
    end
    specs[spec] = own
  end
  class.specs = specs
  account.sharedFrom = "druid"
  for _, k in ipairs({ "minimap", "minimapAngle", "unlocked" }) do
    if old[k] ~= nil then account[k] = old[k] end
  end
end

-- Pockets HUD had one set. It becomes the rogue's own layout, and every spec starts with the same
-- lists, plus its own talents.
local function FromPockets(old)
  local general, own = Split(old)
  class.layout = Fill(Fill(general, ns.class.layout), DEFAULTS)
  class.specs = {}
  for _, spec in ipairs(ns.class.specs) do
    local mine = Copy(own)
    for _, known in ipairs(ns.COOLDOWNS) do
      if known[spec] then
        for _, e in ipairs(mine.cooldowns or {}) do if e.id == known.id then e.on = true end end
      end
    end
    mine.use = "class"
    class.specs[spec] = mine
  end
  class.from = ns.class.oldSettings
end

---------------------------------------------------------------------------
-- Loading, and which tables are in use
---------------------------------------------------------------------------
-- The cooldown grid is 12 rows by 8 columns, or bigger if your icons already need more room.
local function SizeGrid()
  local rows, cols = 12, 8
  for _, s in pairs(class.specs) do
    local waiting = 0
    rows = math.max(rows, s.cdPerColumn, s.cdOtherPer or 0)
    for _, e in ipairs(s.cooldowns) do
      rows, cols = math.max(rows, e.row or 0, e.otherRow or 0), math.max(cols, e.col or 0, e.otherCol or 0)
      if e.on and not e.row then waiting = waiting + 1 end
    end
    cols = math.max(cols, math.ceil(waiting / math.max(1, math.min(s.cdPerColumn, s.cdOtherPer or s.cdPerColumn))))
  end
  ns.GRID_ROWS, ns.GRID_COLS = rows, cols
end

function ns.LoadSettings()
  AyaUIProfiles = AyaUIProfiles or {}
  account = Fill(AyaUIProfiles, { version = 1, minimap = true, minimapAngle = 220, unlocked = false, shared = {}, classes = {} })
  AyaUIChar = Fill(AyaUIChar or {}, { on = true, spec = "Automatic" })
  local name = ns.classToken
  account.classes[name] = account.classes[name] or {}
  class = account.classes[name]
  if name == "DRUID" and type(AyaUIDB) == "table" and AyaUIDB.resto and not account.sharedFrom then
    if AyaUIChar.spec == "Automatic" and AyaUIDB.spec then AyaUIChar.spec = AyaUIDB.spec end
    FromDruid(AyaUIDB)
  end
  local before = ns.class.oldSettings and _G[ns.class.oldSettings]
  if type(before) == "table" and class.from == nil then FromPockets(before) end
  Fill(account.shared, DEFAULTS)
  class.specs = class.specs or {}
  for _, spec in ipairs(ns.class.specs) do
    local s = class.specs[spec] or { clickRead = true }
    class.specs[spec] = FillSpec(s, spec)
    s.use = s.use or ns.class.ownLayout and "class" or "shared"
    if s.layout then Fill(s.layout, DEFAULTS) end
    if s.use == "class" and not class.layout then class.layout = ClassLayout() end
  end
  if class.layout then Fill(class.layout, DEFAULTS) end
  -- 1.0.0 had one setting for all icons, in the layout. Now every icon has its own.
  for _, s in pairs(class.specs) do
    local from = s.use == "spec" and s.layout or s.use == "class" and class.layout or account.shared
    if from.cdClick and not s.clickRead then for _, e in ipairs(s.cooldowns) do e.click = true end end
    s.clickRead = true
  end
  SizeGrid()
  ns.account, ns.char, ns.profile = account, AyaUIChar, class
end

-- Points at the tables for this spec. Everything reads its settings through ns.db.
function ns.UseSpec(spec)
  ns.spec = spec
  set = class.specs[spec]
  layout = set.use == "spec" and set.layout or set.use == "class" and class.layout or account.shared
  if layout.cdOwn and not layout.cdSpot then layout.cdOwn = false end
  ns.set, ns.layout = set, layout
end

ns.db = setmetatable({}, {
  __index = function(_, k) if SPEC_KEYS[k] then return set[k] end return layout[k] end,
  __newindex = function(_, k, v) if SPEC_KEYS[k] then set[k] = v else layout[k] = v end end,
})

-- "shared", "class" or "spec". A layout you haven't used before starts as a copy of what you see now,
-- and one you leave is kept for when you come back.
function ns.SetLayoutUse(use)
  if use == "class" and not class.layout then class.layout = Copy(layout) end
  if use == "spec" and not set.layout then set.layout = Copy(layout) end
  set.use = use
  ns.UseSpec(ns.spec)
end

function ns.ResetLayout()
  Replace(layout, layout == account.shared and DEFAULTS or ClassLayout())
end

-- This spec's lists and icon arrangement. Which layout it uses stays as it is.
function ns.ResetSpec()
  Replace(set, { use = set.use, layout = set.layout, clickRead = true })
  FillSpec(set, ns.spec)
  ns.UseSpec(ns.spec)
end

---------------------------------------------------------------------------
-- Codes to copy and paste
---------------------------------------------------------------------------
-- The game packs the settings and turns them into text. A code is only ever read as plain values.
local PREFIX = "AYA1"

-- Catches codes that were cut off or changed on the way.
local function Checksum(text)
  local a, b = 1, 0
  for i = 1, #text do a = (a + text:byte(i)) % 65521 b = (b + a) % 65521 end
  return ("%04x%04x"):format(b, a)
end

local function ToCode(values)
  local text = C_EncodingUtil.EncodeBase64(C_EncodingUtil.SerializeCBOR(values))
  return PREFIX .. ":" .. Checksum(text) .. ":" .. text
end

local function FromText(text)
  local ok, values = pcall(function() return C_EncodingUtil.DeserializeCBOR(C_EncodingUtil.DecodeBase64(text)) end)
  if ok and type(values) == "table" then return values end
end

local function Number(v, low, high)
  if type(v) ~= "number" or v ~= v then return nil end
  return math.max(low, math.min(high, v))
end

local function OneOf(v, list)
  for _, x in ipairs(list) do if x == v then return v end end
end

local POINTS = { "CENTER", "TOP", "BOTTOM", "LEFT", "RIGHT", "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }
local FAR = 10000
local BAR_IDS = { "health", "mana", "eclipse", "combo", "energy", "power", "snd", "swing" }

local function Pair(v) return type(v) == "table" and Number(v[1], -FAR, FAR) and Number(v[2], -FAR, FAR)
  and { Number(v[1], -FAR, FAR), Number(v[2], -FAR, FAR) } or nil end

-- A layout from a code, with only values that make sense. Anything else becomes the default.
local function CleanLayout(from)
  local t = {}
  if type(from) ~= "table" then return Copy(DEFAULTS) end
  for k, usual in pairs(DEFAULTS) do
    local v = from[k]
    if type(v) == type(usual) then
      if type(v) == "number" then
        local limit = LIMITS[k] or { -FAR, FAR }
        t[k] = Number(v, limit[1], limit[2])
      elseif type(v) == "boolean" then t[k] = v
      elseif k == "point" or k == "relPoint" then t[k] = OneOf(v, POINTS)
      elseif k == "border" then t[k] = OneOf(v, ns.BORDERS)
      elseif k == "harmKind" then t[k] = OneOf(v, ns.HARM)
      elseif k == "debuffSide" then t[k] = OneOf(v, ns.SIDES)
      elseif k == "barText" or k == "boxText" then t[k] = OneOf(v, ns.NUMBERS)
      elseif type(v) == "string" then t[k] = #v <= 100 and not v:find("[|%c]") and v or nil
      elseif k == "pos" then
        t.pos = {}
        for piece in pairs(usual) do t.pos[piece] = Pair(v[piece]) end
      elseif k == "barOwn" then
        t.barOwn = {}
        for _, id in ipairs(BAR_IDS) do
          local own = v[id]
          if type(own) == "table" then
            t.barOwn[id] = { barAlpha = Number(own.barAlpha, 0, 1), textAlpha = Number(own.textAlpha, 0, 1) }
          end
        end
      elseif k == "colors" then
        t.colors = {}
        for name in pairs(usual) do
          local c = v[name]
          local r = type(c) == "table" and Number(c[1], 0, 1)
          local g, b = r and Number(c[2], 0, 1), r and Number(c[3], 0, 1)
          t.colors[name] = g and b and { r, g, b } or nil
        end
      end
    end
  end
  t.cdSpot = Pair(from.cdSpot)
  if not t.cdSpot then t.cdOwn = false end
  return Fill(t, DEFAULTS)
end

local function CleanSpec(from, spec)
  local t = {}
  if type(from) ~= "table" then from = {} end
  local function whole(v, most) return Number(v, 1, most) and v <= most and v >= 1 and math.floor(v) or nil end
  for key, known in pairs(LISTS) do
    local list, seen = {}, {}
    for i = 1, type(from[key]) == "table" and math.min(#from[key], 200) or 0 do
      local e = from[key][i]
      local id = type(e) == "table" and e.id
      local fine = id and ns.Find(ns[known], id) ~= nil
      if key == "cooldowns" and not fine then
        fine = whole(id, 2 ^ 31 - 1) == id and id ~= nil or type(id) == "string" and (ns.ITEMS[id] ~= nil or id:find("^item:%d%d?%d?%d?%d?%d?%d?%d?$") ~= nil)
      end
      if fine and not seen[id] then
        seen[id] = true
        local entry = { id = id, on = e.on == true }
        if key == "cooldowns" then
          entry.click = e.click == true or nil
          entry.row, entry.col = whole(e.row, ns.GRID_ROWS), whole(e.col, ns.GRID_COLS)
          entry.otherRow, entry.otherCol = whole(e.otherRow, ns.GRID_ROWS), whole(e.otherCol, ns.GRID_COLS)
          if not (entry.row and entry.col) then entry.row, entry.col = nil, nil end
          if not (entry.otherRow and entry.otherCol) then entry.otherRow, entry.otherCol = nil, nil end
        end
        list[#list + 1] = entry
      end
    end
    t[key] = list
  end
  for key, kind in pairs(ARRANGE) do
    if type(from[key]) == kind then
      if kind == "number" then t[key] = whole(from[key], 12) else t[key] = from[key] end
    end
  end
  t.threatRole = OneOf(from.threatRole, ns.ROLES)
  for _, key in ipairs({ "hotsOn", "showFriend" }) do if type(from[key]) == "boolean" then t[key] = from[key] end end
  return FillSpec(t, spec)
end

-- What you see now: the layout, and this spec's lists.
function ns.Export()
  local lists = {}
  for k in pairs(SPEC_KEYS) do lists[k] = set[k] end
  return ToCode({ class = ns.classToken, spec = ns.spec, layout = layout, lists = lists })
end

-- What's in a code, or nil and why not.
function ns.ReadCode(code)
  code = (code or ""):gsub("%s+", "")
  if code == "" then return nil, "Paste a code first." end
  if #code > 200000 then return nil, "That's too long to be an AyaUI code." end
  local version, sum, body = code:match("^(AYA%d+):(%x+):([%w%+/=]+)$")
  if not version then return nil, "That isn't an AyaUI code." end
  if version ~= PREFIX then return nil, "That code is from another version of AyaUI." end
  if Checksum(body) ~= sum then return nil, "Part of that code is missing. Copy all of it and try again." end
  local t = FromText(body)
  if not t or type(t.layout) ~= "table" then return nil, "That code is damaged." end
  return t
end

local undo
-- Puts a code to use in the layout and spec you're looking at. Lists only go to the same class and
-- spec. Returns whether it worked, and what to tell you.
function ns.Import(code, withLists)
  local t, why = ns.ReadCode(code)
  if not t then return false, why end
  local fits = t.class == ns.classToken and t.spec == ns.spec
  if withLists and not fits then
    local from = type(t.class) == "string" and ns.CLASSES[t.class]
    local spec = from and type(t.spec) == "string" and from.SPEC_NAMES[t.spec]
    return false, "Those lists are for " .. (from and (spec and spec .. " " or "") .. from.name:lower() or "another class")
      .. ". You can still use its layout."
  end
  local new, lists = CleanLayout(t.layout), withLists and CleanSpec(t.lists, ns.spec)
  undo = { layout = layout, oldLayout = Copy(layout), set = lists and set, oldSet = lists and Copy(set) }
  Replace(layout, new)
  if lists then
    lists.use, lists.clickRead = set.use, true
    local own = set.layout                   -- the table itself, it may be the one in use
    Replace(set, lists)
    set.layout = own
  end
  ns.UseSpec(ns.spec)
  return true, withLists and "Imported the layout and lists." or "Imported the layout."
end

function ns.CanUndo() return undo ~= nil end

function ns.UndoImport()
  if not undo then return end
  Replace(undo.layout, undo.oldLayout)
  if undo.set then
    local own = undo.set.layout
    Replace(undo.set, undo.oldSet)
    undo.set.layout = own
  end
  undo = nil
  ns.UseSpec(ns.spec)
end
