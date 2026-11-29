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
--
-- File persistence (SuperWoW ImportFile/ExportFile, see below):
--   the whole table is also written to
--   <game directory>\imports\pfQuest_LiveData.txt, so it survives a
--   SavedVariables clear. The file is per-installation, shared by all
--   characters on that install; on startup its records are merged
--   into the runtime table. Caps: 500 givers, 500 mobs.

-- SavedVariables table. The .toc declares it; on first run it is nil
-- and starts empty. Methods are attached below on every load (they
-- are not saved, only the data is).
pfQuest_LiveData = pfQuest_LiveData or {}
pfQuest_LiveData.givers = pfQuest_LiveData.givers or {}
pfQuest_LiveData.mobs = pfQuest_LiveData.mobs or {}

-- File persistence (SuperWoW ImportFile/ExportFile, 1.3+, roy uses 2.2)
-- The whole live table is written as a text snapshot to
-- <game directory>\imports\pfQuest_LiveData.txt, so it survives a
-- SavedVariables clear. The file is per-installation, shared by all
-- characters on that install: on startup its records are merged into
-- the runtime table, so alts learn from each other.
-- SavedVariables stays the primary runtime store; the file is the
-- durable backup. No file API, no combat, or a failed call only means
-- SavedVariables-only behaviour: never an error, never a warning.
-- Format (one record per line, fields separated by "|"):
--   PFQUEST_LIVEDATA_V1
--   G|<name>|<x>|<y>|<zone>|<time>|<nQ>|<title>|<level>|...|<nA>|<title>|<level>|...
--   M|<name>|<x1>|<y1>|<x2>|<y2>|<zone>|<count>
-- Names and titles are escaped: "\" -> "\\", "|" -> "\|", every byte
-- below 32 or at/above 127 -> "\ddd" (decimal byte escape), so the
-- file is pure ASCII whatever the client encoding is. A repeated
-- version line is skipped, and a later line for the same name wins:
-- the result is correct even if the file holds two appended snapshots
-- (overwrite-vs-append is undocumented). Caps: 500 givers, 500 mobs.
local LIVE_FILE = "pfQuest_LiveData.txt"
local LIVE_VERSION = "PFQUEST_LIVEDATA_V1"
local LIVE_GIVER_CAP = 500
local LIVE_MOB_CAP = 500
local LIVE_WRITE_INTERVAL = 300
local LIVE_MAX_LINES = 5000
local LIVE_MAX_LINE = 4096
local fileDirty = false

-- EscapeField
-- ASCII-safe escaping for one field: backslash, the "|" delimiter,
-- and every byte below 32 or at/above 127 become backslash escapes.
-- Other bytes pass through unchanged.
local function EscapeField(s)
  if s == nil then return "" end
  s = tostring(s)
  local out = {}
  for i = 1, string.len(s) do
    local b = string.byte(s, i)
    if b == 92 then
      table.insert(out, "\\\\")
    elseif b == 124 then
      table.insert(out, "\\|")
    elseif b < 32 or b >= 127 then
      table.insert(out, string.format("\\%03d", b))
    else
      table.insert(out, string.sub(s, i, i))
    end
  end
  return table.concat(out)
end

-- UnescapeField
-- Inverse of EscapeField. Returns nil on any bad escape (a trailing
-- backslash, or "\" followed by anything but "\", "|" or 3 digits):
-- the caller drops the whole line.
local function UnescapeField(s)
  local out = {}
  local i = 1
  local n = string.len(s)
  while i <= n do
    local c = string.sub(s, i, i)
    if c ~= "\\" then
      table.insert(out, c)
      i = i + 1
    else
      local d = string.sub(s, i + 1, i + 1)
      if d == "\\" then
        table.insert(out, "\\")
        i = i + 2
      elseif d == "|" then
        table.insert(out, "|")
        i = i + 2
      elseif d ~= "" and string.find("0123456789", d, 1, true) then
        local digits = string.sub(s, i + 1, i + 3)
        if string.len(digits) ~= 3 then return nil end
        local b = tonumber(digits)
        if not b or b > 255 then return nil end
        table.insert(out, string.char(b))
        i = i + 4
      else
        return nil
      end
    end
  end
  return table.concat(out)
end

-- SplitEscaped
-- Splits a line on unescaped "|" only: "\|" stays inside its field
-- (escapes kept verbatim; UnescapeField runs afterwards, per field).
local function SplitEscaped(line)
  local fields = {}
  local cur = {}
  local i = 1
  local n = string.len(line)
  while i <= n do
    local c = string.sub(line, i, i)
    if c == "\\" and i < n then
      table.insert(cur, c)
      table.insert(cur, string.sub(line, i + 1, i + 1))
      i = i + 2
    elseif c == "|" then
      table.insert(fields, table.concat(cur))
      cur = {}
      i = i + 1
    else
      table.insert(cur, c)
      i = i + 1
    end
  end
  table.insert(fields, table.concat(cur))
  return fields
end

-- ParseNum / ParseInt
-- Strict number reads: nil on anything that is not a plain number
-- (ParseInt additionally requires integer form). Empty means absent.
local function ParseNum(s)
  if s == nil or s == "" then return nil end
  if not string.find(s, "^%-?%d+%.?%d*$") then return nil end
  return tonumber(s)
end

local function ParseInt(s)
  if s == nil or s == "" then return nil end
  if not string.find(s, "^%-?%d+$") then return nil end
  return tonumber(s)
end

-- QuestCount
-- table.getn guarded for a non-table (a corrupt SavedVariables
-- entry): counts as empty instead of erroring.
local function QuestCount(t)
  if type(t) ~= "table" then return 0 end
  return table.getn(t)
end

-- QuestsEqual
-- True when two quest lists (nil counts as empty) hold the same
-- titles and levels in the same order. Used only to tell a real
-- change (worth a file write) from a repeat sighting.
local function QuestsEqual(a, b)
  if QuestCount(a) ~= QuestCount(b) then return false end
  for i = 1, QuestCount(a) do
    local qa, qb = a[i], b[i]
    if type(qa) ~= "table" or type(qb) ~= "table" then return false end
    if qa.title ~= qb.title or qa.level ~= qb.level then return false end
  end
  return true
end

-- PruneLiveData
-- Caps the runtime tables (500 givers, 500 mobs) so neither the
-- SavedVariables nor the file grows without bound. Givers go
-- oldest-first by time (no time counts as 0); mobs go lowest-count
-- first. Runs after every record and after an import merge.
local function PruneLiveData()
  local n = 0
  for _ in pairs(pfQuest_LiveData.givers) do n = n + 1 end
  while n > LIVE_GIVER_CAP do
    local worst, worstTime
    for name, g in pairs(pfQuest_LiveData.givers) do
      local t = (type(g) == "table" and type(g.time) == "number") and g.time or 0
      if not worstTime or t < worstTime then
        worst, worstTime = name, t
      end
    end
    if not worst then break end
    pfQuest_LiveData.givers[worst] = nil
    n = n - 1
  end
  n = 0
  for _ in pairs(pfQuest_LiveData.mobs) do n = n + 1 end
  while n > LIVE_MOB_CAP do
    local worst, worstCount
    for name, m in pairs(pfQuest_LiveData.mobs) do
      local c = (type(m) == "table" and type(m.count) == "number") and m.count or 0
      if not worstCount or c < worstCount then
        worst, worstCount = name, c
      end
    end
    if not worst then break end
    pfQuest_LiveData.mobs[worst] = nil
    n = n - 1
  end
end

-- SerializeLiveData
-- Whole-table snapshot as text: version line, then one line per
-- giver ("G") and mob ("M"). Stops at the caps, so a file written
-- from an over-cap table still holds at most cap records per type.
local function SerializeLiveData()
  local lines = { LIVE_VERSION }
  local n = 0
  for name, g in pairs(pfQuest_LiveData.givers) do
    if type(g) == "table" and type(g.x) == "number" and type(g.y) == "number"
      and type(g.zone) == "number" and n < LIVE_GIVER_CAP then
      local gtime = (type(g.time) == "number") and math.floor(g.time) or 0
      local qfields, nq = {}, 0
      local quests = (type(g.quests) == "table") and g.quests or {}
      for i = 1, table.getn(quests) do
        local q = quests[i]
        if type(q) == "table" and type(q.title) == "string" then
          nq = nq + 1
          table.insert(qfields, EscapeField(q.title))
          if type(q.level) == "number" then
            table.insert(qfields, string.format("%d", math.floor(q.level)))
          else
            table.insert(qfields, "")
          end
        end
      end
      local afields, na = {}, 0
      local active = (type(g.active) == "table") and g.active or {}
      for i = 1, table.getn(active) do
        local q = active[i]
        if type(q) == "table" and type(q.title) == "string" then
          na = na + 1
          table.insert(afields, EscapeField(q.title))
          if type(q.level) == "number" then
            table.insert(afields, string.format("%d", math.floor(q.level)))
          else
            table.insert(afields, "")
          end
        end
      end
      local parts = { "G", EscapeField(name),
        string.format("%.1f", g.x), string.format("%.1f", g.y),
        string.format("%d", math.floor(g.zone)), string.format("%d", gtime),
        string.format("%d", nq) }
      for i = 1, table.getn(qfields) do table.insert(parts, qfields[i]) end
      table.insert(parts, string.format("%d", na))
      for i = 1, table.getn(afields) do table.insert(parts, afields[i]) end
      table.insert(lines, table.concat(parts, "|"))
      n = n + 1
    end
  end
  n = 0
  for name, m in pairs(pfQuest_LiveData.mobs) do
    if type(m) == "table" and type(m.x1) == "number" and type(m.y1) == "number"
      and type(m.x2) == "number" and type(m.y2) == "number"
      and type(m.zone) == "number" and n < LIVE_MOB_CAP then
      local count = (type(m.count) == "number") and math.floor(m.count) or 0
      table.insert(lines, table.concat({ "M", EscapeField(name),
        string.format("%.1f", m.x1), string.format("%.1f", m.y1),
        string.format("%.1f", m.x2), string.format("%.1f", m.y2),
        string.format("%d", math.floor(m.zone)), string.format("%d", count) }, "|"))
      n = n + 1
    end
  end
  return table.concat(lines, "\n") .. "\n"
end

-- ParseLiveLine
-- Parses one data line into ("G", name, giver-record) or
-- ("M", name, mob-record). Strict: wrong field count, a non-number
-- where a number belongs, an out-of-range value, or a bad escape
-- returns nil and the line is skipped, never an error.
local function ParseLiveLine(line)
  local fields = SplitEscaped(line)
  local kind = fields[1]
  if kind == "G" then
    -- G|name|x|y|zone|time|nQ|q-title|q-level|...|nA|a-title|a-level|...
    -- quest i: title at 6+2i, level at 7+2i; nA sits at 8+2*nQ
    if table.getn(fields) < 8 then return nil end
    local name = UnescapeField(fields[2])
    local x = ParseNum(fields[3])
    local y = ParseNum(fields[4])
    local zone = ParseInt(fields[5])
    local gtime = ParseInt(fields[6])
    local nq = ParseInt(fields[7])
    if not name or name == "" or not x or not y or not zone
      or not gtime or not nq then
      return nil
    end
    if x < 0 or x > 100 or y < 0 or y > 100 or zone < 1 or gtime < 0
      or nq < 0 or nq > 200 then
      return nil
    end
    local naPos = 8 + 2 * nq
    if table.getn(fields) < naPos then return nil end
    local na = ParseInt(fields[naPos])
    if not na or na < 0 or na > 200 then return nil end
    if table.getn(fields) ~= naPos + 2 * na then return nil end
    local quests = {}
    for i = 1, nq do
      local title = UnescapeField(fields[6 + 2 * i])
      local level = fields[7 + 2 * i]
      if title == nil then return nil end
      if level == "" then
        level = nil
      else
        level = ParseInt(level)
        if not level or level < 0 then return nil end
      end
      table.insert(quests, { title = title, level = level })
    end
    local active = {}
    for i = 1, na do
      local title = UnescapeField(fields[naPos + 2 * i - 1])
      local level = fields[naPos + 2 * i]
      if title == nil then return nil end
      if level == "" then
        level = nil
      else
        level = ParseInt(level)
        if not level or level < 0 then return nil end
      end
      table.insert(active, { title = title, level = level })
    end
    return "G", name, { x = x, y = y, zone = zone,
      quests = quests, active = active, time = gtime }
  elseif kind == "M" then
    -- M|name|x1|y1|x2|y2|zone|count
    if table.getn(fields) ~= 8 then return nil end
    local name = UnescapeField(fields[2])
    local x1 = ParseNum(fields[3])
    local y1 = ParseNum(fields[4])
    local x2 = ParseNum(fields[5])
    local y2 = ParseNum(fields[6])
    local zone = ParseInt(fields[7])
    local count = ParseInt(fields[8])
    if not name or name == "" or not x1 or not y1 or not x2 or not y2
      or not zone or not count then
      return nil
    end
    if x1 < 0 or x1 > 100 or y1 < 0 or y1 > 100
      or x2 < 0 or x2 > 100 or y2 < 0 or y2 > 100
      or zone < 1 or count < 0 then
      return nil
    end
    return "M", name, { x1 = x1, y1 = y1, x2 = x2, y2 = y2,
      zone = zone, count = count }
  end
  return nil
end

-- ImportLiveData
-- Reads the file (if SuperWoW and the file exist) and merges it into
-- the runtime table. Missing, empty, or corrupt file: ignored
-- silently. A record the SavedVariables lack is adopted; for a giver
-- held by both, the newer time wins (same-install alts share what
-- they learned); for a mob held by both, the runtime record wins
-- (no time is stored for mobs). The whole import is pcall-wrapped
-- by its caller, so a bad file can never error the addon.
local function ImportLiveData()
  if not ImportFile then return end
  local ok, text = pcall(ImportFile, LIVE_FILE)
  if not ok or type(text) ~= "string" or text == "" then return end
  local seenVersion = false
  local fileGivers, fileMobs = {}, {}
  local lines = 0
  for line in string.gfind(text, "[^\n]+") do
    if string.sub(line, -1) == "\r" then
      line = string.sub(line, 1, -2)
    end
    if line ~= "" then
      lines = lines + 1
      if lines > LIVE_MAX_LINES then break end
      if not seenVersion then
        if line ~= LIVE_VERSION then return end
        seenVersion = true
      elseif line == LIVE_VERSION then
        -- repeated version line: an appended second snapshot; skip it
      elseif string.len(line) <= LIVE_MAX_LINE then
        local kind, name, rec = ParseLiveLine(line)
        if kind == "G" then
          fileGivers[name] = rec
        elseif kind == "M" then
          fileMobs[name] = rec
        end
      end
    end
  end
  if not seenVersion then return end
  for name, frec in pairs(fileGivers) do
    local cur = pfQuest_LiveData.givers[name]
    if not cur then
      pfQuest_LiveData.givers[name] = frec
    elseif type(cur) == "table" then
      local ftime = (type(frec.time) == "number") and frec.time or 0
      local ctime = (type(cur.time) == "number") and cur.time or 0
      if ftime > ctime then
        pfQuest_LiveData.givers[name] = frec
      end
    end
  end
  for name, frec in pairs(fileMobs) do
    if not pfQuest_LiveData.mobs[name] then
      pfQuest_LiveData.mobs[name] = frec
    end
  end
  PruneLiveData()
end

-- ExportLiveData
-- Writes the whole live table to the file. Skipped when SuperWoW
-- has no ExportFile, and when the player is in combat (a write is
-- never urgent: the next 5-minute tick or logout retries it). The
-- DLL call is pcall-wrapped; success clears the dirty flag, so a
-- failed write is retried instead of silently forgotten. The DLL
-- reports no success value, so none is checked.
-- InCombatLockdown is a 2.0+ global and nil in 1.12; the guarded
-- call is harmless there, and UnitAffectingCombat is the 1.12 check.
local function ExportLiveData()
  if not ExportFile then return false end
  if InCombatLockdown and InCombatLockdown() then return false end
  if UnitAffectingCombat and UnitAffectingCombat("player") then
    return false
  end
  local ok, text = pcall(SerializeLiveData)
  if not ok then return false end
  ok = pcall(ExportFile, LIVE_FILE, text)
  if ok then fileDirty = false end
  return ok
end

-- Read the durable file once at startup, after the SavedVariables
-- load above. Any failure is silent: SavedVariables alone is a
-- complete starting point.
pcall(ImportLiveData)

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
  local newQuests = (quests and table.getn(quests) > 0) and quests or (rec and rec.quests)
  local newActive = (active and table.getn(active) > 0) and active or (rec and rec.active)
  if rec and rec.x == x and rec.y == y and rec.zone == zone
    and QuestsEqual(rec.quests, newQuests)
    and QuestsEqual(rec.active, newActive) then
    -- repeat sighting, nothing changed: refresh last-seen only, no
    -- file write is owed for it
    rec.time = time()
    return
  end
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
  fileDirty = true
  PruneLiveData()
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
  fileDirty = true
  PruneLiveData()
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
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", function()
  if event == "GOSSIP_SHOW" then
    OnGossipShow()
  elseif event == "QUEST_GREETING" then
    OnQuestGreeting()
  elseif event == "PLAYER_TARGET_CHANGED" then
    OnTargetChanged()
  elseif event == "PLAYER_LOGOUT" then
    if fileDirty then ExportLiveData() end
  end
end)

-- Periodic write: every 5 minutes while playing, only when something
-- changed since the last write, never in combat. A failed or skipped
-- write keeps the dirty flag, so the next tick retries it.
local sinceWrite = 0
frame:SetScript("OnUpdate", function()
  sinceWrite = sinceWrite + arg1
  if sinceWrite >= LIVE_WRITE_INTERVAL then
    sinceWrite = 0
    if fileDirty then ExportLiveData() end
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
