local _, FLT = ...
local UI = FLT.UI

-- WarTable Forever: "This Toon" tab. What this character is, what it has, and the next steps from the plan
-- (PlanData.lua). Display only: it reads the game and the plan, and never acts for you.
-- Live values come from the game; the faction's gold total comes from the info bar's record
-- (WarTableForeverDB.infoGold) and the character list (WarTableForeverDB.chars, Characters.lua).
-- Nothing refreshes in combat (Forever hides some values from addons there); it catches up afterwards.

local MAX_STEPS = 8

-- profession ranks: from the cap you have now to the next rank (Gold, Profession & Leveling Steps doc)
local NEXT_RANK = {
  [75]  = { name = "Journeyman", cap = 150, skill = 50,  crafter = 10, gatherer = 0 },
  [150] = { name = "Expert",     cap = 225, skill = 125, crafter = 20, gatherer = 10 },
  [225] = { name = "Artisan",    cap = 300, skill = 200, crafter = 35, gatherer = 25 },
}
local GATHERING = { herbalism = true, mining = true, skinning = true }
local SECONDARY = { ["first aid"] = true, cooking = true, fishing = true }

local GREEN, ORANGE, GREY, GOLD, WHITE = { 0.45, 0.9, 0.45 }, { 1, 0.65, 0.2 }, { 0.6, 0.6, 0.6 }, { 1, 0.82, 0.2 }, { 0.92, 0.9, 0.85 }

local function col(fs, c) fs:SetTextColor(FLT.TextC(c[1], c[2], c[3])) end
local function money(copper)
  copper = math.floor(tonumber(copper) or 0)
  if GetCoinTextureString then return GetCoinTextureString(copper) end
  return string.format("%dg %ds %dc", math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100)
end

-- professions of this character: { [lower name] = { name, rank, max } }
local function myProfs()
  local out = {}
  for _, row in ipairs(FLT.MyProfessions and FLT.MyProfessions() or {}) do
    local n = row[1]
    if n and n ~= "Lockpicking" then out[n:lower()] = { name = n, rank = row[2] or 0, max = row[3] or 0 } end
  end
  return out
end

-- one profession line: text and color of its status
local function profStatus(p, level)
  local key = p.name:lower()
  if p.max >= 300 then return "Artisan: no more ranks", GREY end
  local nxt = NEXT_RANK[p.max]
  if not nxt then return "", GREY end
  local capped = p.rank >= p.max
  if SECONDARY[key] then
    if p.rank >= nxt.skill then return "Ready for " .. nxt.name .. " (trainer or book, depending on the profession)", capped and ORANGE or GREEN end
    return nxt.name .. " at skill " .. nxt.skill, GREY
  end
  local needLv = GATHERING[key] and nxt.gatherer or nxt.crafter
  if p.rank >= nxt.skill and level >= needLv then
    return "Train " .. nxt.name .. " now (cap " .. nxt.cap .. ")", GREEN
  elseif p.rank >= nxt.skill then
    return nxt.name .. " at level " .. needLv .. (capped and ": capped until then, level instead" or ""), ORANGE
  end
  return nxt.name .. " at skill " .. nxt.skill .. (needLv > 0 and (", level " .. needLv) or ""), GREY
end

-- is a plan step done? (game-checked conditions, or ticked by hand)
local function manualDone()
  if type(WarTableForeverCharDB) ~= "table" then return {} end
  WarTableForeverCharDB.wtDone = WarTableForeverCharDB.wtDone or {}
  return WarTableForeverCharDB.wtDone
end
local function condMet(c, level, profs)
  local kind = c[1]
  if kind == "level" then return level >= c[2] end
  local p = profs[tostring(c[2]):lower()]
  if kind == "known" then return p ~= nil end
  if kind == "skill" then return p ~= nil and p.rank >= c[3] end
  if kind == "cap" then return p ~= nil and p.max >= c[3] end
  return false
end
-- done = { ... } needs all conditions; done = { any = true, ... } needs one of them (a "stop at X, Y or Z" step)
local function stepDone(step, level, profs)
  if not step.done then return manualDone()[step.id] and true or false end
  local any = step.done.any
  for _, c in ipairs(step.done) do
    local met = condMet(c, level, profs)
    if any and met then return true end
    if not any and not met then return false end
  end
  return not any
end

local function factionGold()
  local db = type(WarTableForeverDB) == "table" and WarTableForeverDB or nil
  local mine, me = UnitFactionGroup and UnitFactionGroup("player"), FLT.CharKey and FLT.CharKey()
  local total, n = GetMoney and GetMoney() or 0, 1
  if db and type(db.infoGold) == "table" then
    for key, g in pairs(db.infoGold) do
      local c = type(db.chars) == "table" and db.chars[key]
      if key ~= me and type(g) == "table" and type(c) == "table" and c.faction == mine then
        total = total + (tonumber(g[1]) or 0); n = n + 1
      end
    end
  end
  return total, n, mine
end

local function createPanel(frame)
  local panel = CreateFrame("Frame", nil, frame)
  UI.PlacePanel(panel, frame)
  local W = UI.CONTENT_W - 2 * (UI.PANEL_INSET or 0)
  local LEFT_W = 420
  local RIGHT_X = LEFT_W + 40

  local title = FLT.NewFS(panel, nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -12); title:SetJustifyH("LEFT")
  local sub = FLT.NewFS(panel, nil, "OVERLAY", "GameFontHighlight")
  sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6); sub:SetJustifyH("LEFT"); sub:SetWidth(W - 32)
  local info = FLT.NewFS(panel, nil, "OVERLAY", "GameFontHighlightSmall")
  info:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -8); info:SetJustifyH("LEFT"); info:SetWidth(W - 32)
  local goldLine = FLT.NewFS(panel, nil, "OVERLAY", "GameFontHighlightSmall")
  goldLine:SetPoint("TOPLEFT", info, "BOTTOMLEFT", 0, -6); goldLine:SetJustifyH("LEFT"); goldLine:SetWidth(W - 32)

  local profHead = FLT.NewFS(panel, nil, "OVERLAY", "GameFontNormal")
  profHead:SetPoint("TOPLEFT", 16, -118); profHead:SetText("Professions  |cff9a9080(click one for its skill-up route)|r"); col(profHead, GOLD)
  local stepHead = FLT.NewFS(panel, nil, "OVERLAY", "GameFontNormal")
  stepHead:SetPoint("TOPLEFT", RIGHT_X, -118); col(stepHead, GOLD)

  local profRows, stepRows = {}, {}
  -- a click on a profession opens its Skill-Up Helper (Professions tab), aimed at the current cap
  local function openSkillUp(p)
    if not p then return end
    if type(WarTableForeverDB) == "table" and p.rank < p.max then
      WarTableForeverDB.skillUp = WarTableForeverDB.skillUp or {}
      WarTableForeverDB.skillUp.target = WarTableForeverDB.skillUp.target or {}
      WarTableForeverDB.skillUp.target[p.name] = p.max
    end
    FLT:OpenPanel("professions")
    local go = function() if FLT._wtProfPanel and FLT._wtProfPanel.WT_Show then FLT._wtProfPanel:WT_Show(p.name, "skillup") end end
    if C_Timer and C_Timer.After then C_Timer.After(0.1, go) else go() end
  end
  local function profRow(i)
    local r = profRows[i]
    if r then return r end
    r = {}
    r.btn = CreateFrame("Button", nil, panel); r.btn:SetSize(LEFT_W, 34)
    r.btn:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r.btn:SetScript("OnClick", function(self) openSkillUp(self.prof) end)
    r.btn:SetScript("OnEnter", function(self)
      if not self.prof then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(self.prof.name, 1, 0.82, 0)
      if self.prof.rank < self.prof.max then
        GameTooltip:AddLine("Click: the cheapest way to " .. self.prof.max .. " in the Skill-Up Helper. Materials your toons already hold count as free; the rest is priced from Auctionator.", 1, 1, 1, true)
      else
        GameTooltip:AddLine("At its cap. Click to see the Skill-Up Helper for this profession.", 1, 1, 1, true)
      end
      GameTooltip:Show()
    end)
    r.btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.name = FLT.NewFS(r.btn, nil, "OVERLAY", "GameFontHighlight"); r.name:SetJustifyH("LEFT")
    r.status = FLT.NewFS(r.btn, nil, "OVERLAY", "GameFontHighlightSmall"); r.status:SetJustifyH("LEFT"); r.status:SetWidth(LEFT_W - 8)
    profRows[i] = r
    return r
  end
  local function stepRow(i)
    local b = stepRows[i]
    if b then return b end
    b = CreateFrame("Button", nil, panel)
    b:SetWidth(W - RIGHT_X - 24)
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(14, 14); b.icon:SetPoint("TOPLEFT", 0, -1)
    b.tag = FLT.NewFS(b, nil, "OVERLAY", "GameFontNormalSmall"); b.tag:SetPoint("TOPLEFT", 20, 0); b.tag:SetJustifyH("LEFT")
    b.text = FLT.NewFS(b, nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("TOPLEFT", b.tag, "BOTTOMLEFT", 0, -2); b.text:SetJustifyH("LEFT"); b.text:SetWidth(W - RIGHT_X - 48)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b:SetScript("OnClick", function(self)
      if not self.step or self.step.done then return end -- game-checked steps tick themselves
      local d = manualDone()
      d[self.step.id] = not d[self.step.id] or nil
      panel:Refresh()
    end)
    b:SetScript("OnEnter", function(self)
      if not self.step then return end
      GameTooltip:SetOwner(self, "ANCHOR_LEFT")
      GameTooltip:AddLine(self.step.tag or "Step", 1, 0.82, 0)
      if self.step.done then GameTooltip:AddLine("Ticks itself when the game shows it is done.", 1, 1, 1, true)
      else GameTooltip:AddLine("Click to tick off (or untick). Saved for this toon.", 1, 1, 1, true) end
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    stepRows[i] = b
    return b
  end
  local doneLine = FLT.NewFS(panel, nil, "OVERLAY", "GameFontHighlightSmall"); doneLine:SetJustifyH("LEFT")
  local planLine = FLT.NewFS(panel, nil, "OVERLAY", "GameFontDisableSmall"); planLine:SetJustifyH("LEFT")

  function panel:Refresh()
    if InCombatLockdown and InCombatLockdown() then self.ofaStale = true; return end
    local name = UnitName and UnitName("player") or "?"
    local level = UnitLevel and UnitLevel("player") or 1
    local race = UnitRace and UnitRace("player") or ""
    local class = UnitClass and UnitClass("player") or ""
    local plan = FLT.WT_PLAN and FLT.WT_PLAN.toons and FLT.WT_PLAN.toons[name]
    local profs = myProfs()

    title:SetText(string.format("%s  |cffd0c8b0level %d %s %s|r", name, level, race, class))
    sub:SetText(plan and plan.role or "Not in the plan yet: add this toon to the Toon Roster doc.")
    local parts = { (GetZoneText and GetZoneText() or "") }
    -- XP: in a pcall, in case Forever hides these values from addons at some moment
    pcall(function()
      local xp, xpMax = UnitXP and UnitXP("player") or 0, UnitXPMax and UnitXPMax("player") or 0
      local rested = GetXPExhaustion and GetXPExhaustion() or nil
      if level < 60 and xpMax and xpMax > 0 then
        parts[#parts + 1] = string.format("XP %d%%", math.floor(xp / xpMax * 100))
        if rested and rested > 0 then parts[#parts + 1] = string.format("rested %d%% of a level", math.floor(rested / xpMax * 100)) end
      end
    end)
    info:SetText(table.concat(parts, "   |   ")); col(info, WHITE)
    local total, n, faction = factionGold()
    goldLine:SetText(string.format("Gold: %s   |   %s total (%d toon%s): %s", money(GetMoney and GetMoney() or 0),
      faction or "Faction", n, n == 1 and "" or "s", money(total)))
    col(goldLine, WHITE)

    -- professions, in the order the plan names them, then any others
    local order, seen = {}, {}
    if plan and plan.role then
      for word in plan.role:gmatch("[%a ]+") do
        local k = word:gsub("^%s+", ""):gsub("%s+$", ""):lower()
        if profs[k] and not seen[k] then order[#order + 1] = k; seen[k] = true end
      end
    end
    local rest = {}
    for k in pairs(profs) do if not seen[k] then rest[#rest + 1] = k end end
    table.sort(rest)
    for _, k in ipairs(rest) do order[#order + 1] = k end
    local y = -140
    for i, k in ipairs(order) do
      local p, r = profs[k], profRow(i)
      r.btn.prof = p; r.btn:ClearAllPoints(); r.btn:SetPoint("TOPLEFT", 12, y + 2); r.btn:Show()
      r.name:ClearAllPoints(); r.name:SetPoint("TOPLEFT", r.btn, "TOPLEFT", 4, -2)
      r.name:SetText(string.format("%s  |cffffffff%d / %d|r", p.name, p.rank, p.max))
      col(r.name, p.rank >= p.max and p.max < 300 and ORANGE or WHITE)
      local text, c = profStatus(p, level)
      r.status:ClearAllPoints(); r.status:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 8, -2)
      r.status:SetText(text); col(r.status, c)
      r.name:Show(); r.status:Show()
      y = y - 38
    end
    for i = #order + 1, #profRows do profRows[i].btn:Hide(); profRows[i].btn.prof = nil end
    if #order == 0 then
      local r = profRow(1); r.btn.prof = nil; r.btn:ClearAllPoints(); r.btn:SetPoint("TOPLEFT", 12, -138); r.btn:Show()
      r.name:ClearAllPoints(); r.name:SetPoint("TOPLEFT", r.btn, "TOPLEFT", 4, -2)
      r.name:SetText("No professions learned yet."); col(r.name, GREY); r.name:Show(); r.status:SetText("")
    end

    -- next steps: open ones in plan order, then a count of the done ones
    local steps = plan and plan.steps or {}
    local open, done = {}, 0
    for _, s in ipairs(steps) do
      if stepDone(s, level, profs) then done = done + 1 else open[#open + 1] = s end
    end
    stepHead:SetText(#steps > 0 and string.format("Next steps  |cffd0c8b0(%d of %d done)|r", done, #steps) or "Next steps")
    y = -140
    local shown = 0
    for i, s in ipairs(open) do
      if i > MAX_STEPS then break end
      shown = i
      local b = stepRow(i); b.step = s
      local waiting = s.from and level < s.from
      b.icon:SetTexture(waiting and "Interface\\RaidFrame\\ReadyCheck-NotReady" or "Interface\\RaidFrame\\ReadyCheck-Waiting")
      b.tag:SetText((s.stage and ("Stage " .. s.stage .. "  -  ") or "") .. (s.tag or "")
        .. (waiting and ("  -  from level " .. s.from) or "") .. (s.done and "" or "  -  tick by hand"))
      col(b.tag, waiting and GREY or GOLD)
      b.text:SetText(s.text or ""); col(b.text, waiting and GREY or WHITE)
      local h = (b.tag:GetStringHeight() or 12) + (b.text:GetStringHeight() or 12) + 6
      b:SetHeight(h); b:ClearAllPoints(); b:SetPoint("TOPLEFT", RIGHT_X, y); b:Show()
      y = y - h - 8
    end
    for i = shown + 1, #stepRows do stepRows[i]:Hide(); stepRows[i].step = nil end
    doneLine:ClearAllPoints(); doneLine:SetPoint("TOPLEFT", RIGHT_X, y - 4)
    if #steps == 0 then
      doneLine:SetText(plan and "No steps in the plan for this toon yet." or "This toon is not in the plan."); col(doneLine, GREY)
    elseif #open == 0 then
      doneLine:SetText("Every step for this toon is done. Time for new ones in the plan doc."); col(doneLine, GREEN)
    elseif #open > MAX_STEPS then
      doneLine:SetText(string.format("+ %d more after these.", #open - MAX_STEPS)); col(doneLine, GREY)
    else doneLine:SetText("") end
    planLine:ClearAllPoints(); planLine:SetPoint("BOTTOMLEFT", 16, 8)
    planLine:SetText("Plan updated " .. tostring(FLT.WT_PLAN and FLT.WT_PLAN.updated or "?") .. ". Steps tick themselves when the game shows them done; others tick by click.")
  end

  -- live updates while the tab is open; otherwise it catches up when shown
  local ev = CreateFrame("Frame", nil, panel)
  for _, e in ipairs({ "PLAYER_LEVEL_UP", "PLAYER_XP_UPDATE", "PLAYER_MONEY", "SKILL_LINES_CHANGED",
    "ZONE_CHANGED_NEW_AREA", "UPDATE_EXHAUSTION", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
  local queued = false
  ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" and not panel.ofaStale then return end
    if not panel:IsVisible() then panel.ofaStale = true; return end
    if queued then return end
    queued = true
    local run = function() queued = false; panel.ofaStale = nil; panel:Refresh() end
    if C_Timer and C_Timer.After then C_Timer.After(0.3, run) else run() end
  end)
  panel:SetScript("OnShow", function(self) self.ofaStale = nil; self:Refresh() end)
  return panel
end

UI.RegisterPanel({ key = "thistoon", label = "This Toon", order = 0.5, tabWidth = 104, create = createPanel })
