--世界地图队伍标记
local _G = getfenv(0)

local modColour = function(icon, unit)
    if not (icon and unit) then return end
    local _, name = UnitClass(unit)
    if not name then return end

    if string.find(unit, 'raid', 1, true) then         -- RAID GROUPS
        local _, _, subgroup = GetRaidRosterInfo(string.sub(unit, 5))
        if not subgroup then return end
        icon:SetTexture(string.format([[Interface\AddOns\S_WorldMap\media\raid]]..'%d', subgroup))
        icon:GetParent():SetWidth(25)
        icon:GetParent():SetHeight(25)
    end

    local t = RAID_CLASS_COLORS[name]
    if math.ceil(GetTime()) < .5 then
        if UnitAffectingCombat(unit) then       icon:SetVertexColor(.8, 0, 0)
        elseif MapUnit_IsInactive(unit) then    icon:SetVertexColor(1, .8, 0)
        elseif UnitIsDeadOrGhost(unit) then     icon:SetVertexColor(.2, .2, .2)
        end
    elseif t then
        icon:SetVertexColor(t.r, t.g, t.b)
    else icon:SetVertexColor(.8, .8, .8)
    end
end

-- 队伍/团队标记 0.25 秒刷新一次颜色与图标（原来 4 个小队 + 40 个团队框体每帧
-- 都跑 UnitClass/GetRaidRosterInfo/SetTexture/SetVertexColor）；只改刷新频率，
-- 不改显示内容。计时存在各自框体上，互不干扰。
local modUpdate = function()
    local now = GetTime()
    if this.blipNextUpdate and now < this.blipNextUpdate then return end
    this.blipNextUpdate = now + 0.25
    local name = this:GetName()..'Icon'
    local texture = _G[name]
    if texture then modColour(texture, this.unit) end
end

local modUnit = function(unit, state, isNormal)
    local f = _G[unit]
    local icon = _G[unit..'Icon']
    if state then
        f:SetScript('OnUpdate', modUpdate)
        if isNormal then
            icon:SetTexture[[Interface\AddOns\S_WorldMap\media\party]]
            icon:GetParent():SetWidth(25)
            icon:GetParent():SetHeight(25)
        end
    else
        f:SetScript('OnUpdate', function() MapUnit_OnUpdate(f) modUpdate(f) end)
        icon:SetTexture[[Interface\\WorldMap\\WorldMapPartyIcon]]
    end
end

for i = 1, 4 do modUnit(string.format('WorldMapParty%d', i), true, true) end
for i = 1,40 do modUnit(string.format('WorldMapRaid%d', i), true) end