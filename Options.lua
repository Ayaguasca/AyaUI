-- AyaUI: the settings window. Plain frames, no Blizzard templates.
local ADDON, ns = ...

local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local W, H = 580, 614
local LEFT, RIGHT, COL = 20, 310, 250       -- the two columns inside a page

local window, pages, tabs, current
local refreshers = {}                       -- every control knows how to redraw itself

local function Text(parent, size, text, r, g, b)
  local t = parent:CreateFontString(nil, "OVERLAY")
  t:SetFont(FONT, size, "")
  t:SetTextColor(r or 0.92, g or 0.92, b or 0.95)
  t:SetText(text or "")
  return t
end

local function Fill(frame, layer, r, g, b, a)
  local t = frame:CreateTexture(nil, layer)
  t:SetAllPoints()
  t:SetColorTexture(r, g, b, a or 1)
  return t
end

local function Button(parent, w, h, label, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.back = Fill(b, "BACKGROUND", 0.24, 0.22, 0.32)
  Fill(b, "HIGHLIGHT", 1, 1, 1, 0.10)
  b.label = Text(b, 12, label)
  b.label:SetPoint("CENTER")
  b:SetScript("OnClick", onClick)
  function b:SetOn(on)
    if on then self.back:SetColorTexture(0.75, 0.38, 0.06) else self.back:SetColorTexture(0.24, 0.22, 0.32) end
  end
  return b
end

local function Heading(page, text, x, y)
  local t = Text(page, 13, text, 1, 0.70, 0.35)
  t:SetPoint("TOPLEFT", x, -y)
end

local function Note(page, text, x, y, w)
  local t = Text(page, 11, text, 0.65, 0.65, 0.70)
  t:SetPoint("TOPLEFT", x, -y)
  t:SetWidth(w or COL)
  t:SetJustifyH("LEFT")
  return t
end

-- An address to copy: addons can't open a browser. Typing in it changes nothing.
local function Address(page, label, address, x, y)
  Text(page, 12, label):SetPoint("TOPLEFT", x, -(y + 5))
  local edit = CreateFrame("EditBox", nil, page)
  edit:SetSize(COL - 48, 22)
  edit:SetPoint("TOPLEFT", x + 48, -y)
  edit:SetFont(FONT, 11, "")
  edit:SetTextInsets(4, 4, 0, 0)
  edit:SetAutoFocus(false)
  Fill(edit, "BACKGROUND", 0.16, 0.15, 0.22)
  edit:SetText(address)
  edit:SetCursorPosition(0)
  edit:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  edit:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
  edit:SetScript("OnTextChanged", function(self, typed)
    if not typed then return end
    self:SetText(address)
    self:HighlightText()
  end)
  edit:SetScript("OnEscapePressed", edit.ClearFocus)
  edit:SetScript("OnEnterPressed", edit.ClearFocus)
end

local function Checkbox(page, label, x, y, get, set)
  local b = CreateFrame("Button", nil, page)
  b:SetSize(COL, 20)
  b:SetPoint("TOPLEFT", x, -y)
  local frame = b:CreateTexture(nil, "BORDER")
  frame:SetSize(16, 16)
  frame:SetPoint("LEFT")
  frame:SetColorTexture(0.30, 0.28, 0.40)
  local mark = b:CreateTexture(nil, "ARTWORK")
  mark:SetSize(10, 10)
  mark:SetPoint("CENTER", frame, "CENTER")
  mark:SetColorTexture(1, 0.55, 0.15)
  local t = Text(b, 12, label)
  t:SetPoint("LEFT", 24, 0)
  refreshers[#refreshers + 1] = function() mark:SetShown(get() and true or false) end
  b:SetScript("OnClick", function() set(not get()) ns.Apply() ns.RefreshOptions() end)
end

-- values: where the number lives, if that isn't the layout itself. It answers to [key] like a table.
local function Slider(page, label, x, y, step, key, values)
  local function from() return values or ns.db end
  local low, high = ns.LIMITS[key][1], ns.LIMITS[key][2]
  local s = CreateFrame("Slider", nil, page)
  s:SetOrientation("HORIZONTAL")
  s:SetSize(COL, 12)
  s:SetPoint("TOPLEFT", x, -(y + 17))
  s:SetMinMaxValues(low, high)
  s:SetValueStep(step)
  s:SetObeyStepOnDrag(true)
  local track = s:CreateTexture(nil, "BACKGROUND")
  track:SetPoint("LEFT")
  track:SetPoint("RIGHT")
  track:SetHeight(4)
  track:SetColorTexture(0.30, 0.28, 0.40)
  local thumb = s:CreateTexture(nil, "ARTWORK")
  thumb:SetSize(10, 14)
  thumb:SetColorTexture(1, 0.55, 0.15)
  s:SetThumbTexture(thumb)
  local name = Text(page, 12, label)
  name:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 0, 3)
  local value = Text(page, 12, "", 1, 0.70, 0.35)
  value:SetPoint("BOTTOMRIGHT", s, "TOPRIGHT", 0, 3)
  local function show(v) value:SetText(step < 1 and ("%d%%"):format(v * 100 + 0.5) or ("%d"):format(v)) end
  local quiet = false
  s:SetScript("OnValueChanged", function(_, v)
    v = math.floor(v / step + 0.5) * step
    show(v)
    if quiet or from()[key] == v then return end
    from()[key] = v
    ns.Apply()
  end)
  s:EnableMouseWheel(true)
  s:SetScript("OnMouseWheel", function(_, d) s:SetValue(from()[key] + d * step) end)
  refreshers[#refreshers + 1] = function()
    quiet = true
    s:SetValue(from()[key])
    show(from()[key])
    quiet = false
  end
end

-- < name > : steps through a list of choices
local function Picker(page, label, x, y, key, choices, where)
  local function set() return where and where() or ns.db end
  local name = Text(page, 12, label)
  name:SetPoint("TOPLEFT", x, -y)
  local row = CreateFrame("Frame", nil, page)
  row:SetSize(COL, 22)
  row:SetPoint("TOPLEFT", x, -(y + 17))
  Fill(row, "BACKGROUND", 0.16, 0.15, 0.22)
  local value = Text(row, 12, "")
  value:SetPoint("LEFT", 28, 0)
  value:SetPoint("RIGHT", -28, 0)
  value:SetWordWrap(false)
  local function step(d)
    local list = choices()
    local at = 1
    for i, v in ipairs(list) do if v == set()[key] then at = i end end
    set()[key] = list[(at - 1 + d) % #list + 1]
    ns.Apply()
    ns.RefreshOptions()
  end
  Button(row, 22, 22, "<", function() step(-1) end):SetPoint("LEFT")
  Button(row, 22, 22, ">", function() step(1) end):SetPoint("RIGHT")
  row:EnableMouseWheel(true)
  row:SetScript("OnMouseWheel", function(_, d) step(-d) end)
  refreshers[#refreshers + 1] = function() value:SetText(set()[key]) end
end

local function PickColor(key)
  local c = ns.db.colors[key]
  local r, g, b = c[1], c[2], c[3]
  local function set(nr, ng, nb)
    local now = ns.db.colors[key]
    now[1], now[2], now[3] = nr, ng, nb
    ns.Apply()
    ns.RefreshOptions()
  end
  ColorPickerFrame:SetupColorPickerAndShow({
    r = r, g = g, b = b, hasOpacity = false,
    swatchFunc = function() set(ColorPickerFrame:GetColorRGB()) end,
    cancelFunc = function() set(r, g, b) end,
  })
end

local function Swatch(page, label, x, y, key)
  local b = CreateFrame("Button", nil, page)
  b:SetSize(120, 18)
  b:SetPoint("TOPLEFT", x, -y)
  local color = b:CreateTexture(nil, "ARTWORK")
  color:SetSize(28, 14)
  color:SetPoint("LEFT")
  local t = Text(b, 12, label)
  t:SetPoint("LEFT", 36, 0)
  b:SetScript("OnClick", function() PickColor(key) end)
  refreshers[#refreshers + 1] = function()
    local c = ns.db.colors[key]
    color:SetColorTexture(c[1], c[2], c[3])
  end
end

-- Where the mouse is, measured from the middle of a frame.
local function MouseFrom(frame)
  local size = frame:GetEffectiveScale()
  local right, up = GetCursorPosition()
  local middle, height = frame:GetCenter()
  return right / size - middle, up / size - height
end

-- A spell icon without its built-in border, this far inside its frame.
local function SpellIcon(frame, inset)
  local icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("CENTER")
  icon:SetSize(frame:GetWidth() - 2 * inset, frame:GetHeight() - 2 * inset)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  return icon
end

-- Shows a title and lines of help beside a frame. lines() can return nothing to show no help.
local function HelpOn(frame, side, lines)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
  frame:SetScript("OnEnter", function()
    local help = lines()
    if not help then return end
    GameTooltip:SetOwner(frame, side)
    for i, line in ipairs(help) do
      if i == 1 then GameTooltip:AddLine(line) else GameTooltip:AddLine(line, 1, 1, 1) end
    end
    GameTooltip:Show()
  end)
end

-- The icon you're dragging to the grid. It hangs from the window and moves along with the mouse.
local carried
local function ShowGhost(icon)
  if not carried then
    carried = CreateFrame("Frame", nil, window)
    carried:SetSize(26, 26)
    carried:SetFrameStrata("TOOLTIP")
    carried.icon = SpellIcon(carried, 0)
    carried.follow = function() carried:SetPoint("CENTER", window, "CENTER", MouseFrom(window)) end
    carried:SetScript("OnUpdate", carried.follow)
  end
  carried.icon:SetTexture(icon)
  carried.follow()
  carried:Show()
end
local function HideGhost() if carried then carried:Hide() end end

-- A list you can tick and reorder, with the buttons or by dragging. With a drop function,
-- entries can also be dragged out of the list. describe(entry) gives name, icon, dimmed, or nothing to skip it.
-- extra = { label, key, w } adds a small button to every line that turns entry[key] on and off.
local ROW = 24
local function OrderList(page, x, y, rows, getList, describe, drop, extra)
  local f = CreateFrame("Frame", nil, page)
  f:SetSize(COL + 10, rows * ROW)
  f:SetPoint("TOPLEFT", x, -y)
  Fill(f, "BACKGROUND", 0.10, 0.09, 0.14)
  local offset, lines, visible = 0, {}, {}
  local more = Text(page, 11, "", 0.65, 0.65, 0.70)
  more:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -4)

  -- Trades places with the next one shown, including their spots on the cooldown grid.
  local function trade(at, d)
    local a, b = visible[at], visible[at + d]
    if not a or not b then return false end
    local list = getList()
    local one, two = list[a], list[b]
    if one.on and two.on and one.row and two.row then
      one.row, one.col, two.row, two.col = two.row, two.col, one.row, one.col
    end
    list[a], list[b] = two, one
    return true
  end
  local function swap(line, d)
    if not trade(line.at, d) then return end
    ns.Apply()
    ns.RefreshOptions()
  end

  local refresh, held                          -- held: the place in line of what you're dragging
  local wait = 0
  local function follow(_, elapsed)
    local x, y = GetCursorPosition()
    local scale = f:GetEffectiveScale()
    x, y = x / scale, y / scale
    if x < f:GetLeft() or x > f:GetRight() then return end
    local row = math.floor((f:GetTop() - y) / ROW) + 1
    wait = wait - elapsed
    if (row < 1 or row > rows) and wait <= 0 then       -- past the end: scroll along
      wait = 0.1
      offset = math.max(0, math.min(offset + (row < 1 and -1 or 1), #visible - rows))
    end
    local goal = math.max(1, math.min(#visible, offset + math.max(1, math.min(rows, row))))
    while held < goal and trade(held, 1) do held = held + 1 end
    while held > goal and trade(held, -1) do held = held - 1 end
    refresh()
  end
  local function letGo()
    if not held then return end
    local e = getList()[visible[held]]
    held = nil
    f:SetScript("OnUpdate", nil)
    HideGhost()
    if drop then drop(e) end
    ns.Apply()
    ns.RefreshOptions()
  end
  f:SetScript("OnHide", function()             -- closed halfway through a drag
    if not held then return end
    held = nil
    f:SetScript("OnUpdate", nil)
    HideGhost()
    ns.Apply()
  end)

  for i = 1, rows do
    local line = CreateFrame("Button", nil, f)
    line:SetSize(COL + 10, ROW)
    line:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
    Fill(line, "HIGHLIGHT", 1, 1, 1, 0.05)
    line.box = line:CreateTexture(nil, "BORDER")
    line.box:SetSize(14, 14)
    line.box:SetPoint("LEFT", 6, 0)
    line.box:SetColorTexture(0.30, 0.28, 0.40)
    line.mark = line:CreateTexture(nil, "ARTWORK")
    line.mark:SetSize(8, 8)
    line.mark:SetPoint("CENTER", line.box, "CENTER")
    line.mark:SetColorTexture(1, 0.55, 0.15)
    line.icon = line:CreateTexture(nil, "ARTWORK")
    line.icon:SetSize(18, 18)
    line.icon:SetPoint("LEFT", 28, 0)
    line.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    line.name = Text(line, 12, "")
    line.name:SetJustifyH("LEFT")
    line.name:SetWordWrap(false)
    line.up = Button(line, 34, 18, "Up", function() swap(line, -1) end)
    line.up:SetPoint("RIGHT", -46, 0)
    line.down = Button(line, 40, 18, "Down", function() swap(line, 1) end)
    line.down:SetPoint("RIGHT", -3, 0)
    if extra then
      line.extra = Button(line, extra.w, 18, extra.label, function()
        local e = getList()[visible[line.at]]
        if not e then return end
        e[extra.key] = not e[extra.key] or nil
        ns.Apply()
        ns.RefreshOptions()
      end)
      line.extra:SetPoint("RIGHT", line.up, "LEFT", -3, 0)
    end
    line:SetScript("OnClick", function()
      local e = getList()[visible[line.at]]
      if not e then return end
      e.on = not e.on
      if e.on and e.row then                   -- back to its old spot, unless that's taken now
        for _, other in ipairs(getList()) do
          if other ~= e and other.on and other.row == e.row and other.col == e.col then e.row, e.col = nil, nil break end
        end
      end
      ns.Apply()
      ns.RefreshOptions()
    end)
    line:RegisterForDrag("LeftButton")
    line:SetScript("OnDragStart", function()
      local e = getList()[visible[line.at]]
      if not e then return end
      held, wait = line.at, 0
      local _, icon = describe(e)
      if drop and icon then ShowGhost(icon) end
      f:SetScript("OnUpdate", follow)
      refresh()
    end)
    line:SetScript("OnDragStop", letGo)
    line.held = Fill(line, "BACKGROUND", 0.75, 0.38, 0.06, 0.45)
    lines[i] = line
  end

  function refresh()
    local list = getList()
    visible = {}
    for i, e in ipairs(list) do if describe(e) then visible[#visible + 1] = i end end
    offset = math.max(0, math.min(offset, #visible - rows))
    for i, line in ipairs(lines) do
      line.at = i + offset
      local e = list[visible[line.at]]
      line:SetShown(e ~= nil)
      line.held:SetShown(held ~= nil and held == line.at)
      if e then
        local name, icon, dimmed = describe(e)
        line.mark:SetShown(e.on)
        line.icon:SetShown(icon ~= nil)
        if icon then line.icon:SetTexture(icon) line.icon:SetDesaturated(dimmed and true or false) end
        line.name:ClearAllPoints()
        line.name:SetPoint("LEFT", icon and 52 or 28, 0)
        line.name:SetPoint("RIGHT", line.extra or line.up, "LEFT", -4, 0)
        if line.extra then line.extra:SetOn(e[extra.key] == true) end
        line.name:SetText(name)
        local shade = dimmed and 0.5 or 0.92
        line.name:SetTextColor(shade, shade, shade)
        line.up:SetShown(line.at > 1)
        line.down:SetShown(line.at < #visible)
      end
    end
    more:SetText(#visible > rows and "Scroll with your mouse wheel for more" or "")
  end
  f:EnableMouseWheel(true)
  f:SetScript("OnMouseWheel", function(_, d) offset = offset - d refresh() end)
  refreshers[#refreshers + 1] = refresh
end

-- The cooldown icons as they sit on screen: your bars are to the right of it. Drag to place,
-- right-click to hide. Returns a function that puts an entry on the spot under the mouse.
local function CooldownGrid(page, x, y, describe)
  local CELL = math.floor(math.min(252 / ns.GRID_ROWS, 168 / ns.GRID_COLS))
  local cells, dragged = {}, nil
  local function under()
    for _, c in ipairs(cells) do if c:IsMouseOver() then return c end end
  end
  local function drop(e)
    local c = under()
    if c and e then ns.PlaceCooldown(e, c.gridRow, c.gridCol) end
  end
  for row = 1, ns.GRID_ROWS do
    for col = 1, ns.GRID_COLS do
      local c = CreateFrame("Button", nil, page)
      c.gridRow, c.gridCol = row, col
      c:SetSize(CELL - 2, CELL - 2)
      c:SetPoint("TOPLEFT", x + 168 - col * CELL, -(y + (row - 1) * CELL))
      Fill(c, "BACKGROUND", 0.16, 0.15, 0.22)
      Fill(c, "HIGHLIGHT", 1, 0.70, 0.35, 0.35)
      c.icon = SpellIcon(c, 1)
      c:RegisterForClicks("RightButtonUp")
      c:RegisterForDrag("LeftButton")
      c:SetScript("OnClick", function()
        if not c.e then return end
        c.e.on = false
        GameTooltip:Hide()
        ns.Apply()
        ns.RefreshOptions()
      end)
      c:SetScript("OnDragStart", function()
        if not c.e then return end
        dragged = c.e
        local _, icon = describe(dragged)
        ShowGhost(icon)
        c.icon:SetAlpha(0.3)
        GameTooltip:Hide()
      end)
      c:SetScript("OnDragStop", function()
        if not dragged then return end
        local e = dragged
        dragged = nil
        HideGhost()
        drop(e)
        ns.Apply()
        ns.RefreshOptions()
      end)
      c:SetScript("OnHide", function() dragged = nil HideGhost() end)
      HelpOn(c, "ANCHOR_RIGHT", function()
        return c.e and not dragged and { (describe(c.e)), "Drag to move, right-click to hide" }
      end)
      cells[#cells + 1] = c
    end
  end
  refreshers[#refreshers + 1] = function()
    local at = {}
    for _, s in ipairs((ns.CooldownSpots())) do at[s.row * 100 + s.col] = s end
    for _, c in ipairs(cells) do
      local s = at[c.gridRow * 100 + c.gridCol]
      c.e = s and s.e
      c.icon:SetShown(s ~= nil)
      if s then
        local _, icon = describe(s.e)
        c.icon:SetTexture(icon)
        c.icon:SetDesaturated(not s.known)
        c.icon:SetAlpha(s.known and 1 or 0.4)
      end
    end
  end
  return drop
end

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------
local function General(p)
  Checkbox(p, "Always show the HUD", LEFT, 16,
    function() return ns.db.alwaysShow end, function(v) ns.db.alwaysShow = v end)
  Note(p, "When off, it shows in combat, in stealth, and with an enemy targeted or focused.", LEFT, 38)
  Checkbox(p, "Also show it for friendly targets", LEFT, 72,
    function() return ns.db.showFriend end, function(v) ns.db.showFriend = v end)
  Slider(p, "Overall size", LEFT, 100, 0.05, "scale")
  Checkbox(p, "Minimap button", LEFT, 140, function() return ns.account.minimap end,
    function(v) ns.account.minimap = v ns.UpdateMinimapButton() end)
  Heading(p, "Test and Unlock", RIGHT, 16)
  Note(p, "Test plays a made-up fight so you can see every piece.\n\n"
    .. "Unlock lets you drag any piece on your screen with the left mouse button, out of combat. It stays unlocked until you lock it. Your bars carry the pieces beside them along.\n\nNo target? Turn on Test to place the empty boxes.\n\n"
    .. "Both buttons are at the bottom of this window. Test stops when a fight starts.", RIGHT, 38)
  Heading(p, "About", RIGHT, 232)
  Text(p, 12, "AyaUI version " .. ns.VERSION):SetPoint("TOPLEFT", RIGHT, -254)
  Note(p, "Found a bug or have an idea? Click an address, then press Ctrl+C to copy it.", RIGHT, 276)
  Address(p, "Email", "ayaui.support@gmail.com", RIGHT, 308)
  Address(p, "GitHub", "github.com/Ayaguasca/AyaUI/issues", RIGHT, 338)
  Note(p, "For a bug, please add your class, your spec and what /aya check prints.", RIGHT, 370)
  Heading(p, "Start over", LEFT, 176)
  -- asks for a second click
  local function careful(label, x, y, act)
    local sure, b = 0, nil
    b = Button(p, 120, 24, label, function()
      if GetTime() - sure > 5 then
        sure = GetTime()
        b.label:SetText("Click again")
        return
      end
      act()
      ns.Apply()
      ns.RefreshOptions()
    end)
    b:SetPoint("TOPLEFT", x, -y)
    refreshers[#refreshers + 1] = function() sure = 0 b.label:SetText(label) end
  end
  Button(p, 120, 24, "Reset positions", function() ns.ResetPositions() ns.RefreshOptions() end):SetPoint("TOPLEFT", LEFT, -200)
  careful("Reset layout", LEFT + 130, 200, ns.ResetLayout)
  careful("Reset lists", LEFT, 232, ns.ResetSpec)
  local what = Note(p, "", LEFT, 264)
  refreshers[#refreshers + 1] = function()
    what:SetText("Positions and layout: " .. ns.LayoutName():lower() .. ". Lists: only " .. ns.SpecTitle() .. ".")
  end
  Heading(p, "Threat", LEFT, 304)
  Checkbox(p, "Color mobs' health by threat in a group", LEFT, 324,
    function() return ns.db.threat end, function(v) ns.db.threat = v end)
  Picker(p, "Your role", LEFT, 350, "threatRole", function() return ns.ROLES end)
  local how = ns.class.tankWithRage and "your group role, then Bear Form" or ns.class.tanks and "your group role, then your spec"
    or "your group role"
  Note(p, "Red: it's on you, or as a tank, you've lost it. Orange and yellow: getting close. Green: all good. Gray: not fighting you.\n"
    .. "Automatic uses " .. how .. ". Saved per spec.", LEFT, 396)
end

local HEIGHTS = {
  mana = { "Mana height", "manaH" }, eclipse = { "Eclipse height", "eclipseH" }, combo = { "Combo point height", "comboH" },
  energy = { "Energy height", "energyH" },
  power = { nil, "powerH" }, swing = { "Swing timer height", "swingH" }, snd = { "Slice and Dice height", "sndH" },
}

-- The opacity sliders work on all your bars, or on the one picked here. A bar without its own
-- numbers follows the rest.
local fading                             -- the picked bar's id, nil for all of them
local fades = setmetatable({}, {
  __index = function(_, key)
    local own = fading and ns.db.barOwn[fading]
    return own and own[key] or ns.db[key]
  end,
  __newindex = function(_, key, v)
    if not fading then ns.db[key] = v return end
    local own = ns.db.barOwn[fading]
    if not own then
      own = { barAlpha = ns.db.barAlpha, textAlpha = ns.db.textAlpha }
      ns.db.barOwn[fading] = own
    end
    own[key] = v
    ns.RefreshOptions()
  end,
})

-- Your spec has this bar, and it's ticked.
local function Uses(id)
  local e = ns.Find(ns.db.bars, id)
  return e ~= nil and e.on and true or false
end

-- A part of a page that can be hidden or moved as a whole.
local function Part(page)
  local f = CreateFrame("Frame", nil, page)
  f:SetSize(1, 1)
  function f:Put(y)
    self:ClearAllPoints()
    self:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -y)
  end
  f:Put(0)
  return f
end

local function FadePicker(p, x, y)
  local row = CreateFrame("Frame", nil, p)
  row:SetSize(COL - 62, 22)
  row:SetPoint("TOPLEFT", x, -y)
  Fill(row, "BACKGROUND", 0.16, 0.15, 0.22)
  local value = Text(row, 12, "")
  value:SetPoint("LEFT", 28, 0)
  value:SetPoint("RIGHT", -28, 0)
  value:SetWordWrap(false)
  local function step(d)
    local at, list = 0, {}                              -- 0 is all of them
    for _, bar in ipairs(ns.BARS) do
      if Uses(bar.id) then
        list[#list + 1] = bar.id
        if bar.id == fading then at = #list end
      end
    end
    fading = list[(at + d) % (#list + 1)]
    ns.RefreshOptions()
  end
  Button(row, 22, 22, "<", function() step(-1) end):SetPoint("LEFT")
  Button(row, 22, 22, ">", function() step(1) end):SetPoint("RIGHT")
  row:EnableMouseWheel(true)
  row:SetScript("OnMouseWheel", function(_, d) step(-d) end)
  local undo = Button(p, 56, 22, "Reset", function()
    if fading then ns.db.barOwn[fading] = nil end
    ns.Apply()
    ns.RefreshOptions()
  end)
  undo:SetPoint("LEFT", row, "RIGHT", 6, 0)
  refreshers[#refreshers + 1] = function()
    if fading and not Uses(fading) then fading = nil end       -- another spec's bar, or unticked
    value:SetText(fading and ns.Find(ns.BARS, fading).name or "All bars")
    undo:SetShown(fading ~= nil and ns.db.barOwn[fading] ~= nil)
  end
end

local function Bars(p)
  Heading(p, "Show and order", LEFT, 12)
  OrderList(p, LEFT, 32, 5, function() return ns.db.bars end, function(e)
    return ns.Find(ns.BARS, e.id).name
  end)
  Heading(p, "Target and focus boxes", LEFT, 162)
  Slider(p, "Width", LEFT, 182, 5, "boxWidth")
  Slider(p, "Health height", LEFT, 212, 1, "boxH")
  Slider(p, "Their mana, energy or rage height", LEFT, 242, 1, "boxPowerH")
  Slider(p, "Cast bar height", LEFT, 272, 1, "castH")
  Slider(p, "Space from your bars", LEFT, 302, 1, "boxGap")
  Checkbox(p, "Class colors on players", LEFT, 330,
    function() return ns.db.classColors end, function(v) ns.db.classColors = v end)
  Checkbox(p, "Their targets too (gold edge: it's you)", LEFT, 356,
    function() return ns.db.totOn end, function(v) ns.db.totOn = v end)
  Checkbox(p, "Their mana, energy or rage", LEFT, 382,
    function() return ns.db.boxPower end, function(v) ns.db.boxPower = v end)
  Checkbox(p, "Names above the health bar", LEFT, 408,
    function() return ns.db.nameAbove end, function(v) ns.db.nameAbove = v end)
  Heading(p, "Your bars", RIGHT, 12)
  Slider(p, "Width", RIGHT, 34, 5, "width")
  Slider(p, "Health height", RIGHT, 68, 1, "healthH")
  -- a height for each bar you show, and the rest moves up
  local heights = {}
  for _, bar in ipairs(ns.BARS) do
    local height = HEIGHTS[bar.id]
    if height then
      local part = Part(p)
      Slider(part, height[1] or bar.name .. " height", RIGHT, 0, 1, height[2])
      heights[#heights + 1] = { id = bar.id, part = part }
    end
  end
  local space, fade = Part(p), Part(p)
  Slider(space, "Space between bars", RIGHT, 0, 1, "gap")
  Heading(fade, "Opacity of your bars", RIGHT, 0)
  FadePicker(fade, RIGHT, 21)
  Slider(fade, "Bars", RIGHT, 48, 0.05, "barAlpha", fades)
  Slider(fade, "Text", RIGHT, 82, 0.05, "textAlpha", fades)
  Slider(fade, "Total (all bars and text)", RIGHT, 116, 0.05, "totalAlpha")
  Checkbox(fade, "Health turns solid when you're low", RIGHT, 147,
    function() return ns.db.healthSolid end, function(v) ns.db.healthSolid = v end)
  Slider(fade, "Fully solid at this health", RIGHT, 168, 0.05, "healthSolidAt")
  refreshers[#refreshers + 1] = function()
    local y = 102
    for _, h in ipairs(heights) do
      local shown = Uses(h.id)
      h.part:SetShown(shown)
      if shown then
        h.part:Put(y)
        y = y + 34
      end
    end
    space:Put(y)
    fade:Put(y + 42)
  end
  Heading(p, "Your bars' behavior", LEFT, 436)
  Checkbox(p, "Health turns yellow, then red, when low", LEFT, 455,
    function() return ns.db.healthWarn end, function(v) ns.db.healthWarn = v end)
  if ns.Find(ns.BARS, "mana") then
    Checkbox(p, "Show a spell's mana cost while casting", LEFT, 478,
      function() return ns.db.manaCost end, function(v) ns.db.manaCost = v end)
  end
end

-- Which of your bars a color is for
local COLOR_OF = { cost = "mana", full = "combo", swing = "swing", offhand = "swing", ranged = "swing" }

local function Style(p)
  Heading(p, "Quick styles", LEFT, 12)
  for i, preset in ipairs(ns.PRESETS) do
    local b = Button(p, 59, 24, preset.name, function()
      ns.db.texture, ns.db.border = preset.texture, preset.border
      ns.Apply()
      ns.RefreshOptions()
    end)
    b:SetPoint("TOPLEFT", LEFT + (i - 1) * 64, -34)
    refreshers[#refreshers + 1] = function()
      b:SetOn(ns.db.texture == preset.texture and ns.db.border == preset.border)
    end
  end
  Picker(p, "Bar texture", LEFT, 76, "texture", function() return (ns.Textures()) end)
  Picker(p, "Border", LEFT, 128, "border", function() return ns.BORDERS end)
  Picker(p, "Font", LEFT, 180, "font", function() return (ns.Fonts()) end)
  Slider(p, "Text size", LEFT, 234, 1, "textSize")
  Note(p, "Textures and fonts from your other addons show up here too.", LEFT, 280)
  Picker(p, "Numbers on your bars", LEFT, 318, "barText", function() return ns.NUMBERS end)
  Picker(p, "Numbers on target and focus", LEFT, 370, "boxText", function() return ns.NUMBERS end)
  Heading(p, "Colors", RIGHT, 12)
  -- Mana, energy and rage are for every class: your target can have any of them.
  local list, always = {}, { health = true, cast = true, noKick = true }
  local theirs = { mana = true, energy = true, rage = true }
  local function add(name, key)
    local part = Part(p)
    Swatch(part, name, RIGHT, 0, key)
    list[#list + 1] = { key = key, part = part }
  end
  add("Health", "health")
  add("Mana", "mana")
  add("Energy", "energy")
  add("Rage", "rage")
  for _, c in ipairs(ns.class.COLORS) do if not theirs[c[2]] then add(c[1], c[2]) end end
  add("Cast: can interrupt", "cast")
  add("Cast: can't interrupt", "noKick")
  local why = Part(p)
  Note(why, "Mana, energy and rage are also for your target and focus.", RIGHT, 0)
  refreshers[#refreshers + 1] = function()
    local y = 38
    for _, c in ipairs(list) do
      local own = Uses(COLOR_OF[c.key] or c.key) or (c.key == "energy" or c.key == "rage") and Uses("power")
      local shown = always[c.key] or own or theirs[c.key] and ns.db.boxPower or false
      c.part:SetShown(shown)
      if shown then
        c.part:Put(y)
        y = y + 26
      end
    end
    why:SetShown(ns.db.boxPower)
    why:Put(y + 8)
  end
end

local function Cooldowns(p)
  local function describe(e)
    if type(e.id) == "string" then
      local name, icon, have = ns.DescribeItem(e.id)
      return name, icon, not have
    end
    local known = ns.KnownSpell(e.id)
    local info = ns.Find(ns.COOLDOWNS, e.id)
    if not known and (not info or info.extra) then return nil end
    local name = ns.SpellName(e.id) or ("Spell " .. e.id)
    return known and name or name .. " (later)", ns.SpellIcon(e.id), not known
  end
  Heading(p, "Where they sit", RIGHT, 12)
  local drop = CooldownGrid(p, RIGHT, 34, describe)
  Note(p, "Drag icons to any spot, from here or from the list. Right-click hides one.", RIGHT, 292)
  -- lines them up again in list order
  local function lineUp(label, x, y, w, vertical, lines)
    local function isVertical() return ns.db.cdVertical == true end
    local function count() return ns.db.cdLines or math.min(3, ns.db.cdPerColumn) end
    local b = Button(p, w, 22, label, function()
      ns.LineUp(vertical == nil and isVertical() or vertical == true, lines or count())
      ns.Apply()
      ns.RefreshOptions()
    end)
    b:SetPoint("TOPLEFT", x, -y)
    refreshers[#refreshers + 1] = function()
      if lines then b:SetOn(count() == lines) else b:SetOn(isVertical() == vertical) end
    end
  end
  local side = RIGHT + 176
  Note(p, "Direction", side, 36, 80)
  lineUp("Vertical", side, 52, 78, true)
  lineUp("Horizontal", side, 78, 78, false)
  Note(p, "Lines", side, 112, 80)
  for n = 1, 3 do lineUp(tostring(n), side + (n - 1) * 27, 128, 24, nil, n) end
  Note(p, "These line the icons up in list order.", side, 158, 78)
  Heading(p, "Spot on the screen", RIGHT, 328)
  local function spot(label, x, own)
    local b = Button(p, 122, 22, label, function()
      ns.SetCooldownsOwn(own)
      ns.Apply()
      ns.RefreshOptions()
    end)
    b:SetPoint("TOPLEFT", x, -348)
    refreshers[#refreshers + 1] = function() b:SetOn(ns.db.cdOwn == own) end
  end
  spot("Beside your bars", RIGHT, false)
  spot("On their own", RIGHT + 128, true)
  Note(p, "On their own, they stay put when your bars move. Unlock to drag them. Each choice keeps its own arrangement.", RIGHT, 378)
  Heading(p, "Clickable icons", RIGHT, 428)
  Note(p, "Press Click on a line to use it by clicking its icon. Those always show, and while you have any, all icons stay put during a fight.", RIGHT, 448)
  Slider(p, "Icon size", LEFT, 384, 1, "cdSize")
  Checkbox(p, "Show icons all the time", LEFT, 424,
    function() return ns.db.cdAlways end, function(v) ns.db.cdAlways = v end)
  Checkbox(p, "Flash when ready again", LEFT, 448,
    function() return ns.db.cdFlash end, function(v) ns.db.cdFlash = v end)
  Text(p, 12, "Click icons to use them:"):SetPoint("TOPLEFT", LEFT, -475)
  local function clickAll(label, x, on)
    local b = Button(p, 44, 20, label, function()
      for _, e in ipairs(ns.db.cooldowns) do e.click = on or nil end
      ns.Apply()
      ns.RefreshOptions()
    end)
    b:SetPoint("TOPLEFT", x, -472)
    refreshers[#refreshers + 1] = function()
      local same = true
      for _, e in ipairs(ns.db.cooldowns) do if e.on and (e.click == true) ~= on then same = false end end
      b:SetOn(same)
    end
  end
  clickAll("All", LEFT + 150, true)
  clickAll("None", LEFT + 198, false)

  Heading(p, "Abilities and items", LEFT, 12)
  OrderList(p, LEFT, 32, 10, function() return ns.db.cooldowns end, describe, drop,
    { label = "Click", key = "click", w = 38 })
  Note(p, "Gray: not learned, not in bags, or no use.", LEFT, 292)
  Heading(p, "Add an ability or item", LEFT, 312)
  local edit = CreateFrame("EditBox", nil, p)
  edit:SetSize(180, 24)
  edit:SetPoint("TOPLEFT", LEFT, -331)
  edit:SetFont(FONT, 12, "")
  edit:SetTextInsets(6, 6, 0, 0)
  edit:SetAutoFocus(false)
  Fill(edit, "BACKGROUND", 0.16, 0.15, 0.22)
  local result = Note(p, "Type its exact name, or drop an item in.", LEFT, 360)
  local function addItem(item)
    local id, found = "item:" .. item, nil
    for _, e in ipairs(ns.db.cooldowns) do if e.id == id then found = e end end
    if found then found.on = true else table.insert(ns.db.cooldowns, { id = id, on = true }) end
    result:SetText("Added " .. (C_Item.GetItemNameByID(item) or "the item") .. ".")
    edit:SetText("")
    ns.Apply()
    ns.RefreshOptions()
  end
  local function drop()
    local kind, item = GetCursorInfo()
    if kind ~= "item" then return end
    ClearCursor()
    edit:ClearFocus()
    addItem(item)
  end
  edit:SetScript("OnReceiveDrag", drop)
  edit:SetScript("OnMouseUp", drop)
  local function add()
    local typed = (edit:GetText() or ""):match("^%s*(.-)%s*$")
    edit:ClearFocus()
    if typed == "" then return end
    local info = C_Spell.GetSpellInfo(typed)
    if not info or not ns.KnownSpell(info.spellID) then
      local item = C_Item.GetItemInfoInstant(typed)
      if item and (C_Item.GetItemCount(item) or 0) > 0 then return addItem(item) end
      result:SetText("Couldn't find \"" .. typed .. "\" in your spellbook or bags.")
      return
    end
    local found
    for _, e in ipairs(ns.db.cooldowns) do
      if type(e.id) == "number" and ns.SpellName(e.id) == info.name then found = e end
    end
    if found then found.on = true else table.insert(ns.db.cooldowns, { id = info.spellID, on = true }) end
    result:SetText("Added " .. info.name .. ".")
    edit:SetText("")
    ns.Apply()
    ns.RefreshOptions()
  end
  edit:SetScript("OnEnterPressed", add)
  edit:SetScript("OnEscapePressed", edit.ClearFocus)
  Button(p, 60, 24, "Add", add):SetPoint("TOPLEFT", LEFT + 190, -331)
end

local function Listed(key, known)
  return function() return ns.db[key] end, function(e)
    local info = ns.Find(ns[known], e.id)
    if info then return info.name, ns.SpellIcon(e.id), false end
  end
end

local function Timers(p)
  Heading(p, "Your debuffs on enemies", LEFT, 12)
  local heals = #ns.HOTS > 0
  OrderList(p, LEFT, 32, heals and 6 or 10, Listed("debuffs", "DEBUFFS"))
  if heals then
    Checkbox(p, "Show your heals and buffs on friends", LEFT, 202,
      function() return ns.db.hotsOn end, function(v) ns.db.hotsOn = v end)
    OrderList(p, LEFT, 226, 3, Listed("hots", "HOTS"))
  end
  Heading(p, "Stuns and other control on enemies", LEFT, 320)
  Checkbox(p, "Show it from anyone", LEFT, 338,
    function() return ns.db.controlOn end, function(v) ns.db.controlOn = v end)
  Note(p, "Yours come first, " .. ns.class.controlText .. ". Orange edge.", LEFT, 360)
  Slider(p, "Control icon size", RIGHT, 352, 1, "controlSize")
  Heading(p, "Arrangement", LEFT, 396)
  Checkbox(p, "Cast bar below the timers and buffs", LEFT, 416,
    function() return ns.db.castBelow end, function(v) ns.db.castBelow = v end)
  Checkbox(p, "Enemy buffs on a line of their own", LEFT, 440,
    function() return ns.db.buffLine end, function(v) ns.db.buffLine = v end)
  Checkbox(p, "Timers on the right go under the control", LEFT, 464,
    function() return ns.db.debuffsUnder end, function(v) ns.db.debuffsUnder = v end)
  Heading(p, "Timer icons", RIGHT, 12)
  Slider(p, "Size", RIGHT, 32, 1, "debuffSize")
  Picker(p, "Which side of the box", RIGHT, 72, "debuffSide", function() return ns.SIDES end)
  Note(p, "Your own spells, in list order. Your crowd control sits with everyone else's, unless that's turned off.", RIGHT, 118)
  Heading(p, "Enemy buffs", RIGHT, 164)
  Checkbox(p, "Show enemy buffs under the boxes", RIGHT, 186,
    function() return ns.db.buffs end, function(v) ns.db.buffs = v end)
  Checkbox(p, "Magic ones first, with a purple edge", RIGHT, 208,
    function() return ns.db.buffMagic end, function(v) ns.db.buffMagic = v end)
  Checkbox(p, "Only short ones (2 minutes or less)", RIGHT, 230,
    function() return ns.db.buffShort end, function(v) ns.db.buffShort = v end)
  Note(p, "Keeps shields, heals and defensives, and skips long buffs like Fortitude.", RIGHT, 253)
  Slider(p, "Size", RIGHT, 282, 1, "buffSize")
  Slider(p, "Most to show at once", RIGHT, 317, 1, "buffMax")
end

local function Mine(p)
  Heading(p, "Buffs on you and order", LEFT, 12)
  OrderList(p, LEFT, 32, 12, Listed("mine", "MINE"))
  Checkbox(p, "Show this row", RIGHT, 12,
    function() return ns.db.mineOn end, function(v) ns.db.mineOn = v end)
  Checkbox(p, "Also any other short buff", RIGHT, 38,
    function() return ns.db.mineOther end, function(v) ns.db.mineOther = v end)
  Note(p, "Up to 4 that last a minute or less, like trinket procs or Blessing of Freedom. Not the ones you unticked.", RIGHT, 62)
  Slider(p, "Icon size", RIGHT, 100, 1, "mineSize")
  Note(p, "Your own, plus heals and shields on you from anyone. They sit just above your bars. Totem buffs show without a countdown.", RIGHT, 142)
  Heading(p, "Debuffs on you", RIGHT, 206)
  Checkbox(p, "Show them at the right end", RIGHT, 228,
    function() return ns.db.harmOn end, function(v) ns.db.harmOn = v end)
  Picker(p, "Which ones", RIGHT, 258, "harmKind", function() return ns.HARM end)
  Slider(p, "Most to show at once", RIGHT, 308, 1, "harmMax")
  Note(p, "Red edge. All includes Recently Bandaged. The game doesn't let addons pick single debuffs on you.", RIGHT, 350)
end

-- What "this spec" is called, like "Resto druid"
function ns.SpecTitle() return ns.class.SPEC_NAMES[ns.spec] .. " " .. ns.class.name:lower() end

local USES = { "shared", "class", "spec" }
function ns.LayoutName(use)
  use = use or ns.set.use
  return use == "shared" and "Shared by your classes" or use == "class" and "Every " .. ns.class.name:lower() .. " spec"
    or "Only " .. ns.SpecTitle()
end

local function Profiles(p)
  local choices = { "Automatic" }
  for _, spec in ipairs(ns.class.specs) do choices[#choices + 1] = ns.class.SPEC_NAMES[spec] end
  Heading(p, "Spec", LEFT, 12)
  Picker(p, "Settings for", LEFT, 34, "spec", function() return choices end, function() return ns.char end)
  Note(p, ns.class.detectNote .. " Choose one yourself to set it up without respeccing.\n\n"
    .. "Each spec has its own bars, cooldowns, debuffs and buffs.", LEFT, 80)

  Heading(p, "Layout", RIGHT, 12)
  for i, use in ipairs(USES) do
    local b = Button(p, COL, 24, "", function()
      ns.SetLayoutUse(use)
      ns.Apply()
      ns.RefreshOptions()
    end)
    b:SetPoint("TOPLEFT", RIGHT, -(6 + i * 28))
    refreshers[#refreshers + 1] = function()
      b.label:SetText(ns.LayoutName(use))
      b:SetOn(ns.set.use == use)
    end
  end
  Note(p, "Which layout this spec uses: places, sizes, opacity, colors, fonts. What you change in the shared one changes on every class that uses it. "
    .. "You can switch back and forth, each one is kept.", RIGHT, 122)

  Heading(p, "Copy your setup", LEFT, 206)
  Note(p, "A code holds the layout and lists you see now. Press Make a code, then Ctrl+C. To use one, paste it here with Ctrl+V.", LEFT, 228, RIGHT + COL - LEFT)
  local edit = CreateFrame("EditBox", nil, p)
  edit:SetSize(RIGHT + COL - LEFT, 24)
  edit:SetPoint("TOPLEFT", LEFT, -262)
  edit:SetFont(FONT, 12, "")
  edit:SetTextInsets(6, 6, 0, 0)
  edit:SetAutoFocus(false)
  edit:SetMaxLetters(0)
  Fill(edit, "BACKGROUND", 0.16, 0.15, 0.22)
  edit:SetScript("OnEscapePressed", edit.ClearFocus)
  edit:SetScript("OnEnterPressed", edit.ClearFocus)
  local result = Note(p, "", LEFT, 326, RIGHT + COL - LEFT)
  local function import(lists)
    edit:ClearFocus()
    local ok, text = ns.Import(edit:GetText(), lists)
    if ok then edit:SetText("") end
    result:SetText(text)
    ns.Apply()
    ns.RefreshOptions()
  end
  local x = LEFT
  local function add(w, label, act)
    local b = Button(p, w, 24, label, act)
    b:SetPoint("TOPLEFT", x, -294)
    x = x + w + 8
    return b
  end
  add(120, "Make a code", function()
    edit:SetText(ns.Export())
    edit:SetFocus()
    edit:HighlightText()
    result:SetText("Press Ctrl+C to copy it.")
  end)
  add(130, "Use its layout", function() import(false) end)
  add(140, "Use layout and lists", function() import(true) end)
  local back = add(118, "Undo", function()
    ns.UndoImport()
    result:SetText("Back to how it was.")
    ns.Apply()
    ns.RefreshOptions()
  end)
  refreshers[#refreshers + 1] = function() back:SetShown(ns.CanUndo()) end

  Heading(p, "This character", LEFT, 372)
  Button(p, 160, 24, "Turn AyaUI off here", function() ns.AskTurnOff() end):SetPoint("TOPLEFT", LEFT, -394)
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local PAGES = {
  { "General", General }, { "Bars", Bars }, { "Style", Style }, { "Cooldowns", Cooldowns }, { "Timers", Timers }, { "Your buffs", Mine },
  { "Profiles", Profiles },
}

local function Select(i)
  current = i
  for n, page in ipairs(pages) do
    page:SetShown(n == i)
    tabs[n]:SetOn(n == i)
  end
end
ns.SelectPage = Select

local function BuildWindow()
  window = CreateFrame("Frame", "AyaUIOptions", UIParent)
  window:SetSize(W, H)
  window:SetPoint("CENTER", 0, 140)
  window:SetFrameStrata("DIALOG")
  window:SetClampedToScreen(true)
  window:SetMovable(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", window.StartMoving)
  window:SetScript("OnDragStop", window.StopMovingOrSizing)
  local edge = window:CreateTexture(nil, "BACKGROUND", nil, -8)
  edge:SetPoint("TOPLEFT", -1, 1)
  edge:SetPoint("BOTTOMRIGHT", 1, -1)
  edge:SetColorTexture(0.75, 0.38, 0.06)
  local back = window:CreateTexture(nil, "BACKGROUND", nil, -7)
  back:SetAllPoints()
  back:SetColorTexture(0.07, 0.06, 0.10)
  Text(window, 15, "AyaUI"):SetPoint("TOPLEFT", LEFT, -12)
  local now = Text(window, 12, "", 0.65, 0.65, 0.70)
  now:SetPoint("TOPLEFT", LEFT + 70, -14)
  refreshers[#refreshers + 1] = function() now:SetText(ns.SpecTitle() .. "  -  layout: " .. ns.LayoutName():lower()) end
  Button(window, 24, 22, "X", function() window:Hide() end):SetPoint("TOPRIGHT", -8, -8)

  pages, tabs = {}, {}
  for i, def in ipairs(PAGES) do
    tabs[i] = Button(window, 74, 24, def[1], function() Select(i) end)
    tabs[i]:SetPoint("TOPLEFT", LEFT + (i - 1) * 77.6, -40)
    local page = CreateFrame("Frame", nil, window)
    page:SetPoint("TOPLEFT", 0, -70)
    page:SetPoint("BOTTOMRIGHT", 0, 46)
    def[2](page)
    pages[i] = page
  end

  local test = Button(window, 110, 26, "Test", function() ns.SetTesting(not ns.testing) end)
  test:SetPoint("BOTTOMLEFT", LEFT, 12)
  local move = Button(window, 110, 26, "Unlock", function() ns.SetUnlocked(not ns.IsUnlocked()) end)
  move:SetPoint("BOTTOMLEFT", LEFT + 118, 12)
  refreshers[#refreshers + 1] = function()
    test:SetOn(ns.testing)
    test.label:SetText(ns.testing and "Stop test" or "Test")
    move:SetOn(ns.IsUnlocked())
    move.label:SetText(ns.IsUnlocked() and "Lock" or "Unlock")
  end
  local wait = Text(window, 11, "In a fight: target boxes, timers and buffs change once it's over.", 1, 0.80, 0.20)
  wait:SetPoint("BOTTOMLEFT", LEFT + 240, 12)
  wait:SetWidth(200)
  wait:SetJustifyH("LEFT")
  refreshers[#refreshers + 1] = function() wait:SetShown(ns.Locked()) end
  Button(window, 90, 26, "Close", function() window:Hide() end):SetPoint("BOTTOMRIGHT", -LEFT, 12)

  window:SetScript("OnHide", function()
    if ns.testing then ns.SetTesting(false) end
    ns.optionsOpen = false
  end)
  window:Hide()
  table.insert(UISpecialFrames, "AyaUIOptions")      -- Esc closes it
  Select(1)
end

function ns.RefreshOptions()
  if not window or not window:IsShown() then return end
  for _, refresh in ipairs(refreshers) do refresh() end
end

function ns.CloseOptions()
  if window then window:Hide() end
end

function ns.ToggleOptions()
  if not window then BuildWindow() end
  ns.optionsOpen = not window:IsShown()
  window:SetShown(ns.optionsOpen)
  ns.RefreshOptions()
end

-- A question with one button, for turning AyaUI on or off.
local ask
function ns.Ask(question, label, act)
  if not ask then
    ask = CreateFrame("Frame", "AyaUIAsk", UIParent)
    ask:SetSize(340, 130)
    ask:SetPoint("CENTER", 0, 160)
    ask:SetFrameStrata("FULLSCREEN_DIALOG")
    ask:EnableMouse(true)
    Fill(ask, "BACKGROUND", 0.07, 0.06, 0.10)
    ask.text = Text(ask, 12, "")
    ask.text:SetPoint("TOPLEFT", 16, -16)
    ask.text:SetWidth(308)
    ask.text:SetJustifyH("LEFT")
    ask.yes = Button(ask, 120, 26, "", function()
      ask:Hide()
      ask.act()
    end)
    ask.yes:SetPoint("BOTTOMLEFT", 16, 12)
    ask.yes:SetOn(true)
    Button(ask, 90, 26, "Not now", function() ask:Hide() end):SetPoint("BOTTOMRIGHT", -16, 12)
    table.insert(UISpecialFrames, "AyaUIAsk")          -- Esc closes it
  end
  ask.text:SetText(question)
  ask.yes.label:SetText(label)
  ask.act = act
  ask:Show()
end

---------------------------------------------------------------------------
-- Minimap button. It has a name and sits on the minimap, which is what button
-- collectors like OneForAll look for. One that takes it also takes over its position.
---------------------------------------------------------------------------
local mini

local function PlaceMini()
  if mini:GetParent() ~= Minimap then return end           -- a collector has it
  local angle = math.rad(ns.account.minimapAngle)
  local x, y = math.cos(angle), math.sin(angle)
  local reach = Minimap:GetWidth() / 2 + 6
  if GetMinimapShape and GetMinimapShape() == "SQUARE" then
    local stretch = 1 / math.max(math.abs(x), math.abs(y))
    x, y = x * stretch, y * stretch
  end
  mini:ClearAllPoints()
  mini:SetPoint("CENTER", Minimap, "CENTER", x * reach, y * reach)
end

function ns.UpdateMinimapButton()
  if not mini then
    if not ns.account.minimap or not Minimap then return end
    mini = CreateFrame("Button", "AyaUIMinimapButton", Minimap)
    mini:SetSize(31, 31)
    mini:SetFrameStrata("MEDIUM")
    mini:SetFrameLevel(8)
    local icon = mini:CreateTexture(nil, "ARTWORK")
    icon:SetSize(21, 21)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\AddOns\\AyaUI\\Media\\icon")
    local ring = mini:CreateTexture(nil, "OVERLAY")
    ring:SetSize(53, 53)
    ring:SetPoint("TOPLEFT")
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    mini:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mini:RegisterForDrag("LeftButton")
    mini:SetScript("OnClick", function(_, which)
      if which == "RightButton" then ns.SetTesting(not ns.testing) else ns.ToggleOptions() end
    end)
    HelpOn(mini, "ANCHOR_LEFT", function() return { "AyaUI", "Left-click: settings", "Right-click: test on or off" } end)
    -- it slides along the edge of the map, unless another addon has collected the button
    local function slide()
      local right, up = MouseFrom(Minimap)
      ns.account.minimapAngle = math.deg(math.atan2(up, right)) % 360
      PlaceMini()
    end
    mini:SetScript("OnDragStart", function() if mini:GetParent() == Minimap then mini:SetScript("OnUpdate", slide) end end)
    mini:SetScript("OnDragStop", function() mini:SetScript("OnUpdate", nil) end)
  end
  mini:SetShown(ns.account.minimap)
  if ns.account.minimap then PlaceMini() end
end

-- A page under Esc > Options > AddOns with a button that opens the window.
function ns.RegisterSettingsPage()
  if not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
  local panel = CreateFrame("Frame")
  Text(panel, 16, "AyaUI"):SetPoint("TOPLEFT", 16, -16)
  Text(panel, 12, "You can also type /aya."):SetPoint("TOPLEFT", 16, -42)
  Button(panel, 160, 26, "Open settings", function()
    if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
    if not window or not window:IsShown() then ns.ToggleOptions() end
  end):SetPoint("TOPLEFT", 16, -66)
  Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, "AyaUI"))
end
