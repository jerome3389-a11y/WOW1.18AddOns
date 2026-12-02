--[[
	Name: SpecialEvents-Aura-2.0
	Revision: $Rev: 17854 $
	Author: Tekkub Stoutwrithe (tekkub@gmail.com)
	Website: http://www.wowace.com/
	Description: Special events for Aura's, (de)buffs gained, lost etc.
	Dependencies: AceLibrary, AceEvent-2.0, Gratuity-2.0
]]


local vmajor, vminor = "SpecialEvents-Aura-2.0", "$Revision: 17854 $"

if not AceLibrary then error(vmajor .. " requires AceLibrary.") end
if not AceLibrary:HasInstance("AceEvent-2.0") then error(vmajor .. " requires AceEvent-2.0.") end
if not AceLibrary:IsNewVersion(vmajor, vminor) then return end

local lib = {}
AceLibrary("AceEvent-2.0"):embed(lib)

local gratuity = AceLibrary("Gratuity-2.0")
local RL
local debuffTextureCache = {}
local buffTextureCache = {}

local table_setn
do
	local version = GetBuildInfo()
	if string.find(version, "^2%.") then
		-- 2.0.0
		table_setn = function() end
	else
		table_setn = table.setn
	end
end

----------------------------
--      Compost Heap      --
----------------------------

local heap = {}
setmetatable(heap, {__mode = "kv"})


local function acquire(a1,a2,a3,a4,a5)
	local t = next(heap)
	if t then
		heap[t] = nil
		assert(not next(t), "A table in the compost heap has been modified!")
	end
	t = t or {}
	
	if a1 ~= nil then table.insert(t, a1) end
	if a2 ~= nil then table.insert(t, a2) end
	if a3 ~= nil then table.insert(t, a3) end
	if a4 ~= nil then table.insert(t, a4) end
	if a5 ~= nil then table.insert(t, a5) end
	return t
end


local function reclaim(t, d)
	if type(t) ~= "table" then return end
	
	if d and d > 0 then
		for i in pairs(t) do
			if type(t[i]) == "table" then reclaim(t[i], d - 1) end
		end
	end
	
	for i in pairs(t) do t[i] = nil end
	t.reset = 1
	t.reset = nil
	table_setn(t, 0)
	
	heap[t] = true
end


----------------------------
--     Initialization     --
----------------------------

local function registerevents(self)
	self:RegisterEvent("PLAYER_LEAVING_WORLD")
	self:RegisterEvent("UNIT_AURA", "AuraScan")
	self:RegisterEvent("UNIT_AURASTATE", "AuraScan")
	self:RegisterEvent("PLAYER_AURAS_CHANGED")
	self:RegisterEvent("PLAYER_TARGET_CHANGED")
	self:RegisterEvent("PLAYER_REGEN_ENABLED")
	-- check if RosterLib exists. We need to do that here and not earlier.
	RL = AceLibrary:HasInstance("RosterLib-2.0") and AceLibrary("RosterLib-2.0") or nil
	if RL then
		RL:Enable()
		self:RegisterBucketEvent("RosterLib_UnitChanged",0.2)
	else
		self:RegisterEvent("PARTY_MEMBERS_CHANGED",1)
		self:RegisterEvent("RAID_ROSTER_UPDATE",1)
	end
end


-- Activate a new instance of this library
function activate(self, oldLib, oldDeactivate)
	if oldLib then
		self.vars = oldLib.vars
		if oldLib:IsEventRegistered("UNIT_AURA") then registerevents(self) end
		if oldLib:IsEventRegistered("RosterLib_UnitChanged") then
			if RL then RL:Disable() end
			oldLib:UnregisterAllEvents()
		end
else self.vars = {buffs = {}, debuffs = {}} end
	
	self:RegisterEvent("PLAYER_ENTERING_WORLD")
	
	if oldDeactivate then oldDeactivate(oldLib) end
end


function lib:PLAYER_ENTERING_WORLD()
	self:ScanAllAuras()
	registerevents(self)
end


function lib:PLAYER_LEAVING_WORLD()
	self:UnregisterAllEvents()
	self:RegisterEvent("PLAYER_ENTERING_WORLD")
	if RL then
		RL:Disable()
	end
end


--------------------------------
--      Tracking methods      --
--------------------------------

function lib:PLAYER_AURAS_CHANGED()
	self:AuraScan("player")
	if GetNumRaidMembers() > 0 then
		local u
		for i=1,GetNumRaidMembers() do
			if UnitIsUnit("raid"..i, "player") then u = "raid"..i break end
		end
		self:AuraScan(u)
	end
end


function lib:PLAYER_TARGET_CHANGED()
	self:AuraScan("target")
	self:TriggerEvent("SpecialEvents_AuraTargetChanged")
end


function lib:RosterLib_UnitChanged(units)
	for unit in pairs(units) do
		if unit and UnitExists(unit) then
			self:AuraScan(unit)
		end
	end
	if GetNumRaidMembers() > 0 then
		self:TriggerEvent("SpecialEvents_AuraRaidRosterUpdate")
	else
		self:TriggerEvent("SpecialEvents_AuraPartyMembersChanged")
	end
end


function lib:PARTY_MEMBERS_CHANGED()
	if UnitExists("pet") then self:AuraScan("pet") end
	
	for i=1,4 do
		if UnitExists("party"..i) then self:AuraScan("party"..i) end
		if UnitExists("partypet"..i) then self:AuraScan("partypet"..i) end
	end
	self:TriggerEvent("SpecialEvents_AuraPartyMembersChanged")
end


function lib:RAID_ROSTER_UPDATE()
	for i=1,40 do
		if UnitExists("raid"..i) then self:AuraScan("raid"..i) end
		if UnitExists("raidpet"..i) then self:AuraScan("raidpet"..i) end
	end
	self:TriggerEvent("SpecialEvents_AuraRaidRosterUpdate")
end

function lib:PLAYER_REGEN_ENABLED()
	reclaim(debuffTextureCache)
	debuffTextureCache = acquire()
	reclaim(buffTextureCache)
	buffTextureCache = acquire()
end

function lib:ScanAllAuras()
	if UnitExists("player") then self:AuraScan("player") end
	if UnitExists("pet") then self:AuraScan("pet") end
	
	for i=1,4 do
		if UnitExists("party"..i) then self:AuraScan("party"..i) end
		if UnitExists("partypet"..i) then self:AuraScan("partypet"..i) end
	end
	
	for i=1,40 do
		if UnitExists("raid"..i) then self:AuraScan("raid"..i) end
		if UnitExists("raidpet"..i) then self:AuraScan("raidpet"..i) end
	end
	
	if UnitExists("target") then self:AuraScan("target") end
	--~~ 	if UnitExists("mouseover") then self:AuraScan("mouseover") end
end


function lib:AuraScan(targ)
	local maxbuffs, maxdebuffs, t = 32, 16, targ or arg1
	local oldd, oldb = self.vars.debuffs[t], self.vars.buffs[t]
	local newd, newb = acquire(), acquire()
	
	if t == "player" then
		if SpellInfo then
			-- SuperWoW fast path: spell IDs straight from UnitBuff/UnitDebuff,
			-- SpellInfo turns them into names, zero tooltip work. Per-slot
			-- tooltip fallback when an aura has no spell ID or SpellInfo
			-- returns no name, so the recorded tables match the tooltip
			-- scan exactly. Stored indices stay 0-based, as GetPlayerBuff
			-- produced them (UnitBuff slot i == GetPlayerBuff slot i - 1).
			for i=1,maxbuffs do
				local texture, _, spellID = UnitBuff("player", i)
				if texture then
					local txt
					if spellID then txt = SpellInfo(spellID) end
					if not txt then
						gratuity:SetUnitBuff("player", i)
						txt = gratuity:GetLine(1)
					end
					if txt then newb[txt] = i - 1 end
				end
			end
			
			for i=1,maxdebuffs do
				local texture, apps, dbtype, spellID = UnitDebuff("player", i)
				if texture then
					local txt
					if spellID then txt = SpellInfo(spellID) end
					if not txt then
						gratuity:SetUnitDebuff("player", i)
						txt = gratuity:GetLine(1)
					end
					if txt then
						local txtindex = txt .. texture
						newd[txtindex] = acquire(i - 1, txt, apps, dbtype, texture)
					end
				end
			end
		else
			-- Fallback (no SuperWoW): original GetPlayerBuff tooltip scan.
			for i=0,(maxbuffs-1) do
				local bidx = GetPlayerBuff(i, "HELPFUL")
				if bidx and bidx ~= -1 then
					gratuity:SetPlayerBuff(bidx)
					local txt = gratuity:GetLine(1)
					if txt then newb[txt] = i end
				end
			end
			
			for i=0,(maxdebuffs-1) do
				local didx = GetPlayerBuff(i, "HARMFUL")
				if didx and didx ~= -1 then
					gratuity:SetPlayerBuff(didx)
					local txt, txtr = gratuity:GetLine(1)
					
					local apps = GetPlayerBuffApplications(didx)
					local texture = GetPlayerBuffTexture(didx)
					local dbtype = GetPlayerBuffDispelType(didx)
					
					if txt then
						local txtindex = txt
						if texture then txtindex = txtindex..texture end
						newd[txtindex] = acquire(i, txt, apps, dbtype, texture)
					end
				end
			end
		end
	else
		for i=1,maxbuffs do
			local txt
			local texture, _, spellID = UnitBuff(t, i)
			if texture then
				-- SuperWoW fast path (same as the player branch above):
				-- name straight from the spell ID, no tooltip work.
				if SpellInfo and spellID then
					txt = SpellInfo(spellID)
					if txt and not buffTextureCache[texture] then
						buffTextureCache[texture] = txt
					end
				end
				if not txt then
					if not buffTextureCache[texture] then
						gratuity:SetUnitBuff(t,i)
						txt = gratuity:GetLine(1)
						buffTextureCache[texture] = txt
					else
						txt = buffTextureCache[texture]
					end
				end
				if txt then newb[txt] = i end
			end
		end
		
		for i=1,maxdebuffs do
			local txt
			local texture, apps, dbtype, spellID = UnitDebuff(t, i)
			if texture then
				-- SuperWoW fast path (same as the player branch above):
				-- name straight from the spell ID, no tooltip work.
				if SpellInfo and spellID then
					txt = SpellInfo(spellID)
					if txt and not debuffTextureCache[texture] then
						debuffTextureCache[texture] = txt
					end
				end
				if not txt then
					if not debuffTextureCache[texture] then
						gratuity:SetUnitDebuff(t,i)
						txt = gratuity:GetLine(1)
						debuffTextureCache[texture] = txt
					else
						txt = debuffTextureCache[texture]
					end
				end
				if txt then
					local txtindex = txt .. texture
					reclaim(newd[txtindex])
					newd[txtindex] = acquire(i, txt, apps, dbtype, texture)
				end
			end
		end
	end
	
	self.vars.buffs[t] = newb
	self.vars.debuffs[t] = newd
	
	if oldb then
		for b,i in pairs(oldb) do
			if not newb[b] then
				self:TriggerEvent("SpecialEvents_UnitBuffLost", t, b)
				if t == "player" then self:TriggerEvent("SpecialEvents_PlayerBuffLost", b) end
			end
		end
	end
	
	if oldd then
		for d,i in pairs(oldd) do
			if type(i) ~= "table" then
				local t = ""
				for d,i in pairs(oldd) do t = t.." "..d.."="..i end
				error(string.format("Debuff error! Unit: %s, Table dump:%s", targ, t))
			elseif not newd[d] then
				self:TriggerEvent("SpecialEvents_UnitDebuffLost", t, i[2], i[3], i[4], i[5])
				if t == "player" then self:TriggerEvent("SpecialEvents_PlayerDebuffLost", i[2], i[3], i[4], i[5]) end
			end
		end
	end
	
	for b,i in pairs(newb) do
		if (not oldb or not oldb[b]) then
			self:TriggerEvent("SpecialEvents_UnitBuffGained", t, b)
			if t == "player" then self:TriggerEvent("SpecialEvents_PlayerBuffGained", b, i) end
		end
	end
	
	for d,i in pairs(newd) do
		assert(type(i) == "table", string.format("Debuff: %s - Value not a table: %s", d, type(i) == "table" and "table" or i or "nil"))
		
		local o2 = oldd and type(oldd[d]) == "table" and oldd[d][2]
		if not o2 or o2 ~= i[2] then
			self:TriggerEvent("SpecialEvents_UnitDebuffGained", t, i[2], i[3], i[4], i[5])
			if t == "player" then self:TriggerEvent("SpecialEvents_PlayerDebuffGained", i[2], i[3], i[4], i[5]) end
		end
	end
	
	reclaim(oldb)
	reclaim(oldd, 1)
end


-----------------------------
--      Query Methods      --
-----------------------------

function lib:UnitHasBuff(targ, buff)
	if self.vars.buffs[targ] then return self.vars.buffs[targ][buff] end
end


function lib:UnitHasDebuff(targ, debuff)
	if self.vars.debuffs[targ] then
		for i, v in pairs(self.vars.debuffs[targ]) do
			if v[2] == debuff then
				return v[1], v[3]
			end
		end
	end
end


function lib:UnitHasDebuffType(targ, debufftype)
	if self.vars.debuffs[targ] then
		for i,v in pairs(self.vars.debuffs[targ]) do
			if v[4] == debufftype then return v end
		end
	end
end


function lib:BuffIter(unitid)
	local f = function(unitid, i)
		if not self.vars.buffs[unitid] then return end
		local idx = next(self.vars.buffs[unitid], i)
		local v = self.vars.buffs[unitid][idx]
		if v then return idx, v end
	end
	return f, unitid, nil
end

function lib:DebuffIter(unitid)
	local idx = nil
	local f = function(unitid)
		if not self.vars.debuffs[unitid] then return end
		idx = next(self.vars.debuffs[unitid], idx)
		local v = self.vars.debuffs[unitid][idx]
		if v then return v[2], v[3], v[4], v[5] end
	end
	return f, unitid, nil
end

--------------------------------
--         自建的函数         --
--------------------------------
local _G = _G
local GetInventorySlotInfo = GetInventorySlotInfo

function MyBuff(aura)
	if (not aura) then
		return false
	end

	auratooltip:SetOwner(UIParent, "ANCHOR_NONE")
	
	aura = string.gsub(aura, "_", " ")
	
	if string.lower("player") == "mainhand" then
		auratooltip:ClearLines()
		auratooltip:SetInventoryItem("player",GetInventorySlotInfo("MainHandSlot"))
		for i = 1, auratooltip:NumLines() do
			if string.find((_G["auratooltipTextLeft"..i]:GetText() or ""), aura) then
				return true
			end
		end
	end

	if string.lower("player") == "offhand" then
		auratooltip:ClearLines()
		auratooltip:SetInventoryItem("player", GetInventorySlotInfo("SecondaryHandSlot"))
		for i=1, auratooltip:NumLines() do
			if string.find((_G["auratooltipTextLeft"..i]:GetText() or ""), aura) then
				return true
			end
		end
	end

	local i = 1
	while UnitBuff("player", i) do 
		auratooltip:ClearLines()
		auratooltip:SetUnitBuff("player", i)
		if auratooltipTextLeft1:GetText() and string.find(auratooltipTextLeft1:GetText(), aura) then
			return true
		end
		i = i + 1
	end
	
	return false
end

function MyDebuff(aura)
	if (not aura) then
		return false
	end
	
	auratooltip:SetOwner(UIParent, "ANCHOR_NONE")
	
	aura = string.gsub(aura, "_", " ")
	
	local i = 1
	while UnitDebuff("player", i) do 
		auratooltip:ClearLines()
		auratooltip:SetUnitDebuff("player", i)
		if string.find(auratooltipTextLeft1:GetText(), aura) then
			return true
		end
		i = i + 1
	end
	
	return false
end

function TarBuff(aura)
	if (not aura) then
		return false
	end
	
	auratooltip:SetOwner(UIParent, "ANCHOR_NONE")

	aura = string.gsub(aura, "_", " ")
	
	local i = 1
	while UnitBuff("target", i) do 
		auratooltip:ClearLines()
		auratooltip:SetUnitBuff("target", i)
		if string.find(auratooltipTextLeft1:GetText(), aura) then
			return true
		end
		i = i + 1
	end
	
	return false
end

function TarDebuff(aura)
	if (not aura) then
		return false
	end
	
	auratooltip:SetOwner(UIParent, "ANCHOR_NONE")

	aura = string.gsub(aura, "_", " ")
	
	local i = 1
	while UnitDebuff("target", i) do 
		auratooltip:ClearLines()
		auratooltip:SetUnitDebuff("target", i)
		if string.find(auratooltipTextLeft1:GetText(), aura) then
			return true
		end
		i = i + 1
	end	
	if TarBuff(aura) then
        return true
    else
	    return false
    end
end

-- Fast IsBuffActive (merged from the standalone IsBuffActive addon, 2026-11-28;
-- standalone interface restored 2026-11-30):
-- SuperWoW path reads spell IDs directly, zero tooltip work. A slot whose
-- spellID is missing, or whose name SpellInfo cannot resolve (totem / custom
-- auras), falls back to a per-slot tooltip read, exactly like the original
-- tooltip-only version and Zorlen_GiveBuffIndex. Uses its own IsBuffActiveTooltip
-- (as the standalone did), not the shared auratooltip.
-- unit defaults to "player"; buffname may be a name (substring match) or a
-- spellID number; returns (stacks, index) on a hit: stacks is the
-- applications count (>= 1; 1 for a single application). true only when the
-- count is unavailable (weapon-enchant scan). nil when absent, false when
-- a weapon-enchant scan finds nothing. A number is truthy, so `if
-- IsBuffActive(...) then` keeps working. A numeric buffname is resolved
-- once to a name (SpellInfo, else nampower GetSpellNameAndRankForId) for
-- the slots the ID lookup cannot cover: a slot with no spellID, or no
-- SuperWoW at all; the exact-ID match still runs first.
-- 确保兼容无 XML 定义时的隐藏 Tooltip（仅在武器附魔或无 SuperWoW 降级时使用）
local scanTip = IsBuffActiveTooltip or CreateFrame("GameTooltip", "IsBuffActiveTooltip", nil, "GameTooltipTemplate")

-- 原版逐槽提示框比对：SuperWoW 给不出 spellID，或 SpellInfo 认不出这个光环
-- （图腾/自定义光环）时用，与单体原版的提示框扫描一致。
local function IsBuffActiveTooltipMatch(unit, index, buffname, isDebuff)
	scanTip:SetOwner(UIParent, "ANCHOR_NONE")
	scanTip:ClearLines()
	if isDebuff then
		scanTip:SetUnitDebuff(unit, index)
	else
		scanTip:SetUnitBuff(unit, index)
	end
	local text = IsBuffActiveTooltipTextLeft1 and IsBuffActiveTooltipTextLeft1:GetText()
	if text and string.find(text, buffname, 1, true) then
		return true
	end
	return false
end

function IsBuffActive(buffname, unit)
	if not buffname then return nil end
	unit = unit or "player"
	local lowerUnit = string.lower(unit)

	-- Numeric buffname (spellID): resolve it once to a name for the
	-- slots the ID lookup cannot cover -- a slot with no spellID, or no
	-- SuperWoW at all (where string.find with a number can never match
	-- a name). The exact-ID match below still runs first; the name is
	-- only a fallback. Resolution failure keeps existing behaviour.
	local matchName = buffname
	if type(buffname) == "number" then
		matchName = nil
		if SpellInfo then
			matchName = SpellInfo(buffname)
		end
		if not matchName and GetSpellNameAndRankForId then
			matchName = GetSpellNameAndRankForId(buffname)
		end
	end

	-- 1. Weapon enchant (mainhand/offhand): scan the weapon tooltip.
	if lowerUnit == "mainhand" or lowerUnit == "offhand" then
		local slotName = (lowerUnit == "mainhand") and "MainHandSlot" or "SecondaryHandSlot"
		local slotId = GetInventorySlotInfo(slotName)
		if not slotId then return false end
		scanTip:SetOwner(UIParent, "ANCHOR_NONE")
		scanTip:ClearLines()
		scanTip:SetInventoryItem("player", slotId)
		for i = 1, scanTip:NumLines() do
			local line = getglobal("IsBuffActiveTooltipTextLeft" .. i)
			local text = line and line:GetText()
			if text and string.find(text, matchName or buffname, 1, true) then
				return true
			end
		end
		return false
	end

	-- 2. SuperWoW: spell-ID lookup, no tooltip.
	if SpellInfo then
		local isNum = (type(buffname) == "number")
		local i = 1
		while true do
			local tex, apps, spellID = UnitBuff(unit, i)
			if not tex then break end
			if spellID then
				if isNum and spellID == buffname then
					return apps or true, i
				elseif not isNum then
					local name = SpellInfo(spellID)
					if name then
						if string.find(name, buffname, 1, true) then
							return apps or true, i
						end
					elseif IsBuffActiveTooltipMatch(unit, i, buffname, false) then
						-- SpellInfo 认不出这个光环：按原版逐槽读提示框
						return apps or true, i
					end
				end
			elseif matchName then
				-- UnitBuff 没给 spellID：按原版逐槽读提示框（数字名已在上方
				-- 解析为名；解析失败则 matchName 为 nil，保持原有跳过）
				if IsBuffActiveTooltipMatch(unit, i, matchName, false) then
					return apps or true, i
				end
			end
			i = i + 1
		end
		i = 1
		while true do
			local tex, apps, _, spellID = UnitDebuff(unit, i)
			if not tex then break end
			if spellID then
				if isNum and spellID == buffname then
					return apps or true, i
				elseif not isNum then
					local name = SpellInfo(spellID)
					if name then
						if string.find(name, buffname, 1, true) then
							return apps or true, i
						end
					elseif IsBuffActiveTooltipMatch(unit, i, buffname, true) then
						-- SpellInfo 认不出这个光环：按原版逐槽读提示框
						return apps or true, i
					end
				end
			elseif matchName then
				-- UnitDebuff 没给 spellID：按原版逐槽读提示框（数字名已在上方
				-- 解析为名；解析失败则 matchName 为 nil，保持原有跳过）
				if IsBuffActiveTooltipMatch(unit, i, matchName, true) then
					return apps or true, i
				end
			end
			i = i + 1
		end
		return nil
	end

	-- 3. Fallback (no SuperWoW): tooltip scan per buff.
	scanTip:SetOwner(UIParent, "ANCHOR_NONE")
	local i = 1
	while true do
		local tex, apps = UnitBuff(unit, i)
		if not tex then break end
		scanTip:ClearLines()
		scanTip:SetUnitBuff(unit, i)
		local text = IsBuffActiveTooltipTextLeft1 and IsBuffActiveTooltipTextLeft1:GetText()
		if text and string.find(text, matchName or buffname, 1, true) then
			return apps or true, i
		end
		i = i + 1
	end
	i = 1
	while true do
		local tex, apps = UnitDebuff(unit, i)
		if not tex then break end
		scanTip:ClearLines()
		scanTip:SetUnitDebuff(unit, i)
		local text = IsBuffActiveTooltipTextLeft1 and IsBuffActiveTooltipTextLeft1:GetText()
		if text and string.find(text, matchName or buffname, 1, true) then
			return apps or true, i
		end
		i = i + 1
	end
	return nil
end

function GetPlayerAuraIndex(aura)
    aura = strlower(aura)
    auratooltip:SetOwner(UIParent, "ANCHOR_NONE")
	for i = 0, 64 do
		auratooltip:ClearLines()
		auratooltip:SetPlayerBuff(i)
		local name = auratooltipTextLeft1:GetText()
		if name then
			if strfind(strlower(name), aura) then
				return i
			end
		end
    end
    return nil
end
--------------------------------
--      Load this bitch!      --
--------------------------------
AceLibrary:Register(lib, vmajor, vminor, activate)