StatScanner_bonuses = {};
StatScanner_currentset = "";
StatScanner_sets = {};
StatScanner_currentsetcount = "";
StatScanner_setcount = {};
StatScanner_setsproperty = {};
STATCOMPARE_SETPROPERTY_PATTERN = "^%((%d+)%) "..STATCOMPARE_SET_PREFIX;

-- Base stats via GetItemStats (nampower): DBC bonusStat ID -> StatCompare key.
-- Source: TrinityCore ItemModType enum (ItemTemplate.h / trinitycore.info item_template)
-- and MaNGOSZero (vanilla 1.12) item_template docs: 0=MANA, 1=HEALTH, 3=AGILITY,
-- 4=STRENGTH, 5=INTELLECT, 6=SPIRIT, 7=STAMINA. Only direct-value base stats are
-- mapped. Rating stats (hit/crit/dodge/defense/block/parry) are NOT mapped: the DBC
-- value is a rating number, but StatCompare stores the percentage from the tooltip,
-- so a direct mapping would add the wrong number. Resistances live in the separate
-- GetItemStats "resistances" array, not in bonusStat, and stay on the tooltip path.
local SC_API_STATMAP = { [0] = "MANA", [1] = "HEALTH", [3] = "AGI", [4] = "STR", [5] = "INT", [6] = "SPI", [7] = "STA" };
-- Keys the API added for the item currently being scanned (reset per item).
-- Used by StatScanner_ScanToken to skip tooltip lines already covered by the API.
StatScanner_APIAdded = {};
-- True while scanning a "Set:" set-bonus line: set bonuses are extra, never covered
-- by GetItemStats, so they must never be skipped even if the key is in APIAdded.
StatScanner_InSetBonus = false;

-- Read base stats for one item link from GetItemStats (nampower) and add them to
-- StatScanner_bonuses. Returns true if any base stat was added. Safe no-op when
-- GetItemStats is absent, the link has an enchant or a random suffix (those add stats
-- the DBC base record does not contain, so the tooltip stays authoritative), or the
-- item cannot be found. Tables returned by GetItemStats are reused references:
-- values are extracted immediately, never stored.
function StatScanner_AddBaseStatsFromAPI(link)
	StatScanner_APIAdded = {};
	if (not GetItemStats or not link) then return false; end
	local _, _, itemId, enchantId, suffixId = string.find(link, "item:(%d+):(%d+):(%d+)");
	if (not itemId) then return false; end
	if ((tonumber(enchantId) or 0) ~= 0 or (tonumber(suffixId) or 0) ~= 0) then return false; end
	local ok, stats = pcall(GetItemStats, tonumber(itemId));
	if (not ok or not stats or type(stats.bonusStat) ~= "table" or type(stats.bonusAmount) ~= "table") then return false; end
	local added = false;
	for i = 1, getn(stats.bonusStat) do
		local key = SC_API_STATMAP[stats.bonusStat[i]];
		local amt = stats.bonusAmount[i];
		if (key and amt and amt ~= 0) then
			StatScanner_AddValue(key, amt);
			StatScanner_APIAdded[key] = true;
			added = true;
		end
	end
	return added;
end

-- A17: single-item tooltip parse cache, keyed by the full item link
-- (enchant/suffix included, so two versions of one item never share).
-- A scan starts from empty tables, so a cached entry is restored by
-- replacement, never merged. Buff scanning stays outside this cache.
StatScanner_ScanCache = {};
local StatScanner_ScanCacheCount = 0;
local STATSCANNER_SCAN_CACHE_MAX = 200;
-- B9: adopt the persisted scan cache (SavedVariable StatCompare_ScanCacheDB,
-- see the toc). Same reference, so later stores write through to the SV.
-- Called once from StatCompare_OnEvent on VARIABLES_LOADED, after the SVs
-- have loaded. Entries are plain tables of strings/numbers, serializable.
function StatScanner_AdoptPersistedCache()
	if (StatCompare_ScanCacheDB) then
		StatScanner_ScanCache = StatCompare_ScanCacheDB;
		StatScanner_ScanCacheCount = 0;
		for _ in pairs(StatScanner_ScanCache) do StatScanner_ScanCacheCount = StatScanner_ScanCacheCount + 1; end
	else
		StatCompare_ScanCacheDB = StatScanner_ScanCache;
	end
end
local function StatScanner_CopyFlat(src)
	local dst = {};
	for k, v in pairs(src) do dst[k] = v; end
	return dst;
end
local function StatScanner_CopySetcount(src)
	local dst = {};
	for k, v in pairs(src) do
		if (type(v) == "table") then
			local entry = {};
			for k2, v2 in pairs(v) do entry[k2] = v2; end
			dst[k] = entry;
		else
			dst[k] = v;
		end
	end
	return dst;
end
function StatScanner_ClearScanCache()
	StatScanner_ScanCache = {};
	StatScanner_ScanCacheCount = 0;
	-- B9: keep the persisted copy pointing at the live table.
	if (StatCompare_ScanCacheDB) then StatCompare_ScanCacheDB = StatScanner_ScanCache; end
end

function StatScanner_Scan(link)
	local cached = link and StatScanner_ScanCache[link];
	if (cached) then
		StatScanner_bonuses = StatScanner_CopyFlat(cached.bonuses);
		StatScanner_sets = StatScanner_CopyFlat(cached.sets);
		StatScanner_setcount = StatScanner_CopySetcount(cached.setcount);
		StatScanner_currentset = cached.currentset;
		StatScanner_currentsetcount = cached.currentsetcount;
		StatScanner_APIAdded = StatScanner_CopyFlat(cached.apiAdded);
		return;
	end
	StatScanner_bonuses = {};
	StatScanner_sets = {};
	StatScanner_setcount = {};
	StatScanner_currentset = "";
	StatScanner_currentsetcount = "";
	StatScanner_AddBaseStatsFromAPI(link);

	SCItemTooltip:SetOwner(DressUpFrame, "ANCHOR_NONE");
	SCItemTooltip:SetPoint("TOPLEFT", DressUpFrame:GetName(), "TOPRIGHT", -30, -12);
	SCItemTooltip.default=1;
	SCItemTooltip:ClearLines();

	SCItemTooltip:SetHyperlink(link);
	SCItemTooltip:Show();

	local itemName = SCItemTooltipTextLeft1:GetText();

	local tmpText, tmpStr, lines;
	lines = SCItemTooltip:NumLines();
	for i=2, lines, 1 do
		tmpText = getglobal("SCItemTooltipTextLeft"..i);
		val = nil;
		if (tmpText:GetText()) then
			tmpStr = tmpText:GetText();
				StatScanner_ScanLine(tmpStr,1);
			end
		end
	if (link) then
		if (StatScanner_ScanCacheCount >= STATSCANNER_SCAN_CACHE_MAX) then
			StatScanner_ScanCache = {};
			StatScanner_ScanCacheCount = 0;
			-- B9: the SV must follow the rebind, or the next login reloads the dropped entries.
			if (StatCompare_ScanCacheDB) then StatCompare_ScanCacheDB = StatScanner_ScanCache; end
		end
		StatScanner_ScanCache[link] = {
			bonuses = StatScanner_CopyFlat(StatScanner_bonuses),
			sets = StatScanner_CopyFlat(StatScanner_sets),
			setcount = StatScanner_CopySetcount(StatScanner_setcount),
			currentset = StatScanner_currentset,
			currentsetcount = StatScanner_currentsetcount,
			apiAdded = StatScanner_CopyFlat(StatScanner_APIAdded),
		};
		StatScanner_ScanCacheCount = StatScanner_ScanCacheCount + 1;
	end
end

function StatScanner_ScanAllInspect(unit, sets)
	local slotID;
	--[[
	0 = ammo
	1 = head
	2 = neck
	3 = shoulder
	4 = shirt
	5 = chest
	6 = belt
	7 = legs
	8 = feet
	9 = wrist
	10 = gloves
	11 = finger 1
	12 = finger 2
	13 = trinket 1
	14 = trinket 2
	15 = back
	16 = main hand
	17 = off hand
	18 = ranged
	19 = tabard
	]]--
	
	local i, j, slotName,sunit,ifScanSet;
	local id, hasItem;
	local itemName, tmpText, tmpStr, tmpSet, val, lines, set;
	local found = false;

	StatScanner_bonuses = {};
	StatScanner_sets = {};
	StatScanner_setcount = {};
	StatScanner_setsproperty = {};
	if (unit) then
		sunit=unit;
		ifScanSet=1;
	else
		sunit="target";
		ifScanSet=0;
	end

	for i=1, 19 ,1 do
		StatScanner_APIAdded = {};
		StatScanner_currentset = "";
		StatScanner_currentsetcount = "";
		local link = nil;
		if(not sets) then
			link = GetInventoryItemLink(sunit, i);
		else
			if(StatCompare_BestItems and StatCompare_BestItems[i] and StatCompare_BestItems[i][sets]) then
				local itemId = StatCompare_BestItems[i][sets]["id"];
				local enchantid;
				if(StatCompare_BestItems[i][sets]["enchantid"]) then
					enchantid = StatCompare_BestItems[i][sets]["enchantid"];
				else
					enchantid = 0;
				end
				link = "|Hitem:"..itemId..":"..enchantid..":0:0" .. "|h[" .. SCS_DB[itemId].name .. "]|h|r";
			end
		end
		if (link~=nil) then
			local item = gsub(link, ".*(item:%d+:%d+:%d+:%d+).*", "%1", 1);
			StatScanner_AddBaseStatsFromAPI(link);
			SCObjectTooltip:Hide()
			SCObjectTooltip:SetOwner(UIParent, "ANCHOR_NONE");

			SCObjectTooltip:SetHyperlink(item);			
			itemName = SCObjectTooltipTextLeft1:GetText();
			lines = SCObjectTooltip:NumLines();

			for j=2, lines, 1 do
				tmpText = getglobal("SCObjectTooltipTextLeft"..j);
				val = nil;
				if (tmpText:GetText()) then
					tmpStr = tmpText:GetText();
					found = StatScanner_ScanLine(tmpStr,ifScanSet);
				end
			end

			-- if set item, mark set as already scanned
			if(StatScanner_currentset ~= "") then
				StatScanner_sets[StatScanner_currentset] = 1;
				if (StatScanner_setcount[StatScanner_currentset]) then
					StatScanner_setcount[StatScanner_currentset].count = StatScanner_setcount[StatScanner_currentset].count+1;
				else
					StatScanner_setcount[StatScanner_currentset] = {};
					StatScanner_setcount[StatScanner_currentset].count=1;
					local _, _, sColor, _, _ = string.find(link, STATCOMPARE_ITEMLINK_PATTERN);
					StatScanner_setcount[StatScanner_currentset].color=sColor;
					StatScanner_setcount[StatScanner_currentset].total=StatScanner_currentsetcount;
				end
			end;
		else
			-- Thanks code from WarBabyWOW @mop
			SCObjectTooltip:Hide()
			SCObjectTooltip:SetOwner(UIParent, "ANCHOR_NONE");
			SCObjectTooltip:SetInventoryItem(sunit, i);

			itemName = SCObjectTooltipTextLeft1:GetText();
			lines = SCObjectTooltip:NumLines();

			for j=2, lines, 1 do
				tmpText = getglobal("SCObjectTooltipTextLeft"..j);
				val = nil;
				if (tmpText:GetText()) then
					tmpStr = tmpText:GetText();
					found = StatScanner_ScanLine(tmpStr,ifScanSet);
				end
			end

			-- if set item, mark set as already scanned
			if(StatScanner_currentset ~= "") then
				StatScanner_sets[StatScanner_currentset] = 1;
				if (StatScanner_setcount[StatScanner_currentset]) then
					StatScanner_setcount[StatScanner_currentset].count = StatScanner_setcount[StatScanner_currentset].count+1;
				else
					StatScanner_setcount[StatScanner_currentset] = {};
					StatScanner_setcount[StatScanner_currentset].count=1;
					--local _, _, sColor, _, _ = string.find(link, STATCOMPARE_ITEMLINK_PATTERN);
					local r,g,b,_ = SCObjectTooltipTextLeft1:GetTextColor();
					local sColor = string.format("%2x", r*255)..string.format("%2x", g*255)..string.format("%2x", b*255);
					StatScanner_setcount[StatScanner_currentset].color=sColor;
					StatScanner_setcount[StatScanner_currentset].total=StatScanner_currentsetcount;
				end
			end;			
		end
	end

	if(ifScanSet == 0) then
		StatScanner_APIAdded = {};
		found = StatScanner_ScanSetPropertyAll();
	end

	SCObjectTooltip:Hide()
end

function StatScanner_ScanAll()
	StatScanner_ScanAllInspect("player");
end

function StatScanner_AddValue(effect, value)
	local i,e;
	if(type(effect) == "string") then
		if effect == "HASTE" then
			if(StatScanner_bonuses[effect]) then
				StatScanner_bonuses[effect] = ((StatScanner_bonuses[effect] / 100 + 1) * ( value / 100+1) - 1 ) * 100 ; 
			else
				StatScanner_bonuses[effect] = value ;
			end
		else 
			if(StatScanner_bonuses[effect]) then
				StatScanner_bonuses[effect] = StatScanner_bonuses[effect] + value;
			else
				StatScanner_bonuses[effect] = value;
			end
		end
	else 
	-- list of effects
		if(type(value) == "table") then
			for i,e in pairs(effect) do
				StatScanner_AddValue(e, value[i]);
			end
		else
			for i,e in pairs(effect) do
				StatScanner_AddValue(e, value);
			end
		end
	end
end;

function StatScanner_ScanLine(line,ifScanSet)
	local tmpStr, found;
	found = false;

	-- Check for "Equip: "
	if(string.sub(line,0,string.len(STATCOMPARE_EQUIP_PREFIX)) == STATCOMPARE_EQUIP_PREFIX) then
		tmpStr = string.sub(line,string.len(STATCOMPARE_EQUIP_PREFIX)+1);
		found = StatScanner_ScanPassive(tmpStr);

	-- Check for "Set: "
	elseif(string.sub(line,0,string.len(STATCOMPARE_SET_PREFIX)) == STATCOMPARE_SET_PREFIX
			and StatScanner_currentset ~= "" 
			and not StatScanner_sets[StatScanner_currentset]
			and ifScanSet==1) then

		tmpStr = string.sub(line,string.len(STATCOMPARE_SET_PREFIX)+1);
		StatScanner_InSetBonus = true;
		found = StatScanner_ScanPassive(tmpStr);
		StatScanner_InSetBonus = false;

	-- any other line (standard stats, enchantment, set name, etc.)
	else
		-- Check for set name
		_, _, tmpStr,setcount = string.find(line, STATCOMPARE_SETNAME_PATTERN);
		if(tmpStr) then
			StatScanner_currentset = tmpStr;
			StatScanner_currentsetcount = setcount;
		else
			found = StatScanner_ScanGeneric(line);
			if(not found) then
				found = StatScanner_ScanOther(line);
			end;
		end
		-- Check for set property
		if(ifScanSet == 0 and not found) then
			found = StatScanner_ScanSetProperty(line);
		end
	end
	return found;
end;


-- Scans passive bonuses like "Set: " and "Equip: "
function StatScanner_ScanPassive(line)
	local i, p, value, found, start;

	found = false;
	line = string.gsub( line, "^%s+", "" );
	for i,p in pairs(STATCOMPARE_EQUIP_PATTERNS) do
		start, _, value = string.find(line, "^" .. p.pattern);
		if(start) then
			if(p.value) then
				StatScanner_AddValue(p.effect, p.value);
			elseif(value) then
				if(value=="s1")then value=10; end -- cwow°þÆ¤µ¶·­Òë´íÎó
				StatScanner_AddValue(p.effect, value);
			end
			found = true;
			break;
		end
	end
	if(not found) then
		found = StatScanner_ScanGeneric(line);
	end
	return found;
end


-- Scans generic bonuses like "+3 Intellect" or "Arcane Resistance +4"
function StatScanner_ScanGeneric(line)
	local value, token, pos, tmpStr, found;
	line = string.gsub( line, "^%s+", "" );
	-- split line at "/" for enchants with multiple effects
	found = false;

	while(string.len(line) > 0) do
		pos = string.find(line, "/", 1, true);
		if(pos) then
			tmpStr = string.sub(line,1,pos-1);
			line = string.sub(line,pos+1);
		else
			tmpStr = line;
			line = "";
		end

		-- trim line
		tmpStr = string.gsub( tmpStr, "^%s+", "" );
   		tmpStr = string.gsub( tmpStr, "%s+$", "" );
       		tmpStr = string.gsub( tmpStr, "%.$", "" );

		_, _, value, token = string.find(tmpStr, STATCOMPARE_PREFIX_PATTERN);
		if(not value) then
			_, _,  token, value = string.find(tmpStr, STATCOMPARE_SUFFIX_PATTERN);
		end

		if(token and value) then
			-- trim token
			token = string.gsub( token, "^%s+", "" );
    			token = string.gsub( token, "%s+$", "" );
	
			if(StatScanner_ScanToken(token,value)) then
				found = true;
			end
		end
	end
	return found;
end


-- Identifies simple tokens like "Intellect" and composite tokens like "Fire damage" and 
-- add the value to the respective bonus.
function StatScanner_ScanToken(token, value)
	local i, p, s1, s2;
	
	if(STATCOMPARE_TOKEN_EFFECT[token]) then
		-- Base stats already read from GetItemStats: skip the tooltip line so the
		-- value is not counted twice. Set-bonus lines are never skipped (see flag).
		if (not StatScanner_InSetBonus) then
			local eff = STATCOMPARE_TOKEN_EFFECT[token];
			if (type(eff) == "string") then
				if (StatScanner_APIAdded[eff]) then return true; end
			else
				local allAPI = true;
				for i = 1, getn(eff) do
					if (not StatScanner_APIAdded[eff[i]]) then allAPI = false; break; end
				end
				if (allAPI) then return true; end
			end
		end
		StatScanner_AddValue(STATCOMPARE_TOKEN_EFFECT[token], value);
		return true;
	else
		s1 = nil;
		s2 = nil;
		for i,p in pairs(STATCOMPARE_S1) do
			if(string.find(token,p.pattern,1,1)) then
				s1 = p.effect;
			end
		end	
		for i,p in pairs(STATCOMPARE_S2) do
			if(string.find(token,p.pattern,1,1)) then
				s2 = p.effect;
			end
		end	
		if(s1 and s2) then
			StatScanner_AddValue(s1..s2, value);
			return true;
		end 
	end
	return false;
end

-- Scans last fallback for not generic enchants, like "Mana Regen x per 5 sec."
function StatScanner_ScanOther(line)
	local i, p, value, start, found;
	line = string.gsub( line, "^%s+", "" );
	found = false;
	for i,p in pairs(STATCOMPARE_OTHER_PATTERNS) do
		start, _, value = string.find(line, "^" .. p.pattern);

		if(start) then
			if(p.value) then
				StatScanner_AddValue(p.effect, p.value)
			elseif(value) then
				StatScanner_AddValue(p.effect, value)
			end
			found = true;
			break;
		end
	end
	return found;
end

function StatScanner_ScanSetPropertyAll()
	local found = false;
	for i,v in pairs(StatScanner_setcount) do
		for j=1, getn(StatScanner_setsproperty) do
			if(i == StatScanner_setsproperty[j].setsname) then
				if(v.count >= StatScanner_setsproperty[j].count) then
					found = StatScanner_ScanPassive(StatScanner_setsproperty[j].line);
				end
			end
		end
	end
	return found;
end


-- Scans target(not self)'s set property generic bonuses 
-- like "(2) Set: +3 Intellect" or "(5) Set: Arcane Resistance +4"
function StatScanner_ScanSetProperty(line)
	local found = false;
	local tmpStr;

	if(StatScanner_currentset == "") then
		return found;
	end

	if(not line) then
		return found;
	end

	line = string.gsub( line, "^%s+", "" );
	local startpos, endpos, value = string.find(line, STATCOMPARE_SETPROPERTY_PATTERN);
	local count = getn(StatScanner_setsproperty);

	if(not value) then
		return found;
	end

	tmpStr = string.sub(line, endpos + 1);
	tmpStr = string.gsub( tmpStr, "^%s+", "" );
	for i = 1, count do
		if(StatScanner_setsproperty[i]) then
			if(StatScanner_setsproperty[i].setsname == StatScanner_currentset and
			   StatScanner_setsproperty[i].count == tonumber(value) and
			   StatScanner_setsproperty[i].line == tmpStr) then
				return found;
			end
		end
	end
	
	count = count + 1;
	StatScanner_setsproperty[count] = {};
	StatScanner_setsproperty[count].setsname = StatScanner_currentset;
	StatScanner_setsproperty[count].count = tonumber(value);
	StatScanner_setsproperty[count].line = tmpStr;
	found = true;

	return found;
end

function StatCompare_CharStats_GetCritChance()
	-- Game API gives melee crit chance directly; the tooltip parse below is the fallback.
	if GetCritChance then
		return GetCritChance()
	end
	local critChance, iCritInfo, critNum;
	local id = 1;
	
	-- This may vary depending on WoW localizations.
	
	local attackSpell = GetSpellName(id,BOOKTYPE_SPELL);
	if (attackSpell ~= STATCOMPARE_ATTACKNAME) then
		name, texture, offset, numSpells = GetSpellTabInfo(1);
		for i=1, numSpells do
			if (GetSpellName(i,BOOKTYPE_SPELL) == STATCOMPARE_ATTACKNAME) then
				id = i;
			end
		end
	end
	GameTooltip:SetOwner(WorldFrame,"ANCHOR_NONE");
	GameTooltip:SetSpell(id, BOOKTYPE_SPELL);
	local spellName = GameTooltipTextLeft2:GetText();
	GameTooltip:Hide();
	iCritInfo = string.gsub(spellName, "(.*)%%.*", "%1");
	if(iCritInfo) then
		critChance = iCritInfo;
	else
		critChance = nil;
	end
	return critChance;
end