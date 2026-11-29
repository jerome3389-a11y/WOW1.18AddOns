-- GTCT.lua (SuperWoW 事件 + 客户端读数 + 战斗日志，技能格射程/视线校验，纯判定返回 true/nil)
local castDB = {}
local castGUID = {}
local castGUIDCount = 0
local f = CreateFrame("Frame", "GTCTFrame")

-- SuperWoW 施法事件：任意单位的施法开始/结束，带施法者 GUID 与时长（毫秒）。
-- 比战斗日志更准：不依赖名字（重名不混淆），不依赖日志事件覆盖范围。
local function OnCastEvent()
    if arg3 == "MAINHAND" or arg3 == "OFFHAND" then return end
    if arg3 == "START" or arg3 == "CHANNEL" then
        local duration = (arg5 or 0) / 1000
        if duration <= 0 then duration = 2.0 end
        if not castGUID[arg1] then castGUIDCount = castGUIDCount + 1 end
        castGUID[arg1] = GetTime() + duration
        -- 惰性清理：表过大时清掉已过期的条目，避免无限增长
        if castGUIDCount > 64 then
            local now = GetTime()
            for guid, expiry in pairs(castGUID) do
                if expiry < now then
                    castGUID[guid] = nil
                    castGUIDCount = castGUIDCount - 1
                end
            end
        end
    elseif arg3 == "CAST" or arg3 == "FAIL" then
        if castGUID[arg1] then
            castGUID[arg1] = nil
            castGUIDCount = castGUIDCount - 1
        end
    end
end

local function OnEvent()
    if event == "UNIT_CASTEVENT" then
        OnCastEvent()
        return
    end
    if SpellInfo or UnitCastingInfo then return end

    local msg = arg1
    if not msg then return end

    for mob in string.gfind(msg, "(.+)开始施放") do castDB[mob] = GetTime() return end
    for mob in string.gfind(msg, "(.+)开始施展") do castDB[mob] = GetTime() return end
    for mob in string.gfind(msg, "(.+)开始引导") do castDB[mob] = GetTime() return end
    for mob in string.gfind(msg, "(.+) begins to cast") do castDB[mob] = GetTime() return end
    for mob in string.gfind(msg, "(.+) begins to channel") do castDB[mob] = GetTime() return end

    for mob in string.gfind(msg, "(.+)死亡了。") do castDB[mob] = nil return end
    for mob in string.gfind(msg, "(.+) dies%.") do castDB[mob] = nil return end
    for mob in string.gfind(msg, "(.+)的施法被打断") do castDB[mob] = nil return end
    for mob in string.gfind(msg, "(.+)'s spell is interrupted") do castDB[mob] = nil return end
end

f:RegisterEvent("CHAT_MSG_SPELL_CREATURE_VS_SELF_DAMAGE")
f:RegisterEvent("CHAT_MSG_SPELL_CREATURE_VS_SELF_BUFF")
f:RegisterEvent("CHAT_MSG_SPELL_CREATURE_VS_PARTY_DAMAGE")
f:RegisterEvent("CHAT_MSG_SPELL_CREATURE_VS_PARTY_BUFF")
f:RegisterEvent("CHAT_MSG_SPELL_CREATURE_VS_CREATURE_DAMAGE")
f:RegisterEvent("CHAT_MSG_SPELL_CREATURE_VS_CREATURE_BUFF")
f:RegisterEvent("CHAT_MSG_SPELL_HOSTILEPLAYER_DAMAGE")
f:RegisterEvent("CHAT_MSG_SPELL_HOSTILEPLAYER_BUFF")
f:RegisterEvent("CHAT_MSG_COMBAT_HOSTILE_DEATH")
if SpellInfo then
    f:RegisterEvent("UNIT_CASTEVENT")
end
f:SetScript("OnEvent", OnEvent)

-- slot: 动作栏格子编号（可选）。仅做条件判定：正在施法 + 视线无遮挡 + 射程内，满足返回 true，否则返回 nil
function GTCT(slot)
    if not UnitExists("target") or UnitIsDead("target") then
        return nil
    end

    -- 1. 施法状态判定：SuperWoW 事件（GUID）> 客户端 UnitCastingInfo > 战斗日志（名字）
    local isCasting = nil
    if SpellInfo then
        local _, targetGUID = UnitExists("target")
        local expiry = targetGUID and castGUID[targetGUID]
        if expiry then
            if expiry > GetTime() then
                isCasting = true
            else
                castGUID[targetGUID] = nil
                castGUIDCount = castGUIDCount - 1
            end
        end
    elseif UnitCastingInfo then
        if UnitCastingInfo("target") or (UnitChannelInfo and UnitChannelInfo("target")) then
            isCasting = true
        end
    else
        local targetName = UnitName("target")
        local startTime = targetName and castDB[targetName]
        if startTime then
            if GetTime() - startTime <= 2.0 then
                isCasting = true
            else
                castDB[targetName] = nil
            end
        end
    end

    if not isCasting then
        return nil
    end

    -- 2. 视线校验（UnitXP_SP3.dll）
    if UnitXP and UnitXP("inSight", "player", "target") == false then
        return nil
    end

    -- 3. 技能格射程校验（传入格子编号时自动校验该技能真实射程）
    if slot and IsActionInRange(slot) == 0 then
        return nil
    end

    return true
end

GetTargetCastRemainingTime = GTCT