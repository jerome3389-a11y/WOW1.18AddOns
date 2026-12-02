local L = AceLibrary("AceLocale-2.2"):new("NotGrid")
NotGrid = AceLibrary("AceAddon-2.0"):new("AceEvent-2.0")
NotGridOptions = {} -- After the addon is fully initialized WoW will fill this up with its saved variables if any

function NotGrid:OnInitialize()
	self.HealComm = AceLibrary("HealComm-1.0")
	self.Banzai = AceLibrary("Banzai-1.0") -- cycles through roster and checks targetof..unitds and targetoftargetof..unitids and reports aggro/loss depending
	self.Gratuity = AceLibrary("Gratuity-2.0") -- for aura handling
	self.RosterLib = AceLibrary("RosterLib-2.0")
	self.Compost = AceLibrary("Compost-2.0")
	self.UnitFrames = {}
	self.PartyIndexFrames = {}
	--
	self.IdenticalUnits = {} -- will hold pairs of party/player/raidids that are the same effective unit. For use with rosterlib & healcomm stuff
	--proximity stuff
	self.ProximityVars = {} -- will hold vars related to proximity handling. Mostly world map stuff
	self:GetFortyYardSpell() -- queries the player's action bars for a 40 yard spell to use in proximity checking
	self:GetMapSizes() -- populate ProximityVars with mapsizes of server
	--
	self:CreateFrames()
    self:CreateButton()
end

function NotGrid:OnEnable()
	self.o = NotGridOptions -- Need to wait for addon to be fully initialized and saved variables loaded before I set this
	self:SetDefaultOptions() -- if NotGridOptions is empty(no saved variables) this will fill it up with defaults
	self:DoDropDown()
	self:ConfigUnitFrames()
	self:ConfigPartyIndexFrames()
	--proximity stuff
	self:RegisterEvent("ACTIONBAR_SLOT_CHANGED", "GetFortyYardSpell")
	for key in L.CombatEvents do
		self:RegisterEvent(key, "CombatEventHandle")
	end
	--
	if Clique and self.o.cliquehook then
		Clique.CastSpell = NotGrid.CastHandle -- lazyspell uses _ as a prefix to load last so it will hook into my hook.
	end
	--
    self:UpdateLeaderIcon()
    
	self:RegisterEvent("PLAYER_ENTERING_WORLD")
	self:RegisterEvent("CHAT_MSG_ADDON")
	self:RegisterEvent("ZONE_CHANGED_NEW_AREA","UpdateProximityMapVars")
	self:RegisterEvent("PARTY_MEMBERS_CHANGED","BlizzFrameHandler")
	self:RegisterEvent("RAID_ROSTER_UPDATE","BlizzFrameHandler")
	self:RegisterEvent("UNIT_PET","BlizzFrameHandler")
	--RosterLib
	self:RegisterEvent("RosterLib_RosterChanged")
	self:RegisterEvent("RosterLib_UnitChanged")
	--Banzai/Aggro
	self:RegisterEvent("Banzai_UnitGainedAggro","UNIT_BORDER") -- sends unitid to UNIT_BORDER
	self:RegisterEvent("Banzai_UnitLostAggro","UNIT_BORDER")
	--Healcomm
	self:RegisterEvent("HealComm_Healupdate","HealCommHandler")
	self:RegisterEvent("HealComm_Ressupdate","HealCommHandler")
	--Proximity
	self:RegisterEvent("NG_UNIT_PROXIMITY","UNIT_PROXIMITY")
	self:ScheduleRepeatingEvent("NG_UNIT_PROXIMITY", self.o.proximityrate)

	self:RegisterEvent("CHAT_MSG_SYSTEM")

	-- 注册团队标记更新事件
    self:RegisterEvent("RAID_TARGET_UPDATE", "UpdateRaidMarkers")

    self:RegisterEvent("PARTY_LEADER_CHANGED","UpdateLeaderIcon")

	--ESC可以关闭设置界面
	-- OnEnable can run more than once per session; insert only once so
	-- the menu name does not accumulate duplicate entries.
	local found = false
	for _, v in UISpecialFrames do
		if v == "NotGridOptionsMenu" then found = true break end
	end
	if not found then table.insert(UISpecialFrames, "NotGridOptionsMenu") end
end

---------------
-- UNIT_MAIN -- Handles the healthbar, healthtext, healcommbar, healcommtext, ressurection, nametext, classcolor..
---------------

-- truncate by character, not by byte: string.sub cuts bytes, and a Chinese
-- name is 2 bytes per character (GBK), so cutting at namelength bytes can
-- split a character in half and show garbage. Walk the bytes and count
-- characters; a lead byte (128 or higher) starts a 2-byte character.
local function TruncateName(name, len)
	if not name or not len then return name end
	local bytes = string.len(name)
	local chars = 0
	local i = 1
	while i <= bytes do
		chars = chars + 1
		if chars > len then return string.sub(name, 1, i - 1) end
		if string.byte(name, i) >= 128 then i = i + 2 else i = i + 1 end
	end
	return name
end

function NotGrid:UNIT_MAIN(unitid)
	local o = self.o
	local f = self.UnitFrames[unitid]
	if o.configmode then
		unitid = "player"
	end

	if f and UnitExists(unitid) then
		local name = UnitName(unitid)
		local shortname = TruncateName(name, o.namelength)
		local _,class = UnitClass(unitid)
		local powertype = UnitPowerType(unitid)
		local pcolor = ManaBarColor[powertype]
		local color = {}

		if o.configmode then
			local c = {"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
			local id = string.sub(f.unit, -1)
			id = tonumber(id)
			if id == 0 then id = 1 end
			if id == 1 then
				pcolor = ManaBarColor[1]
			elseif id == 4 then
				pcolor = ManaBarColor[3]
			else
				pcolor = ManaBarColor[0]
			end
			class = c[id]
		end

		if f.pet and o.usepetcolor then
			color.r,color.g,color.b = unpack(o.petcolor)
		elseif class and class == "SHAMAN" and o.usetbcshamancolor then
			color = {r=0.14,g=0.35,b=1}
		elseif class then
			color = RAID_CLASS_COLORS[class]
		else
			color = {r=1,g=0,b=1}
		end

		--update some stuff
		f.name = name
		--handle coloring text
		if o.colorunithealthbarbyclass then
			f.healthbar:SetStatusBarColor(color.r, color.g, color.b, o.unithealthbarcolor[4])
		end
		if o.colorunitnamehealthbyclass then
			f.namehealthtext:SetTextColor(color.r, color.g, color.b, o.unitnamehealthtextcolor[4])
		end
		if o.colorunithealthbarbgbyclass then
			f.healthbar.bgtex:SetVertexColor(color.r, color.g, color.b)
		end

		f.powerbar:SetStatusBarColor(pcolor.r, pcolor.g, pcolor.b)
		if o.colorpowerbarbgbytype then
			f.powerbar.bgtex:SetVertexColor(pcolor.r, pcolor.g, pcolor.b)
		end

		if UnitIsConnected(unitid) then
			local healamount, currhealth, maxhealth, deficit, healtext, currpower, maxpower
			if o.configmode then
				currhealth = UnitHealth(unitid)/2
				maxhealth = UnitHealthMax(unitid)
				deficit = maxhealth - currhealth
				currpower = UnitManaMax(unitid)/2
				maxpower = UnitManaMax(unitid)
				healamount = maxhealth/4
			else
				currhealth = UnitHealth(unitid)
				maxhealth = UnitHealthMax(unitid)
				deficit = maxhealth - currhealth
				currpower = UnitMana(unitid)
				maxpower = UnitManaMax(unitid)
				healamount = self.HealComm:getHeal(name)
			end

			if healamount > 999 then
				healtext = string.format("+%.1fk", healamount/1000.0)
			else
				healtext = string.format("+%d", healamount)
			end

			f.healthbar:SetMinMaxValues(0, maxhealth)
			f.healthbar:SetValue(currhealth)

			f.powerbar:SetMinMaxValues(0, maxpower)
			f.powerbar:SetValue(currpower)

			if UnitIsDead(unitid) then
				self:UnitHealthZero(f, L["Dead"], shortname)
			elseif UnitIsGhost(unitid) or (deficit >= maxhealth) then -- we can't detect unitisghost if he's not in range so we do the additional conditional. It won't false report for "dead" because that's checked first. Still a lot of false reports. In BGs.
				self:UnitHealthZero(f, L["Ghost"], shortname)
			elseif currhealth/maxhealth*100 <= self.o.healththreshhold then
				local deficittext
				if deficit > 999 then
					deficittext = string.format("-%.1fk", deficit/1000.0)
				else
					deficittext = string.format("-%d", deficit)
				end
				f.namehealthtext:SetText(deficittext)
			else
				f.namehealthtext:SetText(shortname)
			end

			if healamount > 0 then
				if o.showhealcommbar then
					self:SetIncHealFrame(f, healamount, currhealth, maxhealth)
				end
				if o.showhealcommtext then
					f.healcommtext:SetText(healtext)
					f.healcommtext:Show()
				end
			else
				f.incheal:SetBackdropColor(0,0,0,0) -- instead of hiding the frame, which is parent to healthtext&inchealtext, I set its opacity to 0
				f.healcommtext:Hide()
			end

			if self.HealComm:UnitisResurrecting(name) then
				f.incres:Show()
			else
				f.incres:Hide()
			end
		else
			self:UnitHealthZero(f, "离线", shortname)
		end
	end
end

function NotGrid:UnitHealthZero(f, state, shortname)
	f.namehealthtext:SetText(shortname.."\n" .. state)
	f.incheal:SetBackdropColor(0,0,0,0) -- instead of hiding the frame, which is parent to healthtext&inchealtext, I set its opacity to 0
	f.healthbar:SetMinMaxValues(0, 1)
	f.healthbar:SetValue(0)
	f.powerbar:SetMinMaxValues(0, 1)
	f.powerbar:SetValue(0)
	f.healcommtext:Hide()
end

function NotGrid:SetIncHealFrame(f, healamount, currhealth, maxhealth) -- well this was easier than I was expecting it to be
	local o = self.o
	if o.unithealthorientation == 1 then -- I could rewrite these so its less copy paste but leaving it for now
		local modifier = maxhealth/o.unitheight -- get the modifer to convert health amounts to pixels based on set height
		local healheight = healamount/modifier
		local currheight = currhealth/modifier
		local maxheight = o.unitheight-currheight
		if maxheight == 0 then return end -- if the max height would equal to be 0 then SetHeight() function won't work so I jsut stop this function now
		if healheight >= maxheight then healheight = maxheight end
		f.incheal:SetHeight(healheight)
		f.incheal:ClearAllPoints()
		f.incheal:SetPoint("BOTTOM",0,currheight)
	else
		local modifier = maxhealth/o.unitwidth
		local healwidth = healamount/modifier
		local currwidth = currhealth/modifier
		local maxwidth = o.unitwidth-currwidth
		if maxwidth == 0 then return end
		if healwidth >= maxwidth then healwidth = maxwidth end
		f.incheal:SetWidth(healwidth)
		f.incheal:ClearAllPoints()
		f.incheal:SetPoint("LEFT",currwidth,0)
	end
	local color = o.unithealcommbarcolor
	f.incheal:SetBackdropColor(color[1],color[2],color[3],color[4]) -- instead of hide/show I set opacity. Note that I can't use SetAlpha cause it will hide the child elements
end

---------------
-- UNIT_AURA --
---------------

function NotGrid:UNIT_AURA(unitid)
	local o = self.o
	local f = self.UnitFrames[unitid]

	local auratable = self.Compost:Acquire() -- I only care about buffname for buffs -- reset every time

	if f and UnitExists(unitid) then
		--get buff info -- loop through every buff and adds info to table
		local bi = 1
		while (UnitBuff(unitid,bi) ~= nil) do
			local buffname = self:GetAuraName(unitid, bi, false)
			if buffname then
				auratable[buffname] = true
			end
			bi = bi + 1;
		end

		--get debuff info -- same as above
		local di = 1
		while (UnitDebuff(unitid,di) ~= nil) do
			local debuffname = self:GetAuraName(unitid, di, true)
			local _, _, spelltype =  UnitDebuff(unitid,di) -- texture, applications, type
			if debuffname then
				auratable[debuffname] = true
			end
			if spelltype then
				local DebuffType = {
					["Magic"] = L["Magic"],
					["Poison"] = L["Poison"],
					["Curse"] = L["Curse"],
					["Disease"] = L["Disease"],
				}
				auratable[DebuffType[spelltype]] = true
			end
			di = di + 1;
		end

		for i=1,8 do
			local f = f.healthbar["trackingicon"..i]
			if self:CheckAura(i,auratable) then
				if self.o["trackingicon"..i.."invert"] then
					f:Hide()
				else
					f:Show()
				end
			else
				if self.o["trackingicon"..i.."invert"] then
					f:Show()
				else
					f:Hide()
				end
			end
		end
	end
	self.Compost:Reclaim(auratable)
end

-- A23: spellID -> aura name memo. Spell data is static within a session,
-- so a resolved name never expires and needs no invalidation. Only
-- successful SpellInfo results are stored; a nil result falls through to
-- the Gratuity tooltip path below every time (never cached as "unknown").
local NotGrid_AuraNameCache = {}

-- Get one aura's name. Fast path (SuperWoW): the spell ID comes straight
-- from UnitBuff/UnitDebuff and SpellInfo turns it into a name, no tooltip
-- work. Fallback (no SuperWoW, or an aura without a spell ID): the
-- Gratuity tooltip, as before. Return order matches IsBuffActive in
-- !Libs: UnitBuff gives the spell ID as its 3rd return, UnitDebuff as
-- its 4th.
function NotGrid:GetAuraName(unitid, index, isDebuff)
	if SpellInfo then
		local spellID = nil
		if isDebuff then
			local _, _, _, sid = UnitDebuff(unitid, index)
			spellID = sid
		else
			local _, _, sid = UnitBuff(unitid, index)
			spellID = sid
		end
		if spellID then
			-- A23: memoize the DLL lookup; only successful names are stored.
			local name = NotGrid_AuraNameCache[spellID]
			if (name == nil) then
				name = SpellInfo(spellID)
				if (name) then NotGrid_AuraNameCache[spellID] = name end
			end
			if name then
				return name
			end
		end
	end
	if isDebuff then
		self.Gratuity:SetUnitDebuff(unitid, index)
	else
		self.Gratuity:SetUnitBuff(unitid, index)
	end
	return self.Gratuity:GetLine(1)
end
function NotGrid:CheckAura(i, auratable)
	for _,text in self.o["trackingicon"..i] do
		if auratable[text] then
			return true
		end
	end
end

-----------------
-- UNIT_BORDER --
-----------------

function NotGrid:UNIT_BORDER(unitid)
	local o = self.o
	local f = self.UnitFrames[unitid]
	if f and UnitExists(unitid) then
		local name = UnitName(unitid)
		local targetname = UnitName("Target") -- could get erronous with pets
		local currmana = UnitMana(unitid)
		local maxmana = UnitManaMax(unitid)
		if o.tracktarget and targetname and targetname == name then
			f.border:SetBackdropBorderColor(unpack(o.targetcolor))
			f.border.middleart:SetVertexColor(unpack(o.targetcolor))
		elseif o.trackaggro and self.Banzai:GetUnitAggroByUnitId(unitid) then
			f.border:SetBackdropBorderColor(unpack(o.aggrowarningcolor))
			f.border.middleart:SetVertexColor(unpack(o.aggrowarningcolor))
		elseif o.trackmana and UnitPowerType(unitid) == 0 and currmana/maxmana*100 < o.manathreshhold and not UnitIsDeadOrGhost(unitid) then
			f.border:SetBackdropBorderColor(unpack(o.manawarningcolor))
			f.border.middleart:SetVertexColor(unpack(o.manawarningcolor))
		else
			f.border:SetBackdropBorderColor(unpack(o.unitbordercolor))
			f.border.middleart:SetVertexColor(unpack(o.unitbordercolor))
		end
	end
end

-------------------
-- On Unit Click --
-------------------

function NotGrid:ClickHandle(button)
	if button == "RightButton" and SpellIsTargeting() then
		SpellStopTargeting()
		return
	end
	if button == "LeftButton" then
		if SpellIsTargeting() then
			SpellTargetUnit(this.unit)
		elseif CursorHasItem() then
			DropItemOnUnit(this.unit)
		else
			TargetUnit(this.unit)
		end
	else --Thanks Luna :^)
		local name = UnitName(this.unit)
		local id = string.sub(this.unit,5)
		local unit = this.unit
		local menuFrame = FriendsDropDown
		menuFrame.displayMode = "MENU"
		if name == UnitName("player") then
			menuFrame.initialize = function() UnitPopup_ShowMenu(_G[UIDROPDOWNMENU_OPEN_MENU], "SELF", "player") end
		else
			menuFrame.initialize = function() UnitPopup_ShowMenu(_G[UIDROPDOWNMENU_OPEN_MENU], "PARTY", unit, name, id) end
		end
		ToggleDropDownMenu(1, nil, FriendsDropDown, "cursor")
	end
end

---------------------
-- Mousover Mimick --
---------------------

SLASH_NOTGRIDCAST1 = "/ngcast"
function SlashCmdList.NOTGRIDCAST(spell, editbox)
	-- GetMouseFocus() returns nil when the mouse is not over any frame;
	-- reading .unit off nil errors out. A frame without .unit still
	-- yields a nil unitid, which CastHandle already tolerates.
	local focus = GetMouseFocus()
	local unitid = focus and focus.unit
	if LazySpell and unitid then -- lazyspell will hook into my clique hook so we only need to apply it to ngcast
		if LazySpell.ValidateSpell then -- use convenient function from newer version
			spell = LazySpell:ValidateSpell(spell, unitid)
		else -- go through the original version
			local lsSpell,lsRank = LazySpell:ExtractSpell(spell)
			if NotGrid.HealComm.Spells[lsSpell] and lsRank == 1 then
				local lsRank = LazySpell:CalculateRank(lsSpell, unitid)
				spell = lsSpell.."(等级 "..lsRank..")"
			end
		end
	end
	NotGrid:CastHandle(spell,unitid)
end

---------------------
-- Spell Cast Hook --
---------------------

function NotGrid:CastHandle(spell, unitid)
	if unitid == "target" then -- prioritize healcomm functionality above proximity checks
		CastSpellByName(spell)
		if SpellIsTargeting() then
			SpellStopTargeting()
		end
		return
	end
	if SpellInfo and unitid and UnitExists(unitid) then
		-- SuperWoW ç´æ½: CastSpellByName(spell, unit) ç´æ¥å¯¹åä½æ½æ³, ä¸æ¢ç®æ ã
		-- SpellCanTarget() ä¿çå¨ç´æ½ä¹å (æ å¾æ½æ³æ¯æ¶å®åé¨æ å¨ä½)ã
		NotGrid:SpellCanTarget()
		CastSpellByName(spell, unitid)
		if SpellIsTargeting() then
			SpellStopTargeting()
		end
		return
	end
	local LastTarget = UnitName("target") --used as boolean before using targetlasttarget
	ClearTarget()
	CastSpellByName(spell)
	NotGrid:SpellCanTarget() --check proximity on all roster members while the spell is queued up, have to specify NotGrid because it will be called by Clique if hooked
	if unitid and UnitExists(unitid) and SpellIsTargeting() and SpellCanTargetUnit(unitid) then -- then come back to our own func and see if they can cast on the unit they wanted to cast on
		SpellTargetUnit(unitid) -- if they can, cast on them
	elseif SpellCanTargetUnit("mouseover") then -- for casting outside unitframes .. does this affect clique in anyway?
		SpellTargetUnit("mouseover")
	end
	if SpellIsTargeting() then -- we queued up the spell but previous checks couldnt cast it on anyone
		SpellStopTargeting() -- stop targetting
	end
	if LastTarget then -- remember, use it as a boolean.
		TargetLastTarget() -- and finally, if they actually had an old target, then target it
	end
end


----------------------------------
-- Miscellaneous Event Handling --
----------------------------------

-- Healcomm

function NotGrid:HealCommHandler(name) -- be nice if it sent us the unitid instead
	local unitid = self.RosterLib:GetUnitIDFromName(name)
	self:UNIT_MAIN(unitid)
	if self.IdenticalUnits[unitid] then
		self:UNIT_MAIN(self.IdenticalUnits[unitid])
	end
end

-- Roster

--blizz roster events fire for all sorts of frivilous(in our case) reasons creating unnecessary updates
--rosterlib cycles through units and sends ones that have changed, with what has changed, and we filter it from there as to whether we want to do anything with our frames
function NotGrid:RosterLib_RosterChanged(updatedUnits)
	for _,val in updatedUnits do
		if not (val.unitid and string.find(val.unitid, "raidpet")) and not (val.oldunitid and string.find(val.oldunitid, "raidpet")) then -- if not raidpet, because we have no unitframes for them
			self:GetIdenticalUnits()
			self:ClearIndexFramePoint()
			
			self:PositionFrames()
			break -- break out of the loop after finding at least one unit we have a frame for
		end
	end
end

function NotGrid:GetIdenticalUnits() -- party/raid pets?
	if GetNumRaidMembers() > 0 then
		self.Compost:Reclaim(self.IdenticalUnits)
		self.IdenticalUnits = self.Compost:Acquire()
		local playername = UnitName("player")
		for i=1,40 do
			if UnitExists("raid"..i) then
				local raidid = "raid"..i
				local raidname = UnitName(raidid)
				if playername == raidname then
					self.IdenticalUnits[raidid] = "player"
					self.IdenticalUnits["player"] = raidid
				end
				for i=1,4 do
					if UnitExists("party"..i) then
						local partyid = "party"..i
						local partyname = UnitName(partyid)
						if partyname == raidname then
							self.IdenticalUnits[raidid] = partyid -- store them both as their own keys referencing eachother
							self.IdenticalUnits[partyid] = raidid
						end
					end
				end
			end
		end
	elseif next(self.IdenticalUnits) then -- if theres data in the table, but we're not in raid, then wipe the table
		self.Compost:Reclaim(self.IdenticalUnits)
		self.IdenticalUnits = self.Compost:Acquire()
	end
end

function NotGrid:RosterLib_UnitChanged(unitid, name, class, subgroup, rank, oldname, oldunitid, oldclass, uldsubgroup, oldrank)
	if unitid and self.UnitFrames[unitid] then
		self:UNIT_MAIN(unitid)
		self:UNIT_BORDER(unitid)
		self:UNIT_AURA(unitid)
		if self.IdenticalUnits[unitid] then
			self:UNIT_MAIN(self.IdenticalUnits[unitid])
			self:UNIT_BORDER(self.IdenticalUnits[unitid])
			self:UNIT_AURA(self.IdenticalUnits[unitid])
		end
	end
end


-- Blizz Events

function NotGrid:PLAYER_ENTERING_WORLD() -- when they login,reloadui,or zone in/out of instances
	if self.o.versionchecking then
		if GetNumRaidMembers() > 0 then
			SendAddonMessage("NotGrid", self.o.version, "RAID")
		elseif GetNumPartyMembers() > 0 then
			SendAddonMessage("NotGrid", self.o.version, "PARTY")
		end
	end
	self:UpdateProximityMapVars() -- zoning into an instance won't trigger a zonechange event if the outdoors name is the same name as the indoors. This ensures the vars update.
	self:BlizzFrameHandler()
end

function NotGrid:CHAT_MSG_ADDON()
	if arg1 == "NotGrid" and self.o.versionchecking then
		-- arg2 may be empty or missing (another sender using the same
		-- prefix); tonumber then returns nil and comparing nil errors.
		local v = tonumber(arg2)
		if v and v > self.o.version and not self.versionalreadyshown then
			DEFAULT_CHAT_FRAME:AddMessage("|cff0ccca6NotGrid:|r A newer version may be available.")
			self.versionalreadyshown = true
		end
	end
end

--have to handle the blizzframes seperately because rosterlib only fires if a member changed, wheras PARTY_MEMBERS_CHANGED fires for loot and other reasons as well
function NotGrid:BlizzFrameHandler() -- called by PLAYER_ENTERING_WORLD,PARTY_MEMBER_CHANGED,RAID_ROSTER_UPDATE,UNIT_PET,and NotGridOptionChange()
    if GetNumRaidMembers()>0 then
		getglobal("HideButton"):Show()
	else
		getglobal("HideButton"):Hide()
	end
	for i=1,GetNumPartyMembers() do -- this isn't perfect because, for example, if partycount were at 0 it just wouldn't run and wouldn't hide any remaining frames. But blizz's code handles hiding it natively on member leave so I won't worry about it.
		if (GetNumRaidMembers() > 0) then
            if self.o.showblizzframesInRaid then
                _G["PartyMemberFrame"..i]:Show();
            else
                _G["PartyMemberFrame"..i]:Hide();
            end
        else
            if self.o.showblizzframesInParty then
                _G["PartyMemberFrame"..i]:Show();
            else
                _G["PartyMemberFrame"..i]:Hide();
            end
        end
	end
    self:UpdateLeaderIcon()
end

local leaderUnit = nil

function NotGrid:UpdateLeaderIcon()
    local raidCount = GetNumRaidMembers()
    local partyCount = GetNumPartyMembers()
    if raidCount > 0 then
        for i=1, raidCount do
            local name, rank = GetRaidRosterInfo(i)
            local f = getglobal("NotGridContainerraid"..i.."leader")
            if rank == 2 then
                f:Show()
            else
                f:Hide()
            end
        end
    else
        if partyCount > 0 then
			-- 只使用下面if中的else部分会有bug，必须配合CHAT_MSG_SYSTEM事件更新leaderUnit才行。
			if leaderUnit then
				getglobal("NotGridContainerplayerleader"):Hide()
				for i=1, partyCount do
					getglobal("NotGridContainerparty"..i.."leader"):Hide()
				end
				getglobal("NotGridContainer"..leaderUnit.."leader"):Show()
			else
				local f = getglobal("NotGridContainerplayerleader")
				if IsPartyLeader() then
					f:Show()
				else
					f:Hide()
				end
				for i=1, partyCount do
					f = getglobal("NotGridContainerparty"..i.."leader")
					if UnitIsPartyLeader("Party"..i) then
						f:Show()
					else
						f:Hide()
					end
				end
			end
		end
	end
end

function NotGrid:CHAT_MSG_SYSTEM()
	if GetNumRaidMembers() > 0 or (string.find(arg1,"离开了队伍") and GetNumPartyMembers() == 0) then
		leaderUnit = nil
		return
	end
	if not string.find(arg1, "现在是队长") then return end
	-- 系统消息以“。”结尾（如“你现在是队长。”），旧代码用 gsub 只去掉“现在是队长”，
	-- 剩下的“你。”/“XXX。”永远匹配不上 UnitName，于是 leaderUnit 永远设不上，事件
	-- 路径实际是死的。改用 match 只取“现在是队长”之前的名字，尾部的“。”不再进入比较。
	local leaderName = string.match(arg1, "^(.-)现在是队长")
	if leaderName then
		leaderName = string.gsub(leaderName, "%s+$", "")
	end
	if leaderName == "你" then
		leaderUnit = "player"
	else
		leaderUnit = nil
		for i=1,GetNumPartyMembers() do
			if UnitName("party"..i) == leaderName then
				leaderUnit = "party"..i
			end
		end
	end
	-- 旧代码只改 leaderUnit 不刷新图标，图标要等下一次 BlizzFrameHandler 才变；
	-- 这里直接刷新，事件顺序无论谁先谁后最终都正确。
	self:UpdateLeaderIcon()
end

function NotGrid:UpdateRaidMarkers()
    for unitid, f in pairs(self.UnitFrames) do
        if UnitExists(unitid) then
        local markerIndex = GetRaidTargetIndex(unitid)
        if markerIndex then
            local markerTexture = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
            local markerTexCoord = {
                [1] = {0, 0.25, 0, 0.25},  	-- 星星
                [2] = {0.25, 0.5, 0, 0.25},	-- 大饼
                [3] = {0.5, 0.75, 0, 0.25},	-- 三角
                [4] = {0.75, 1, 0, 0.25},  	-- 月亮
                [5] = {0, 0.25, 0.25, 0.5},	-- 方块
                [6] = {0.25, 0.5, 0.25, 0.5},	-- 红叉
                [7] = {0.5, 0.75, 0.25, 0.5},	-- 紫菱
                [8] = {0.75, 1, 0.25, 0.5}		-- 骷髅
            }
            local texCoord = markerTexCoord[markerIndex] or {0, 0, 0, 0}
            f.healthbar.raidmarker:SetTexture(markerTexture)
            f.healthbar.raidmarker:SetTexCoord(unpack(texCoord))
            f.healthbar.raidmarker:SetAlpha(0.8)
            f.healthbar.raidmarker:Show()
        else
            f.healthbar.raidmarker:Hide()
        end
        end
    end
end

--渐隐按钮
function NotGrid:EnableAutohide(frame, timeout)
	if not frame then return end

	frame.hover = frame.hover or CreateFrame("Frame", frame:GetName() .. "Autohide", frame)
	frame.hover:SetParent(frame)
	frame.hover:SetAllPoints(frame)
	frame.hover.parent = frame
	frame.hover:Show()

	local timeout = timeout
	frame.hover:SetScript("OnUpdate", function()
		if MouseIsOver(this, 50, -50, -50, 50) then
			this.activeTo = GetTime() + timeout
			this.parent:SetAlpha(1)
		elseif this.activeTo then
			if this.activeTo < GetTime() and this.parent:GetAlpha() > 0 then
				this.parent:SetAlpha(this.parent:GetAlpha() - 0.1)
			end
		else
			this.activeTo = GetTime() + timeout
		end
	end)
end