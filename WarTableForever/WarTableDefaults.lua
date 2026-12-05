local _, FLT = ...

-- WarTable Forever: starting switches from the feature matrix (WoW Forever Addon Feature Matrix, Dec 2026).
-- Applied once per account at login, over anything the welcome setup saved. Bump APPLY_VERSION to apply a
-- changed list again. Every switch here can still be changed in the window afterwards; the setting you pick
-- there is kept until APPLY_VERSION changes.
local APPLY_VERSION = 1

-- QoL switches (key = value). Comments give the matrix row.
local QOL = {
  autoAccept = false,  -- row 6: auto accept quests - not needed
  autoTurnIn = false,  -- row 6: auto turn in quests - not needed
  quickLoot  = false,  -- row 37: quick loot - not needed
  autoRepair = false,  -- row 37: auto repair - not needed
  sellJunk   = false,  -- row 37: sell junk - not needed
  bagsFull   = false,  -- row 37: bags full helper - not needed
  questXP    = true,   -- row 7: quest XP on the experience bar - OneForAll
  mmCollect  = true,   -- row 38: minimap button collector - OneForAll
  ahScan     = false,  -- row 25: auction house scanning stays with Auctionator; no OFA tab or scan in the AH
  guildMap   = false,  -- private build: guild members on the map (sends nothing anyway)
  guildGames = false,  -- private build: guild games (sends nothing anyway)
}

local function apply()
  if type(WarTableForeverDB) ~= "table" then return end
  if WarTableForeverDB.wtDefaults == APPLY_VERSION then return end
  local QoL = FLT.QoL
  if QoL and QoL.Set then
    for key, value in pairs(QOL) do pcall(QoL.Set, key, value) end
  end
  -- row 5: quest share popup in dungeons - not needed
  WarTableForeverDB.questShare = WarTableForeverDB.questShare or {}
  WarTableForeverDB.questShare.popup = false
  -- row 20: who can craft a recipe (other users) - not needed
  if FLT.SetRecipeShareEnabled then pcall(FLT.SetRecipeShareEnabled, false) end
  -- row 31: alert when a nearby beast teaches a higher rank - not needed
  if FLT.SetPetTeachAlertsEnabled then pcall(FLT.SetPetTeachAlertsEnabled, FLT, false) end
  WarTableForeverDB.wtDefaults = APPLY_VERSION
  if FLT.Msg then FLT.Msg("starting switches applied (feature matrix). You can still change any of them in the window.") end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self)
  self:UnregisterAllEvents()
  -- after the other modules finished their own PLAYER_LOGIN work
  if C_Timer and C_Timer.After then C_Timer.After(1, apply) else apply() end
end)
