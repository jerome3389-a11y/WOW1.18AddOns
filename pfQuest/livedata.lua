-- pfQuest live data (self-adaptive): quest givers and mob sightings
-- recorded from the game itself, instead of only from the static
-- database (pfQuest-turtle/db). Custom quests, NPCs and mobs that are
-- not in the database become visible on the map after the player has
-- encountered them once. The static database stays as fallback.
--
-- HARD LIMITS (no live channel exists for these):
-- * An NPC the player never met cannot be known as a quest giver,
--   and its position cannot be known either. Only the database knows
--   unencountered givers.
-- * Game-object quest starters have no live path at all.
-- * No API exposes an NPC's entry ID, the quest IDs/titles of a
--   giver that was only flagged by npcFlags, or hostile-mob world
--   coordinates. Mob positions are always the PLAYER's position at
--   the time of the sighting.
-- * SuperWoW UnitPosition is friendly-only; never used here.
-- * GetQuestgiverQuestID is SuperWoW 3.0 (unreleased); not used.
--
-- Data (SavedVariables "pfQuest_LiveData", account-wide, persists
-- across sessions):
--   givers[name] = { x, y, zone, quests = { { title, level } },
--                    active = { { title, level } }, time }
--     x/y are 0-100 map percent (same scale as the static database),
--     zone is a pfQuest zone ID. "quests" are offered (available)
--     quests, "active" are quests ready to turn in.
--   mobs[name] = { x1, y1, x2, y2, zone, count }
--     bounding box of player positions at sighting time (same model
--     as MobInfo2), zone is a pfQuest zone ID.

-- SavedVariables table. The .toc declares it; on first run it is nil
-- and starts empty. Methods are attached below on every load (they
-- are not saved, only the data is).
pfQuest_LiveData = pfQuest_LiveData or {}
pfQuest_LiveData.givers = pfQuest_LiveData.givers or {}
pfQuest_LiveData.mobs = pfQuest_LiveData.mobs or {}

-- LivePlayerPosition
-- Returns the player's current map position as 0-100 percent coords
-- plus the pfQuest zone ID, or nothing when no usable position
-- exists. (0,0) means the current map has no player position
-- (instance or unknown map) and is dropped, never recorded.
local function LivePlayerPosition()
  local x, y = GetPlayerMapPosition("player")
  if not x or not y then return end
  if x == 0 and y == 0 then return end
  if not pfMap or not pfMap.GetMapID then return end
  -- pcall: an unknown Turtle custom zone must not error the recorder
  local ok, zone = pcall(pfMap.GetMapID, pfMap, GetCurrentMapContinent(), GetCurrentMapZone())
  if not ok or not zone then return end
  -- one decimal is plenty for a map marker and keeps the saved table small
  x = math.floor(x * 1000 + 0.5) / 10
  y = math.floor(y * 1000 + 0.5) / 10
  return x, y, zone
end

-- RecordGiver
-- Records an NPC as a quest giver at the player's current position.
-- A fresh non-empty quest list (from a real conversation) replaces
-- the old one; a nil list (npcFlags sighting, no conversation) or an
-- empty list (gossip window with no quests) keeps whatever was
-- recorded before, so one empty window cannot wipe a recorded list.
-- A name that cannot be read is skipped, never guessed.
local function RecordGiver(name, quests, active)
  if not name or name == "" then return end
  local x, y, zone = LivePlayerPosition()
  if not x then return end
  local rec = pfQuest_LiveData.givers[name]
  if not rec then
    rec = {}
    pfQuest_LiveData.givers[name] = rec
  end
  rec.x = x
  rec.y = y
  rec.zone = zone
  rec.time = time()
  if quests and table.getn(quests) > 0 then rec.quests = quests end
  if active and table.getn(active) > 0 then rec.active = active end
end

-- RecordMob
-- Records a mob sighting at the player's current position, expanding
-- the bounding box (same model as MobInfo2). A sighting in another
-- zone starts a fresh box for that zone.
local function RecordMob(name)
  if not name or name == "" then return end
  local x, y, zone = LivePlayerPosition()
  if not x then return end
  local rec = pfQuest_LiveData.mobs[name]
  if not rec then
    rec = { x1 = x, y1 = y, x2 = x, y2 = y, zone = zone, count = 0 }
    pfQuest_LiveData.mobs[name] = rec
  end
  if rec.zone ~= zone then
    rec.x1, rec.y1, rec.x2, rec.y2 = x, y, x, y
    rec.zone = zone
    rec.count = 0
  end
  if x < rec.x1 then rec.x1 = x end
  if y < rec.y1 then rec.y1 = y end
  if x > rec.x2 then rec.x2 = x end
  if y > rec.y2 then rec.y2 = y end
  rec.count = rec.count + 1
end

-- IsQuestGiver
-- True when the unit's npcFlags has the quest-giver bit (0x2).
-- That means "giver or taker, for someone" only: no quest titles,
-- IDs, levels, or position come with it. nampower only (nil when
-- absent); GetUnitField exists since nampower 2.14.0. The pcall
-- guards a bad unit token or field name.
local function IsQuestGiver(unit)
  if not unit or not UnitExists(unit) then return false end
  if not GetUnitField then return false end
  local ok, flags = pcall(GetUnitField, unit, "npcFlags")
  if not ok or not flags then return false end
  return bit.band(flags, 0x2) ~= 0
end

-- OnGossipShow
-- Gossip window open: record the NPC talked to with the quests it
-- offers / has ready to turn in. GetGossipAvailableQuests and
-- GetGossipActiveQuests return stride-3 values (title, level,
-- <third value>); the third value is undocumented, only title and
-- level are read.
local function OnGossipShow()
  local name = UnitName("target")
  if not name then return end
  local avail, active = {}, {}
  local availRet = { GetGossipAvailableQuests() }
  for i = 1, table.getn(availRet), 3 do
    if availRet[i] then
      table.insert(avail, { title = availRet[i], level = availRet[i + 1] })
    end
  end
  local activeRet = { GetGossipActiveQuests() }
  for i = 1, table.getn(activeRet), 3 do
    if activeRet[i] then
      table.insert(active, { title = activeRet[i], level = activeRet[i + 1] })
    end
  end
  RecordGiver(name, avail, active)
end

-- OnQuestGreeting
-- Pure-quest NPC window open (no gossip options): record the NPC
-- with its available / active quests.
local function OnQuestGreeting()
  local name = UnitName("target")
  if not name then return end
  local avail, active = {}, {}
  if GetNumAvailableQuests then
    for i = 1, GetNumAvailableQuests() do
      local title = GetAvailableTitle(i)
      if title then
        table.insert(avail, { title = title, level = GetAvailableLevel(i) })
      end
    end
  end
  if GetNumActiveQuests then
    for i = 1, GetNumActiveQuests() do
      local title = GetActiveTitle(i)
      if title then
        table.insert(active, { title = title, level = GetActiveLevel(i) })
      end
    end
  end
  RecordGiver(name, avail, active)
end

-- OnTargetChanged
-- Target changed: record an attackable non-player target as a mob
-- sighting (same gate as MobInfo2), and any target whose npcFlags
-- has the quest-giver bit as a giver (no quest list; the flag alone
-- carries no quest detail).
local function OnTargetChanged()
  if not UnitExists("target") then return end
  local name = UnitName("target")
  if not name then return end
  if not UnitIsPlayer("target") and UnitCanAttack("player", "target") then
    RecordMob(name)
  end
  if IsQuestGiver("target") then
    RecordGiver(name, nil, nil)
  end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("GOSSIP_SHOW")
frame:RegisterEvent("QUEST_GREETING")
frame:RegisterEvent("PLAYER_TARGET_CHANGED")
frame:SetScript("OnEvent", function()
  if event == "GOSSIP_SHOW" then
    OnGossipShow()
  elseif event == "QUEST_GREETING" then
    OnQuestGreeting()
  elseif event == "PLAYER_TARGET_CHANGED" then
    OnTargetChanged()
  end
end)

-- Mouseover: there is no UPDATE_MOUSEOVER_UNIT event in 1.12, so the
-- GameTooltip OnShow hook is used (same pattern as MobInfo2). The
-- previous handler is chained, never replaced, so other addons that
-- hook the tooltip keep working whatever the load order is.
if GameTooltip then
  local tooltipOnShowOrig = GameTooltip:GetScript("OnShow")
  GameTooltip:SetScript("OnShow", function()
    if tooltipOnShowOrig then tooltipOnShowOrig() end
    if not UnitExists("mouseover") then return end
    if UnitIsPlayer("mouseover") then return end
    local name = UnitName("mouseover")
    if not name then return end
    if UnitCanAttack("player", "mouseover") then
      RecordMob(name)
    end
    if IsQuestGiver("mouseover") then
      RecordGiver(name, nil, nil)
    end
  end)
end

-- Lookup API used by pfDatabase (database.lua). Lookups return fresh
-- copies, never references into the saved tables, so callers cannot
-- mutate recorded data by accident.

-- GetGivers(zoneID)
-- Returns a list of { name, x, y, zone, quests, active, time } for
-- live-recorded givers. zoneID nil means all zones.
function pfQuest_LiveData:GetGivers(zoneID)
  local out = {}
  if not self.givers then return out end
  for name, g in pairs(self.givers) do
    if type(g) == "table" and g.x and g.y and g.zone
      and (not zoneID or g.zone == zoneID) then
      local quests, active
      if type(g.quests) == "table" then
        quests = {}
        for i, q in pairs(g.quests) do
          if type(q) == "table" then
            quests[i] = { title = q.title, level = q.level }
          end
        end
      end
      if type(g.active) == "table" then
        active = {}
        for i, q in pairs(g.active) do
          if type(q) == "table" then
            active[i] = { title = q.title, level = q.level }
          end
        end
      end
      table.insert(out, { name = name, x = g.x, y = g.y, zone = g.zone,
        quests = quests, active = active, time = g.time })
    end
  end
  return out
end

-- GetMobPosition(name)
-- Returns { x, y, zone, count, source } for a mob name (bbox centre)
-- or nil when nothing was ever recorded. Own recordings win; the
-- MobInfo2 database is merged in as a second source (optional read,
-- never a hard dependency). MobInfo2 keys are "Name:Level" and
-- objective text gives no level, so all levels of the name are
-- scanned and merged into one box. Stored "ml" is
-- "x1/y1/x2/y2/c/z/n" with Blizzard (continent, zone-index); the
-- zone is mapped by zone NAME (GetMapZones), never by MobInfo2's
-- visited-only zone table. Records in different zones are not
-- merged: one mob, one zone (the first zone found wins).
function pfQuest_LiveData:GetMobPosition(name)
  if not name or name == "" then return nil end

  -- own recordings first
  local rec = self.mobs and self.mobs[name]
  if rec and rec.zone and rec.x1 and rec.y1 and rec.x2 and rec.y2 then
    return { x = (rec.x1 + rec.x2) / 2, y = (rec.y1 + rec.y2) / 2,
      zone = rec.zone, count = rec.count or 0, source = "live" }
  end

  -- MobInfo2 database (nil-guarded optional read)
  if MobInfoDB and pfMap and pfMap.GetMapIDByName then
    local prefix = name .. ":"
    local plen = string.len(prefix)
    local x1, y1, x2, y2, zone, count
    for key, data in pairs(MobInfoDB) do
      if type(key) == "string" and string.sub(key, 1, plen) == prefix
        and type(data) == "table" and type(data.ml) == "string" then
        -- no trailing "/" in the pattern: the live store writes
        -- "x1/y1/x2/y2/c/z/n" (7 fields) but import-adapted records
        -- write "x1/y1/x2/y2/cont/zone" (6 fields, no trailing
        -- slash) and must match too
        local _, _, sx1, sy1, sx2, sy2, sc, sz =
          strfind(data.ml, "^([^/]*)/([^/]*)/([^/]*)/([^/]*)/([^/]*)/([^/]*)")
        local ix1, iy1, ix2, iy2, ic, iz =
          tonumber(sx1), tonumber(sy1), tonumber(sx2), tonumber(sy2),
          tonumber(sc), tonumber(sz)
        if ix1 and iy1 and ix2 and iy2 and ic and iz then
          -- skip 0,0-only boxes (instance / unknown-map sightings)
          if not (ix1 == 0 and iy1 == 0 and ix2 == 0 and iy2 == 0) then
            local zones = { GetMapZones(ic) }
            local zid = zones[iz] and pfMap:GetMapIDByName(zones[iz]) or nil
            if zid then
              if not zone then
                zone = zid
                x1, y1, x2, y2 = ix1, iy1, ix2, iy2
                count = 1
              elseif zone == zid then
                if ix1 < x1 then x1 = ix1 end
                if iy1 < y1 then y1 = iy1 end
                if ix2 > x2 then x2 = ix2 end
                if iy2 > y2 then y2 = iy2 end
                count = count + 1
              end
            end
          end
        end
      end
    end
    if zone and x1 then
      return { x = (x1 + x2) / 2, y = (y1 + y2) / 2,
        zone = zone, count = count, source = "mobinfo" }
    end
  end

  return nil
end
