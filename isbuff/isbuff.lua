-- [1] 初始化数据库与运行缓存
ISB_DB = ISB_DB or {}
local DB_REV = {}
local SCAN_CACHE = {}

-- [2] 1.18 全职业核心预设库
local Presets = {
    -- 战士 (Warrior)
    ["Interface\\Icons\\Ability_Warrior_ShieldWall"] = "盾墙",
    ["Interface\\Icons\\Ability_Warrior_Retaliation"] = "反击风暴",
    ["Interface\\Icons\\Ability_CriticalStrike"] = "鲁莽",
    ["Interface\\Icons\\Ability_BullRush"] = "拦截",
    ["Interface\\Icons\\Ability_Warrior_WarCry"] = "破胆怒吼",
    ["Interface\\Icons\\Ability_Warrior_EnragedRegeneration"] = "狂暴之怒",
    ["Interface\\Icons\\Ability_Rogue_SliceDice"] = "横扫攻击",
    ["Interface\\Icons\\Ability_Warrior_InnerRage"] = "激怒",
    ["Interface\\Icons\\Ability_Warrior_StolenPower"] = "死亡愿望",
    ["Interface\\Icons\\Ability_Warrior_Sunder"] = "破甲",
    ["Interface\\Icons\\Ability_Warrior_Disarm"] = "缴械",
    -- 盗贼 (Rogue)
    ["Interface\\Icons\\Spell_Shadow_ShadowWard"] = "闪避",
    ["Interface\\Icons\\Ability_Rogue_Sprint"] = "疾跑",
    ["Interface\\Icons\\Ability_Rogue_KidneyShot"] = "肾击",
    ["Interface\\Icons\\Ability_Stealth"] = "闷棍",
    ["Interface\\Icons\\Ability_Rogue_Gouge"] = "凿击",
    ["Interface\\Icons\\Ability_Rogue_BladeFlurry"] = "乱舞",
    ["Interface\\Icons\\Ability_Rogue_DualWield"] = "切割",
    ["Interface\\Icons\\Spell_Shadow_AntiShadow"] = "斗篷",
    ["Interface\\Icons\\Ability_Rogue_Shadowstep"] = "暗影步",
    -- 法师 (Mage)
    ["Interface\\Icons\\Spell_Frost_FrostWard"] = "寒冰屏障",
    ["Interface\\Icons\\Spell_Ice_Lament"] = "寒冰护体",
    ["Interface\\Icons\\Spell_Nature_Polymorph"] = "变形术",
    ["Interface\\Icons\\Spell_Frost_FrostBolt02"] = "冰冻",
    ["Interface\\Icons\\Spell_Ice_MagicDamage"] = "奥术强化",
    ["Interface\\Icons\\Spell_Fire_Fireball"] = "燃烧",
    -- 术士 (Warlock)
    ["Interface\\Icons\\Spell_Shadow_AbominationExplosion"] = "腐蚀术",
    ["Interface\\Icons\\Spell_Shadow_CurseOfSargeras"] = "痛苦诅咒",
    ["Interface\\Icons\\Spell_Shadow_Requiem"] = "生命虹吸",
    ["Interface\\Icons\\Spell_Shadow_Possession"] = "恐惧",
    ["Interface\\Icons\\Spell_Shadow_DeathCoil"] = "死亡缠绕",
    -- 猎人 (Hunter)
    ["Interface\\Icons\\Spell_Nature_RavenForm"] = "雄鹰守护",
    ["Interface\\Icons\\Ability_Hunter_Quickshot"] = "狂暴",
    ["Interface\\Icons\\Ability_Hunter_Sting"] = "毒蛇钉刺",
    ["Interface\\Icons\\Ability_Hunter_AimedShot"] = "猎人标记",
    -- 牧师 (Priest)
    ["Interface\\Icons\\Spell_Holy_PowerWordShield"] = "真言术盾",
    ["Interface\\Icons\\Spell_Holy_Renew"] = "恢复",
    ["Interface\\Icons\\Spell_Shadow_ShadowWordPain"] = "暗影步痛",
    ["Interface\\Icons\\Spell_Holy_WordFortitude"] = "真言术耐",
    -- 圣骑士 (Paladin)
    ["Interface\\Icons\\Spell_Holy_DivineIntervention"] = "圣盾术",
    ["Interface\\Icons\\Spell_Holy_SealOfProtection"] = "保护祝福",
    ["Interface\\Icons\\Spell_Holy_MindVision"] = "制裁之锤",
    -- 德鲁伊 (Druid)
    ["Interface\\Icons\\Spell_Nature_Regeneration"] = "回春术",
    ["Interface\\Icons\\Spell_Nature_Rejuvenation"] = "愈合",
    ["Interface\\Icons\\Spell_Nature_StarFall"] = "月火术",
    -- 萨满 (Shaman)
    ["Interface\\Icons\\Spell_Nature_LightningShield"] = "闪电盾",
    ["Interface\\Icons\\Spell_Fire_FlameShock"] = "烈焰震击",
    ["Interface\\Icons\\Spell_Frost_FrostShock"] = "冰霜震击",
}

-- [3] 核心判定函数 ISB (内存地址比对，零延迟)
function ISB(u, k, d)
    local unit = (u == "p") and "player" or (u == "t" and "target" or u)
    local tex = DB_REV[k]
    if not tex then return false end
    
    local f = (d == 1) and UnitDebuff or UnitBuff
    local i = 1
    while true do
        local b = f(unit, i)
        if not b then break end
        if b == tex then return true end
        i = i + 1
        if i > 128 then break end
    end
    return false
end

-- [4] 内部逻辑与自动学习
local function GetShortKey(path)
    if not path then return "UNKNOWN" end
    local _, _, k = string.find(path, "([%w_]+)$")
    return string.upper(k or "UNKNOWN")
end

local function Sync()
    for p, k in pairs(Presets) do if not ISB_DB[p] then ISB_DB[p] = k end end
    for p, k in pairs(ISB_DB) do DB_REV[k] = p end
end

function ISB_Learn()
    local u = UnitExists("target") and "target" or "player"
    for _, f in ipairs({UnitBuff, UnitDebuff}) do
        local i = 1
        while true do
            local tex = f(u, i)
            if not tex then break end
            if not ISB_DB[tex] then
                local k = GetShortKey(tex)
                ISB_DB[tex] = k; DB_REV[k] = tex
                DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[ISB]|r 自动学习新纹理: |cffffffff"..k.."|r")
            end
            i = i + 1
            if i > 128 then break end
        end
    end
end

-- [5] 事件驱动
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("UNIT_AURA")
f:RegisterEvent("PLAYER_TARGET_CHANGED")
f:SetScript("OnEvent", function()
    if event == "ADDON_LOADED" and arg1 == "ISBUFF" then 
        Sync() 
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[ISB]|r 核心库已加载。输入 /isb 查看帮助")
    else 
        ISB_Learn() 
    end
end)

-- [6] 增强型指令解析 (支持单参数指令)
SLASH_ISB1 = "/isb"
SlashCmdList["ISB"] = function(msg)
    local args = {}
    for word in string.gfind(msg, "%S+") do
        table.insert(args, word)
    end
    
    local cmd = args[1] and string.lower(args[1]) or ""

    if cmd == "rename" and args[2] and args[3] then
        local targetPath = nil
        local input = string.upper(args[2])
        if SCAN_CACHE[input] then
            targetPath = SCAN_CACHE[input]
        else
            for path, key in pairs(ISB_DB) do
                if key == input then targetPath = path; break end
            end
        end
        if targetPath then
            ISB_DB[targetPath] = args[3]
            for k, v in pairs(DB_REV) do if v == targetPath then DB_REV[k] = nil end end
            DB_REV[args[3]] = targetPath
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[ISB]|r 绑定成功: |cff00ff00" .. args[3] .. "|r")
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[ISB]|r 错误: 找不到该编号或原始Key。")
        end

    elseif cmd == "scan" then
        local u = UnitExists("target") and "target" or "player"
        SCAN_CACHE = {}
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[ISB 扫描]|r 目标: " .. (UnitName(u) or "无"))
        local i = 1
        while true do
            local b = UnitBuff(u, i)
            if not b then break end
            local k = ISB_DB[b] or GetShortKey(b)
            SCAN_CACHE["B"..i] = b
            DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00B" .. i .. ":|r " .. k)
            i = i + 1
            if i > 128 then break end
        end
        i = 1
        while true do
            local d = UnitDebuff(u, i)
            if not d then break end
            local k = ISB_DB[d] or GetShortKey(d)
            SCAN_CACHE["D"..i] = d
            DEFAULT_CHAT_FRAME:AddMessage("|cffff0000D" .. i .. ":|r " .. k)
            i = i + 1
            if i > 128 then break end
        end

    elseif cmd == "list" then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[ISB 库内容]|r")
        for p, k in pairs(ISB_DB) do DEFAULT_CHAT_FRAME:AddMessage(k .. " -> " .. p) end

    elseif cmd == "clean" then
        ISB_DB = {}; DB_REV = {}; Sync()
        DEFAULT_CHAT_FRAME:AddMessage("|cffff0000[ISB]|r 数据库已重置。")

    else
        DEFAULT_CHAT_FRAME:AddMessage("|cff00ccff[ISB 帮助]|r")
        DEFAULT_CHAT_FRAME:AddMessage("/isb scan - 扫描当前目标并生成 B1/D1 编号")
        DEFAULT_CHAT_FRAME:AddMessage("/isb rename B1 名字 - 将编号对应的纹理改为自定义简称")
        DEFAULT_CHAT_FRAME:AddMessage("/isb list - 查看库中所有简称对应关系")
        DEFAULT_CHAT_FRAME:AddMessage("宏示例: |cff00ff00if ISB(\"p\",\"真言术盾\") then ... end|r")
    end
end