local semount = AceLibrary and AceLibrary:HasInstance("SpecialEvents-Mount-2.0") and AceLibrary("SpecialEvents-Mount-2.0")
local pont, pofft, ont, offt, ons, offs, offh, onh = 0, 0, 0, 0, 0, 0, 0, 0
local castblock = nil

if not abar then abar = {} end

local function Abar_Round2(num)
    return math.floor((num or 0) * 100 + 0.5) / 100
end

function Abar_loaded()
    SlashCmdList["ATKBAR"] = Abar_chat
    SLASH_ATKBAR1 = "/abar"
    SLASH_ATKBAR2 = "/atkbar"

    if abar.range == nil then abar.range = true end
    if abar.h2h == nil then abar.h2h = true end
    if abar.timer == nil then abar.timer = true end

    if Abar_Mhr and Abar_Frame then
        Abar_Mhr:SetPoint("LEFT", Abar_Frame, "TOPLEFT", 6, -13)
    end
    if Abar_Oh and Abar_Frame then
        Abar_Oh:SetPoint("LEFT", Abar_Frame, "TOPLEFT", 6, -35)
    end
    if Abar_MhrText then Abar_MhrText:SetJustifyH("Left") end
    if Abar_OhText then Abar_OhText:SetJustifyH("Left") end
end

function Abar_chat(msg)
    msg = string.lower(msg or "")
    if msg == "fix" or msg == "reset" then
        Abar_reset()
        DEFAULT_CHAT_FRAME:AddMessage("|cff33aaff[AttackBar]|r 计时已重置")
    elseif msg == "lock" then
        if Abar_Frame then Abar_Frame:Hide() end
    elseif msg == "unlock" then
        if Abar_Frame then Abar_Frame:Show() end
    else
        DEFAULT_CHAT_FRAME:AddMessage("|cff33aaff[AttackBar]|r 命令: /abar fix (重置) | /abar lock (隐藏) | /abar unlock (显示)")
    end
end

function Abar_reset()
    pont, pofft, ont, offt = 0, 0, 0, 0
    onh, offh = 0, 0
    castblock = nil
end

function Abar_selfhit()
    if not abar.h2h then return end

    local mhSpeed, ohSpeed = UnitAttackSpeed("player")
    if not mhSpeed or mhSpeed <= 0 then return end

    local now = GetTime()
    if ohSpeed and ohSpeed > 0 then
        ont, offt = now, now
        local mhDiff = (pont > 0) and math.abs((ont - pont) - mhSpeed) or 999
        local ohDiff = (pofft > 0) and math.abs((offt - pofft) - ohSpeed) or 999

        if (mhDiff <= ohDiff and not (onh <= ohSpeed / mhSpeed)) or (pofft == 0) or (offh >= mhSpeed / ohSpeed) then
            pont = ont
            offh = 0
            onh = onh + 1
            local dispSpeed = Abar_Round2(mhSpeed)
            Abar_Mhrs(mhSpeed, "主手 " .. dispSpeed .. "s", 0, 0, 1)
        else
            pofft = offt
            offh = offh + 1
            onh = 0
            local dispOh = Abar_Round2(ohSpeed)
            Abar_Ohs(ohSpeed, "副手 " .. dispOh .. "s", 0, 0.75, 1)
        end
    else
        ont = now
        local dispSpeed = Abar_Round2(mhSpeed)
        Abar_Mhrs(mhSpeed, "主手 " .. dispSpeed .. "s", 0, 0, 1)
    end
end

function Abar_event(event)
    if event == "CHAT_MSG_COMBAT_SELF_HITS" and abar.h2h then
        -- The event itself only fires on a melee hit or crit; no text match needed.
        Abar_selfhit()
    elseif event == "CHAT_MSG_COMBAT_SELF_MISSES" then
        -- 未命中/闪躲/招架/格挡都消耗一次挥击，计时必须推进；
        -- 只有自动射击（“你的自动射击…”/“Your Auto Shot…”）不是近战挥击。
        -- 白名单只放“你没有击中”会丢闪躲/招架/格挡，排除自动射击才与原版等价。
        if arg1 and not (string.find(arg1, "自动射击", 1, true) or string.find(arg1, "Auto Shot", 1, true)) then
            Abar_selfhit()
        end
    elseif event == "PLAYER_LEAVE_COMBAT" or event == "PLAYER_DEAD" then
        Abar_reset()
    elseif event == "CHAT_MSG_SPELL_SELF_DAMAGE" then
        Abar_spellhit(arg1)
    elseif event == "VARIABLES_LOADED" then
        Abar_loaded()
    elseif event == "SPELLCAST_INTERRUPTED" or event == "SPELLCAST_FAILED" then
        -- 瞬发技能失败（冷却/GCD/距离/怒气不足）不重置挥舞计时，绝不能藏条：
        -- 只有正在读瞄准射击（castblock）时，主手条才是施法读条，打断才藏它；
        -- 其它情况两条都是挥舞计时，原样不动，等下一挥正常推进
        if castblock then
            castblock = nil
            if Abar_Mhr then Abar_Mhr:Hide() end
        end
    elseif event == "SPELLCAST_STOP" then
        castblock = nil
    end
end

local combatSpells = {
    ["英勇打击"] = true,
    ["顺劈斩"]   = true,
    ["猛击"]     = true,
    ["猛禽一击"] = true,
    ["槌击"]     = true,
}

local combatTemplates = {
    SPELLLOGSELFOTHER,
    SPELLLOGCRITSELFOTHER,
    SPELLDODGEDSELFOTHER,
    SPELLPARRIEDSELFOTHER,
    SPELLMISSSELFOTHER,
    SPELLBLOCKEDSELFOTHER,
    SPELLDEFLECTEDSELFOTHER,
    SPELLEVADEDSELFOTHER,
    SPELLIMMUNESELFOTHER,
    SPELLLOGABSORBSELFOTHER,
    SPELLREFLECTSELFOTHER,
    SPELLRESISTSELFOTHER,
    SPELLLOGCRITSELFSELF,
    IMMUNESPELLSELFOTHER,
}

local combatPatterns = {}
for _, tpl in ipairs(combatTemplates) do
    if tpl then
        local pat = string.gsub(tpl, "%%s", "(.*)")
        pat = string.gsub(pat, "%%d", "(.*)")
        table.insert(combatPatterns, pat)
    end
end

function Abar_spellhit(msg)
    if not msg then return end
    for _, pat in ipairs(combatPatterns) do
        local _, _, spell = string.find(msg, pat)
        if spell == "自动射击" and abar.range then
            local rs = UnitRangedDamage("player")
            if rs and rs > 0.65 then
                local shotTime = Abar_Round2(rs - 0.65)
                Abar_Mhrs(rs - 0.65, "自动射击 " .. shotTime .. "s", 0, 1, 0)
            end
        elseif spell and combatSpells[spell] and abar.h2h then
            Abar_selfhit()
        end
        -- 14 个战斗模板是互斥的消息格式（动词不同），一条消息最多匹配一个；
        -- 已匹配到法术名就停，不再扫剩余模板
        if spell then break end
    end
end

-- Aimed-shot speed modifiers by spell ID (verified vanilla 1.12 IDs).
-- SuperWoW UnitBuff returns spellID as 3rd return, UnitDebuff as 4th;
-- without SuperWoW both are nil and the old texture match is the fallback.
-- Inner Rage has no verifiable spell ID (1134/11560/11563 all claimed by
-- different sources) -- it stays on texture match only, never guessed.
local ABAR_SPEED_BUFFS = {
    [3045]  = 1.4,       -- Rapid Fire
    [20554] = "berserk", -- Berserking (melee)
    [26635] = "berserk", -- Berserking (ranged)
    [28866] = 1.2,       -- Kiss of the Spider
}
local ABAR_SLOW_DEBUFFS = {
    [1714]  = 0.5,       -- Curse of Tongues rank 1
    [11719] = 0.5,       -- Curse of Tongues rank 2
}

local function Abar_BerserkMult()
    local hpMax = UnitHealthMax("player")
    local hpRatio = (hpMax and hpMax > 0) and (UnitHealth("player") / hpMax) or 1
    local berserkBonus = (hpRatio >= 0.40) and ((1.30 - hpRatio) / 3) or 0.30
    return 1 + berserkBonus
end

local function Abar_GetAimedCastTime()
    local baseCast = 3.0
    local mult = 1.0

    -- buffs: stop at the end of the list, or once all 4 speed buffs are found
    local found = 0
    for i = 1, 32 do
        local buffTex, _, buffId = UnitBuff("player", i)
        if not buffTex then break end
        local matched = false
        if buffId and ABAR_SPEED_BUFFS[buffId] then
            local v = ABAR_SPEED_BUFFS[buffId]
            if v == "berserk" then
                mult = mult * Abar_BerserkMult()
            else
                mult = mult * v
            end
            matched = true
        -- ID 未命中就走纹理回退（原来只在 buffId 为 nil 时走：SuperWoW 在时
        -- 任何一个 ID 不在表里都会静默丢倍率；ID 与纹理同属 if/elseif，
        -- 一个槽位只计一次，不会重复乘）
        elseif buffTex == "Interface\\Icons\\Ability_Warrior_InnerRage" then
            -- Inner Rage: no verifiable spell ID, texture match only
            mult = mult * 1.3
            matched = true
        elseif buffTex == "Interface\\Icons\\Ability_Hunter_RunningShot" then
            mult = mult * 1.4
            matched = true
        elseif buffTex == "Interface\\Icons\\Racial_Troll_Berserk" then
            mult = mult * Abar_BerserkMult()
            matched = true
        elseif buffTex == "Interface\\Icons\\Inv_Trinket_Naxxramas04" then
            mult = mult * 1.2
            matched = true
        end
        if matched then found = found + 1 end
        if found == 4 then break end
    end

    -- debuffs: only Curse of Tongues matters, stop when found or list ends
    for i = 1, 32 do
        local debuffTex, _, _, debuffId = UnitDebuff("player", i)
        if not debuffTex then break end
        if debuffId and ABAR_SLOW_DEBUFFS[debuffId] then
            mult = mult * ABAR_SLOW_DEBUFFS[debuffId]
            break
        elseif debuffTex == "Interface\\Icons\\Spell_Shadow_CurseOfTongues" then
            mult = mult * 0.5
            break
        end
    end

    local actualCast = baseCast / mult
    return actualCast, Abar_Round2(actualCast)
end

function abar_spelldir(spellname)
    local onMount = semount and semount:PlayerOnMount()
    if not abar.range or onMount or castblock or not spellname then return end

    local _, _, cleanName = string.find(spellname, "(.+)%(")
    if cleanName then
        spellname = cleanName
    end

    if spellname == "瞄准射击" then
        local castTime, dispCast = Abar_GetAimedCastTime()
        castblock = true
        Abar_Mhrs(castTime + 0.2, "瞄准射击 [" .. dispCast .. "s]", 1, 0.1, 0.1)
    elseif spellname == "多重射击" then
        Abar_Mhrs(0.5, "多重射击 0.5s", 1, 0.1, 0.1)
    end
end

function Abar_Update()
    if not this or not this.st or not this.et then return end

    local now = GetTime()
    local duration = this.et - this.st
    if duration <= 0 then
        this:Hide()
        return
    end

    -- 子框体引用只查一次后缓存到条上：原来每帧两次 getglobal + 两次字符串拼接
    local spark = this.spark
    if not spark then
        spark = getglobal(this:GetName() .. "Spark")
        this.spark = spark
    end
    local tmrText = this.tmr
    if not tmrText then
        tmrText = getglobal(this:GetName() .. "Tmr")
        this.tmr = tmrText
    end

    if abar.timer and tmrText then
        -- 倒计时只显示到 0.1 秒：值没变就不 format、不 SetText（原来每帧都做）
        local rem = math.max(0, this.et - now)
        local tenths = math.floor(rem * 10 + 0.5)
        if tenths ~= this.lastTenths then
            this.lastTenths = tenths
            tmrText:SetText(string.format("%.1f", tenths / 10))
        end
        if not this.tmrShown then
            this.tmrShown = true
            tmrText:Show()
        end
    elseif tmrText then
        if this.tmrShown then
            this.tmrShown = false
            tmrText:Hide()
        end
    end

    this:SetValue(now)

    if spark then
        local ratio = math.max(0, math.min(1, (now - this.st) / duration))
        spark:SetPoint("CENTER", this, "LEFT", ratio * 200, 0)
    end

    if now >= this.et then
        this:Hide()
        if spark then
            spark:SetPoint("CENTER", this, "LEFT", 195, 0)
        end
    end
end

local function Abar_StartBar(barFrame, textObj, bartime, text, r, g, b)
    if not barFrame or not bartime or bartime <= 0 then return end
    barFrame:Hide()
    local _, _, latencyMs = GetNetStats()
    local pingSec = (latencyMs or 0) / 1000
    local now = GetTime()

    barFrame.txt = text
    barFrame.st = now - pingSec
    barFrame.et = now + bartime
    barFrame:SetStatusBarColor(r or 1, g or 0, b or 0)
    if textObj then
        textObj:SetText(text)
    end
    barFrame:SetMinMaxValues(barFrame.st, barFrame.et)
    barFrame:SetValue(barFrame.st)
    -- 计时文本位置只在开条时设一次，不在每次 OnUpdate 里重复设
    local tmrText = getglobal(barFrame:GetName() .. "Tmr")
    if tmrText then tmrText:SetPoint("LEFT", barFrame, "LEFT", 114, 5) end
    barFrame.spark = getglobal(barFrame:GetName() .. "Spark")
    barFrame.tmr = tmrText
    barFrame.lastTenths = nil
    barFrame.tmrShown = nil
    barFrame:Show()
end

function Abar_Mhrs(bartime, text, r, g, b)
    Abar_StartBar(Abar_Mhr, Abar_MhrText, bartime, text, r or 1, g or 0, b or 0)
end

function Abar_Ohs(bartime, text, r, g, b)
    Abar_StartBar(Abar_Oh, Abar_OhText, bartime, text, r or 0, g or 0.75, b or 1)
end

-- Hook: CastSpellByName
local preabar_csbn = CastSpellByName
local function abar_csbn(pass, onSelf)
    preabar_csbn(pass, onSelf)
    -- abar_spelldir only acts on Aimed Shot / Multi-Shot; skip the
    -- 120-slot IsCurrentAction scan for every other spell.
    local _, _, cleanName = string.find(pass or "", "(.+)%(")
    local name = cleanName or pass
    if name ~= "瞄准射击" and name ~= "多重射击" then return end
    for i = 1, 120 do
        if IsCurrentAction(i) then
            abar_spelldir(pass)
            return
        end
    end
end
CastSpellByName = abar_csbn

-- Hook: UseAction（用 Abar_Tooltip 读动作条技能名；SuperWoW 的 SpellInfo(id) 需要技能 ID，动作条槽位给不出 ID，故不走这条路）
local preabar_useact = UseAction
local function abar_useact(p1, p2, p3)
    preabar_useact(p1, p2, p3)
    if not p1 or GetActionText(p1) or not IsCurrentAction(p1) then return end

    local usable = IsUsableAction(p1)
    if usable and UnitCanAttack("player", "target") and IsActionInRange(p1) == 1 then
        if Abar_Tooltip then
            Abar_Tooltip:ClearLines()
            Abar_Tooltip:SetAction(p1)
            local spellname = Abar_TooltipTextLeft1 and Abar_TooltipTextLeft1:GetText()
            if spellname then abar_spelldir(spellname) end
        end
    end
end
UseAction = abar_useact

-- Hook: CastSpell
local preabar_casspl = CastSpell
local function abar_casspl(p1, p2)
    preabar_casspl(p1, p2)
    local spell = GetSpellName(p1, p2)
    abar_spelldir(spell)
end
CastSpell = abar_casspl