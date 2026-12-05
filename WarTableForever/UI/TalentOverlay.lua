local _, FLT = ...

-- WarTable Forever: the plan over the game's own talent window (PlayerSpellsFrame.TalentsFrame).
--   gold number at a talent's top left = the points your build puts there (green once you have them all)
--   gold box around one talent        = your next point, in the build's point order
-- The build is one of your class's two saved presets in the Talent Trees tab; each toon picks its own
-- (the line under the trees switches between Preset 1 and Preset 2). Display only: it never spends a point.
-- Nothing is drawn in combat or while the gamepad UI is on (Forever runs the gamepad's navigation through
-- every frame of the open window).

local overlay, hooked
local badges, box = {}, nil

local function talentsFrame() return PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame or nil end
-- only while the game is actually in its gamepad interface (not merely with controller support switched on)
local function padUI()
  local get = C_InputInterfaceStyle and C_InputInterfaceStyle.GetCurrentStyle
  local pad = Enum and Enum.InputDeviceInterfaceType and Enum.InputDeviceInterfaceType.Gamepad
  if type(get) ~= "function" or pad == nil then return false end
  local ok, style = pcall(get)
  return (ok and style == pad) and true or false
end
local function classID() return UnitClass and select(3, UnitClass("player")) or nil end

-- which preset this toon follows (1 or 2), saved per character
local function presetIndex()
  local c = type(WarTableForeverCharDB) == "table" and WarTableForeverCharDB.wtBuild
  return (c == 2) and 2 or 1
end
local function build()
  local id = classID()
  local all = type(WarTableForeverDB) == "table" and WarTableForeverDB.talentPresets
  local p = id and type(all) == "table" and type(all[id]) == "table" and all[id][presetIndex()]
  -- presets are made the first time the Talent Trees tab opens; until then Preset 1 is the tab's working plan
  if type(p) ~= "table" and presetIndex() == 1 and id and type(WarTableForeverDB) == "table" and type(WarTableForeverDB.talentPlans) == "table" then
    p = WarTableForeverDB.talentPlans[id]
  end
  if type(p) ~= "table" or type(p.ranks) ~= "table" then return nil end
  return p
end

-- the toon's current rank in a talent, from the game
local function currentRank(configID, nodeID)
  if not (configID and C_Traits and C_Traits.GetNodeInfo) then return 0 end
  local ok, n = pcall(C_Traits.GetNodeInfo, configID, nodeID)
  if not ok or type(n) ~= "table" then return 0 end
  return tonumber(n.ranksPurchased or n.currentRank) or 0
end

-- the first point of the build's order the toon has not spent yet: nodeID or nil
local function nextPoint(p, configID)
  local seen = {}
  for _, nodeID in ipairs(p.order or {}) do
    local n = (seen[nodeID] or 0) + 1
    if n <= (p.ranks[nodeID] or 0) then
      seen[nodeID] = n
      if currentRank(configID, nodeID) < n then return nodeID end
    end
  end
  return nil
end

local GOLD, GREEN = { 1, 0.82, 0.2 }, { 0.45, 0.9, 0.45 }

local function makeOverlay(tfr)
  local host = tfr.ButtonsParent or tfr
  overlay = CreateFrame("Frame", nil, host)
  overlay:SetAllPoints(host); overlay:EnableMouse(false)
  overlay:SetFrameLevel((host:GetFrameLevel() or 1) + 40)
  -- the box around the next point: four gold edges
  box = CreateFrame("Frame", nil, overlay); box:EnableMouse(false)
  box.edges = {}
  for i = 1, 4 do
    local t = box:CreateTexture(nil, "OVERLAY"); t:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1); box.edges[i] = t
  end
  local e = box.edges
  e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(2)
  e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(2)
  e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(2)
  e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(2)
  box:Hide()
  -- the line under the trees: which preset this toon follows; click to switch
  local note = CreateFrame("Button", nil, tfr)
  note:SetSize(470, 18); note:SetPoint("BOTTOMLEFT", tfr, "BOTTOMLEFT", 30, 10)
  note:SetFrameLevel((tfr:GetFrameLevel() or 1) + 60)
  note.text = FLT.NewFS(note, nil, "OVERLAY", "GameFontNormalSmall"); note.text:SetAllPoints(); note.text:SetJustifyH("LEFT")
  note:SetScript("OnClick", function()
    if type(WarTableForeverCharDB) ~= "table" then return end
    WarTableForeverCharDB.wtBuild = (presetIndex() == 1) and 2 or 1
    FLT.RefreshTalentOverlay()
  end)
  note:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("WarTable talent plan", 1, 0.82, 0)
    GameTooltip:AddLine("Gold numbers: the points your build puts in each talent (green once you have them all).", 1, 1, 1, true)
    GameTooltip:AddLine("Gold box: your next point, in the build's point order.", 1, 1, 1, true)
    GameTooltip:AddLine("No box? The build has no point order: click the talents in order in Talent Trees, or import it again.", 0.7, 0.7, 0.7, true)
    GameTooltip:AddLine("Click to switch this toon between Preset 1 and Preset 2. Edit the presets in WarTable > Talent Trees.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
  end)
  note:SetScript("OnLeave", function() GameTooltip:Hide() end)
  overlay.note = note
end

local function badge(i)
  local b = badges[i]
  if b then return b end
  b = CreateFrame("Frame", nil, overlay); b:SetSize(20, 15); b:EnableMouse(false)
  b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints(); b.bg:SetColorTexture(0.05, 0.04, 0.02, 0.88)
  b.text = FLT.NewFS(b, nil, "OVERLAY", "GameFontNormalSmall"); b.text:SetPoint("CENTER")
  badges[i] = b
  return b
end

local function hideAll()
  for _, b in ipairs(badges) do b:Hide() end
  if box then box:Hide() end
end

function FLT.RefreshTalentOverlay()
  local tfr = talentsFrame()
  if not tfr or not tfr:IsShown() or padUI() then return end
  if InCombatLockdown and InCombatLockdown() then return end
  if not tfr.GetTalentButtonByNodeID then
    if not FLT._wtNoNodeLookup and FLT.Msg then FLT._wtNoNodeLookup = true; FLT.Msg("talent plan: this talent window has no talent lookup, so the plan can't be drawn on it. Please tell Claude.") end
    return
  end
  if not overlay then makeOverlay(tfr) end
  hideAll()
  local p = build()
  local configID = C_ClassTalents and C_ClassTalents.GetActiveConfigID and select(2, pcall(C_ClassTalents.GetActiveConfigID)) or nil
  local label = "|cffffd200WarTable:|r Preset " .. presetIndex() .. " (click to switch)"
  local planned, left = 0, 0
  if p then
    local n = 0
    for nodeID, rank in pairs(p.ranks) do
      if rank and rank > 0 then
        local ok, btn = pcall(tfr.GetTalentButtonByNodeID, tfr, nodeID)
        if ok and btn then
          n = n + 1; planned = planned + rank
          local have = currentRank(configID, nodeID)
          if have < rank then left = left + (rank - have) end
          local b = badge(n)
          b:ClearAllPoints(); b:SetPoint("TOPLEFT", btn, "TOPLEFT", -5, 5)
          -- above the button it labels: the game's buttons can sit higher than our layer
          local okL, lv = pcall(btn.GetFrameLevel, btn)
          if okL and lv and lv + 10 > b:GetFrameLevel() then b:SetFrameLevel(lv + 10) end
          local c = have >= rank and GREEN or GOLD
          b.text:SetText(tostring(rank)); b.text:SetTextColor(c[1], c[2], c[3])
          b:Show()
        end
      end
    end
    local nxt = nextPoint(p, configID)
    if nxt then
      local ok, btn = pcall(tfr.GetTalentButtonByNodeID, tfr, nxt)
      if ok and btn then
        box:ClearAllPoints(); box:SetPoint("TOPLEFT", btn, "TOPLEFT", -4, 4); box:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 4, -4)
        local okL, lv = pcall(btn.GetFrameLevel, btn)
        if okL and lv then box:SetFrameLevel(lv + 9) end
        box:Show()
      end
    end
    if planned == 0 then label = label .. "  -  empty: build it in Talent Trees"
    elseif not p.order or #p.order == 0 then label = label .. string.format("  -  %d planned, %d to go, no point order", planned, left)
    else label = label .. string.format("  -  %d planned, %d to go", planned, left) end
  else
    label = label .. "  -  no build yet: make one in Talent Trees"
  end
  overlay.note.text:SetText(label)
  overlay.note:Show()
end

local outerHooked = false
local function hook()
  -- the outer window too: if its Talents page did not exist yet when we looked, try again each time it opens
  if not outerHooked and PlayerSpellsFrame and PlayerSpellsFrame.HookScript then
    outerHooked = true
    PlayerSpellsFrame:HookScript("OnShow", function()
      if C_Timer and C_Timer.After then C_Timer.After(0.1, function() hook(); FLT.RefreshTalentOverlay() end) end
    end)
  end
  local tfr = talentsFrame()
  if hooked or not tfr or padUI() then return end
  hooked = true
  tfr:HookScript("OnShow", function()
    if C_Timer and C_Timer.After then C_Timer.After(0.2, FLT.RefreshTalentOverlay); C_Timer.After(0.8, FLT.RefreshTalentOverlay)
    else FLT.RefreshTalentOverlay() end
  end)
  tfr:HookScript("OnHide", hideAll)
  if FLT.Msg then FLT.Msg("talent plan attached to the game's talent window.") end
  if tfr:IsShown() then FLT.RefreshTalentOverlay() end
end

-- the game's talent window loads on demand (Blizzard_PlayerSpells); hook it when it appears
local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "TRAIT_NODE_CHANGED", "TRAIT_CONFIG_UPDATED",
  "TRAIT_TREE_CURRENCY_INFO_UPDATED", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
local queued = false
ev:SetScript("OnEvent", function(_, event, arg1)
  -- the talent window is made by one of Blizzard's own UI parts, loaded on demand and named differently between
  -- clients: after any of them loads (and after login), look for it a moment later, when its frames exist
  if event == "ADDON_LOADED" then
    if type(arg1) == "string" and arg1:find("^Blizzard_") and C_Timer and C_Timer.After then C_Timer.After(0.6, hook) end
    return
  end
  if event == "PLAYER_LOGIN" then
    if C_Timer and C_Timer.After then C_Timer.After(1, hook); C_Timer.After(5, hook) else hook() end
    return
  end
  local tfr = talentsFrame()
  if not (tfr and tfr:IsShown()) or queued then return end
  queued = true
  local run = function() queued = false; FLT.RefreshTalentOverlay() end
  if C_Timer and C_Timer.After then C_Timer.After(0.2, run) else run() end
end)
