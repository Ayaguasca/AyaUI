-- AyaUI: the HUD itself. One addon for all your classes: what differs between them is in the
-- Classes folder, and where settings are kept is in Profiles.lua. It never changes game settings,
-- Edit Mode layouts, Blizzard frames or other addons. The one exception is Pockets HUD, the
-- author's older rogue addon: AyaUI can turn it off on a rogue, only when you press the button for that.
--
-- Forever hides many combat values from addons ("secret" values). They can be handed
-- to bars and text for display, but not compared or used in math, so nothing below
-- does either without checking first.

local ADDON, ns = ...
ns.VERSION = "1.8.0"

local MEDIA = "Interface\\AddOns\\AyaUI\\Media\\"
local FLAT = "Interface\\Buttons\\WHITE8X8"
local GAME_FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local MANA = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
local ENERGY = Enum and Enum.PowerType and Enum.PowerType.Energy or 3
local RAGE = Enum and Enum.PowerType and Enum.PowerType.Rage or 1
local COMBO = Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4
local MAX_COMBO = 5
local MAX_ECLIPSE = 4

local HARM = { 0.70, 0.18, 0.15 }        -- the edge of debuffs on you

ns.PRESETS = {
  { name = "Clean", texture = "Flat", border = "Thin" },
  { name = "Soft", texture = "Soft", border = "Thin" },
  { name = "Glossy", texture = "Glossy", border = "Thick" },
  { name = "Ornate", texture = "Brushed", border = "Ornate" },
}
ns.BORDERS = { "None", "Thin", "Thick", "Ornate" }
ns.SIDES = { "Right", "Left", "Above", "Below" }
ns.HARM = { "All", "From bosses" }
ns.NUMBERS = { "Number and percent", "Number", "Percent", "Number / total", "Number / total and percent" }
ns.ROLES = { "Automatic", "Tank", "Healer or damage" }

local db, root = ns.db, nil
local uses = {}                         -- which bars this class has
local base                              -- holds the target and focus boxes; see Unit buttons
local fighting = false
local boxes, bars, cdIcons = {}, {}, {}
local swing = { [0] = {}, [1] = {}, [2] = {} }   -- main hand, off hand, ranged / thrown
local swingsSeen = 0
local errors = {}
ns.boxes, ns.bars, ns.cdIcons = boxes, bars, cdIcons

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffa080ffAyaUI:|r " .. msg) end
ns.Print = Print

local function Secret(v)
  return issecretvalue ~= nil and issecretvalue(v) and true or false
end

-- In a fight the game locks anything with a clickable button on it. The event comes just
-- before the lock, hence the flag.
local function Locked() return fighting or InCombatLockdown() end
ns.Locked = Locked

-- "is there anything here?" that also works on hidden values
local function Has(v) return type(v) ~= "nil" end

-- Each part runs on its own, so one failure can't stop the rest. Reported once.
local function Try(what, fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok and not errors[what] then
    errors[what] = tostring(err)
    Print("|cffff6060problem in " .. what .. "|r - type /aya check and include what it says when you report it.")
  end
  return ok
end
ns.Try = Try

local function Find(list, id)
  for _, e in ipairs(list) do if e.id == id then return e end end
end
ns.Find = Find

local function SpellName(id)
  local name = C_Spell.GetSpellName and C_Spell.GetSpellName(id)
  if name and not Secret(name) then return name end
end
ns.SpellName = SpellName

local function SpellIcon(id) return C_Spell.GetSpellTexture(id) or 134400 end
ns.SpellIcon = SpellIcon

-- The rank you know right now, or nil if you haven't learned it.
local lastRank = {}
local function KnownSpell(id)
  local name = SpellName(id)
  local info = name and C_Spell.GetSpellInfo(name)
  local rank = info and info.spellID
  if Secret(rank) then return lastRank[id] end           -- hidden just now: what it was
  lastRank[id] = nil
  if not rank then return nil end
  local known = C_SpellBook and C_SpellBook.IsSpellKnownOrInSpellBook
  if known and not known(rank) and not known(id) then return nil end
  lastRank[id] = rank
  return rank
end
ns.KnownSpell = KnownSpell

-- Items: when the cooldown started and how long it is, or nothing if it's ready. The game
-- doesn't mark these as hidden, but if it ever hides them the caller falls back to the
-- cooldown of the item's own spell.
local function ItemCooldown(item)
  local get = C_Item and C_Item.GetItemCooldown or C_Container and C_Container.GetItemCooldown
  if not get then return nil end
  local start, length, enabled = get(item)
  if Secret(start) or Secret(length) or Secret(enabled) then return "hidden" end
  if not start or not length or length <= 1.5 then return nil end      -- 1.5 or less is the global cooldown
  if enabled == false or enabled == 0 then return "waiting" end        -- starts when the fight ends
  if start + length <= GetTime() then return nil end
  return start, length
end

local lastItem = {}          -- the one you used last, so its cooldown stays up when it was your only one

-- The item to watch for an entry like "trinket1" or "item:13444", or nil if there's nothing to
-- watch: an empty slot, a trinket you can't use, or none in your bags.
local function FindItem(id)
  local info = ns.ITEMS[id]
  if info and info.slot then
    local item = GetInventoryItemID("player", info.slot)
    if item and C_Item.GetItemSpell(item) then return item end
    return nil
  end
  local ids = info and info.ids or { tonumber(id:match("^item:(%d+)$")) }
  for _, item in ipairs(ids) do
    if (C_Item.GetItemCount(item) or 0) > 0 then
      lastItem[id] = item
      return item
    end
  end
  local last = lastItem[id]
  if last and ItemCooldown(last) then return last end
  return nil
end

local function ItemIcon(item) return C_Item.GetItemIconByID(item) or 134400 end

-- What an entry in the cooldown list looks like: name, icon, and whether you have it now.
function ns.DescribeItem(id)
  local info, item = ns.ITEMS[id], FindItem(id)
  local own = tonumber(id:match("^item:(%d+)$"))
  local name = info and info.name or C_Item.GetItemNameByID(own) or "Item " .. own
  return name, ItemIcon(item or own or info.ids and info.ids[1] or 0), item ~= nil
end

-- Which items the icons should be showing. Changes when you swap a trinket or run out of potions.
local function ItemState()
  local list = {}
  for _, e in ipairs(db.cooldowns) do
    if e.on and type(e.id) == "string" then list[#list + 1] = e.id .. "=" .. tostring(FindItem(e.id)) end
  end
  return table.concat(list, " ")
end

-- The talent tree with the most points, as one of the keys, or nil while you have none. Forever keeps
-- three groups of talents in one tree. This reads them the way the talent window does.
function ns.TalentPoints()
  local spec, traits = C_SpecializationInfo, C_Traits
  if not (spec and traits and spec.GetCombatConfigIDForSpecGroup and traits.GetGroupCurrencyInfo) then return {} end
  local config = spec.GetCombatConfigIDForSpecGroup(spec.GetActiveSpecGroup())
  local info = config and traits.GetConfigInfo(config)
  local tree = info and info.treeIDs and info.treeIDs[1]
  if not tree then return {} end
  local trees, ids, at = {}, {}, {}
  for i, group in ipairs(traits.GetGroupDisplayInfoByTreeID(tree)) do
    ids[i], at[group.groupID] = group.groupID, i
    trees[i] = { name = group.displayName, points = 0 }
  end
  for _, group in ipairs(traits.GetGroupCurrencyInfo(config, ids)) do
    local i, money = at[group.traitNodeGroupID], group.currencyInfos[1]
    if i and money and not Secret(money.spent) then trees[i].points = money.spent end
  end
  return trees
end

function ns.TalentTree(keys)
  local ok, trees = pcall(ns.TalentPoints)
  local best, most = nil, 0
  for i, tree in ipairs(ok and trees or {}) do
    local key = keys[i]
    for _, k in ipairs(keys) do if ns.class.SPEC_NAMES[k] == tree.name then key = k end end
    if key and tree.points > most then best, most = key, tree.points end
  end
  return best
end

-- The spec you picked in the settings, or the one you have. In a fight it stays what it was.
local function CurrentSpec()
  for spec, name in pairs(ns.class.SPEC_NAMES) do if ns.char.spec == name then return spec end end
  if ns.spec and Locked() then return ns.spec end
  return ns.class.detect()
end

---------------------------------------------------------------------------
-- Style
---------------------------------------------------------------------------
local OWN_TEXTURES = {
  { "Flat", FLAT }, { "Soft", MEDIA .. "soft" }, { "Glossy", MEDIA .. "gloss" },
  { "Shaded", MEDIA .. "shade" }, { "Striped", MEDIA .. "stripes" }, { "Brushed", MEDIA .. "brushed" },
  { "Blizzard", "Interface\\TargetingFrame\\UI-StatusBar" },
}
local OWN_FONTS = {
  { "Game font", GAME_FONT }, { "Narrow", "Fonts\\ARIALN.TTF" },
  { "Fancy", "Fonts\\MORPHEUS.TTF" }, { "Bold", "Fonts\\SKURRI.TTF" },
}

-- Ours first, then whatever other addons share with each other.
local function MediaList(own, kind)
  local names, paths = {}, {}
  for _, m in ipairs(own) do names[#names + 1] = m[1] paths[m[1]] = m[2] end
  local shared = LibStub and LibStub("LibSharedMedia-3.0", true)
  if shared then
    for _, name in ipairs(shared:List(kind)) do
      if not paths[name] then
        names[#names + 1] = name
        paths[name] = shared:Fetch(kind, name)
      end
    end
  end
  return names, paths
end
function ns.Textures() return MediaList(OWN_TEXTURES, "statusbar") end
function ns.Fonts() return MediaList(OWN_FONTS, "font") end

local texturePath, fontPath = FLAT, GAME_FONT

local function SetFont(text, size)
  if not text:SetFont(fontPath, size, "OUTLINE") then text:SetFont(GAME_FONT, size, "OUTLINE") end
end

-- Your own bars can be see-through. The number on them has its own setting, and so can each bar.
local function BarAlpha(id)
  local own = db.barOwn[id]
  return (own and own.barAlpha or db.barAlpha) * db.totalAlpha
end
local function TextAlpha(id)
  local own = db.barOwn[id]
  return (own and own.textAlpha or db.textAlpha) * db.totalAlpha
end

local function StyleBar(bar, color, height, alpha)
  alpha = alpha or 1
  bar:SetStatusBarTexture(texturePath)
  bar:SetStatusBarColor(color[1], color[2], color[3], alpha)
  -- what's behind the color fades faster, or the layers would still add up to a dark bar
  bar.back:SetAlpha(alpha * alpha)
  bar.edge:SetAlpha(alpha * alpha)
  bar.ornate:SetAlpha(alpha)
  bar.back:SetColorTexture(color[1] * 0.18, color[2] * 0.18, color[3] * 0.18, 0.9)
  local border = db.border
  if border == "Ornate" and height < 8 then border = "Thin" end      -- no room for it
  bar.ornate:SetShown(border == "Ornate")
  bar.edge:SetShown(border == "Thin" or border == "Thick")
  local n = border == "Thick" and 2 or 1
  bar.edge:ClearAllPoints()
  bar.edge:SetPoint("TOPLEFT", -n, n)
  bar.edge:SetPoint("BOTTOMRIGHT", n, -n)
end

local function NewBar(parent, name)
  local bar = CreateFrame("StatusBar", name, parent)
  bar:SetStatusBarTexture(FLAT)
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(0)
  bar.edge = bar:CreateTexture(nil, "BACKGROUND", nil, -2)
  bar.edge:SetColorTexture(0, 0, 0, 0.9)
  bar.back = bar:CreateTexture(nil, "BACKGROUND", nil, -1)
  bar.back:SetAllPoints()
  bar.ornate = CreateFrame("Frame", nil, bar, "BackdropTemplate")
  bar.ornate:SetPoint("TOPLEFT", -4, 4)
  bar.ornate:SetPoint("BOTTOMRIGHT", 4, -4)
  bar.ornate:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 11 })
  bar.ornate:SetBackdropBorderColor(0.80, 0.65, 0.35)
  bar.ornate:Hide()
  return bar
end

local function NewText(bar, point, x)
  -- on its own layer, so an ornate border can't cover it
  if not bar.top then
    bar.top = CreateFrame("Frame", nil, bar)
    bar.top:SetAllPoints()
    bar.top:SetFrameLevel(bar:GetFrameLevel() + 3)
  end
  local text = bar.top:CreateFontString(nil, "OVERLAY")
  text:SetFont(GAME_FONT, 11, "OUTLINE")
  text:SetPoint(point, bar, point, x or 0, 0)
  text:SetTextColor(1, 1, 1)
  return text
end

local function NewIcon(parent)
  local f = CreateFrame("Frame", nil, parent)
  f.edge = f:CreateTexture(nil, "BACKGROUND")
  f.edge:SetPoint("TOPLEFT", -1, 1)
  f.edge:SetPoint("BOTTOMRIGHT", 1, -1)
  f.edge:SetColorTexture(0, 0, 0, 0.9)
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetAllPoints()
  f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  f.cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
  f.cd:SetAllPoints()
  f.cd:SetDrawEdge(false)
  f.cd:SetDrawBling(false)
  f.cd:SetSwipeColor(0, 0, 0, 0.6)
  f.cd:SetHideCountdownNumbers(false)
  return f
end

local function NumberFont(cd, size)
  local number = cd.GetCountdownFontString and cd:GetCountdownFontString()
  if number then SetFont(number, math.max(9, math.floor(size * 0.55))) end
end

---------------------------------------------------------------------------
-- Your bars
---------------------------------------------------------------------------
local function BuildBars()
  bars.health = NewBar(root)
  bars.health.text = NewText(bars.health, "CENTER")
  if uses.mana then
    bars.mana = NewBar(root)
    bars.mana.text = NewText(bars.mana, "CENTER")
    -- The part of your mana a cast will use. It hangs from the end of the mana fill and grows
    -- backwards on the same scale, so the game does the math and hidden values are fine. The
    -- frame around it cuts off whatever sticks out when you can't afford the spell.
    local clip = CreateFrame("Frame", nil, bars.mana)
    clip:SetAllPoints()
    clip:SetClipsChildren(true)
    bars.cost = CreateFrame("StatusBar", nil, clip)
    bars.cost:SetStatusBarTexture(FLAT)
    bars.cost:SetReverseFill(true)
    bars.cost:Hide()
  end
  if uses.eclipse then
    bars.eclipse = NewBar(root)        -- the empty bar; the game fills in the charges on top
    bars.eclipse:SetMinMaxValues(0, MAX_ECLIPSE)
  end
  if uses.energy then
    bars.energy = NewBar(root)
    bars.energy.text = NewText(bars.energy, "CENTER")
  end
  if uses.power then
    bars.power = NewBar(root)
    bars.power.text = NewText(bars.power, "CENTER")
  end
  if uses.combo then
    bars.combo = {}
    for i = 1, MAX_COMBO do
      -- Segment i fills between i-1 and i points, so the game lights the right ones
      -- even while the count is hidden from us.
      local seg = NewBar(root)
      seg:SetMinMaxValues(i - 1, i)
      -- A second bar on top that only fills on the last point: the "full" color.
      seg.full = CreateFrame("StatusBar", nil, seg)
      seg.full:SetAllPoints()
      seg.full:SetMinMaxValues(MAX_COMBO - 1, MAX_COMBO)
      seg.full:SetValue(0)
      bars.combo[i] = seg
    end
  end
  if uses.snd then
    bars.snd = NewBar(root)            -- the empty bar; the game draws the running timer on top
    bars.snd.text = NewText(bars.snd, "CENTER")
  end
  if uses.swing then bars.main, bars.off, bars.ranged = NewBar(root), NewBar(root), NewBar(root) end
end

local function HasOffhand()
  local _, off = UnitAttackSpeed("player")
  if Secret(off) then return true end
  return off ~= nil and off > 0
end

-- Dark lines that split a bar into charges.
local function LayoutTicks(owner, list, w)
  local segment = w / MAX_ECLIPSE
  for i = 1, MAX_ECLIPSE - 1 do
    local t = list[i]
    if not t then
      t = owner:CreateTexture(nil, "OVERLAY")
      t:SetColorTexture(0, 0, 0, 1)
      list[i] = t
    end
    t:SetAlpha(BarAlpha())
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", owner, "TOPLEFT", i * segment - 1, 0)
    t:SetSize(2, db.eclipseH)
  end
end

local function LayoutBars()
  local c, w, y = db.colors, db.width, 0
  local id
  local function place(bar, color, h, shown)
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -y)
    bar:SetSize(w, h)
    StyleBar(bar, color, h, BarAlpha(id))
    if bar.text then bar.text:SetAlpha(TextAlpha(id)) end
    bar:SetShown(shown)
    if shown then y = y + h + db.gap end
  end
  -- a bar this spec doesn't have, but another spec of your class does
  for _, info in ipairs(ns.BARS) do
    if info.only and info.only ~= ns.spec then
      for _, bar in ipairs(info.id == "combo" and bars.combo or { bars[info.id] }) do bar:Hide() end
    end
  end
  for _, e in ipairs(db.bars) do
    id = e.id
    if e.id == "health" then
      place(bars.health, c.health, db.healthH, e.on)
      SetFont(bars.health.text, math.max(db.textSize, math.floor(db.healthH * 0.7)))     -- easy to read at a glance
    elseif e.id == "mana" then
      place(bars.mana, c.mana, db.manaH, e.on)
      SetFont(bars.mana.text, db.textSize)
      local fill = bars.mana:GetStatusBarTexture()
      bars.cost:ClearAllPoints()
      bars.cost:SetPoint("TOPRIGHT", fill, "TOPRIGHT")
      bars.cost:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
      bars.cost:SetWidth(w)
      bars.cost:SetStatusBarTexture(texturePath)
      bars.cost:SetStatusBarColor(c.cost[1], c.cost[2], c.cost[3], 0.75 * BarAlpha(id))
    elseif e.id == "eclipse" then
      bars.eclipseOn = e.on and ns.spec == "boomkin"
      place(bars.eclipse, c.eclipse, db.eclipseH, bars.eclipseOn)
      bars.eclipse:SetValue(0)
      bars.eclipse.ticks = bars.eclipse.ticks or {}
      LayoutTicks(bars.eclipse, bars.eclipse.ticks, w)
    elseif e.id == "energy" then
      place(bars.energy, c.energy, db.energyH, e.on)
      SetFont(bars.energy.text, db.textSize)
    elseif e.id == "power" then
      place(bars.power, c.rage, db.powerH, e.on)
      bars.power.kind = RAGE
      SetFont(bars.power.text, db.textSize)
    elseif e.id == "combo" then
      local segGap = 3
      local segW = (w - segGap * (MAX_COMBO - 1)) / MAX_COMBO
      for i, seg in ipairs(bars.combo) do
        seg:ClearAllPoints()
        seg:SetPoint("TOPLEFT", root, "TOPLEFT", (i - 1) * (segW + segGap), -y)
        seg:SetSize(segW, db.comboH)
        StyleBar(seg, c.combo, db.comboH, BarAlpha(id))
        seg.full:SetStatusBarTexture(texturePath)
        seg.full:SetStatusBarColor(c.full[1], c.full[2], c.full[3], BarAlpha(id))
        seg:SetShown(e.on)
      end
      if e.on then y = y + db.comboH + db.gap end
    elseif e.id == "snd" then
      bars.sndOn = e.on and KnownSpell(5171) ~= nil
      place(bars.snd, c.snd, db.sndH, bars.sndOn)
      SetFont(bars.snd.text, math.max(8, math.min(db.textSize - 1, db.sndH)))
      bars.snd.text:SetTextColor(0.6, 0.6, 0.6)
      bars.snd.text:SetText("Slice and Dice")
      bars.snd:SetValue(0)
    elseif e.id == "swing" then
      place(bars.main, c.swing, db.swingH, e.on)
      place(bars.off, c.offhand, db.swingH, e.on)
      place(bars.ranged, c.ranged, db.swingH, e.on)
      bars.swingOn = e.on
    end
  end
  local h = math.max(10, y - db.gap)
  root:SetSize(w, h)
  if not Locked() then base:SetSize(w, h) end
end

-- Your health bar turns yellow, then red, as you drop. We never see the number: the game
-- looks the color up from this curve and paints it for us. The same trick makes a
-- see-through bar solid when you're low.
local healthCurve, solidBack, solidText
local function BuildHealthCurve()
  healthCurve, solidBack, solidText = nil, nil, nil
  local alpha, textAlpha = BarAlpha("health"), TextAlpha("health")
  local solid = db.healthSolid and (alpha < 1 or textAlpha < 1)
  if not (db.healthWarn or solid) then return end
  if not (UnitHealthPercent and C_CurveUtil and C_CurveUtil.CreateColorCurve) then return end
  local c = db.colors.health
  local red, yellow = { 0.90, 0.12, 0.12 }, { 0.90, 0.70, 0.10 }
  -- the warning colors keep their own health levels, whatever the solid setting is
  local steps = { { 0.20, red }, { 0.45, yellow }, { 0.70, c } }
  local function colorAt(x)
    local low
    for _, high in ipairs(db.healthWarn and steps or {}) do
      if x <= high[1] then
        local near = low and (x - low[1]) / (high[1] - low[1]) or 1
        local mix = {}
        for i = 1, 3 do mix[i] = high[2][i] * near + (low and low[2][i] * (1 - near) or 0) end
        return unpack(mix)
      end
      low = high
    end
    return c[1], c[2], c[3]
  end
  local first = math.floor(db.healthSolidAt * 100 + 0.5)
  local points, sorted = {}, {}
  for _, x in ipairs(solid and { 20, 45, 70, first, first + 20 } or { 20, 45, 70 }) do
    if not points[x] then points[x] = true sorted[#sorted + 1] = x end
  end
  table.sort(sorted)
  local function build(healthy)
    local curve = C_CurveUtil.CreateColorCurve()
    for _, x in ipairs(sorted) do
      local cr, cg, cb = colorAt(x / 100)
      local faded = solid and math.max(0, math.min(1, (x - first) / 20)) or 1
      curve:AddPoint(x / 100, CreateColor(cr, cg, cb, 1 + (healthy - 1) * faded))
    end
    return curve
  end
  healthCurve = build(alpha)
  if solid then solidBack, solidText = build(alpha * alpha), build(textAlpha) end
end

local function PaintHealth()
  if not healthCurve then return end
  local color = UnitHealthPercent("player", true, healthCurve)
  if Has(color) then bars.health:SetStatusBarColor(color.r, color.g, color.b, color.a) end
  if not solidBack then return end
  local back, text = UnitHealthPercent("player", true, solidBack), UnitHealthPercent("player", true, solidText)
  if not Has(back) or not Has(text) then return end
  bars.health.back:SetAlpha(back.a)
  bars.health.edge:SetAlpha(back.a)
  bars.health.text:SetAlpha(text.a)
end

-- The game works out the percentage, so this is fine with hidden values.
local hundred
local function Hundred()
  if not hundred and C_CurveUtil and C_CurveUtil.CreateCurve then
    hundred = C_CurveUtil.CreateCurve()
    hundred:AddPoint(0, 0)
    hundred:AddPoint(1, 100)
  end
  return hundred
end

local function HealthPercent(unit)
  if UnitHealthPercent and Hundred() then return UnitHealthPercent(unit, true, hundred) end
end

local function ManaPercent(unit)
  if UnitPowerPercent and Hundred() then return UnitPowerPercent(unit, MANA, false, hundred) end
end

-- A bar's number, the way you picked. Energy and rage come without a percentage: out of 100 it
-- would be the same number twice.
local function ShowNumber(text, style, cur, max, percent)
  local total = style == "Number / total" or style == "Number / total and percent"
  if style == "Number" or not total and not Has(percent) then
    text:SetText(cur)
  elseif style == "Percent" then
    text:SetFormattedText("%.0f%%", percent)
  elseif style == "Number and percent" then
    text:SetFormattedText("%s  %.0f%%", cur, percent)
  elseif style == "Number / total" or not Has(percent) then
    text:SetFormattedText("%s / %s", cur, max)
  else
    text:SetFormattedText("%s / %s  %.0f%%", cur, max, percent)
  end
end

local function UpdateHealth()
  local cur = UnitHealth("player")
  bars.health:SetMinMaxValues(0, UnitHealthMax("player"))
  bars.health:SetValue(cur)
  ShowNumber(bars.health.text, db.barText, cur, UnitHealthMax("player"), HealthPercent("player"))
end

-- Always mana, also while you're in Cat or Bear Form.
local function UpdateMana()
  local cur = UnitPower("player", MANA)
  bars.mana:SetMinMaxValues(0, UnitPowerMax("player", MANA))
  bars.mana:SetValue(cur)
  ShowNumber(bars.mana.text, db.barText, cur, UnitPowerMax("player", MANA), ManaPercent("player"))
end

-- The mana a spell costs you right now, or nil if it's free. May be a hidden value.
local function ManaCost(spell)
  for _, info in ipairs(C_Spell.GetSpellPowerCost(spell) or {}) do
    if Secret(info.type) or info.type == MANA then
      if Secret(info.cost) or info.cost > 0 then return info.cost end
    end
  end
  return nil
end

local function UpdateCost()
  local cost
  if db.manaCost then
    local spell = select(9, UnitCastingInfo("player"))
    if Has(spell) then cost = ManaCost(spell) end
  end
  if Has(cost) then
    bars.cost:SetMinMaxValues(0, UnitPowerMax("player", MANA))
    bars.cost:SetValue(cost)
  end
  bars.cost:SetShown(Has(cost))
end

local function ComboPoints()
  if not UnitExists("target") or UnitIsDead("target") then return 0 end
  if GetComboPoints then return GetComboPoints("player", "target") end
  return UnitPower("player", COMBO)
end

local function ShowCombo(points, hide)
  for _, seg in ipairs(bars.combo) do
    seg:SetAlpha(hide and 0 or 1)
    seg:SetValue(points)
    seg.full:SetValue(points)
  end
end

local function UpdateEnergy()
  local cur = UnitPower("player", ENERGY)
  bars.energy:SetMinMaxValues(0, UnitPowerMax("player", ENERGY))
  bars.energy:SetValue(cur)
  ShowNumber(bars.energy.text, db.barText, cur, UnitPowerMax("player", ENERGY))
end

-- A druid who isn't Feral sees these bars only in the form that uses them.
local function FormOnly() return ns.class.formBars ~= nil and ns.class.formBars[ns.spec] == true end

-- Rage, or energy while you're a cat. Empty in a form that uses neither.
local function UpdatePower()
  local bar, kind = bars.power, UnitPowerType("player")
  bar:SetAlpha(FormOnly() and kind ~= RAGE and kind ~= ENERGY and 0 or 1)
  if kind ~= RAGE and kind ~= ENERGY then
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    bar.text:SetText("")
    return
  end
  if bar.kind ~= kind then
    bar.kind = kind
    StyleBar(bar, kind == ENERGY and db.colors.energy or db.colors.rage, db.powerH, BarAlpha("power"))
  end
  local cur = UnitPower("player", kind)
  bar:SetMinMaxValues(0, UnitPowerMax("player", kind))
  bar:SetValue(cur)
  ShowNumber(bar.text, db.barText, cur, UnitPowerMax("player", kind))
end

-- The game announces every swing with its length.
local function OnSwing(duration, hand)
  local s = swing[hand]
  if not s then return end
  swingsSeen = swingsSeen + 1
  if Secret(duration) or type(duration) ~= "number" or duration <= 0 then return end
  s.start, s.duration = GetTime(), duration
end

local function SwingFill(s, now)
  if not s.start then return 0 end
  local done = (now - s.start) / s.duration
  if done >= 1 then s.start = nil return 0 end
  return done
end

local function UpdateSwing(now)
  if not bars.swingOn then return end
  bars.main:SetValue(SwingFill(swing[0], now))
  bars.off:SetValue(SwingFill(swing[1], now))
  bars.off:SetShown(HasOffhand())
  bars.ranged:SetValue(SwingFill(swing[2], now))
  bars.ranged:SetShown(swing[2].start ~= nil)    -- only while a throw or shot is on its timer
end

---------------------------------------------------------------------------
-- Cooldown icons
---------------------------------------------------------------------------
local cdFrame
-- Icons you can click. The game only lets its own locked buttons use a spell or an item, so those
-- are invisible and sit over the icons, on a frame of their own like the target boxes. While
-- they're on, the icons hang from that frame, and all of it stays put during a fight. Turned off,
-- none of this is there and the icons can change at any time.
local clicks
local clickable = false                 -- is any icon clickable now? Follows your ticks out of combat
ns.clickButtons = {}

local function BuildCooldowns()
  cdFrame = CreateFrame("Frame", nil, root)
  ns.cdFrame = cdFrame
end

-- Whether any icon you can see is ticked as clickable.
local function AnyClickable()
  for _, e in ipairs(db.cooldowns) do
    if e.on and e.click and (type(e.id) == "string" and FindItem(e.id) or type(e.id) == "number" and KnownSpell(e.id)) then return true end
  end
  return false
end

-- Every icon keeps its own spot, so you know what's down without reading it. Spots are rows
-- (1 at the top) and columns (1 next to your bars). An entry you placed has a row and col of
-- its own; the others fill the free spots column by column, in list order.
local function Spot(row, col) return row * 100 + col end

-- What you have right now for an entry: the spell rank or the item, or nil.
local function Known(e)
  if type(e.id) == "string" then return FindItem(e.id) end
  return KnownSpell(e.id)
end

-- Every ticked entry that has a spot: { e, known, row, col }, plus who sits where.
local function CooldownSpots()
  local list, taken, waiting = {}, {}, {}
  local function put(e, known, row, col)
    local s = { e = e, known = known, row = row, col = col }
    list[#list + 1], taken[Spot(row, col)] = s, s
  end
  for _, e in ipairs(db.cooldowns) do
    if e.on then
      local known = Known(e)
      if e.row and e.col and not taken[Spot(e.row, e.col)] then put(e, known, e.row, e.col)
      elseif known then waiting[#waiting + 1] = { e, known } end
    end
  end
  local free = {}
  local function look(first, last)
    for col = 1, ns.GRID_COLS do
      for row = first, last do
        if not taken[Spot(row, col)] then free[#free + 1] = { row, col } end
      end
    end
  end
  local rows = math.min(db.cdPerColumn, ns.GRID_ROWS)
  look(1, rows)
  look(rows + 1, ns.GRID_ROWS)
  for i, w in ipairs(waiting) do
    if free[i] then put(w[1], w[2], free[i][1], free[i][2]) end
  end
  return list, taken
end
ns.CooldownSpots = CooldownSpots

-- Puts an entry on a spot. Whoever is there trades places with it.
function ns.PlaceCooldown(e, row, col)
  local list, taken = CooldownSpots()
  local there, old = taken[Spot(row, col)], nil
  for _, s in ipairs(list) do
    s.e.row, s.e.col = s.row, s.col            -- from now on everything stays where you see it
    if s.e == e then old = s end
  end
  if there and there.e ~= e then
    there.e.row, there.e.col = old and old.row, old and old.col
  end
  e.on, e.row, e.col = true, row, col
end

-- Lines the icons up in list order, starting at the top next to your bars: in columns
-- (vertical) or rows, this many of them.
function ns.LineUp(vertical, lines)
  local have = {}
  for _, e in ipairs(db.cooldowns) do
    e.row, e.col = nil, nil
    if e.on and Known(e) then have[#have + 1] = e end
  end
  local most = vertical and ns.GRID_ROWS or ns.GRID_COLS
  local long = math.min(most, math.max(1, math.ceil(#have / lines)))
  for i, e in ipairs(have) do
    local line, place = math.floor((i - 1) / long) + 1, (i - 1) % long + 1
    if vertical and line <= ns.GRID_COLS then e.row, e.col = place, line
    elseif not vertical and line <= ns.GRID_ROWS then e.row, e.col = line, place end
  end
  db.cdVertical, db.cdLines = vertical, lines
  -- where the next one you learn or tick goes
  db.cdPerColumn = not vertical and lines or lines == 1 and ns.GRID_ROWS or long
end

-- Beside your bars, or in a spot of their own that stays put. Each remembers its own arrangement,
-- so you can go back and forth. The first time on their own they're stacked in one column.
-- The spot is part of the layout, the arrangement belongs to the spec, so a spec catches up when it
-- finds the layout changed.
local function MatchArrangement()
  local own = db.cdOwn
  if db.cdIsOwn == own then return end
  for _, e in ipairs(db.cooldowns) do
    e.row, e.otherRow = e.otherRow, e.row
    e.col, e.otherCol = e.otherCol, e.col
  end
  db.cdPerColumn, db.cdOtherPer = db.cdOtherPer or ns.GRID_ROWS, db.cdPerColumn
  if db.cdOtherVertical == nil then db.cdOtherVertical, db.cdOtherLines = own, own and 1 or nil end
  db.cdVertical, db.cdOtherVertical = db.cdOtherVertical, db.cdVertical or false
  db.cdLines, db.cdOtherLines = db.cdOtherLines, db.cdLines or db.cdOtherPer
  db.cdIsOwn = own
end

function ns.SetCooldownsOwn(own)
  if db.cdOwn == own then return end
  if own and not db.cdSpot then db.cdSpot = { cdFrame:GetRight() * db.scale, cdFrame:GetTop() * db.scale } end
  db.cdOwn = own
  MatchArrangement()
end

local function LayoutCooldowns()
  if clickable and Locked() then return end              -- they have to stay under their buttons
  local size, step = db.cdSize, db.cdSize + 3
  local n, rows, columns = 0, 1, 1
  ns.itemState = ItemState()
  for _, s in ipairs((CooldownSpots())) do
    local known, isItem = s.known, type(s.e.id) == "string"
    if known then
      n = n + 1
      rows, columns = math.max(rows, s.row), math.max(columns, s.col)
      local f = cdIcons[n]
      if not f then f = NewIcon(cdFrame) cdIcons[n] = f end
      f.entry, f.spell, f.item = s.e.id, not isItem and known or nil, isItem and known or nil
      f.active, f.readyAt, f.start = nil, nil, nil
      f.click = clickable and s.e.click or false
      f.cd:Clear()
      f.icon:SetTexture(isItem and ItemIcon(known) or SpellIcon(known))
      f:SetSize(size, size)
      f:ClearAllPoints()
      f:SetPoint("TOPRIGHT", cdFrame, "TOPRIGHT", -(s.col - 1) * step, -(s.row - 1) * step)
      f.gridRow, f.gridCol = s.row, s.col
      NumberFont(f.cd, size)
      f:Show()
    end
  end
  for i = n + 1, #cdIcons do cdIcons[i].spell, cdIcons[i].item = nil, nil cdIcons[i]:Hide() end
  cdFrame:SetSize(columns * step - 3, rows * step - 3)
end

-- What the HUD shows for, as a rule the game can follow by itself in a fight.
local function ShowRule()
  if db.alwaysShow then return "show" end
  return "[combat][stealth][@target,harm,nodead][@focus,harm,nodead]"
    .. (db.showFriend and "[@target,help,nodead][@focus,help,nodead]" or "") .. " show; hide"
end

-- What a click does: the spell by name, so it's always your best rank, a trinket by its slot, or an
-- item by its ID.
local function ClickAction(f)
  if f.spell then
    local info = C_Spell.GetSpellInfo(f.spell)
    return "spell", info and info.name or f.spell
  end
  local info = ns.ITEMS[f.entry]
  if info and info.slot then return "item", tostring(info.slot) end
  return "item", "item:" .. f.item
end

local function LayoutClicks()
  if not clicks then
    if not clickable then return end
    clicks = CreateFrame("Frame", nil, UIParent, "SecureFrameTemplate")
    ns.clicks = clicks
  end
  local rule = clickable and ShowRule() or "hide"
  if clicks.rule ~= rule then
    clicks.rule = rule
    RegisterStateDriver(clicks, "visibility", rule)
  end
  local used = 0
  for _, f in ipairs(cdIcons) do
    if f.click and (f.spell or f.item) then
      used = used + 1
      local b = ns.clickButtons[used]
      if not b then
        b = CreateFrame("Button", "AyaUI_Cooldown" .. used, clicks, "SecureActionButtonTemplate")
        b:RegisterForClicks("LeftButtonUp")
        b:SetPassThroughButtons("RightButton", "MiddleButton")       -- still turn the camera
        b:SetAttribute("useOnKeyDown", false)
        local glow = b:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.25)
        b:SetScript("OnDragStart", function() ns.StartDrag(cdFrame, cdFrame.place) end)
        b:SetScript("OnDragStop", function() ns.StopDrag() end)
        ns.clickButtons[used] = b
      end
      local kind, what = ClickAction(f)
      b:SetAttribute("type1", kind)
      b:SetAttribute("spell", kind == "spell" and what or nil)
      b:SetAttribute("item", kind == "item" and what or nil)
      b:ClearAllPoints()
      b:SetPoint("TOPRIGHT", clicks, "TOPRIGHT", -(f.gridCol - 1) * (db.cdSize + 3), -(f.gridRow - 1) * (db.cdSize + 3))
      b:SetSize(db.cdSize, db.cdSize)
      b:Show()
    end
  end
  ns.clicksUsed = used
  for i = used + 1, #ns.clickButtons do ns.clickButtons[i]:Hide() end
end

local FLASH = 0.7
local function PaintCooldown(f, active, now)
  if f.active and not active then f.readyAt = now end
  f.active = active
  local flash = db.cdFlash and f.readyAt and 1 - (now - f.readyAt) / FLASH or 0
  if flash <= 0 or active then flash = 0 f.readyAt = nil end
  f.edge:SetColorTexture(flash, flash * 0.85, flash * 0.3, 0.9)
  if db.cdAlways or f.click then                       -- you can't click what isn't there
    f:SetAlpha(1)
    f.icon:SetDesaturated(active)
  else
    f:SetAlpha(active and 1 or flash)
    f.icon:SetDesaturated(false)
  end
end

local function UpdateItem(f, now)
  local start, length = ItemCooldown(f.item)
  if start == "hidden" then return false end
  if type(start) == "number" then
    if f.start ~= start then f.cd:SetCooldown(start, length) f.start = start end
  elseif f.start or f.active == nil then
    f.cd:Clear()
    f.start = nil
  end
  PaintCooldown(f, start ~= nil, now)
  return true
end

local function UpdateCooldowns(now, resync)
  for _, f in ipairs(cdIcons) do
    local spell = f.spell
    if f.item and not UpdateItem(f, now) then
      local _, use = C_Item.GetItemSpell(f.item)
      if not Secret(use) then spell = use end
    end
    if spell then
      local left = C_Spell.GetSpellCooldownDuration(spell, true)     -- true: ignore the global cooldown
      local active = false
      if Has(left) then
        local zero = left:IsZero()
        if Secret(zero) then
          local info = C_Spell.GetSpellCooldown(spell)
          active = info ~= nil and info.isActive and not info.isOnGCD
        else
          active = not zero
        end
      end
      if active and (resync or not f.active) then f.cd:SetCooldownFromDurationObject(left)
      elseif not active and f.active ~= false then f.cd:Clear() end
      PaintCooldown(f, active, now)
    end
  end
end

---------------------------------------------------------------------------
-- Target and focus boxes
---------------------------------------------------------------------------
-- The health bars have names so that "Does it die" can draw its kill markers on them. Pockets HUD
-- uses the same names on purpose: that addon has one setting for all characters, and only one of
-- our HUDs ever runs on a character.
local HEALTH_NAMES = { target = "MyHUDTarget", focus = "MyHUDFocus" }

-- Crossed swords: they're in combat.
local function NewSwords(parent)
  local t = parent:CreateTexture(nil, "OVERLAY")
  t:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
  t:SetTexCoord(0.5, 1, 0, 0.484)
  t:Hide()
  return t
end

local function BuildBox(unit, label)
  local box = CreateFrame("Frame", nil, base)
  box.unit, box.label = unit, label
  box.health = NewBar(box, HEALTH_NAMES[unit])
  if unit == "target" then box.killSpot = CreateFrame("Frame", "MyHUDKillSpot", box) end   -- where its icons go
  -- a light shade, so white text can be read on bright class colors
  local shade = box.health:CreateTexture(nil, "OVERLAY")
  shade:SetAllPoints()
  shade:SetColorTexture(0, 0, 0, 0.25)
  box.level = NewText(box.health, "LEFT", 4)
  box.hp = NewText(box.health, "RIGHT", -4)
  box.name = NewText(box.health, "LEFT")
  box.name:SetJustifyH("LEFT")
  box.name:SetWordWrap(false)
  box.swords = NewSwords(box)
  box.power = NewBar(box)
  box.power.text = NewText(box.power, "RIGHT", -4)
  -- the second one is only used by the test and move previews
  for _, key in ipairs({ "cast", "fakeCast" }) do
    local cast = NewBar(box)
    cast.text = NewText(cast, "LEFT", 4)
    cast.text:SetPoint("RIGHT", cast, "RIGHT", -4, 0)
    cast.text:SetJustifyH("LEFT")
    cast.text:SetWordWrap(false)
    cast:Hide()
    box[key] = cast
  end
  box.samples, box.hotSamples, box.ccButtons = {}, {}, {}
  box.buffSamples, box.buffButtons = {}, {}
  box.controlSamples, box.controlButtons = {}, {}
  boxes[#boxes + 1] = box
end

-- Where the debuff icons start, and which way they run.
-- How tall the row of timers and buffs under the health bar is, 0 without one.
local function RowHeight()
  local debuffs = db.debuffSide == "Below" and db.debuffSize or 0
  local buffs = db.buffs and db.buffSize or 0
  if db.buffLine and debuffs > 0 and buffs > 0 then return debuffs + 4 + buffs end      -- two lines
  return math.max(debuffs, buffs)
end

-- From the health bar down to the cast bar. The row's space is kept free even when it's empty,
-- so the cast bar never jumps.
local function CastDrop()
  local row = RowHeight()
  return db.castBelow and row > 0 and row + 8 or db.gap
end

-- The line for the level and name, 0 when they share the health bar with the numbers.
local function BoxFont() return math.max(8, db.textSize - 1) end
local function NameHeight() return db.nameAbove and BoxFont() + 4 or 0 end

-- Their mana, energy or rage, right under their health.
local function PowerHeight() return db.boxPower and db.boxPowerH + 2 or 0 end

local function BoxHeight() return NameHeight() + db.boxH + PowerHeight() + CastDrop() + db.castH end

-- What the row hangs from
local function LastBar(box) return db.boxPower and box.power or box.health end
local function RowOwner(box) return db.castBelow and LastBar(box) or box end

local function DebuffAnchor(frame, box, offset)
  local side = db.debuffSide
  frame:ClearAllPoints()
  if side == "Left" then frame:SetPoint("TOPRIGHT", box, "TOPLEFT", -5 - offset, 1)
  elseif side == "Above" then frame:SetPoint("BOTTOMLEFT", box, "TOPLEFT", offset, 4)
  elseif side == "Below" then frame:SetPoint("TOPLEFT", RowOwner(box), "BOTTOMLEFT", offset, -4)
  else                                                   -- under the crowd control, if that sits there too
    frame:SetPoint("TOPLEFT", box, "TOPRIGHT", 5 + offset, db.debuffsUnder and db.controlOn and -db.controlSize - 5 or 1)
  end
end

local boxSize                           -- what the boxes were last laid out with
local function LayoutBoxes()
  if not Locked() then
    boxSize = { width = db.boxWidth, name = NameHeight(), health = db.boxH, power = PowerHeight(), cast = db.castH, drop = CastDrop() }
    for _, box in ipairs(boxes) do box:SetSize(db.boxWidth, BoxHeight()) end
  end
  if not boxSize then return end                         -- logged in during a fight
  local width, healthH, castH, drop = boxSize.width, boxSize.health, boxSize.cast, boxSize.drop
  local swords = BoxFont() + 4
  for _, box in ipairs(boxes) do
    box.health:ClearAllPoints()
    box.health:SetPoint("TOPLEFT", box, "TOPLEFT", 0, -boxSize.name)
    box.level:ClearAllPoints()
    box.name:ClearAllPoints()
    if boxSize.name > 0 then                            -- a line of their own, as wide as the box
      box.level:SetPoint("BOTTOMLEFT", box.health, "TOPLEFT", 1, 2)
      box.name:SetPoint("RIGHT", box.health, "TOPRIGHT", db.combatIcon and -swords - 1 or -1, boxSize.name / 2)
    else
      box.level:SetPoint("LEFT", box.health, "LEFT", 4, 0)
      box.name:SetPoint("RIGHT", box.hp, "LEFT", -4, 0)
    end
    box.name:SetPoint("LEFT", box.level, "RIGHT", 4, 0)
    box.swords:ClearAllPoints()
    box.swords:SetSize(swords, swords)
    if boxSize.name > 0 then box.swords:SetPoint("BOTTOMRIGHT", box.health, "TOPRIGHT", 1, 1)      -- at the end of the name
    else box.swords:SetPoint("RIGHT", box.health, "LEFT", -1, 0) end
    box.health:SetSize(width, healthH)
    StyleBar(box.health, db.colors.enemy, healthH)
    if box.killSpot then                                -- above the box, clear of your timers
      box.killSpot:SetSize(24, 24)
      box.killSpot:ClearAllPoints()
      box.killSpot:SetPoint("BOTTOMRIGHT", box, "TOPRIGHT", 0, db.debuffSide == "Above" and db.debuffSize + 8 or 4)
    end
    box.health.back:SetColorTexture(0.07, 0.07, 0.08, 0.9)       -- goes with any class color
    box.power:ClearAllPoints()
    box.power:SetPoint("TOPLEFT", box.health, "BOTTOMLEFT", 0, -2)
    box.power:SetSize(width, math.max(1, boxSize.power - 2))
    box.power:SetShown(boxSize.power > 0)
    box.power.shows = nil                               -- its color follows with the next update
    SetFont(box.power.text, math.max(8, math.min(db.textSize - 2, boxSize.power - 2)))
    for _, cast in ipairs({ box.cast, box.fakeCast }) do
      cast:ClearAllPoints()
      cast:SetPoint("TOPLEFT", box.health, "BOTTOMLEFT", 0, -boxSize.power - drop)
      cast:SetSize(width, castH)
      StyleBar(cast, db.colors.cast, castH)
      SetFont(cast.text, math.max(8, math.min(db.textSize - 2, castH)))
    end
    box.cast:Hide()                                     -- picked up again on the next update
    for _, t in ipairs({ box.level, box.name, box.hp }) do SetFont(t, BoxFont()) end
  end
end

-- Works on a hidden class too: the game looks the color up and paints it for us.
local function ClassColor(class)
  if not Has(class) then return nil end
  local c = C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class)
  if not Has(c) and not Secret(class) then c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] end
  if Has(c) then return { c.r, c.g, c.b } end
end

-- Players get their class color, friend or enemy. Everything else is red or green.
local function BoxColor(unit)
  local plain = UnitCanAttack("player", unit) and db.colors.enemy or db.colors.friend
  if db.classColors and UnitIsPlayer(unit) then
    local _, class = UnitClass(unit)
    return ClassColor(class) or plain
  end
  return plain
end

-- Mobs and bosses in a group are colored by your threat instead. Gray means the mob isn't fighting
-- you, or the game won't say.
local THREAT = {
  safe = { 0.15, 0.58, 0.20 }, close = { 0.75, 0.60, 0.05 }, over = { 0.92, 0.42, 0.05 },
  bad = { 0.92, 0.08, 0.10 }, none = { 0.42, 0.42, 0.46 },
}
local NEARLY = 80                        -- percent of the threat that pulls a mob onto you

-- What you picked, else your role in the group, else Bear Form or a tank spec.
local function Tanking()
  if db.threatRole ~= "Automatic" then return db.threatRole == "Tank" end
  local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned("player")
  if Has(role) and not Secret(role) then
    if role == "TANK" then return true end
    if role == "HEALER" or role == "DAMAGER" then return false end
  end
  if ns.class.tankWithRage and UnitPowerType("player") == 1 then return true end
  return ns.class.tanks ~= nil and ns.class.tanks[ns.spec] == true
end

-- The game's states: 0 = someone else has it, 1 = you're over them, 2 = it's on you but someone is
-- over you, 3 = it's firmly on you, nil = it isn't fighting you.
local function ThreatColor(unit)
  if not db.threat or not IsInGroup() or not UnitThreatSituation then return nil end
  local played = UnitPlayerControlled(unit)       -- players and their pets
  if Secret(played) or played or not UnitCanAttack("player", unit) then return nil end
  local state = UnitThreatSituation("player", unit)
  if Secret(state) or not state then return THREAT.none end
  if Tanking() then
    if state < 2 then return THREAT.bad end
    if state == 2 then return THREAT.over end
    local lead = UnitThreatLeadSituation and UnitThreatLeadSituation("player", unit)
    if Secret(lead) or not lead or lead == 0 then return THREAT.safe end
    return lead == 1 and THREAT.close or THREAT.over
  end
  if state >= 2 then return THREAT.bad end
  if state == 1 then return THREAT.over end
  local percent = UnitDetailedThreatSituation and select(3, UnitDetailedThreatSituation("player", unit))
  if not Secret(percent) and percent and percent >= NEARLY then return THREAT.close end
  return THREAT.safe
end

-- Level, colored by how hard they are for you. "+" = elite, "??" = far above you.
local function LevelText(unit)
  local level = UnitLevel(unit)
  if Secret(level) then return level end
  if not level or level <= 0 then return "|cffff3030??|r" end
  local mine = UnitLevel("player")
  local gap = Secret(mine) and 0 or level - mine
  local color = gap >= 5 and "ff3030" or gap >= 3 and "ff8040" or gap >= -2 and "ffff00"
    or gap >= -7 and "40c040" or "a0a0a0"
  local kind = UnitClassification(unit)
  local elite = not Secret(kind) and (kind == "elite" or kind == "rareelite" or kind == "worldboss")
  return "|cff" .. color .. level .. (elite and "+" or "") .. "|r"
end

local function UpdateCast(box, restart)
  local unit, cast = box.unit, box.cast
  local channel = false
  local name, shown, _, startMs, endMs, _, _, noKick = UnitCastingInfo(unit)
  if not Has(name) then
    name, shown, _, startMs, endMs, _, noKick = UnitChannelInfo(unit)
    channel = true
  end
  if not Has(name) then
    cast:Hide()
    return
  end
  if cast:IsShown() and not restart then return end   -- already running by itself

  local getDuration = channel and UnitChannelDuration or UnitCastingDuration
  local duration = getDuration and getDuration(unit)
  if Has(duration) and cast.SetTimerDuration then
    local dir = Enum.StatusBarTimerDirection
    cast:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate,
      channel and dir.RemainingTime or dir.ElapsedTime)
  elseif not Secret(startMs) and not Secret(endMs) then
    cast:SetMinMaxValues(startMs, endMs)
    cast:SetValue(GetTime() * 1000)
  end
  cast.text:SetText(shown)

  local texture = cast:GetStatusBarTexture()
  local yes, no = db.colors.cast, db.colors.noKick
  if Secret(noKick) then
    texture:SetVertexColorFromBoolean(noKick, CreateColor(no[1], no[2], no[3], 1), CreateColor(yes[1], yes[2], yes[3], 1))
  else
    local c = noKick and no or yes
    texture:SetVertexColor(c[1], c[2], c[3], 1)
  end
  cast:Show()
end

-- Nil when the game won't say.
local function InCombat(unit)
  local fights = UnitAffectingCombat(unit)
  if Secret(fights) then return nil end
  return fights and true or false
end

---------------------------------------------------------------------------
-- Sap, for a stealthed rogue: bright when it can work, gray while they're in combat, and a green
-- edge when you're close enough.
---------------------------------------------------------------------------
local sap = { HUMANOID = 7 }

function sap.Build(box)
  local f = CreateFrame("Frame", nil, box)
  f.edge = f:CreateTexture(nil, "BACKGROUND")
  f.edge:SetPoint("TOPLEFT", -2, 2)
  f.edge:SetPoint("BOTTOMRIGHT", 2, -2)
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetAllPoints()
  f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  f.swords = NewSwords(f)
  f.swords:SetPoint("TOPLEFT", 3, -3)
  f.swords:SetPoint("BOTTOMRIGHT", -3, 3)
  f:Hide()
  box.sap = f
end

-- Beside the box, under whatever else can sit there.
function sap.Layout(box)
  local f, down = box.sap, 0
  if db.debuffSide == "Right" then down = db.debuffSize + 6 end
  if db.controlOn and (db.debuffSide ~= "Right" or db.debuffsUnder) then down = down + db.controlSize + 6 end
  f:SetSize(db.controlSize, db.controlSize)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", box, "TOPRIGHT", 7, -down)
  f.icon:SetTexture(SpellIcon(ns.class.sap))
end

function sap.Paint(f, ready, near)
  f.icon:SetDesaturated(not ready)
  f.icon:SetAlpha(ready and 1 or 0.6)
  f.swords:SetShown(not ready)
  if ready and near then f.edge:SetColorTexture(0.20, 0.90, 0.25, 1) else f.edge:SetColorTexture(0, 0, 0, 0.9) end
  f:Show()
end

function sap.Update(box)
  local f, unit = box.sap, box.unit
  local rank = db.sapIcon and IsStealthed() and KnownSpell(ns.class.sap)
  if not rank or not UnitCanAttack("player", unit) or UnitIsDead(unit) then f:Hide() return end
  local _, kind = UnitCreatureType(unit)
  if Has(kind) and not Secret(kind) and kind ~= sap.HUMANOID then f:Hide() return end
  local near = C_Spell.IsSpellInRange(rank, unit)
  sap.Paint(f, not InCombat(unit), not Secret(near) and near == true)
end

-- Many mobs have no mana, energy or rage. Then the bar is gone, but its space stays, so nothing jumps.
local function ColorPower(bar, kind)
  if bar.shows == kind then return end
  bar.shows = kind
  local color = kind == MANA and db.colors.mana or kind == ENERGY and db.colors.energy or kind == RAGE and db.colors.rage
  StyleBar(bar, color or { 0.75, 0.45, 0.20 }, boxSize.power - 2)       -- a pet's focus and the like
  bar.back:SetColorTexture(0.07, 0.07, 0.08, 0.9)
end

local function UpdateBoxPower(box)
  local bar, unit = box.power, box.unit
  if not boxSize or not bar:IsShown() then return end      -- not laid out yet: logged in during a fight
  local kind = UnitPowerType(unit)
  local max = kind and UnitPowerMax(unit, kind)
  if not Has(max) or not Secret(max) and max <= 0 then bar:SetAlpha(0) return end
  bar:SetAlpha(1)
  ColorPower(bar, kind)
  local cur = UnitPower(unit, kind)
  bar:SetMinMaxValues(0, max)
  bar:SetValue(cur)
  ShowNumber(bar.text, db.boxText, cur, max, kind == MANA and ManaPercent(unit) or nil)
end

local function UpdateBox(box, newUnit)
  local unit = box.unit
  if not UnitExists(unit) then
    box:SetAlpha(0)
    box.cast:Hide()
    return
  end
  box:SetAlpha(1)
  local enemy = UnitCanAttack("player", unit) and 1 or 0
  if box.cc then box.cc:SetAlpha((enemy == 1 or db.hotsOn) and 1 or 0) end
  if box.buffs then box.buffs:SetAlpha(enemy) end
  if box.control then box.control:SetAlpha(enemy) end
  local cur = UnitHealth(unit)
  box.health:SetMinMaxValues(0, UnitHealthMax(unit))
  box.health:SetValue(cur)
  ShowNumber(box.hp, db.boxText, cur, UnitHealthMax(unit), HealthPercent(unit))
  box.level:SetText(LevelText(unit))
  box.name:SetText((UnitName(unit)))
  local c = ThreatColor(unit) or BoxColor(unit)
  box.health:SetStatusBarColor(c[1], c[2], c[3])
  UpdateBoxPower(box)
  box.swords:SetShown(db.combatIcon and InCombat(unit) == true)
  if box.sap then sap.Update(box) end
  UpdateCast(box, newUnit)
end

---------------------------------------------------------------------------
-- Debuff and heal timers
-- The game finds your debuffs and heals on the unit and draws the icon and countdown itself. We
-- only say which unit, which spells and what an icon looks like, so the time shown is
-- the real one: it's shorter on diminishing returns and goes away if it breaks early.
-- There's one group per place in line; group 1 shows the first debuff you picked, etc.
-- Both kinds share one row: your debuffs can only be on enemies and your heals on friends,
-- so the row changes by itself with the target, also in combat.
---------------------------------------------------------------------------
local ccState = "not set up yet"
local NOTHING = { [1] = true }        -- a spell list that never matches

local function SizeAuraButton(entry, size)
  if entry.size == size then return end
  entry.button:SetSize(size, size)
  NumberFont(entry.cd, size)
  entry.size = size
end

local function DressAuraButton(list, button, size, r, g, b, thick)
  button:EnableMouse(false)
  local edge = button:CreateTexture(nil, "BACKGROUND")
  thick = thick or 1
  edge:SetPoint("TOPLEFT", -thick, thick)
  edge:SetPoint("BOTTOMRIGHT", thick, -thick)
  edge:SetColorTexture(r, g, b, 0.9)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints()
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  button:SetIcon(icon)
  local cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
  cd:SetAllPoints()
  cd:SetDrawEdge(false)
  cd:SetDrawBling(false)
  cd:SetReverse(true)
  cd:SetSwipeColor(0, 0, 0, 0.6)
  cd:SetHideCountdownNumbers(false)
  -- without this, the game drops the number on very short (diminished) stuns
  if cd.SetMinimumCountdownDuration then cd:SetMinimumCountdownDuration(0) end
  local entry = { button = button, cd = cd }
  SizeAuraButton(entry, size)
  button:SetDurationCooldown(cd)
  list[#list + 1] = entry
end

-- The ticked entries of a list, with every spell ID that counts.
local function AllRanks(info)
  local ids = {}
  for _, id in ipairs(info.ids) do ids[id] = true end
  local rank = KnownSpell(info.id)          -- in case Forever uses another ID for your rank
  if rank then ids[rank] = true end
  return ids
end

local function Enabled(saved, known)
  local list = {}
  for _, e in ipairs(saved) do
    local info = e.on and Find(known, e.id)
    if info then
      list[#list + 1] = { id = e.id, ids = AllRanks(info) }
    end
  end
  return list
end

-- One group per place in line. Groups can't be removed, so spare ones match nothing.
local function LayoutPlaces(c, prefix, filter, list, first, size, buttons, r, g, b)
  c.places = c.places or {}
  local have = c.places[prefix] or 0
  for i = 1, math.max(#list, have) do
    local key, filters = prefix .. i, { includeSpellIDs = list[i] and list[i].ids or NOTHING }
    local layout = { elementSpacing = 2, groupSpacing = 2, elementWidth = size, elementHeight = size, layoutIndex = first + i }
    if i > have then
      c:AddAuraGroup(key, filter, {
        maxFrameCount = 1,
        candidateFilters = filters,
        layout = layout,
        initializeFrame = function(button) Try("timer icon", DressAuraButton, buttons, button, size, r, g, b) end,
      })
      c.places[prefix] = i
    else
      c:SetAuraGroupCandidateFilters(key, filters)
      c:SetAuraGroupLayout(key, layout)
    end
  end
end

-- Stand-ins for the previews
local function LayoutSamples(samples, parent, list, size, r, g, b, place)
  for i = 1, math.max(#list, #samples) do
    local s = samples[i]
    if list[i] and not s then
      s = NewIcon(parent)
      s.cd:SetReverse(true)
      s.edge:SetColorTexture(r, g, b, 0.9)
      s:Hide()
      samples[i] = s
    end
    if list[i] then
      s.spell = list[i].id
      s.icon:SetTexture(SpellIcon(s.spell))
      s:SetSize(size, size)
      NumberFont(s.cd, size)
      place(s, (i - 1) * (size + 2))
    else
      s.spell = nil
    end
  end
end

local GREEN = { 0.25, 0.75, 0.35 }

local function LayoutDebuffs()
  local size, side = db.debuffSize, db.debuffSide
  local debuffs, hots = Enabled(db.debuffs, ns.DEBUFFS), db.hotsOn and Enabled(db.hots, ns.HOTS) or {}
  if db.controlOn then                      -- your roots and stuns go with the other crowd control
    local rest = {}
    for _, e in ipairs(debuffs) do if not ns.IsControl(e.id) then rest[#rest + 1] = e end end
    debuffs = rest
  end
  local flow = AnchorUtil and AnchorUtil.FlowDirection
  for _, box in ipairs(boxes) do
    local c = box.cc
    if not c then
      c = CreateFrame("AuraContainer", nil, box, "CustomAuraContainerTemplate")
      c:SetSize(1, 1)
      c:SetUnit(box.unit)
      box.cc = c
    end
    DebuffAnchor(c, box, 0)
    if flow then
      c:SetFlowLayoutAnchorPoint(side == "Left" and "TOPRIGHT" or side == "Above" and "BOTTOMLEFT" or "TOPLEFT")
      c:SetFlowLayoutGrowthDirection(side == "Left" and flow.Left or flow.Right, side == "Above" and flow.Up or flow.Down)
    end
    LayoutPlaces(c, "place", "HARMFUL|PLAYER", debuffs, 0, size, box.ccButtons, 0, 0, 0)
    LayoutPlaces(c, "hot", "HELPFUL|PLAYER", hots, 100, size, box.ccButtons, GREEN[1], GREEN[2], GREEN[3])
    for _, entry in ipairs(box.ccButtons) do SizeAuraButton(entry, size) end

    local function place(s, offset) DebuffAnchor(s, box, offset) end
    LayoutSamples(box.samples, box, debuffs, size, 0, 0, 0, place)
    LayoutSamples(box.hotSamples, box, hots, size, GREEN[1], GREEN[2], GREEN[3], place)
  end
  ccState = "ready"
end

---------------------------------------------------------------------------
-- Buffs on you: your own and other people's heals and shields, in a row above your bars
---------------------------------------------------------------------------
local mine = { buttons = {}, samples = {} }
ns.mine = mine
local OTHER_LENGTH, OTHER_MOST = 60, 4

local function LayoutMine()
  local size = db.mineSize
  local list = db.mineOn and Enabled(db.mine, ns.MINE) or {}
  local c = mine.auras
  if not c then
    c = CreateFrame("AuraContainer", nil, mine.frame, "CustomAuraContainerTemplate")
    c:SetSize(1, 1)
    c:SetPoint("BOTTOMLEFT", mine.frame, "BOTTOMLEFT")
    c:SetUnit("player")
    local flow = AnchorUtil and AnchorUtil.FlowDirection
    if flow then
      c:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
      c:SetFlowLayoutGrowthDirection(flow.Right, flow.Up)
    end
    mine.auras = c
  end
  mine.frame:SetSize(db.width, size)
  LayoutPlaces(c, "mine", "HELPFUL", list, 0, size, mine.buttons, GREEN[1], GREEN[2], GREEN[3])

  -- Whatever else is short, at the end of the row. Leaves out the whole list above, so
  -- something you unticked there doesn't come back here.
  local others = { maxDuration = OTHER_LENGTH, excludeSpellIDs = ns.Copy(ns.class.hidden or {}) }
  for _, info in ipairs(ns.MINE) do
    for _, id in ipairs(info.ids) do others.excludeSpellIDs[id] = true end
    local rank = KnownSpell(info.id)
    if rank then others.excludeSpellIDs[rank] = true end
  end
  local layout = { elementSpacing = 2, groupSpacing = 2, elementWidth = size, elementHeight = size, layoutIndex = 200 }
  if not mine.other then
    c:AddAuraGroup("other", "HELPFUL", {
      maxFrameCount = OTHER_MOST,
      candidateFilters = others,
      layout = layout,
      initializeFrame = function(button) Try("timer icon", DressAuraButton, mine.buttons, button, size, GREEN[1], GREEN[2], GREEN[3]) end,
    })
    mine.other = true
  else
    c:SetAuraGroupCandidateFilters("other", others)
    c:SetAuraGroupLayout("other", layout)
  end
  c:SetAuraGroupEnabled("other", db.mineOn and db.mineOther)
  for _, entry in ipairs(mine.buttons) do SizeAuraButton(entry, size) end
  LayoutSamples(mine.samples, mine.frame, list, size, GREEN[1], GREEN[2], GREEN[3], function(s, offset)
    s:ClearAllPoints()
    s:SetPoint("BOTTOMLEFT", mine.frame, "BOTTOMLEFT", offset, 0)
  end)
end

-- Debuffs on you, from the right end of the same line. The game doesn't let addons pick these by
-- spell, so nobody can build a "move now" alarm, only by kind.
local harm = { buttons = {}, samples = {} }
ns.harm = harm
local HARM_SAMPLES = { { id = 11196 }, { id = 6788 } }       -- Recently Bandaged, Weakened Soul

local function LayoutHarm()
  local size = db.mineSize
  local filters = { isBossAura = db.harmKind == "From bosses" or nil }
  local layout = { elementSpacing = 2, elementWidth = size, elementHeight = size }
  local c = harm.auras
  if not c then
    c = CreateFrame("AuraContainer", nil, harm.frame, "CustomAuraContainerTemplate")
    c:SetSize(1, 1)
    c:SetPoint("BOTTOMRIGHT", harm.frame, "BOTTOMRIGHT")
    c:SetUnit("player")
    local flow = AnchorUtil and AnchorUtil.FlowDirection
    if flow then
      c:SetFlowLayoutAnchorPoint("BOTTOMRIGHT")
      c:SetFlowLayoutGrowthDirection(flow.Left, flow.Up)
    end
    c:AddAuraGroup("harm", "HARMFUL", {
      maxFrameCount = db.harmMax,
      candidateFilters = filters,
      layout = layout,
      initializeFrame = function(button) Try("debuff icon", DressAuraButton, harm.buttons, button, size, HARM[1], HARM[2], HARM[3]) end,
    })
    harm.auras = c
  end
  harm.frame:SetSize(db.harmMax * (size + 2) - 2, size)
  c:SetAuraGroupEnabled("harm", db.harmOn)
  c:SetAuraGroupMaxFrameCount("harm", db.harmMax)
  c:SetAuraGroupCandidateFilters("harm", filters)
  c:SetAuraGroupLayout("harm", layout)
  for _, entry in ipairs(harm.buttons) do SizeAuraButton(entry, size) end
  local shown = {}
  for i = 1, db.harmOn and math.min(db.harmMax, #HARM_SAMPLES) or 0 do shown[i] = HARM_SAMPLES[i] end
  LayoutSamples(harm.samples, harm.frame, shown, size, HARM[1], HARM[2], HARM[3], function(s, offset)
    s:ClearAllPoints()
    s:SetPoint("BOTTOMRIGHT", harm.frame, "BOTTOMRIGHT", -offset, 0)
  end)
end

---------------------------------------------------------------------------
-- Eclipse: a buff on you, one stack per charge. The game fills the bar itself, so it
-- works while the count is hidden from us. It covers the empty bar while it's up.
---------------------------------------------------------------------------
local ecl = { ticks = {} }
ns.ecl = ecl

local ECLIPSE = { [408255] = true }

local function DressEclipse(button)
  button:EnableMouse(false)
  button:SetAllPoints(bars.eclipse)
  ecl.back = button:CreateTexture(nil, "BACKGROUND")
  ecl.back:SetAllPoints()
  ecl.fill = CreateFrame("StatusBar", nil, button)
  ecl.fill:SetAllPoints()
  ecl.fill:SetStatusBarTexture(texturePath)
  button:SetApplicationBar(ecl.fill, { minApplications = 0, maxApplications = MAX_ECLIPSE })
end

local function LayoutEclipse()
  if not ecl.frame then
    if not bars.eclipseOn then return end
    local c = CreateFrame("AuraContainer", nil, root, "CustomAuraContainerTemplate")
    c:SetSize(1, 1)
    c:SetPoint("TOPLEFT", root, "TOPLEFT")
    c:SetFrameLevel(bars.eclipse:GetFrameLevel() + 5)
    c:SetUnit("player")
    c:AddAuraSlot("eclipse", "HELPFUL", {
      candidateFilters = { includeSpellIDs = ECLIPSE },
      initializeFrame = function(button) Try("Eclipse", DressEclipse, button) end,
    })
    ecl.frame = c
  end
  ecl.frame:SetAuraSlotEnabled("eclipse", bars.eclipseOn)
  if not ecl.fill then return end
  local c = db.colors.eclipse
  local alpha = BarAlpha()
  ecl.back:SetColorTexture(c[1] * 0.18, c[2] * 0.18, c[3] * 0.18, alpha * alpha)
  ecl.fill:SetStatusBarTexture(texturePath)
  ecl.fill:SetStatusBarColor(c[1], c[2], c[3], alpha)
  LayoutTicks(ecl.fill, ecl.ticks, db.width)
end

---------------------------------------------------------------------------
-- Slice and Dice: a buff on you, so the game draws its bar and countdown like the
-- debuffs. It covers the empty bar while it's up.
---------------------------------------------------------------------------
local snd = {}

local function DressSnd(button)
  button:EnableMouse(false)
  button:SetAllPoints(bars.snd)
  snd.back = button:CreateTexture(nil, "BACKGROUND")
  snd.back:SetAllPoints()
  snd.fill = CreateFrame("StatusBar", nil, button)
  snd.fill:SetAllPoints()
  snd.fill:SetStatusBarTexture(texturePath)
  snd.cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
  snd.cd:SetAllPoints()
  snd.cd:SetDrawSwipe(false)
  snd.cd:SetDrawEdge(false)
  snd.cd:SetDrawBling(false)
  snd.cd:SetHideCountdownNumbers(false)
  if snd.cd.SetMinimumCountdownDuration then snd.cd:SetMinimumCountdownDuration(0) end
  button:SetDurationBar(snd.fill, { direction = Enum.StatusBarTimerDirection.RemainingTime })
  button:SetDurationCooldown(snd.cd)
end

local function LayoutSnd()
  if not snd.frame then
    if not bars.sndOn then return end
    local ids = { [5171] = true, [6774] = true }
    local known = KnownSpell(5171)
    if known then ids[known] = true end
    local c = CreateFrame("AuraContainer", nil, root, "CustomAuraContainerTemplate")
    c:SetSize(1, 1)
    c:SetPoint("TOPLEFT", root, "TOPLEFT")
    c:SetFrameLevel(bars.snd:GetFrameLevel() + 5)
    c:SetUnit("player")
    c:AddAuraSlot("snd", "HELPFUL", {
      candidateFilters = { includeSpellIDs = ids },
      initializeFrame = function(button) Try("Slice and Dice", DressSnd, button) end,
    })
    snd.frame = c
  end
  snd.frame:SetAuraSlotEnabled("snd", bars.sndOn)
  if not snd.fill then return end
  local c = db.colors.snd
  local alpha = BarAlpha()
  snd.back:SetColorTexture(c[1] * 0.18, c[2] * 0.18, c[3] * 0.18, alpha * alpha)
  snd.cd:SetAlpha(TextAlpha())
  snd.fill:SetStatusBarTexture(texturePath)
  snd.fill:SetStatusBarColor(c[1], c[2], c[3], alpha)
  local number = snd.cd.GetCountdownFontString and snd.cd:GetCountdownFontString()
  if number then SetFont(number, math.max(8, math.min(db.textSize, db.sndH + 1))) end
end

---------------------------------------------------------------------------
-- Enemy buffs
-- Drawn by the game like the debuffs. It doesn't let addons pick enemy buffs by name,
-- but it does allow a length limit, which leaves shields, heals and defensives and
-- drops the long ones everybody walks around with.
---------------------------------------------------------------------------
local SHORT = 120
local BLUE = { 0.25, 0.55, 0.95 }
local PURPLE = { 0.82, 0.45, 1.00 }
local BUFF_SAMPLES = { 17, 11426, 5277 }     -- Power Word: Shield, Ice Barrier, Evasion
local SAMPLE_MAGIC = { true, true, false }
local MAGIC = { Magic = true }               -- what a dispel, Purge or Spellsteal can take

local function LayoutBuffs()
  local size = db.buffSize
  -- sharing the line with your timers they start from the right, so yours get the left
  local line = db.buffLine
  local drop = 4 + (line and db.debuffSide == "Below" and db.debuffSize + 4 or 0)
  local function place(frame, box, offset, up)
    frame:ClearAllPoints()
    if line then frame:SetPoint("TOPLEFT", RowOwner(box), "BOTTOMLEFT", 1 + offset, (up or 0) - drop)
    else frame:SetPoint("TOPRIGHT", RowOwner(box), "BOTTOMRIGHT", -1 - offset, (up or 0) - drop) end
  end
  local flow = AnchorUtil and AnchorUtil.FlowDirection
  local layout = { elementSpacing = 2, elementWidth = size, elementHeight = size }
  -- Magic ones are a group of their own, in front. Each group may fill the whole row, and the window
  -- they sit in cuts off what's over the limit, so the others only get the room that's left.
  local longest = db.buffShort and SHORT or nil
  local magicLayout = ns.Copy(layout)
  magicLayout.layoutIndex, layout.layoutIndex = 1, 2
  magicLayout.groupSpacing, layout.groupSpacing = 2, 2
  local magic = { maxDuration = longest, includeDispelTypes = MAGIC }
  local filters = { maxDuration = longest, excludeDispelTypes = db.buffMagic and MAGIC or nil }
  for _, box in ipairs(boxes) do
    local c = box.buffs
    if not c and db.buffs then
      box.buffWindow = CreateFrame("Frame", nil, box)
      box.buffWindow:SetClipsChildren(true)
      c = CreateFrame("AuraContainer", nil, box.buffWindow, "CustomAuraContainerTemplate")
      c:SetSize(1, 1)
      c:SetUnit(box.unit)
      c:AddAuraGroup("magic", "HELPFUL", {
        maxFrameCount = db.buffMax,
        candidateFilters = magic,
        layout = magicLayout,
        initializeFrame = function(button)
          Try("buff icon", DressAuraButton, box.buffButtons, button, size, PURPLE[1], PURPLE[2], PURPLE[3], 2)
        end,
      })
      c:AddAuraGroup("buffs", "HELPFUL", {
        maxFrameCount = db.buffMax,
        candidateFilters = filters,
        layout = layout,
        initializeFrame = function(button)
          Try("buff icon", DressAuraButton, box.buffButtons, button, size, BLUE[1], BLUE[2], BLUE[3])
        end,
      })
      box.buffs = c
    end
    if c then
      place(box.buffWindow, box, -2, 2)                   -- 2 around the icons, for their edges
      box.buffWindow:SetSize(db.buffMax * (size + 2) + 2, size + 4)
      c:ClearAllPoints()
      if line then c:SetPoint("TOPLEFT", box.buffWindow, "TOPLEFT", 2, -2)
      else c:SetPoint("TOPRIGHT", box.buffWindow, "TOPRIGHT", -2, -2) end
      if flow then
        c:SetFlowLayoutAnchorPoint(line and "TOPLEFT" or "TOPRIGHT")
        c:SetFlowLayoutGrowthDirection(line and flow.Right or flow.Left, flow.Down)
      end
      c:SetAuraGroupEnabled("magic", db.buffs and db.buffMagic)
      c:SetAuraGroupMaxFrameCount("magic", db.buffMax)
      c:SetAuraGroupCandidateFilters("magic", magic)
      c:SetAuraGroupLayout("magic", magicLayout)
      c:SetAuraGroupEnabled("buffs", db.buffs)
      c:SetAuraGroupMaxFrameCount("buffs", db.buffMax)
      c:SetAuraGroupCandidateFilters("buffs", filters)
      c:SetAuraGroupLayout("buffs", layout)
      for _, entry in ipairs(box.buffButtons) do SizeAuraButton(entry, size) end
    end
    for i, id in ipairs(BUFF_SAMPLES) do
      local s = box.buffSamples[i]
      if not s then
        s = NewIcon(box)
        s.icon:SetTexture(SpellIcon(id))
        s.cd:SetReverse(true)
        box.buffSamples[i] = s
      end
      local special = db.buffMagic and SAMPLE_MAGIC[i]
      local color, thick = special and PURPLE or BLUE, special and 2 or 1
      s.edge:SetColorTexture(color[1], color[2], color[3], 0.9)
      s.edge:SetPoint("TOPLEFT", -thick, thick)
      s.edge:SetPoint("BOTTOMRIGHT", thick, -thick)
      s.spell = db.buffs and i <= db.buffMax and id or nil
      s:SetSize(size, size)
      NumberFont(s.cd, size)
      place(s, box, (i - 1) * (size + 2))
    end
  end
end

---------------------------------------------------------------------------
-- Crowd control on an enemy, yours first and then anyone's, with an orange edge. It sits beside
-- the box, away from your other timers. Unticked in your debuff list, yours is hidden here too.
---------------------------------------------------------------------------
local ORANGE = { 1.00, 0.55, 0.05 }
local CONTROL_MOST = 2                       -- of each kind
local CONTROL_GROUPS = {              -- "more": in our list, but not marked as control by the game
  { "yours", "HARMFUL|CROWD_CONTROL|INCLUDE_NAME_PLATE_ONLY|PLAYER" },
  { "yoursMore", "HARMFUL|INCLUDE_NAME_PLATE_ONLY|!CROWD_CONTROL|PLAYER" },
  { "theirs", "HARMFUL|CROWD_CONTROL|INCLUDE_NAME_PLATE_ONLY|!PLAYER" },
  { "more", "HARMFUL|INCLUDE_NAME_PLATE_ONLY|!CROWD_CONTROL|!PLAYER" },
}

-- Above the box when your timers have the right side to themselves, otherwise beside it.
local function ControlAbove() return db.debuffSide == "Right" and not db.debuffsUnder end

local function ControlAnchor(frame, box, offset)
  frame:ClearAllPoints()
  if ControlAbove() then frame:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 1 + offset, 5)
  else frame:SetPoint("TOPLEFT", box, "TOPRIGHT", 6 + offset, 0) end
end

local function LayoutControl()
  local size = db.controlSize
  local flow = AnchorUtil and AnchorUtil.FlowDirection
  local listed, mine, hidden = {}, {}, {}
  for _, id in ipairs(ns.CONTROL) do listed[id], mine[id] = true, true end
  for _, e in ipairs(db.debuffs) do
    local info = Find(ns.DEBUFFS, e.id)
    if info then
      -- the rest of the list stays in the debuff row, even if the game calls it control
      local here = e.on and ns.IsControl(e.id)
      for id in pairs(AllRanks(info)) do mine[id], hidden[id] = here or nil, not here or nil end
    end
  end
  local filters = { yours = { excludeSpellIDs = hidden }, yoursMore = { includeSpellIDs = mine },
    theirs = {}, more = { includeSpellIDs = listed } }
  for _, box in ipairs(boxes) do
    local c = box.control
    if not c and db.controlOn then
      c = CreateFrame("AuraContainer", nil, box, "CustomAuraContainerTemplate")
      c:SetSize(1, 1)
      c:SetUnit(box.unit)
      box.control = c
    end
    if c then
      ControlAnchor(c, box, 0)
      if flow then
        local up = ControlAbove()
        c:SetFlowLayoutAnchorPoint(up and "BOTTOMLEFT" or "TOPLEFT")
        c:SetFlowLayoutGrowthDirection(flow.Right, up and flow.Up or flow.Down)
      end
      c.made = c.made or {}
      for i, group in ipairs(CONTROL_GROUPS) do
        local key = group[1]
        local layout = { elementSpacing = 3, groupSpacing = 3, elementWidth = size, elementHeight = size, layoutIndex = i }
        if not c.made[key] then
          c:AddAuraGroup(key, group[2], {
            maxFrameCount = CONTROL_MOST,
            candidateFilters = filters[key],
            layout = layout,
            initializeFrame = function(button)
              Try("control icon", DressAuraButton, box.controlButtons, button, size, ORANGE[1], ORANGE[2], ORANGE[3], 2)
            end,
          })
          c.made[key] = true
        else
          c:SetAuraGroupCandidateFilters(key, filters[key])
          c:SetAuraGroupLayout(key, layout)
        end
        c:SetAuraGroupEnabled(key, db.controlOn)
      end
      for _, entry in ipairs(box.controlButtons) do SizeAuraButton(entry, size) end
    end
    for i, id in ipairs(ns.class.controlSamples) do
      local s = box.controlSamples[i]
      if not s then
        s = NewIcon(box)
        s.edge:ClearAllPoints()
        s.edge:SetPoint("TOPLEFT", -2, 2)
        s.edge:SetPoint("BOTTOMRIGHT", 2, -2)
        s.edge:SetColorTexture(ORANGE[1], ORANGE[2], ORANGE[3], 0.9)
        s.icon:SetTexture(SpellIcon(id))
        s.cd:SetReverse(true)
        s:Hide()
        box.controlSamples[i] = s
      end
      s.spell = db.controlOn and id or nil
      s:SetSize(size, size)
      NumberFont(s.cd, size)
      ControlAnchor(s, box, (i - 1) * (size + 3))
    end
  end
end

-- Containers don't notice a new target or focus on their own.
local function RescanAuras(box)
  if box.cc then Try("debuff rescan", box.cc.UpdateAllAuras, box.cc) end
  if box.buffs then Try("buff rescan", box.buffs.UpdateAllAuras, box.buffs) end
  if box.control then Try("control rescan", box.control.UpdateAllAuras, box.control) end
end

---------------------------------------------------------------------------
-- Target of target: a slim bar with just a name, above the left end of the target box, and
-- the same for your focus. It gets a gold edge when it's you.
---------------------------------------------------------------------------
local TOT_H = 13
local tots = {}
ns.tots = tots

local function BuildTot(box, pos)
  local tot = CreateFrame("Frame", nil, base)
  tot.box, tot.unit, tot.pos = box, box.unit .. "target", pos
  tot.bar = NewBar(tot)
  tot.bar:SetAllPoints()
  tot.you = tot.bar:CreateTexture(nil, "BACKGROUND", nil, -3)
  tot.you:SetPoint("TOPLEFT", -3, 3)
  tot.you:SetPoint("BOTTOMRIGHT", 3, -3)
  tot.you:SetColorTexture(1, 0.80, 0.20)
  local shade = tot.bar:CreateTexture(nil, "OVERLAY")
  shade:SetAllPoints()
  shade:SetColorTexture(0, 0, 0, 0.25)
  tot.name = NewText(tot.bar, "LEFT", 4)
  tot.name:SetPoint("RIGHT", tot.bar, "RIGHT", -4, 0)
  tot.name:SetJustifyH("LEFT")
  tot.name:SetWordWrap(false)
  tots[#tots + 1] = tot
end

-- How far above its box it sits, clear of anything else up there.
local function TotLift()
  local up = db.debuffSide == "Above" and db.debuffSize + 8 or 5
  if ControlAbove() and db.controlOn then up = db.controlSize + 11 end
  return up
end

local function PlaceTots()
  for _, tot in ipairs(tots) do
    local pos = db.pos[tot.pos]
    tot:ClearAllPoints()
    tot:SetPoint("BOTTOMLEFT", tot.box, "TOPLEFT", pos[1], TotLift() + pos[2])
  end
end

local function LayoutTot(tot)
  tot:SetSize(math.min(100, db.boxWidth - 32), TOT_H)       -- the right end is for the kill marker
  StyleBar(tot.bar, db.colors.enemy, 7)                            -- 7: too slim for the ornate border
  tot.bar.back:SetColorTexture(0.07, 0.07, 0.08, 0.9)
  SetFont(tot.name, math.max(8, math.min(db.textSize - 1, 11)))
  tot:SetShown(db.totOn)
end

-- The game may refuse this unit's health to addons, for instance in PvP. Then the bar stays full.
local function TotHealth(tot)
  tot.bar:SetMinMaxValues(0, UnitHealthMax(tot.unit))
  tot.bar:SetValue(UnitHealth(tot.unit))
end

local function UpdateTot(tot)
  if not db.totOn then return end
  local unit = tot.unit
  local yourself = UnitIsUnit(tot.box.unit, "player")     -- targeting yourself: nothing to tell
  if not UnitExists(unit) or not Secret(yourself) and yourself then
    tot:SetAlpha(0)
    return
  end
  tot:SetAlpha(1)
  tot.name:SetText((UnitName(unit)))
  local c = BoxColor(unit)
  tot.bar:SetStatusBarColor(c[1], c[2], c[3])
  if not pcall(TotHealth, tot) then
    tot.bar:SetMinMaxValues(0, 1)
    tot.bar:SetValue(1)
  end
  local you = UnitIsUnit(unit, "player")
  if Has(you) then tot.you:SetAlphaFromBoolean(you) else tot.you:SetAlpha(0) end
end

local STEPS = { "safe", "close", "over", "bad" }

local function PreviewTot(tot, t)
  local you = t % 8 >= 4
  tot:SetAlpha(1)
  tot.name:SetText(you and (UnitName("player")) or tot.box.label .. "'s target")
  local c = db.classColors and ClassColor(you and ns.classToken or "WARRIOR") or you and db.colors.friend or db.colors.enemy
  tot.bar:SetStatusBarColor(c[1], c[2], c[3])
  tot.bar:SetMinMaxValues(0, 1)
  tot.bar:SetValue(0.8)
  tot.you:SetAlpha(you and 1 or 0)
end

---------------------------------------------------------------------------
-- Unit buttons
-- An invisible button over each box tells the game which unit is under the mouse, so
-- mouseover macros work on it, like on the default frames. The game locks these (and
-- what they're attached to) in combat. That's why the boxes hang on a frame of their own:
-- the bars and cooldowns aren't attached to it, so those can change at any time.
---------------------------------------------------------------------------
local function LayoutButtons()
  for _, box in ipairs({ boxes[1], boxes[2], tots[1], tots[2] }) do
    local unit, b = box.unit, box.button
    if not b then
      b = CreateFrame("Button", "AyaUI_" .. unit, box, "SecureUnitButtonTemplate")
      b:SetAllPoints(box)
      b:SetFrameLevel(box:GetFrameLevel() + 10)
      b:RegisterForClicks("AnyUp")
      b:SetAttribute("unit", unit)
      b:SetAttribute("*type1", "target")
      b:SetAttribute("*type2", "togglemenu")
      local glow = b:CreateTexture(nil, "HIGHLIGHT")
      glow:SetAllPoints()
      glow:SetColorTexture(1, 1, 1, 0.15)
      b:SetScript("OnDragStart", function() ns.StartDrag(box, box.place) end)
      b:SetScript("OnDragStop", function() ns.StopDrag() end)
      box.button = b
    end
    -- there only when the box can be seen, so it never blocks clicks while invisible
    local rule = db.alwaysShow and ("[@%s,exists] show; hide"):format(unit) or ("[@%s,noexists] hide; "):format(unit) .. ShowRule()
    if box.box and not db.totOn then rule = "hide" end
    if b.rule ~= rule then
      b.rule = rule
      RegisterStateDriver(b, "visibility", rule)
    end
  end
end

---------------------------------------------------------------------------
-- Test and move previews: made-up values, so you can see everything without a fight
---------------------------------------------------------------------------
ns.testing = false
local previewing = false
local previewStart = 0

local function RunSamples(list, now, most)
  for n, s in ipairs(list) do
    local on = s.spell ~= nil and (not most or n <= most)
    s:SetShown(on)
    local length = 5 + n * 2
    if on and (not s.ends or now >= s.ends) then
      s.ends = now + length
      s.cd:SetCooldown(now, length)
    end
  end
end

-- With heal timers on, a healer's pretend target is a friend; everything else is an enemy.
local function Preview(now)
  local t = now - previewStart
  root:SetAlpha(1)
  base:SetAlpha(1)
  for i, tot in ipairs(tots) do PreviewTot(tot, t + i * 4) end
  local hp = math.floor(70 + 30 * math.cos(t * 0.5))
  bars.health:SetMinMaxValues(0, 100)
  bars.health:SetValue(hp)
  ShowNumber(bars.health.text, db.barText, hp * 40, 4000, hp)
  if uses.mana then
    local mana = math.floor(100 - (t * 4) % 90)
    bars.mana:SetMinMaxValues(0, 100)
    bars.mana:SetValue(mana)
    ShowNumber(bars.mana.text, db.barText, mana * 50, 5000, mana)
    bars.cost:SetMinMaxValues(0, 100)
    bars.cost:SetValue(15)
    bars.cost:SetShown(db.manaCost and t % 5 < 3)        -- a pretend cast
  end
  if bars.eclipseOn then bars.eclipse:SetValue(math.floor(t) % (MAX_ECLIPSE + 1)) end
  if uses.combo then ShowCombo(math.floor(t) % 6) end
  if uses.power then
    bars.power:SetAlpha(1)
    local power = math.floor((t * 12) % 101)
    bars.power:SetMinMaxValues(0, 100)
    bars.power:SetValue(power)
    ShowNumber(bars.power.text, db.barText, power, 100)
  end
  if uses.energy then
    local energy = math.floor((t * 20) % 101)
    bars.energy:SetMinMaxValues(0, 100)
    bars.energy:SetValue(energy)
    ShowNumber(bars.energy.text, db.barText, energy, 100)
  end
  if bars.swingOn then
    bars.main:SetValue(t % 2 / 2)
    bars.off:SetValue(t % 1.7 / 1.7)
    bars.ranged:SetValue(t % 2.6 / 2.6)
    bars.off:Show()
    bars.ranged:Show()
  end
  if bars.sndOn then
    local left = 12 - t % 14                      -- runs for 12 seconds, then down for 2
    bars.snd:SetValue(math.max(0, left / 12))
    bars.snd.text:SetText(left > 0 and math.ceil(left) or "Slice and Dice")
  end
  RunSamples(mine.samples, now, 5)
  RunSamples(harm.samples, now)
  for i, box in ipairs(boxes) do
    local canKick = i == 1
    local friend = canKick and ns.class.healers and ns.class.healers[ns.spec] and db.hotsOn
    box:SetAlpha(1)
    box.level:SetText(canKick and "|cffffff0060|r" or "|cffff303062+|r")
    local mob = not canKick and db.threat              -- the focus is a boss, to show the threat colors
    box.name:SetText(friend and "Friend" or mob and "Boss" or box.label)
    if canKick then ShowNumber(box.hp, db.boxText, 2840, 4369, 65) else ShowNumber(box.hp, db.boxText, 111000, 123333, 90) end
    box.health:SetMinMaxValues(0, 1)
    box.health:SetValue(canKick and 0.65 or 0.9)
    local look = db.classColors and ClassColor(friend and "WARRIOR" or canKick and "MAGE" or "PRIEST") or friend and db.colors.friend or db.colors.enemy
    if mob then look = THREAT[STEPS[math.floor(t / 2) % #STEPS + 1]] end
    box.health:SetStatusBarColor(look[1], look[2], look[3])
    local caster = canKick and not friend
    box.swords:SetShown(db.combatIcon and not canKick)
    if box.sap then if db.sapIcon then sap.Paint(box.sap, canKick, true) else box.sap:Hide() end end
    box.power:SetAlpha(1)
    ColorPower(box.power, caster and MANA or RAGE)
    box.power:SetMinMaxValues(0, 100)
    box.power:SetValue(caster and 70 or 45)
    if caster then ShowNumber(box.power.text, db.boxText, 2310, 3300, 70) else ShowNumber(box.power.text, db.boxText, 45, 100) end
    local c = canKick and db.colors.cast or db.colors.noKick
    box.fakeCast:SetStatusBarColor(c[1], c[2], c[3])
    box.fakeCast.text:SetText(canKick and "Heal (can interrupt)" or "Bomb (can't interrupt)")
    box.fakeCast:SetValue(t % 3 / 3)
    if friend then
      RunSamples(box.hotSamples, now)
    else
      RunSamples(box.samples, now, 4)
      RunSamples(box.buffSamples, now)
      RunSamples(box.controlSamples, now)
    end
  end
  for i, f in ipairs(cdIcons) do
    if f.spell or f.item then
      local length = 5 + i * 1.5
      local at = t % (length + 2.5)                 -- on cooldown, then ready for a bit
      if at < length and not f.active then f.cd:SetCooldown(now - at, length) end
      PaintCooldown(f, at < length, now)
    end
  end
end

-- Unlocked, every piece can be dragged with the left button, only out of combat so it can't
-- happen by accident in a fight. The boxes' own buttons take the drag, so a plain click still
-- targets; the rest has an invisible catcher that shows an outline under the mouse.
local hudShown = true
local function UpdateMovers()
  local on = ns.account.unlocked and not Locked()
  for _, m in ipairs(ns.movers) do
    local show = on and hudShown
    if m.piece.unit then show = show and ns.testing and (not m.piece.box or db.totOn) end
    if show and not m.passes then
      m.passes = true
      m:SetPassThroughButtons("RightButton", "MiddleButton")       -- still turn the camera
    end
    m:SetShown(show or false)
  end
  if InCombatLockdown() then return end
  for _, m in ipairs(ns.movers) do
    local button = m.piece.button
    if button and button.drags ~= on then
      button.drags = on
      if on then button:RegisterForDrag("LeftButton") else button:RegisterForDrag() end
    end
  end
  for _, button in ipairs(ns.clickButtons) do
    if button.drags ~= on then
      button.drags = on
      if on then button:RegisterForDrag("LeftButton") else button:RegisterForDrag() end
    end
  end
end

local function SetPreview()
  local on = ns.testing
  if on and not previewing then previewStart = GetTime() end
  previewing = on
  if ecl.frame then ecl.frame:SetAlpha(on and 0 or 1) end
  if snd.frame then snd.frame:SetAlpha(on and 0 or 1) end
  if mine.auras then mine.auras:SetAlpha(on and 0 or 1) end
  if harm.auras then harm.auras:SetAlpha(on and 0 or 1) end
  if not on then
    if uses.eclipse then bars.eclipse:SetValue(0) end
    if uses.mana then bars.cost:Hide() end
  end
  if uses.snd then
    if not on then
      bars.snd:SetValue(0)
      bars.snd.text:SetText("Slice and Dice")
    end
    -- it would shine through the running timer on a see-through bar
    bars.snd.text:SetAlpha((on or BarAlpha("snd") >= 1) and TextAlpha("snd") or 0)
  end
  for _, s in ipairs(mine.samples) do s.ends = nil s:SetShown(false) end
  for _, s in ipairs(harm.samples) do s.ends = nil s:SetShown(false) end
  for _, box in ipairs(boxes) do
    box.cast:Hide()
    box.fakeCast:SetShown(on)
    if box.cc then box.cc:SetAlpha(on and 0 or 1) end
    if box.buffs then box.buffs:SetAlpha(on and 0 or 1) end
    if box.control then box.control:SetAlpha(on and 0 or 1) end
    for _, list in ipairs({ box.samples, box.hotSamples, box.buffSamples, box.controlSamples }) do
      for _, s in ipairs(list) do s.ends = nil s:SetShown(false) end
    end
  end
  for _, f in ipairs(cdIcons) do f.active, f.readyAt, f.start = nil, nil, nil f.cd:Clear() end
  if on then hudShown = true end
  UpdateMovers()
end

function ns.SetTesting(on)
  if on and Locked() then Print("the test has to wait until after the fight.") return end
  ns.testing = on
  SetPreview()
  if ns.RefreshOptions then ns.RefreshOptions() end
end

function ns.IsUnlocked() return ns.account.unlocked end

function ns.SetUnlocked(on)
  ns.account.unlocked = on
  UpdateMovers()
  Print(on and "unlocked. Drag any piece with the left mouse button when you're out of combat."
    or "locked.")
  if ns.RefreshOptions then ns.RefreshOptions() end
end

-- Moves one piece along with the mouse. Your bars carry everything attached to them along.
local dragger
local function StopDrag()
  dragger:SetScript("OnUpdate", nil)
  dragger.piece = nil
end
local function StartDrag(frame, place)
  if Locked() or not ns.IsUnlocked() then return end
  local scale = frame:GetEffectiveScale()
  local cx, cy = GetCursorPosition()
  local get, set = place()
  local x0, y0 = get()
  dragger.piece = frame
  dragger:SetScript("OnUpdate", function()
    if Locked() or not IsMouseButtonDown("LeftButton") then StopDrag() return end
    local nx, ny = GetCursorPosition()
    set(x0 + (nx - cx) / scale, y0 + (ny - cy) / scale)
    ns.Place()
  end)
end

ns.StartDrag, ns.StopDrag = StartDrag, StopDrag

local function BuildMovers()
  dragger = CreateFrame("Frame")
  ns.movers = {}
  local function add(frame, label, place, under)
    local m = CreateFrame("Frame", nil, UIParent)
    m:SetFrameStrata("LOW")                              -- anything else in the same spot goes first
    m:SetPoint("TOPLEFT", frame, "TOPLEFT", -2, 2)
    m:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 2, -2)
    m:EnableMouse(true)
    m:RegisterForDrag("LeftButton")
    local hint = CreateFrame("Frame", nil, m)
    hint:SetFrameStrata("HIGH")
    hint:SetAllPoints()
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
      local line = hint:CreateTexture(nil, "OVERLAY")
      line:SetColorTexture(1, 1, 1, 0.8)
      line:SetPoint(side[1])
      line:SetPoint(side[2])
      line:SetSize(1, 1)
    end
    local text = hint:CreateFontString(nil, "OVERLAY")
    text:SetFont(GAME_FONT, 11, "OUTLINE")
    if under == "right" then text:SetPoint("LEFT", hint, "RIGHT", 4, 0)
    elseif under then text:SetPoint("TOP", hint, "BOTTOM", 0, -2) else text:SetPoint("BOTTOM", hint, "TOP", 0, 2) end
    text:SetText(label)
    hint:Hide()
    m:SetScript("OnEnter", function() hint:Show() end)
    m:SetScript("OnLeave", function() if dragger.piece ~= frame then hint:Hide() end end)
    m:SetScript("OnDragStart", function() StartDrag(frame, place) end)
    m:SetScript("OnDragStop", function()
      StopDrag()
      if not m:IsMouseOver() then hint:Hide() end
    end)
    m:SetScript("OnHide", function()
      hint:Hide()
      if dragger.piece == frame and not frame.unit then StopDrag() end
    end)
    m:Hide()
    m.piece, m.hint, m.place = frame, hint, place
    frame.place = place
    ns.movers[#ns.movers + 1] = m
  end
  local function piece(key)
    return function()
      return function() return db.pos[key][1], db.pos[key][2] end,
        function(x, y) db.pos[key][1], db.pos[key][2] = x, y end
    end
  end
  add(root, "Your bars", function()
    return function() return db.x, db.y end, function(x, y) db.x, db.y = x, y end
  end)
  add(cdFrame, "Cooldowns", function()
    if not db.cdOwn then return piece("cooldowns")() end
    return function() return db.cdSpot[1] / db.scale, db.cdSpot[2] / db.scale end,
      function(x, y) db.cdSpot = { x * db.scale, y * db.scale } end
  end)
  add(mine.frame, "Buffs on you", piece("mine"))
  add(harm.frame, "Debuffs on you", piece("harm"))
  add(boxes[1], "Target", piece("target"), "right")
  add(boxes[2], "Focus", piece("focus"), true)
  add(tots[1], "Target of target", piece("tot"))
  add(tots[2], "Focus's target", piece("focustot"), "right")
end

---------------------------------------------------------------------------
-- Putting it together
---------------------------------------------------------------------------
local function Enemy(unit)
  return UnitExists(unit) and UnitCanAttack("player", unit) and not UnitIsDead(unit)
end

local function Friend(unit)
  return UnitExists(unit) and UnitCanAssist("player", unit) and not UnitIsDead(unit)
end

local function UpdateVisibility()
  local show = db.alwaysShow or UnitAffectingCombat("player") or IsStealthed() or Enemy("target") or Enemy("focus")
    or db.showFriend and (Friend("target") or Friend("focus"))
  -- Transparent rather than hidden, so the timers keep running underneath.
  -- unlocked with the settings open, so there's something to drag
  show = show or ns.optionsOpen and ns.IsUnlocked()
  root:SetAlpha(show and 1 or 0)
  base:SetAlpha(show and 1 or 0)
  hudShown = show and true or false
  UpdateMovers()
end

-- Only moves things, so it's cheap enough to run while you drag.
function ns.Place()
  root:SetScale(db.scale)
  root:ClearAllPoints()
  root:SetPoint(db.point, UIParent, db.relPoint, db.x, db.y)
  local locked = Locked()
  if not (clickable and locked) then
    local spot, beside = cdFrame, root
    if clickable then
      -- the boxes' frame, because the bars must stay free to change in a fight
      spot, beside = clicks, base
      clicks:SetScale(db.scale)
      clicks:SetSize(cdFrame:GetWidth(), cdFrame:GetHeight())
    end
    spot:ClearAllPoints()
    spot:SetClampedToScreen(db.cdOwn)
    if db.cdOwn then
      spot:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", db.cdSpot[1] / db.scale, db.cdSpot[2] / db.scale)
    else
      spot:SetPoint("TOPRIGHT", beside, "TOPLEFT", -db.boxGap + db.pos.cooldowns[1], db.pos.cooldowns[2])
    end
    if clickable then
      cdFrame:SetClampedToScreen(false)
      cdFrame:ClearAllPoints()
      cdFrame:SetPoint("TOPRIGHT", clicks, "TOPRIGHT")
    end
  end
  mine.frame:ClearAllPoints()
  mine.frame:SetPoint("BOTTOMLEFT", root, "TOPLEFT", db.pos.mine[1], 5 + db.pos.mine[2])
  harm.frame:ClearAllPoints()
  harm.frame:SetPoint("BOTTOMRIGHT", root, "TOPRIGHT", db.pos.harm[1], 5 + db.pos.harm[2])
  if locked then return end                              -- the boxes follow after the fight
  base:SetScale(db.scale)
  base:ClearAllPoints()
  base:SetPoint(db.point, UIParent, db.relPoint, db.x, db.y)
  local boxH, row = BoxHeight(), RowHeight()
  local under = not db.castBelow and row > 0 and row + 4 or 0      -- what hangs below the box
  local between = under + 8
  if db.debuffsUnder and db.debuffSide == "Right" then
    between = math.max(between, (db.controlOn and db.controlSize + 5 or 0) + db.debuffSize - boxH + 6)
  elseif db.debuffSide == "Above" then between = math.max(between, db.debuffSize + 12)
  elseif db.debuffSide ~= "Below" then between = math.max(between, db.debuffSize - boxH + 6) end
  if db.controlOn and ControlAbove() then between = math.max(between, db.controlSize + 12 + under)
  elseif db.controlOn then between = math.max(between, db.controlSize - boxH + 6) end
  if db.totOn then between = math.max(between, under + 6 + TOT_H + TotLift()) end      -- the focus's target
  for i, box in ipairs(boxes) do
    local pos = db.pos[box.unit]
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", base, "TOPRIGHT", db.boxGap + pos[1], -(i - 1) * (boxH + between) + pos[2])
  end
  PlaceTots()
end

local pending = false
-- Applies every setting. In a fight the game only allows part of it: the rest waits.
function ns.Apply()
  local locked = Locked()
  pending = locked
  ns.UseSpec(CurrentSpec())
  MatchArrangement()
  if not locked then clickable = AnyClickable() end
  local _, textures = ns.Textures()
  local _, fonts = ns.Fonts()
  texturePath, fontPath = textures[db.texture] or FLAT, fonts[db.font] or GAME_FONT
  Try("bars", LayoutBars)
  Try("health color", BuildHealthCurve)
  Try("cooldown icons", LayoutCooldowns)
  if not locked and not Try("clickable icons", LayoutClicks) then clickable = false end
  Try("position", ns.Place)
  Try("boxes", LayoutBoxes)
  if ns.class.sap then
    for _, box in ipairs(boxes) do
      if not box.sap then sap.Build(box) end
      Try("Sap icon", sap.Layout, box)
    end
  end
  if not locked then
    if not Try("debuff timers", LayoutDebuffs) then ccState = "failed" end
    Try("your buffs", LayoutMine)
    Try("debuffs on you", LayoutHarm)
    if uses.eclipse then Try("Eclipse", LayoutEclipse) end
    if uses.snd then Try("Slice and Dice", LayoutSnd) end
    Try("enemy buffs", LayoutBuffs)
    Try("crowd control", LayoutControl)
    for _, tot in ipairs(tots) do Try("target of target", LayoutTot, tot) end
    Try("mouseover buttons", LayoutButtons)
  end
  SetPreview()
end

function ns.ResetPositions()
  local usual = ns.layout == ns.account.shared and ns.DEFAULTS or ns.Copy(ns.class.layout or {})
  for _, k in ipairs({ "point", "relPoint", "x", "y", "pos" }) do
    if usual[k] == nil then usual[k] = ns.DEFAULTS[k] end
    db[k] = ns.Copy(usual[k])
  end
  for piece, spot in pairs(ns.DEFAULTS.pos) do db.pos[piece] = db.pos[piece] or ns.Copy(spot) end
  ns.SetCooldownsOwn(false)
  db.cdSpot = nil
  ns.Apply()
end

local function Tick()
  local now = GetTime()
  if previewing then Try("preview", Preview, now) return end
  Try("visibility", UpdateVisibility)
  Try("health", UpdateHealth)
  Try("health color", PaintHealth)
  if uses.mana then
    Try("mana", UpdateMana)
    Try("mana cost", UpdateCost)
  end
  if uses.combo then Try("combo points", function() ShowCombo(ComboPoints(), FormOnly() and UnitPowerType("player") ~= ENERGY) end) end
  if uses.energy then Try("energy", UpdateEnergy) end
  if uses.power then Try("rage", UpdatePower) end
  if uses.swing then Try("swing timer", UpdateSwing, now) end
  Try("cooldowns", UpdateCooldowns, now)
  for _, box in ipairs(boxes) do Try(box.unit .. " box", UpdateBox, box) end
  for _, tot in ipairs(tots) do Try("target of target", UpdateTot, tot) end
end

local function Build()
  for _, e in ipairs(ns.BARS) do uses[e.id] = true end
  root = CreateFrame("Frame", "AyaUIFrame", UIParent)
  root:SetClampedToScreen(true)
  ns.root = root
  base = CreateFrame("Frame", "AyaUIBoxes", UIParent)      -- always the same size and place as root
  base:SetClampedToScreen(true)
  BuildBars()
  BuildCooldowns()
  mine.frame = CreateFrame("Frame", nil, root)
  harm.frame = CreateFrame("Frame", nil, root)
  BuildBox("target", "Target")
  BuildBox("focus", "Focus")
  BuildTot(boxes[1], "tot")
  BuildTot(boxes[2], "focustot")
  BuildMovers()
  ns.Apply()
  local wait, look = 0, 0
  root:SetScript("OnUpdate", function(_, elapsed)
    wait = wait + elapsed
    if wait < 0.05 then return end
    wait = 0
    Tick()
    look = look + 1
    if look >= 20 then                    -- about once a second: other trinkets or potions?
      look = 0
      if not previewing and not InCombatLockdown() then
        Try("items", function() if ItemState() ~= ns.itemState then ns.Apply() end end)
      end
    end
  end)
end

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------
local function Hidden(v) return Secret(v) and "hidden (normal)" or tostring(v) end

-- Names and IDs of the buffs on you, to check ours against the real game.
local function Buffs()
  local get = C_UnitAuras and C_UnitAuras.GetBuffDataByIndex
  if not get then return end
  local list = {}
  for i = 1, 40 do
    local ok, aura = pcall(get, "player", i)
    if not ok or not Has(aura) then break end
    if Secret(aura) or Secret(aura.name) or Secret(aura.spellId) then
      list[#list + 1] = "hidden"
      break
    end
    list[#list + 1] = aura.name .. " " .. aura.spellId
  end
  Print("buffs on you: " .. (#list > 0 and table.concat(list, ", ") or "none"))
end

local function Check()
  Print("version " .. ns.VERSION .. ", client " .. tostring(select(4, GetBuildInfo())))
  Print("spec: " .. ns.class.name .. ", " .. ns.class.SPEC_NAMES[ns.spec] .. " (" .. ns.char.spec .. "), layout: " .. ns.set.use)
  local ok, trees = pcall(ns.TalentPoints)
  local points = {}
  for _, tree in ipairs(ok and trees or {}) do points[#points + 1] = tree.name .. " " .. tostring(tree.points) end
  Print("talents: " .. (not ok and "can't be read: " .. tostring(trees) or #points > 0 and table.concat(points, ", ") or "none found"))
  Print("debuff and heal timers: " .. ccState .. ", mouseover buttons: "
    .. (boxes[1].button and boxes[2].button and "ready" or "waiting for combat to end"))
  local n = 0
  for _, f in ipairs(cdIcons) do if f.spell or f.item then n = n + 1 end end
  Print("cooldown icons: " .. n .. ", clickable: " .. (ns.clicksUsed or 0) .. ", swings seen: " .. swingsSeen .. ", combat: " .. tostring(UnitAffectingCombat("player")))
  for _, unit in ipairs({ "target", "focus" }) do
    if UnitExists(unit) and UnitCanAttack("player", unit) and UnitThreatSituation then
      Print(unit .. " threat: " .. Hidden(UnitThreatSituation("player", unit)) .. ", percent: "
        .. Hidden(UnitDetailedThreatSituation and (select(3, UnitDetailedThreatSituation("player", unit))))
        .. ", lead: " .. Hidden(UnitThreatLeadSituation and UnitThreatLeadSituation("player", unit))
        .. ", colors for " .. (Tanking() and "a tank" or "a healer or damage"))
    end
  end
  Print("health: " .. Hidden(UnitHealth("player")) .. (uses.mana and ", mana: " .. Hidden(UnitPower("player", MANA)) or "")
    .. (uses.energy and ", energy: " .. Hidden(UnitPower("player", ENERGY)) or "")
    .. (uses.power and ", power: " .. tostring(UnitPowerType("player")) .. " " .. Hidden(UnitPower("player")) or "")
    .. (uses.combo and ", combo: " .. Hidden(ComboPoints()) or ""))
  Buffs()
  local any
  for what, err in pairs(errors) do any = true Print("|cffff6060" .. what .. ":|r " .. err) end
  if not any then Print("no errors") end
end

local function Command(input)
  local cmd = (input or ""):lower():match("^%s*(%S*)")
  if cmd == "" then ns.ToggleOptions()
  elseif cmd == "test" then ns.SetTesting(not ns.testing)
  elseif cmd == "move" or cmd == "unlock" then ns.SetUnlocked(true)
  elseif cmd == "lock" then ns.SetUnlocked(false)
  elseif cmd == "check" then Check()
  elseif cmd == "off" then ns.AskTurnOff()
  else Print("/aya opens the settings. Also: /aya test, /aya unlock, /aya lock, /aya check, /aya off") end
end

---------------------------------------------------------------------------
-- Turning it on, one character at a time
---------------------------------------------------------------------------
local function Running(addon) return C_AddOns ~= nil and C_AddOns.IsAddOnLoaded(addon) and true or false end

-- Only for this character, and only from a button you press.
local function SwitchAddon(addon, on)
  local me = UnitGUID("player")
  if on then C_AddOns.EnableAddOn(addon, me) else C_AddOns.DisableAddOn(addon, me) end
  C_AddOns.SaveAddOns()
end

function ns.AskTurnOff()
  local back = ns.char.replaced and ns.class.replacesName
  ns.Ask("Turn AyaUI off on this character? Your settings are kept."
    .. (back and " " .. back .. " comes back on." or "") .. " This reloads the screen.", "Turn off", function()
    if InCombatLockdown() then Print("that has to wait until after the fight.") return end
    ns.char.on = false
    if back then SwitchAddon(ns.class.replaces, true) ns.char.replaced = nil end
    ReloadUI()
  end)
end

local events = CreateFrame("Frame")

local function Start()
  ns.running = true
  ns.LoadSettings()
  ns.UseSpec(CurrentSpec())
  if not Try("setup", Build) then return end
  Try("settings page", ns.RegisterSettingsPage)
  Try("minimap button", ns.UpdateMinimapButton)
  for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
                       "SPELLS_CHANGED", "SPELL_UPDATE_COOLDOWN",
                       "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "TRAIT_CONFIG_UPDATED" }) do
    Try("event " .. e, events.RegisterEvent, events, e)
  end
  if uses.swing then Try("event PLAYER_SWING", events.RegisterEvent, events, "PLAYER_SWING") end
  for _, e in ipairs({ "START", "STOP", "FAILED", "INTERRUPTED", "DELAYED",
                       "CHANNEL_START", "CHANNEL_STOP", "CHANNEL_UPDATE",
                       "INTERRUPTIBLE", "NOT_INTERRUPTIBLE" }) do
    Try("event " .. e, events.RegisterUnitEvent, events, "UNIT_SPELLCAST_" .. e, "target", "focus")
  end
  Print("loaded. Type /aya for settings.")
end

-- /aya on a character where AyaUI isn't running
local function Offer()
  local def = ns.class
  if not def then
    Print("isn't set up for your class yet, so it does nothing here.")
  elseif def.replaces and Running(def.replaces) then
    ns.Ask(("%s is running on this character. Switch to AyaUI? It takes over your settings and turns %s off, only for this character. This reloads the screen.")
      :format(def.replacesName, def.replacesName), "Switch", function()
      if InCombatLockdown() then Print("that has to wait until after the fight.") return end
      ns.LoadSettings()
      ns.char.on, ns.char.replaced = true, true
      SwitchAddon(def.replaces, false)
      ReloadUI()
    end)
  else
    ns.Ask("AyaUI is off on this character. Turn it on?", "Turn on", function()
      AyaUIChar = AyaUIChar or {}
      AyaUIChar.on = true
      Start()
    end)
  end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, a, b)
  if event == "PLAYER_LOGIN" then
    self:UnregisterEvent("PLAYER_LOGIN")
    local _, class = UnitClass("player")
    local def = ns.CLASSES[class]
    ns.classToken, ns.class = class, def
    if def then
      for _, key in ipairs({ "BARS", "COOLDOWNS", "DEBUFFS", "HOTS", "MINE" }) do ns[key] = def[key] or {} end
      ns.WithRacials(ns.COOLDOWNS)
    end
    SLASH_AYAUI1 = "/aya"
    SlashCmdList.AYAUI = function(input) Try("command", ns.running and Command or Offer, input) end

    -- Other characters: nothing at all until you turn it on there with /aya. A druid that used AyaUI
    -- before there was one addon counts as turned on.
    if not def then return end
    if def.replaces and Running(def.replaces) then
      if not (AyaUIChar and AyaUIChar.told) then
        AyaUIChar = AyaUIChar or { on = false }
        AyaUIChar.told = true
        Print(def.replacesName .. " is running on this character, so AyaUI stays off. Type /aya to switch.")
      end
      return
    end
    local on = AyaUIChar and AyaUIChar.on
    if AyaUIChar == nil then on = class == "DRUID" and AyaUIDB ~= nil and AyaUIDB.resto ~= nil end
    if on then Start() end

  elseif event == "PLAYER_SWING" then
    Try("swing timer", OnSwing, a, b)
  elseif event == "SPELL_UPDATE_COOLDOWN" then
    if not previewing then Try("cooldowns", UpdateCooldowns, GetTime(), true) end
  elseif event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_FOCUS_CHANGED" then
    local box = boxes[event == "PLAYER_TARGET_CHANGED" and 1 or 2]
    if not previewing then Try(box.unit .. " box", UpdateBox, box, true) end
    RescanAuras(box)
  elseif event == "PLAYER_REGEN_DISABLED" then       -- a fight started: the real thing takes over
    fighting = true
    if previewing then
      ns.testing = false
      SetPreview()
    end
    StopDrag()
    UpdateMovers()
    if ns.RefreshOptions then ns.RefreshOptions() end
  elseif event == "PLAYER_REGEN_ENABLED" then
    fighting = false
    if pending then ns.Apply() else UpdateMovers() end
    if ns.RefreshOptions then ns.RefreshOptions() end
  elseif event == "SPELLS_CHANGED" or event == "PLAYER_TALENT_UPDATE" or event == "ACTIVE_TALENT_GROUP_CHANGED"
    or event == "TRAIT_CONFIG_UPDATED" then
    -- learned something, a new rank, or switched spec
    if Locked() then pending = true else ns.Apply() end
    if ns.RefreshOptions then ns.RefreshOptions() end
  elseif not previewing then                         -- a cast started, stopped or changed
    for _, box in ipairs(boxes) do
      if UnitExists(box.unit) then Try(box.unit .. " cast", UpdateCast, box, true) end
    end
  end
end)
