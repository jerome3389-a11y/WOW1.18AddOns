-- GTCT.lua (自适应双引擎 + 技能格射程/视线校验，纯判定返回 true/nil)
local castDB = {}
local f = CreateFrame("Frame", "GTCTFrame")

local function OnEvent()
    if UnitCastingInfo then return end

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
f:SetScript("OnEvent", OnEvent)

-- slot: 动作栏格子编号（可选）。仅做条件判定：正在施法 + 视线无遮挡 + 射程内，满足返回 true，否则返回 nil
function GTCT(slot)
    if not UnitExists("target") or UnitIsDead("target") then
        return nil
    end

    -- 1. 施法状态判定（优先 SuperWoW 内存直读，无则降级战斗日志）
    local isCasting = nil
    if UnitCastingInfo then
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