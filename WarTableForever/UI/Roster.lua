local _, FLT = ...
local UI = FLT.UI

-- WarTable Forever: "Roster" tab. Every toon on the account in one table, and a search across every toon's bags
-- and bank. Reads what the addon already records (Characters.lua: WarTableForeverDB.chars; UI/InfoBar.lua:
-- WarTableForeverDB.infoGold). A toon's record is filled in when it logs in; its bank when it visits the bank.
-- Toons in the plan (PlanData.lua) that have not logged in since WarTable was installed are listed greyed.
-- Display only. Nothing refreshes in combat.

local ROW_H = 22
local COLS = { -- key, title, width, align
  { "name", "Toon", 200, "LEFT" }, { "lv", "Level", 44, "CENTER" }, { "gold", "Gold", 120, "RIGHT" },
  { "p1", "Profession 1", 150, "LEFT" }, { "p2", "Profession 2", 150, "LEFT" },
  { "rested", "Rested", 70, "RIGHT" }, { "seen", "Last played", 90, "RIGHT" }, { "zone", "Zone", 140, "LEFT" },
}
local GREY, ORANGE, WHITE, GOLD = { 0.55, 0.55, 0.55 }, { 1, 0.65, 0.2 }, { 0.92, 0.9, 0.85 }, { 1, 0.82, 0.2 }

local function money(c)
  c = math.floor(tonumber(c) or 0)
  if GetCoinTextureString then return GetCoinTextureString(c) end
  return string.format("%dg %ds %dc", math.floor(c / 10000), math.floor(c / 100) % 100, c % 100)
end
local function ago(t)
  if not t then return "" end
  local d = (time and time() or t) - t
  if d < 3600 then return "now" end
  if d < 86400 then return math.floor(d / 3600) .. " h ago" end
  local n = math.floor(d / 86400)
  return n == 1 and "yesterday" or (n .. " days ago")
end
local function classColor(token)
  local c = token and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
  if c then return { c.r, c.g, c.b } end
  return WHITE
end

-- the professions shown in the two columns: primaries first (in the plan's order when the toon is in the plan)
local SECONDARY = { ["first aid"] = true, cooking = true, fishing = true, lockpicking = true }
local function primaries(d)
  local out = {}
  for _, p in ipairs(type(d.profs) == "table" and d.profs or {}) do
    if p[1] and not SECONDARY[p[1]:lower()] then out[#out + 1] = p end
  end
  return out
end
local function profText(p)
  if not p then return "", WHITE end
  local rank, max = tonumber(p[2]) or 0, tonumber(p[3]) or 0
  return string.format("%s %d/%d", p[1], rank, max), (rank >= max and max < 300) and ORANGE or WHITE
end

-- all rows: recorded toons, then plan toons not seen yet
local function collect(filter)
  local db = type(WarTableForeverDB) == "table" and WarTableForeverDB or {}
  local chars, gold = type(db.chars) == "table" and db.chars or {}, type(db.infoGold) == "table" and db.infoGold or {}
  local rows, seenNames = {}, {}
  local me = FLT.CharKey and FLT.CharKey()
  for key, d in pairs(chars) do
    if type(d) == "table" and d.name then
      seenNames[d.name] = true
      local g = gold[key]
      rows[#rows + 1] = { key = key, d = d, name = d.name, full = d.full, class = d.class, faction = d.faction or "?",
        lv = d.lv or 0, gold = type(g) == "table" and tonumber(g[1]) or nil, me = key == me }
    end
  end
  local plan = FLT.WT_PLAN and FLT.WT_PLAN.toons or {}
  for name, t in pairs(plan) do
    if not seenNames[name] then rows[#rows + 1] = { name = name, faction = t.faction or "?", lv = -1, unseen = true, role = t.role } end
  end
  local out = {}
  for _, r in ipairs(rows) do if filter == "All" or r.faction == filter then out[#out + 1] = r end end
  table.sort(out, function(a, b)
    if a.faction ~= b.faction then return a.faction == "Horde" end
    if a.lv ~= b.lv then return a.lv > b.lv end
    return a.name < b.name
  end)
  return out
end

-- item search across bags and banks: { { id, name, toons = { {name, bags, bank, bankAt} } } }
local nameCache = {}
local function itemName(id)
  if nameCache[id] then return nameCache[id] end
  local n = (C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(id)) or (GetItemInfo and GetItemInfo(id))
  if n then nameCache[id] = n; return n end
  if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
  return nil
end
local function search(text, filter)
  text = (text or ""):lower()
  local db = type(WarTableForeverDB) == "table" and WarTableForeverDB or {}
  local byItem, waiting = {}, 0
  for _, d in pairs(type(db.chars) == "table" and db.chars or {}) do
    if type(d) == "table" and d.name and (filter == "All" or d.faction == filter) then
      local ids = {}
      for id in pairs(type(d.bags) == "table" and d.bags or {}) do ids[id] = true end
      for id in pairs(type(d.bank) == "table" and d.bank or {}) do ids[id] = true end
      for id in pairs(ids) do
        local n = itemName(id)
        if not n then waiting = waiting + 1
        elseif n:lower():find(text, 1, true) then
          local e = byItem[id] or { id = id, name = n, toons = {}, total = 0 }
          byItem[id] = e
          local b, k = (d.bags and d.bags[id]) or 0, (d.bank and d.bank[id]) or 0
          e.toons[#e.toons + 1] = { name = d.name, class = d.class, bags = b, bank = k, bankAt = d.bankAt }
          e.total = e.total + b + k
        end
      end
    end
  end
  local out = {}
  for _, e in pairs(byItem) do table.sort(e.toons, function(a, b) return (a.bags + a.bank) > (b.bags + b.bank) end); out[#out + 1] = e end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out, waiting
end

local function createPanel(frame)
  local panel = CreateFrame("Frame", nil, frame)
  UI.PlacePanel(panel, frame)
  local filter = "All"

  local title = FLT.NewFS(panel, nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -12); title:SetText("Roster")
  local totals = FLT.NewFS(panel, nil, "OVERLAY", "GameFontHighlightSmall")
  totals:SetPoint("LEFT", title, "RIGHT", 20, -1); totals:SetJustifyH("LEFT")

  -- faction filter: one button that cycles All / Horde / Alliance
  local fbtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  fbtn:SetSize(120, 22); fbtn:SetPoint("TOPLEFT", 16, -40)
  -- item search
  local ok, box = pcall(CreateFrame, "EditBox", nil, panel, "SearchBoxTemplate")
  if not ok then box = CreateFrame("EditBox", nil, panel, "InputBoxTemplate") end
  box:SetSize(260, 22); box:SetPoint("LEFT", fbtn, "RIGHT", 16, 0); box:SetAutoFocus(false)
  local hint = FLT.NewFS(panel, nil, "OVERLAY", "GameFontDisableSmall")
  hint:SetPoint("LEFT", box, "RIGHT", 12, 0); hint:SetText("Find an item in every toon's bags and bank (2+ letters)")

  -- header row
  local header = CreateFrame("Frame", nil, panel); header:SetSize(1000, ROW_H); header:SetPoint("TOPLEFT", 16, -72)
  local x = 0
  for _, c in ipairs(COLS) do
    local fs = FLT.NewFS(header, nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("LEFT", x + 4, 0); fs:SetWidth(c[3] - 8); fs:SetJustifyH(c[4]); fs:SetText(c[2])
    x = x + c[3]
  end
  local TABLE_W = x
  local line = header:CreateTexture(nil, "ARTWORK"); line:SetColorTexture(1, 0.82, 0.2, 0.35)
  line:SetPoint("BOTTOMLEFT", 0, -1); line:SetSize(TABLE_W, 1)

  -- scrolling body
  local sf = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 16, -96); sf:SetPoint("BOTTOMRIGHT", -36, 34)
  if UI.PlaceScrollBar then pcall(UI.PlaceScrollBar, sf) end
  local body = CreateFrame("Frame", nil, sf); body:SetSize(TABLE_W, 10); sf:SetScrollChild(body)
  local footer = FLT.NewFS(panel, nil, "OVERLAY", "GameFontDisableSmall")
  footer:SetPoint("BOTTOMLEFT", 16, 10); footer:SetJustifyH("LEFT")

  local rows = {}
  local function row(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, body); r:SetSize(TABLE_W, ROW_H)
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
    r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r.cells = {}
    local cx = 0
    for k, c in ipairs(COLS) do
      local fs = FLT.NewFS(r, nil, "OVERLAY", "GameFontHighlightSmall")
      fs:SetPoint("LEFT", cx + 4, 0); fs:SetWidth(c[3] - 8); fs:SetJustifyH(c[4]); fs:SetWordWrap(false)
      r.cells[k] = fs; cx = cx + c[3]
    end
    r:SetScript("OnEnter", function(self)
      if not self.tip then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      for n, l in ipairs(self.tip) do
        if n == 1 then GameTooltip:AddLine(l, 1, 0.82, 0) else GameTooltip:AddLine(l, 1, 1, 1, true) end
      end
      GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = r
    return r
  end
  local function setCells(r, values, colors)
    for k, fs in ipairs(r.cells) do
      fs:SetText(values[k] or ""); local c = colors and colors[k] or WHITE
      fs:SetTextColor(FLT.TextC(c[1], c[2], c[3]))
    end
  end

  local function showRoster()
    local list = collect(filter)
    local hordeG, allyG = 0, 0
    for i, t in ipairs(list) do
      local r = row(i)
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
      r.bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0)
      local planRole = FLT.WT_PLAN and FLT.WT_PLAN.toons and FLT.WT_PLAN.toons[t.name] and FLT.WT_PLAN.toons[t.name].role
      if t.unseen then
        setCells(r, { t.name, "", "", "log in once to fill in", "", "", "", "" }, { GREY, GREY, GREY, GREY, GREY, GREY, GREY, GREY })
        r.tip = { t.name, (planRole or "") , t.faction, "Not logged in since WarTable was installed: its level, gold, professions and bags fill in at its next login." }
      else
        local d = t.d
        local p = primaries(d)
        local p1, c1 = profText(p[1]); local p2, c2 = profText(p[2])
        local rested = ""
        if (d.lv or 0) < (d.maxLv or 60) and (d.xpMax or 0) > 0 and (d.rested or 0) > 0 then
          rested = math.floor(d.rested / d.xpMax * 100) .. "%" .. (d.resting and " zz" or "")
        end
        local cc = classColor(t.class)
        setCells(r, { (t.me and "> " or "") .. (t.full or t.name), tostring(d.lv or ""), t.gold and money(t.gold) or "",
          p1, p2, rested, t.me and "playing" or ago(d.seen), d.zone or "" },
          { cc, WHITE, WHITE, c1, c2, WHITE, GREY, GREY })
        if t.gold then if t.faction == "Horde" then hordeG = hordeG + t.gold elseif t.faction == "Alliance" then allyG = allyG + t.gold end end
        local tip = { t.full or t.name, planRole or "Not in the plan.", string.format("%s %s, level %s, %s", d.race or "", d.class or "", tostring(d.lv or "?"), t.faction) }
        local all = type(d.profs) == "table" and d.profs or {}
        if #all > 0 then
          local ps = {}
          for _, q in ipairs(all) do ps[#ps + 1] = string.format("%s %d/%d", q[1], tonumber(q[2]) or 0, tonumber(q[3]) or 0) end
          tip[#tip + 1] = table.concat(ps, ", ")
        end
        tip[#tip + 1] = d.bankAt and ("Bank last seen " .. ago(d.bankAt) .. ".") or "Bank not seen yet: open it once on this toon."
        if d.resting then tip[#tip + 1] = "Logged out resting (zz): rested XP is building." end
        r.tip = tip
      end
      r:Show()
    end
    for i = #list + 1, #rows do rows[i]:Hide() end
    body:SetHeight(math.max(10, #list * ROW_H))
    totals:SetText(string.format("Horde gold: %s     Alliance gold: %s", money(hordeG), money(allyG)))
    footer:SetText("Orange profession: at its cap (train the next rank or level up). zz: logged out resting. Hover a toon for details.")
  end

  local function showSearch(text)
    local list, waiting = search(text, filter)
    local n = 0
    for _, e in ipairs(list) do
      n = n + 1
      local r = row(n); r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -(n - 1) * ROW_H); r.bg:SetColorTexture(1, 0.82, 0.2, 0.08)
      setCells(r, { e.name, "", tostring(e.total) .. " total", "", "", "", "", "" }, { GOLD, WHITE, GOLD })
      r.tip = nil
      r:Show()
      for _, t in ipairs(e.toons) do
        n = n + 1
        local rr = row(n); rr:ClearAllPoints(); rr:SetPoint("TOPLEFT", 0, -(n - 1) * ROW_H); rr.bg:SetColorTexture(1, 1, 1, 0)
        local where = {}
        if t.bags > 0 then where[#where + 1] = t.bags .. " in bags" end
        if t.bank > 0 then where[#where + 1] = t.bank .. " in bank" end
        setCells(rr, { "    " .. t.name, "", tostring(t.bags + t.bank), table.concat(where, ", "), "", "", "", "" }, { classColor(t.class), WHITE, WHITE, WHITE })
        rr.tip = t.bank > 0 and { t.name, "Bank as of " .. (t.bankAt and ago(t.bankAt) or "?") .. "." } or nil
        rr:Show()
      end
    end
    for i = n + 1, #rows do rows[i]:Hide() end
    body:SetHeight(math.max(10, n * ROW_H))
    if n == 0 then
      local r = row(1); r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, 0); r.bg:SetColorTexture(1, 1, 1, 0)
      setCells(r, { "No toon holds an item with that name.", "", "", "", "", "", "", "" }, { GREY }); r.tip = nil; r:Show()
    end
    footer:SetText(waiting > 0 and string.format("Still loading %d item names from the game; results fill in as they arrive.", waiting)
      or "Bags are current for each toon's last login; banks as of each toon's last bank visit.")
  end

  function panel:Refresh()
    if InCombatLockdown and InCombatLockdown() then self.ofaStale = true; return end
    fbtn:SetText("Show: " .. filter)
    local text = box:GetText() or ""
    if #text >= 2 then showSearch(text) else showRoster() end
  end

  fbtn:SetScript("OnClick", function()
    filter = (filter == "All" and "Horde") or (filter == "Horde" and "Alliance") or "All"
    panel:Refresh()
  end)
  box:HookScript("OnTextChanged", function() panel:Refresh() end)
  box:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

  -- live: item names arriving from the game, and this toon's own changes while the tab is open
  local ev = CreateFrame("Frame", nil, panel)
  for _, e in ipairs({ "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED", "PLAYER_MONEY", "PLAYER_LEVEL_UP",
    "SKILL_LINES_CHANGED", "BANKFRAME_CLOSED", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
  local queued = false
  ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" and not panel.ofaStale then return end
    if not panel:IsVisible() then if event ~= "GET_ITEM_INFO_RECEIVED" then panel.ofaStale = true end; return end
    if queued then return end
    queued = true
    -- after the character record's own 3 s pass (Characters.lua), so the table shows the new values
    local delay = event == "GET_ITEM_INFO_RECEIVED" and 0.5 or 3.5
    local run = function() queued = false; panel.ofaStale = nil; panel:Refresh() end
    if C_Timer and C_Timer.After then C_Timer.After(delay, run) else run() end
  end)
  panel:SetScript("OnShow", function(self) self.ofaStale = nil; self:Refresh() end)
  return panel
end

UI.RegisterPanel({ key = "roster", label = "Roster", order = 0.6, tabWidth = 84, create = createPanel })
