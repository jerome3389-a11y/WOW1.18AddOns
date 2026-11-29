assert(Automaton, "Automaton not found!")

------------------------------
--      Are you local?      --
------------------------------

local L = AceLibrary("AceLocale-2.2"):new("Automaton_RandomMount")

----------------------------
--      Localization      --
----------------------------

L:RegisterTranslations("enUS", function()
    return {
        ["RandomMount"] = "Random Mount",
        ["Automatically summon random mounts, using bug mounts in Ahn'Qiraj"] = "Automatically summon random mounts, using bug mounts in Ahn'Qiraj",
    }
end)

L:RegisterTranslations("zhCN", function()
    return {
        ["RandomMount"] = "随机坐骑",
        ["Automatically summon random mounts, using bug mounts in Ahn'Qiraj"] = "自动召唤随机坐骑，在安其拉神殿使用虫子坐骑，/rm 或 /randommount - 使用随机坐骑，/rm bind 按键 - 将随机坐骑绑定到指定按键",
    }
end)

----------------------------------
--      Module Declaration      --
----------------------------------

local Automaton_RandomMount = Automaton:NewModule("RandomMount")
Automaton_RandomMount.modulename = L["RandomMount"]
Automaton_RandomMount.moduledesc = L["Automatically summon random mounts, using bug mounts in Ahn'Qiraj"]
Automaton_RandomMount.options = {}

-- 日志输出控制（0=禁用，1=启用）
local RM_ENABLE_DEBUG = 0

-- 坐骑页面的可能名称（用于在多语言环境下识别）
local mountTabNames = {
    "坐骑"
}

-- 职业坐骑列表
local classMounts = {
    -- 术士职业坐骑
    "召唤地狱战马",
    "召唤恐惧战马",
    
    -- 圣骑士职业坐骑
    "召唤战马",
    "召唤军马",
    "骑乘斑马",
    -- 德鲁伊特殊形态
    "条纹霜刃豹",
    "迅捷旅行形态"
}

-- 不被视为坐骑的法术列表（优先包含所有生活技能）
local nonMountSpells = {
    -- 生活技能（主要专业）
    "采矿",
    "熔炼矿石",
    "草药学",
    "剥皮",
    "锻造",
    "工程学",
    "侏儒工程学",
    "地精工程学",
    "炼金术",
    "转化",
    "裁缝",
    "制皮",
    "元素制皮",
    "部落制皮",
    "龙鳞制皮",
    "附魔",
    "分解",
    -- 生活技能（次要专业）
    "烹饪",
    "急救",
    "绷带",
    "钓鱼",
    "生存",
    -- 其他非坐骑法术
    "传送门",
    "传送",
    "开锁",
    "复活",
    "霜甲术",
    "侦测隐藏",
    "侦测魔法",
    "追踪矿物",
    "追踪草药",
    "追踪野兽",
    "追踪亡灵",
    "追踪恶魔",
    "追踪人型生物",
    "碾磨",
    "制作",
    "研磨",
    "龟速模式"
}

-- 打印调试信息
local function DebugMessage(message, force)
    if force or RM_ENABLE_DEBUG == 1 then
        DEFAULT_CHAT_FRAME:AddMessage("|cFF33AAFF[随机坐骑]|r " .. message)
    end
end

-- 获取表的长度
local function GetTableLength(t)
    if not t then return 0 end
    
    local count = 0
    for _ in pairs(t) do
        count = count + 1
    end
    return count
end

-- 检查玩家是否在安其拉神殿
local function IsInAhnQiraj()
    local zoneName = GetRealZoneText() -- 获取当前区域名称
    
    if not zoneName then return false end
    
    -- 检查区域名称中是否包含"安其拉"相关文字
    local aqPatterns = {
        "安其拉",
    }
    
    for i = 1, GetTableLength(aqPatterns) do
        local pattern = aqPatterns[i]
        -- 子串匹配：GetRealZoneText() 在神殿/废墟返回“安其拉神殿”/“安其拉废墟”，
        -- 全等“安其拉”几乎永远为假，虫子坐骑分支从未触发。
        if string.find(zoneName, pattern, 1, true) then
            DebugMessage("检测到当前位置：" .. zoneName .. "，判定为安其拉区域")
            return true
        end
    end
    
    DebugMessage("当前位置：" .. zoneName .. "，非安其拉区域")
    return false
end

-- 检查页面名称是否是坐骑页面
local function IsMountTab(tabName)
    if not tabName then return false end
    
    tabName = string.lower(tabName)
    for i = 1, GetTableLength(mountTabNames) do
        local name = string.lower(mountTabNames[i])
        if string.find(tabName, name) then
            return true
        end
    end
    
    return false
end

-- 判断是否是虫子坐骑（通过名称）
local function IsBugMount(spellName)
    if not spellName then return false end
    
    -- 直接检查是否包含"其拉作战坦克"
    if string.find(spellName, "其拉作战坦克") or
       string.find(spellName, "Qiraji") then
        return true
    end
    
    return false
end

-- 检查是否是职业坐骑
local function IsClassMount(spellName)
    if not spellName then return false end
    
    for i = 1, GetTableLength(classMounts) do
        if spellName == classMounts[i] then
            return true
        end
    end
    
    return false
end

-- 检查法术是否在nonMountSpells列表中（完全匹配）
local function IsNonMountSpell(spellName)
    if not spellName then return false end
    
    for i = 1, GetTableLength(nonMountSpells) do
        if spellName == nonMountSpells[i] then
            return true
        end
    end
    
    return false
end

-- 检查某法术名是否已在坐骑列表中（避免 1-300 兜底扫描把坐骑页已收录的
-- 乌龟/职业坐骑重复插入，重复项会抬高其被随机抽中的概率）
local function IsMountInList(list, spellName)
    for _, mount in ipairs(list) do
        if mount.name == spellName then
            return true
        end
    end
    return false
end

-- 获取玩家可用的坐骑
local function GetPlayerMounts()
    local bugMountList = {}
    local normalMountList = {}
    local foundMountTab = false
    
    -- 获取法术书页面的数量
    local numTabs = GetNumSpellTabs()
    
    -- 遍历所有法术书页面
    for tabIndex = 1, numTabs do
        local tabName, tabTexture, tabStart, tabCount = GetSpellTabInfo(tabIndex)
        
        -- 检查该页面是否是坐骑页面
        if tabName and IsMountTab(tabName) then
            foundMountTab = true
            
            -- 遍历该页面上的所有法术
            for spellOffset = 0, tabCount - 1 do
                local spellIndex = tabStart + spellOffset
                local spellName, spellRank = GetSpellName(spellIndex, BOOKTYPE_SPELL)
                
                if spellName and spellName ~= "" then
                    -- 首先检查是否在非坐骑列表中
                    if IsNonMountSpell(spellName) then
                        -- 跳过非坐骑法术
                    -- 特殊处理职业坐骑
                    elseif IsClassMount(spellName) then
                        table.insert(normalMountList, {name = spellName, id = spellIndex})
                    -- 特殊处理骑乘乌龟
                    elseif string.find(spellName, "骑乘乌龟") or string.find(spellName, "Riding Turtle") then
                        table.insert(normalMountList, {name = spellName, id = spellIndex})
                    -- 根据名称判断是否是虫子坐骑
                    elseif IsBugMount(spellName) then
                        table.insert(bugMountList, {name = spellName, id = spellIndex})
                    else
                        table.insert(normalMountList, {name = spellName, id = spellIndex})
                    end
                end
            end
        end
    end
    
    -- 特别检查是否有骑乘乌龟和职业坐骑（坐骑页已收录的不再重复插入）
    for i = 1, 300 do -- 检查一个合理范围内的法术ID
        local spellName = GetSpellName(i, BOOKTYPE_SPELL)
        if spellName and spellName ~= "" and not IsMountInList(normalMountList, spellName) then
            -- 特殊检查骑乘乌龟
            if string.find(spellName, "骑乘乌龟") or string.find(spellName, "Riding Turtle") then
                table.insert(normalMountList, {name = spellName, id = i})
            -- 特殊检查职业坐骑
            elseif IsClassMount(spellName) then
                table.insert(normalMountList, {name = spellName, id = i})
            end
        end
    end
    
    -- 如果没有找到坐骑页面，尝试扫描所有法术
    if not foundMountTab then
        -- 不输出警告，静默处理
        -- 这里可以添加备用扫描如果需要
    end
    
    return {
        bugs = bugMountList,
        normal = normalMountList
    }
end

-- 随机选择坐骑并释放
local function RandomMount()
    -- Classic版本不检测坐骑状态，直接尝试召唤坐骑
    
    -- 如果玩家正在战斗中，无法召唤坐骑
    if UnitAffectingCombat("player") then
        DebugMessage("战斗中无法召唤坐骑！")
        return
    end
    
    -- 检查玩家是否在施法状态
    -- Classic版本可能不支持UnitCastingInfo，使用更通用的判断
    if UnitCastingInfo and UnitCastingInfo("player") then
        DebugMessage("施法中无法召唤坐骑！")
        return
    elseif IsCurrentAction(1) or IsCurrentAction(2) or IsCurrentAction(3) or IsCurrentAction(4) then
        -- 备用方法：检查动作条上的动作是否在使用中
        DebugMessage("施法中无法召唤坐骑！")
        return
    end
    
    -- 获取玩家坐骑列表
    local mounts = GetPlayerMounts()
    local selectedMount = nil
    
    -- 检查玩家是否有坐骑
    local hasBugMounts = false
    local hasNormalMounts = false
    
    if mounts and mounts.bugs and mounts.normal then
        hasBugMounts = (mounts.bugs[1] ~= nil)
        hasNormalMounts = (mounts.normal[1] ~= nil)
    end
    
    if not hasBugMounts and not hasNormalMounts then
        DebugMessage("您没有任何坐骑！")
        return
    end
    
    -- 检查是否在安其拉神殿
    local inAhnQiraj = IsInAhnQiraj()
    
    if inAhnQiraj then
        -- 在安其拉，尝试选择虫子坐骑
        local bugMountCount = GetTableLength(mounts.bugs)
        if bugMountCount > 0 then
            -- 使用更安全的随机数生成方式
            local index = random(bugMountCount)
            selectedMount = mounts.bugs[index]
            DebugMessage("在安其拉神殿中，选择虫子坐骑: " .. selectedMount.name)
        else
            DebugMessage("您没有虫子坐骑，无法在安其拉神殿骑行！")
            return
        end
    else
        -- 不在安其拉，选择普通坐骑
        local normalMountCount = GetTableLength(mounts.normal)
        if normalMountCount > 0 then
            -- 使用更安全的随机数生成方式
            local index = random(normalMountCount)
            selectedMount = mounts.normal[index]
            DebugMessage("选择普通坐骑: " .. selectedMount.name)
        else
            -- 如果没有普通坐骑，退而选择虫子坐骑
            local bugMountCount = GetTableLength(mounts.bugs)
            if bugMountCount > 0 then
                -- 使用更安全的随机数生成方式
                local index = random(bugMountCount)
                selectedMount = mounts.bugs[index]
                DebugMessage("没有普通坐骑，只能使用虫子坐骑: " .. selectedMount.name)
            end
        end
    end
    
    -- 施放选中的坐骑法术
    if selectedMount then
        CastSpell(selectedMount.id, BOOKTYPE_SPELL)
    end
end

-- 处理聊天命令
local function HandleChatCommand(msg)
    msg = msg and string.trim(msg) or ""
    
    if msg == "list" then
        local mounts = GetPlayerMounts()
        DebugMessage("您拥有的坐骑列表:", true)
        
        if GetTableLength(mounts.bugs) > 0 then
            DebugMessage("虫子坐骑:", true)
            for i, mount in ipairs(mounts.bugs) do
                DebugMessage("  " .. i .. ". " .. mount.name, true)
            end
        end
        
        if GetTableLength(mounts.normal) > 0 then
            DebugMessage("普通坐骑:", true)
            for i, mount in ipairs(mounts.normal) do
                DebugMessage("  " .. i .. ". " .. mount.name, true)
            end
        end
        
        if GetTableLength(mounts.bugs) == 0 and GetTableLength(mounts.normal) == 0 then
            DebugMessage("没有找到任何坐骑", true)
        end
    elseif string.find(msg, "^debug") then
        local _, _, value = string.find(msg, "debug%s+(%d)")
        if value then
            value = tonumber(value)
            if value == 0 or value == 1 then
                RM_ENABLE_DEBUG = value
                DebugMessage("日志输出已" .. (value == 1 and "启用" or "禁用"), true)
            else
                DebugMessage("日志设置值无效，请使用 0（禁用）或 1（启用）", true)
            end
        else
            DebugMessage("当前日志输出状态：" .. (RM_ENABLE_DEBUG == 1 and "启用" or "禁用"), true)
            DebugMessage("使用 /rm debug 0 禁用日志输出，或 /rm debug 1 启用日志输出", true)
        end
    elseif msg == "help" or msg == "?" then
        DebugMessage("随机坐骑命令:", true)
        DebugMessage("- /rm 或 /randommount - 使用随机坐骑", true)
        DebugMessage("- /rm list - 查看您拥有的坐骑列表", true)
        DebugMessage("- /rm bind 按键 - 将随机坐骑绑定到指定按键", true)
        DebugMessage("- /rm debug 0|1 - 设置日志输出（0=禁用，1=启用）", true)
        DebugMessage("- /rm help - 显示此帮助信息", true)
        DebugMessage("- 也可以创建宏 /run RandomMount()", true)
    else
        RandomMount()
    end
end

------------------------------
--      Initialization      --
------------------------------

function Automaton_RandomMount:OnInitialize()
    self.db = Automaton:AcquireDBNamespace("RandomMount")
    Automaton:RegisterDefaults("RandomMount", "profile", {
        disabled = false,
    })
    Automaton:SetDisabledAsDefault(self, "RandomMount")
    self:RegisterOptions(self.options)
    
    -- 注册聊天命令
    SLASH_RANDOMMOUNT1 = "/rm"
    SLASH_RANDOMMOUNT2 = "/randommount"
    SlashCmdList["RANDOMMOUNT"] = HandleChatCommand
    
    -- 全局函数，用于宏调用
    _G["RandomMount"] = RandomMount
end

function Automaton_RandomMount:OnEnable()
    -- 模块启用时的初始化操作
end

function Automaton_RandomMount:OnDisable()
    -- 模块禁用时的清理操作
end